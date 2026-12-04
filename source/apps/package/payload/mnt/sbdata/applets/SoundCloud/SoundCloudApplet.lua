-- SoundCloudApplet.lua - SoundCloud on the radio with no account: Discover, Charts, Search and My Presets read
-- through the native helper `screlay` on 127.0.0.1:17893, and a list played track after track through Standalone
-- Radio's `episode` player (the helper turns each track into plain AAC; after a list's end it goes on with
-- related tracks). Built on the LiveOne applet's play loop.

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
local log = require("jive.utils.log").logger(hookOn() and "SoundCloud" or "applet.SoundCloud")
if hookOn() then
	pcall(function()
		log:setLevel("info")
	end)
end

local appletManager = appletManager
local jnt = jnt

local HELPER_HOST, HELPER_PORT = "127.0.0.1", 17893
-- the app's version number (shown under Settings, About)
local VERSION = "0.1.2"
local APPLET_DIR = "/usr/share/jive/applets/SoundCloud"
local HELPER = APPLET_DIR .. "/screlay"
local CA = "/usr/share/jive/applets/StandaloneBase/cacert.pem"
-- the helper keeps the website's public id here between starts (its own file, owner-only rights, in no log)
local STATE_DIR = "/etc/squeezeplay/userpath/SoundCloud"
local HELPER_PID = "/tmp/screlay.pid"
-- closes every descriptor the starting shell inherited from the player except 0, 1 and 2 (LiveOne 0.1.26: a
-- helper started while a station played kept that station's socket open)
local NO_INHERIT = "for f in /proc/$$/fd/*; do f=${f##*/}; case $f in 0|1|2) ;; *) eval \"exec $f>&-\" 2>/dev/null ;; esac; done; "

-- state kept outside the applet's object, which the interface gives back when its last window closes
local state = package.loaded["applets.SoundCloud._state"]
if not state then
	state = {}
	package.loaded["applets.SoundCloud._state"] = state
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
	for _, folder in ipairs({ "SoundCloud", "SiriusXM" }) do
		local f = io.open("/usr/share/jive/applets/" .. folder .. "/" .. name, "r")
		if f then
			f:close()
			return picture("applets/" .. folder .. "/" .. name)
		end
	end
	return nil
end


local function minutes(seconds)
	seconds = tonumber(seconds) or 0
	if seconds <= 0 then
		return ""
	end
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end


-- a list of genres (one of its rows is "All genres" or "All music genres"): that row first, the others by name;
-- any other list is left in SoundCloud's order
local function genreOrder(items)
	local function name(item)
		return string.lower(tostring(type(item) == "table" and item.t or ""))
	end
	local all
	for i, item in ipairs(items) do
		if type(item) == "table" and item.k ~= "t" and string.find(name(item), "^all .*genres") then
			all = i
			break
		end
	end
	if not all then
		return items
	end
	local rest = {}
	for i, item in ipairs(items) do
		if i ~= all then
			rest[#rest + 1] = item
		end
	end
	table.sort(rest, function(a, b)
		return name(a) < name(b)
	end)
	table.insert(rest, 1, items[all])
	return rest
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
	local f = io.open("/tmp/sc_result", "a")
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
	if string.find(line, "screlay", 1, true) then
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


function _quality(self)
	local settings = self:getSettings() or {}
	return (settings.quality == 96) and 96 or 160
end


-- Start the helper: when the menu opens, when a play finds none, and from SoundCloudMeta.lua two minutes into a
-- boot. Never in a boot's first two minutes (the LiveOne rule: a process alive at about 75 s of uptime rebooted the
-- radio, 2026-11-13). At most one start in 20 s; a second start fails to bind the port and exits.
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
	log:info("SoundCloud: starting the helper")
	-- (the helper writes its own number to HELPER_PID once it listens; a second start finds the port taken and ends)
	os.execute("(mkdir -p " .. STATE_DIR .. "; " .. NO_INHERIT .. "nice -n 10 '" .. HELPER
		.. "' --serve --ca '" .. CA .. "' --port " .. tostring(HELPER_PORT) .. " --state " .. STATE_DIR
		.. " --quality " .. tostring(self:_quality()) .. " --pidfile " .. HELPER_PID
		.. " </dev/null >> /tmp/screlay.log 2>&1 &)")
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
	http = SocketHttp(jnt, HELPER_HOST, HELPER_PORT, "soundcloud")
	http:fetch(request)
end


-- ask, and while the helper is not up yet (it starts in a second or two), ask again every 2 s for up to 20 s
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

-- The forward button goes on to the next track while a SoundCloud track plays (taken before the player's own
-- handler, as LiveOne's Skip; passed on untouched at every other time).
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


------------------------------------------------------------------------------- playing a list

function _nextTrack(self, sid, last, callback)
	self:_ask("/next?sid=" .. urlEncode(sid) .. "&last=" .. urlEncode(last or ""), callback, 45000)
end


-- play a list (station = { sid, name }): its first (or chosen) track, then the next at each track's end
function _play(self, station)
	local radio = self:_radio()
	if not radio or type(radio._playStation) ~= "function" then
		self:_message("SOUNDCLOUD_NO_PLAYER")
		return
	end
	state.gen = (state.gen or 0) + 1
	local gen = state.gen
	self:_showWaiting("SOUNDCLOUD_LOADING")
	self:_result("play " .. tostring(station.name) .. " sid=" .. tostring(station.sid))
	-- Now Playing opens at once with the list's name and stays until the track comes (as LiveOne)
	local player = radio.streamPlayer
	local okHold = pcall(function()
		local held = player:hold()
		radio.baseNowPlaying:activate({
			id = "soundcloud:" .. station.sid, stationuuid = "soundcloud-" .. urlEncode(station.sid),
			providerId = station.sid, name = station.name, episode = true,
			source = "soundcloud", provider = "soundcloud", tags = "SoundCloud",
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
				log:warn("SoundCloud: no track for ", tostring(station.name), ": ", tostring(reason))
				self:_result("first track FAILED " .. tostring(reason))
				pcall(function()
					if player.stationGeneration == heldGen and not player.playbackActive then
						radio.baseNowPlaying:release()
					end
				end)
				self:_message("SOUNDCLOUD_NOTHING_TO_PLAY", 4000)
				return
			end
			if heldGen ~= nil and player.stationGeneration ~= heldGen then
				return      -- something else was chosen meanwhile
			end
			self:_playTrack(radio, station, track, gen)
		end)
	end
	ask()
end


-- hand one track to Standalone Radio as an episode (the helper's plain AAC plays out and the player stops)
function _playTrack(self, radio, station, track, gen, following)
	local id = "soundcloud:" .. station.sid
	state.trackCount = (state.trackCount or 0) + 1
	local art = (type(track.art) == "string" and string.match(track.art, "^https?://") and track.art) or nil
	local st = {
		id = id, stationuuid = "soundcloud-" .. urlEncode(station.sid) .. "-" .. tostring(state.trackCount),
		providerId = station.sid, name = station.name, url = track.url,
		codec = "aac", episode = true, codecChecked = true,
		source = "soundcloud", provider = "soundcloud", tags = "SoundCloud",
		-- SoundCloud tracks have no album: the third line of Now Playing shows the list being played
		trackFields = { title = trim(track.title), artist = trim(track.artist), album = trim(station.name) },
		followOn = following and true or nil,
		episodeTitle = (trim(track.title) ~= "" and trim(track.title)) or nil,
		podcast = (trim(track.artist) ~= "" and trim(track.artist)) or nil,
		duration_ms = (tonumber(track.tlen) or 0) > 0 and tonumber(track.tlen) * 1000 or nil,
		favicon = art, remoteLogo = art,
	}
	log:info("SoundCloud: playing a track of ", tostring(station.name))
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
		log:warn("SoundCloud: play failed: ", tostring(problem))
		self:_message("SOUNDCLOUD_NO_PLAYER")
		return
	end
	self:_result("handed to the player: " .. tostring(track.tid))
end


-- Follow one track: hand over its title and cover, ask for the next track 30 s before the end, and play it when
-- the player stops at the track's clean end; a failed track goes on to the next, two failures in a row stop.
function _watchEpisode(self, radio, station, track, gen, genBefore, uuid)
	if state.watchTimer then
		state.watchTimer:stop()
		state.watchTimer = nil
	end
	local player = radio.streamPlayer
	if type(player) ~= "table" then
		return
	end
	local id = "soundcloud:" .. station.sid
	local tlen = tonumber(track.tlen) or 0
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
			self:_result("next track " .. (nextTrack and "ready" or ("FAILED " .. tostring(reason))))
			if over then
				if nextTrack then
					self:_playTrack(radio, station, nextTrack, gen, true)
				elseif skipping and player.playbackActive then
					-- Forward found no next track: the track goes on playing and the button works again
					over, skipping, nextAsked, retryTicks = false, false, false, 20
					timer:start()
					self:_message("SOUNDCLOUD_ENDED", 2500)
				else
					pcall(function()
						if not player.playbackActive then
							radio.baseNowPlaying:release()
						end
					end)
					self:_message("SOUNDCLOUD_ENDED", 3500)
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
				self:_message("SOUNDCLOUD_TRACK_FAILED", 5000)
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
		radio:registerSource("soundcloud", {
			keepStopped = function(st, playerState)
				local hook = state.endHook
				return hook ~= nil and hook(st, playerState) == true
			end,
		})
	end
	-- the forward button: the next track (SoundCloud counts no skips)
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
		self:_message("SOUNDCLOUD_NEXT", 1500)
		if not nextAsked then
			askNext()
		end
		return true
	end
	local title = trim(track.title)
	if trim(track.artist) ~= "" and title ~= "" then
		title = trim(track.artist) .. " - " .. title
	end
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
				pcall(player.callbacks.onMetadata, title, cur, player.stationGeneration)
				local art = type(track.art) == "string" and string.match(track.art, "^https?://") and track.art
				pcall(function()
					if art and radio.baseNowPlaying then
						radio.baseNowPlaying:updateTrackArtwork(art, cur, player.stationGeneration, title)
					elseif radio.trackArtwork then
						radio.trackArtwork:lookup(cur, title, player.stationGeneration)
					end
				end)
				self:_result("title handed over [" .. title .. "]")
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
				local pos = tonumber(cur.position_ms) or 0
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
				return      -- another station was chosen
			end
			if not nearEnd then
				return      -- stopped by hand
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
	self:_message(on and "SOUNDCLOUD_ADDED" or "SOUNDCLOUD_REMOVED", 1800)
end


-- what a hold on a row opens: Play, and add to or remove from My Presets (and for a track, its similar tracks)
function _actions(self, station, extra, onChanged)
	local window = Window("text_list", station.name)
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("SOUNDCLOUD_PLAY"), sound = "WINDOWSHOW",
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
		text = self:string(isPreset and "SOUNDCLOUD_REMOVE_PRESET" or "SOUNDCLOUD_ADD_PRESET"), sound = "WINDOWSHOW",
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
	menu:setItems({ { text = self:string("SOUNDCLOUD_LOADING"), style = "item_no_arrow" } })
	return window, menu
end


-- a row of a list: a track plays the list from that track; a playlist opens; an artist opens their page
function _row(self, item, listSid, listTitle)
	local kind, title, sub = item.k, trim(item.t), trim(item.s)
	if kind == "t" then
		local text = title .. "\n" .. sub .. ((tonumber(item.d) or 0) > 0 and ("  " .. minutes(item.d)) or "")
		local similar = { sid = "st:" .. tostring(item.id), name = title }
		-- a track of a list plays the list from it; a track on its own (in Discover) plays with its similar tracks
		local station = (listSid ~= "" and { sid = listSid .. "@" .. tostring(item.id), name = listTitle }) or similar
		return {
			text = text, sound = "SELECT", style = "item_no_arrow",
			callback = function()
				self:_play(station)
			end,
			cmCallback = function()
				self:_actions(similar, {
					{
						text = self:string("SOUNDCLOUD_PLAY_FROM_HERE"), sound = "WINDOWSHOW",
						callback = function()
							self:_play(station)
						end,
					},
				})
				return EVENT_CONSUME
			end,
		}
	elseif kind == "p" then
		-- (no track count: SoundCloud's count includes the tracks that only play encrypted, which are not shown)
		local text = title .. (sub ~= "" and ("\n" .. sub) or "")
		return {
			text = text, sound = "WINDOWSHOW",
			callback = function()
				self:_showList(item.id, title)
			end,
			cmCallback = function()
				self:_actions({ sid = item.id, name = title })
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
				self:_actions({ sid = string.gsub(item.id, "^user:", "top:"), name = title })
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
		local items = genreOrder(type(data) == "table" and type(data.items) == "table" and data.items or {})
		local listTitle = (type(data) == "table" and trim(data.title) ~= "" and trim(data.title)) or title
		local tracks = 0
		for _, item in ipairs(items) do
			if type(item) == "table" and item.k == "t" then
				tracks = tracks + 1
			end
		end
		if tracks > 1 then
			rows[#rows + 1] = {
				text = self:string("SOUNDCLOUD_PLAY_ALL"), sound = "SELECT", style = "item_no_arrow",
				callback = function()
					self:_play({ sid = sid, name = listTitle })
				end,
				cmCallback = function()
					self:_actions({ sid = sid, name = listTitle })
					return EVENT_CONSUME
				end,
			}
		end
		for _, item in ipairs(items) do
			local row = type(item) == "table" and self:_row(item, sid, listTitle)
			if row then
				rows[#rows + 1] = row
			end
		end
		self:_result("list " .. tostring(sid) .. ": " .. tostring(#items) .. " items")
		if #rows == 0 then
			rows[1] = { text = self:string(data and "SOUNDCLOUD_NONE" or "SOUNDCLOUD_FAILED"), style = "item_no_arrow" }
			if not data then
				log:warn("SoundCloud: list ", tostring(sid), " failed: ", tostring(reason))
			end
		end
		menu:setItems(rows)
	end)
end


function _showArtist(self, userSid, name)
	local uid = string.match(tostring(userSid), "^user:(%d+)$")
	if not uid then
		return
	end
	local window = Window("text_list", name)
	local menu = SimpleMenu("menu")
	local function open(token, sid)
		return {
			text = self:string(token), sound = "WINDOWSHOW",
			callback = function()
				self:_showList(sid, name)
			end,
		}
	end
	menu:addItem({
		text = self:string("SOUNDCLOUD_PLAY_ARTIST"), sound = "SELECT", style = "item_no_arrow",
		callback = function()
			self:_play({ sid = "top:" .. uid, name = name })
		end,
		cmCallback = function()
			self:_actions({ sid = "top:" .. uid, name = name })
			return EVENT_CONSUME
		end,
	})
	menu:addItem(open("SOUNDCLOUD_POPULAR", "top:" .. uid))
	menu:addItem(open("SOUNDCLOUD_ALL_TRACKS", "user:" .. uid))
	menu:addItem(open("SOUNDCLOUD_PLAYLISTS", "upl:" .. uid))
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


-- Discover: the website's sections (Artists to watch out for, Curated by SoundCloud, Trending by genre, ...)
function _showDiscover(self)
	local window, menu = self:_window(self:string("SOUNDCLOUD_DISCOVER"))
	self:tieAndShowWindow(window)
	self:_askPatient("/home", function(data, reason)
		local rows = {}
		local sections = type(data) == "table" and type(data.sections) == "table" and data.sections or {}
		for _, section in ipairs(sections) do
			if type(section) == "table" and trim(section.t) ~= "" and type(section.items) == "table" then
				local title = trim(section.t)
				rows[#rows + 1] = {
					text = title, sound = "WINDOWSHOW",
					callback = function()
						local w = Window("text_list", title)
						local m = SimpleMenu("menu")
						for _, item in ipairs(genreOrder(section.items)) do
							local row = type(item) == "table" and self:_row(item, "", title)
							if row then
								m:addItem(row)
							end
						end
						w:addWidget(m)
						self:tieAndShowWindow(w)
					end,
				}
			end
		end
		if #rows == 0 then
			log:warn("SoundCloud: Discover failed: ", tostring(reason))
			rows[1] = { text = self:string("SOUNDCLOUD_FAILED"), style = "item_no_arrow" }
		end
		menu:setItems(rows)
	end)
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
		self:string("SOUNDCLOUD_CHARS")
	)
	local backspace = Keyboard.backspace()
	local group = Group('keyboard_textinput', { textinput = textinput, backspace = backspace })
	window:addWidget(group)
	window:addWidget(Keyboard('keyboard', 'qwerty', textinput))
	window:focusWidget(group)
	self:tieAndShowWindow(window)
	return window
end


-- the results of a search, by kind: tracks, artists, playlists
function _showSearch(self, text)
	self.lastSearch = text
	local window = Window("text_list", tostring(self:string("SOUNDCLOUD_SEARCH")) .. ": " .. text)
	local menu = SimpleMenu("menu")
	for _, kind in ipairs({ { "t", "SOUNDCLOUD_TRACKS" }, { "u", "SOUNDCLOUD_ARTISTS" }, { "p", "SOUNDCLOUD_PLAYLISTS" } }) do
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
	entry = self:_textEntry("SOUNDCLOUD_SEARCH", self.lastSearch or "", function(text)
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
	local window = Window("text_list", self:string("SOUNDCLOUD_PRESETS"))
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
		menu:addItem({ text = self:string("SOUNDCLOUD_NO_PRESETS"), style = "item_no_arrow" })
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


function _showSettings(self)
	local window = Window("text_list", self:string("SOUNDCLOUD_SETTINGS"))
	local menu = SimpleMenu("menu")
	local function rows()
		local q = self:_quality()
		menu:setItems({
			{
				text = tostring(self:string("SOUNDCLOUD_QUALITY")) .. ": " .. tostring(self:string(q == 96 and "SOUNDCLOUD_LOWER" or "SOUNDCLOUD_HIGHER")),
				sound = "WINDOWSHOW",
				callback = function()
					local settings = self:getSettings()
					settings.quality = (q == 96) and 160 or 96
					self:storeSettings()
					self:_ask("/quality?kbps=" .. tostring(settings.quality), function() end, 5000)
					rows()
				end,
			},
			{
				text = self:string("SOUNDCLOUD_ABOUT"), sound = "WINDOWSHOW",
				callback = function()
					local about = Window("text_list", self:string("SOUNDCLOUD_ABOUT"))
					local lines = SimpleMenu("menu")
					lines:addItem({ text = tostring(self:string("SOUNDCLOUD")) .. " " .. VERSION, style = "item_no_arrow" })
					lines:addItem({ text = "\194\169 2026 Hieronymus Fox", style = "item_no_arrow" })
					about:addWidget(lines)
					self:tieAndShowWindow(about)
				end,
			},
		})
	end
	rows()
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
	local window = Window("icon_list", self:string("SOUNDCLOUD"))
	local list = SimpleMenu("menu")
	local function add(token, iconPath, action)
		list:addItem({ text = self:string(token), icon = menuIcon(iconPath), sound = "WINDOWSHOW", callback = action })
	end
	add("SOUNDCLOUD_DISCOVER", "categories_icon.png", function()
		self:_showDiscover()
	end)
	add("SOUNDCLOUD_CHARTS", "channels_icon.png", function()
		self:_showList("charts", tostring(self:string("SOUNDCLOUD_CHARTS")))
	end)
	add("SOUNDCLOUD_SEARCH", "search_icon.png", function()
		self:_search()
	end)
	add("SOUNDCLOUD_PRESETS", "mystations_icon.png", function()
		self:_showPresets()
	end)
	add("SOUNDCLOUD_SETTINGS", "settings_icon.png", function()
		self:_showSettings()
	end)
	window:addWidget(list)
	self:tieAndShowWindow(window)
	return window
end
