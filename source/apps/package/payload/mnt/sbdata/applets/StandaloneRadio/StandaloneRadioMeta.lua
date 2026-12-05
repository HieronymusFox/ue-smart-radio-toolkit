local oo = require("loop.simple")
local lfs = require("lfs")

local AppletMeta = require("jive.AppletMeta")
local pcall, require, ipairs = pcall, require, ipairs   -- for the Home entry's picture

local appletManager = appletManager
local jiveMain = jiveMain
local AUTOTEST_MARKER = "/tmp/standalone-radio-autotest"

module(...)
oo.class(_M, AppletMeta)


function jiveVersion(self)
	return 1, 1
end


function defaultSettings(self)
	return {}
end


function upgradeSettings(self, settings)
	settings = settings or {}
	settings.artworkBaseUrl = nil
	settings.forceHttp = nil
	return settings
end


function registerApplet(meta)
	-- asked by the firmware's source chooser before it connects to a library (StandaloneRadioApplet.lua)
	meta:registerService("standaloneRadioRelease")
	local item = meta:menuItem('standaloneRadio', 'home', "STANDALONE_RADIO", function(applet, ...) applet:menu() end, 45, nil, "hm_appletNowPlaying")
	jiveMain:addItem(item)
	-- the Home entry's picture; the stock icon stays if the file cannot be loaded
	pcall(function()
		local image = require("jive.ui.Surface"):loadImage("applets/SiriusXM/liveradio_icon.png")
		if image and item.icon then
			item.icon:setValue(image)
		end
	end)
	-- custom: Home's layout. On-Demand is
	-- a Home entry under Live Radio; SiriusXM is a row of the Live Radio list (StandaloneRadioApplet.lua,
	-- onDemandMenu and _siriusXMRow). Those five applets still put an entry of their own on Home when they
	-- register (their files are unchanged, and with another Standalone Radio they keep it); the entries are taken
	-- off Home here, now for the applets registered before this one, and again once the interface runs, when
	-- every applet has registered.
	pcall(function()
		local onDemand = meta:menuItem('onDemand', 'home', "STANDALONE_RADIO_ON_DEMAND",
			function(applet, ...) applet:onDemandMenu() end, 46, nil, "hm_myApps")
		jiveMain:addItem(onDemand)
		local image = require("jive.ui.Surface"):loadImage("applets/StandaloneRadio/ondemand_icon.png")
		if image and onDemand.icon then
			onDemand.icon:setValue(image)
		end
		local function tidy()
			for _, id in ipairs({ "liveOne", "pandora", "soundCloud", "bandcamp", "siriusXM" }) do
				pcall(function()
					jiveMain:removeItemById(id)
				end)
			end
		end
		tidy()
		local later = require("jive.ui.Timer")(1000, function()
			meta.layoutTimer = nil
			tidy()
		end, true)
		later:start()
		meta.layoutTimer = later
	end)

	-- Stock SqueezePlay leaves the powered-off screensaver disabled. Give the
	-- standalone radio a useful power-off display without replacing a choice
	-- the owner has already made in ScreenSavers settings.
	local screenSavers = appletManager:loadApplet("ScreenSavers")
	local screenSaverSettings = screenSavers and screenSavers:getSettings()
	if screenSaverSettings and (not screenSaverSettings.whenOff or screenSaverSettings.whenOff == "false:false") then
		screenSaverSettings.whenOff = "Clock:openDetailedClock"
		screenSavers:setSettings(screenSaverSettings)
		screenSavers:storeSettings()
	end

	-- This is a standalone radio, so its physical preset/transport controls are
	-- active immediately after boot rather than only after opening its menu.
	local applet = appletManager:loadApplet("StandaloneRadio")
	applet:enableStandaloneMode()
	-- custom (build 0.1.32): SiriusXM's row of the Live Radio list, registered as other applets register theirs
	pcall(function()
		applet:registerListRows("siriusxm", function()
			return { applet:_siriusXMRow() }
		end)
	end)

	if lfs.attributes(AUTOTEST_MARKER, "mode") then
		applet:scheduleStartupTest()
	end
end
