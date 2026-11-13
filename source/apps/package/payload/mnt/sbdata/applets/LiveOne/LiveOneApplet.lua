-- LiveOneApplet.lua - LiveOne (Slacker's successor): the public station tree browsed with no account, and a
-- station played track after track through Standalone Radio's `episode` player, each track's signed next-track
-- call made by the native helper `lorelay` on 127.0.0.1.
--
-- Two local services:
--   - the radio's own HTTPS proxy (127.0.0.1:8765/https/...), through which this applet reads LiveOne's public
--     station tree (plain GET, no account, no signature);
--   - the LiveOne helper `lorelay` (127.0.0.1:17891), which answers GET /next?sid=<station>&last=<id> with the
--     current track's unencrypted HLS address and its fields (tools\liveone\CONTRACT.md). The applet hands that
--     address to Standalone Radio as an `episode`; when the player stops at the track's clean end, it asks the
--     helper for the next track. No signing or account is done in this applet.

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

local function hookOn()
	local f = io.open("/etc/squeezeplay/userpath/SiriusXM/testhook", "r")
	if f then
		f:close()
		return true
	end
	return false
end
local log = require("jive.utils.log").logger(hookOn() and "LiveOne" or "applet.LiveOne")
if hookOn() then
	pcall(function()
		log:setLevel("info")
	end)
end

local appletManager = appletManager
local jnt = jnt

-- the radio's HTTPS GET proxy (Standalone Base), and the LiveOne helper
local PROXY_HOST, PROXY_PORT = "127.0.0.1", 8765
local HELPER_HOST, HELPER_PORT = "127.0.0.1", 17891
-- shown under Settings, Info
local VERSION = "0.1.29"
-- where a sign-in's name and password are left for the helper (memory only; the helper removes it as it reads)
local SIGNIN_FILE = "/tmp/lorelay.signin"
local APPLET_DIR = "/usr/share/jive/applets/LiveOne"
local HELPER = APPLET_DIR .. "/lorelay"
local CA = "/usr/share/jive/applets/StandaloneBase/cacert.pem"
-- Never a second helper beside a running one: it signs in before it opens its port, about 35 s.
-- The helper keeps its visitor in STATE_DIR (a device id, an account id and a refresh token, as LiveOne's own app
-- keeps them), so that a station goes on after a reboot instead of starting over as a new visitor. The folder is
-- the radio's own settings store; the file is the helper's, readable by it alone, and is in no log.
local STATE_DIR = "/etc/squeezeplay/userpath/LiveOne"
local HELPER_PID = "/tmp/lorelay.pid"
-- at low priority (`nice 10`): its sign-in is about 30 s of processor work and must not slow the interface or
-- the audio (the decoder is at -15, the interface at 0)
-- NO_INHERIT runs in the starting shell before the helper and closes every descriptor the shell inherited from
-- the player except 0, 1 and 2; otherwise a helper started while a station plays keeps a copy of that station's
-- socket, and the connection stays open after the player closes it.
local NO_INHERIT = "for f in /proc/$$/fd/*; do f=${f##*/}; case $f in 0|1|2) ;; *) eval \"exec $f>&-\" 2>/dev/null ;; esac; done; "
local START = "pidof lorelay >/dev/null || (mkdir -p " .. STATE_DIR .. "; " .. NO_INHERIT .. "nice -n 10 '" .. HELPER .. "' --serve --ca '" .. CA
	.. "' --port " .. tostring(HELPER_PORT) .. " --state " .. STATE_DIR .. "/visitor"
	.. " </dev/null >> /tmp/lorelay.log 2>&1 & echo $! > " .. HELPER_PID .. ")"

-- How long the helper lives: started two minutes into every boot (LiveOneMeta.lua) and never stopped
-- (IDLE_STOP = nil), since a cold helper is slow to its first track and an idle one costs little memory and no
-- processor. A number here (seconds with no track asked for or played) brings the idle stop back. What is known
-- about the helper is kept outside the applet's own object, which the interface gives back whenever the applet's
-- last window closes: in a table under `package.loaded`, which stays.
local IDLE_STOP = nil
-- The play state is kept in this table too (which play is current, the track counter, the watch timer, the end
-- hook): on the applet's own object a second press on the same station, after the object was given back, could
-- leave two watches advancing tracks.
local helperState = package.loaded["applets.LiveOne._helperState"]
if not helperState then
	helperState = {}
	package.loaded["applets.LiveOne._helperState"] = helperState
end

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
	if string.find(line, "lorelay", 1, true) then
		return pid
	end
	return nil
end

local function stopHelper()
	local pid = helperPid()
	if pid then
		local ok, bsp = pcall(require, "squeezeos_bsp")
		if ok and bsp and bsp.kill then
			pcall(function()
				bsp.kill(pid, 15)
			end)
		else
			os.execute("kill " .. tostring(pid))
		end
	end
	os.remove(HELPER_PID)
end

-- one look a minute while a helper of ours runs; it ends itself when the helper is gone
local function watchIdle(log)
	if not IDLE_STOP or helperState.timer then
		return
	end
	helperState.timer = Timer(60000, function()
		local stop = false
		if not helperPid() then
			stop = true
		elseif os.time() - (helperState.lastUse or os.time()) >= IDLE_STOP then
			pcall(function()
				log:info("LiveOne: nothing asked for or played in ", tostring(IDLE_STOP), " s; the helper is stopped")
			end)
			stopHelper()
			stop = true
		end
		if stop and helperState.timer then
			helperState.timer:stop()
			helperState.timer = nil
		end
	end)
	helperState.timer:start()
end

-- LiveOne's public station tree (slacker.liveone.com/mixer/stationtree/...): the top categories
local TREE_ROOT = "https://slacker.liveone.com/mixer/stationtree/LIVEXLIVE/US/categories/1/1900/categories"
-- Station search as LiveOne's own Android app asks it (app 9.23.1, request\o0.java); the answer is a JSON list.
-- The tree's own .../stationtree/.../search/quicksearch answers 404.
local SEARCH = "https://www.slacker.com/search/quicksearch?searchFor=station&includeFilter=basic&maxResults=25"
	.. "&explicit=1&newsearch=1&territory=US&site=slacker&query="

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


-- a picture of this applet's or the SiriusXM applet's folder as a row's icon (nil when it cannot be read)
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


function _result(self, text)
	if not hookOn() then
		return
	end
	local f = io.open("/tmp/lo_result", "a")
	if f then
		f:write(os.date("%H:%M:%S"), " ", tostring(text), "\n")
		f:close()
	end
end


------------------------------------------------------------------------------- local GETs (proxy and helper)

-- one GET to a local service (the proxy or the helper); the callback gets (body, nil) or (nil, reason), once
function _get(self, host, port, path, callback, patience)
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
	http = SocketHttp(jnt, host, port, "liveone")
	http:fetch(request)
end


-- a public-tree GET through the radio's HTTPS proxy; `url` is a full https address the tree gave
function _treeGet(self, url, callback)
	local path = "/https/" .. string.gsub(tostring(url), "^https?://", "")
	self:_get(PROXY_HOST, PROXY_PORT, path, function(body, reason)
		if not body then
			callback(nil, reason)
			return
		end
		if not json then
			callback(nil, "no json")
			return
		end
		local ok, data = pcall(function()
			return json.decode(body)
		end)
		if not ok or type(data) ~= "table" then
			callback(nil, "not JSON")
			return
		end
		callback(data)
	end)
end


-- the href of a link of the named relation on a tree item
local function linkOf(item, rel)
	if type(item) ~= "table" or type(item.links) ~= "table" then
		return nil
	end
	for _, link in ipairs(item.links) do
		if type(link) == "table" and link.rel == rel and type(link.href) == "string" then
			return link.href
		end
	end
	return nil
end


-- A tree item's id. A station carries `sid` ("stations/1/183") and `objectId` "station:stations/1/183"; a category
-- carries `objectId` "stationCategory:1931", so `objectId` alone does not tell the two apart.
local function objectIdOf(item)
	if type(item) ~= "table" then
		return nil
	end
	if type(item.sid) == "string" and item.sid ~= "" then
		return item.sid
	end
	local id = item.objectId or item.id
	if type(id) == "string" then
		id = (string.gsub(id, "^station:", ""))
	end
	return id
end


local function isStation(id)
	return type(id) == "string" and string.match(id, "^stations/") ~= nil
end


------------------------------------------------------------------------------- the helper: a track at a time

-- ask the helper for the current/next track of a station; the callback gets the decoded track table, or nil and a
-- reason. The helper keeps the station's own last-track state, so `last` is advisory (CONTRACT.md).
function _nextTrack(self, sid, last, callback, how, heard)
	-- `last` is the id of the track just played, when it played to its end: the helper reports it to LiveOne as
	-- LiveOne's own app does (docs\LIVEONE_APK_FINDINGS.md 2).
	-- `how` is "Skip" with `heard` seconds when the listener skipped it (the app's own words; nil: it ended).
	local path = "/next?sid=" .. urlEncode(sid) .. "&last=" .. urlEncode(last or "")
		.. ((last and last ~= "") and ("&end=" .. (how or "End")
			.. (heard and ("&elapsed=" .. string.format("%d", heard)) or "")) or "")
	self:_get(HELPER_HOST, HELPER_PORT, path, function(body, reason)
		if not body then
			self:_ensureHelper()
			callback(nil, reason or "no helper", true)      -- true: nothing answered (the helper is not up yet)
			return
		end
		if not json then
			callback(nil, "no json")
			return
		end
		local ok, data = pcall(function()
			return json.decode(body)
		end)
		if not ok or type(data) ~= "table" or type(data.url) ~= "string" or data.url == "" then
			callback(nil, (type(data) == "table" and data.error) or "no track")
			return
		end
		data.art = self:_coverSized(data.art)
		data.nextart = self:_coverSized(data.nextart)
		callback(data)
	-- 60 s of patience: the helper skips replies that are not HLS and asks again, about 5 s each, and several can
	-- come in a row; a shorter limit gives up, asks again, and throws a track away
	end, 60000)
end


-- A cover's address at the size the Now Playing view shows. The helper gives LiveOne's picture at 300 pixels; the
-- same address ends in /150.jpg for 150 (about 8 KB against 26 KB). Small Art draws the cover at 143, and the 300
-- picture costs a fetch, a render and a second scaling while a song starts. A view larger than 150 keeps 300; when
-- the view cannot be read yet (Now Playing not opened since boot) Small Art is assumed.
function _coverSized(self, art)
	if type(art) ~= "string" or not string.match(art, "/300%.jpg$") then
		return art
	end
	local side = 143
	pcall(function()
		local nowPlaying = appletManager:getAppletInstance("NowPlaying")
		local size = nowPlaying and nowPlaying:getSelectedStyleParam("artworkSize")
		side = tonumber(string.match(tostring(size), "^(%d+)")) or side
	end)
	if side <= 150 then
		return (string.gsub(art, "/300%.jpg$", "/150.jpg"))
	end
	return art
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


-- Start the helper: called when the menu is opened and when a play finds no helper. Never in a boot's first two
-- minutes: the radio reboots itself at about 75 s of uptime when the helper is alive at that mark
-- (LiveOneMeta.lua). At most one start in 20 s; a start while one runs fails to bind its port and exits.
-- It takes about 14 s to come up, so a play in that time is answered "try again".
function _ensureHelper(self)
	local up = uptime()
	if not up or up < 120 then
		return false
	end
	helperState.lastUse = os.time()
	if helperPid() then
		watchIdle(log)
		return true
	end
	if helperState.startedAt and os.time() - helperState.startedAt < 20 then
		return true
	end
	local f = io.open(HELPER, "r")
	if not f then
		return false
	end
	f:close()
	helperState.startedAt = os.time()
	log:info("LiveOne: starting the helper")
	os.execute(START)
	watchIdle(log)
	return true
end


------------------------------------------------------------------------------- the listener's own Skip

-- The forward button skips the LiveOne song that is playing, as LiveOne's own app does: the next track is asked
-- for with the report "Skip" and the seconds heard, and LiveOne counts the skip (a visitor has about six; the
-- count left comes with every track). The button's action is listened to once, for as long as the interface
-- runs, ahead of every screen (as Standalone Radio listens to pause and stop); it is taken only while a LiveOne
-- track is playing, and passed on untouched at every other time. What a press does is the playing track's own
-- function (helperState.skip, set in _watchEpisode), kept outside the applet's object like the rest there.
function _skipListener(self)
	if helperState.skipHandle then
		return
	end
	local function press()
		local skip = helperState.skip
		if type(skip) == "function" then
			local ok, taken = pcall(skip)
			if ok and taken then
				return EVENT_CONSUME
			end
		end
		return EVENT_UNUSED
	end
	-- the action: what a remote control's forward button becomes
	helperState.skipHandle = Framework:addActionListener("jump_fwd", helperState, press, -100)
	-- The radio's own forward button never becomes that action while a player is chosen: the stock player
	-- handler takes the key press itself and consumes it (SlimBrowserApplet.lua, _installPlayerKeyHandler:
	-- KEY_FWD is "fwd", which calls the player's own next-track and returns EVENT_CONSUME), before the firmware
	-- turns unclaimed keys into actions (Framework.lua, init: priority 9999). So the key press is listened to as
	-- well, ahead of that handler (a negative priority is called before every other listener).
	helperState.skipKeyHandle = Framework:addListener(EVENT_KEY_PRESS, function(event)
		if event:getKeycode() ~= KEY_FWD then
			return EVENT_UNUSED
		end
		return press()
	end, -100)
end


-- a skip asked for from outside a button (the test hook); true when a LiveOne track took it
function _skip(self)
	local skip = helperState.skip
	if type(skip) ~= "function" then
		return false
	end
	local ok, taken = pcall(skip)
	return (ok and taken) and true or false
end


------------------------------------------------------------------------------- playing a station

-- play a station: ask the helper for its first track, hand it over as an episode, then advance when it ends
function _play(self, station)
	local radio = self:_radio()
	if not radio or type(radio._playStation) ~= "function" then
		log:warn("LiveOne: Standalone Radio is not there")
		self:_message("LIVEONE_NO_PLAYER")
		return
	end
	if station.premium then
		self:_message("LIVEONE_PREMIUM", 4500)
		return
	end
	helperState.gen = (helperState.gen or 0) + 1
	local gen = helperState.gen
	self:_showWaiting("LIVEONE_LOADING")
	self:_result("play " .. tostring(station.name) .. " sid=" .. tostring(station.sid))
	-- The press goes to Now Playing at once, with the channel's name and picture, and stays there until the track
	-- comes. The player's Now Playing record is opened for the channel under a new station count, which also opens
	-- the screen (StandaloneRadioApplet.lua, onPublished). If anything else is chosen while the track is awaited,
	-- the player's count moves on and the track is dropped when it comes, so nothing starts by itself later.
	local player = radio.streamPlayer
	local okHold, problemHold = pcall(function()
		local cur = player.desiredStation
		if type(cur) == "table" and cur.id == "liveone:" .. station.sid and player.playbackActive then
			return                                  -- this channel is playing: its record is already there
		end
		local held = player:hold()                 -- a new station count (StreamPlayer.lua, hold)
		radio.baseNowPlaying:activate({
			id = "liveone:" .. station.sid, stationuuid = "liveone-" .. urlEncode(station.sid),
			providerId = station.sid, name = station.name, episode = true,
			source = "liveone", provider = "liveone", tags = "LiveOne",
			favicon = station.image, remoteLogo = station.image,
		}, held)
	end)
	self:_result("now playing held: " .. (okHold and "ok" or ("FAILED " .. tostring(problemHold))))
	local heldGen = type(player) == "table" and player.stationGeneration or nil
	if okHold then
		self:_later(2500, function()
			if gen == helperState.gen then
				self:_hideWaiting()
			end
		end)
	end
	local function giveUp()
		-- no track: the record opened above is closed again, unless something else is playing under it
		pcall(function()
			if player.stationGeneration == heldGen and not player.playbackActive then
				radio.baseNowPlaying:release()
			end
		end)
	end
	-- The helper needs about 14 s to come up and is started when the menu opens, so a first press can find it not
	-- yet listening. While nothing answers, the press waits and asks again every 3 s, for up to 75 s (a helper
	-- started after a boot opens its port only when signed in, about 35 s after its start).
	local tries = 0
	local ask
	ask = function()
		self:_nextTrack(station.sid, "", function(track, reason, nothingAnswered)
			if gen ~= helperState.gen then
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
				log:warn("LiveOne: no track for ", tostring(station.name), ": ", tostring(reason))
				giveUp()
				self:_message("LIVEONE_FAILED", 4500)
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




-- test hook only (LiveOneMeta.lua, failnext): the next n tracks get an address that answers 404
function _testFailNext(self, n)
	helperState.testFailCount = n
end


-- hand one track to Standalone Radio as an episode (the HLS plays out and the player stops; no restart);
-- `following` is true for a song that follows another (an end, a skip), nil for the first after a press
function _playTrack(self, radio, station, track, gen, following)
	local id = "liveone:" .. station.sid
	-- Each track gets its own id in the player's Now Playing record (the record's track id is made from
	-- stationuuid): the stock Now Playing keeps a picture under the track's id, so with one id for every track the
	-- screen falls back to the first track's cover. `id` stays the station's.
	helperState.trackCount = (helperState.trackCount or 0) + 1
	local st = {
		id = id, stationuuid = "liveone-" .. urlEncode(station.sid) .. "-" .. tostring(helperState.trackCount),
		providerId = station.sid,
		name = station.name, url = track.url,
		-- A track is either an unencrypted AAC-LC HLS playlist (checked by the helper) or one plain MP3 file (LiveOne
		-- sends either). Both are finite, so the track is played as an episode and the player stops at its clean end.
		codec = (track.codec == "mp3") and "mp3" or "aac", hls = (track.hls ~= false) and true or nil,
		episode = true, codecChecked = true,
		source = "liveone", provider = "liveone", tags = "LiveOne",
		-- Now Playing shows an episode's own fields, never a stream title (StandaloneBaseNowPlaying.lua, _snapshot:
		-- title = episodeTitle or the station's name, artist and album = podcast). The track's own title, artist and
		-- album are put into the record by Standalone Radio (_snapshot: trackFields); the two episode fields show
		-- should that not be there.
		trackFields = { title = trim(track.title), artist = trim(track.artist), album = trim(track.album) },
		-- a following song does not call the Now Playing screen up (StandaloneRadioApplet.lua, onPublished)
		followOn = following and true or nil,
		episodeTitle = (trim(track.title) ~= "" and trim(track.title)) or nil,
		podcast = (trim(track.artist) ~= "" and trim(track.artist)) or nil,
		duration_ms = (tonumber(track.tlen) or 0) > 0 and tonumber(track.tlen) * 1000 or nil,
		-- The track's cover is the record's picture from its first moment (the station's own picture when the track has
		-- none). Handed over later it comes too late: the record's first notice to the screen has no picture, and the
		-- screen then asks for one under the track's id and waits about 20 s for a 404 before it shows the cover.
		favicon = (type(track.art) == "string" and string.match(track.art, "^https?://") and track.art) or station.image,
		remoteLogo = (type(track.art) == "string" and string.match(track.art, "^https?://") and track.art) or station.image,
	}
	if following then
		self:_result("Now Playing not called up: a following song")
	end
	if (helperState.testFailCount or 0) > 0 then -- test hook only (failnext)
		helperState.testFailCount = helperState.testFailCount - 1
		st.url, st.codec, st.hls = "http://127.0.0.1/uesr-test-404.mp3", "mp3", nil
	end
	log:info("LiveOne: playing a track of ", tostring(station.name))
	local genBefore = type(radio.streamPlayer) == "table" and radio.streamPlayer.stationGeneration or nil
	if not following then
		helperState.failures = 0
	end
	-- the watch is in place before the player starts, so a failure during the start is heard
	self:_watchEpisode(radio, station, track, gen, genBefore, st.stationuuid)
	local ok, problem = pcall(function()
		radio:_playStation(st)
	end)
	if not ok then
		if helperState.watchTimer then
			helperState.watchTimer:stop()
			helperState.watchTimer = nil
		end
		helperState.endHook = nil
		log:warn("LiveOne: play failed: ", tostring(problem))
		self:_result("handed to the player: FAILED " .. tostring(problem))
		self:_message("LIVEONE_NO_PLAYER")
		return
	end
	self:_result("handed to the player")
end


-- Load a coming track's cover into the radio's own picture cache while the current track plays, so that it is
-- there when the track starts instead of being fetched and rendered while the radio is busy starting the song.
-- The stock Now Playing does the same for the next item of a playlist (NowPlayingApplet.lua, fetchArtwork with
-- an icon nobody shows); the cache is keyed by the picture's id and size, so the id is built as the current
-- track's is, with the coming cover's address in place of the current one.
function _preloadCover(self, art, curArt)
	if type(art) ~= "string" or not string.match(art, "^https?://") or self.preloaded == art then
		return
	end
	local ok, note = pcall(function()
		local current = appletManager:callService("getCurrentPlayer")
		local server = current and current:getSlimServer()
		local status = current and current:getPlayerStatus()
		local item = status and type(status.item_loop) == "table" and status.item_loop[1]
		local iconId = item and (item["icon-id"] or item["icon"])
		local nowPlaying = appletManager:getAppletInstance("NowPlaying")
		local size = nowPlaying and nowPlaying:getSelectedStyleParam("artworkSize")
		if not server or type(iconId) ~= "string" or not size then
			return "not ready: icon id " .. type(iconId) .. ", size " .. tostring(size)
		end
		local nextId
		for _, form in ipairs({ function(u) return u end, urlEncode }) do
			local from = type(curArt) == "string" and form(curArt)
			local a, b
			if from then
				a, b = string.find(iconId, from, 1, true)
			end
			if a then
				nextId = string.sub(iconId, 1, a - 1) .. form(art) .. string.sub(iconId, b + 1)
				break
			end
		end
		if not nextId then
			return "icon id not understood: " .. string.sub(iconId, 1, 90)
		end
		server:fetchArtwork(nextId, Icon("artwork"), size)
		self.preloaded = art
		return "asked, size " .. tostring(size)
	end)
	self:_result("coming cover: " .. tostring(note))
end


-- When a track's episode ends at its clean end, ask the helper for the next track and play it. The player signals
-- an episode's end by dropping our station and not by an intentional stop (StreamPlayer.lua: episode EOF drains,
-- then the player stops); this watches for that. A newer play, a user stop, or a switch to another station ends
-- the watch.
function _watchEpisode(self, radio, station, track, gen, genBefore, uuid)
	if helperState.watchTimer then
		helperState.watchTimer:stop()
		helperState.watchTimer = nil
	end
	local player = radio.streamPlayer
	if type(player) ~= "table" then
		return
	end
	local id = "liveone:" .. station.sid
	local tlen = tonumber(track.tlen) or 0
	local seen, nearEnd, handed, deckDone = false, false, false, false
	-- The next track is asked for 40 s before this one ends and kept, so that the end hands it over at once;
	-- asked at the end, the answer adds seconds of silence between tracks.
	local nextReady, nextAsked, over = nil, false, false
	local function askNext()
		nextAsked = true
		self:_nextTrack(station.sid, track.tid or "", function(nextTrack, reason)
			if gen ~= helperState.gen then
				return
			end
			self:_result("next track " .. (nextTrack and "ready" or ("FAILED " .. tostring(reason))))
			if over then
				if nextTrack then
					self:_playTrack(radio, station, nextTrack, gen, true)
				else
					-- no next track: the Now Playing record kept open at the end is given up now
					pcall(function()
						if not player.playbackActive then
							radio.baseNowPlaying:release()
						end
					end)
					self:_message("LIVEONE_ENDED", 4000)
				end
			elseif nextTrack then
				nextReady = nextTrack
				self:_preloadCover(nextTrack.art, track.art)
			else
				nextAsked = false                   -- asked again at the end
			end
		end)
	end
	-- The end of a track, taken from the player itself. When a track's sound has run out the player stops and
	-- tells its Now Playing record "stopped"; the record is then given up, the screen says "Nothing", and a new
	-- record is opened for the next track (StandaloneBaseNowPlaying.lua, updateState). At a track's natural end,
	-- with the next track in hand or asked for, that one message is kept from the record and the next track is
	-- handed over at once: the record stays, and its title changes.
	local timer
	-- a track the player could not play goes on to the next one; a second failure in a row stops the station with
	-- a message, so a lost connection does not run through the station's songs
	local failHandled = false
	local function trackFailed()
		if over then
			return false
		end
		failHandled, over = true, true
		timer:stop()
		helperState.failures = (helperState.failures or 0) + 1
		local failures = helperState.failures
		self:_result("track FAILED in the player, failure " .. tostring(failures) .. " in a row")
		self:_later(20, function()
			if gen ~= helperState.gen then
				return
			end
			if failures >= 2 then
				helperState.failures = 0
				pcall(function()
					player:stop()
				end)
				helperState.gen = helperState.gen + 1
				helperState.skip = nil
				pcall(function()
					if not player.playbackActive then
						radio.baseNowPlaying:release()
					end
				end)
				self:_message("LIVEONE_TRACK_FAILED", 6000)
			elseif nextReady then
				self:_playTrack(radio, station, nextReady, gen, true)
			elseif not nextAsked then
				askNext()
			end                                     -- else: asked and not yet answered; its answer plays it
		end)
		return true
	end
	helperState.endHook = function(stopped, state)
		if gen == helperState.gen and type(stopped) == "table" and stopped.stationuuid == uuid then
			if failHandled then
				return true
			end
			if state == "FAILED" then
				return trackFailed()
			end
		end
		if gen ~= helperState.gen or over or not seen or not nearEnd then
			return false
		end
		if type(stopped) ~= "table" or stopped.id ~= id or not (nextReady or nextAsked) then
			return false
		end
		timer:stop()
		over = true
		self:_result("track over, told by the player; next track " .. (nextReady and "in hand" or "awaited"))
		if nextReady then
			local nextTrack = nextReady
			self:_later(20, function()
				if gen == helperState.gen then
					self:_playTrack(radio, station, nextTrack, gen, true)
				end
			end)
		end                                     -- else its answer plays it (askNext, over)
		return true
	end
	-- asked by Standalone Radio at a STOPPED or FAILED of a LiveOne track (StandaloneRadioApplet.lua, onState);
	-- registered by source, so it holds whatever becomes of the player object
	if type(radio.registerSource) == "function" then
		radio:registerSource("liveone", {
			keepStopped = function(st, state)
				local hook = helperState.endHook
				return hook ~= nil and hook(st, state) == true
			end,
		})
	end
	-- The listener's Skip for this track (see _skipListener). The song goes on while the next one is asked for,
	-- a few seconds, and the next is handed over when it comes. In a track's last 40 s the next one is already
	-- asked for or in hand, with this track reported as heard: a press then goes on to it at once and costs no
	-- skip. true: the press was ours (also when nothing more can be done with it); false: not a LiveOne track.
	local skipping = false
	pcall(function()
		self:_skipListener()
	end)
	helperState.skip = function()
		local cur = player.desiredStation
		if gen ~= helperState.gen or type(cur) ~= "table" or cur.id ~= id then
			return false
		end
		if skipping or over or not seen or not player.playbackActive then
			return true                             -- between two tracks, or a skip already under way
		end
		local heard = (tonumber(cur.position_ms) or 0) / 1000
		local left = tonumber(track.skips)
		self:_result("skip pressed at " .. string.format("%d", heard) .. " s, skips left " .. tostring(track.skips))
		if nextReady then
			skipping, over = true, true
			timer:stop()
			self:_playTrack(radio, station, nextReady, gen, true)
			return true
		end
		if nextAsked then
			skipping, over = true, true             -- its answer plays it (askNext, over)
			return true
		end
		if left and left <= 0 then
			self:_message("LIVEONE_NO_SKIPS", 3500)
			return true
		end
		skipping, nextAsked = true, true
		self:_message("LIVEONE_SKIPPING", 2000)
		self:_nextTrack(station.sid, track.tid or "", function(nextTrack, reason)
			if gen ~= helperState.gen then
				return
			end
			self:_result("skip: next track " .. (nextTrack and ("ready, skips left " .. tostring(nextTrack.skips))
				or ("FAILED " .. tostring(reason))))
			local now = player.desiredStation
			if type(now) ~= "table" or now.id ~= id or not (over or player.playbackActive) then
				return                              -- stopped by hand, or another station chosen, meanwhile
			end
			if not nextTrack then
				skipping, nextAsked = false, false
				if over then
					askNext()                       -- the song ended while the skip was awaited: go on as at an end
				else
					self:_message("LIVEONE_SKIP_FAILED", 3500)
				end
				return
			end
			over = true
			timer:stop()
			self:_playTrack(radio, station, nextTrack, gen, true)
		end, "Skip", heard)
		return true
	end
	-- the track's title as every other station announces one, "Artist - Title"
	local title = trim(track.title)
	if trim(track.artist) ~= "" and title ~= "" then
		title = trim(track.artist) .. " - " .. title
	end
	timer = Timer(500, function()
		if gen ~= helperState.gen then
			timer:stop()
			return
		end
		-- a LiveOne track is being followed: the helper is in use
		helperState.lastUse = os.time()
		local ok = pcall(function()
			local cur = player.desiredStation
			-- "Playing" is our station AND the player's playbackActive. At a clean end the player stops and keeps the
			-- station set (StreamPlayer.lua, stop(): playbackActive = false, desiredStation untouched), so a watch on the
			-- station alone never sees the end. Before the first audio, playbackActive is false too: nothing is judged
			-- until the track has been seen playing.
			local ours = type(cur) == "table" and cur.id == id
			-- The title and the cover are handed over as soon as the player has taken this track (its station count
			-- has moved on, a few seconds before the sound), or at the latest when it is seen playing.
			if ours and not handed and title ~= "" and type(player.callbacks) == "table"
				and type(player.callbacks.onMetadata) == "function"
				and (player.playbackActive or (genBefore ~= nil and player.stationGeneration ~= genBefore)) then
				handed = true
				-- A LiveOne playlist carries no title of its own; the title is set in the player's Now Playing record, which
				-- the cover is tied to.
				local okTitle, problemTitle = pcall(player.callbacks.onMetadata, title, cur, player.stationGeneration)
				self:_result("title handed over: " .. (okTitle and "ok" or ("FAILED " .. tostring(problemTitle)))
					.. " [" .. title .. "] " .. tostring(#title) .. " bytes, album [" .. trim(track.album) .. "]")
				-- The cover. The player looks none up for an episode (StandaloneRadioApplet.lua, onMetadata),
				-- so it is handed over here: LiveOne's own picture of the album when the helper gave one,
				-- else Standalone Radio's lookup by artist and title. Both are tied to the title just set.
				local art = type(track.art) == "string" and string.match(track.art, "^https?://") and track.art
				local okArt, problemArt = pcall(function()
					if art and radio.baseNowPlaying then
						return radio.baseNowPlaying:updateTrackArtwork(art, cur, player.stationGeneration, title)
					elseif radio.trackArtwork then
						radio.trackArtwork:lookup(cur, title, player.stationGeneration)
						return "looked up"
					end
				end)
				self:_result("cover " .. (art and "from LiveOne" or "by lookup") .. ": "
					.. (okArt and tostring(problemArt) or ("FAILED " .. tostring(problemArt))))
			end
			if ours and not player.playbackActive and not seen then
				return                              -- still connecting
			end
			if ours and player.playbackActive then
				if not seen then
					self:_result("seen playing")
					helperState.failures = 0
				end
				seen = true
				local pos = tonumber(cur.position_ms) or 0
				-- the song LiveOne names as coming after this one (OnDeck): its cover is loaded once the start has settled
				if not deckDone and pos >= 45000 then
					deckDone = true
					self:_preloadCover(track.nextart, track.art)
				end
				if tlen > 60 and pos >= tlen * 1000 - 40000 and not nextAsked then
					self:_result("asking for the next track, position " .. tostring(pos) .. " ms")
					askNext()
				end
				-- The next track is not handed on before the end: the player stops everything when the old track's sound runs
				-- out (STMu in StreamPlayer.lua), even while the new one is still being opened. The end is taken from the
				-- player's own stop instead: helperState.endHook below.
				if tlen > 0 and pos >= tlen * 1000 - 8000 then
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
			self:_result("track over: ours=" .. tostring(ours) .. " nearEnd=" .. tostring(nearEnd))
			if type(cur) == "table" and cur.id ~= id then
				return                              -- the user started another station: do not advance
			end
			if not nearEnd then
				return                              -- stopped before the track's last 8 s: a stop by hand
			end
			-- a natural episode end: play the next track
			self:_result("advance " .. tostring(station.name) .. (nextReady and " (next track in hand)" or ""))
			over = true
			if nextReady then
				self:_playTrack(radio, station, nextReady, gen, true)
			elseif not nextAsked then
				askNext()
			end                                 -- else: asked and not yet answered; its answer plays it
		end)
		if not ok then
			timer:stop()
		end
	end)
	helperState.watchTimer = timer
	timer:start()
end


------------------------------------------------------------------------------- station rows and presets

-- a station of the tree: { sid, name, second, premium }
local function stationOf(item)
	local sid = objectIdOf(item)
	if not isStation(sid) then
		return nil
	end
	local tier = type(item.rights) == "table" and tonumber(item.rights.tierToPlay)
	local second = trim(item.tagline)
	if second == "" and type(item.genreNames) == "table" then
		second = trim(table.concat(item.genreNames, ", "))
	end
	local image = type(item.imgPath) == "string" and string.match(item.imgPath, "^https?://") and item.imgPath or nil
	return { sid = sid, name = trim(item.name), second = second, image = image,
		premium = (tier ~= nil and tier > 0) or false }
end


function _presets(self)
	local settings = self:getSettings() or {}
	if type(settings.presets) ~= "table" then
		settings.presets = {}
	end
	return settings.presets
end


function _isPreset(self, station)
	return self:_presets()[station.sid] ~= nil
end


function _setPreset(self, station, on)
	local presets = self:_presets()
	if on then
		presets[station.sid] = station.name
	else
		presets[station.sid] = nil
	end
	self:storeSettings()
	self:_message(on and "LIVEONE_ADDED" or "LIVEONE_REMOVED", 1800)
end


-- the list a + (hold) on a station opens: play, and add to or remove from My Presets
function _stationActions(self, station, onChanged)
	local window = Window("text_list", station.name)
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("LIVEONE_PLAY"), sound = "WINDOWSHOW",
		callback = function()
			window:hide()
			self:_play(station)
		end,
	})
	local isPreset = self:_isPreset(station)
	menu:addItem({
		text = self:string(isPreset and "LIVEONE_REMOVE_PRESET" or "LIVEONE_ADD_PRESET"), sound = "WINDOWSHOW",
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


-- a station row: a press plays it, a hold opens its actions; a premium station shows a note instead of playing
function _stationRow(self, station, onChanged)
	local text = station.name
	if station.premium then
		text = text .. "  \226\152\133"          -- a small star marks a station that needs a paid account
	end
	if station.second and station.second ~= "" then
		text = text .. "\n" .. station.second
	end
	return {
		text = text, sound = "SELECT", style = "item_no_arrow",
		callback = function()
			self:_play(station)
		end,
		cmCallback = function()
			local ok, problem = pcall(function()
				self:_stationActions(station, onChanged)
			end)
			if not ok then
				log:warn("LiveOne: the station actions did not open: ", tostring(problem))
			end
			return EVENT_CONSUME
		end,
	}
end


------------------------------------------------------------------------------- browsing the public tree

function _window(self, title, style)
	local window = Window(style or "text_list", title)
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	menu:setItems({ { text = self:string("LIVEONE_LOADING"), style = "item_no_arrow" } })
	return window, menu
end


-- the items at a tree address: categories drill in, stations become rows (an address may hold either)
function _showItems(self, url, title)
	local window, menu = self:_window(title)
	self:tieAndShowWindow(window)
	self:_treeGet(url, function(data, reason)
		if not data then
			log:warn("LiveOne: tree ", tostring(title), " failed: ", tostring(reason))
			menu:setItems({ { text = self:string("LIVEONE_FAILED"), style = "item_no_arrow" } })
			return
		end
		local items = type(data.content) == "table" and data.content or {}
		local rows = {}
		for _, item in ipairs(items) do
			local id = objectIdOf(item)
			if isStation(id) then
				local station = stationOf(item)
				if station and station.name ~= "" then
					rows[#rows + 1] = self:_stationRow(station, nil)
				end
			elseif type(item) == "table" and trim(item.name) ~= "" then
				-- a (sub)category: open its sections, or its own self link
				local href = linkOf(item, "sections") or linkOf(item, "self")
				local count = tonumber(item.contentCount)
				local label = trim(item.name) .. (count and ("  (" .. tostring(count) .. ")") or "")
				if href then
					rows[#rows + 1] = {
						text = label, sound = "WINDOWSHOW",
						callback = function()
							self:_showItems(href, trim(item.name))
						end,
					}
				end
			end
		end
		self:_result("items " .. tostring(title) .. ": " .. tostring(#rows))
		if #rows == 0 then
			rows[1] = { text = self:string("LIVEONE_NONE"), style = "item_no_arrow" }
		end
		menu:setItems(rows)
	end)
end


function _showGenres(self)
	self:_showItems(TREE_ROOT, tostring(self:string("LIVEONE_GENRES")))
end


------------------------------------------------------------------------------- search (public quicksearch)

-- Search LiveOne's stations at the address its own app uses (SEARCH above).
function _showSearch(self, text)
	self.lastSearch = text
	local window, menu = self:_window(tostring(self:string("LIVEONE_SEARCH")) .. ": " .. text)
	self:tieAndShowWindow(window)
	self:_treeGet(SEARCH .. urlEncode(text), function(data, reason)
		local rows = {}
		-- the reply: { "results": [ { "type": "station", "id": 183, "name": "Classic Rock", "imgPath": ... } ] };
		-- a station's id there is the number the tree gives as "stations/1/<number>". The reply does not say whether a
		-- station needs a paid account.
		local items = type(data) == "table" and type(data.results) == "table" and data.results or {}
		for _, item in ipairs(items) do
			local number = type(item) == "table" and item.type == "station" and tonumber(item.id)
			if number and trim(item.name) ~= "" then
				local image = type(item.imgPath) == "string" and string.match(item.imgPath, "^https?://") and item.imgPath or nil
				rows[#rows + 1] = self:_stationRow({ sid = "stations/1/" .. string.format("%d", number),
					name = trim(item.name), second = "", image = image, premium = false }, nil)
			end
		end
		self:_result("search '" .. text .. "': " .. tostring(#rows))
		if #rows == 0 then
			rows[1] = { text = self:string(data and "LIVEONE_NOTHING" or "LIVEONE_FAILED"), style = "item_no_arrow" }
		end
		menu:setItems(rows)
	end)
end


function _textEntry(self, titleToken, initial, onDone, charsToken, longest)
	local window = Window("input", self:string(titleToken), 'setuptitle')
	window:setAllowScreensaver(false)
	local value = Textinput.textValue(initial or "", 1, longest or 60)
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
		self:string(charsToken or "LIVEONE_CHARS_SEARCH")
	)
	local backspace = Keyboard.backspace()
	local group = Group('keyboard_textinput', { textinput = textinput, backspace = backspace })
	window:addWidget(group)
	window:addWidget(Keyboard('keyboard', 'qwerty', textinput))
	window:focusWidget(group)
	self:tieAndShowWindow(window)
	return window
end


function _search(self)
	local entry
	entry = self:_textEntry("LIVEONE_SEARCH", self.lastSearch or "", function(text)
		self:_later(200, function()
			pcall(function()
				entry:hide()
			end)
			self:_showSearch(text)
		end)
	end)
end


------------------------------------------------------------------------------- My Presets (kept on the radio)

function _showPresets(self)
	local window = Window("text_list", self:string("LIVEONE_PRESETS"))
	local menu = SimpleMenu("menu")
	local presets = self:_presets()
	local list = {}
	for sid, name in pairs(presets) do
		list[#list + 1] = { sid = sid, name = name }
	end
	table.sort(list, function(a, b)
		return string.lower(tostring(a.name)) < string.lower(tostring(b.name))
	end)
	for _, entry in ipairs(list) do
		local station = { sid = entry.sid, name = entry.name, premium = false }
		menu:addItem(self:_stationRow(station, function()
			window:hide()
			self:_showPresets()
		end))
	end
	if #list == 0 then
		menu:addItem({ text = self:string("LIVEONE_NO_PRESETS"), style = "item_no_arrow" })
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


------------------------------------------------------------------------------- Settings

-- (named _showSettings: every applet object already holds a field "_settings", its stored settings, which a
-- function of that name cannot replace)
function _showSettings(self)
	local window = Window("text_list", self:string("LIVEONE_SETTINGS"))
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	-- An account is optional: with none the radio plays as the visitor the helper keeps. The list is shown at once
	-- as "without an account" and corrected when the helper has said whether an account is signed in.
	local function rows(account)
		local items = {}
		if type(account) == "table" and account.signedIn then
			items[#items + 1] = { text = self:string("LIVEONE_SIGNED_IN"), style = "item_no_arrow" }
			items[#items + 1] = {
				text = self:string("LIVEONE_SIGN_OUT"), sound = "WINDOWSHOW",
				callback = function()
					self:_signOut(window)
				end,
			}
		else
			items[#items + 1] = { text = self:string("LIVEONE_ANON"), style = "item_no_arrow" }
			items[#items + 1] = {
				text = self:string("LIVEONE_SIGN_IN"), sound = "WINDOWSHOW",
				callback = function()
					self:_signIn(window)
				end,
			}
		end
		items[#items + 1] = {
			text = self:string("LIVEONE_INFO"), sound = "WINDOWSHOW",
			callback = function()
				local about = Window("text_list", self:string("LIVEONE_INFO"))
				local lines = SimpleMenu("menu")
				lines:addItem({ text = tostring(self:string("LIVEONE")) .. " " .. VERSION, style = "item_no_arrow" })
				lines:addItem({ text = "\194\169 2026 Hieronymus Fox", style = "item_no_arrow" })
				about:addWidget(lines)
				self:tieAndShowWindow(about)
			end,
		}
		menu:setItems(items)
	end
	rows(nil)
	self:tieAndShowWindow(window)
	self:_accountGet("/account", function(account)
		if account then
			pcall(rows, account)
		end
	end, 8000)
end


------------------------------------------------------------------------------- an account (optional)

-- one of the helper's account routes (/account, /signin, /signout); the callback gets the helper's answer
-- ({ signedIn = true or false }), or nil and the reason in the service's own words
function _accountGet(self, route, callback, patience)
	self:_get(HELPER_HOST, HELPER_PORT, route, function(body, reason)
		local data
		if body and json then
			pcall(function()
				data = json.decode(body)
			end)
		end
		if type(data) ~= "table" then
			callback(nil, reason or "no answer")
		elseif data.error then
			callback(nil, tostring(data.error))
		else
			callback(data)
		end
	end, patience)
end


-- Sign in: the account's name, then its password, on the radio's own keyboard. Both go to the helper in a file
-- in memory that the helper removes as it reads it (lorelay.c, read_signin_file), not in a request, because the
-- interface can log requests; neither is written to a log, a result mark or the radio's settings. What is kept,
-- by the helper, is the refresh token the service gives.
function _signIn(self, settings)
	local nameEntry
	nameEntry = self:_textEntry("LIVEONE_ACCOUNT_NAME", "", function(name)
		self:_later(200, function()
			local passEntry
			passEntry = self:_textEntry("LIVEONE_ACCOUNT_PASSWORD", "", function(password)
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
			end, "LIVEONE_CHARS_ACCOUNT", 100)
		end)
	end, "LIVEONE_CHARS_ACCOUNT", 100)
end


function _signInWith(self, name, password)
	local f = io.open(SIGNIN_FILE, "w")
	if not f then
		self:_message("LIVEONE_SIGNIN_FAILED", 4000)
		return
	end
	f:write(name, "\n", password, "\n")
	f:close()
	self:_showWaiting("LIVEONE_SIGNING_IN")
	-- two minutes of patience: the sign-in is four encrypted calls, about 30 s of this radio's processor
	self:_accountGet("/signin", function(account, reason)
		os.remove(SIGNIN_FILE)
		self:_hideWaiting()
		local ok = type(account) == "table" and account.signedIn
		self:_result("sign-in: " .. (ok and "signed in" or ("not signed in: " .. tostring(reason))))
		if ok then
			self:_message("LIVEONE_SIGNED_IN", 3000)
		elseif string.find(tostring(reason), "USERNAME_PASSWORD_INVALID", 1, true) then
			self:_message("LIVEONE_SIGNIN_WRONG", 4500)
		else
			log:warn("LiveOne: sign-in failed: ", tostring(reason))
			self:_message("LIVEONE_SIGNIN_FAILED", 4500)
		end
		self:_showSettings()
	end, 120000)
end


function _signOut(self, settings)
	self:_showWaiting("LIVEONE_SIGNING_OUT")
	self:_accountGet("/signout", function(account, reason)
		self:_hideWaiting()
		self:_result("sign-out: " .. (account and "done" or ("FAILED " .. tostring(reason))))
		pcall(function()
			settings:hide()
		end)
		self:_message(account and "LIVEONE_SIGNED_OUT" or "LIVEONE_FAILED", 3000)
		self:_showSettings()
	end, 120000)
end


------------------------------------------------------------------------------- the applet's own list

function menu(self)
	-- make sure the helper runs, so that it is up by the time a station is chosen
	pcall(function()
		self:_ensureHelper()
	end)
	local window = Window("icon_list", self:string("LIVEONE"))
	local list = SimpleMenu("menu")
	list:addItem({
		text = self:string("LIVEONE_GENRES"), icon = picture("applets/SiriusXM/categories_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_showGenres()
		end,
	})
	list:addItem({
		text = self:string("LIVEONE_SEARCH"), icon = picture("applets/SiriusXM/search_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_search()
		end,
	})
	list:addItem({
		text = self:string("LIVEONE_PRESETS"), icon = picture("applets/SiriusXM/mystations_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_showPresets()
		end,
	})
	list:addItem({
		text = self:string("LIVEONE_SETTINGS"), icon = picture("applets/SiriusXM/settings_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_showSettings()
		end,
	})
	window:addWidget(list)
	self:tieAndShowWindow(window)
	return window
end
