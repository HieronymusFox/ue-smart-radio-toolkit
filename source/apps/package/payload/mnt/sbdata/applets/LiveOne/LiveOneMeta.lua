-- LiveOneMeta.lua - puts a "LiveOne" entry in the radio's Home menu and starts the helper two minutes into a boot
--
-- LiveOne's audio is reached in two halves, as the SiriusXM applet reaches SiriusXM:
--   - the station tree is public (plain HTTPS GET, no account, no signature) and is read by the applet itself
--     through the radio's own HTTPS proxy (127.0.0.1:8765/https/...);
--   - a track's signed, authenticated next-track call is made by the native helper `lorelay`, which binds only to
--     127.0.0.1:17891 and answers GET /next?sid=<station>&last=<id> with the track's unencrypted HLS address. The
--     applet hands that address to Standalone Radio as an `episode` and asks the helper for the next track when the
--     player stops (tools\liveone\CONTRACT.md).
local oo = require("loop.simple")
local io = require("io")
local os = require("os")
local string = require("string")

local AppletMeta = require("jive.AppletMeta")
local Surface = require("jive.ui.Surface")
local Timer = require("jive.ui.Timer")
local Framework = require("jive.ui.Framework")

local pcall, tostring, type = pcall, tostring, type
local appletManager = appletManager
local jiveMain = jiveMain

-- the test hook's flag file is the SiriusXM applet's (one switch for every applet); see its Meta file
local TESTHOOK = "/etc/squeezeplay/userpath/SiriusXM/testhook"
local function hookOn()
	local f = io.open(TESTHOOK, "r")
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


module(...)
oo.class(_M, AppletMeta)


function jiveVersion(self)
	return 1, 1
end


function defaultSettings(self)
	-- presets are the station ids kept on the radio; an account is not required and none is stored here
	return { presets = {} }
end


function registerApplet(meta)
	-- the Home entry (a stock "hm_myApps" icon, then this applet's own tile over it). Opens the applet's menu.
	-- Weight 46, the same as SiriusXM's entry: Home sorts equal weights by name, so LiveOne sits above SiriusXM.
	pcall(function()
		local item = meta:menuItem('liveOne', 'home', "LIVEONE", function(applet, ...) applet:menu() end, 46, nil, "hm_myApps")
		jiveMain:addItem(item)
		pcall(function()
			local image = Surface:loadImage("applets/LiveOne/liveone_icon.png")
			if image and item.icon then
				item.icon:setValue(image)
			end
		end)
	end)

	-- Never started in a boot's first two minutes: the radio reboots itself about 75 s into a boot in which the
	-- helper is alive at that mark (LiveOneApplet.lua, _ensureHelper).

	-- Started on its own once the boot is two minutes old (looked at every 15 s until it is), at low priority
	-- (LiveOneApplet.lua, START), and kept, so that a first press finds it signed in.
	pcall(function()
		local starter
		starter = Timer(15000, function()
			local ok, started = pcall(function()
				return appletManager:loadApplet("LiveOne"):_ensureHelper()
			end)
			if not ok or started then
				starter:stop()
				meta.starterTimer = nil
			end
		end)
		starter:start()
		meta.starterTimer = starter
	end)

	-- The test hook: only when its flag file exists at boot (otherwise nothing here runs), a command left in
	-- /tmp/lo_cmd is taken and done every 2 s; the applet's own marks go to /tmp/lo_result.
	--   open                 shows LiveOne's own list (and starts the helper, as a press on the Home entry does)
	--   genres               shows the genre list
	--   play <sid> [name]    plays the station of that id (as "stations/1/183"), as a press on its row does
	pcall(function()
		if not hookOn() then
			return
		end
		local timer = Timer(2000, function()
			local c = io.open("/tmp/lo_cmd", "r")
			if not c then
				return
			end
			local line = c:read("*l") or ""
			c:close()
			os.remove("/tmp/lo_cmd")
			local ok, problem = pcall(function()
				local applet = appletManager:loadApplet("LiveOne")
				local word, rest = string.match(line, "^(%S+)%s*(.-)%s*$")
				if word == "open" then
					applet:menu()
				elseif word == "genres" then
					applet:_showGenres()
				elseif word == "search" and rest ~= "" then
					-- search <text>: the result list, as the keyboard's Done shows it
					applet:_showSearch(rest)
				elseif word == "settings" then
					-- settings: LiveOne's Settings list (Sign in or Sign out, Info)
					applet:_showSettings()
				elseif word == "skip" then
					-- skip: what the forward button does while a LiveOne track plays
					if not applet:_skip() then
						error("no LiveOne track took the skip")
					end
				elseif word == "failnext" then
					-- failnext <n>: the next n tracks get an address that answers 404
					applet:_testFailNext((rest ~= "" and rest + 0) or 1)
				elseif word == "shot" then
					-- the screen as it is drawn now, to /tmp/lo_shot.bmp (the top window, all its layers), as the
					-- stock ImageViewer takes one
					local sw, sh = Framework:getScreenSize()
					local picture = Surface:newRGB(sw, sh)
					Framework.windowStack[1]:draw(picture, 0xFF)
					picture:saveBMP("/tmp/lo_shot.bmp")
				elseif word == "play" and rest ~= "" then
					local sid, name = string.match(rest, "^(%S+)%s*(.-)$")
					applet:_play({ sid = sid, name = (name ~= "" and name) or sid, premium = false })
				else
					error("unknown command: " .. tostring(line))
				end
			end)
			local r = io.open("/tmp/lo_result", "a")
			if r then
				r:write(os.date("%H:%M:%S"), " hook '", line, "': ", ok and "done" or ("FAILED " .. tostring(problem)), "\n")
				r:close()
			end
		end)
		timer:start()
		meta.hookTimer = timer
	end)
end
