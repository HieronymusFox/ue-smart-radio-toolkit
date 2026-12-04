-- BandcampApplet.lua - Bandcamp on the radio with no account: Discover by genre (best-selling, new arrivals,
-- surprise me), Bandcamp Weekly, Search, artist pages and My Presets, read through the native helper `bcrelay` on
-- 127.0.0.1:17894; an album, or a list of albums, played track after track through Standalone Radio's `episode`
-- player. The audio is each track's own MP3 (128 kbit/s) from Bandcamp, played directly; the helper only gives the
-- address. Built on the SoundCloud applet's play loop (itself LiveOne's).

local pairs, ipairs, tonumber, tostring, type, pcall = pairs, ipairs, tonumber, tostring, type, pcall
local package = package

local oo = require("loop.simple")
local io = require("io")
local math = require("math")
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

local function hookOn()
	local f = io.open("/etc/squeezeplay/userpath/SiriusXM/testhook", "r")
	if f then
		f:close()
		return true
	end
	return false
end
local log = require("jive.utils.log").logger(hookOn() and "Bandcamp" or "applet.Bandcamp")
if hookOn() then
	pcall(function()
		log:setLevel("info")
	end)
end

local appletManager = appletManager
local jnt = jnt

local HELPER_HOST, HELPER_PORT = "127.0.0.1", 17894
-- the app's version number (shown under Settings, About)
local VERSION = "0.1.2"
local HELPER = "/usr/share/jive/applets/Bandcamp/bcrelay"
local CA = "/usr/share/jive/applets/StandaloneBase/cacert.pem"
local HELPER_PID = "/tmp/bcrelay.pid"
local NO_INHERIT = "for f in /proc/$$/fd/*; do f=${f##*/}; case $f in 0|1|2) ;; *) eval \"exec $f>&-\" 2>/dev/null ;; esac; done; "

-- Discover's genres as Bandcamp's website lists them, with the names its interface takes
local GENRES = {
	{ "All genres", "" }, { "Electronic", "electronic" }, { "Rock", "rock" }, { "Metal", "metal" },
	{ "Alternative", "alternative" }, { "Hip-Hop/Rap", "hip-hop-rap" }, { "Experimental", "experimental" },
	{ "Punk", "punk" }, { "Folk", "folk" }, { "Pop", "pop" }, { "Ambient", "ambient" }, { "Soundtrack", "soundtrack" },
	{ "World", "world" }, { "Jazz", "jazz" }, { "Acoustic", "acoustic" }, { "Funk", "funk" }, { "R&B/Soul", "r-b-soul" },
	{ "Devotional", "devotional" }, { "Classical", "classical" }, { "Reggae", "reggae" }, { "Podcasts", "podcasts" },
	{ "Country", "country" }, { "Spoken Word", "spoken-word" }, { "Comedy", "comedy" }, { "Blues", "blues" },
	{ "Kids", "kids" }, { "Audiobooks", "audiobooks" }, { "Latin", "latin" },
}
-- shown with All genres first, the others by name
do
	local all = table.remove(GENRES, 1)
	table.sort(GENRES, function(a, b)
		return string.lower(a[1]) < string.lower(b[1])
	end)
	table.insert(GENRES, 1, all)
end

local state = package.loaded["applets.Bandcamp._state"]
if not state then
	state = {}
	package.loaded["applets.Bandcamp._state"] = state
end


module(..., Framework.constants)
oo.class(_M, Applet)


local function trim(text)
	return (string.gsub(tostring(text or ""), "^%s*(.-)%s*$", "%1"))
end


local function urlEncode(text)
	return (string.gsub(tostring(text or ""), "([^%w%-_%.~])", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end


local function picture(path)
	local icon
	pcall(function()
		local image = Surface:loadImage(path)
		if image then
			icon = Icon("icon")
			icon:setValue(image)
		end
	end)
	return icon
end


-- a menu row's icon: the applet's own file, or the same picture in the SiriusXM applet's folder
local function menuIcon(name)
	for _, folder in ipairs({ "Bandcamp", "SiriusXM" }) do
		local f = io.open("/usr/share/jive/applets/" .. folder .. "/" .. name, "r")
		if f then
			f:close()
			return picture("applets/" .. folder .. "/" .. name)
		end
	end
	return nil
end


local function minutes(seconds)
	seconds = math.floor(tonumber(seconds) or 0)
	if seconds <= 0 then
		return ""
	end
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end


function _message(self, token, duration)
	local text = self:string(token)
	local popup = Popup("popup", text)
	popup:addWidget(Label("text", text))
	popup:show()
	Timer(duration or 3000, function()
		popup:hide()
	end, true):start()
end


function _later(self, milliseconds, action)
	Timer(milliseconds, action, true):start()
end


function _showWaiting(self, token)
	self:_hideWaiting()
	local popup = Popup("waiting_popup")
	popup:addWidget(Icon("icon_connecting"))
	popup:addWidget(Label("text", self:string(token)))
	popup:show()
	self.waiting = popup
end


function _hideWaiting(self)
	if self.waiting then
		pcall(function()
			self.waiting:hide()
		end)
		self.waiting = nil
	end
end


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
	local f = io.open("/tmp/bc_result", "a")
	if f then
		f:write(os.date("%H:%M:%S"), " ", tostring(text), "\n")
		f:close()
	end
end


------------------------------------------------------------------------------- the helper

local function helperPid()
	local f = io.open(HELPER_PID, "r")
	if not f then
		return nil
	end
	local pid = tonumber(f:read("*l") or "")
	f:close()
	if not pid or pid <= 1 then
		return nil
	end
	local c = io.open("/proc/" .. tostring(pid) .. "/cmdline", "r")
	if not c then
		return nil
	end
	local line = c:read(256) or ""
	c:close()
	if string.find(line, "bcrelay", 1, true) then
		return pid
	end
	return nil
end


local function uptime()
	local f = io.open("/proc/uptime", "r")
	if not f then
		return nil
	end
	local seconds = tonumber(string.match(f:read("*l") or "", "^(%d+)"))
	f:close()
	return seconds
end


-- Start the helper (never in a boot's first two minutes; at most once in 20 s), as SoundCloud's and LiveOne's
function _ensureHelper(self)
	local up = uptime()
	if not up or up < 120 then
		return false
	end
	if helperPid() then
		return true
	end
	if state.startedAt and os.time() - state.startedAt < 20 then
		return true
	end
	local f = io.open(HELPER, "r")
	if not f then
		return false
	end
	f:close()
	state.startedAt = os.time()
	log:info("Bandcamp: starting the helper")
	-- (the helper writes its own number to HELPER_PID once it listens; a second start finds the port taken and ends)
	os.execute("(" .. NO_INHERIT .. "nice -n 10 '" .. HELPER .. "' --serve --ca '" .. CA
		.. "' --port " .. tostring(HELPER_PORT) .. " --pidfile " .. HELPER_PID .. " </dev/null >> /tmp/bcrelay.log 2>&1 &)")
	return true
end


-- one GET to the helper; the callback gets (decoded table) or (nil, reason, nothingAnswered), once
function _ask(self, path, callback, patience)
	local done = false
	local http
	local function finish(data, reason, silent)
		if done then
			return
		end
		done = true
		pcall(function()
			http:close()
		end)
		callback(data, reason, silent)
	end
	local guard = Timer(patience or 30000, function()
		finish(nil, "no answer", false)
	end, true)
	guard:start()
	local request = RequestHttp(function(body, err)
		if err then
			guard:stop()
			self:_ensureHelper()
			finish(nil, tostring(err), true)
		elseif body ~= nil then
			guard:stop()
			if not json then
				finish(nil, "no json")
				return
			end
			local ok, data = pcall(function()
				return json.decode(body)
			end)
			if not ok or type(data) ~= "table" then
				finish(nil, "not JSON")
			elseif data.error then
				finish(nil, tostring(data.error))
			else
				finish(data)
			end
		end
	end, 'GET', path, { headers = { ["Accept"] = "application/json", ["Connection"] = "close" } })
	http = SocketHttp(jnt, HELPER_HOST, HELPER_PORT, "bandcamp")
	http:fetch(request)
end


function _askPatient(self, path, callback, patience)
	local tries = 0
	local function go()
		self:_ask(path, function(data, reason, silent)
			if not data and silent and tries < 10 then
				tries = tries + 1
				self:_later(2000, go)
				return
			end
			callback(data, reason)
		end, patience)
	end
	go()
end


------------------------------------------------------------------------------- the forward button

function _skipListener(self)
	if state.skipHandle then
		return
	end
	local function press()
		local skip = state.skip
		if type(skip) == "function" then
			local ok, taken = pcall(skip)
			if ok and taken then
				return EVENT_CONSUME
			end
		end
		return EVENT_UNUSED
	end
	state.skipHandle = Framework:addActionListener("jump_fwd", state, press, -100)
	state.skipKeyHandle = Framework:addListener(EVENT_KEY_PRESS, function(event)
		if event:getKeycode() ~= KEY_FWD then
			return EVENT_UNUSED
		end
		return press()
	end, -100)
end


function _skip(self)
	local skip = state.skip
	if type(skip) ~= "function" then
		return false
	end
	local ok, taken = pcall(skip)
	return (ok and taken) and true or false
end


------------------------------------------------------------------------------- playing

function _nextTrack(self, sid, last, callback)
	self:_ask("/next?sid=" .. urlEncode(sid) .. "&last=" .. urlEncode(last or ""), callback, 45000)
end


-- play (station = { sid, name }): its first (or chosen) track, then the next at each track's end
function _play(self, station)
	local radio = self:_radio()
	if not radio or type(radio._playStation) ~= "function" then
		self:_message("BANDCAMP_NO_PLAYER")
		return
	end
	state.gen = (state.gen or 0) + 1
	local gen = state.gen
	self:_showWaiting("BANDCAMP_LOADING")
	self:_result("play " .. tostring(station.name) .. " sid=" .. tostring(station.sid))
	local player = radio.streamPlayer
	local okHold = pcall(function()
		local held = player:hold()
		radio.baseNowPlaying:activate({
			id = "bandcamp:" .. station.sid, stationuuid = "bandcamp-" .. urlEncode(station.sid),
			providerId = station.sid, name = station.name, episode = true,
			source = "bandcamp", provider = "bandcamp", tags = "Bandcamp",
		}, held)
	end)
	local heldGen = type(player) == "table" and player.stationGeneration or nil
	if okHold then
		self:_later(2500, function()
			if gen == state.gen then
				self:_hideWaiting()
			end
		end)
	end
	local tries = 0
	local ask
	ask = function()
		self:_nextTrack(station.sid, "", function(track, reason, silent)
			if gen ~= state.gen then
				self:_hideWaiting()
				return
			end
			if not track and silent and tries < 15 then
				tries = tries + 1
				self:_later(2000, ask)
				return
			end
			self:_hideWaiting()
			if not track or type(track.url) ~= "string" then
				log:warn("Bandcamp: no track for ", tostring(station.name), ": ", tostring(reason))
				self:_result("first track FAILED " .. tostring(reason))
				pcall(function()
					if player.stationGeneration == heldGen and not player.playbackActive then
						radio.baseNowPlaying:release()
					end
				end)
				self:_message("BANDCAMP_NOTHING_TO_PLAY", 4000)
				return
			end
			if heldGen ~= nil and player.stationGeneration ~= heldGen then
				return
			end
			self:_playTrack(radio, station, track, gen)
		end)
	end
	ask()
end


-- hand one track (or a Weekly show) to Standalone Radio as an episode: its MP3 plays out and the player stops
function _playTrack(self, radio, station, track, gen, following)
	local id = "bandcamp:" .. station.sid
	state.trackCount = (state.trackCount or 0) + 1
	local art = (type(track.art) == "string" and string.match(track.art, "^https?://") and track.art) or nil
	local st = {
		id = id, stationuuid = "bandcamp-" .. urlEncode(station.sid) .. "-" .. tostring(state.trackCount),
		providerId = station.sid, name = station.name, url = track.url,
		codec = "mp3", episode = true, codecChecked = true,
		source = "bandcamp", provider = "bandcamp", tags = "Bandcamp",
		trackFields = { title = trim(track.title), artist = trim(track.artist), album = trim(track.album) },
		followOn = following and true or nil,
		episodeTitle = (trim(track.title) ~= "" and trim(track.title)) or nil,
		podcast = (trim(track.artist) ~= "" and trim(track.artist)) or nil,
		-- (a show taken up again at `offset` seconds has only the rest of its length left)
		duration_ms = (tonumber(track.tlen) or 0) > (tonumber(track.offset) or 0)
			and (tonumber(track.tlen) - (tonumber(track.offset) or 0)) * 1000 or nil,
		favicon = art, remoteLogo = art,
	}
	log:info("Bandcamp: playing a track of ", tostring(station.name))
	local genBefore = type(radio.streamPlayer) == "table" and radio.streamPlayer.stationGeneration or nil
	if not following then
		state.failures = 0
	end
	self:_watchEpisode(radio, station, track, gen, genBefore, st.stationuuid)
	local ok, problem = pcall(function()
		radio:_playStation(st)
	end)
	if not ok then
		if state.watchTimer then
			state.watchTimer:stop()
			state.watchTimer = nil
		end
		state.endHook = nil
		log:warn("Bandcamp: play failed: ", tostring(problem))
		self:_message("BANDCAMP_NO_PLAYER")
		return
	end
	self:_result("handed to the player: " .. tostring(track.tid))
end


-- the title as every other station announces one, "Artist - Title"
local function joined(artist, title)
	artist, title = trim(artist), trim(title)
	if artist ~= "" and title ~= "" then
		return artist .. " - " .. title
	end
	return title
end


-- Follow one track: hand over its title and cover (a Weekly show's, each of its songs' as their times come), ask
-- for the next track 30 s before the end, and play it when the player stops at the clean end; a failed track goes
-- on to the next, two failures in a row stop.
function _watchEpisode(self, radio, station, track, gen, genBefore, uuid)
	if state.watchTimer then
		state.watchTimer:stop()
		state.watchTimer = nil
	end
	local player = radio.streamPlayer
	if type(player) ~= "table" then
		return
	end
	local id = "bandcamp:" .. station.sid
	local tlen = tonumber(track.tlen) or 0
	local marks = type(track.marks) == "table" and track.marks or nil
	local markShown = 0
	-- a Weekly show taken up again after a network fault starts `offset` seconds into the show; lastPos is the place
	-- in the whole show last seen playing (milliseconds)
	local offsetMs = math.floor(tonumber(track.offset) or 0) * 1000
	local lastPos = offsetMs
	local showId = string.match(tostring(track.tid or ""), "^wk(%d+)$")
	local seen, nearEnd, handed = false, false, false
	local nextReady, nextAsked, over = nil, false, false
	-- skipping: Forward was pressed; retryTicks: half seconds to wait before a failed next-track request is made again
	local skipping, retryTicks = false, 0
	local timer
	local function askNext()
		nextAsked = true
		self:_nextTrack(station.sid, track.tid or "", function(nextTrack, reason)
			if gen ~= state.gen then
				return
			end
			self:_result("next track " .. (nextTrack and "ready" or ("none: " .. tostring(reason))))
			if over then
				if nextTrack then
					self:_playTrack(radio, station, nextTrack, gen, true)
				elseif skipping and player.playbackActive then
					-- Forward found no next track: the track goes on playing and the button works again
					over, skipping, nextAsked, retryTicks = false, false, false, 20
					timer:start()
					self:_message("BANDCAMP_ENDED", 2500)
				else
					pcall(function()
						if not player.playbackActive then
							radio.baseNowPlaying:release()
						end
					end)
					self:_message("BANDCAMP_ENDED", 3500)
				end
			elseif nextTrack then
				nextReady = nextTrack
			else
				nextAsked = false
				retryTicks = 10         -- asked again after 5 s, not at the next half second
			end
		end)
	end
	local failHandled = false
	local function trackFailed()
		if over then
			return false
		end
		failHandled, over = true, true
		timer:stop()
		-- a Weekly show (one file of about two hours) goes on from its place, through the helper, up to 5 times
		if showId and lastPos > 0 and (tonumber(track.resumes) or 0) < 5 then
			local again = {}
			for key, value in pairs(track) do
				again[key] = value
			end
			again.offset = math.floor(lastPos / 1000)
			again.resumes = (tonumber(track.resumes) or 0) + 1
			again.url = "http://" .. HELPER_HOST .. ":" .. tostring(HELPER_PORT) .. "/show?id=" .. showId
				.. "&at=" .. tostring(again.offset)
			self:_result("show cut at " .. tostring(again.offset) .. " s; going on from there, time " .. tostring(again.resumes))
			self:_later(1500, function()
				if gen == state.gen then
					self:_playTrack(radio, station, again, gen, true)
				end
			end)
			return true
		end
		state.failures = (state.failures or 0) + 1
		local failures = state.failures
		self:_result("track FAILED in the player, failure " .. tostring(failures) .. " in a row")
		self:_later(20, function()
			if gen ~= state.gen then
				return
			end
			if failures >= 2 then
				state.failures = 0
				pcall(function()
					player:stop()
				end)
				state.gen = state.gen + 1
				state.skip = nil
				pcall(function()
					if not player.playbackActive then
						radio.baseNowPlaying:release()
					end
				end)
				self:_message("BANDCAMP_TRACK_FAILED", 5000)
			elseif nextReady then
				self:_playTrack(radio, station, nextReady, gen, true)
			elseif not nextAsked then
				askNext()
			end
		end)
		return true
	end
	state.endHook = function(stopped, playerState)
		if gen == state.gen and type(stopped) == "table" and stopped.stationuuid == uuid then
			if failHandled then
				return true
			end
			if playerState == "FAILED" then
				return trackFailed()
			end
		end
		if gen ~= state.gen or over or not seen or not nearEnd then
			return false
		end
		if type(stopped) ~= "table" or stopped.id ~= id or not (nextReady or nextAsked) then
			return false
		end
		timer:stop()
		over = true
		self:_result("track over; next track " .. (nextReady and "in hand" or "awaited"))
		if nextReady then
			local nextTrack = nextReady
			self:_later(20, function()
				if gen == state.gen then
					self:_playTrack(radio, station, nextTrack, gen, true)
				end
			end)
		end
		return true
	end
	if type(radio.registerSource) == "function" then
		radio:registerSource("bandcamp", {
			keepStopped = function(st, playerState)
				local hook = state.endHook
				return hook ~= nil and hook(st, playerState) == true
			end,
		})
	end
	pcall(function()
		self:_skipListener()
	end)
	state.skip = function()
		local cur = player.desiredStation
		if gen ~= state.gen or type(cur) ~= "table" or cur.id ~= id then
			return false
		end
		if skipping or over or not seen then
			return true
		end
		skipping, over = true, true
		timer:stop()
		if nextReady then
			self:_playTrack(radio, station, nextReady, gen, true)
			return true
		end
		self:_message("BANDCAMP_NEXT", 1500)
		if not nextAsked then
			askNext()
		end
		return true
	end
	-- the title and cover handed to the player's Now Playing record
	local function announce(cur, title, art)
		pcall(player.callbacks.onMetadata, title, cur, player.stationGeneration)
		pcall(function()
			if art and radio.baseNowPlaying then
				radio.baseNowPlaying:updateTrackArtwork(art, cur, player.stationGeneration, title)
			elseif radio.trackArtwork then
				radio.trackArtwork:lookup(cur, title, player.stationGeneration)
			end
		end)
		self:_result("title handed over [" .. title .. "]")
	end
	local title = joined(track.artist, track.title)
	local art = type(track.art) == "string" and string.match(track.art, "^https?://") and track.art or nil
	timer = Timer(500, function()
		if gen ~= state.gen then
			timer:stop()
			return
		end
		local ok = pcall(function()
			local cur = player.desiredStation
			local ours = type(cur) == "table" and cur.id == id
			if ours and not handed and title ~= "" and type(player.callbacks) == "table"
				and type(player.callbacks.onMetadata) == "function"
				and (player.playbackActive or (genBefore ~= nil and player.stationGeneration ~= genBefore)) then
				handed = true
				announce(cur, title, art)
			end
			if ours and not player.playbackActive and not seen then
				return
			end
			if ours and player.playbackActive then
				if not seen then
					self:_result("seen playing")
					state.failures = 0
				end
				seen = true
				local pos = (tonumber(cur.position_ms) or 0) + offsetMs
				lastPos = pos
				-- a Weekly show: the song now playing in it, by its time in the show
				if marks then
					local now = 0
					for i, mark in ipairs(marks) do
						if type(mark) == "table" and (tonumber(mark.t) or 0) * 1000 <= pos then
							now = i
						end
					end
					if now > 0 and now ~= markShown then
						markShown = now
						local mark = marks[now]
						local markArt = type(mark.art) == "string" and string.match(mark.art, "^https?://") and mark.art or nil
						announce(cur, joined(mark.artist, mark.title), markArt)
					end
				end
				if retryTicks > 0 then
					retryTicks = retryTicks - 1
				end
				if tlen > 45 and pos >= tlen * 1000 - 30000 and not nextAsked and retryTicks == 0 then
					askNext()
				end
				if tlen > 0 and pos >= tlen * 1000 - 8000 then
					nearEnd = true
				end
				return
			end
			if not seen then
				return
			end
			timer:stop()
			if type(cur) == "table" and cur.id ~= id then
				return
			end
			if not nearEnd then
				return
			end
			over = true
			if nextReady then
				self:_playTrack(radio, station, nextReady, gen, true)
			elseif not nextAsked then
				askNext()
			end
		end)
		if not ok then
			timer:stop()
		end
	end)
	state.watchTimer = timer
	timer:start()
end


------------------------------------------------------------------------------- My Presets

function _presets(self)
	local settings = self:getSettings() or {}
	if type(settings.presets) ~= "table" then
		settings.presets = {}
	end
	return settings.presets
end


function _setPreset(self, station, on)
	local presets = self:_presets()
	presets[station.sid] = on and station.name or nil
	self:storeSettings()
	self:_message(on and "BANDCAMP_ADDED" or "BANDCAMP_REMOVED", 1800)
end


function _actions(self, station, extra, onChanged)
	local window = Window("text_list", station.name)
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("BANDCAMP_PLAY"), sound = "WINDOWSHOW",
		callback = function()
			window:hide()
			self:_play(station)
		end,
	})
	for _, item in ipairs(extra or {}) do
		menu:addItem(item)
	end
	local isPreset = self:_presets()[station.sid] ~= nil
	menu:addItem({
		text = self:string(isPreset and "BANDCAMP_REMOVE_PRESET" or "BANDCAMP_ADD_PRESET"), sound = "WINDOWSHOW",
		callback = function()
			self:_setPreset(station, not isPreset)
			window:hide()
			if onChanged then
				onChanged()
			end
		end,
	})
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


------------------------------------------------------------------------------- lists

function _window(self, title)
	local window = Window("text_list", title)
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	menu:setItems({ { text = self:string("BANDCAMP_LOADING"), style = "item_no_arrow" } })
	return window, menu
end


-- a row: an album opens; a track of an album plays the album from it; a song found plays at once; an artist opens
-- their page; a Weekly show plays
function _row(self, item, listSid, listTitle)
	local kind, title, sub = item.k, trim(item.t), trim(item.s)
	local secs = tonumber(item.d) or 0
	if kind == "a" then
		local station = { sid = (listSid ~= "" and (listSid .. "@" .. tostring(item.id))) or item.id, name = title }
		return {
			text = title .. (sub ~= "" and ("\n" .. sub) or ""), sound = "WINDOWSHOW",
			callback = function()
				self:_showList(item.id, title)
			end,
			cmCallback = function()
				local extra = {}
				if listSid ~= "" then
					extra[1] = {
						text = self:string("BANDCAMP_PLAY_FROM_HERE"), sound = "WINDOWSHOW",
						callback = function()
							self:_play({ sid = station.sid, name = listTitle })
						end,
					}
				end
				self:_actions({ sid = item.id, name = title }, extra)
				return EVENT_CONSUME
			end,
		}
	elseif kind == "t" or kind == "s" then
		local station
		if kind == "t" then
			station = { sid = listSid .. "@" .. tostring(item.id), name = listTitle }
		else
			station = { sid = item.id, name = title }
		end
		return {
			text = title .. "\n" .. sub .. (secs > 0 and ("  " .. minutes(secs)) or ""), sound = "SELECT",
			style = "item_no_arrow",
			callback = function()
				self:_play(station)
			end,
			cmCallback = function()
				self:_actions(station)
				return EVENT_CONSUME
			end,
		}
	elseif kind == "u" then
		return {
			text = title .. (sub ~= "" and ("\n" .. sub) or ""), sound = "WINDOWSHOW",
			callback = function()
				self:_showArtist(item.id, title)
			end,
			cmCallback = function()
				self:_actions({ sid = item.id, name = title })
				return EVENT_CONSUME
			end,
		}
	elseif kind == "w" then
		local station = { sid = item.id, name = title }
		return {
			text = title .. (sub ~= "" and ("\n" .. sub) or ""), sound = "SELECT", style = "item_no_arrow",
			callback = function()
				self:_play(station)
			end,
			cmCallback = function()
				self:_actions(station)
				return EVENT_CONSUME
			end,
		}
	end
	return nil
end


function _showList(self, sid, title)
	local window, menu = self:_window(title)
	self:tieAndShowWindow(window)
	self:_askPatient("/list?sid=" .. urlEncode(sid), function(data, reason)
		local rows = {}
		local items = type(data) == "table" and type(data.items) == "table" and data.items or {}
		local listTitle = (type(data) == "table" and trim(data.title) ~= "" and trim(data.title)) or title
		local playable = 0
		for _, item in ipairs(items) do
			if type(item) == "table" and (item.k == "a" or item.k == "t") then
				playable = playable + 1
			end
		end
		-- an album's tracks, or a list of albums: Play first (a list of albums plays them one after another)
		if playable > 1 and (string.match(sid, "^al:") or string.match(sid, "^disc:") or string.match(sid, "^band:")) then
			rows[#rows + 1] = {
				text = self:string(string.match(sid, "^al:") and "BANDCAMP_PLAY_ALBUM" or "BANDCAMP_PLAY_ALL"),
				sound = "SELECT", style = "item_no_arrow",
				callback = function()
					self:_play({ sid = sid, name = listTitle })
				end,
				cmCallback = function()
					self:_actions({ sid = sid, name = listTitle })
					return EVENT_CONSUME
				end,
			}
		end
		local rowSid = (string.match(sid, "^q:") or sid == "weekly") and "" or sid
		for _, item in ipairs(items) do
			local row = type(item) == "table" and self:_row(item, rowSid, listTitle)
			if row then
				rows[#rows + 1] = row
			end
		end
		self:_result("list " .. tostring(sid) .. ": " .. tostring(#items) .. " items")
		if #rows == 0 then
			rows[1] = { text = self:string(data and "BANDCAMP_NONE" or "BANDCAMP_FAILED"), style = "item_no_arrow" }
			if not data then
				log:warn("Bandcamp: list ", tostring(sid), " failed: ", tostring(reason))
			end
		end
		menu:setItems(rows)
	end)
end


function _showArtist(self, bandSid, name)
	local window = Window("text_list", name)
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("BANDCAMP_PLAY_ALL"), sound = "SELECT", style = "item_no_arrow",
		callback = function()
			self:_play({ sid = bandSid, name = name })
		end,
		cmCallback = function()
			self:_actions({ sid = bandSid, name = name })
			return EVENT_CONSUME
		end,
	})
	menu:addItem({
		text = self:string("BANDCAMP_RELEASES"), sound = "WINDOWSHOW",
		callback = function()
			self:_showList(bandSid, name)
		end,
	})
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


-- Discover: a genre, then best-selling, new arrivals or surprise me
function _showGenre(self, genre)
	local name, norm = genre[1], genre[2]
	local window = Window("text_list", name)
	local menu = SimpleMenu("menu")
	for _, sort in ipairs({ { "top", "BANDCAMP_BEST_SELLING" }, { "new", "BANDCAMP_NEW_ARRIVALS" }, { "rand", "BANDCAMP_SURPRISE" } }) do
		local sid = "disc:" .. sort[1] .. ":" .. norm
		local label = tostring(self:string(sort[2]))
		menu:addItem({
			text = label, sound = "WINDOWSHOW",
			callback = function()
				self:_showList(sid, name .. ": " .. label)
			end,
			cmCallback = function()
				self:_actions({ sid = sid, name = name .. ": " .. label })
				return EVENT_CONSUME
			end,
		})
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


function _showDiscover(self)
	local window = Window("text_list", self:string("BANDCAMP_DISCOVER"))
	local menu = SimpleMenu("menu")
	for _, genre in ipairs(GENRES) do
		menu:addItem({
			text = genre[1], sound = "WINDOWSHOW",
			callback = function()
				self:_showGenre(genre)
			end,
		})
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


------------------------------------------------------------------------------- search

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
		self:string("BANDCAMP_CHARS")
	)
	local backspace = Keyboard.backspace()
	local group = Group('keyboard_textinput', { textinput = textinput, backspace = backspace })
	window:addWidget(group)
	window:addWidget(Keyboard('keyboard', 'qwerty', textinput))
	window:focusWidget(group)
	self:tieAndShowWindow(window)
	return window
end


function _showSearch(self, text)
	self.lastSearch = text
	local window = Window("text_list", tostring(self:string("BANDCAMP_SEARCH")) .. ": " .. text)
	local menu = SimpleMenu("menu")
	for _, kind in ipairs({ { "b", "BANDCAMP_ARTISTS" }, { "a", "BANDCAMP_ALBUMS" }, { "t", "BANDCAMP_TRACKS" } }) do
		menu:addItem({
			text = self:string(kind[2]), sound = "WINDOWSHOW",
			callback = function()
				self:_showList("q:" .. kind[1] .. ":" .. text, text)
			end,
		})
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


function _search(self)
	local entry
	entry = self:_textEntry("BANDCAMP_SEARCH", self.lastSearch or "", function(text)
		self:_later(200, function()
			pcall(function()
				entry:hide()
			end)
			self:_showSearch(text)
		end)
	end)
end


------------------------------------------------------------------------------- My Presets, Settings

function _showPresets(self)
	local window = Window("text_list", self:string("BANDCAMP_PRESETS"))
	local menu = SimpleMenu("menu")
	local list = {}
	for sid, name in pairs(self:_presets()) do
		list[#list + 1] = { sid = sid, name = name }
	end
	table.sort(list, function(a, b)
		return string.lower(tostring(a.name)) < string.lower(tostring(b.name))
	end)
	for _, entry in ipairs(list) do
		local station = { sid = entry.sid, name = entry.name }
		menu:addItem({
			text = entry.name, sound = "SELECT", style = "item_no_arrow",
			callback = function()
				self:_play(station)
			end,
			cmCallback = function()
				self:_actions(station, nil, function()
					window:hide()
					self:_showPresets()
				end)
				return EVENT_CONSUME
			end,
		})
	end
	if #list == 0 then
		menu:addItem({ text = self:string("BANDCAMP_NO_PRESETS"), style = "item_no_arrow" })
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


function _showSettings(self)
	local window = Window("text_list", self:string("BANDCAMP_SETTINGS"))
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("BANDCAMP_ABOUT"), sound = "WINDOWSHOW",
		callback = function()
			local about = Window("text_list", self:string("BANDCAMP_ABOUT"))
			local lines = SimpleMenu("menu")
			lines:addItem({ text = tostring(self:string("BANDCAMP")) .. " " .. VERSION, style = "item_no_arrow" })
			lines:addItem({ text = "\194\169 2026 Hieronymus Fox", style = "item_no_arrow" })
			about:addWidget(lines)
			self:tieAndShowWindow(about)
		end,
	})
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


------------------------------------------------------------------------------- the menu

function menu(self)
	pcall(function()
		local settings = self:getSettings()
		if type(settings) == "table" and not settings.used then
			settings.used = true
			self:storeSettings()
		end
	end)
	pcall(function()
		self:_ensureHelper()
	end)
	local window = Window("icon_list", self:string("BANDCAMP"))
	local list = SimpleMenu("menu")
	local function add(token, iconPath, action)
		list:addItem({ text = self:string(token), icon = menuIcon(iconPath), sound = "WINDOWSHOW", callback = action })
	end
	add("BANDCAMP_DISCOVER", "categories_icon.png", function()
		self:_showDiscover()
	end)
	add("BANDCAMP_WEEKLY", "liveradio_icon.png", function()
		self:_showList("weekly", tostring(self:string("BANDCAMP_WEEKLY")))
	end)
	add("BANDCAMP_SEARCH", "search_icon.png", function()
		self:_search()
	end)
	add("BANDCAMP_PRESETS", "mystations_icon.png", function()
		self:_showPresets()
	end)
	add("BANDCAMP_SETTINGS", "settings_icon.png", function()
		self:_showSettings()
	end)
	window:addWidget(list)
	self:tieAndShowWindow(window)
	return window
end
