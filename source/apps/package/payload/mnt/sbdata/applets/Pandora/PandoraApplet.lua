-- PandoraApplet.lua - Pandora: the listener's own stations, played track after track through Standalone Radio's
-- `episode` player, each track a plain MP3 file whose address the native helper `pdrelay` gets from Pandora's
-- device interface (docs\PANDORA_PROTOCOL.md).
--
-- One local service: the helper on 127.0.0.1:17892 (tools\pdrelay\pdrelay.c). It signs in, lists the stations,
-- hands out a station's items one at a time, counts the skips Pandora allows, and sends thumbs. This applet does
-- no sign-in arithmetic and keeps no account data: the name and password typed here go to the helper in a file in
-- memory, and the helper keeps what Pandora gives in place of the password.

local pairs, ipairs, tonumber, tostring, type, pcall = pairs, ipairs, tonumber, tostring, type, pcall
local package, require = package, require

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

-- the test hook's flag file is the SiriusXM applet's (one switch for every applet)
local function hookOn()
	local f = io.open("/etc/squeezeplay/userpath/SiriusXM/testhook", "r")
	if f then
		f:close()
		return true
	end
	return false
end
local log = require("jive.utils.log").logger(hookOn() and "Pandora" or "applet.Pandora")
if hookOn() then
	pcall(function()
		log:setLevel("info")
	end)
end

local appletManager = appletManager
local jnt = jnt

local HELPER_HOST, HELPER_PORT = "127.0.0.1", 17892
-- shown under Settings
local VERSION = "0.1.22"
-- where a sign-in's name and password are left for the helper (memory only; the helper removes it as it reads)
local SIGNIN_FILE = "/tmp/pdrelay.signin"
local APPLET_DIR = "/usr/share/jive/applets/Pandora"
local HELPER = APPLET_DIR .. "/pdrelay"
local CA = "/usr/share/jive/applets/StandaloneBase/cacert.pem"
-- what the helper keeps in place of the password (its own file, readable by it alone, in no log)
local STATE_DIR = "/etc/squeezeplay/userpath/Pandora"
local HELPER_PID = "/tmp/pdrelay.pid"
-- at low priority (`nice 10`), as LiveOne's helper: a sign-in is encrypted calls, and must not slow the
-- interface or the audio (the decoder is at -15, the interface at 0)
-- NO_INHERIT runs in the starting shell before the helper and closes every descriptor the shell inherited from
-- the player except 0, 1 and 2; otherwise a helper started while a station plays keeps a copy of that station's
-- socket, and the connection stays open after the player closes it.
local NO_INHERIT = "for f in /proc/$$/fd/*; do f=${f##*/}; case $f in 0|1|2) ;; *) eval \"exec $f>&-\" 2>/dev/null ;; esac; done; "
local START = "pidof pdrelay >/dev/null || (mkdir -p " .. STATE_DIR .. "; " .. NO_INHERIT .. "nice -n 10 '" .. HELPER .. "' --serve --ca '" .. CA
	.. "' --port " .. tostring(HELPER_PORT) .. " --state " .. STATE_DIR .. "/signin"
	.. " </dev/null >> /tmp/pdrelay.log 2>&1 & echo $! > " .. HELPER_PID .. ")"

-- What must outlive the applet's own object, which the interface gives back whenever the applet's last window
-- closes: which play is the current one, its watch timer, the playing track, the key listener. Kept in a table
-- under `package.loaded`, which stays for as long as the interface runs.
local S = package.loaded["applets.Pandora._state"]
if not S then
	S = { gen = 0, trackCount = 0 }
	package.loaded["applets.Pandora._state"] = S
end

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


local function httpAddress(text)
	return type(text) == "string" and string.match(text, "^https?://") and text or nil
end


-- a picture of an applet's folder as a row's icon (nil when it cannot be read)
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


function _later(self, milliseconds, action)
	local timer = Timer(milliseconds, action, true)
	timer:start()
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


-- Standalone Radio's applet, its parts made (it makes them at its own start; this is for a call before that)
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


-- a mark for the test hook (only while its flag is on); never a token or address
function _result(self, text)
	if not hookOn() then
		return
	end
	local f = io.open("/tmp/pd_result", "a")
	if f then
		f:write(os.date("%H:%M:%S"), " ", tostring(text), "\n")
		f:close()
	end
end


------------------------------------------------------------------------------- the helper

-- the helper's pid, when the process of the pid file is the helper (read from /proc; no shell)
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
	if string.find(line, "pdrelay", 1, true) then
		return pid
	end
	return nil
end


-- seconds since the radio booted (nil when it cannot be read)
local function uptime()
	local f = io.open("/proc/uptime", "r")
	if not f then
		return nil
	end
	local seconds = tonumber(string.match(f:read("*l") or "", "^(%d+)"))
	f:close()
	return seconds
end


-- Start the helper: two minutes into every boot (PandoraMeta.lua), when the menu is opened, and when a request
-- finds no helper. Never in a boot's first two minutes: the radio reboots itself at about 75 s of uptime when a
-- helper is alive at that mark. At most one start in 20 s.
function _ensureHelper(self)
	local up = uptime()
	if not up or up < 120 then
		return false
	end
	if helperPid() then
		return true
	end
	if S.startedAt and os.time() - S.startedAt < 20 then
		return true
	end
	local f = io.open(HELPER, "r")
	if not f then
		return false
	end
	f:close()
	S.startedAt = os.time()
	log:info("Pandora: starting the helper")
	os.execute(START)
	return true
end


-- one GET to the helper; the callback gets (body, nil) or (nil, reason), once
function _get(self, path, callback, patience)
	local done = false
	local http
	local function finish(body, reason)
		if done then
			return
		end
		done = true
		pcall(function()
			http:close()
		end)
		callback(body, reason)
	end
	local guard = Timer(patience or 20000, function()
		finish(nil, "no answer in " .. tostring((patience or 20000) / 1000) .. " s")
	end, true)
	guard:start()
	local request = RequestHttp(function(body, err)
		if err then
			guard:stop()
			finish(nil, tostring(err))
		elseif body ~= nil then
			guard:stop()
			finish(body)
		end
	end, 'GET', path, { headers = { ["Accept"] = "application/json", ["Connection"] = "close" } })
	http = SocketHttp(jnt, HELPER_HOST, HELPER_PORT, "pandora")
	http:fetch(request)
end


-- One of the helper's routes. The callback gets the helper's answer as a table, or nil, the reason, and true
-- when nothing answered at all (the helper is not up yet). A refusal's reason is the helper's own word:
-- "signin" (no listener is signed in), "wrong", "skiplimit", "adskip", or a sentence.
function _helper(self, route, callback, patience)
	self:_get(route, function(body, reason)
		if not body then
			self:_ensureHelper()
			callback(nil, reason or "no helper", true)
			return
		end
		local data
		if json then
			pcall(function()
				data = json.decode(body)
			end)
		end
		if type(data) ~= "table" then
			callback(nil, "not JSON")
		elseif data.error then
			callback(nil, tostring(data.error))
		else
			callback(data)
		end
	end, patience)
end


-- A cover's address at the size the Now Playing view shows. Pandora hands out every cover as .../1080W_1080H.jpg
-- (about 300 KB). The same address answers at 500W_500H, 250W_250H, 130W_130H and 90W_90H; 300, 200 and 150
-- are refused with 403. Small Art draws the cover at 143: for a view up to 150 the 130 picture is asked for, up
-- to 250 the 250 one, else the 500 one; never 1080. When the view cannot be read yet (Now Playing not opened
-- since boot) Small Art is assumed, as LiveOne does.
function _coverSized(self, art)
	if type(art) ~= "string" or not string.match(art, "/1080W_1080H%.jpg$") then
		return art
	end
	local side = 143
	pcall(function()
		local nowPlaying = appletManager:getAppletInstance("NowPlaying")
		local size = nowPlaying and nowPlaying:getSelectedStyleParam("artworkSize")
		side = tonumber(string.match(tostring(size), "^(%d+)")) or side
	end)
	local name = (side <= 150 and "130W_130H") or (side <= 250 and "250W_250H") or "500W_500H"
	return (string.gsub(art, "/1080W_1080H%.jpg$", "/" .. name .. ".jpg"))
end


-- the next item of a station; `how` is "Skip" with the skipped item's id when the listener skipped it
function _nextTrack(self, token, how, lastTid, callback)
	local path = "/next?station=" .. urlEncode(token)
		.. (how and ("&end=" .. how) or "") .. (lastTid and ("&last=" .. urlEncode(lastTid)) or "")
	-- 60 s of patience: a new track list is an encrypted call, and an advert two more
	self:_helper(path, function(track, reason, nothingAnswered)
		if track and not httpAddress(track.url) then
			callback(nil, "no track")
			return
		end
		if track then
			track.art = self:_coverSized(track.art)
		end
		callback(track, reason, nothingAnswered)
	end, 60000)
end


------------------------------------------------------------------------------- the forward button: Skip

-- The forward button skips the Pandora song that is playing, within Pandora's limits (the helper counts them).
-- Listened to once, for as long as the interface runs, ahead of every screen; taken only while a Pandora track
-- is playing, and passed on untouched at every other time. The radio's own forward button never becomes the
-- "jump_fwd" action while a player is chosen (the stock player handler consumes the key press first:
-- LiveOneApplet.lua, _skipListener), so the key press is listened to as well.
function _skipListener(self)
	if S.skipHandle then
		return
	end
	local function press()
		local skip = S.skip
		if type(skip) == "function" then
			local ok, taken = pcall(skip)
			if ok and taken then
				return EVENT_CONSUME
			end
		end
		return EVENT_UNUSED
	end
	S.skipHandle = Framework:addActionListener("jump_fwd", S, press, -100)
	-- The knob pressed in on Now Playing opens the playing song's list (thumbs, skip, tired of this song) while
	-- a Pandora song plays. The stock screen answers that press ("go") with its playlist view, which holds one
	-- line for a Pandora song. Taken only when the window on top is Now Playing's own and a Pandora song is
	-- playing; every other press of the knob passes untouched.
	local function knob()
		local taken = false
		pcall(function()
			local nowPlaying = appletManager:getAppletInstance("NowPlaying")
			if nowPlaying and nowPlaying.window and Framework.windowStack[1] == nowPlaying.window then
				local applet = appletManager:loadApplet("Pandora")
				if applet:_playing() then
					applet:_songMenu()
					taken = true
				end
			end
		end)
		return taken and EVENT_CONSUME or EVENT_UNUSED
	end
	S.knobHandle = Framework:addActionListener("go", S, knob, -100)
	S.skipKeyHandle = Framework:addListener(EVENT_KEY_PRESS, function(event)
		local key = event:getKeycode()
		if key == KEY_GO then
			return knob()
		end
		if key ~= KEY_FWD then
			return EVENT_UNUSED
		end
		return press()
	end, -100)
end


-- a skip asked for from outside a button (the song's list, the test hook); true when a Pandora track took it
function _skip(self)
	local skip = S.skip
	if type(skip) ~= "function" then
		return false
	end
	local ok, taken = pcall(skip)
	return (ok and taken) and true or false
end


------------------------------------------------------------------------------- playing a station

-- what a refusal's reason is shown as
function _refusal(self, reason)
	if reason == "signin" then
		self:_message("PANDORA_NEED_SIGNIN", 4500)
	elseif reason == "skiplimit" then
		self:_message("PANDORA_NO_SKIPS", 3500)
	else
		log:warn("Pandora: ", tostring(reason))
		self:_message("PANDORA_FAILED", 4500)
	end
end


-- play a station: ask the helper for its next item, hand it over as an episode, then advance when it ends
function _play(self, station)
	local radio = self:_radio()
	if not radio or type(radio._playStation) ~= "function" then
		log:warn("Pandora: Standalone Radio is not there")
		self:_message("PANDORA_NO_PLAYER")
		return
	end
	S.gen = S.gen + 1
	local gen = S.gen
	S.lastTouch = os.time()
	S.skip, S.current = nil, nil
	self:_showWaiting("PANDORA_LOADING")
	self:_result("play " .. tostring(station.name))
	local id = "pandora:" .. station.token
	-- The press goes to Now Playing at once, with the station's name and picture, and stays there until the
	-- track comes (as LiveOne does it). The player's Now Playing record is opened for the station under a new
	-- station count; if anything else is chosen while the track is awaited, the count moves on and the track is
	-- dropped when it comes.
	local player = radio.streamPlayer
	local okHold, problemHold = pcall(function()
		local cur = player.desiredStation
		if type(cur) == "table" and cur.id == id and player.playbackActive then
			return
		end
		local held = player:hold()                 -- a new station count (StreamPlayer.lua, hold)
		radio.baseNowPlaying:activate({
			id = id, stationuuid = "pandora-" .. urlEncode(station.token),
			providerId = station.token, name = station.name, episode = true,
			source = "pandora", provider = "pandora", tags = "Pandora",
			favicon = httpAddress(station.art), remoteLogo = httpAddress(station.art),
		}, held)
	end)
	self:_result("now playing held: " .. (okHold and "ok" or ("FAILED " .. tostring(problemHold))))
	local heldGen = type(player) == "table" and player.stationGeneration or nil
	if okHold then
		self:_later(2500, function()
			if gen == S.gen then
				self:_hideWaiting()
			end
		end)
	end
	local function giveUp()
		pcall(function()
			if player.stationGeneration == heldGen and not player.playbackActive then
				radio.baseNowPlaying:release()
			end
		end)
	end
	-- while nothing answers (the helper is coming up), the press waits and asks again every 3 s, up to 75 s
	local tries = 0
	local ask
	ask = function()
		self:_nextTrack(station.token, nil, nil, function(track, reason, nothingAnswered)
			if gen ~= S.gen then
				self:_hideWaiting()
				return
			end
			if not track and nothingAnswered and tries < 25 then
				tries = tries + 1
				self:_later(3000, ask)
				return
			end
			self:_hideWaiting()
			self:_result("first track " .. (track and "answered" or ("FAILED " .. tostring(reason))) .. " after "
				.. tostring(tries) .. " waits, tlen=" .. tostring(track and track.tlen))
			if not track then
				giveUp()
				self:_refusal(reason)
				return
			end
			if heldGen ~= nil and player.stationGeneration ~= heldGen then
				self:_result("track dropped: something else was chosen while it was awaited")
				return
			end
			self:_playTrack(radio, station, track, gen)
		end)
	end
	ask()
end




-- test hook only (PandoraMeta.lua, failnext): the next n items get an address that answers 404
function _testFailNext(self, n)
	S.testFailCount = n
end


-- what a track shows as: an advert has no song title of its own
function _shown(self, track)
	if track.advert then
		local company = trim(track.artist)
		return tostring(self:string("PANDORA_ADVERT")), company, ""
	end
	return trim(track.title), trim(track.artist), trim(track.album)
end


-- hand one item to Standalone Radio as an episode (one MP3 file: it plays out and the player stops);
-- `following` is true for an item that follows another (an end, a skip), nil for the first after a press
function _playTrack(self, radio, station, track, gen, following)
	local id = "pandora:" .. station.token
	local title, artist, album = self:_shown(track)
	local art = httpAddress(track.art) or httpAddress(station.art)
	-- each track its own id in the player's Now Playing record; `id` stays the station's (LiveOneApplet.lua)
	S.trackCount = S.trackCount + 1
	local st = {
		id = id, stationuuid = "pandora-" .. urlEncode(station.token) .. "-" .. tostring(S.trackCount),
		providerId = station.token,
		name = station.name, url = track.url,
		codec = "mp3", episode = true, codecChecked = true,
		source = "pandora", provider = "pandora", tags = "Pandora",
		-- each in its own place on Now Playing (StandaloneBaseNowPlaying.lua, _snapshot: trackFields)
		trackFields = { title = title, artist = artist, album = album },
		-- a following item does not call the Now Playing screen up (StandaloneRadioApplet.lua, onPublished)
		followOn = following and true or nil,
		episodeTitle = (title ~= "" and title) or nil,
		podcast = (artist ~= "" and artist) or nil,
		duration_ms = (tonumber(track.tlen) or 0) > 0 and tonumber(track.tlen) * 1000 or nil,
		favicon = art, remoteLogo = art,
	}
	if (S.testFailCount or 0) > 0 then          -- test hook only (failnext)
		S.testFailCount = S.testFailCount - 1
		st.url = "http://127.0.0.1/uesr-test-404.mp3"
	end
	log:info("Pandora: playing an item of ", tostring(station.name))
	local genBefore = type(radio.streamPlayer) == "table" and radio.streamPlayer.stationGeneration or nil
	if not following then
		S.failures = 0
	end
	-- the watch is in place before the player starts, so a failure during the start is heard
	self:_watch(radio, station, track, gen, genBefore, st.stationuuid)
	local ok, problem = pcall(function()
		radio:_playStation(st)
	end)
	if not ok then
		if S.watchTimer then
			S.watchTimer:stop()
			S.watchTimer = nil
		end
		S.endHook = nil
		log:warn("Pandora: play failed: ", tostring(problem))
		self:_result("handed to the player: FAILED " .. tostring(problem))
		self:_message("PANDORA_NO_PLAYER")
		return
	end
	self:_result("handed to the player: " .. (track.advert and "an advert" or "a song") .. ", tlen "
		.. tostring(track.tlen) .. ", skips left " .. tostring(track.skips)
		-- the cover's file name only (no token is in it)
		.. ", cover file " .. tostring(string.match(tostring(track.art), "([^/]*)$")))
end


-- Follow the playing item: hand its title and cover to the screen, ask for the next item 40 s before the end,
-- and play it when the player says this one has run out. A newer play, a stop by hand, or another station ends
-- the watch. The way of telling a natural end from a stop is LiveOne's (LiveOneApplet.lua, _watchEpisode): the
-- player stops and keeps the station set; it counts as an end only in the item's last 8 s, or, for an item
-- whose length is not known (an advert), once the player has read the file to its end (its `episodeEOF`).
function _watch(self, radio, station, track, gen, genBefore, uuid)
	if S.watchTimer then
		S.watchTimer:stop()
		S.watchTimer = nil
	end
	local player = radio.streamPlayer
	if type(player) ~= "table" then
		return
	end
	local id = "pandora:" .. station.token
	local tlen = tonumber(track.tlen) or 0
	local seen, nearEnd, handed = false, false, false
	local nextReady, nextAsked, over, skipping = nil, false, false, false
	local timer
	S.current = { station = station, track = track, gen = gen }

	-- Pandora's "are you still listening": after the account's timeout with no press on a Pandora control, the
	-- station stops at the end of an item instead of going on
	local function timedOut()
		local minutes = tonumber(S.timeoutMinutes) or 240
		return os.time() - (S.lastTouch or os.time()) > minutes * 60
	end
	local function stopHere(token)
		S.gen = S.gen + 1
		S.skip, S.current = nil, nil
		pcall(function()
			if not player.playbackActive then
				radio.baseNowPlaying:release()
			end
		end)
		self:_message(token, 6000)
	end
	local function playNext(nextTrack)
		if timedOut() then
			self:_result("stopped: no press in the listening timeout")
			stopHere("PANDORA_STILL_LISTENING")
			return
		end
		self:_playTrack(radio, station, nextTrack, gen, true)
	end
	local function askNext()
		nextAsked = true
		self:_nextTrack(station.token, nil, nil, function(nextTrack, reason)
			if gen ~= S.gen then
				return
			end
			self:_result("next item " .. (nextTrack and "ready" or ("FAILED " .. tostring(reason))))
			if over then
				if nextTrack then
					playNext(nextTrack)
				else
					stopHere(reason == "signin" and "PANDORA_NEED_SIGNIN" or "PANDORA_ENDED")
				end
			elseif nextTrack then
				nextReady = nextTrack
			else
				nextAsked = false                   -- asked again at the end
			end
		end)
	end

	-- The end of an item, taken from the player itself: at a natural end, with the next item in hand or asked
	-- for, the player's "stopped" is kept from its Now Playing record and the next item is handed over at once,
	-- so the record stays and its title changes. The wrapper is put on the player once; what it asks is the
	-- current watch's own function.
	-- An item the player could not play goes on to the next one; a second failure in a row stops the station
	-- with a message, so a lost connection does not run through the station's songs.
	local failHandled = false
	local function itemFailed()
		if over then
			return false
		end
		failHandled, over = true, true
		timer:stop()
		S.failures = (S.failures or 0) + 1
		local failures = S.failures
		self:_result("item FAILED in the player, failure " .. tostring(failures) .. " in a row")
		self:_later(20, function()
			if gen ~= S.gen then
				return
			end
			if failures >= 2 then
				S.failures = 0
				pcall(function()
					player:stop()
				end)
				stopHere("PANDORA_TRACK_FAILED")
			elseif nextReady then
				playNext(nextReady)
			elseif not nextAsked then
				askNext()
			end                                     -- else: asked and not yet answered; its answer plays it
		end)
		return true
	end
	S.endHook = function(stopped, state)
		if gen == S.gen and type(stopped) == "table" and stopped.stationuuid == uuid then
			if failHandled then
				return true
			end
			if state == "FAILED" then
				return itemFailed()
			end
		end
		if gen ~= S.gen or over or not seen or not nearEnd then
			return false
		end
		if type(stopped) ~= "table" or stopped.id ~= id or not (nextReady or nextAsked) then
			return false
		end
		timer:stop()
		over = true
		self:_result("item over, told by the player; next item " .. (nextReady and "in hand" or "awaited"))
		if nextReady then
			local nextTrack = nextReady
			self:_later(20, function()
				if gen == S.gen then
					playNext(nextTrack)
				end
			end)
		end
		return true
	end
	-- asked by Standalone Radio at a STOPPED or FAILED of a Pandora item (StandaloneRadioApplet.lua, onState)
	if type(radio.registerSource) == "function" then
		radio:registerSource("pandora", {
			keepStopped = function(st, state)
				local hook = S.endHook
				return hook ~= nil and hook(st, state) == true
			end,
		})
	end

	-- The listener's Skip for this item. true: the press was ours; false: not a Pandora track.
	pcall(function()
		self:_skipListener()
	end)
	S.skip = function()
		local cur = player.desiredStation
		if gen ~= S.gen or type(cur) ~= "table" or cur.id ~= id then
			return false
		end
		if skipping or over or not seen or not player.playbackActive then
			return true                             -- between two items, or a skip already under way
		end
		S.lastTouch = os.time()
		if track.advert then
			self:_message("PANDORA_AD_NO_SKIP", 2500)
			return true
		end
		self:_result("skip pressed, skips left " .. tostring(track.skips))
		-- in an item's last 40 s the next one is already asked for or in hand: a press goes on to it at once
		if nextReady then
			skipping, over = true, true
			timer:stop()
			playNext(nextReady)
			return true
		end
		if nextAsked then
			skipping, over = true, true             -- its answer plays it (askNext, over)
			return true
		end
		if (tonumber(track.skips) or 1) <= 0 then
			self:_message("PANDORA_NO_SKIPS", 3500)
			return true
		end
		skipping, nextAsked = true, true
		self:_message("PANDORA_SKIPPING", 2000)
		self:_nextTrack(station.token, "Skip", track.tid, function(nextTrack, reason)
			if gen ~= S.gen then
				return
			end
			self:_result("skip: next item " .. (nextTrack and ("ready, skips left " .. tostring(nextTrack.skips))
				or ("FAILED " .. tostring(reason))))
			local now = player.desiredStation
			if type(now) ~= "table" or now.id ~= id or not (over or player.playbackActive) then
				return                              -- stopped by hand, or another station chosen, meanwhile
			end
			if not nextTrack then
				skipping, nextAsked = false, false
				if reason == "skiplimit" then
					track.skips = 0
				end
				if over then
					askNext()                       -- the song ended while the skip was awaited
				else
					self:_refusal(reason)
				end
				return
			end
			over = true
			timer:stop()
			playNext(nextTrack)
		end)
		return true
	end

	-- the item's title as every other station announces one, "Artist - Title"
	local shownTitle, shownArtist = self:_shown(track)
	local title = shownTitle
	if shownArtist ~= "" and title ~= "" then
		title = shownArtist .. " - " .. title
	end
	timer = Timer(500, function()
		if gen ~= S.gen then
			timer:stop()
			return
		end
		local ok = pcall(function()
			local cur = player.desiredStation
			local ours = type(cur) == "table" and cur.id == id
			-- the title and the cover are handed over as soon as the player has taken this item
			if ours and not handed and title ~= "" and type(player.callbacks) == "table"
				and type(player.callbacks.onMetadata) == "function"
				and (player.playbackActive or (genBefore ~= nil and player.stationGeneration ~= genBefore)) then
				handed = true
				local okTitle, problemTitle = pcall(player.callbacks.onMetadata, title, cur, player.stationGeneration)
				self:_result("title handed over: " .. (okTitle and "ok" or ("FAILED " .. tostring(problemTitle)))
					.. " [" .. title .. "]")
				local art = httpAddress(track.art)
				local okArt, problemArt = pcall(function()
					if art and radio.baseNowPlaying then
						return radio.baseNowPlaying:updateTrackArtwork(art, cur, player.stationGeneration, title)
					elseif radio.trackArtwork and not track.advert then
						radio.trackArtwork:lookup(cur, title, player.stationGeneration)
						return "looked up"
					end
				end)
				self:_result("cover " .. (art and "from Pandora" or "by lookup") .. ": "
					.. (okArt and tostring(problemArt) or ("FAILED " .. tostring(problemArt))))
			end
			if ours and not player.playbackActive and not seen then
				return                              -- still connecting
			end
			if ours and player.playbackActive then
				if not seen then
					self:_result("seen playing")
					S.failures = 0
				end
				seen = true
				local pos = tonumber(cur.position_ms) or 0
				local fileRead = player.episodeEOF and true or false
				if not nextAsked and ((tlen > 60 and pos >= tlen * 1000 - 40000) or (tlen <= 60 and fileRead)) then
					self:_result("asking for the next item, position " .. tostring(pos) .. " ms")
					askNext()
				end
				if (tlen > 0 and pos >= tlen * 1000 - 8000) or (tlen <= 0 and fileRead) then
					if not nearEnd then
						self:_result("near the end, position " .. tostring(pos) .. " ms of " .. tostring(tlen) .. " s")
					end
					nearEnd = true
				end
				return
			end
			if not seen then
				return                              -- not started yet; keep waiting
			end
			timer:stop()
			self:_result("item over: ours=" .. tostring(ours) .. " nearEnd=" .. tostring(nearEnd))
			if type(cur) == "table" and cur.id ~= id then
				return                              -- another station was started: do not advance
			end
			if not nearEnd then
				return                              -- stopped before the end: a stop by hand
			end
			over = true
			if nextReady then
				playNext(nextReady)
			elseif not nextAsked then
				askNext()
			end                                     -- else: asked and not yet answered; its answer plays it
		end)
		if not ok then
			timer:stop()
		end
	end)
	S.watchTimer = timer
	timer:start()
end


------------------------------------------------------------------------------- the playing song's list

-- the Pandora item that is playing now, or nil
function _playing(self)
	local current = S.current
	if type(current) ~= "table" or current.gen ~= S.gen then
		return nil
	end
	local playing = false
	pcall(function()
		local radio = appletManager:getAppletInstance("StandaloneRadio")
		local player = radio and radio.streamPlayer
		local cur = player and player.desiredStation
		playing = type(cur) == "table" and cur.id == "pandora:" .. current.station.token and player.playbackActive
	end)
	return playing and current or nil
end


-- thumb up or down for the playing song; a thumb down also skips it when a skip is left, as Pandora does
function _rate(self, positive)
	local current = self:_playing()
	if not current or current.track.advert then
		return false
	end
	S.lastTouch = os.time()
	local track = current.track
	self:_helper("/rate?tid=" .. urlEncode(track.tid) .. "&positive=" .. (positive and "1" or "0"), function(answer, reason)
		self:_result("thumb " .. (positive and "up" or "down") .. ": " .. (answer and "sent" or ("FAILED " .. tostring(reason))))
		if not answer then
			self:_refusal(reason)
			return
		end
		track.rating = positive and 1 or 0
		self:_message(positive and "PANDORA_THUMBED_UP" or "PANDORA_THUMBED_DOWN", 2000)
		if not positive and (tonumber(track.skips) or 0) > 0 then
			self:_skip()
		end
	end, 30000)
	return true
end


-- "I'm tired of this song": Pandora keeps it away for a while; it is skipped when a skip is left
function _tired(self)
	local current = self:_playing()
	if not current or current.track.advert then
		return false
	end
	S.lastTouch = os.time()
	local track = current.track
	self:_helper("/tired?tid=" .. urlEncode(track.tid), function(answer, reason)
		self:_result("tired of this song: " .. (answer and "sent" or ("FAILED " .. tostring(reason))))
		if not answer then
			self:_refusal(reason)
			return
		end
		self:_message("PANDORA_TIRED_DONE", 2000)
		if (tonumber(track.skips) or 0) > 0 then
			self:_skip()
		end
	end, 30000)
	return true
end


-- Station Mode: what the playing station offers besides its own mix (Crowd Faves, Deep Cuts, Discovery and the
-- like; Pandora's own list for that station, read by the helper), the one that is set marked. A press sets it
-- in Pandora itself, for that station on every device, until another is chosen. The helper reads the change
-- back and throws away the songs it holds, so the mode shows from the song after the one that plays (the one
-- already asked for in a song's last 40 s still comes first).
function _showModes(self, station)
	local window = Window("text_list", self:string("PANDORA_MODE"))
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	menu:setItems({ { text = self:string("PANDORA_LOADING"), style = "item_no_arrow" } })
	self:tieAndShowWindow(window)
	S.lastTouch = os.time()
	local show
	local function choose(mode)
		self:_showWaiting("PANDORA_MODE_SETTING")
		self:_helper("/mode?station=" .. urlEncode(station.token) .. "&id=" .. string.format("%d", mode.id),
			function(answer, reason)
				self:_hideWaiting()
				self:_result("station mode " .. mode.name .. ": " .. (answer
					and ("set, read back " .. tostring(answer.settled)) or ("FAILED " .. tostring(reason))))
				if not answer then
					self:_refusal(reason)
					return
				end
				self:_message(answer.settled and "PANDORA_MODE_SET" or "PANDORA_MODE_UNSURE", 3500)
				pcall(show, answer)
			end, 60000)
	end
	show = function(answer)
		local rows = {}
		local items = type(answer.modes) == "table" and answer.modes or {}
		for _, item in ipairs(items) do
			if type(item) == "table" and tonumber(item.id) and trim(item.name) ~= "" then
				local mode = { id = tonumber(item.id), name = trim(item.name) }
				local isCurrent = mode.id == tonumber(answer.current)
				-- one line a mode, the one that is set marked in words: the radio's font has no check mark (it draws an
				-- empty box), and a second line with Pandora's description crowds the rows
				local label = mode.name .. (isCurrent and ("  (" .. tostring(self:string("PANDORA_MODE_ON")) .. ")") or "")
				rows[#rows + 1] = {
					text = label, sound = "SELECT", style = "item_no_arrow",
					callback = function()
						if not isCurrent then
							choose(mode)
						end
					end,
				}
			end
		end
		if #rows < 2 then
			rows = { { text = self:string("PANDORA_MODE_NONE"), style = "item_no_arrow" } }
		end
		menu:setItems(rows)
	end
	self:_helper("/modes?station=" .. urlEncode(station.token), function(answer, reason)
		self:_result("station modes of " .. tostring(station.name) .. ": " .. (answer
			and (tostring(type(answer.modes) == "table" and #answer.modes or 0) .. ", current " .. tostring(answer.current))
			or ("FAILED " .. tostring(reason))))
		if not answer then
			menu:setItems({ { text = self:string(reason == "signin" and "PANDORA_NEED_SIGNIN" or "PANDORA_MODE_NONE"),
				style = "item_no_arrow" } })
			return
		end
		pcall(show, answer)
	end, 45000)
end


function _songMenu(self)
	local current = self:_playing()
	if not current then
		self:_message("PANDORA_NOT_PLAYING", 2500)
		return
	end
	local track = current.track
	local title = self:_shown(track)
	local window = Window("text_list", title ~= "" and title or self:string("PANDORA_THIS_SONG"))
	local menu = SimpleMenu("menu")
	local function row(token, action, suffix)
		menu:addItem({
			text = tostring(self:string(token)) .. (suffix or ""), sound = "WINDOWSHOW", style = "item_no_arrow",
			callback = function()
				window:hide()
				action()
			end,
		})
	end
	if track.advert then
		menu:addItem({ text = self:string("PANDORA_AD_NO_SKIP"), style = "item_no_arrow" })
	else
		row("PANDORA_THUMB_UP", function()
			self:_rate(true)
		end, (tonumber(track.rating) == 1) and ("  (" .. tostring(self:string("PANDORA_THUMB_GIVEN")) .. ")") or "")
		row("PANDORA_THUMB_DOWN", function()
			self:_rate(false)
		end)
		row("PANDORA_SKIP", function()
			self:_skip()
		end, "  (" .. tostring(tonumber(track.skips) or 0) .. " " .. tostring(self:string("PANDORA_SKIPS_LEFT")) .. ")")
		row("PANDORA_TIRED", function()
			self:_tired()
		end)
	end
	-- Station Mode: the playing station's modes
	menu:addItem({
		text = self:string("PANDORA_MODE"), sound = "WINDOWSHOW",
		callback = function()
			window:hide()
			self:_showModes(current.station)
		end,
	})
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


------------------------------------------------------------------------------- the listener's stations

-- the stations as the helper lists them (Shuffle first); the callback gets the list, or nil and the reason
function _stations(self, callback)
	local tries = 0
	local ask
	ask = function()
		self:_helper("/stations", function(answer, reason, nothingAnswered)
			if not answer and nothingAnswered and tries < 10 then
				tries = tries + 1
				self:_later(3000, ask)
				return
			end
			local list = {}
			if answer and type(answer.stations) == "table" then
				for _, item in ipairs(answer.stations) do
					if type(item) == "table" and trim(item.token) ~= "" then
						list[#list + 1] = { token = trim(item.token), name = trim(item.name), art = item.art,
							shuffle = item.shuffle and true or false }
					end
				end
			end
			callback(answer and list or nil, reason)
		end, 45000)
	end
	ask()
end


-- Delete a station from the account, after a question. It is gone from Pandora itself, on every device, and
-- cannot be brought back from here. `listWindow` is the station list it was chosen from, shown again without it.
function _deleteStation(self, station, listWindow)
	local window = Window("text_list", station.name)
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("PANDORA_DELETE_NO"), sound = "WINDOWHIDE", style = "item_no_arrow",
		callback = function()
			window:hide()
		end,
	})
	menu:addItem({
		text = self:string("PANDORA_DELETE_YES"), sound = "WINDOWSHOW", style = "item_no_arrow",
		callback = function()
			window:hide()
			self:_showWaiting("PANDORA_DELETING")
			self:_helper("/delete?station=" .. urlEncode(station.token), function(answer, reason)
				self:_hideWaiting()
				self:_result("delete a station: " .. (answer and "done" or ("FAILED " .. tostring(reason))))
				if not answer then
					self:_refusal(reason)
					return
				end
				-- when it is the station that plays: the playing song runs out and nothing follows it
				local current = S.current
				if type(current) == "table" and current.gen == S.gen and current.station.token == station.token then
					S.gen = S.gen + 1
					S.skip, S.current = nil, nil
				end
				self:_message("PANDORA_DELETED", 2500)
				pcall(function()
					listWindow:hide()
				end)
				self:_showStations()
			end, 45000)
		end,
	})
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


-- the list a hold (or +) on a station opens: play it, or delete it
function _stationActions(self, station, listWindow)
	local window = Window("text_list", station.name)
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("PANDORA_PLAY"), sound = "SELECT", style = "item_no_arrow",
		callback = function()
			window:hide()
			self:_play(station)
		end,
	})
	menu:addItem({
		text = self:string("PANDORA_DELETE"), sound = "WINDOWSHOW",
		callback = function()
			window:hide()
			self:_deleteStation(station, listWindow)
		end,
	})
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


function _showStations(self)
	local window = Window("text_list", self:string("PANDORA_STATIONS"))
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	menu:setItems({ { text = self:string("PANDORA_LOADING"), style = "item_no_arrow" } })
	self:tieAndShowWindow(window)
	self:_stations(function(list, reason)
		local rows = {}
		self:_result("stations: " .. (list and tostring(#list) or ("FAILED " .. tostring(reason))))
		if not list then
			rows[1] = { text = self:string(reason == "signin" and "PANDORA_NEED_SIGNIN" or "PANDORA_FAILED"),
				style = "item_no_arrow" }
		else
			-- the order chosen under Settings: Pandora's own, or by name; Shuffle stays first
			if (self:getSettings() or {}).order == "name" then
				table.sort(list, function(a, b)
					if a.shuffle ~= b.shuffle then
						return a.shuffle
					end
					return string.lower(a.name) < string.lower(b.name)
				end)
			end
			for _, station in ipairs(list) do
				rows[#rows + 1] = {
					text = station.shuffle and tostring(self:string("PANDORA_SHUFFLE")) or station.name,
					sound = "SELECT", style = "item_no_arrow",
					callback = function()
						self:_play(station)
					end,
					-- a hold (or +) on a station of the listener's own: Play, Delete station
					cmCallback = (not station.shuffle) and function()
						local ok, problem = pcall(function()
							self:_stationActions(station, window)
						end)
						if not ok then
							log:warn("Pandora: the station's list did not open: ", tostring(problem))
						end
						return EVENT_CONSUME
					end or nil,
				}
			end
			if #rows == 0 then
				rows[1] = { text = self:string("PANDORA_NO_STATIONS"), style = "item_no_arrow" }
			end
		end
		menu:setItems(rows)
	end)
end


-- Shuffle: Pandora's own mix of the listener's stations (its "QuickMix" station)
function _shuffle(self)
	self:_showWaiting("PANDORA_LOADING")
	self:_stations(function(list, reason)
		self:_hideWaiting()
		if not list then
			self:_refusal(reason)
			return
		end
		for _, station in ipairs(list) do
			if station.shuffle then
				station.name = tostring(self:string("PANDORA_SHUFFLE"))
				self:_play(station)
				return
			end
		end
		self:_message("PANDORA_NO_STATIONS", 3500)
	end)
end


------------------------------------------------------------------------------- Search: a station from an artist, a song or a genre

-- A press on a found item makes a station from it in the listener's account, as Pandora's own app does, and
-- plays it. Pandora answers with the station itself, an existing one when the account already has it.
function _makeStation(self, item)
	self:_showWaiting("PANDORA_MAKING")
	S.lastTouch = os.time()
	self:_helper("/create?token=" .. urlEncode(item.token), function(station, reason)
		self:_hideWaiting()
		self:_result("station from a found item: " .. (station and "made or found" or ("FAILED " .. tostring(reason))))
		if not station or trim(station.token) == "" then
			self:_refusal(reason)
			return
		end
		self:_play({ token = trim(station.token), name = trim(station.name) ~= "" and trim(station.name) or item.name })
	end, 45000)
end


-- The question before a station is made from a found item or a genre station: making one adds it to the
-- listener's account. The row on top makes and plays; Back leaves it.
function _confirmMake(self, item)
	local window = Window("text_list", item.name)
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("PANDORA_MAKE_YES"), sound = "SELECT", style = "item_no_arrow",
		callback = function()
			window:hide()
			self:_makeStation(item)
		end,
	})
	menu:addItem({
		text = self:string("PANDORA_MAKE_NO"), sound = "WINDOWHIDE", style = "item_no_arrow",
		callback = function()
			window:hide()
		end,
	})
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


-- Browse: Pandora's genre categories, then the ready-made stations of one; a press on a station asks, then
-- makes it in the account and plays it (the helper keeps Pandora's list for a day)
function _showGenres(self)
	local window = Window("text_list", self:string("PANDORA_BROWSE"))
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	menu:setItems({ { text = self:string("PANDORA_LOADING"), style = "item_no_arrow" } })
	self:tieAndShowWindow(window)
	self:_helper("/genres", function(answer, reason)
		local rows = {}
		local items = answer and type(answer.categories) == "table" and answer.categories or {}
		for _, category in ipairs(items) do
			if type(category) == "table" and trim(category.name) ~= "" and tonumber(category.index) then
				local name, index = trim(category.name), tonumber(category.index)
				rows[#rows + 1] = {
					text = name .. "  (" .. tostring(tonumber(category.count) or 0) .. ")", sound = "WINDOWSHOW",
					callback = function()
						self:_showGenre(index, name)
					end,
				}
			end
		end
		self:_result("browse: " .. (answer and (tostring(#rows) .. " categories") or ("FAILED " .. tostring(reason))))
		if #rows == 0 then
			local token = "PANDORA_NOTHING"
			if not answer then
				token = (reason == "signin") and "PANDORA_NEED_SIGNIN" or "PANDORA_FAILED"
			end
			rows[1] = { text = self:string(token), style = "item_no_arrow" }
		end
		menu:setItems(rows)
	end, 60000)
end


function _showGenre(self, index, name)
	local window = Window("text_list", name)
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	menu:setItems({ { text = self:string("PANDORA_LOADING"), style = "item_no_arrow" } })
	self:tieAndShowWindow(window)
	self:_helper("/genre?i=" .. string.format("%d", index), function(answer, reason)
		local rows = {}
		local items = answer and type(answer.stations) == "table" and answer.stations or {}
		for _, item in ipairs(items) do
			if type(item) == "table" and trim(item.token) ~= "" and trim(item.name) ~= "" then
				local found = { token = trim(item.token), name = trim(item.name) }
				rows[#rows + 1] = {
					text = found.name, sound = "WINDOWSHOW", style = "item_no_arrow",
					callback = function()
						self:_confirmMake(found)
					end,
				}
			end
		end
		self:_result("browse " .. name .. ": " .. (answer and (tostring(#rows) .. " stations") or ("FAILED " .. tostring(reason))))
		if #rows == 0 then
			rows[1] = { text = self:string(answer and "PANDORA_NOTHING" or "PANDORA_FAILED"), style = "item_no_arrow" }
		end
		menu:setItems(rows)
	end, 60000)
end


-- the list of what Pandora found for a text, its best matches first
function _showSearch(self, text)
	S.lastSearch = text
	local window = Window("text_list", tostring(self:string("PANDORA_SEARCH")) .. ": " .. text)
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	menu:setItems({ { text = self:string("PANDORA_LOADING"), style = "item_no_arrow" } })
	self:tieAndShowWindow(window)
	self:_helper("/search?q=" .. urlEncode(text), function(answer, reason)
		local rows = {}
		local items = answer and type(answer.results) == "table" and answer.results or {}
		for _, item in ipairs(items) do
			if type(item) == "table" and trim(item.token) ~= "" and trim(item.name) ~= "" then
				local found = { token = trim(item.token), name = trim(item.name) }
				local label = found.name
				if item.kind == "song" then
					label = label .. "\n" .. tostring(self:string("PANDORA_SONG_BY")) .. " " .. trim(item.artist)
				elseif item.kind == "genre" then
					label = label .. "\n" .. tostring(self:string("PANDORA_GENRE_STATION"))
				else
					label = label .. "\n" .. tostring(self:string("PANDORA_ARTIST"))
				end
				rows[#rows + 1] = {
					text = label, sound = "WINDOWSHOW", style = "item_no_arrow",
					callback = function()
						self:_confirmMake(found)
					end,
				}
			end
		end
		self:_result("search '" .. text .. "': " .. (answer and tostring(#rows) or ("FAILED " .. tostring(reason)))
			.. (rows[1] and (", first: " .. string.gsub(rows[1].text, "\n", " / ")) or ""))
		if #rows == 0 then
			local token = "PANDORA_NOTHING"
			if not answer then
				token = (reason == "signin") and "PANDORA_NEED_SIGNIN" or "PANDORA_FAILED"
			end
			rows[1] = { text = self:string(token), style = "item_no_arrow" }
		end
		menu:setItems(rows)
	end, 45000)
end


function _search(self)
	local entry
	entry = self:_textEntry("PANDORA_SEARCH", function(text)
		self:_later(200, function()
			pcall(function()
				entry:hide()
			end)
			self:_showSearch(text)
		end)
	end, "PANDORA_CHARS_SEARCH", S.lastSearch)
end


------------------------------------------------------------------------------- Settings and the account

function _textEntry(self, titleToken, onDone, charsToken, initial)
	local window = Window("input", self:string(titleToken), 'setuptitle')
	window:setAllowScreensaver(false)
	local value = Textinput.textValue(initial or "", 1, 100)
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
		self:string(charsToken or "PANDORA_CHARS_ACCOUNT")
	)
	local backspace = Keyboard.backspace()
	local group = Group('keyboard_textinput', { textinput = textinput, backspace = backspace })
	window:addWidget(group)
	window:addWidget(Keyboard('keyboard', 'qwerty', textinput))
	window:focusWidget(group)
	self:tieAndShowWindow(window)
	return window
end


-- (named _showSettings: every applet object already holds a field "_settings", its stored settings)
function _showSettings(self)
	local window = Window("text_list", self:string("PANDORA_SETTINGS"))
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	local function rows(account)
		local items = {}
		if type(account) == "table" and account.signedIn then
			items[#items + 1] = {
				text = self:string(account.subscriber and "PANDORA_ACCOUNT_PAID" or "PANDORA_ACCOUNT_FREE"),
				style = "item_no_arrow",
			}
			items[#items + 1] = {
				text = self:string("PANDORA_SIGN_OUT"), sound = "WINDOWSHOW", style = "item_no_arrow",
				callback = function()
					self:_signOut(window)
				end,
			}
		else
			items[#items + 1] = {
				text = self:string(account and "PANDORA_NOT_SIGNED_IN" or "PANDORA_LOADING"), style = "item_no_arrow",
			}
			items[#items + 1] = {
				text = self:string("PANDORA_SIGN_IN"), sound = "WINDOWSHOW",
				callback = function()
					self:_signIn(window)
				end,
			}
		end
		-- the order of My Stations: a press changes it (kept in the applet's settings on the radio)
		local byName = (self:getSettings() or {}).order == "name"
		items[#items + 1] = {
			text = self:string(byName and "PANDORA_ORDER_NAME" or "PANDORA_ORDER_PANDORA"), sound = "SELECT",
			style = "item_no_arrow",
			callback = function()
				local settings = self:getSettings() or {}
				settings.order = (settings.order == "name") and "pandora" or "name"
				self:storeSettings()
				self:_result("station order: " .. settings.order)
				self:_later(50, function()
					pcall(rows, account)
				end)
			end,
		}
		items[#items + 1] = { text = tostring(self:string("PANDORA_VERSION")) .. " " .. VERSION, style = "item_no_arrow" }
		items[#items + 1] = { text = "\194\169 2026 Hieronymus Fox", style = "item_no_arrow" }
		menu:setItems(items)
	end
	rows(nil)
	self:tieAndShowWindow(window)
	self:_helper("/account", function(account)
		if account then
			S.timeoutMinutes = tonumber(account.timeout) or S.timeoutMinutes
		end
		pcall(rows, account or {})
	end, 8000)
end


-- Sign in: the account's email, then its password, on the radio's own keyboard. Both go to the helper in a file
-- in memory that the helper removes as it reads it, not in a request, because the interface can log requests;
-- neither is written to a log, a result mark or the radio's settings.
function _signIn(self, settings)
	local nameEntry
	nameEntry = self:_textEntry("PANDORA_ACCOUNT_NAME", function(name)
		self:_later(200, function()
			local passEntry
			passEntry = self:_textEntry("PANDORA_ACCOUNT_PASSWORD", function(password)
				self:_later(200, function()
					pcall(function()
						passEntry:hide()
					end)
					pcall(function()
						nameEntry:hide()
					end)
					pcall(function()
						settings:hide()
					end)
					self:_signInWith(name, password)
				end)
			end)
		end)
	end)
end


function _signInWith(self, name, password)
	local f = io.open(SIGNIN_FILE, "w")
	if not f then
		self:_message("PANDORA_SIGNIN_FAILED", 4000)
		return
	end
	f:write(name, "\n", password, "\n")
	f:close()
	self:_showWaiting("PANDORA_SIGNING_IN")
	self:_helper("/signin", function(account, reason)
		os.remove(SIGNIN_FILE)
		self:_hideWaiting()
		local ok = type(account) == "table" and account.signedIn
		self:_result("sign-in: " .. (ok and ("signed in, kept as " .. tostring(account.kept))
			or ("not signed in: " .. tostring(reason))))
		if ok then
			S.timeoutMinutes = tonumber(account.timeout) or S.timeoutMinutes
			self:_message("PANDORA_SIGNED_IN", 3000)
		elseif reason == "wrong" then
			self:_message("PANDORA_SIGNIN_WRONG", 4500)
		else
			log:warn("Pandora: sign-in failed: ", tostring(reason))
			self:_message("PANDORA_SIGNIN_FAILED", 4500)
		end
		self:_showSettings()
	end, 120000)
end


function _signOut(self, settings)
	self:_helper("/signout", function(account, reason)
		self:_result("sign-out: " .. (account and "done" or ("FAILED " .. tostring(reason))))
		pcall(function()
			settings:hide()
		end)
		self:_message(account and "PANDORA_SIGNED_OUT" or "PANDORA_FAILED", 3000)
		self:_showSettings()
	end, 30000)
end


------------------------------------------------------------------------------- the applet's own list

function menu(self)
	pcall(function()
		self:_ensureHelper()
	end)
	local window = Window("icon_list", self:string("PANDORA"))
	local list = SimpleMenu("menu")
	list:addItem({
		-- the knob icon (a star would read as favorites)
		text = self:string("PANDORA_STATIONS"), icon = picture("applets/SiriusXM/channels_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_showStations()
		end,
	})
	list:addItem({
		-- two crossing arrows (tools\sxmicon\make_pandora_row_icons.py)
		text = self:string("PANDORA_SHUFFLE"), icon = picture("applets/Pandora/shuffle_icon.png"),
		-- "item_play": the stock style of an icon row that plays, without the ">" (in an icon list the skin's
		-- "item_no_arrow" keeps the arrow on a row that is not selected: QVGAbaseSkinApplet.lua)
		sound = "SELECT", style = "item_play",
		callback = function()
			self:_shuffle()
		end,
	})
	list:addItem({
		text = self:string("PANDORA_BROWSE"), icon = picture("applets/SiriusXM/categories_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_showGenres()
		end,
	})
	list:addItem({
		text = self:string("PANDORA_SEARCH"), icon = picture("applets/SiriusXM/search_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_search()
		end,
	})
	-- no "This Song" row: the knob pressed in on Now Playing opens that list
	list:addItem({
		text = self:string("PANDORA_SETTINGS"), icon = picture("applets/SiriusXM/settings_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_showSettings()
		end,
	})
	window:addWidget(list)
	self:tieAndShowWindow(window)
	return window
end
