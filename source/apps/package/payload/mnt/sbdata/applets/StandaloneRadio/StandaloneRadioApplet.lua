local assert, io, ipairs, os, pairs, pcall, tostring, type = assert, io, ipairs, os, pairs, pcall, tostring, type

local oo = require("loop.simple")
local table = require("table")
local string = require("string")

local Applet = require("jive.Applet")
local Framework = require("jive.ui.Framework")
local Group = require("jive.ui.Group")
local Icon = require("jive.ui.Icon")
local Surface = require("jive.ui.Surface")
local Keyboard = require("jive.ui.Keyboard")
local Label = require("jive.ui.Label")
local Popup = require("jive.ui.Popup")
local SimpleMenu = require("jive.ui.SimpleMenu")
local Textinput = require("jive.ui.Textinput")
local Timer = require("jive.ui.Timer")
local Window = require("jive.ui.Window")

local LogoCache = require("applets.StandaloneRadio.LogoCache")
local NativeNowPlaying = require("applets.StandaloneRadio.NativeNowPlaying")
local HttpsProxyStatus = require("applets.StandaloneRadio.HttpsProxyStatus")
local Countries = require("applets.StandaloneRadio.Countries")
local PresetStore = require("applets.StandaloneRadio.PresetStore")
local RadioBrowser = require("applets.StandaloneRadio.RadioBrowser")
local OpmlNavigator = require("applets.StandaloneRadio.OpmlNavigator")
local OpmlClient = require("applets.StandaloneRadio.OpmlClient")
local OpmlProviders = require("applets.StandaloneRadio.OpmlProviders")
local Stations = require("applets.StandaloneRadio.Stations")
local StreamPlayer = require("applets.StandaloneRadio.StreamPlayer")
local StandaloneBaseNowPlaying = require("applets.StandaloneRadio.StandaloneBaseNowPlaying")
local TrackArtwork = require("applets.StandaloneRadio.TrackArtwork")
local UserStations = require("applets.StandaloneRadio.UserStations")
local UrlTransport = require("applets.StandaloneRadio.UrlTransport")

local log = require("jive.utils.log").logger("StandaloneRadio")
local appletManager = appletManager
local jiveMain = jiveMain   -- the soft power state, for the power actions

local AUTOTEST_MARKER = "/tmp/standalone-radio-autotest"
local DEFAULT_COUNTRY_CODE = "NL"
local POPULAR_LIMIT = 100
local ALL_STATIONS_PAGE_SIZE = 100
local SEARCH_RESULT_LIMIT = 250
-- the author's 0.9.18 with this project's changes
local VERSION = "0.9.18-custom (build 0.1.32)"
-- Standalone Base's server, the library on the radio itself: address 127.x, or this id
-- (ServerMigration.LOCAL_UUID, applets/StandaloneBase/ServerMigration.lua); and how long a switch back to it is
-- taken to be under way (the source chooser gives up after 20 s: ChooseMusicSourceApplet.lua, CONNECT_TIMEOUT)
local STANDALONE_SERVER_ID = "9d989f40-499a-4b85-b92f-8dc415af2a04"
local SWITCH_WAIT_SECONDS = 30
-- pictures for the list's own rows, by row; the files are the SiriusXM applet's, where the other applets
-- take them from too
local ROW_PICTURES = {
	browser = "applets/SiriusXM/radiobrowser_icon.png",
	radiofeeds = "applets/SiriusXM/radiofeeds_icon.png",
	tunein = "applets/SiriusXM/tunein_icon.png",
	mystations = "applets/SiriusXM/mystations_icon.png",
}

module(..., Framework.constants)
oo.class(_M, Applet)


local function _logInfo(...)
	log:info("StandaloneRadio: ", ...)
end


function _ensureComponents(self)
	if self.streamPlayer then
		return true
	end

	local settings = self:getSettings() or {}
	self:setSettings(settings)
	if self._entry then
		self._entry.settings = settings
	end
	self.presetStore = PresetStore.new({
		applet = self,
		log = log,
		settings = settings,
	})
	self.radioBrowser = RadioBrowser.new({
		log = log,
	})
	self.userStations = UserStations.new({ log = log })
	self.httpsProxyStatus = HttpsProxyStatus.new({
		log = log,
		onUnavailable = function()
			self:_showPopup(self:string("STANDALONE_RADIO_HTTPS_PROXY_REQUIRED"), 4500)
		end,
	})
	self.logoCache = LogoCache.new({
		applet = self,
		log = log,
		httpsProxyStatus = self.httpsProxyStatus,
	})
	-- the last station played, kept across restarts (PresetStore.lua, getLastStation); the
	-- last preset when none was kept
	self.lastStation = self.presetStore:getLastStation()
	self.radioFeeds = OpmlClient.new({log=log,httpsProxyStatus=self.httpsProxyStatus,provider=OpmlProviders.get("radiofeeds")})
    self.opmlClients={radiofeeds=self.radioFeeds,tunein=OpmlClient.new({log=log,httpsProxyStatus=self.httpsProxyStatus,
        provider=OpmlProviders.get("tunein",{partnerId=settings.tuneInPartnerId})})}
	self.trackArtwork = TrackArtwork.new({
		log = log,
		onArtworkUrl = function(station, streamTitle, url, stationGeneration)
			if self.baseNowPlaying then
				self.baseNowPlaying:updateTrackArtwork(url, station, stationGeneration, streamTitle)
			end
		end,
	})
	self.baseNowPlaying = StandaloneBaseNowPlaying.new({
		log = log,
		debug = settings.nowPlayingDebug == true,
		isPlaybackOwner = function()
			return self.streamPlayer and self.streamPlayer.ownsPlayback == true
		end,
		sourceHandler = function(station)
			return self:_sourceHandler(station)
		end,
		onPublished = function(stationGeneration)
			-- A source can start after the local LMS bootstrap completed while
			-- stopped. Ensure the current Player is staged so it subscribes to
			-- playerstatus before the stock Now Playing menu checks playlist size.
			local player = appletManager:callService("getCurrentPlayer")
			-- only a player not yet on stage (`player.onStage` is the method itself, always true). Each onStage
			-- (jive/slim/Player.lua) adds two Comet subscriptions (player status with its menus, display status)
			-- and two popup windows, never removed, so staging the player again at every published track piles
			-- up sinks and subscriptions until the player runs out of memory
			if player and player.onStage and not player.isOnStage then
				player:onStage()
			end
			-- a track that follows another of its station (Pandora, LiveOne: station.followOn) does
			-- not call the Now Playing screen up; whoever is elsewhere stays there
			local current = self.streamPlayer and self.streamPlayer.desiredStation
			if type(current) == "table" and current.followOn then
				_logInfo("Now Playing not called up: a following track")
				return
			end
            self.nativeNowPlaying:request(stationGeneration)
		end,
	})
	self.nativeNowPlaying = NativeNowPlaying.new({
		appletManager = appletManager,
		framework = Framework,
		timerFactory = function(delay, callback, once) return Timer(delay, callback, once) end,
		transition = Window.transitionPushLeft,
		log = log,
		getGeneration = function()
			return self.streamPlayer and self.streamPlayer.stationGeneration or nil
		end,
	})
	self.streamPlayer = StreamPlayer.new({
		log = log,
		lastStation = self.lastStation,
		httpsProxyStatus = self.httpsProxyStatus,
		sourceHandler = function(station)
			return self:_sourceHandler(station)
		end,
		callbacks = {
			onHandoff = function()
				self.nativeNowPlaying:shutdown()
				self.trackArtwork:reset(nil)
				self.baseNowPlaying:release()
			end,
			onTimedMetadata = function(event, station, stationGeneration)
				self.baseNowPlaying:updateTimedMetadata(event, station, stationGeneration)
			end,
            onPosition = function(position, station, stationGeneration)
                self.baseNowPlaying:updatePosition(position,station,stationGeneration)
            end,
			onState = function(station, state, show, stationGeneration)
				-- at a track's natural end its source may keep the stop from Now Playing and hand
				-- the next track over, so the record stays and its title changes (Pandora, LiveOne:
				-- handler.keepStopped)
				if state == "STOPPED" or state == "FAILED" then
					local source = self:_sourceHandler(station)
					if source and type(source.keepStopped) == "function" then
						-- the state goes too, so a source can tell a failed track from an end
						local ok, kept = pcall(source.keepStopped, station, state)
						if ok and kept then
							return
						end
					end
				end
				self.baseNowPlaying:updateState(state, station, stationGeneration)
				self:_refreshMenu()
			end,
			onMetadata = function(title, station, stationGeneration)
				-- a source may clean its titles first (iHeartRadio: handler.cleanTitle; the second
				-- value false = no song) and give its own picture instead of the lookup (handler.picture,
				-- given the lookup to call when it has none: SiriusXM, iHeartRadio, AirPlay)
				local source = self:_sourceHandler(station)
				local isSong = true
				if source and type(source.cleanTitle) == "function" then
					title, isSong = source.cleanTitle(station, title)
				end
				self.baseNowPlaying:updateMetadata(title, station, stationGeneration)
				if station and not station.episode and station.source ~= "radiofeeds" then
					if source and type(source.picture) == "function" then
						local ok, problem = pcall(source.picture, station, title, stationGeneration, isSong ~= false,
							function(t)
								self.trackArtwork:lookup(station, t or title, stationGeneration)
							end)
						if not ok then
							log:warn("StandaloneRadio: the source's picture failed: ", tostring(problem))
							self.trackArtwork:lookup(station, title, stationGeneration)
						end
					else
						self.trackArtwork:lookup(station, title, stationGeneration)
					end
				end
			end,
			onSelected = function(station, stationGeneration)
				self.lastStation = station
				self.trackArtwork:reset(station)
				self.baseNowPlaying:activate(station, stationGeneration)
				settings.lastStationId = station.id
				-- a station that can be played again is kept for after a restart; an episode, a
				-- Pandora or LiveOne track and AirPlay are refused (PresetStore.lua, rememberStation)
				self.presetStore:rememberStation(station)
				if station.preset then
					settings.lastPreset = station.preset
				end
				self:storeSettings()
				self:_refreshMenu()
			end,
			onConnected = function(station, stationGeneration)
				self.lastStation = station
				self.baseNowPlaying:updateStation(station, stationGeneration)
				self:_refreshMenu()
			end,
		},
	})
	return true
end


function init(self)
	_logInfo("version ", VERSION)
	self:_ensureComponents()
end


-- what another applet changes for its own stations is registered here, by the stations' `source`,
-- and asked for where it acts. A handler is a table of optional functions:
--   cleanTitle(station, title) -> title, isSong    the stream's title as shown (iHeartRadio)
--   picture(station, title, generation, isSong, lookup)    the song's picture instead of the lookup; calls
--                                                  lookup() when it has none (SiriusXM, iHeartRadio, AirPlay)
--   artForTitle(title) -> address                 a picture's address formed from the title (SiriusXM)
--   streamMetadata(station, data, generation) -> data, after    the raw ICY block, before it is read;
--                                                  `after` runs once it has been read (AirPlay)
--   keepStopped(station, state) -> true           keeps a track's end or failure from Now Playing (Pandora,
--                                                  LiveOne)
--   freshEachPlay = true                          every play starts with no title and picture (AirPlay)
function registerSource(self, source, handler)
	self._sources = self._sources or {}
	self._sources[source] = handler
	_logInfo("source handler registered: ", tostring(source))
end


-- the service standaloneRadioRelease, called by the firmware's source chooser (ChooseMusicSourceApplet.lua)
-- before it connects the local player to a library: the decoder is let go for a library that is not on this radio
function standaloneRadioRelease(self, player, server)
	if self.streamPlayer then
		self.streamPlayer:releaseForLibrary(player, server)
	end
end


-- Our stations play on the radio's own decoder with Now Playing published through Standalone Base; on another
-- library (LMS) the player's Now Playing, pictures and commands are that library's. So opening Live Radio (`menu`)
-- and starting any station (`_playStation`, where every applet's play comes: SiriusXM, iHeartRadio, Pandora,
-- LiveOne, AirPlay, the presets and Live Radio's own lists) first connect the player back to Standalone Base, by
-- the source chooser's own path (its service selectMusicSource with that server, the path of Switch Library: the
-- choice is saved as any choice is, by SlimDiscovery), and then go on. One switch at a time; a second request
-- while it is under way replaces the first one's action. With no Standalone Base server known, nothing is
-- switched: it is logged and the action goes on.
local function _isStandaloneServer(server)
	if not server then
		return false
	end
	local address = server.getIpPort and server:getIpPort()
	if type(address) == "string" and (address == "localhost" or string.match(address, "^127%.")) then
		return true
	end
	return (server.getId and server:getId()) == STANDALONE_SERVER_ID
end


-- Standalone Base's server among the libraries the radio knows (SlimDiscovery's service
-- iterateSqueezeCenters; 127.0.0.1 is on its poll list, ServerMigration.lua)
local function _findStandaloneServer()
	local iterate, state, first = appletManager:callService("iterateSqueezeCenters")
	if type(iterate) ~= "function" then
		return nil
	end
	for _, server in iterate, state, first do
		if _isStandaloneServer(server) then
			return server
		end
	end
	return nil
end


-- true when the caller goes on now; false when `again` is run once the player is on
-- Standalone Base (the chooser calls back when the server's menus have arrived: hideConnectingToServer)
function _onStandalone(self, what, again)
	if self._afterSwitch then
		return true
	end
	local player = appletManager:callService("getCurrentPlayer")
	local server = player and player.getSlimServer and player:getSlimServer()
	if not server or _isStandaloneServer(server) then
		return true
	end
	if player.isLocal and not player:isLocal() then
		return true   -- the radio controls another player: not ours to move
	end
	local standalone = _findStandaloneServer()
	if not standalone then
		log:warn("StandaloneRadio: on the library ", tostring(server), " and Standalone Base's server was not found; ",
			what, " goes on without switching")
		return true
	end
	if appletManager.hasService and not appletManager:hasService("selectMusicSource") then
		log:warn("StandaloneRadio: on the library ", tostring(server), " and the source chooser is missing; ", what,
			" goes on without switching")
		return true
	end
	self._switchAction = again
	if self._switchStarted and os.time() - self._switchStarted < SWITCH_WAIT_SECONDS then
		_logInfo("the switch to Standalone is under way; ", what, " waits for it")
		return false
	end
	self._switchStarted = os.time()
	_logInfo("on the library ", tostring(server), ": switching to Standalone before ", what)
	local ok, err = pcall(function()
		-- the chooser's own arguments: callback, title style, servers, the server, retry server,
		-- ignoreServerConnected (true: the callback is kept when Base's connection comes up meanwhile), confirmOnChange
		appletManager:callService("selectMusicSource", function()
			self._switchStarted = nil
			local pending = self._switchAction
			self._switchAction = nil
			if pending then
				_logInfo("on Standalone now; going on")
				self._afterSwitch = true
				local done, problem = pcall(pending)
				self._afterSwitch = nil
				if not done then
					log:warn("StandaloneRadio: after the switch to Standalone: ", tostring(problem))
				end
			end
		end, nil, nil, standalone, nil, true, false)
	end)
	if not ok then
		log:warn("StandaloneRadio: the switch to Standalone failed: ", tostring(err), "; ", what, " goes on without it")
		self._switchStarted, self._switchAction = nil, nil
		return true
	end
	if self._switchStarted then
		-- shown after the chooser's own "Connecting to" popup, so it is on top of it (a popup hides below a new window)
		self:_showPopup(self:string("STANDALONE_RADIO_SWITCHING"), 2500)
	end
	return false
end


function _sourceHandler(self, station)
	return type(station) == "table" and self._sources and self._sources[station.source] or nil
end


-- rows another applet adds to the list (iHeartRadio's Search and iHeartRadio); `rows` is a function
-- that returns the rows, asked at every rebuild of the list
function registerListRows(self, key, rows)
	self._listRows = self._listRows or {}
	self._listRows[key] = rows
	self:_refreshMenu()
end


local function rowIcon(path)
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


-- The applet is deliberately retained so its global hardware listeners stay
-- active from boot until SqueezePlay exits.
function free(self)
	if self.nativeNowPlaying then self.nativeNowPlaying:shutdown() end
	if self.activeOpmlNavigator then self.activeOpmlNavigator:close() end
	return false
end


function _statusText(self)
	if not self.lastStation then
		return self:string("STANDALONE_RADIO_STATUS_IDLE")
	end

	local prefix = self.streamPlayer and self.streamPlayer:isPlaying()
		and self:string("STANDALONE_RADIO_STATUS_PLAYING")
		or self:string("STANDALONE_RADIO_STATUS_STOPPED")
	return tostring(prefix):gsub("%%s", Stations.displayName(self.lastStation, self))
end


function _showPopup(self, text, duration)
	local popup = Popup("popup", text)
	popup:addWidget(Label("text", text))
	popup:show()

	local timer = Timer(duration or 1800, function()
		popup:hide()
	end, true)
	timer:start()
end


function _playStation(self, station)
	if not station then
		return
	end
	-- on another library, the player goes back to Standalone Base first (_onStandalone)
	if not self:_onStandalone("playing " .. tostring(station.id), function() self:_playStation(station) end) then
		return
	end
	if station.source == "user" and station.preset and self.userStations then
		local current, err = self.userStations:resolve(station.id)
		if not current then
			log:warn("StandaloneRadio: saved user station unavailable id=", tostring(station.id),
				" reason=", tostring(err))
			self:_showPopup(self:string("STANDALONE_RADIO_USER_STATION_UNAVAILABLE"), 3500)
			return
		end
		local resolved = {}
		for key, value in pairs(current) do resolved[key] = value end
		resolved.preset = station.preset
		station = resolved
	end

    if station.type=="opml" then self:_showPopup(self:string("STANDALONE_RADIO_USER_STATION_UNAVAILABLE"));return end
	self.playlistRequestGeneration = (self.playlistRequestGeneration or 0) + 1
	if self.playlistClient and self.playlistClient.cancelPlaylist then self.playlistClient:cancelPlaylist() end
    if self.radioFeeds.cancelPlaylist then self.radioFeeds:cancelPlaylist() end
	local playlistGeneration = self.playlistRequestGeneration
	if station.requiresResolution or (not station.hls and OpmlClient.isPlaylistUrl(station.url)) then
        local resolver=self.opmlClients and self.opmlClients[station.provider] or self.radioFeeds
        self.playlistClient=resolver
		resolver:resolveStation(station, function(resolved, err, code)
			if self.playlistRequestGeneration ~= playlistGeneration then return end
			if not resolved then
				log:warn("StandaloneRadio: OPML playlist resolution failed: ", tostring(err))
				self:_showPopup(self:string(code == "hls_unsupported" and "STANDALONE_RADIO_HLS_UNSUPPORTED" or "STANDALONE_RADIO_FAILED"), 5000)
				return
			end
			_logInfo("OPML playlist resolved ", UrlTransport.redact(station.url), " -> ", UrlTransport.redact(resolved.url))
			self:_playStation(resolved)
		end)
		return
	end

	self.streamPlayer:start(station)
	if self.logoCache then
		self.logoCache:ensure(station, function(path)
			if path then
				self.presetStore:updateLogo(station)
			end
		end)
	end
	if station.source == "radiobrowser" then
		self.radioBrowser:recordClick(station)
	end
end


function _assignPreset(self, number)
	if not self:_ensureComponents() then
		return
	end

	local station = self.streamPlayer:getCurrentStation()
	if not station then
		_logInfo("no station selected for preset ", tostring(number))
		self:_showPopup(self:string("STANDALONE_RADIO_NO_STATION_SELECTED"))
		return
	end

	_logInfo("assigning ", Stations.displayName(station, self), " to preset ", tostring(number))
	local saved = self.presetStore:assign(number, station)
	if saved then
		-- Persist the JSON favicon URL immediately; if the artwork has not yet
		-- arrived, this second lazy request is harmless and updates the preset.
		self.logoCache:ensure(station, function(path)
			if path then
				self.presetStore:updateLogo(station)
			end
		end)
		self:_showPopup(tostring(self:string("STANDALONE_RADIO_PRESET_SAVED")):gsub("%%d", tostring(number)))
		self:_refreshMenu()
	end
end


function _refreshMenu(self)
	if not self.menuWidget then
		return
	end

	-- the order: My Radio Stations, (iHeartRadio's Search 0, iHeartRadio 1), TuneIn, Radio Browser,
	-- RadioFeeds. Each row has its picture.
	local items = {
		{
			text = self:string("STANDALONE_RADIO_BROWSER"),
			icon = rowIcon(ROW_PICTURES.browser),
			sound = "SELECT",
			weight = 3,
			callback = function()
				self:radioBrowserMenu()
			end,
		},
		{
			text = self:string("STANDALONE_RADIO_RADIOFEEDS"),
			icon = rowIcon(ROW_PICTURES.radiofeeds),
			sound = "SELECT",
			weight = 4,
			callback = function()
				self:radioFeedsMenu(self.radioFeeds:rootUrl(), self:string("STANDALONE_RADIO_RADIOFEEDS"))
			end,
		},
        {
            text = self:string("STANDALONE_RADIO_TUNEIN"),icon=rowIcon(ROW_PICTURES.tunein),sound="SELECT",weight=2,
            callback=function() self:tuneInMenu() end,
        },
		{
			text = self:string("STANDALONE_RADIO_USER_STATIONS"),
			icon = rowIcon(ROW_PICTURES.mystations),
			sound = "SELECT",
			weight = -1,
			callback = function()
				self:userStationsMenu()
			end,
		},
	}
	-- the rows other applets registered (registerListRows)
	for key, rows in pairs(self._listRows or {}) do
		local ok, extra = pcall(rows)
		if ok and type(extra) == "table" then
			for _, row in ipairs(extra) do
				items[#items + 1] = row
			end
		else
			log:warn("StandaloneRadio: the rows of ", tostring(key), " failed: ", tostring(extra))
		end
	end

	self.menuWidget:setItems(items)
	self.menuWidget:reLayout()
end


function _selectedCountryCode(self)
	local settings = self:getSettings() or {}
	local code = settings.selectedCountryCode
	if not Countries.validCode(code) then
		code = DEFAULT_COUNTRY_CODE
		settings.selectedCountryCode = code
		self:setSettings(settings)
		self:storeSettings()
	end
	return code
end


function _setDirectory(self, code, directory)
	self.activeCountryCode = code
	self.activeDirectory = directory
	self:_renderRadioBrowserMenu()
end


function _refreshCountry(self, code, showProgress)
	local identity = self.directoryIdentity
	local started = self.radioBrowser:refresh(code, function(directory, err)
		-- A completed background fetch may update its own cache, but never the
		-- current country view after the user has switched away.
		if code ~= self.activeCountryCode or identity ~= self.directoryIdentity then
			return
		end
		if directory then
			self.directoryError = nil
			self.directoryRefreshing = nil
			self.directoryLoadingCount = nil
			self:_setDirectory(code, directory)
		elseif not self.activeDirectory or self.activeDirectory.count == 0 then
			self.directoryError = err
			self.directoryRefreshing = nil
			self.directoryLoadingCount = nil
			self:_renderRadioBrowserMenu()
		else
			self.directoryRefreshing = nil
			self.directoryLoadingCount = nil
			self:_renderRadioBrowserMenu()
		end
	end, function(count)
		if showProgress and code == self.activeCountryCode and identity == self.directoryIdentity then
			self.directoryLoadingCount = count
			self:_renderRadioBrowserMenu()
		end
	end)
	if started and showProgress and code == self.activeCountryCode and identity == self.directoryIdentity then
		self.directoryRefreshing = true
		self.directoryLoadingCount = 0
		self:_renderRadioBrowserMenu()
	end
	return started
end


function _activateCountry(self, code)
	self.directoryIdentity = (self.directoryIdentity or 0) + 1
	self.directoryError = nil
	self.directoryRefreshing = nil
	self.directoryLoadingCount = nil
	local directory, stale = self.radioBrowser:loadCache(code)
	self:_setDirectory(code, directory)
	if directory then
		if stale then
			self:_refreshCountry(code, false)
		end
	else
		self:_refreshCountry(code, true)
	end
end


function _stationItems(self, stations)
	local items = {}
	for index, station in ipairs(stations or {}) do
		local selectedStation = station
		items[#items + 1] = {
			text = Stations.displayName(selectedStation, self), sound = "SELECT", weight = index,
            cmCallback=selectedStation.provider and function() self:_showOpmlStationActions(selectedStation) end or nil,
			callback = function()
				_logInfo("selected station ", Stations.displayName(selectedStation, self))
				self:_playStation(selectedStation)
			end,
		}
	end
	if #items == 0 then
		items[1] = { text = self:string("STANDALONE_RADIO_NO_STATIONS"), style = "item", weight = 0 }
	end
	return items
end


function _showStationList(self, title, stations)
	local window = Window("text_list", title)
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	window:addWidget(menu)
	menu:setItems(self:_stationItems(stations))
	self:tieAndShowWindow(window)
end


-- Reuse Jive's bounded artwork queue/cache and Base routing; no image decoder
-- or independent downloader is introduced for directory icons.
function _customItemIcon(self,station)
    local url=station.remoteLogo or station.image or station.icon
    if station.localLogoPath and station.logoFile then
        local file=io.open(station.localLogoPath,"rb")
        if file then
            file:close()
            local available,helper=pcall(require,"applets.StandaloneBase.ImageRender")
            local port=available and helper.webPort() or 80
            url="http://127.0.0.1:"..port.."/api/radio/logos/"..station.logoFile
        end
    end
    if not url or url=="" then return nil end
    local haveIcon,Icon=pcall(require,"jive.ui.Icon")
    local haveServer,SlimServer=pcall(require,"jive.slim.SlimServer")
    local server=haveServer and SlimServer:getCurrentServer()
    if not haveIcon or not server then return nil end
    local icon=Icon("icon")
    server:fetchArtwork(url,icon,"40x40")
    return icon
end

function _renderUserStations(self)
	if not self.userStationsMenuWidget then return end
	local stations, err = self.userStations:reload()
    local combined={}
    for _,station in ipairs(stations or {}) do combined[#combined+1]=station end
    for _,station in ipairs(self.presetStore:getFavorites()) do combined[#combined+1]=station end
    stations=combined
	local items = {}
	for index, station in ipairs(stations or {}) do
		local selected = station
		items[#items + 1] = {
			text = Stations.displayName(selected, self)..(selected.type=="opml" and "  >" or ""), sound = "SELECT", weight = index,
            icon=selected.type=="opml" and index<=24 and self:_customItemIcon(selected) or nil,
			callback = function()
				_logInfo("selected user station id=", selected.id)
                if selected.type=="opml" then
                    self.opmlClients=self.opmlClients or {}
                    self.opmlClients.custom=self.opmlClients.custom or OpmlClient.new({log=log,httpsProxyStatus=self.httpsProxyStatus,provider=OpmlProviders.get("custom")})
                    self:_getOpmlNavigator("custom"):open(selected.url,selected.name)
                else self:_playStation(selected) end
			end,
		}
	end
	if #items == 0 then
		items[1] = {
			text = self:string(err and "STANDALONE_RADIO_USER_STATIONS_UNAVAILABLE"
				or "STANDALONE_RADIO_NO_USER_STATIONS"),
			style = "item", weight = 0,
		}
	end
	self.userStationsMenuWidget:setItems(items)
	self.userStationsMenuWidget:reLayout()
end


function userStationsMenu(self)
	if not self:_ensureComponents() then return end
	local window = Window("text_list", self:string("STANDALONE_RADIO_USER_STATIONS"))
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	window:addWidget(menu)
	self.userStationsMenuWidget = menu
	window:addListener(EVENT_WINDOW_ACTIVE, function() self:_renderUserStations() end)
	window:addListener(EVENT_WINDOW_POP, function() self.userStationsMenuWidget = nil end)
	self:_renderUserStations()
	self:tieAndShowWindow(window)
end


function _showAllStations(self)
	local directory = self.activeDirectory
	if not directory then self:_showStationList(self:string("STANDALONE_RADIO_ALL_STATIONS"), {}); return end
	local window = Window("text_list", self:string("STANDALONE_RADIO_ALL_STATIONS"))
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	window:addWidget(menu)
	local showPage
	showPage = function(offset)
		local stations = self.radioBrowser:readPage(directory, offset, ALL_STATIONS_PAGE_SIZE) or {}
		local items = self:_stationItems(stations)
		if offset > 0 then
			items[#items + 1] = {
				text = self:string("STANDALONE_RADIO_PREVIOUS_PAGE"), sound = "SELECT", weight = ALL_STATIONS_PAGE_SIZE + 1,
				callback = function() showPage(offset - ALL_STATIONS_PAGE_SIZE) end,
			}
		end
		if offset + #stations < directory.count then
			items[#items + 1] = {
				text = self:string("STANDALONE_RADIO_NEXT_PAGE"), sound = "SELECT", weight = ALL_STATIONS_PAGE_SIZE + 2,
				callback = function() showPage(offset + ALL_STATIONS_PAGE_SIZE) end,
			}
		end
		menu:setItems(items)
		menu:reLayout()
	end
	showPage(0)
	self:tieAndShowWindow(window)
end


function _showPopular(self)
	local window = Window("text_list", self:string("STANDALONE_RADIO_POPULAR"))
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	window:addWidget(menu)
	menu:setItems({ { text = self:string("STANDALONE_RADIO_LOADING"), style = "item", weight = 0 } })
	self:tieAndShowWindow(window)

	self.popularIdentity = (self.popularIdentity or 0) + 1
	local identity = self.popularIdentity
	self.radioBrowser:popularAsync(self.activeDirectory, POPULAR_LIMIT, function(ranked, err)
		if identity ~= self.popularIdentity then return end
		if err then log:warn("StandaloneRadio: popular scan failed: ", tostring(err)) end
		menu:setItems(self:_stationItems(ranked or {}))
		menu:reLayout()
	end)
end


function _showSearchResults(self, query)
	query = tostring(query or ""):gsub("^%s*(.-)%s*$", "%1")
	local window = Window("text_list", self:string("STANDALONE_RADIO_SEARCH"))
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	window:addWidget(menu)
	menu:setItems({ { text = self:string("STANDALONE_RADIO_LOADING"), style = "item", weight = 0 } })
	self:tieAndShowWindow(window)

	self.searchIdentity = (self.searchIdentity or 0) + 1
	local identity = self.searchIdentity
	self.radioBrowser:searchAsync(self.activeDirectory, query, SEARCH_RESULT_LIMIT, function(matches, err)
		if identity ~= self.searchIdentity then return end
		if err then log:warn("StandaloneRadio: search failed: ", tostring(err)) end
		menu:setItems(self:_stationItems(matches or {}))
		menu:reLayout()
	end)
end


function _showSearch(self)
	local window = Window("text_list", self:string("STANDALONE_RADIO_SEARCH"))
	local function submitSearch(value)
		local query = tostring(value or "")
		_logInfo("search submitted query=", query)
		-- Push results above the keyboard. Hiding this window first races the
		-- touchscreen's finish action and can leave the screen unchanged.
		self:_showSearchResults(query)
		return true
	end
	local input = Textinput("textinput", Textinput.textValue("", 0, 64), function(_, value)
		return submitSearch(value)
	end)
	local backspace = Keyboard.backspace()
	local group = Group("keyboard_textinput", { textinput = input, backspace = backspace })
	window:addWidget(group)
	window:addWidget(Keyboard("keyboard", "qwerty", input))
	window:focusWidget(group)
	self:tieAndShowWindow(window)
end


local function urlEncode(value)
	return (tostring(value or ""):gsub("([^%w%-_%.~])", function(character)
		return string.format("%%%02X", string.byte(character))
	end))
end


function _getOpmlNavigator(self, provider)
    self.opmlNavigators=self.opmlNavigators or {}
    local navigator=self.opmlNavigators[provider]
    if not navigator then
        local client=assert(self.opmlClients and self.opmlClients[provider] or (provider=="radiofeeds" and self.radioFeeds))
        navigator=OpmlNavigator.new({client=client,cacheTtl=client.provider and client.provider.directoryCacheTtl,ui={
            window=function(title)
                local window=Window("text_list",title)
                local menu=SimpleMenu("menu")
                menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
                window:addWidget(menu);return window,menu
            end,
            listen=function(window,inactive,pop,active)
                window:addListener(EVENT_WINDOW_INACTIVE,inactive)
                window:addListener(EVENT_WINDOW_POP,pop)
                window:addListener(EVENT_WINDOW_ACTIVE,active)
            end,
            show=function(window) self:tieAndShowWindow(window) end,
            text=function(key)
                local tokens={podcastEmpty="STANDALONE_RADIO_PODCAST_EMPTY",search="STANDALONE_RADIO_SEARCH",loading="STANDALONE_RADIO_LOADING",empty="STANDALONE_RADIO_NO_STATIONS",untitled="STANDALONE_RADIO_OPML_UNTITLED",
                    failed=provider=="radiofeeds" and "STANDALONE_RADIO_RADIOFEEDS_FAILED" or "STANDALONE_RADIO_OPML_FAILED"}
                return self:string(tokens[key])
            end,
            icon=function(entry) return self:_customItemIcon(entry) end,
            search=function(entry,submit,cancel) self:_showOpmlSearchInput(entry,submit,cancel) end,
            play=function(station) self:_playStation(station) end,
            actions=function(station) self:_showOpmlStationActions(station) end,
            stations=function(stations) return self:_stationItems(stations) end,
            error=function(err,quiet)
                log:warn("StandaloneRadio: OPML ",provider,": ",tostring(err))
                if not quiet then self:_showPopup(self:string("STANDALONE_RADIO_FAILED")) end
            end,
        }})
        self.opmlNavigators[provider]=navigator
    end
    if self.activeOpmlNavigator and self.activeOpmlNavigator~=navigator then self.activeOpmlNavigator:close() end
    self.activeOpmlNavigator=navigator
    return navigator
end

function _showOpmlSearchInput(self, entry, submit, cancel)
	local window = Window("text_list", entry.title)
	if cancel then window:addListener(EVENT_WINDOW_POP,cancel) end
	local input = Textinput("textinput", Textinput.textValue("", 0, 64), function(_, value)
		local query = tostring(value or ""):match("^%s*(.-)%s*$")
		if query == "" then return false end
		-- Percent escapes in a replacement string are interpreted by gsub.
		-- Return the encoded query from a function to preserve its bytes.
		local url = string.gsub(entry.url, "{QUERY}", function() return urlEncode(query) end)
		submit(url)
		return true
	end)
	local backspace = Keyboard.backspace()
	local group = Group("keyboard_textinput", { textinput = input, backspace = backspace })
	window:addWidget(group)
	window:addWidget(Keyboard("keyboard", "qwerty", input))
	window:focusWidget(group)
	self:tieAndShowWindow(window)
end


function _showRadioFeedsSearch(self,entry)
    return self:_getOpmlNavigator("radiofeeds"):search(entry)
end
function _showRadioFeedsSearchResults(self,url,title)
    return self:_getOpmlNavigator("radiofeeds"):open(url,title,nil,true)
end
function _radioFeedsItems(self,entries)
    return self:_getOpmlNavigator("radiofeeds"):items(entries)
end
function _showRadioFeedsEntries(self,title,entries)
    return self:_getOpmlNavigator("radiofeeds"):open(nil,title,entries)
end
function radioFeedsMenu(self,url,title)
    if not self:_ensureComponents() then return end
    return self:_getOpmlNavigator("radiofeeds"):open(url,title)
end


function tuneInMenu(self)
    if not self:_ensureComponents() then return end
    return self:_getOpmlNavigator("tunein"):open(self.opmlClients.tunein:rootUrl(),self:string("STANDALONE_RADIO_TUNEIN"))
end

function _showOpmlStationActions(self,station)
    local window=Window("text_list",station.name)
    local menu=SimpleMenu("menu");window:addWidget(menu)
    local items={{text=self:string("STANDALONE_RADIO_SAVE_FAVORITE"),sound="SELECT",weight=0,
        callback=function()
            local saved=self.presetStore:saveFavorite(station)
            self:_showPopup(self:string(saved and "STANDALONE_RADIO_FAVORITE_SAVED" or "STANDALONE_RADIO_FAILED"))
        end}}
    for i=1,6 do
        local number=i
        -- tostring, as a localized string is a table with no __concat
        items[#items+1]={text=tostring(self:string("STANDALONE_RADIO_PRESET")).." "..i,sound="SELECT",weight=i,
            callback=function() self.presetStore:assign(number,station);window:hide() end}
    end
    menu:setItems(items);self:tieAndShowWindow(window)
end

function _showCountryMenu(self)
	local window = Window("text_list", self:string("STANDALONE_RADIO_COUNTRY"))
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	window:addWidget(menu)
	local selected = self:_selectedCountryCode()
	local items = {}
	for index, country in ipairs(Countries.all()) do
		local selectedCountry = country
		items[#items + 1] = {
			text = selectedCountry.name .. (selectedCountry.code == selected and " *" or ""), sound = "SELECT", weight = index,
			callback = function()
				if selectedCountry.code ~= self:_selectedCountryCode() then
					local settings = self:getSettings()
					local previous = settings.selectedCountryCode
					settings.selectedCountryCode = selectedCountry.code
					self:storeSettings()
					_logInfo("country changed ", tostring(previous), " -> ", selectedCountry.code)
					self:_activateCountry(selectedCountry.code)
				end
				window:hide()
			end,
		}
	end
	menu:setItems(items)
	self:tieAndShowWindow(window)
end


function _renderRadioBrowserMenu(self)
	if not self.browserMenuWidget then return end
	local code = self.activeCountryCode or self:_selectedCountryCode()
	local stationCount = self.activeDirectory and self.activeDirectory.count or nil
	local popularCount = stationCount and (stationCount > POPULAR_LIMIT and POPULAR_LIMIT or stationCount) or nil
	local popularLabel = tostring(self:string("STANDALONE_RADIO_POPULAR"))
	local allStationsLabel = tostring(self:string("STANDALONE_RADIO_ALL_STATIONS"))
	if popularCount then popularLabel = popularLabel .. " (" .. tostring(popularCount) .. ")" end
	if stationCount then allStationsLabel = allStationsLabel .. " (" .. tostring(stationCount) .. ")" end
	local items = {
		{ text = self:string("STANDALONE_RADIO_SEARCH"), sound = "SELECT", weight = 1, callback = function() self:_showSearch() end },
		{ text = popularLabel, sound = "SELECT", weight = 2, callback = function() self:_showPopular() end },
		{ text = allStationsLabel, sound = "SELECT", weight = 3, callback = function() self:_showAllStations() end },
		{ text = tostring(self:string("STANDALONE_RADIO_COUNTRY")) .. ": " .. Countries.displayName(code), sound = "SELECT", weight = 4, callback = function() self:_showCountryMenu() end },
		{ text = self:string("STANDALONE_RADIO_REFRESH"), sound = "SELECT", weight = 5, callback = function() self:_refreshCountry(code, true) end },
	}
	if self.directoryError then
		items[#items + 1] = { text = self:string("STANDALONE_RADIO_BROWSER_FAILED"), style = "item", weight = 6 }
	elseif not self.activeDirectory or self.directoryRefreshing then
		local loading = tostring(self:string("STANDALONE_RADIO_LOADING_STATIONS"))
		if self.directoryLoadingCount then loading = loading .. " " .. tostring(self.directoryLoadingCount) end
		items[#items + 1] = { text = loading, style = "item", weight = 6 }
	end
	self.browserMenuWidget:setItems(items)
	self.browserMenuWidget:reLayout()
end


function radioBrowserMenu(self)
	if not self:_ensureComponents() then return end
	local window = Window("text_list", self:string("STANDALONE_RADIO_BROWSER"))
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	window:addWidget(menu)
	self.browserMenuWidget = menu
	window:addListener(EVENT_WINDOW_POP, function()
		self.browserMenuWidget = nil
	end)
	-- Populate the browser before showing its window. Stock Jive menus can
	-- otherwise display an empty first frame while the directory activates.
	self:_renderRadioBrowserMenu()
	self:tieAndShowWindow(window)
	self:_activateCountry(self:_selectedCountryCode())
end


function menu(self)
	if not self:_ensureComponents() then
		return
	end
	-- on another library, the player goes back to Standalone Base first (_onStandalone)
	if not self:_onStandalone("Live Radio", function() self:menu() end) then
		return
	end

	-- "icon_list" draws each row's picture at its left ("text_list" draws text and arrow only); the
	-- title is the string STANDALONE_RADIO, "Live Radio"
	local window = Window("icon_list", self:string("STANDALONE_RADIO"))
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	window:addWidget(menu)

	self.menuWidget = menu
	self:enableStandaloneMode()
	self:_refreshMenu()
	window:addListener(EVENT_WINDOW_POP, function()
		self.menuWidget = nil
	end)
	self:tieAndShowWindow(window)
	self.httpsProxyStatus:check(false)
end


-- custom: the On-Demand list: the apps that play what
-- is chosen, each a row with its own tile, opening that app's menu. An app that is not on the radio has no row.
local ON_DEMAND = {
	{ "LiveOne", "LiveOne", "liveone_icon.png" },
	{ "Pandora", "Pandora", "pandora_icon.png" },
	{ "SoundCloud", "SoundCloud", "soundcloud_icon.png" },
	{ "Bandcamp", "Bandcamp", "bandcamp_icon.png" },
}


-- custom: SiriusXM's row of the Live Radio list, the last one;
-- nil when the SiriusXM applet is not on the radio
function _siriusXMRow(self)
	if not appletManager:hasApplet("SiriusXM") then
		return nil
	end
	return {
		text = "SiriusXM", icon = rowIcon("applets/SiriusXM/sxm_icon.png"), sound = "WINDOWSHOW", weight = 5,
		callback = function()
			local ok, applet = pcall(function()
				return appletManager:loadApplet("SiriusXM")
			end)
			if ok and type(applet) == "table" and type(applet.menu) == "function" then
				applet:menu()
			end
		end,
	}
end


function onDemandMenu(self)
	local window = Window("icon_list", self:string("STANDALONE_RADIO_ON_DEMAND"))
	local menu = SimpleMenu("menu")
	for _, app in ipairs(ON_DEMAND) do
		local name, label, picture = app[1], app[2], app[3]
		if appletManager:hasApplet(name) then
			menu:addItem({
				text = label, icon = rowIcon("applets/" .. name .. "/" .. picture), sound = "WINDOWSHOW",
				callback = function()
					local ok, applet = pcall(function()
						return appletManager:loadApplet(name)
					end)
					if ok and type(applet) == "table" and type(applet.menu) == "function" then
						applet:menu()
					end
				end,
			})
		end
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
	return window
end


function scheduleStartupTest(self)
	if not self:_ensureComponents() then
		return
	end

	_logInfo("startup self-test scheduled")
	os.remove(AUTOTEST_MARKER)
	self._startupTimer = Timer(5000, function()
		_logInfo("startup self-test starting preset 1")
		self:_playStation(self.presetStore:getPreset(1))
	end, true)
	self._startupTimer:start()
end


function enableStandaloneMode(self)
	if not self:_ensureComponents() or self.listenerHandles then
		return
	end

	_logInfo("standalone mode controls enabled")
	self.listenerHandles = {}

	-- Play or a preset pressed at the clock turns the radio on before it plays. These -100 listeners take the
	-- action before the clock window, whose own handler is the one that turns power on (ScreenSaversApplet.lua,
	-- _powerActionHandler), so otherwise the station would play while the clock stays up and soft power stays "off"
	local function wakeFromClock()
		if jiveMain and jiveMain:getSoftPowerState() == "off" then
			_logInfo("pressed at the clock: the radio is turned on")
			jiveMain:setSoftPowerState("on")
		end
	end

	local function playPreset(_, event, station)
		if station then
			_logInfo("preset action ", station.id)
			wakeFromClock()
			self:_playStation(station)
		else
			_logInfo("preset action ignored; no station assigned")
			self:_showPopup(self:string("STANDALONE_RADIO_NO_STATION_SELECTED"))
		end
		return EVENT_CONSUME
	end

	for i = 1, 6 do
		table.insert(self.listenerHandles, Framework:addActionListener("play_preset_" .. i, self,
			function(_, event)
				local station = self.presetStore:getPreset(i)
				return playPreset(self, event, station)
			end, -100))
		table.insert(self.listenerHandles, Framework:addActionListener("set_preset_" .. i, self,
			function()
				self:_assignPreset(i)
				return EVENT_CONSUME
			end, -100))
	end

	local function stopAction()
		self.streamPlayer:stop()
		return EVENT_CONSUME
	end
	-- while the alarm window is up, Pause goes on to it as well, where it turns the alarm off (AlarmSnoozeApplet.lua,
	-- openAlarmWindow: pauseAction, _alarmOff); taken here alone, the station or tone would stop and the alarm stay
	-- on. The station is still stopped here first, so the watchdog cannot start it again before Base's alarm-off
	-- arrives. At any other time Pause is unchanged.
	local function alarmShowing()
		local alarm = appletManager and appletManager:getAppletInstance("AlarmSnooze")
		return alarm and alarm.alarmInProgress and alarm.alarmWindow and true or false
	end
	table.insert(self.listenerHandles, Framework:addActionListener("pause", self, function()
		local duringAlarm = alarmShowing()
		self.streamPlayer:pause()
		if duringAlarm then
			_logInfo("pause during an alarm: passed on to the alarm window")
			return EVENT_UNUSED
		end
		return EVENT_CONSUME
	end, -100))
	table.insert(self.listenerHandles, Framework:addActionListener("stop", self, stopAction, -100))
	table.insert(self.listenerHandles, Framework:addActionListener("play", self, function()
		wakeFromClock()   -- Play at the clock turns the radio on (wakeFromClock, above)
		self.streamPlayer:play()
		return EVENT_CONSUME
	end, -100))
	-- power-off closes the station as the pause button does, before the firmware pauses the
	-- output (StreamPlayer.lua, powerOff); the action goes on to the firmware, which shows the clock
	local function powerOffAction()
		if jiveMain and jiveMain:getSoftPowerState() == "on" then
			self.streamPlayer:powerOff("power button")
		end
		return EVENT_UNUSED
	end
	table.insert(self.listenerHandles, Framework:addActionListener("power", self, powerOffAction, -100))
	table.insert(self.listenerHandles, Framework:addActionListener("power_off", self, powerOffAction, -100))
end
