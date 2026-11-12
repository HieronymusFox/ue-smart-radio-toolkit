-- IHeartRadioApplet.lua - iHeartRadio's live stations on the radio without an account (Near Me, Genres, Search), played through Standalone Radio's player; and the one Search of the Live Radio list, which asks Radio Browser, TuneIn and iHeartRadio together
--
-- iHeartRadio's public interface (api.iheart.com, plain HTTP, no account) gives the cities, the genres, a
-- city's or a genre's stations and a search. A station's record lists its stream addresses; the plain one is
-- handed to Standalone Radio as a station, which follows the redirect, reads the true codec and plays.
-- Standalone Radio's name lookup, Radio Browser search, TuneIn client and player are called as they are.

local pairs, ipairs, tonumber, tostring, type, pcall, collectgarbage = pairs, ipairs, tonumber, tostring, type, pcall, collectgarbage

local oo = require("loop.simple")
local io = require("io")
local os = require("os")
local string = require("string")
local table = require("table")

local Applet = require("jive.Applet")
local Framework = require("jive.ui.Framework")
local Window = require("jive.ui.Window")
local SimpleMenu = require("jive.ui.SimpleMenu")
local Popup = require("jive.ui.Popup")
local Label = require("jive.ui.Label")
local Icon = require("jive.ui.Icon")
local Surface = require("jive.ui.Surface")
local Timer = require("jive.ui.Timer")
local Group = require("jive.ui.Group")
local Keyboard = require("jive.ui.Keyboard")
local Textinput = require("jive.ui.Textinput")
local SocketHttp = require("jive.net.SocketHttp")
local RequestHttp = require("jive.net.RequestHttp")

local okJson, json = pcall(require, "json")
if not okJson then
	json = nil
end

-- info lines reach the log only from a category of its own with its level set; that is done only while the
-- test hook's flag file exists
local function hookOn()
	local f = io.open("/etc/squeezeplay/userpath/SiriusXM/testhook", "r")
	if f then
		f:close()
		return true
	end
	return false
end
local log = require("jive.utils.log").logger(hookOn() and "IHeartRadio" or "applet.IHeartRadio")
if hookOn() then
	pcall(function()
		log:setLevel("info")
	end)
end

local appletManager = appletManager
local jnt = jnt

local API_HOST = "api.iheart.com"
local AGENT = "IHeartRadioApplet/0.1"
local PAGE = 30               -- stations asked at a time (a page is about 48 KB)
local SEARCH_ROWS = 20        -- asked of each source by the Live Radio search
local RESULT = "/tmp/ih_result"
-- a station's stream kinds, the plain one first (the default order of bpa's server plugin; most stations
-- answer the first with plain AAC or MP3)
local STREAMS = { "shoutcast_stream", "secure_shoutcast_stream", "pls_stream", "secure_pls_stream", "hls_stream",
	"secure_hls_stream" }
-- all-capital words that look like call signs and are station names
local NOT_CALLS = { KISS = true, WAVE = true, WILD = true, KOOL = true, KIDS = true, WORD = true, WOLF = true,
	KICK = true, WARM = true, KING = true, WEST = true, WISH = true, KPOP = true, WOW = true, KIX = true }

module(..., Framework.constants)
oo.class(_M, Applet)


------------------------------------------------------------------------------- small helpers

local function trim(text)
	return (string.gsub(tostring(text or ""), "^%s*(.-)%s*$", "%1"))
end


local function urlEncode(text)
	return (string.gsub(tostring(text or ""), "([^%w%-_%.~])", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end


-- a picture of this applet's folder as a row's icon (nil when it cannot be read: the row shows without one)
local function picture(name)
	local icon
	pcall(function()
		local image = Surface:loadImage("applets/IHeartRadio/" .. name)
		if image then
			icon = Icon("icon")
			icon:setValue(image)
		end
	end)
	return icon
end


function _message(self, token, duration)
	local text = self:string(token)
	local popup = Popup("popup", text)
	popup:addWidget(Label("text", text))
	popup:show()
	local timer = Timer(duration or 3500, function()
		popup:hide()
	end, true)
	timer:start()
end


-- Standalone Radio's applet, with its parts made (it makes them at its own start; this is for a call before that)
function _radio(self)
	local radio = appletManager:getAppletInstance("StandaloneRadio")
	if not radio then
		local ok, loaded = pcall(function()
			return appletManager:loadApplet("StandaloneRadio")
		end)
		radio = ok and loaded or nil
	end
	if radio and type(radio._ensureComponents) == "function" then
		pcall(function()
			radio:_ensureComponents()
		end)
	end
	return radio
end


function _result(self, text)
	if not hookOn() then
		return
	end
	local f = io.open(RESULT, "a")
	if f then
		f:write(os.date("%H:%M:%S"), " ", tostring(text), "\n")
		f:close()
	end
end


------------------------------------------------------------------------------- requests

-- One GET over plain HTTP. The name is looked up with Standalone Radio's own lookup (the radio's native one
-- fails for it; Resolver.lua) and kept for ten minutes. The callback gets the body, or nil and a reason, once.
function _get(self, host, path, callback)
	local done = false
	local function finish(body, reason)
		if done then
			return
		end
		done = true
		callback(body, reason)
	end
	local guard = Timer(25000, function()
		finish(nil, "no answer in 25 s")
	end, true)
	guard:start()
	local function fetch(ip)
		local http
		-- close the connection once the answer is in: left open, it waits for more and the network thread times
		-- out on it half a minute later
		local function close()
			pcall(function()
				http:close()
			end)
		end
		local request = RequestHttp(function(body, err)
			if err then
				close()
				finish(nil, tostring(err))
			elseif body ~= nil then              -- the first call comes before the body, with neither
				guard:stop()
				close()
				finish(body)
			end
		end, 'GET', path, { headers = { ["Host"] = host, ["Accept"] = "application/json", ["Connection"] = "close" } })
		http = SocketHttp(jnt, ip, 80, "iheartradio")
		http.t_getSendHeaders = function()
			return { ["User-Agent"] = AGENT }
		end
		http:fetch(request)
	end
	self.addresses = self.addresses or {}
	local known = self.addresses[host]
	if known and os.time() - known.at < 600 then
		fetch(known.ip)
		return
	end
	local radio = self:_radio()
	local resolver = radio and radio.radioBrowser and radio.radioBrowser.resolver
	if not resolver then
		finish(nil, "Standalone Radio's name lookup is not there")
		return
	end
	resolver:resolve(host, function(ip)
		if not ip then
			finish(nil, "the name " .. host .. " was not found")
			return
		end
		self.addresses[host] = { ip = ip, at = os.time() }
		fetch(ip)
	end)
end


-- a GET whose answer is JSON; the callback gets the decoded table, or nil and a reason
function _json(self, path, callback)
	local started = os.time()
	self:_get(API_HOST, path, function(body, reason)
		if not body then
			log:warn("IHeartRadio: ", path, " failed: ", tostring(reason))
			callback(nil, reason)
			return
		end
		local ok, data = pcall(function()
			return json.decode(body)
		end)
		if not ok or type(data) ~= "table" then
			log:warn("IHeartRadio: ", path, " did not answer with JSON (", tostring(#body), " bytes)")
			callback(nil, "not JSON")
			return
		end
		log:info("IHeartRadio: ", path, " ", tostring(#body), " bytes in ", tostring(os.time() - started), " s")
		body = nil
		callback(data)
		-- a page is about 50 KB of text and several times that as tables; the radio has a few MB free
		data = nil
		collectgarbage("collect")
	end)
end


------------------------------------------------------------------------------- stations

-- a station of iHeart's list as Standalone Radio takes one; nil when it lists no stream
function _station(self, hit)
	if type(hit) ~= "table" or not hit.id then
		return nil
	end
	local streams = type(hit.streams) == "table" and hit.streams or {}
	local url, kind
	for _, name in ipairs(STREAMS) do
		if type(streams[name]) == "string" and trim(streams[name]) ~= "" then
			url, kind = trim(streams[name]), name
			break
		end
	end
	if not url or not string.match(url, "^https?://") then
		return nil
	end
	if not string.match(url, "^https?://[^/]+/") then
		url = url .. "/"                     -- Standalone Radio wants a path
	end
	local id = tostring(hit.id)
	local logo = type(hit.logo) == "string" and hit.logo ~= "" and hit.logo or nil
	return {
		id = "iheart:" .. id, stationuuid = "iheart-" .. id, iheartId = id,
		name = trim(hit.name), url = url, source = "iheart", tags = "iHeartRadio",
		-- "provider": Standalone Radio takes the codec from the stream's own answer only for a station that
		-- has one (StreamPlayer.lua, the redirect probe), so without it an MP3 station would be decoded as the
		-- AAC guessed below; and its "Save favorite" refuses a station without one (PresetStore.lua)
		provider = "iheart", providerId = id,
		-- the player reads the true codec from the stream's answer; this is only its first guess
		codec = "aac", hls = (kind == "hls_stream" or kind == "secure_hls_stream") or nil,
		favicon = logo, remoteLogo = logo, description = trim(hit.description),
	}
end


function _play(self, station)
	local radio = self:_radio()
	if not radio or type(radio._playStation) ~= "function" then
		log:warn("IHeartRadio: Standalone Radio is not there")
		self:_message("IHEART_NO_PLAYER")
		return
	end
	-- a codec this radio already learned for the station (see _watchCodec) replaces the first guess
	self.codecs = self.codecs or {}
	if station.iheartId and self.codecs[station.iheartId] and not station.hls then
		station.codec = self.codecs[station.iheartId]
	end
	log:info("IHeartRadio: playing ", tostring(station.name), " ", tostring(station.url))
	self:_result("play " .. tostring(station.name) .. " " .. tostring(station.url))
	local ok, problem = pcall(function()
		radio:_playStation(station)
	end)
	if not ok then
		log:warn("IHeartRadio: play failed: ", tostring(problem))
		self:_message("IHEART_NO_PLAYER")
		return
	end
	if not station.hls and not station.codecChecked then
		self:_watchCodec(radio, station)
	end
end


-- Standalone Radio learns a stream's codec from a HEAD request before it starts the decoder, and keeps our
-- guess when that request fails. Some stream hosts answer HEAD with 404 and GET with the stream, so an MP3
-- stream can be started as AAC and play nothing. The player notes what the stream's own answer says
-- (desiredStation.observedAudio) after the decoder is started, so for up to 20 s after a play this watches
-- that note, and when it names the other decoder the station is played once more with it.
function _watchCodec(self, radio, station)
	if self.codecTimer then
		self.codecTimer:stop()
	end
	local tries = 0
	local timer
	timer = Timer(2000, function()
		tries = tries + 1
		local ok, done = pcall(function()
			local player = radio.streamPlayer
			local playing = player and player.desiredStation
			if type(playing) ~= "table" then
				return false                    -- still resolving
			end
			if playing.id ~= station.id then
				return true                     -- another station by now
			end
			local seen = type(playing.observedAudio) == "table" and playing.observedAudio.codec
			if seen ~= "mp3" and seen ~= "aac" then
				return seen ~= nil and seen ~= false   -- nothing noted yet, or a codec this does not handle
			end
			local started = (playing.codec == "mp3") and "mp3" or "aac"
			if seen ~= started then
				log:warn("IHeartRadio: ", tostring(station.name), " was started as ", tostring(playing.codec),
					" and its stream says ", seen, "; playing it again as ", seen)
				self:_result("codec " .. tostring(station.name) .. " started " .. tostring(playing.codec)
					.. " stream says " .. seen .. ", replayed")
				local again = {}
				for key, value in pairs(station) do
					again[key] = value
				end
				again.codec, again.codecChecked = seen, true
				if station.iheartId then
					self.codecs[station.iheartId] = seen
				end
				radio:_playStation(again)
			end
			return true
		end)
		if not ok then
			log:warn("IHeartRadio: codec check failed: ", tostring(done))
		end
		if not ok or done or tries >= 10 then
			timer:stop()
			if self.codecTimer == timer then
				self.codecTimer = nil
			end
		end
	end)
	self.codecTimer = timer
	timer:start()
end


-- The cover of the song a station of ours is playing, from iHeart itself: its "current track" address names
-- the track, and its picture service gives that track's cover at the size asked. Standalone Radio's own lookup
-- can find pictures too large for the radio to show. The callback gets the picture's address, or nil when
-- iHeart names no track or another one than the title says (then Standalone Radio's lookup is used). Asked
-- once more after 10 s when the track named is not yet the one the stream announces.
function _trackPicture(self, station, title, callback, again)
	local id = station.iheartId or string.match(tostring(station.id or ""), "^iheart:(%d+)$")
	if not id then
		callback(nil)
		return
	end
	self:_json("/api/v3/live-meta/stream/" .. urlEncode(id) .. "/currentTrackMeta", function(data)
		local song = data and trim(data.title) or ""
		if data and data.trackId and song ~= ""
			and string.find(string.lower(title), string.lower(song), 1, true) then
			callback("https://i.iheart.com/v3/catalog/track/" .. tostring(data.trackId) .. "?ops=fit(240,240)")
		elseif not again then
			local timer = Timer(10000, function()
				self:_trackPicture(station, title, callback, true)
			end, true)
			timer:start()
		else
			callback(nil)
		end
	end)
end

-- a station known only by its number (a search result): its record is asked, then it is played
function _playById(self, id)
	self:_json("/api/v2/content/liveStations/" .. urlEncode(id), function(data)
		local station = data and type(data.hits) == "table" and self:_station(data.hits[1])
		if not station then
			self:_message("IHEART_FAILED")
			return
		end
		self:_play(station)
	end)
end


-- The list a hold on a station opens: Save favorite, Preset 1 to 6. It is Standalone Radio's own list
-- (_showOpmlStationActions) made here, because that function fails on this firmware: it joins a translated
-- text, an object here, to a number. The texts are Standalone Radio's, the saving is its preset store's.
function _stationActions(self, radio, station)
	if not radio or type(radio.presetStore) ~= "table" then
		error("Standalone Radio's preset store is not there")
	end
	local function words(token)
		return tostring(radio:string(token))
	end
	local window = Window("text_list", tostring(station.name))
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	local items = { {
		text = words("STANDALONE_RADIO_SAVE_FAVORITE"), sound = "SELECT", weight = 0,
		callback = function()
			local saved = radio.presetStore:saveFavorite(station)
			self:_result("favorite " .. tostring(station.name) .. (saved and " saved" or " NOT saved"))
			pcall(function()
				radio:_showPopup(radio:string(saved and "STANDALONE_RADIO_FAVORITE_SAVED" or "STANDALONE_RADIO_FAILED"))
			end)
		end,
	} }
	for number = 1, 6 do
		local n = number
		items[#items + 1] = {
			text = words("STANDALONE_RADIO_PRESET") .. " " .. tostring(n), sound = "SELECT", weight = n,
			callback = function()
				radio.presetStore:assign(n, station)
				self:_result("preset " .. tostring(n) .. " = " .. tostring(station.name))
				window:hide()
			end,
		}
	end
	menu:setItems(items)
	self:tieAndShowWindow(window)
end


-- the row of a station: its name, a second line, its logo; a press plays it, a hold opens the "save as favorite
-- or preset" list (_stationActions)
function _stationRow(self, station)
	local radio = self:_radio()
	-- A plain row, the name alone, as Standalone Radio's own station lists. No logo: a row's logo goes through
	-- Standalone Base's picture renderer, a few seconds of processor each, and a list has thirty.
	return {
		text = station.name, sound = "SELECT", style = "item_no_arrow",
		callback = function()
			self:_play(station)
		end,
		cmCallback = function()
			local ok, problem = pcall(function()
				self:_stationActions(radio or self:_radio(), station)
			end)
			if not ok then
				log:warn("IHeartRadio: the save-as-favorite list did not open: ", tostring(problem))
				self:_result("hold FAILED " .. tostring(problem))
			else
				self:_result("hold opened for " .. tostring(station.name))
			end
			return EVENT_CONSUME
		end,
	}
end


local function secondLine(hit)
	local parts = {}
	local band = tostring(hit.band or "")
	if (band == "FM" or band == "AM") and trim(hit.freq) ~= "" then
		parts[#parts + 1] = trim(hit.freq) .. " " .. band
	end
	if trim(hit.description) ~= "" then
		parts[#parts + 1] = trim(hit.description)
	end
	return table.concat(parts, "  ")
end


function _window(self, title, style)
	local window = Window(style or "text_list", title)
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	menu:setItems({ { text = self:string("IHEART_LOADING"), style = "item_no_arrow" } })
	return window, menu
end


-- A list of stations asked a page at a time: `query` is "marketId=159" or "genreId=5". `first` is an optional row
-- shown below the stations.
function _showStations(self, title, query, first)
	local window, menu = self:_window(title)
	self:tieAndShowWindow(window)
	local rows, offset, total = {}, 0, nil
	local function show(last)
		local items = {}
		for _, row in ipairs(rows) do
			items[#items + 1] = row
		end
		if last then
			items[#items + 1] = last
		end
		if first then
			items[#items + 1] = first            -- after the stations, so that the list opens on a station
		end
		if #rows == 0 and not last then
			items[#items + 1] = { text = self:string("IHEART_NONE"), style = "item_no_arrow" }
		end
		menu:setItems(items)
	end
	local load
	load = function()
		self:_json("/api/v2/content/liveStations?countryCode=US&" .. query .. "&limit=" .. tostring(PAGE)
			.. "&offset=" .. tostring(offset), function(data)
			if not data or type(data.hits) ~= "table" then
				show({ text = self:string("IHEART_FAILED"), style = "item_no_arrow" })
				return
			end
			total = tonumber(data.total) or 0
			for _, hit in ipairs(data.hits) do
				local station = self:_station(hit)
				if station then
					rows[#rows + 1] = self:_stationRow(station)
				end
			end
			offset = offset + #data.hits
			self:_result("stations " .. query .. ": " .. tostring(#rows) .. " rows of " .. tostring(total)
				.. (data.hits[1] and (", first: " .. tostring(data.hits[1].name)) or ""))
			if #data.hits > 0 and offset < total then
				show({
					text = tostring(self:string("IHEART_MORE")) .. "  (" .. tostring(total - offset) .. ")",
					sound = "WINDOWSHOW",
					callback = function()
						load()
					end,
				})
			else
				show(nil)
			end
		end)
	end
	load()
	return window
end


------------------------------------------------------------------------------- Near Me

-- the cities, asked once and kept while the applet lives (87 KB): { id, city, state, stateName, count }
function _markets(self, callback)
	if self.markets then
		callback(self.markets)
		return
	end
	self:_json("/api/v2/content/markets?countryCode=US&limit=500", function(data)
		if not data or type(data.hits) ~= "table" then
			callback(nil)
			return
		end
		local markets = {}
		for _, hit in ipairs(data.hits) do
			if hit.marketId and trim(hit.city) ~= "" and trim(hit.stateName) ~= "" then
				markets[#markets + 1] = { id = tostring(hit.marketId), city = trim(hit.city),
					state = trim(hit.stateAbbreviation), stateName = trim(hit.stateName),
					count = tonumber(hit.stationCount) or 0 }
			end
		end
		self.markets = markets
		callback(markets)
	end)
end


function _showMarket(self, id, title)
	return self:_showStations(title, "marketId=" .. urlEncode(id), {
		text = self:string("IHEART_CHANGE_CITY"), sound = "WINDOWSHOW",
		callback = function()
			self:_showStates()
		end,
	})
end


function _showCities(self, stateName)
	local window, menu = self:_window(stateName)
	self:tieAndShowWindow(window)
	self:_markets(function(markets)
		local items = {}
		for _, market in ipairs(markets or {}) do
			if market.stateName == stateName then
				local chosen = market
				items[#items + 1] = {
					text = market.city .. "  (" .. tostring(market.count) .. ")", sound = "WINDOWSHOW",
					callback = function()
						local settings = self:getSettings() or {}
						settings.marketId = chosen.id
						settings.marketTitle = chosen.city .. ", " .. chosen.state
						self:setSettings(settings)
						self:storeSettings()
						self:_showMarket(chosen.id, settings.marketTitle)
					end,
				}
			end
		end
		table.sort(items, function(a, b)
			return string.lower(a.text) < string.lower(b.text)
		end)
		if #items == 0 then
			items[1] = { text = self:string("IHEART_FAILED"), style = "item_no_arrow" }
		end
		menu:setItems(items)
	end)
end


function _showStates(self)
	local window, menu = self:_window(self:string("IHEART_CHOOSE_STATE"))
	self:tieAndShowWindow(window)
	self:_markets(function(markets)
		local counts, names = {}, {}
		for _, market in ipairs(markets or {}) do
			if not counts[market.stateName] then
				counts[market.stateName] = 0
				names[#names + 1] = market.stateName
			end
			counts[market.stateName] = counts[market.stateName] + 1
		end
		table.sort(names)
		local items = {}
		for _, name in ipairs(names) do
			local chosen = name
			items[#items + 1] = {
				text = name, sound = "WINDOWSHOW",
				callback = function()
					self:_showCities(chosen)
				end,
			}
		end
		if #items == 0 then
			items[1] = { text = self:string("IHEART_FAILED"), style = "item_no_arrow" }
		end
		self:_result("states: " .. tostring(#names) .. ", cities: " .. tostring(markets and #markets or 0))
		menu:setItems(items)
	end)
end


function _nearMe(self)
	local settings = self:getSettings() or {}
	if settings.marketId then
		self:_showMarket(settings.marketId, settings.marketTitle or tostring(self:string("IHEART_NEAR_ME")))
	else
		self:_showStates()
	end
end


------------------------------------------------------------------------------- Genres

function _showGenres(self)
	local window, menu = self:_window(self:string("IHEART_GENRES"))
	self:tieAndShowWindow(window)
	self:_json("/api/v2/content/liveStationGenres?countryCode=US", function(data)
		local items = {}
		for _, hit in ipairs(data and type(data.hits) == "table" and data.hits or {}) do
			local count = tonumber(hit.count) or 0
			if hit.id and tonumber(hit.id) ~= 0 and count > 0 and trim(hit.name) ~= "" then
				local id, name = tostring(hit.id), trim(hit.name)
				items[#items + 1] = {
					text = name .. "  (" .. tostring(count) .. ")", sound = "WINDOWSHOW",
					callback = function()
						self:_showStations(name, "genreId=" .. urlEncode(id))
					end,
				}
			end
		end
		table.sort(items, function(a, b)
			return string.lower(a.text) < string.lower(b.text)
		end)
		self:_result("genres: " .. tostring(#items))
		if #items == 0 then
			items[1] = { text = self:string("IHEART_FAILED"), style = "item_no_arrow" }
		end
		menu:setItems(items)
	end)
end


------------------------------------------------------------------------------- text entry (the wheel, as the stock Wi-Fi key screen)

-- (named _textEntry: every applet object already has a field "_entry", its own registration, which a function of
-- that name cannot replace)
function _textEntry(self, titleToken, initial, onDone)
	local window = Window("input", self:string(titleToken), 'setuptitle')
	window:setAllowScreensaver(false)
	local value = Textinput.textValue(initial or "", 1, 60)
	local textinput = Textinput("textinput", value,
		function(widget, entered)
			entered = trim(entered)
			if #entered < 1 then
				return false
			end
			widget:playSound("WINDOWSHOW")
			onDone(entered)
			return true
		end,
		self:string("IHEART_CHARS_SEARCH")
	)
	local backspace = Keyboard.backspace()
	local group = Group('keyboard_textinput', { textinput = textinput, backspace = backspace })
	window:addWidget(group)
	window:addWidget(Keyboard('keyboard', 'qwerty', textinput))
	window:focusWidget(group)
	self:tieAndShowWindow(window)
	return window
end


------------------------------------------------------------------------------- iHeartRadio's own search

-- iHeart's search answers with station numbers and names, without stream addresses
function _searchIheart(self, text, callback)
	self:_json("/api/v3/search/all?keywords=" .. urlEncode(text) .. "&maxRows=" .. tostring(SEARCH_ROWS)
		.. "&startIndex=0&bundle=false&countryCode=US&station=true&artist=false&track=false&playlist=false"
		.. "&podcast=false&album=false", function(data)
		local found = {}
		local stations = data and type(data.results) == "table" and data.results.stations
		for _, hit in ipairs(type(stations) == "table" and stations or {}) do
			if hit.id and trim(hit.name) ~= "" then
				found[#found + 1] = { id = tostring(hit.id), name = trim(hit.name), description = trim(hit.description),
					call = trim(hit.callLetters), freq = trim(hit.frequency), image = hit.imageUrl }
			end
		end
		callback(found, data == nil)
	end)
end


function _showSearchResults(self, text)
	self.lastSearch = text
	local window, menu = self:_window(tostring(self:string("IHEART_SEARCH")) .. ": " .. text)
	self:tieAndShowWindow(window)
	self:_searchIheart(text, function(found, failed)
		local items = {}
		for _, hit in ipairs(found) do
			local chosen = hit
			local second = hit.description
			if hit.freq ~= "" then
				second = hit.freq .. "  " .. second
			end
			items[#items + 1] = {
				text = hit.name, sound = "SELECT",
				style = "item_no_arrow",
				callback = function()
					self:_playById(chosen.id)
				end,
			}
		end
		self:_result("isearch '" .. text .. "': " .. tostring(#items) .. " rows"
			.. (found[1] and (", first: " .. found[1].name) or ""))
		if #items == 0 then
			items[1] = { text = self:string(failed and "IHEART_FAILED" or "IHEART_NOTHING"), style = "item_no_arrow" }
		end
		menu:setItems(items)
	end)
end


function _search(self)
	self:_textEntry("IHEART_SEARCH", self.lastSearch or "", function(text)
		self:_showSearchResults(text)
	end)
end


------------------------------------------------------------------------------- the Live Radio search: three sources, one list

local function callSign(name, given)
	local call = string.match(string.upper(trim(given)), "^([KW]%u%u%u?)")
	if call then
		return call
	end
	for token in string.gmatch(" " .. tostring(name or "") .. " ", "[^%w]([KW]%u%u%u?)%f[^%w]") do
		if not NOT_CALLS[token] then
			return token
		end
	end
	return nil
end


local function frequencyOf(name, given)
	local freq = string.match(trim(given), "^(%d+%.?%d*)$") or string.match(tostring(name or ""), "(%d%d%d?%.%d)")
	return freq
end


local function wholeName(name)
	return (string.gsub(string.lower(tostring(name or "")), "[^%w]+", ""))
end


-- two rows are one station when their call signs agree and their frequencies do not differ, or, with no call sign
-- on one of them, when their whole names are equal
local function sameStation(a, b)
	if a.call and b.call then
		return a.call == b.call and (not a.freq or not b.freq or a.freq == b.freq)
	end
	return #a.key >= 4 and a.key == b.key
end


local SOURCE_ORDER = { "iheart", "radiobrowser", "tunein", "siriusxm" }      -- which source's stream is played when a row has several
local SOURCE_NAME = { iheart = "iHeartRadio", radiobrowser = "Radio Browser", tunein = "TuneIn", siriusxm = "SiriusXM" }
local SOURCE_PICTURE = { iheart = "iheart_icon.png", radiobrowser = "radiobrowser_icon.png", tunein = "tunein_icon.png" }


-- a row's picture: the source's file in this applet's folder; SiriusXM's own tile from its folder
local function sourcePicture(source)
	if source ~= "siriusxm" then
		return picture(SOURCE_PICTURE[source])
	end
	local icon
	pcall(function()
		local image = Surface:loadImage("applets/SiriusXM/sxm_icon.png")
		if image then
			icon = Icon("icon")
			icon:setValue(image)
		end
	end)
	return icon
end


-- The SiriusXM applet, only on a radio where it is installed and a SiriusXM sign-in is stored:
-- SiriusXM's channels in the Live Radio search. Anywhere else nil, and the search is the
-- three sources it was.
local function siriusXM()
	local found
	pcall(function()
		if not appletManager:hasApplet("SiriusXM") then
			return
		end
		local applet = appletManager:loadApplet("SiriusXM")
		if type(applet) == "table" and type(applet._storedUser) == "function" and type(applet._get) == "function"
			and type(applet._parseChannels) == "function" and type(applet._matching) == "function"
			and type(applet._play) == "function" and applet:_storedUser() then
			found = applet
		end
	end)
	return found
end


function _showLiveSearch(self, text)
	self.lastLiveSearch = text
	local window, menu = self:_window(tostring(self:string("IHEART_SEARCH")) .. ": " .. text, "icon_list")
	self:tieAndShowWindow(window)
	self.searchRun = (self.searchRun or 0) + 1
	local run = self.searchRun
	local wanted = string.lower(text)
	local sxm = siriusXM()
	local found, waiting, counts = {}, sxm and 4 or 3, {}

	local function render()
		if run ~= self.searchRun then
			return
		end
		table.sort(found, function(a, b)
			if a.rank ~= b.rank then
				return a.rank < b.rank
			end
			return a.lower < b.lower
		end)
		local items = {}
		for index, row in ipairs(found) do
			if index > 60 then
				break
			end
			local names, best = {}, nil
			for _, source in ipairs(SOURCE_ORDER) do
				if row.play[source] then
					best = best or source
					names[#names + 1] = SOURCE_NAME[source]
				end
			end
			local second = table.concat(names, " + ")
			if row.detail and row.detail ~= "" then
				second = second .. "  " .. row.detail
			end
			local play = row.play[best]
			items[#items + 1] = {
				text = row.name .. "\n" .. second, icon = sourcePicture(best), sound = "SELECT",
				style = "item_no_arrow", callback = play,
			}
		end
		if waiting > 0 then
			items[#items + 1] = { text = self:string("IHEART_SEARCHING"), style = "item_no_arrow" }
		elseif #items == 0 then
			items[1] = { text = self:string("IHEART_NOTHING"), style = "item_no_arrow" }
		end
		menu:setItems(items)
		if waiting == 0 then
			local line = "search '" .. text .. "': " .. tostring(#found) .. " rows from iheart " .. tostring(counts.iheart or "-")
				.. ", radiobrowser " .. tostring(counts.radiobrowser or "-") .. ", tunein " .. tostring(counts.tunein or "-")
				.. ", siriusxm " .. tostring(counts.siriusxm or "-")
			for index = 1, 6 do
				if found[index] then
					local names = {}
					for _, source in ipairs(SOURCE_ORDER) do
						if found[index].play[source] then
							names[#names + 1] = source
						end
					end
					line = line .. " | " .. found[index].name .. " [" .. table.concat(names, "+") .. "]"
				end
			end
			log:info("IHeartRadio: ", line)
			self:_result(line)
		end
	end

	-- `alone`: a row that is never joined with another source's (a SiriusXM channel is not a broadcast station,
	-- whatever its name)
	local function add(source, name, detail, play, call, freq, alone)
		name = trim(name)
		if name == "" then
			return
		end
		local row = { name = name, lower = string.lower(name), key = wholeName(name), call = callSign(name, call),
			freq = frequencyOf(name, freq), detail = trim(detail), play = {}, alone = alone }
		for _, other in ipairs(found) do
			if not alone and not other.alone and sameStation(other, row) then
				if not other.play[source] then
					other.play[source] = play
				end
				other.call = other.call or row.call
				other.freq = other.freq or row.freq
				if other.detail == "" then
					other.detail = row.detail
				end
				return
			end
		end
		row.play[source] = play
		-- the name itself, then names that begin with the text, then names that hold it; names that do not hold
		-- it at all go last (iHeart's search is loose)
		row.rank = (row.lower == wanted and 0) or (string.sub(row.lower, 1, #wanted) == wanted and 1)
			or (string.find(row.lower, wanted, 1, true) and 2) or 3
		found[#found + 1] = row
	end

	local function arrived(source, count)
		if run ~= self.searchRun then
			return
		end
		counts[source] = count
		waiting = waiting - 1
		render()
	end

	local radio = self:_radio()

	-- iHeartRadio
	self:_searchIheart(text, function(hits, failed)
		for _, hit in ipairs(hits) do
			local chosen = hit
			add("iheart", hit.name, hit.description, function()
				self:_playById(chosen.id)
			end, hit.call, hit.freq)
		end
		arrived("iheart", failed and "failed" or #hits)
	end)

	-- Radio Browser: Standalone Radio's own search over the country's file kept on the radio
	local okBrowser, problemBrowser = pcall(function()
		local directory = radio.radioBrowser:loadCache(radio:_selectedCountryCode())
		local started = radio.radioBrowser:searchAsync(directory, text, SEARCH_ROWS, function(matches, err)
			for _, station in ipairs(matches or {}) do
				local chosen = station
				add("radiobrowser", station.name, station.tags, function()
					radio:_playStation(chosen)
				end)
			end
			arrived("radiobrowser", matches and #matches or ("failed: " .. tostring(err)))
		end)
		if started == false and not directory then
			-- searchAsync has already called back with its reason
		end
	end)
	if not okBrowser then
		log:warn("IHeartRadio: Radio Browser search could not start: ", tostring(problemBrowser))
		arrived("radiobrowser", "failed")
	end

	-- TuneIn: its own search address through Standalone Radio's client, stations only
	local okTuneIn, problemTuneIn = pcall(function()
		local client = radio.opmlClients.tunein
		local url = string.gsub(client:searchUrl(), "{QUERY}", function()
			return urlEncode(text)
		end) .. "&types=station"
		client:fetchDirectory(url, function(directory, err)
			local count = 0
			local function collect(entries)
				for _, entry in ipairs(entries or {}) do
					local unavailable = type(entry.metadata) == "table" and entry.metadata.key == "unavailable"
					if entry.type == "audio" and entry.url and not unavailable and count < SEARCH_ROWS
						and not string.find(tostring(entry.title), "Not Supported", 1, true) then
						local station = client:toStation(entry)
						if station then
							count = count + 1
							add("tunein", entry.title, entry.subtext, function()
								radio:_playStation(station)
							end)
						end
					end
					if entry.children then
						collect(entry.children)
					end
				end
			end
			if directory then
				collect(directory.children)
			end
			arrived("tunein", directory and count or ("failed: " .. tostring(err)))
		end)
	end)
	if not okTuneIn then
		log:warn("IHeartRadio: TuneIn search could not start: ", tostring(problemTuneIn))
		arrived("tunein", "failed")
	end

	-- SiriusXM (build 0.1.17): the channels whose name holds the text or whose number begins with it (the applet's
	-- own search rule, _matching), from the list its relay keeps; each a row of its own, played as the applet plays
	-- it. An answer that does not come in 8 s is counted as none, so "Searching" never stays.
	if sxm then
		local answered = false
		local function done(count)
			if not answered then
				answered = true
				arrived("siriusxm", count)
			end
		end
		local guard = Timer(8000, function()
			done("no answer")
		end, true)
		guard:start()
		local okSxm, problemSxm = pcall(function()
			sxm:_get("/channels", function(body, err)
				-- An answer that comes after the 8 s still adds its channels. The helper's first
				-- answer after a start can take 12 s (its sign-in, then a channel list of 4.8 MB);
				-- without this the search would show no SiriusXM channel at all.
				local late = answered
				if late and (run ~= self.searchRun or not body) then
					return
				end
				guard:stop()
				if not body then
					done("failed: " .. tostring(err))
					return
				end
				local count = 0
				for _, channel in ipairs(sxm._matching({ channels = sxm:_parseChannels(body) }, text)) do
					if count >= SEARCH_ROWS then
						break
					end
					count = count + 1
					local chosen = channel
					local label = channel.name
					if (tonumber(channel.number) or 9999) < 9999 then
						label = tostring(channel.number) .. "  " .. channel.name
					end
					add("siriusxm", label, type(channel.categories) == "table" and channel.categories[1] or "", function()
						sxm:_play(chosen)
					end, nil, nil, true)
				end
				if late then
					counts.siriusxm = count
					log:info("IHeartRadio: SiriusXM answered after the wait; ", tostring(count), " channels added")
					render()
				else
					done(count)
				end
			end)
		end)
		if not okSxm then
			log:warn("IHeartRadio: SiriusXM search could not start: ", tostring(problemSxm))
			guard:stop()
			done("failed")
		end
	end
end


-- the Search row of the Live Radio list
function liveSearch(self)
	self:_textEntry("IHEART_SEARCH", self.lastLiveSearch or "", function(text)
		self:_showLiveSearch(text)
	end)
end


------------------------------------------------------------------------------- the applet's own list

function menu(self)
	local window = Window("icon_list", self:string("IHEARTRADIO"))
	local list = SimpleMenu("menu")
	list:addItem({
		text = self:string("IHEART_NEAR_ME"), icon = picture("pin_icon.png"), sound = "WINDOWSHOW",
		callback = function()
			self:_nearMe()
		end,
	})
	list:addItem({
		text = self:string("IHEART_GENRES"), icon = picture("genres_icon.png"), sound = "WINDOWSHOW",
		callback = function()
			self:_showGenres()
		end,
	})
	list:addItem({
		text = self:string("IHEART_SEARCH"), icon = picture("search_icon.png"), sound = "WINDOWSHOW",
		callback = function()
			self:_search()
		end,
	})
	window:addWidget(list)
	self:tieAndShowWindow(window)
	return window
end
