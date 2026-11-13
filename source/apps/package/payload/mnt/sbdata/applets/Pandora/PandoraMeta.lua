-- PandoraMeta.lua - puts a "Pandora" entry in the radio's Home menu, starts the helper two minutes into a boot,
-- and (only while the test hook's flag is on) takes commands from /tmp/pd_cmd
--
-- Pandora is reached through the native helper `pdrelay`, which binds only to 127.0.0.1:17892 and talks to
-- Pandora's device interface (tools\pdrelay\pdrelay.c; docs\PANDORA_PROTOCOL.md). The applet hands each track's
-- plain MP3 address to Standalone Radio as an `episode`.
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


module(...)
oo.class(_M, AppletMeta)


function jiveVersion(self)
	return 1, 1
end


function defaultSettings(self)
	-- nothing of the account is stored here: what stands in for the password is the helper's own file.
	-- order: the order of My Stations, "pandora" (as Pandora lists them) or "name"
	return { order = "pandora" }
end


function registerApplet(meta)
	-- the Home entry (a stock "hm_myApps" icon, then this applet's own tile over it). The same weight as LiveOne's
	-- and SiriusXM's entries, 46: Home sorts equal weights by name, so it reads LiveOne, Pandora, SiriusXM.
	pcall(function()
		local item = meta:menuItem('pandora', 'home', "PANDORA", function(applet, ...) applet:menu() end, 46, nil, "hm_myApps")
		jiveMain:addItem(item)
		pcall(function()
			local image = Surface:loadImage("applets/Pandora/pandora_icon.png")
			if image and item.icon then
				item.icon:setValue(image)
			end
		end)
	end)

	-- The helper is started on its own once the boot is two minutes old (looked at every 15 s until it is), at
	-- low priority, and kept running so that a first press finds it ready. Never earlier: the radio reboots itself
	-- when a helper is alive at 75 s of uptime (PandoraApplet.lua, _ensureHelper).
	pcall(function()
		local starter
		starter = Timer(15000, function()
			local ok, started = pcall(function()
				return appletManager:loadApplet("Pandora"):_ensureHelper()
			end)
			if not ok or started then
				starter:stop()
				meta.starterTimer = nil
			end
		end)
		starter:start()
		meta.starterTimer = starter
	end)

	-- The test hook: only when its flag file exists at boot, a command left in /tmp/pd_cmd is taken and done every
	-- 2 s; the applet's own marks go to /tmp/pd_result.
	--   open                  Pandora's own list
	--   stations              My Stations
	--   shuffle               plays Shuffle, as a press on its row does
	--   play <token> [name]   plays the station of that token, as a press on its row does
	--   song                  the playing song's list (thumbs, skip)
	--   skip | up | down | tired   what the forward button and the song's rows do
	--   settings              Settings
	--   shot                  the screen as drawn now, to /tmp/pd_shot.bmp
	pcall(function()
		if not hookOn() then
			return
		end
		local timer = Timer(2000, function()
			local c = io.open("/tmp/pd_cmd", "r")
			if not c then
				return
			end
			local line = c:read("*l") or ""
			c:close()
			os.remove("/tmp/pd_cmd")
			local ok, problem = pcall(function()
				local applet = appletManager:loadApplet("Pandora")
				local word, rest = string.match(line, "^(%S+)%s*(.-)%s*$")
				if word == "open" then
					applet:menu()
				elseif word == "stations" then
					applet:_showStations()
				elseif word == "shuffle" then
					applet:_shuffle()
				elseif word == "search" and rest ~= "" then
					-- search <text>: the result list, as the keyboard's Done shows it (nothing is made)
					applet:_showSearch(rest)
				elseif word == "hold" and rest ~= "" then
					-- hold <token> [name]: the list a hold on that station's row opens (Play, Delete station);
					-- nothing is deleted by this
					local token, name = string.match(rest, "^(%S+)%s*(.-)$")
					applet:_stationActions({ token = token, name = (name ~= "" and name) or "Station" }, nil)
				elseif word == "browse" then
					-- browse: the genre categories; browse <index> <name>: the stations of one (nothing is made)
					local index, name = string.match(rest, "^(%d+)%s*(.-)$")
					if index then
						applet:_showGenre(index + 0, (name ~= "" and name) or "Genre")
					else
						applet:_showGenres()
					end
				elseif word == "modes" and rest ~= "" then
					-- modes <token> [name]: that station's Station Mode list (nothing is set)
					local token, name = string.match(rest, "^(%S+)%s*(.-)$")
					applet:_showModes({ token = token, name = (name ~= "" and name) or "Station" })
				elseif word == "failnext" then
					-- failnext <n>: the next n items get an address that answers 404
					applet:_testFailNext((rest ~= "" and rest + 0) or 1)
				elseif word == "knob" then
					-- knob: the knob pressed in ("go"), sent to whatever screen is on top
					Framework:pushAction("go")
				elseif word == "np" then
					-- np: the Now Playing screen called up
					Framework:pushAction("go_now_playing")
				elseif word == "settings" then
					applet:_showSettings()
				elseif word == "song" then
					applet:_songMenu()
				elseif word == "skip" then
					if not applet:_skip() then
						error("no Pandora track took the skip")
					end
				elseif word == "up" or word == "down" then
					if not applet:_rate(word == "up") then
						error("no Pandora song is playing")
					end
				elseif word == "tired" then
					if not applet:_tired() then
						error("no Pandora song is playing")
					end
				elseif word == "shot" then
					local sw, sh = Framework:getScreenSize()
					local picture = Surface:newRGB(sw, sh)
					Framework.windowStack[1]:draw(picture, 0xFF)
					picture:saveBMP("/tmp/pd_shot.bmp")
				elseif word == "play" and rest ~= "" then
					local token, name = string.match(rest, "^(%S+)%s*(.-)$")
					applet:_play({ token = token, name = (name ~= "" and name) or "Pandora" })
				else
					error("unknown command: " .. tostring(line))
				end
			end)
			local r = io.open("/tmp/pd_result", "a")
			if r then
				r:write(os.date("%H:%M:%S"), " hook '", line, "': ", ok and "done" or ("FAILED " .. tostring(problem)), "\n")
				r:close()
			end
		end)
		timer:start()
		meta.hookTimer = timer
	end)
end
