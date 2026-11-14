-- AirPlayApplet.lua - the radio side of the AirPlay receiver. The native daemon does the AirPlay protocol and
-- serves the decoded audio as a local HTTP stream; it writes /tmp/airplay.state when a phone starts or stops and
-- when the song's title, artist, album, cover or volume change. This applet watches that file, hands the stream to
-- Standalone Radio's player the same way SiriusXM/Pandora/LiveOne do, and gives Now Playing the song and its
-- picture. Its Settings page turns the receiver on or off and names it.

local tonumber, tostring, type, pcall = tonumber, tostring, type, pcall

local oo = require("loop.simple")
local io = require("io")
local os = require("os")
local string = require("string")

local Applet = require("jive.Applet")
local Framework = require("jive.ui.Framework")
local Timer = require("jive.ui.Timer")
local Window = require("jive.ui.Window")
local SimpleMenu = require("jive.ui.SimpleMenu")
local Group = require("jive.ui.Group")
local Keyboard = require("jive.ui.Keyboard")
local Textinput = require("jive.ui.Textinput")
local Daemon = require("applets.AirPlay.AirPlayDaemon")
local Player = require("jive.slim.Player")
local TrackArtwork = require("applets.StandaloneRadio.TrackArtwork")

local appletManager = appletManager
local log = require("jive.utils.log").logger("AirPlay")

local STATE = "/tmp/airplay.state"
-- shown under Settings
local VERSION = "0.1.39"

module(..., Framework.constants)
oo.class(_M, Applet)

function init(self)
	self._gen = -1
	self._playing = false
	-- poll the daemon's state file; a tick is one small file read, no network
	self._timer = Timer(600, function() self:_tick() end)
	self._timer:start()
	log:info("AirPlay: watcher started")
end

-- The state file, one field a line: generation, state, port, host, title, artist, album, volume (the phone's
-- AirPlay volume, 0 to 100, -1 when none yet), cover (the address of the phone's latest cover)
local function readState()
	local f = io.open(STATE, "r")
	if not f then return nil end
	local gen = f:read("*l")
	local st = f:read("*l")
	local port = f:read("*l")
	local host = f:read("*l")
	local title = f:read("*l")
	local artist = f:read("*l")
	local album = f:read("*l")
	local volume = f:read("*l")
	local cover = f:read("*l")
	local coverMs = f:read("*l")   -- when the cover and the current title arrived (ms, the receiver's clock)
	local titleMs = f:read("*l")
	local endMs = f:read("*l")     -- when the song ends (ms), 0 when not known
	f:close()
	return tonumber(gen), st, tonumber(port), host, title, artist, album, tonumber(volume), cover,
		tonumber(coverMs), tonumber(titleMs), tonumber(endMs)
end

-- The phone's volume slider sets the radio's volume, as the volume knob does: only while AirPlay plays, and only
-- when the phone's value changes (its value at the start of each play included). Set locally only
-- (LocalPlayer:volumeLocal): Player:volume sends 'mixer volume' to Standalone Base, which answers unknown_command.
-- The phone sends a step every 0.1-0.2 s while its slider moves; sending each one to the server stalls Now
-- Playing and drops picture fetches.
function _applyVolume(self, volume)
	if not self._playing or not volume or volume < 0 or volume == self._volume then return end
	self._volume = volume
	local ok, problem = pcall(function()
		local player = Player:getLocalPlayer()
		if player then player:volumeLocal(volume, true) end
	end)
	log:info("AirPlay: volume from the phone ", tostring(volume), ok and "" or (" FAILED " .. tostring(problem)))
end

-- Now Playing keeps the title when only a picture arrives (NowPlayingApplet.lua, notify_playerTrackChange).

function _tick(self)
	-- off in Settings: nothing to follow (the receiver is stopped and its state file removed)
	if (self:getSettings() or {}).enabled == false then return end
	local gen, st, port, host, title, artist, album, volume, cover, coverMs, titleMs, endMs = readState()
	if not gen then return end
	if st == "playing" and port and host and (gen ~= self._gen or not self._playing) then
		self._gen = gen
		self._volume = nil   -- the phone's volume at the start of a play is applied
		self:_start(host, port)
	elseif st == "stopped" and self._playing then
		self._gen = gen
		self:_stop()
	end
	if st == "playing" then
		self:_applyVolume(volume)
		if self._playing then pcall(self._follow, self, title, artist, album, cover, coverMs, titleMs, endMs) end
	end
end

-- The song and its picture. The receiver writes the phone's title, artist, album and cover address to the state
-- file as they arrive; this applet hands them to Now Playing together, through Standalone Radio's structured entry
-- (StandaloneBaseNowPlaying.lua, updateTimedMetadata, as HLS stations use it). Not through the audio stream: that
-- path delays the cover by 1-2 s, and Now Playing takes a cover only for the title it already has, so title and
-- cover go the same way. The receiver still writes them into the stream; they are dropped there.
--   * "AirPlay" until a title is known; a known title stays until the play ends or another title comes.
--   * One picture per song: the phone's first cover for it. The SiriusXM app sends a new cover address every 1-2 s
--     for the same song, and each refresh and fetch stutters the audio, so the rest are ignored. A cover address
--     already used for an earlier song is not this song's (the app may send no new one); apps may send the next
--     song's cover just before its title, so the latest address is taken if it is new.
--   * No cover from the phone 1 s after the title -> the radio's own lookup, once (Standalone Radio's
--     TrackArtwork: Deezer, Apple, the artist's photo; at 143 x 143). A phone cover that comes while the lookup
--     runs wins; one that comes after the lookup's picture is shown is not taken.
--   * A play's end is a state reset: nothing of a play is kept for the next.
local COVER_WAIT_MS = 1000

local function isAirPlay(station)
	return type(station) == "table" and station.source == "airplay"
end

local function cleaned(text)
	text = string.gsub(tostring(text or ""), "%z.*", "")
	return (string.gsub(text, "^%s*(.-)%s*$", "%1"))
end

-- a title without the video notes apps add: "(Official HD Video)", "[LyricsVietsub]", "(Audio)", "(Remastered)"
local function withoutNotes(text)
	return cleaned((string.gsub(text, "%s*[%(%[]([^%)%]]*)[%)%]]", function(inside)
		local l = string.lower(inside)
		if string.find(l, "official") or string.find(l, "video") or string.find(l, "lyric") or string.find(l, "audio")
			or string.find(l, "visuali") or string.find(l, "vietsub") or string.find(l, "remaster")
			or string.find(l, "^%d%d$") then   -- SiriusXM's year: "Hot N Cold (08)"
			return ""
		end
	end)))
end

-- Standalone Radio's player and Now Playing record, and the station and play count they are on
function _radio(self)
	local radio = appletManager:getAppletInstance("StandaloneRadio")
	local np = radio and radio.baseNowPlaying
	local sp = radio and radio.streamPlayer
	if type(np) ~= "table" or type(sp) ~= "table" or not isAirPlay(sp.desiredStation) then return nil end
	return np, sp.desiredStation, sp.stationGeneration
end

function _follow(self, title, artist, album, cover, coverMs, titleMs, endMs)
	local np, station, generation = self:_radio()
	if not np then return end
	title, artist, album, cover = cleaned(title), cleaned(artist), cleaned(album), cleaned(cover)
	if title == "" then return end   -- "AirPlay" stays, or the title known before stays
	local key = artist .. "\0" .. title .. "\0" .. album
	local song = self._song
	if not song or song.key ~= key or song.generation ~= generation then
		local fields = { title = title, artist = artist, album = album }
		-- An app may send everything in the title with no artist ("Backstreet Boys - I Want It That Way (Official HD
		-- Video)"). Such a title is looked up by its text and the found title, artist and album replace it. No split at
		-- " - ": YouTube's titles run "Title - Artist" as often as "Artist - Title".
		local identifyText
		-- also a title that holds " - " whatever the artist field says: the SiriusXM app sends "Katy Perry - Hot N Cold
		-- (08)" as the title, the channel's show as the artist and "Ch 10" as the album; the looked-up names replace
		-- them, or the title without its notes stays
		if artist == "" or string.find(title, "%s%-%s") then
			fields.title = withoutNotes(fields.title)
			identifyText = title
		end
		-- false: Now Playing is not on this play yet (it starts a moment after the player); the next tick tries again
		if not self:_newSong(np, generation) then return end
		song = { key = key, generation = generation, fields = fields, since = Framework:getTicks() }
		self._song = song
		if identifyText then
			-- the phone's text is not shown while the song is looked up: "AirPlay" meanwhile, then the found names or,
			-- not found or after 12 s, the title without its notes
			song.pending = true
			song.lookedUp = true   -- the identification brings a picture too; the plain lookup is not needed
			self:_identify(song, identifyText)
		else
			self:_showFields(song, fields)
		end
		-- warn level: the radio's log keeps no info lines from this applet; one line a song
		log:warn("AirPlay: song '", title, "' / '", artist, "' / '", album, "'")
	end
	-- The title gates the picture: a new title blanks it (Now Playing's record drops its picture when the title
	-- changes), then one picture is taken for it; the song's end (from the phone's progress) blanks it, and nothing
	-- more is taken until the next title.
	if song.pending then
		-- the phone's cover for this title, kept for when the names show
		if cover ~= "" and cover ~= self._usedCover and (not coverMs or not titleMs or coverMs >= titleMs) then
			self._usedCover, song.phoneCover = cover, cover
		end
		if Framework:getTicks() - song.since > 12000 then
			self:_showFields(song, song.fields, song.phoneCover, "phone")   -- no answer in 12 s: the title without notes
		end
		return   -- no picture before the title shows (the title gates the picture)
	end
	if song.ended then return end
	if endMs and endMs > 0 and os.time() * 1000 > endMs + 1000 then
		song.ended = true
		self:_blankPicture(song)
		return
	end
	if song.picture then return end
	-- only a cover that came after this title (the receiver's times): the SiriusXM app sends a new address for the
	-- same cover every 2-4 s, so the previous song's cover could otherwise be taken for the next song
	local fresh = not coverMs or not titleMs or coverMs >= titleMs
	if cover ~= "" and cover ~= self._usedCover and fresh then
		self._usedCover = cover
		self:_showPicture(song, station, generation, cover, "phone")
		return
	end
	if not song.lookedUp and Framework:getTicks() - song.since >= COVER_WAIT_MS then
		song.lookedUp = true
		if artist == "" then return end   -- the lookup needs an artist; the picture stays blank
		self:_lookupPicture(song, station, generation, artist .. " - " .. title)
	end
end

-- Standalone Radio's lookup, one per applet
function _artwork(self)
	if not self._lookup then
		self._lookup = TrackArtwork.new({ log = log, onArtworkUrl = function(_, _, url, gen)
			local current = self._song
			if current and not current.picture and current.generation == gen and current.lookupKey == current.key then
				local _, nowStation = self:_radio()
				if nowStation then self:_showPicture(current, nowStation, gen, url, "lookup") end
			end
		end })
	end
	return self._lookup
end

-- a picture by "artist - title": Deezer, Apple, the artist's photo (TrackArtwork.lookup)
function _lookupPicture(self, song, station, generation, text)
	song.lookupKey = song.key
	self:_artwork():lookup(station, text, generation)
end

-- the song named by the phone's text: the found title, artist and album replace the first guess, and the found
-- picture is shown if the phone has sent none; not found, the title without its notes stays
function _identify(self, song, text)
	self:_artwork():identify(text, function(found)
		if self._song ~= song or not song.pending then return end
		if not found then
			log:warn("AirPlay: song not identified: ", text)
			self:_showFields(song, song.fields, song.phoneCover, "phone")   -- the title without its notes
			return
		end
		log:warn("AirPlay: song identified as '", found.title, "' / '", found.artist, "' / '", found.album, "'")
		self:_showFields(song, { title = found.title, artist = found.artist, album = found.album },
			song.phoneCover or found.picture, song.phoneCover and "phone" or "lookup")
	end)
end

-- a new song in Now Playing's record: the previous one's title, artist, album and picture are cleared so "AirPlay"
-- shows until this song's names are set (the record keeps any field a new song leaves empty).
-- false: the record is not on this play yet.
function _newSong(self, np, generation)
	if generation ~= np.stationGeneration then return false end
	np.timedMetadata, np.metadata, np.trackArtwork = nil, nil, nil
	np.titleSerial = (np.titleSerial or 0) + 1
	np.metadataGeneration = (np.metadataGeneration or 0) + 1
	if type(np._bump) == "function" then np:_bump() end
	if type(np._sync) == "function" then np:_sync() end
	return true
end

-- the song's names on the screen, with a picture when one is given
function _showFields(self, song, fields, picture, from)
	local np, station, generation = self:_radio()
	if not np or generation ~= song.generation then return end
	song.pending = false
	song.fields = fields
	local event = { title = fields.title, artist = fields.artist, album = fields.album }
	if picture then event.artwork_url = picture end
	if np:updateTimedMetadata(event, station, generation) ~= false and picture then
		song.picture = picture
		log:warn("AirPlay: picture from the ", from or "lookup", " ", picture)
	end
end

-- the song has ended: Now Playing's record without a picture (its title stays until the next title)
function _blankPicture(self, song)
	local np = self:_radio()
	if not np then return end
	song.picture = song.picture or "ended"   -- nothing more is taken for this song, not even a late lookup
	np.trackArtwork = nil
	if type(np._bump) == "function" then np:_bump() end
	if type(np._sync) == "function" then np:_sync() end
	log:warn("AirPlay: song ended, picture blanked")
end

function _showPicture(self, song, station, generation, url, from)
	local np = self:_radio()
	if not np then return end
	local fields = { title = song.fields.title, artist = song.fields.artist, album = song.fields.album, artwork_url = url }
	if np:updateTimedMetadata(fields, station, generation) ~= false then
		song.picture = url
		log:warn("AirPlay: picture from the ", from, " ", url)
	end
end

-- Registered with Standalone Radio for the source "airplay" (StandaloneRadioApplet.lua, registerSource):
--   freshEachPlay:  every play starts with no title and picture
--   streamMetadata: the title and cover the receiver writes into the audio stream are dropped (they come from the
--                   state file, see _follow); with no title in the stream, Standalone Radio neither sets the
--                   title nor starts its own lookup for AirPlay
function installSource(radio)
	if type(radio.registerSource) ~= "function" then return end
	radio:registerSource("airplay", {
		freshEachPlay = true,
		streamMetadata = function(station, data, generation)
			return ""
		end,
	})
end

function _start(self, host, port)
	local radio = appletManager:loadApplet("StandaloneRadio")
	if not radio or type(radio._playStation) ~= "function" then
		log:warn("AirPlay: Standalone Radio's player was not found")
		return
	end
	if type(radio._ensureComponents) == "function" and not radio:_ensureComponents() then
		log:warn("AirPlay: Standalone Radio's player could not be prepared")
		return
	end
	self:_reset()
	pcall(installSource, radio)
	local station = {
		id = "airplay",
		stationuuid = "airplay",
		-- always "AirPlay"; the song's title, artist and album show when the app sends them
		name = "AirPlay",
		-- raw little-endian 16-bit 44100 stereo from the receiver; "pcm" is Standalone Radio's matching decoder.
		-- the receiver's HTTP stream binds to the radio's LAN IP (not loopback), so use the host from the state.
		url = "http://" .. host .. ":" .. tostring(port) .. "/stream",
		codec = "pcm",
		source = "airplay",
		tags = "AirPlay",
	}
	local ok, err = pcall(function() radio:_playStation(station) end)
	if ok then
		self._playing = true
		log:info("AirPlay: playing ", station.url)
	else
		log:warn("AirPlay: play failed: ", tostring(err))
	end
end

-- the state reset at a play's start and end: the song, the cover taken, the lookup (with its last answer)
function _reset(self)
	self._song, self._usedCover, self._lookup = nil, nil, nil
end

function _stop(self)
	self._playing = false
	self:_reset()
	local radio = appletManager:loadApplet("StandaloneRadio")
	if radio and radio.streamPlayer and type(radio.streamPlayer.stop) == "function" then
		-- "STOPPED": Standalone Base's Now Playing clears only on that state; "AIRPLAY" leaves the last song on the screen
		pcall(function() radio.streamPlayer:stop("STOPPED") end)
	end
	log:info("AirPlay: stopped")
end

-- a one-shot timer
function _later(self, ms, fn)
	local t = Timer(ms, function() pcall(fn) end, true)
	t:start()
	return t
end

-- Settings, AirPlay: on/off (kept across boots), the name the phone lists, the version
function settingsMenu(self)
	local window = Window("text_list", self:string("AIRPLAY"))
	local menu = SimpleMenu("menu")
	window:addWidget(menu)
	local function rows()
		local settings = self:getSettings()
		local on = settings.enabled ~= false
		local items = {}
		items[#items + 1] = {
			text = self:string(on and "AIRPLAY_ON" or "AIRPLAY_OFF"), sound = "SELECT", style = "item_no_arrow",
			callback = function()
				if on then
					self:_turnOff()
				else
					settings.enabled = true
					self:storeSettings()
					Daemon.start(settings.name)
					log:info("AirPlay: turned on")
				end
				self:_later(50, rows)
			end,
		}
		items[#items + 1] = {
			text = tostring(self:string("AIRPLAY_NAME")) .. " " .. tostring(settings.name or "UE Smart Radio"),
			sound = "WINDOWSHOW",
			callback = function()
				self:_rename(function() pcall(rows) end)
			end,
		}
		items[#items + 1] = { text = tostring(self:string("AIRPLAY_VERSION")) .. " " .. VERSION, style = "item_no_arrow" }
		items[#items + 1] = { text = "\194\169 2026 Hieronymus Fox", style = "item_no_arrow" }
		menu:setItems(items)
	end
	rows()
	self:tieAndShowWindow(window)
end

function _turnOff(self)
	local settings = self:getSettings()
	settings.enabled = false
	self:storeSettings()
	if self._playing then self:_stop() end
	Daemon.stop()
	log:info("AirPlay: turned off")
end

-- the name the phone lists; the receiver restarts with it when it is on
function _rename(self, done)
	local settings = self:getSettings()
	local window = Window("input", self:string("AIRPLAY_NAME"), 'setuptitle')
	window:setAllowScreensaver(false)
	local value = Textinput.textValue(settings.name or "UE Smart Radio", 1, 40)
	local textinput = Textinput("textinput", value, function(widget, entered)
		entered = string.gsub(tostring(entered or ""), "^%s*(.-)%s*$", "%1")
		if #entered < 1 then return false end
		widget:playSound("WINDOWSHOW")
		settings.name = entered
		self:storeSettings()
		if settings.enabled ~= false then
			if self._playing then self:_stop() end
			Daemon.stop()
			-- the old receiver lets go of its ports and its mDNS name first
			self:_later(2000, function()
				Daemon.kill()
				Daemon.start(entered)
			end)
		end
		log:info("AirPlay: renamed")
		window:hide()
		done()
		return true
	end)
	local backspace = Keyboard.backspace()
	local group = Group('keyboard_textinput', { textinput = textinput, backspace = backspace })
	window:addWidget(group)
	window:addWidget(Keyboard('keyboard', 'qwerty', textinput))
	window:focusWidget(group)
	self:tieAndShowWindow(window)
end

-- Kept resident: the firmware frees an applet when the last window it showed closes (jive/Applet.lua,
-- tieWindow), which would stop the watcher and leave a phone's play unanswered. false keeps it.
function free(self)
	return false
end
