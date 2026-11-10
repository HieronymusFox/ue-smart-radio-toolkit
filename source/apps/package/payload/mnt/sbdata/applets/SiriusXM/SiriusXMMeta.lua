-- SiriusXMMeta.lua - registers the SiriusXM entry in the radio's Home menu and starts the relay just after the interface's first redraw when a sign-in is stored
local oo = require("loop.simple")
local io = require("io")
local os = require("os")

local string = require("string")
local table = require("table")

local AppletMeta = require("jive.AppletMeta")
local Framework = require("jive.ui.Framework")
local Icon = require("jive.ui.Icon")
local Surface = require("jive.ui.Surface")
local Timer = require("jive.ui.Timer")
local SocketHttp = require("jive.net.SocketHttp")
local RequestHttp = require("jive.net.RequestHttp")

local pcall, tostring, type, tonumber, pairs, ipairs = pcall, tostring, type, tonumber, pairs, ipairs
local error = error     -- module(...) hides the globals; error() is used by the test hook
local require = require -- the hook's `decode` command
local jnt = jnt
local appletManager = appletManager
local jiveMain = jiveMain

-- the same places SiriusXMApplet.lua uses
local APPLET_DIR = "/usr/share/jive/applets/SiriusXM"
local USER_DIR = "/etc/squeezeplay/userpath/SiriusXM"
local ACCOUNT = USER_DIR .. "/account"
local TESTHOOK = USER_DIR .. "/testhook"
local PLAY_ONCE = USER_DIR .. "/play_once"

-- The log takes info lines only from a category of its own ("applet." categories pass warnings only), so the
-- category changes while the test hook is on, and otherwise the log stays quiet.
local function hookOn()
	local f = io.open(TESTHOOK, "r")
	if f then
		f:close()
		return true
	end
	return false
end
local log = require("jive.utils.log").logger(hookOn() and "SiriusXM" or "applet.SiriusXM")
-- the category alone does not bring the info lines; the logger's own level is set here
if hookOn() then
	pcall(function()
		log:setLevel("info")
	end)
end
-- as in SiriusXMApplet.lua: the starting shell closes every descriptor it inherited from the player except
-- 0, 1 and 2 before the relay runs, so the relay holds no copy of a playing station's socket
local NO_INHERIT = "for f in /proc/$$/fd/*; do f=${f##*/}; case $f in 0|1|2) ;; *) eval \"exec $f>&-\" 2>/dev/null ;; esac; done; "
local START ="(mkdir -p '" .. USER_DIR .. "'; " .. NO_INHERIT .. "'" .. APPLET_DIR .. "/sxmrelay' --serve"
	.. " --ca '/usr/share/jive/applets/StandaloneBase/cacert.pem'"
	.. " --state '" .. USER_DIR .. "' --account '" .. ACCOUNT .. "' --bitrate 64"
	.. " >> /tmp/sxmrelay.log 2>&1 &)"

module(...)
oo.class(_M, AppletMeta)


-- seconds since the radio booted (0 when it cannot be read)
local function uptime()
	local f = io.open("/proc/uptime", "r")
	if not f then
		return 0
	end
	local seconds = tonumber(string.match(f:read("*l") or "", "^(%d+)"))
	f:close()
	return seconds or 0
end


-- one GET to the relay; the callback gets the body or nil, once
local function relayGet(path, callback)
	local done = false
	local request = RequestHttp(function(chunk, err)
		if done then
			return
		end
		if err or chunk then
			done = true
			callback(not err and chunk or nil)
		end
	end, 'GET', path)
	SocketHttp(jnt, "127.0.0.1", 17890, "siriusxm"):fetch(request)
end


local function trimmed(text)
	return (string.gsub(tostring(text or ""), "^%s*(.-)%s*$", "%1"))
end


-- Test hook command "screen": the Home menu's entries and folders from the interface's own tables, and the
-- title and rows of every list in the window on top. Nothing is changed; the text goes to the file named.
local function oneLine(value)
	return (string.gsub(tostring(value), "[%c]", " "))
end

local function menusIn(widget, found, depth)
	if type(widget) ~= "table" or depth > 6 then
		return
	end
	if type(widget.items) == "table" and type(widget.numItems) == "function" then
		table.insert(found, widget)
		return
	end
	if type(widget.widgets) == "table" then
		for _, child in pairs(widget.widgets) do
			menusIn(child, found, depth + 1)
		end
	end
end

-- A sign-in name is never written whole: the SiriusXM Settings screen shows "Signed in as <name>", and this
-- command copies a screen's rows into a file. The stored SiriusXM name is cut to its first two characters and
-- stars wherever it stands, and so is anything of the form of an email address, whichever applet's screen it
-- is on.
local function masked(text, name)
	if type(name) == "string" and #name >= 3 then
		local from = 1
		while true do
			local a, b = string.find(text, name, from, true)
			if not a then
				break
			end
			local short = string.sub(name, 1, 2) .. "***"
			text = string.sub(text, 1, a - 1) .. short .. string.sub(text, b + 1)
			from = a + #short
		end
	end
	return (string.gsub(text, "([%w%._%+%-]+)@[%w%.%-]+", function(first)
		return string.sub(first, 1, 2) .. "***@***"
	end))
end

local function writeScreen(file)
	local out = {}
	local name
	pcall(function()
		name = appletManager:loadApplet("SiriusXM"):_storedUser()
	end)
	local function say(...)
		table.insert(out, masked(table.concat({ ... }, "\t"), name))
	end
	local okHome, problemHome = pcall(function()
		local entries, folders = 0, 0
		for id, item in pairs(jiveMain:getMenuTable()) do
			entries = entries + 1
			say("home", oneLine(id), oneLine(item.node), oneLine(item.weight), oneLine(item.text),
				type(item.callback) == "function" and "action" or "no action")
		end
		for node, entry in pairs(jiveMain:getNodeTable()) do
			folders = folders + 1
			say("folder", oneLine(node), tostring(entry.menu and entry.menu.items and #entry.menu.items or "?"))
		end
		say("home entries", tostring(entries), "folders", tostring(folders))
	end)
	if not okHome then
		say("home FAILED", oneLine(problemHome))
	end
	local okTop, problemTop = pcall(function()
		local stack = Framework.windowStack
		say("windows", tostring(#stack))
		local top = stack[1]
		local okTitle, title = pcall(function()
			return top:getTitle()
		end)
		say("top title", oneLine(okTitle and title or "?"))
		local menus = {}
		menusIn(top, menus, 0)
		say("top lists", tostring(#menus))
		for m, menu in ipairs(menus) do
			for i, item in ipairs(menu.items) do
				if i <= 40 then
					say("row", tostring(m), tostring(i), oneLine(item.text),
						type(item.callback) == "function" and "action" or "no action",
						item.icon and "picture" or "no picture")
				end
			end
			say("rows", tostring(m), tostring(#menu.items))
		end
	end)
	if not okTop then
		say("top FAILED", oneLine(problemTop))
	end
	local f = io.open(file, "w")
	if f then
		f:write(table.concat(out, "\n"), "\n")
		f:close()
	end
end


-- A title as hexadecimal text (its first 64 bytes), which the relay reads back (sxmrelay.c, /art/now/). No
-- arithmetic: the radio's Lua turns a large-number form of this into 0 for every title.
local function titleHex(text)
	return (string.gsub(string.sub(trimmed(text), 1, 64), ".", function(c)
		return string.format("%02x", string.byte(c))
	end))
end


-- Album pictures for SiriusXM stations, arranged once at boot so that a preset or a resumed station is covered
-- as well as a channel chosen from the menu. Standalone Radio tells Standalone Base what is playing in a
-- "snapshot" (title, picture address), and looks a picture up for every title, which makes a second snapshot
-- and a second refresh of the screen 5 to 6 s after the first. For a SiriusXM station both are changed through
-- Standalone Radio's registerSource: the snapshot that carries a title carries the picture's address too,
-- formed from the title, on the local relay, which has the picture in memory since the song was listed.
-- Standalone Radio's own lookup is not used for SiriusXM: its pictures come from outside and go through
-- Standalone Base's renderer, which takes seconds of processor and stalls the audio. Standalone Radio may not
-- be loaded yet at this point, so the attempt is repeated every 5 s for two minutes.
local function installPictures(attempt)
	local radio = appletManager:getAppletInstance("StandaloneRadio")
	if type(radio) ~= "table" or type(radio.registerSource) ~= "function" then
		if attempt < 24 then
			local again = Timer(5000, function()
				pcall(installPictures, attempt + 1)
			end, true)
			again:start()
		end
		return
	end
	-- nothing to look up (picture): the snapshot carries the picture's address (artForTitle)
	radio:registerSource("siriusxm", {
		picture = function() end,
		artForTitle = function(title)
			return "http://127.0.0.1:17890/art/now/" .. titleHex(title) .. ".jpg"
		end,
	})
	log:info("SiriusXM: album pictures go with the title (registered on attempt ", tostring(attempt + 1), ")")
end


function jiveVersion(self)
	return 1, 1
end


function defaultSettings(self)
	return {}
end


function registerApplet(meta)
	-- "hm_myApps" is a stock icon style; the applet's own picture is then put on the icon it made. If the
	-- picture cannot be loaded the stock one stays.
	local item = meta:menuItem('siriusXM', 'home', "SIRIUSXM", function(applet, ...) applet:menu() end, 46, nil, "hm_myApps")
	jiveMain:addItem(item)
	pcall(function()
		local image = Surface:loadImage("applets/SiriusXM/sxm_icon.png")
		if image and item.icon then
			item.icon:setValue(image)
		end
	end)



	-- With a sign-in stored, have the relay running, so a SiriusXM channel kept as a preset or as the last station
	-- can play without the menu being opened first. It is started 3 s after the interface's own loop has begun,
	-- which is after the first redraw (a timer set here cannot fire before the loop runs): a fork of the interface
	-- before that redraw falls inside the stretch the watchdog times. The applet's own menu starts it at once when
	-- it is opened and none is listening.
	pcall(function()
		local f = io.open(ACCOUNT, "r")
		if not f then
			return
		end
		f:close()
		local first = Timer(100, function()
			-- the loop runs: now count 3 s
			local later = Timer(3000, function()
				meta.relayTimer = nil
				-- `pidof`: not a second one when the menu has started it meanwhile
				os.execute("pidof sxmrelay >/dev/null || " .. START)
			end, true)
			later:start()
			meta.relayTimer = later
		end, true)
		first:start()
		meta.relayTimer = first
	end)

	pcall(installPictures, 0)

	-- A channel to play once after this boot: the file PLAY_ONCE holds a channel id. It is removed as soon as it
	-- is read, so it acts for one boot only. The channel's name and number are taken from the relay's stored list
	-- when it is there.
	pcall(function()
		local f = io.open(PLAY_ONCE, "r")
		if not f then
			return
		end
		local id = string.match(f:read("*l") or "", "^(%S+)")
		f:close()
		os.remove(PLAY_ONCE)
		if not id then
			return
		end
		local channel = { id = id, name = id, number = 9999 }
		local list = io.open(USER_DIR .. "/channels.tsv", "r")
		if list then
			for line in list:lines() do
				local number, cid, _, name = string.match(line, "^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
				if cid == id and name and name ~= "" then
					channel.name = name
					channel.number = tonumber(number) or 9999
					break
				end
			end
			list:close()
		end
		local timer = Timer(30000, function()
			local ok, problem = pcall(function()
				appletManager:loadApplet("SiriusXM"):_play(channel)
			end)
			if not ok then
				log:warn("SiriusXM: the channel to play once was not started: ", tostring(problem))
			end
		end, true)
		timer:start()
		meta.playOnceTimer = timer
	end)

	-- Remote commands, only when the file TESTHOOK exists at boot (otherwise nothing here runs): every 2 s a
	-- command left in /tmp/sxm_cmd is taken and done.
	--   play <channel id>   plays that SiriusXM channel as the menu would
	--   stop                stops Standalone Radio's player
	--   home | np           shows the Home menu | the Now Playing screen
	--   find <text>         shows the search's result list for that text | search   shows the search entry screen
	--   cats                shows the category list; counts to /tmp/sxm_find_result
	--   screen              writes the Home table and the top window's rows to /tmp/sxm_screen
	--   account             shows the Account screen | row <n>   runs the action of row n of the window on top
	pcall(function()
		local f = io.open(TESTHOOK, "r")
		if not f then
			return
		end
		f:close()
		local timer = Timer(2000, function()
			local c = io.open("/tmp/sxm_cmd", "r")
			if not c then
				return
			end
			local line = c:read("*l") or ""
			c:close()
			os.remove("/tmp/sxm_cmd")
			local ok, problem = pcall(function()
				local id = string.match(line, "^play%s+(%S+)")
				local wanted = string.match(line, "^find%s+(.+)$")
				if wanted then
					-- the search's result list for a text, on the relay's channel list; the count goes to the log
					local applet = appletManager:loadApplet("SiriusXM")
					relayGet("/channels", function(body)
						local report
						local ok, problem = pcall(function()
							applet.channels = applet:_parseChannels(body)
							local found = applet:_matching(wanted)
							report = "'" .. wanted .. "' found " .. tostring(#found) .. " of " .. tostring(#applet.channels)
								.. (found[1] and (", first: " .. applet:_channelText(found[1])) or "")
							applet:_showFound(wanted)
						end)
						local r = io.open("/tmp/sxm_find_result", "a")
						if r then
							r:write(ok and "shown: " or "FAILED: ", tostring(ok and report or problem), "\n")
							r:close()
						end
					end)
				elseif line == "screen" then
					writeScreen("/tmp/sxm_screen")
				elseif line == "account" then
					appletManager:loadApplet("SiriusXM"):_accountMenu()
				elseif string.match(line, "^row%s+%d+$") then
					-- runs the action of row n of the first list in the window on top, as a press on it would
					local n = tonumber(string.match(line, "^row%s+(%d+)$"))
					local menus = {}
					menusIn(Framework.windowStack[1], menus, 0)
					local item = menus[1] and menus[1].items[n]
					if not item or type(item.callback) ~= "function" then
						error("no row " .. tostring(n) .. " with an action in the window on top")
					end
					item.callback(nil, item)
				elseif string.match(line, "^check%s+%d+$") then
					-- presses the checkbox of row n of the first list in the window on top, as a press
					-- on it would (Checkbox:_action toggles it and calls its closure)
					local n = tonumber(string.match(line, "^check%s+(%d+)$"))
					local menus = {}
					menusIn(Framework.windowStack[1], menus, 0)
					local item = menus[1] and menus[1].items[n]
					if not item or not item.check or type(item.check._action) ~= "function" then
						error("no row " .. tostring(n) .. " with a checkbox in the window on top")
					end
					item.check:_action()
				elseif line == "decode" then
					-- writes the decoder's own counters to /tmp/sxm_decode (proof that samples were decoded;
					-- the ALSA state runs on with a stream the decoder cannot read)
					local status = require("squeezeplay.decode"):status() or {}
					local out = io.open("/tmp/sxm_decode", "w")
					for key, value in pairs(status) do
						out:write(tostring(key), "=", tostring(value), "\n")
					end
					out:close()
				elseif line == "back" then
					-- closes the window on top, as the back key does (Window:hide sends EVENT_WINDOW_POP)
					local top = Framework.windowStack[1]
					if not top or #Framework.windowStack < 2 then
						error("no window to close above Home")
					end
					top:hide()
				elseif line == "cats" then
					-- the category list from the relay's channel list; the counts go to the result file
					local applet = appletManager:loadApplet("SiriusXM")
					relayGet("/channels", function(body)
						local report
						local ok, problem = pcall(function()
							applet.channels = applet:_parseChannels(body)
							local names, byName = applet:_categories()
							local with = 0
							for _, channel in ipairs(applet.channels) do
								if #channel.categories > 0 then
									with = with + 1
								end
							end
							report = tostring(#names) .. " categories, " .. tostring(with) .. " of "
								.. tostring(#applet.channels) .. " channels with one"
								.. (names[1] and (", first: " .. names[1] .. " (" .. tostring(#byName[names[1]]) .. ")") or "")
							applet:_showCategories()
						end)
						local r = io.open("/tmp/sxm_find_result", "a")
						if r then
							r:write(ok and "cats: " or "cats FAILED: ", tostring(ok and report or problem), "\n")
							r:close()
						end
					end)
				elseif line == "search" then
					appletManager:loadApplet("SiriusXM"):_search()
				elseif id then
					local applet = appletManager:loadApplet("SiriusXM")
					applet:_play({ id = id, name = id, number = 9999 })
				elseif line == "stop" then
					local radio = appletManager:getAppletInstance("StandaloneRadio")
					radio.streamPlayer:stop("STOPPED")
				elseif line == "home" then
					appletManager:callService("goHome")
				elseif line == "np" then
					appletManager:callService("goNowPlaying")
				end
			end)
			local r = io.open("/tmp/sxm_cmd_result", "w")
			if r then
				r:write(line, " -> ", ok and "done" or tostring(problem), "\n")
				r:close()
			end
		end)
		timer:start()
		meta.testTimer = timer
	end)
end
