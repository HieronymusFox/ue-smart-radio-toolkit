-- IHeartRadioMeta.lua - puts the rows "Search" and "iHeartRadio" into the Live Radio list at boot, and has iHeartRadio's titles read as artist and title
local oo = require("loop.simple")
local io = require("io")
local os = require("os")
local string = require("string")

local AppletMeta = require("jive.AppletMeta")
local Icon = require("jive.ui.Icon")
local Surface = require("jive.ui.Surface")
local Timer = require("jive.ui.Timer")

local pcall, tostring, type, tonumber, ipairs, pairs = pcall, tostring, type, tonumber, ipairs, pairs
local require, collectgarbage, error = require, collectgarbage, error
local math = require("math")
local appletManager = appletManager

-- the test hook's flag file is the SiriusXM applet's (one switch for both); see its Meta file
local TESTHOOK = "/etc/squeezeplay/userpath/SiriusXM/testhook"
local function hookOn()
	local f = io.open(TESTHOOK, "r")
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

module(...)
oo.class(_M, AppletMeta)


function jiveVersion(self)
	return 1, 1
end


function defaultSettings(self)
	return {}
end


local function trim(text)
	return (string.gsub(tostring(text or ""), "^%s*(.-)%s*$", "%1"))
end


-- iHeart's own stream host sends its titles in two forms of its own:
--   title="<song>",artist="<artist>",url="song_spot=..."
--   <artist> - text="<song>" song_spot="M" MediaBaseId="..." ...               (a song)
--   <slogan> - text="<station>" song_spot="T" MediaBaseId="0" ...              (the same form between songs)
-- For a station of ours a song becomes "Artist - Title", the form every other station sends. With no song
-- (talk, adverts, the station naming itself) the title is the station's slogan, or its name. Any other title
-- (StreamTheWorld's plain "Artist - Title") is left as it is. Returns the text, and whether it names a song.
local function cleanTitle(station, title)
	if type(station) ~= "table" or station.source ~= "iheart" or type(title) ~= "string" then
		return title, true
	end
	local function noSong()
		local slogan = trim(station.description)
		return slogan ~= "" and slogan or (station.name or ""), false
	end
	local song = string.match(title, 'title="(.-)",artist="')
	local artist
	if song then
		artist = string.match(title, ',artist="(.-)",url="') or string.match(title, ',artist="(.-)"') or ""
	else
		local before, text, spot = string.match(title, '^(.-) %- text="(.-)" song_spot="(%a*)"')
		if not text then
			if string.find(title, 'song_spot="', 1, true) or string.find(title, 'MediaBaseId="', 1, true) then
				return noSong()
			end
			return title, true
		end
		if spot ~= "M" or trim(text) == trim(station.name) then
			return noSong()
		end
		song, artist = text, before
	end
	song, artist = trim(song), trim(artist)
	if song == "" then
		return noSong()
	end
	if artist == "" then
		return song, true
	end
	return artist .. " - " .. song, true
end

local function rowPicture(name)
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


-- iHeartRadio's part in Standalone Radio, registered with it (StandaloneRadioApplet.lua, registerListRows and
-- registerSource). Without this applet its list and its titles are as they were. Returns true once both are
-- registered.
local function arrange(meta)
	local radio = appletManager:getAppletInstance("StandaloneRadio")
	if type(radio) ~= "table" or type(radio.registerListRows) ~= "function"
		or type(radio.registerSource) ~= "function" then
		return false                                  -- not loaded yet; tried again
	end
	-- The two rows, asked for at every rebuild of the list. The order: My Radio Stations, Search, iHeartRadio,
	-- TuneIn, Radio Browser, RadioFeeds UK & Ireland; Standalone Radio gives its own rows their weights and pictures.
	radio:registerListRows("iheart", function()
		return {
			{
				text = meta:string("IHEART_SEARCH"), icon = rowPicture("search_icon.png"), sound = "WINDOWSHOW",
				weight = 0,
				callback = function()
					appletManager:loadApplet("IHeartRadio"):liveSearch()
				end,
			},
			{
				text = meta:string("IHEARTRADIO"), icon = rowPicture("iheart_icon.png"), sound = "WINDOWSHOW",
				weight = 1,
				callback = function()
					appletManager:loadApplet("IHeartRadio"):menu()
				end,
			},
		}
	end)
	log:info("IHeartRadio: the rows Search and iHeartRadio go into the Live Radio list")
	-- The titles, read as artist and title (cleanTitle); the song's picture from iHeart itself
	-- (IHeartRadioApplet.lua, _trackPicture), Standalone Radio's lookup only when iHeart has none; no song,
	-- no picture asked for.
	radio:registerSource("iheart", {
		cleanTitle = cleanTitle,
		picture = function(station, title, generation, isSong, lookup)
			if not isSong then
				return                                -- no song: nothing to look a picture up for
			end
			local ok, problem = pcall(function()
				appletManager:loadApplet("IHeartRadio"):_trackPicture(station, title, function(url)
					if url then
						radio.baseNowPlaying:updateTrackArtwork(url, station, generation, title)
					else
						lookup(title)
					end
				end)
			end)
			if not ok then
				log:warn("IHeartRadio: the song's picture was not asked for: ", tostring(problem))
				lookup(title)
			end
		end,
	})
	log:info("IHeartRadio: iHeart's titles are read as artist and title")
	return true
end


function registerApplet(meta)
	-- Standalone Radio registers at its own moment, so the arrangement is tried every 5 s for the boot's first
	-- two minutes and stops once it holds.
	pcall(function()
		local tries = 0
		local timer
		timer = Timer(5000, function()
			tries = tries + 1
			local ok, done = pcall(arrange, meta)
			if not ok then
				log:warn("IHeartRadio: the Live Radio rows failed: ", tostring(done))
			end
			if (ok and done) or tries >= 24 then
				timer:stop()
			end
		end)
		timer:start()
		meta.arrangeTimer = timer
	end)

	-- Remote commands, only when the test hook's flag file exists at boot (otherwise nothing here runs): every 2 s a
	-- command left in /tmp/ih_cmd is taken and done. What each shows is also written, one line, to /tmp/ih_result.
	--   open             shows iHeartRadio's own list     | states          shows the state list
	--   market <id>      shows that city's stations       | genres          shows the genre list
	--   genre <id>       shows that genre's stations      | play <id>       plays the station of that number
	--   isearch <text>   iHeartRadio's own search         | search <text>   the Live Radio search (three sources)
	--   url <codec> <hls|plain|hls-episode|plain-episode> <address>   plays any address ("-episode" = one finite
	--                    track, played out and then stopped)
	pcall(function()
		if not hookOn() then
			return
		end
		local timer = Timer(2000, function()
			local c = io.open("/tmp/ih_cmd", "r")
			if not c then
				return
			end
			local line = c:read("*l") or ""
			c:close()
			os.remove("/tmp/ih_cmd")
			local ok, problem = pcall(function()
				local applet = appletManager:loadApplet("IHeartRadio")
				local word, rest = string.match(line, "^(%S+)%s*(.-)%s*$")
				if word == "open" then
					applet:menu()
				elseif word == "states" then
					applet:_showStates()
				elseif word == "genres" then
					applet:_showGenres()
				elseif word == "market" and tonumber(rest) then
					applet:_showMarket(rest, "City " .. rest)
				elseif word == "genre" and tonumber(rest) then
					applet:_showStations("Genre " .. rest, "genreId=" .. rest)
				elseif word == "play" and tonumber(rest) then
					applet:_playById(rest)
				elseif word == "url" and rest ~= "" then
					-- url <codec> <kind> <address>: plays any address through Standalone Radio's player. Kinds: hls, plain,
					-- and hls-episode, plain-episode for one finite track (Standalone Radio's "episode": the end of the
					-- transfer lets the audio play out and the player then stops; it does not reconnect)
					local codec, kind, address = string.match(rest, "^(%S+)%s+(%S+)%s+(%S+)$")
					if not address or not string.match(address, "^https?://") then
						error("url wants: <codec> <hls|plain|hls-episode|plain-episode> <address>")
					end
					applet:_play({ id = "test:url", stationuuid = "test-url", name = "Test address", url = address,
						source = "test", tags = "test", provider = "test", providerId = "url", codec = codec,
						hls = (string.match(kind, "^hls") and true) or nil,
						episode = (string.match(kind, "%-episode$") and true) or nil, codecChecked = true })
				elseif word == "isearch" and rest ~= "" then
					applet:_showSearchResults(rest)
				elseif word == "search" and rest ~= "" then
					applet:_showLiveSearch(rest)
				elseif word == "opml" and rest ~= "" then
					-- opml <address>: opens a TuneIn directory list in Standalone Radio's browser, as a press on it would
					local radio = appletManager:loadApplet("StandaloneRadio")
					radio:_getOpmlNavigator("tunein"):open(rest, "Hook test")
				elseif word == "hold" and tonumber(rest) then
					-- a long press on row n of the first list of the window on top (its hold action)
					local Framework = require("jive.ui.Framework")
					local function listIn(widget, depth)
						if type(widget) ~= "table" or depth > 6 then
							return nil
						end
						if type(widget.items) == "table" and type(widget.numItems) == "function" then
							return widget
						end
						if type(widget.widgets) == "table" then
							for _, child in pairs(widget.widgets) do
								local found = listIn(child, depth + 1)
								if found then
									return found
								end
							end
						end
						return nil
					end
					local list = listIn(Framework.windowStack[1], 0)
					local item = list and list.items[tonumber(rest)]
					if not item or type(item.cmCallback) ~= "function" then
						error("no row " .. rest .. " with a hold action")
					end
					item.cmCallback(nil, item)
				elseif word == "mem" then
					-- the interface's own memory (Lua), in KB, after a full collection
					collectgarbage("collect")
					local r = io.open("/tmp/ih_result", "a")
					if r then
						r:write(os.date("%H:%M:%S"), " mem ", tostring(math.floor(collectgarbage("count"))), " KB ", rest, "\n")
						r:close()
					end
				else
					error("not a command: " .. line)
				end
			end)
			local r = io.open("/tmp/ih_result", "a")
			if r then
				r:write(os.date("%H:%M:%S"), " command '", line, "' ", ok and "taken" or ("FAILED: " .. tostring(problem)), "\n")
				r:close()
			end
		end)
		timer:start()
		meta.hookTimer = timer
	end)
end
