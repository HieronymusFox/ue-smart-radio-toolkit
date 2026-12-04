-- SoundCloudMeta.lua - puts a "SoundCloud" entry in the radio's Home menu, starts the helper `screlay` two minutes
-- into a boot (as LiveOne's helper), and, only when the test hook's flag file exists, takes test commands from
-- /tmp/sc_cmd (results in /tmp/sc_result)
local oo = require("loop.simple")
local io = require("io")
local os = require("os")
local string = require("string")

local AppletMeta = require("jive.AppletMeta")
local Surface = require("jive.ui.Surface")
local Timer = require("jive.ui.Timer")
local Framework = require("jive.ui.Framework")

local pcall, tostring, type, error = pcall, tostring, type, error
local appletManager = appletManager
local jiveMain = jiveMain

local TESTHOOK = "/etc/squeezeplay/userpath/SiriusXM/testhook"
local function hookOn()
	local f = io.open(TESTHOOK, "r")
	if f then
		f:close()
		return true
	end
	return false
end


module(...)
oo.class(_M, AppletMeta)


function jiveVersion(self)
	return 1, 1
end


function defaultSettings(self)
	-- My Presets (list ids and names) and the sound quality (AAC 160 or 96 kbit/s); no account
	return { presets = {}, quality = 160 }
end


function registerApplet(meta)
	-- the Home entry, weight 46 like LiveOne and SiriusXM (Home sorts equal weights by name)
	pcall(function()
		local item = meta:menuItem('soundCloud', 'home', "SOUNDCLOUD", function(applet, ...) applet:menu() end, 46, nil, "hm_myApps")
		jiveMain:addItem(item)
		pcall(function()
			local image = Surface:loadImage("applets/SoundCloud/soundcloud_icon.png")
			if image and item.icon then
				item.icon:setValue(image)
			end
		end)
	end)

	-- the helper, started once the boot is two minutes old (looked at every 15 s until then), and kept: idle it
	-- uses no processor, and a first press then finds it ready
	pcall(function()
		-- (only once the app has been opened on this radio: an app never used keeps no helper in memory)
		local settings = meta:getSettings()
		if type(settings) ~= "table" or not settings.used then
			return
		end
		local starter
		starter = Timer(15000, function()
			local ok, started = pcall(function()
				return appletManager:loadApplet("SoundCloud"):_ensureHelper()
			end)
			if not ok or started then
				starter:stop()
				meta.starterTimer = nil
			end
		end)
		starter:start()
		meta.starterTimer = starter
	end)

	-- Tests without hands on the radio, only with the test hook's flag file:
	--   open | discover | charts | presets | settings | search <text> | list <sid> | play <sid> [name] | skip | shot
	pcall(function()
		if not hookOn() then
			return
		end
		local timer = Timer(2000, function()
			local c = io.open("/tmp/sc_cmd", "r")
			if not c then
				return
			end
			local line = c:read("*l") or ""
			c:close()
			os.remove("/tmp/sc_cmd")
			local ok, problem = pcall(function()
				local applet = appletManager:loadApplet("SoundCloud")
				local word, rest = string.match(line, "^(%S+)%s*(.-)%s*$")
				if word == "open" then
					applet:menu()
				elseif word == "discover" then
					applet:_showDiscover()
				elseif word == "charts" then
					applet:_showList("charts", "Charts")
				elseif word == "presets" then
					applet:_showPresets()
				elseif word == "settings" then
					applet:_showSettings()
				elseif word == "search" and rest ~= "" then
					applet:_showSearch(rest)
				elseif word == "list" and rest ~= "" then
					applet:_showList(rest, rest)
				elseif word == "skip" then
					if not applet:_skip() then
						error("no SoundCloud track took the skip")
					end
				elseif word == "shot" then
					local sw, sh = Framework:getScreenSize()
					local picture = Surface:newRGB(sw, sh)
					Framework.windowStack[1]:draw(picture, 0xFF)
					picture:saveBMP("/tmp/sc_shot.bmp")
				elseif word == "play" and rest ~= "" then
					local sid, name = string.match(rest, "^(%S+)%s*(.-)$")
					applet:_play({ sid = sid, name = (name ~= "" and name) or sid })
				else
					error("unknown command: " .. tostring(line))
				end
			end)
			local r = io.open("/tmp/sc_result", "a")
			if r then
				r:write(os.date("%H:%M:%S"), " hook '", line, "': ", ok and "done" or ("FAILED " .. tostring(problem)), "\n")
				r:close()
			end
		end)
		timer:start()
		meta.hookTimer = timer
	end)
end
