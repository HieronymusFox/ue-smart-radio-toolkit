-- SiriusXMApplet.lua - SiriusXM on the radio: sign-in entered with the wheel and kept on the radio, the relay started here, a channel menu, playback through Standalone Radio's player
--
-- The relay (sxmrelay, in this applet's folder) signs in to SiriusXM and turns a channel into plain AAC on
-- 127.0.0.1:17890. This applet:
--   - asks for the sign-in with the same kind of screen the stock Wi-Fi setup uses for a network key
--     (SetupNetworkingApplet.lua, _enterPSK), and keeps it in a file only root can read;
--   - starts the relay when none is running, and asks it to sign in;
--   - shows the channels and hands the chosen one's loopback address to Standalone Radio as a station.

local pairs, ipairs, tonumber, tostring, type, pcall = pairs, ipairs, tonumber, tostring, type, pcall

local oo = require("loop.simple")
local io = require("io")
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

-- The log takes info lines only from a category of its own ("applet." categories pass warnings only), so the
-- category changes while the test hook's flag file exists, and otherwise the log stays quiet.
local function hookOn()
	local f = io.open("/etc/squeezeplay/userpath/SiriusXM/testhook", "r")
	if f then
		f:close()
		return true
	end
	return false
end
local log = require("jive.utils.log").logger(hookOn() and "SiriusXM" or "applet.SiriusXM")
-- The category alone does not bring the info lines: a logger carries its own level (jive/utils/log.lua,
-- setLevel), set to info here while the hook is on.
if hookOn() then
	pcall(function()
		log:setLevel("info")
	end)
end

local appletManager = appletManager
local jnt = jnt

local RELAY_HOST = "127.0.0.1"
local RELAY_PORT = 17890
local FIRST_PICTURE_AFTER = 12 -- seconds a channel plays before its first album picture is asked for

-- the same places SiriusXMMeta.lua uses
local APPLET_DIR = "/usr/share/jive/applets/SiriusXM"
local USER_DIR = "/etc/squeezeplay/userpath/SiriusXM"
local ACCOUNT = USER_DIR .. "/account"
-- Run in the starting shell before the relay: closes every descriptor the shell inherited from the player
-- except 0, 1 and 2, so a helper started while a station plays does not keep that station's socket open after
-- the player closes it.
local NO_INHERIT = "for f in /proc/$$/fd/*; do f=${f##*/}; case $f in 0|1|2) ;; *) eval \"exec $f>&-\" 2>/dev/null ;; esac; done; "
local START = "(mkdir -p '" .. USER_DIR .. "'; " .. NO_INHERIT .. "'" .. APPLET_DIR .. "/sxmrelay' --serve"
	.. " --ca '/usr/share/jive/applets/StandaloneBase/cacert.pem'"
	.. " --state '" .. USER_DIR .. "' --account '" .. ACCOUNT .. "' --bitrate 64"
	.. " >> /tmp/sxmrelay.log 2>&1 &)"

module(..., Framework.constants)
oo.class(_M, Applet)


------------------------------------------------------------------------------- small helpers

-- a short message that goes away by itself
function _message(self, token, duration)
	local text = self:string(token)
	local popup = Popup("popup", text)
	popup:addWidget(Label("text", text))
	popup:show()
	local timer = Timer(duration or 3500, function()
		popup:hide()
	end, true)
	timer:start()
end


function _later(self, milliseconds, action)
	local timer = Timer(milliseconds, action, true)
	timer:start()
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
		self.waiting:hide()
		self.waiting = nil
	end
end


-- one GET to the relay; the callback gets (body, nil) or (nil, error), once
function _get(self, path, callback)
	local done = false
	local request = RequestHttp(function(chunk, err)
		if done then
			return
		end
		if err then
			done = true
			callback(nil, err)
		elseif chunk then
			done = true
			callback(chunk, nil)
		end
	end, 'GET', path)
	local http = SocketHttp(jnt, RELAY_HOST, RELAY_PORT, "siriusxm")
	http:fetch(request)
end


-- "name=value" lines into a table
function _fields(self, body)
	local fields = {}
	for name, value in string.gmatch(body or "", "([%w_]+)=([^\r\n]*)") do
		fields[name] = value
	end
	return fields
end


------------------------------------------------------------------------------- the stored sign-in

-- the stored username, or nil when no complete sign-in is stored
function _storedUser(self)
	local f = io.open(ACCOUNT, "r")
	if not f then
		return nil
	end
	local user = f:read("*l")
	local pass = f:read("*l")
	f:close()
	if user and user ~= "" and pass and pass ~= "" then
		return user
	end
	return nil
end


-- the file is made empty with owner-only rights first, then written
function _saveAccount(self, user, pass)
	os.execute("mkdir -p '" .. USER_DIR .. "' && chmod 700 '" .. USER_DIR .. "' && umask 077 && : > '" .. ACCOUNT
		.. "' && chmod 600 '" .. ACCOUNT .. "'")
	local f = io.open(ACCOUNT, "w")
	if not f then
		return false
	end
	f:write(user, "\n", pass, "\n")
	f:close()
	return true
end


function _startRelay(self)
	log:info("SiriusXM: starting the relay")
	os.execute(START)
end


------------------------------------------------------------------------------- sign-in screens (after the stock Wi-Fi key entry)

function _entryWindow(self, titleToken, initial, minimum, charsToken, keyboard, onDone)
	local window = Window("input", self:string(titleToken), 'setuptitle')
	window:setAllowScreensaver(false)

	local value = Textinput.textValue(initial or "", minimum, 100)
	local textinput = Textinput("textinput", value,
		function(widget, entered)
			entered = tostring(entered)
			if #entered < minimum then
				return false
			end
			widget:playSound("WINDOWSHOW")
			onDone(entered)
			return true
		end,
		self:string(charsToken)
	)
	local backspace = Keyboard.backspace()
	local group = Group('keyboard_textinput', { textinput = textinput, backspace = backspace })

	window:addWidget(group)
	window:addWidget(Keyboard('keyboard', keyboard, textinput))
	window:focusWidget(group)

	self:tieAndShowWindow(window)
	return window
end


function _enterUser(self)
	self.userWindow = self:_entryWindow("SIRIUSXM_USERNAME", self:_storedUser(), 3, "SIRIUSXM_CHARS_USER", 'email',
		function(entered)
			self.newUser = entered
			self:_enterPassword()
		end)
end


function _enterPassword(self)
	self.passWindow = self:_entryWindow("SIRIUSXM_PASSWORD", "", 1, "SIRIUSXM_CHARS_PASS", 'qwerty',
		function(entered)
			local user = self.newUser
			self.newUser = nil
			-- the entry screens are closed a moment later, once this handler has returned
			self:_later(200, function()
				self:_closeEntry()
				if not user or not self:_saveAccount(user, entered) then
					self:_message("SIRIUSXM_SAVE_FAILED", 5000)
					return
				end
				log:info("SiriusXM: sign-in stored")
				self:_restartAndOpen()
			end)
		end)
end


function _closeEntry(self)
	if self.passWindow then
		self.passWindow:hide()
		self.passWindow = nil
	end
	if self.userWindow then
		self.userWindow:hide()
		self.userWindow = nil
	end
end


-- a relay that is running holds the old sign-in: stop it, start it again on the stored one, then open
function _restartAndOpen(self)
	self:_showWaiting("SIRIUSXM_SIGNING_IN")
	self:_get("/quit", function()
		self:_later(1500, function()
			self:_startRelay()
			self:_later(3000, function()
				self:_open(true)
			end)
		end)
	end)
end


------------------------------------------------------------------------------- opening: relay up, signed in, channels

function _open(self, alreadyStarted)
	self:_showWaiting(alreadyStarted and "SIRIUSXM_SIGNING_IN" or "SIRIUSXM_LOADING")
	local attempts = 0
	local started = alreadyStarted and true or false
	local step

	local function askAgain(token)
		self:_hideWaiting()
		if token then
			self:_message(token, 4500)
		end
		self:_enterUser()
	end

	step = function()
		attempts = attempts + 1
		self:_get("/status", function(body, err)
			if err or not body then
				-- nothing is listening: start the relay once, then keep looking for it
				if not started then
					started = true
					self:_startRelay()
				end
				if attempts > 30 then
					log:warn("SiriusXM: the relay did not come up: ", tostring(err))
					self:_hideWaiting()
					self:_message("SIRIUSXM_NO_RELAY", 5000)
					return
				end
				self:_later(1500, step)
				return
			end
			local status = self:_fields(body)
			if status.signed_in == "1" then
				self:_loadChannels()
			elseif status.account == "refused" then
				askAgain("SIRIUSXM_REFUSED")
			elseif status.account == "none" then
				askAgain(nil)
			else
				-- not tried yet, or the service could not be reached: have it try now; the answer comes when it is done
				self:_get("/signin", function(answer, signinErr)
					local account = answer and string.match(answer, "account=(%w+)") or nil
					if account == "ok" then
						self:_loadChannels()
					elseif account == "refused" then
						askAgain("SIRIUSXM_REFUSED")
					elseif account == "none" then
						askAgain(nil)
					else
						log:warn("SiriusXM: sign-in not possible now: ", tostring(signinErr or answer))
						self:_hideWaiting()
						self:_message("SIRIUSXM_UNREACHABLE", 5000)
					end
				end)
			end
		end)
	end
	step()
end


-- the relay's list: one channel per line, "number<TAB>id<TAB>guid<TAB>name<TAB>categories" (the category names
-- with | between them; may be empty or missing); lines starting with # are notes
function _parseChannels(self, body)
	local channels = {}
	for line in string.gmatch(body or "", "[^\r\n]+") do
		if string.sub(line, 1, 1) ~= "#" then
			local number, id, guid, name, rest = string.match(line, "^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)(.*)$")
			if id and id ~= "" and name and name ~= "" then
				local categories = {}
				for category in string.gmatch(string.sub(rest or "", 2), "[^|\t]+") do
					table.insert(categories, category)
				end
				table.insert(channels, { number = tonumber(number) or 9999, id = id, name = name, categories = categories })
			end
		end
	end
	table.sort(channels, function(a, b)
		if a.number ~= b.number then
			return a.number < b.number
		end
		return a.name < b.name
	end)
	return channels
end


function _loadChannels(self)
	self:_get("/channels", function(body, err)
		self:_hideWaiting()
		if err or not body then
			log:warn("SiriusXM: no channel list: ", tostring(err))
			self:_message("SIRIUSXM_NO_CHANNELS", 5000)
			return
		end
		local channels = self:_parseChannels(body)
		if #channels == 0 then
			log:warn("SiriusXM: the relay's list had no channels")
			self:_message("SIRIUSXM_NO_CHANNELS", 5000)
			return
		end
		log:info("SiriusXM: ", tostring(#channels), " channels")
		self:_showChannels(channels)
	end)
end


------------------------------------------------------------------------------- menus and playing

-- only the characters a channel id is expected to have go into the address unchanged
function _escape(self, text)
	return (string.gsub(tostring(text), "[^%w%-%._~]", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end


function _play(self, channel)
	local radio = appletManager:loadApplet("StandaloneRadio")
	if not radio or type(radio._playStation) ~= "function" then
		log:warn("SiriusXM: Standalone Radio's player was not found")
		self:_message("SIRIUSXM_NO_PLAYER")
		return
	end
	if type(radio._ensureComponents) == "function" and not radio:_ensureComponents() then
		log:warn("SiriusXM: Standalone Radio's player could not be prepared")
		self:_message("SIRIUSXM_NO_PLAYER")
		return
	end
	-- album pictures are arranged once, at boot, by SiriusXMMeta.lua (installPictures)
	local label = channel.name
	if channel.number < 9999 then
		label = tostring(channel.number) .. "  " .. channel.name
	end
	local station = {
		id = "siriusxm-" .. channel.id,
		stationuuid = "siriusxm-" .. channel.id,
		name = "SiriusXM " .. label,
		url = "http://" .. RELAY_HOST .. ":" .. tostring(RELAY_PORT) .. "/stream/" .. self:_escape(channel.id) .. ".aac",
		codec = "aac",
		source = "siriusxm",
		-- the station's own picture: the channel's current show, from the relay (shown until a title brings its own)
		favicon = "http://" .. RELAY_HOST .. ":" .. tostring(RELAY_PORT) .. "/art/show/" .. self:_escape(channel.id) .. ".jpg",
		tags = "SiriusXM",
	}
	log:info("SiriusXM: playing ", station.name)
	self.playStarted = os.time()
	local ok, err = pcall(function()
		radio:_playStation(station)
	end)
	if not ok then
		log:warn("SiriusXM: play failed: ", tostring(err))
		self:_message("SIRIUSXM_NO_PLAYER")
	end
end


function _accountMenu(self)
	local window = Window("text_list", self:string("SIRIUSXM_ACCOUNT"))
	local menu = SimpleMenu("menu")
	local user = self:_storedUser()
	if user then
		menu:addItem({
			text = self:string("SIRIUSXM_SIGNED_IN_AS", user),
			callback = function()
			end,
		})
	end
	menu:addItem({
		text = self:string("SIRIUSXM_SIGN_IN_AGAIN"),
		sound = "WINDOWSHOW",
		callback = function()
			window:hide()
			if self.channelWindow then
				self.channelWindow:hide()
				self.channelWindow = nil
			end
			self:_enterUser()
		end,
	})
	menu:addItem({
		text = self:string("SIRIUSXM_SIGN_OUT"),
		sound = "WINDOWSHOW",
		callback = function()
			os.remove(ACCOUNT)
			log:info("SiriusXM: sign-in removed")
			self:_get("/quit", function()
			end)
			window:hide()
			if self.channelWindow then
				self.channelWindow:hide()
				self.channelWindow = nil
			end
			self:_message("SIRIUSXM_SIGNED_OUT", 4500)
		end,
	})
	-- the product's number, as the running relay gives it; the line is added when the answer arrives
	self:_get("/status", function(body)
		local version = string.match(body or "", "version=([^\r\n]+)")
		local built = string.match(body or "", "built=([^\r\n]+)")
		if version then
			-- The Info line opens a small screen: the applet's name and version, the build's date (none from an older
			-- relay), and the copyright line. Those rows have no ">" at their end (item_no_arrow); \194\169 is the
			-- copyright sign.
			menu:addItem({
				text = self:string("SIRIUSXM_INFO"),
				sound = "WINDOWSHOW",
				callback = function()
					local about = Window("text_list", self:string("SIRIUSXM_INFO"))
					local lines = SimpleMenu("menu")
					lines:addItem({
						-- self:string gives the radio's own text object, not a Lua string: it must be made one before it is joined
						text = tostring(self:string("SIRIUSXM")) .. " " .. version,
						style = 'item_no_arrow',
						callback = function()
						end,
					})
					-- the build's date on its own line; left out when an older relay gives none
					if built then
						lines:addItem({
							text = built,
							style = 'item_no_arrow',
							callback = function()
							end,
						})
					end
					lines:addItem({
						text = "\194\169 2026 Hieronymus Fox",
						style = 'item_no_arrow',
						callback = function()
						end,
					})
					about:addWidget(lines)
					self:tieAndShowWindow(about)
				end,
			})
		end
	end)
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


------------------------------------------------------------------------------- favorites (kept in the applet's settings)

function _favorites(self)
	local settings = self:getSettings()
	if type(settings.favorites) ~= "table" then
		settings.favorites = {}
	end
	return settings.favorites
end


function _isFavorite(self, channel)
	return self:_favorites()[channel.id] == true
end


function _setFavorite(self, channel, on)
	local favorites = self:_favorites()
	if on then
		favorites[channel.id] = true
	else
		favorites[channel.id] = nil
	end
	self:storeSettings()
	self:_message(on and "SIRIUSXM_ADDED" or "SIRIUSXM_REMOVED", 1800)
end


function _channelText(self, channel)
	if channel.number < 9999 then
		return tostring(channel.number) .. "  " .. channel.name
	end
	return channel.name
end


-- what the + button offers on a channel: play it, or put it in or take it out of the favorites
function _channelActions(self, channel, onChanged)
	local window = Window("text_list", self:_channelText(channel))
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("SIRIUSXM_PLAY"),
		sound = "WINDOWSHOW",
		callback = function()
			window:hide()
			self:_play(channel)
		end,
	})
	local favorite = self:_isFavorite(channel)
	menu:addItem({
		text = self:string(favorite and "SIRIUSXM_REMOVE_FAVORITE" or "SIRIUSXM_ADD_FAVORITE"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_setFavorite(channel, not favorite)
			window:hide()
			if onChanged then
				onChanged()
			end
		end,
	})
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


-- one channel as a menu item: select plays it, the + button opens its actions
function _channelItem(self, channel, onChanged)
	return {
		text = self:_channelText(channel),
		sound = "WINDOWSHOW",
		callback = function()
			self:_play(channel)
		end,
		cmCallback = function()
			self:_channelActions(channel, onChanged)
			return EVENT_CONSUME
		end,
	}
end


function _showFavorites(self)
	local window = Window("text_list", self:string("SIRIUSXM_FAVORITES"))
	local menu = SimpleMenu("menu")
	local count = 0
	for _, channel in ipairs(self.channels or {}) do
		if self:_isFavorite(channel) then
			count = count + 1
			-- after a change made from this list, it is closed and shown again
			menu:addItem(self:_channelItem(channel, function()
				window:hide()
				self:_showFavorites()
			end))
		end
	end
	if count == 0 then
		menu:addItem({
			text = self:string("SIRIUSXM_NO_FAVORITES"),
			callback = function()
			end,
		})
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


------------------------------------------------------------------------------- search (in the channel list already loaded)

-- the channels whose name holds the text, letters compared without regard to case, or whose number begins with it
function _matching(self, text)
	local found = {}
	local wanted = string.lower(text)
	for _, channel in ipairs(self.channels or {}) do
		if string.find(string.lower(channel.name), wanted, 1, true)
			or (channel.number < 9999 and string.sub(tostring(channel.number), 1, #text) == text) then
			table.insert(found, channel)
		end
	end
	return found
end


function _showFound(self, text)
	local window = Window("text_list", self:string("SIRIUSXM_SEARCH_FOR", text))
	local menu = SimpleMenu("menu")
	local found = self:_matching(text)
	for _, channel in ipairs(found) do
		menu:addItem(self:_channelItem(channel, nil))
	end
	if #found == 0 then
		menu:addItem({
			text = self:string("SIRIUSXM_NOTHING_FOUND"),
			callback = function()
			end,
		})
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


function _search(self)
	local entry
	entry = self:_entryWindow("SIRIUSXM_SEARCH", self.lastSearch or "", 1, "SIRIUSXM_CHARS_SEARCH", 'qwerty',
		function(entered)
			-- the entry screen is closed a moment later, once this handler has returned
			self:_later(200, function()
				entry:hide()
				local text = string.gsub(entered, "^%s*(.-)%s*$", "%1")
				if text == "" then
					return
				end
				self.lastSearch = text
				self:_showFound(text)
			end)
		end)
end


------------------------------------------------------------------------------- categories (from the channel list)

-- the category names of the loaded channels in alphabetical order, and for each name its channels in list order
function _categories(self)
	local names, byName = {}, {}
	for _, channel in ipairs(self.channels or {}) do
		for _, category in ipairs(channel.categories or {}) do
			if not byName[category] then
				byName[category] = {}
				table.insert(names, category)
			end
			table.insert(byName[category], channel)
		end
	end
	table.sort(names, function(a, b)
		local la, lb = string.lower(a), string.lower(b)
		if la ~= lb then
			return la < lb
		end
		return a < b
	end)
	return names, byName
end


function _showCategory(self, name, channels)
	local window = Window("text_list", name)
	local menu = SimpleMenu("menu")
	for _, channel in ipairs(channels) do
		menu:addItem(self:_channelItem(channel, nil))
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


function _showCategories(self)
	local window = Window("text_list", self:string("SIRIUSXM_CATEGORIES"))
	local menu = SimpleMenu("menu")
	local names, byName = self:_categories()
	for _, name in ipairs(names) do
		local channels = byName[name]
		menu:addItem({
			text = name .. "  (" .. tostring(#channels) .. ")",
			sound = "WINDOWSHOW",
			callback = function()
				self:_showCategory(name, channels)
			end,
		})
	end
	window:addWidget(menu)
	self:tieAndShowWindow(window)
end


-- A row's picture from this applet's folder (nil when the file cannot be read: the row then shows without one)
local function _rowPicture(name)
	local icon
	pcall(function()
		local image = Surface:loadImage("applets/SiriusXM/" .. name)
		if image then
			icon = Icon("icon")
			icon:setValue(image)
		end
	end)
	return icon
end


function _showChannels(self, channels)
	self.channels = channels
	-- "icon_list": the skin's list that draws a picture at the left of a row (its "text_list" draws none). The
	-- channels themselves sit behind the first row, "Channels", in a plain list.
	local window = Window("icon_list", self:string("SIRIUSXM"))
	local menu = SimpleMenu("menu")
	menu:addItem({
		text = self:string("SIRIUSXM_CHANNELS"),
		icon = _rowPicture("channels_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_showCategory(tostring(self:string("SIRIUSXM_CHANNELS")), self.channels or channels)
		end,
	})
	menu:addItem({
		text = self:string("SIRIUSXM_FAVORITES"),
		icon = _rowPicture("mystations_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_showFavorites()
		end,
	})
	-- shown only when the list names categories (a list from an older relay has none)
	if #(self:_categories()) > 0 then
		menu:addItem({
			text = self:string("SIRIUSXM_CATEGORIES"),
			icon = _rowPicture("categories_icon.png"),
			sound = "WINDOWSHOW",
			callback = function()
				self:_showCategories()
			end,
		})
	end
	menu:addItem({
		text = self:string("SIRIUSXM_SEARCH"),
		icon = _rowPicture("search_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_search()
		end,
	})
	menu:addItem({
		text = self:string("SIRIUSXM_ACCOUNT"),
		icon = _rowPicture("settings_icon.png"),
		sound = "WINDOWSHOW",
		callback = function()
			self:_accountMenu()
		end,
	})
	window:addWidget(menu)
	self.channelWindow = window
	self:tieAndShowWindow(window)
	return window
end


function menu(self)
	if self:_storedUser() then
		self:_open(false)
	else
		self:_enterUser()
	end
end
