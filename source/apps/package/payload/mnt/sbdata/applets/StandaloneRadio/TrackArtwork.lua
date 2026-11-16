local ipairs, pcall, setmetatable, tostring, type = ipairs, pcall, setmetatable, tostring, type

local string = require("string")

local RequestHttp = require("jive.net.RequestHttp")
local SocketHttp = require("jive.net.SocketHttp")
local UrlTransport = require("applets.StandaloneRadio.UrlTransport")
local StreamMetadata = require("applets.StandaloneRadio.StreamMetadata")

local okJson, json = pcall(require, "json")
if not okJson then json = nil end
local jnt = jnt

module(...)

-- The song's picture is looked up at Deezer's own search, and at Apple's (the iTunes Search API) when Deezer has
-- none, each asked for the picture at 143 x 143, the size the Small Art view shows. Both are HTTPS, reached through
-- Standalone Base's proxy on this radio (127.0.0.1:8765), as Standalone Radio reaches every HTTPS address.
--
-- Why:
--   * api.lms-community.org/music/track/<title>/<artist>/cover answers quickly but points at full-size pictures
--     (up to 3000 x 3000 and about 2 MB), which the radio must fetch and shrink in Standalone Base's renderer,
--     taking seconds or failing outright.
--   * Deezer finds songs with messy titles more reliably; Apple can answer with the wrong artist. Hence Deezer
--     first and an artist check on both. The Cover Art Archive's smallest picture is 250 px: not used.
--   * Deezer's search answers nothing to its field form (artist:"x" track:"y") and finds the song with plain
--     words, so plain words are sent. Titles lose "(Official Video)", "(Remastered ...)" and the like.
--   * Apple's page asks for about 20 searches a minute at most; one search per song, and none when Deezer
--     finds the song, stays far under it.

local TrackArtwork = {}
TrackArtwork.__index = TrackArtwork
local PROXY_HOST, PROXY_PORT = "127.0.0.1", 8765
local SIZE = 143
local USER_AGENT = "StandaloneRadio/0.9.18"


local function trim(value)
	return (string.gsub(tostring(value or ""), "^%s*(.-)%s*$", "%1"))
end


local function encode(value)
	return (string.gsub(value, "[^%w%-%._~]", function(character)
		return string.format("%%%02X", string.byte(character))
	end))
end


-- what a search should be given: a station's title without its video and remaster notes
local function searchTitle(title)
	local t = string.gsub(title, "%s*[%(%[][^%)%]]*[Oo]fficial[^%)%]]*[%)%]]", "")
	t = string.gsub(t, "%s*[%(%[][^%)%]]*[Vv]ideo[^%)%]]*[%)%]]", "")
	t = string.gsub(t, "%s*[%(%[][^%)%]]*[Ll]yric[^%)%]]*[%)%]]", "")
	t = string.gsub(t, "%s*[%(%[][^%)%]]*[Rr]emaster[^%)%]]*[%)%]]", "")
	t = string.gsub(t, "%s+%-%s+.*[Rr]emaster.*$", "")
	return trim(t)
end


-- letters and digits only, lower case, for comparing artist names
local function plain(value)
	return (string.gsub(string.lower(tostring(value or "")), "[^%w]", ""))
end


-- the answer's artist is the one asked for when either name holds the other's first six letters
-- ("Daft Punk Feat. Pharrell Williams" asked, "Daft Punk" answered)
local function sameArtist(asked, answered)
	local a, b = plain(asked), plain(answered)
	if a == "" or b == "" then return false end
	return string.find(a, string.sub(b, 1, 6), 1, true) ~= nil or string.find(b, string.sub(a, 1, 6), 1, true) ~= nil
end


local function deezerPicture(response, artist)
	local item = type(response) == "table" and type(response.data) == "table" and response.data[1]
	if type(item) ~= "table" or type(item.album) ~= "table" then return nil end
	if not sameArtist(artist, type(item.artist) == "table" and item.artist.name) then return nil end
	local url = item.album.cover_medium or item.album.cover_big or item.album.cover
	if type(url) ~= "string" or not string.find(url, "dzcdn%.net/") then return nil end
	-- Deezer serves any size at the same address with the size changed
	return (string.gsub(url, "/%d+x%d+%-", "/" .. SIZE .. "x" .. SIZE .. "-", 1))
end


local function applePicture(response, artist)
	local item = type(response) == "table" and type(response.results) == "table" and response.results[1]
	if type(item) ~= "table" or not sameArtist(artist, item.artistName) then return nil end
	local url = item.artworkUrl100
	if type(url) ~= "string" or not string.find(url, "100x100bb") then return nil end
	-- Apple serves any size at the same address with the size changed
	return (string.gsub(url, "100x100bb", SIZE .. "x" .. SIZE .. "bb", 1))
end


-- when neither finds the song, the artist's photo from Deezer's artist search, so an obscure song still gets
-- a picture. Deezer gives an artist without a photo an empty address ("images/artist//"), taken as none.
local function deezerArtistPicture(response, artist)
	local item = type(response) == "table" and type(response.data) == "table" and response.data[1]
	if type(item) ~= "table" or not sameArtist(artist, item.name) then return nil end
	local url = item.picture_medium or item.picture_big or item.picture
	if type(url) ~= "string" or not string.find(url, "dzcdn%.net/") or string.find(url, "/artist//", 1, true) then
		return nil
	end
	return (string.gsub(url, "/%d+x%d+%-", "/" .. SIZE .. "x" .. SIZE .. "-", 1))
end


local SOURCES = {
	{ name = "Deezer", url = function(words)
		return "https://api.deezer.com/search?q=" .. encode(words) .. "&limit=1"
	end, picture = deezerPicture },
	{ name = "Apple", url = function(words)
		return "https://itunes.apple.com/search?term=" .. encode(words) .. "&entity=song&limit=1&media=music"
	end, picture = applePicture },
	{ name = "Deezer artist", url = function(_, artist)
		return "https://api.deezer.com/search/artist?q=" .. encode(artist) .. "&limit=1"
	end, picture = deezerArtistPicture },
}


function new(options)
	return setmetatable({
		log = options.log,
		onArtworkUrl = options.onArtworkUrl,
		generation = 0,
	}, TrackArtwork)
end


function TrackArtwork:_isCurrent(generation, key, station)
	return self.generation == generation and self.currentKey == key
		and self.currentStationId == station.id
end


function TrackArtwork:reset(station)
	self.generation = self.generation + 1
	self.currentKey = nil
	self.currentStationId = station and station.id or nil
end


-- one source's search; on no picture, the next source; done when one gives a picture or none is left
function TrackArtwork:_ask(index, station, streamTitle, stationGeneration, generation, key, artist, words)
	local source = SOURCES[index]
	if not source then
		self.log:info("StandaloneRadio: track artwork not found")
		return
	end
	local target = UrlTransport.forRequest(source.url(words, artist), self.log)
	if not target then
		return self:_ask(index + 1, station, streamTitle, stationGeneration, generation, key, artist, words)
	end
	local trace = UrlTransport.beginTrace and UrlTransport.beginTrace("track-artwork:" .. tostring(station.id), target.originalUrl)
	local request = RequestHttp(function(body, err)
		if not self:_isCurrent(generation, key, station) then
			self.log:info("StandaloneRadio: ignoring stale artwork result")
			return
		end
		-- SocketHttp reports a final empty callback after Connection: close.
		if not body and not err then
			return
		end
		local picture
		if body and not err then
			local ok, response = pcall(function() return json.decode(body) end)
			picture = ok and source.picture(response, artist)
		end
		if not picture then
			self.log:info("StandaloneRadio: track artwork ", source.name, " none", err and (" (" .. tostring(err) .. ")") or "")
			return self:_ask(index + 1, station, streamTitle, stationGeneration, generation, key, artist, words)
		end
		self.log:info("StandaloneRadio: track artwork ", source.name, " picture=", UrlTransport.redact(picture))
		if self.onArtworkUrl then
			self.onArtworkUrl(station, streamTitle, picture, stationGeneration)
		end
	end, "GET", target.path, { headers = {
		["Host"] = target.hostHeader,
		["Accept"] = "application/json",
		["Connection"] = "close",
	} })
	request._standaloneTrace = trace
	local http = SocketHttp(jnt, target.host, target.port, "StandaloneRadioTrackArtwork")
	http.t_getSendHeaders = function() return { ["User-Agent"] = USER_AGENT } end
	self.http = http
	http:fetch(request)
end


-- The song named by free text, as an AirPlay app may send it all in the title with the artist field empty
-- ("Backstreet Boys - I Want It That Way (Official HD Video)"). Deezer's search, then Apple's; an answer is
-- taken only when its artist and the start of its title both appear in the text, so a near miss is not shown
-- as the song. callback({ title, artist, album, picture }) or callback(nil).
local function contains(text, part)
	-- the title's core: "Billionaire (feat. Bruno Mars)" is found in "Billionaire - Travie McCoy ft. Bruno Mars";
	-- a bracket or a " - " starts what is left out
	part = string.gsub(tostring(part or ""), "%s*[%(%[].*$", "")
	part = string.gsub(part, "%s+%-%s+.*$", "")
	-- and the first name of several: "Bob Marley & The Wailers" is found in "One Love ... - Bob Marley",
	-- "One Love / People Get Ready" in "One Love"
	part = string.gsub(part, "%s+&%s+.*$", "")
	part = string.gsub(part, "%s+[Aa]nd%s+.*$", "")
	part = string.gsub(part, "%s*/%s+.*$", "")
	part = string.gsub(part, "%s*,%s+.*$", "")
	part = string.gsub(part, "%s+[Ff]e?a?t%.?%s+.*$", "")
	part = plain(part)
	return part ~= "" and string.find(plain(text), string.sub(part, 1, 12), 1, true) ~= nil
end

local IDENTIFY = {
	{ name = "Deezer", url = function(words)
		return "https://api.deezer.com/search?q=" .. encode(words) .. "&limit=3"
	end, pick = function(response, text)
		for _, item in ipairs(type(response) == "table" and type(response.data) == "table" and response.data or {}) do
			local artist = type(item.artist) == "table" and item.artist.name
			local album = type(item.album) == "table" and item.album or {}
			if artist and item.title and contains(text, artist) and contains(text, item.title) then
				local picture = type(album.cover_medium) == "string" and string.find(album.cover_medium, "dzcdn%.net/")
					and string.gsub(album.cover_medium, "/%d+x%d+%-", "/" .. SIZE .. "x" .. SIZE .. "-", 1) or nil
				return { title = item.title_short or item.title, artist = artist, album = album.title or "", picture = picture }
			end
		end
	end },
	{ name = "Apple", url = function(words)
		return "https://itunes.apple.com/search?term=" .. encode(words) .. "&entity=song&limit=3&media=music"
	end, pick = function(response, text)
		for _, item in ipairs(type(response) == "table" and type(response.results) == "table" and response.results or {}) do
			if item.artistName and item.trackName and contains(text, item.artistName) and contains(text, item.trackName) then
				local picture = type(item.artworkUrl100) == "string" and string.find(item.artworkUrl100, "100x100bb")
					and string.gsub(item.artworkUrl100, "100x100bb", SIZE .. "x" .. SIZE .. "bb", 1) or nil
				return { title = item.trackName, artist = item.artistName, album = item.collectionName or "", picture = picture }
			end
		end
	end },
}
-- Apple first for identify (AirPlay's names and picture): AirPlay songs come mostly from Apple Music, and
-- Deezer's cover for some is a near-empty image that shows as a blank square. The station lookup above stays
-- Deezer first.
IDENTIFY[1], IDENTIFY[2] = IDENTIFY[2], IDENTIFY[1]

function TrackArtwork:identify(text, callback, index)
	index = index or 1
	local source = IDENTIFY[index]
	if not source or not json then return callback(nil) end
	local words = searchTitle(text)
	-- SiriusXM's year note ("Dreams (92)") is not sent: with it the searches answer live versions first, or
	-- nothing.
	words = string.gsub(words, "%s*%(%d%d%)", "")
	words = string.gsub(words, "%s+[%-]%s+", " ")
	words = string.gsub(words, "%s+[Ff]t%.?%s+", " ")
	words = string.gsub(words, "%s+[Ff]eat%.?%s+", " ")
	local target = UrlTransport.forRequest(source.url(words), self.log)
	if not target then return self:identify(text, callback, index + 1) end
	local done = false
	local request = RequestHttp(function(body, err)
		if done or (not body and not err) then return end
		done = true
		local found
		if body and not err then
			local ok, response = pcall(function() return json.decode(body) end)
			if ok then found = source.pick(response, text) end
		end
		if found then
			self.log:info("StandaloneRadio: song identified by ", source.name, ": ", found.artist, " - ", found.title)
			return callback(found)
		end
		self.log:info("StandaloneRadio: song not identified by ", source.name)
		return self:identify(text, callback, index + 1)
	end, "GET", target.path, { headers = {
		["Host"] = target.hostHeader, ["Accept"] = "application/json", ["Connection"] = "close",
	} })
	local http = SocketHttp(jnt, target.host, target.port, "StandaloneRadioIdentify")
	http.t_getSendHeaders = function() return { ["User-Agent"] = USER_AGENT } end
	http:fetch(request)
end


function TrackArtwork:lookup(station, streamTitle, stationGeneration)
	if not station or not json then
		return
	end

	local title, artist = StreamMetadata.parse(streamTitle)
	if not artist then
		if self.currentKey ~= false then
			self:reset(station)
			self.currentKey = false
		end
		return
	end

	local key = artist .. "\0" .. title
	if key == self.currentKey and station.id == self.currentStationId then
		return
	end

	self.generation = self.generation + 1
	self.currentKey = key
	self.currentStationId = station.id
	self.log:info("StandaloneRadio: track artwork lookup artist=", artist, " title=", title)
	self:_ask(1, station, streamTitle, stationGeneration, self.generation, key, artist, artist .. " " .. searchTitle(title))
end
