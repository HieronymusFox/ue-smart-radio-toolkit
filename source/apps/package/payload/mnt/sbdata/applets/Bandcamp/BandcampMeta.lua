-- BandcampMeta.lua - puts a "Bandcamp" entry in the radio's Home menu, starts the helper `bcrelay` two minutes into a
-- boot (as SoundCloud's and LiveOne's helpers), and, only when the test hook's flag file exists, takes test commands
-- from /tmp/bc_cmd (results in /tmp/bc_result)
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
	-- My Presets (list ids and names); no account
	return { presets = {} }
end


function registerApplet(meta)
	-- the Home entry, weight 46 like the other apps (Home sorts equal weights by name)
	pcall(function()
		local item = meta:menuItem('bandcamp', 'home', "BANDCAMP", function(applet, ...) applet:menu() end, 46, nil, "hm_myApps")
		jiveMain:addItem(item)
		pcall(function()
			local image = Surface:loadImage("applets/Bandcamp/bandcamp_icon.png")
			if image and item.icon then
				item.icon:setValue(image)
			end
		end)
	end)

	-- the helper, started once the boot is two minutes old, and kept (idle it uses no processor)
	pcall(function()
		-- (only once the app has been opened on this radio: an app never used keeps no helper in memory)
		local settings = meta:getSettings()
		if type(settings) ~= "table" or not settings.used then
			return
		end
		local starter
		starter = Timer(15000, function()
			local ok, started = pcall(function()
				return appletManager:loadApplet("Bandcamp"):_ensureHelper()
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
	--   open | discover | weekly | presets | settings | search <text> | list <sid> | play <sid> [name] | skip | shot
	pcall(function()
		if not hookOn() then
			return
		end
		local timer = Timer(2000, function()
			local c = io.open("/tmp/bc_cmd", "r")
			if not c then
				return
			end
			local line = c:read("*l") or ""
			c:close()
			os.remove("/tmp/bc_cmd")
			local ok, problem = pcall(function()
				local applet = appletManager:loadApplet("Bandcamp")
				local word, rest = string.match(line, "^(%S+)%s*(.-)%s*$")
				if word == "open" then
					applet:menu()
				elseif word == "discover" then
					applet:_showDiscover()
				elseif word == "weekly" then
					applet:_showList("weekly", "Bandcamp Weekly")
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
						error("no Bandcamp track took the skip")
					end
				elseif word == "shot" then
					local sw, sh = Framework:getScreenSize()
					local picture = Surface:newRGB(sw, sh)
					Framework.windowStack[1]:draw(picture, 0xFF)
					picture:saveBMP("/tmp/bc_shot.bmp")
				elseif word == "play" and rest ~= "" then
					local sid, name = string.match(rest, "^(%S+)%s*(.-)$")
					applet:_play({ sid = sid, name = (name ~= "" and name) or sid })
				else
					error("unknown command: " .. tostring(line))
				end
			end)
			local r = io.open("/tmp/bc_result", "a")
			if r then
				r:write(os.date("%H:%M:%S"), " hook '", line, "': ", ok and "done" or ("FAILED " .. tostring(problem)), "\n")
				r:close()
			end
		end)
		timer:start()
		meta.hookTimer = timer
	end)
end
