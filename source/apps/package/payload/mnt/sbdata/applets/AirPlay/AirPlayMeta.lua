-- AirPlayMeta.lua - loads the AirPlay applet at boot so its state-file watcher runs, and starts the receiver
-- 3 s after the interface's loop begins, unless it is off in Settings.

local oo = require("loop.simple")
local pcall = pcall

local AppletMeta = require("jive.AppletMeta")
local Timer = require("jive.ui.Timer")
local Surface = require("jive.ui.Surface")
local Daemon = require("applets.AirPlay.AirPlayDaemon")

local appletManager = appletManager
local jiveMain = jiveMain

module(...)
oo.class(_M, AppletMeta)

function jiveVersion(self)
	return 1, 1
end

function defaultSettings(self)
	-- enabled: the receiver runs; name: what the phone lists
	return { enabled = true, name = "UE Smart Radio" }
end

function registerApplet(meta)
	-- instantiate the applet so its watcher starts (it only polls a small file; the native daemon does the work)
	appletManager:loadApplet("AirPlay")

	-- Settings, AirPlay: a stock icon style, then our picture on the icon it made (the stock one stays if the
	-- picture cannot be loaded), as SiriusXM's Home entry does
	pcall(function()
		local item = meta:menuItem('airplaySettings', 'settings', "AIRPLAY",
			-- weight 30: just below Alarm Clock (29), above Audio Settings (40)
			function(applet, ...) applet:settingsMenu() end, 30, nil, "hm_myApps")
		jiveMain:addItem(item)
		pcall(function()
			local image = Surface:loadImage("applets/AirPlay/airplay_icon.png")
			if image and item.icon then
				item.icon:setValue(image)
			end
		end)
	end)

	-- Start the receiver the way SiriusXM starts its relay: a timer set here cannot fire before the interface's
	-- loop runs, so the first 100 ms timer marks the loop, then 3 s more; that is past the first redraw the
	-- watchdog times at boot. Only when none runs.
	pcall(function()
		local settings = meta:getSettings()
		if settings.enabled == false then
			return
		end
		local first = Timer(100, function()
			local later = Timer(3000, function()
				meta.startTimer = nil
				pcall(Daemon.start, settings.name)
			end, true)
			later:start()
			meta.startTimer = later
		end, true)
		first:start()
		meta.startTimer = first
	end)
end

return _M
