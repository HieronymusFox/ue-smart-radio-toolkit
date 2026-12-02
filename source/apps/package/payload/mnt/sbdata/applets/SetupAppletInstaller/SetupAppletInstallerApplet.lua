
--[[
=head1 NAME

applets.SetupAppletInstaller.SetupAppletInsallerApplet

=head1 DESCRIPTION

Allows applets to be downloaded from SqueezeCenter to jive

SC responds to a query for 'jiveapplets' with a list of applets including name, version and a url for a zipfile
containing the applet.  Users may select which applets to download, they will then be downloaded and extracted
into the applet directory.

Assumptions:
- applet name returned by SC is used as the foldername for the applet
- the name of the applet returned by SC should match the files contained in the zip file, i.e. <name>Applet.lua and <name>Meta.lua

=cut
--]]

local next, pairs, type, package, string, tostring, tonumber, pcall = next, pairs, type, package, string, tostring, tonumber, pcall

local oo               = require("loop.simple")
local debug            = require("jive.utils.debug")

local os               = require("os")
local io               = require("io")
local zip              = require("zipfilter")
local ltn12            = require("ltn12")
local lfs              = require("lfs")
local sha1             = require("sha1")

local Applet           = require("jive.Applet")
local SlimServer       = require("jive.slim.SlimServer")

local System           = require("jive.System")

local RequestHttp      = require("jive.net.RequestHttp")
local SocketHttp       = require("jive.net.SocketHttp")

local Window           = require("jive.ui.Window")
local SimpleMenu       = require("jive.ui.SimpleMenu")
local Label            = require("jive.ui.Label")
local Popup            = require("jive.ui.Popup")
local Icon             = require("jive.ui.Icon")
local Textarea         = require("jive.ui.Textarea")
local Framework        = require("jive.ui.Framework")
local Task             = require("jive.ui.Task")
local Timer            = require("jive.ui.Timer")
local Checkbox         = require("jive.ui.Checkbox")

local appletManager    = appletManager
local jiveMain         = jiveMain
local jnt              = jnt

local JIVE_VERSION     = jive.JIVE_VERSION

-- used by the Extended Storage section at the end of this file
local uesrError        = error
local uesrLog          = require("jive.utils.log").logger("applet.SetupAppletInstaller")


module(..., Framework.constants)
oo.class(_M, Applet)


function appletInstallerMenu(self, menuItem, action)

	self.title = self.title or menuItem.text
	self.window = self.window or Window("text_list", self.title)
	self.auto = action and action == 'auto'

	local v1, v2, v3, v4 = string.match(JIVE_VERSION, "(%d+)%.(%d+)%.(%d+)%sr(%d+)")
	self.version = v1 .. "." .. v2 .. "." .. v3 .. "." .. v4
	log:info("requesting applets for version: ", self.version)

	-- find the applet directory
	for dir in package.path:gmatch("([^;]*)%?[^;]*;") do
		dir = dir .. "applets"
		local mode = lfs.attributes(dir, "mode")
		if mode == "directory" then
			self.appletdir = dir
			break
		end
	end

	-- query all non Squeezenetwork servers (will try SN later if no useful response from these)
	self.waitingfor = 0
	self.best = {}
	self.sn = nil
	for id, server in appletManager:callService("iterateSqueezeCenters") do
		if server:isSqueezeNetwork() then
			self.sn = server
		else
			self:sendRequest(server)
			self.waitingfor = self.waitingfor + 1
		end
	end

	-- start a timer which will fire if one or more servers does not respond
	-- needs to be long enough for async fetch of repo by the server before it responds
	self.timer = Timer(10000,
					   function()
						   menuSink(self, nil)
					   end,
					   true)
	self.timer:start()

	-- create animiation to show while we get data from the servers
	self.popup = Popup("waiting_popup")
	self.popup:addWidget(Icon("icon_connecting"))
	self.popup:addWidget(Label("text", self:string("APPLET_FETCHING")))
	self:tieAndShowWindow(self.popup)
end


function sendRequest(self, server)
	log:info("sending query to ", tostring(server))
	local opt = not self:getSettings()["_RECONLY"]
	server:userRequest(
		function(chunk, err)
			if err then
				log:debug(err)
			elseif chunk then
				self:menuSink(server, chunk.data)
			end
		end,
		nil,
		{ "jiveapplets",
		  "target:" .. System:getMachine(), 
		  "version:" .. self.version,
		  opt and "optstr:other|user" or "optstr:none",
	  }
	)
end


function menuSink(self, server, data)

	if server ~= nil then
		-- stash response if best so far (most entries)
		data.count = tonumber(data.count)
		log:info("reponse received from ", tostring(server), " with ", data.count, " entries");
		if self.best.count == nil or self.best.count < data.count then
			self.best = { server = server, count = data.count, data = data }
		end
		self.waitingfor = self.waitingfor - 1
	else
		-- timer called sink, give up waiting for more
		log:info("timeout waiting for response")
		self.waitingfor = 0
	end
		
	if self.waitingfor ~= 0 then
		return
	end

	-- if we got no entries in all responses, try squeezenetwork if not already tried
	if (self.best.count == nil or self.best.count == 0) and self.sn then
		log:info("no entries - sending query to squeezenetwork");
		sendRequest(self, self.sn)
		self.sn = nil
		self.waitingfor = 1
		self.timer:restart()
		return
	end

	-- at this point have the best response we are going to get...
	data, server = self.best.data, self.best.server
	log:info("best received from ", tostring(server), " with ", data and data.count or 0, " entries");

	-- kill the timer 
	self.timer:stop()

	if self.menu then
		self.window:removeWidget(self.menu)
	end
	self.menu = SimpleMenu("menu")
	self.menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	self.menu:setHeaderWidget(Textarea("help_text", self:string("APPLET_WARN")))
	self.window:addWidget(self.menu)

	self.toremove = {}
	self.todownload = {}
	self.inrepos = {}

	local installed = self:getSettings()

	if data and data.item_loop then

		for _,entry in pairs(data.item_loop) do

			if entry.relurl then
				local ip, port = server:getIpPort()
				entry.url = 'http://' .. ip .. ':' .. port .. entry.relurl
			end

			self.inrepos[entry.name] = 1
			
			local status
			if installed[entry.name] then
				if not appletManager:hasApplet(entry.name) then
					self.reinstall = self.reinstall or {}
					self.reinstall[entry.name] = { url = entry.url, ver = entry.version, sha = entry.sha }
					status = "REINSTALL"
				else
					status = entry.version == installed[entry.name] and "INSTALLED" or "UPDATES"
					if status == "UPDATES" then
						self.updateall = self.updateall or {}
						self.updateall[entry.name] = { url = entry.url, ver = entry.version, sha = entry.sha }
					end
				end
			end

			self.menu:addItem({
				text = entry.title .. (status and (" (" .. tostring(self:string(status)) .. ")") or ""),
				sound = "WINDOWSHOW",
				callback = function(event, menuItem)
					self.appletwindow = self:_repoEntry(menuItem, entry, status or "INSTALL")
				end,
				weight = 2
			})				  
		end

	end

	-- if called from meta at restart then reinstall or quit
	if self.auto then
		if self.reinstall then
			self.toremove = self.reinstall 
			self.todownload = self.reinstall
			self:action()
		end
		self.popup:hide()
		return
	end

	self:tieAndShowWindow(self.window)
	self.popup:hide()

	if self.reinstall then
		self.menu:addItem({
			text = self:string("REINSTALL_ALL"),
			sound = "WINDOWSHOW",
			callback = function(event, menuItem)
				self.toremove = self.reinstall 
				self.todownload = self.reinstall
				self:action()
			end,
			weight = 1
		})
	end

	if self.updateall then
		local count = 0
		for _, _ in pairs(self.updateall) do count = count + 1 end
		self.menu:addItem({
			text = tostring(self:string("UPDATE_ALL")) .. " (" .. count .. ")",
			sound = "WINDOWSHOW",
			callback = function(event, menuItem)
				self.toremove = self.updateall 
				self.todownload = self.updateall
				self:action()
			end,
			weight = 1
		})
	end

	for name, ver in pairs(installed) do
		if appletManager:hasApplet(name) and not self.inrepos[name] then
			self.menu:addItem({
				text = name,
				sound = "WINDOWSHOW",
				callback = function(event, menuItem)
					self.appletwindow = self:_nonRepoEntry(menuItem, name, ver)
				end,
				weight = 2
			})
		end
	end

	if self.menu:numItems() == 0 then
		self.menu:addItem( {
			text = self:string("NONE_FOUND"), 
			iconStyle = 'item_no_arrow',
			weight = 2
		})
	end

	self.menu:addItem({
		text = self:string("APPLET_RECONLY"),
		style = 'item_choice',
		check = Checkbox("checkbox",
			function(object, isSelected)
				self:getSettings()["_RECONLY"] = isSelected
				self:storeSettings()
				-- restart main menu so we refetch applet details with new setting
				self:appletInstallerMenu()
			end,
			self:getSettings()["_RECONLY"]
		),
		weight = 3
	})

	-- FIXME - make this happen all the time rather than an option?
	self.menu:addItem({
		text = self:string("APPLET_AUTOUP"),
		style = 'item_choice',
		check = Checkbox("checkbox",
			function(object, isSelected)
				self:getSettings()["_AUTOUP"] = isSelected
				self:storeSettings()
			end,
			self:getSettings()["_AUTOUP"]
		),
		weight = 4
	})
	  
end


function _repoEntry(self, menuItem, entry, status)
	local window = Window("text_list", menuItem.text)
	local menu = SimpleMenu("menu")
	window:addWidget(menu)

	local items = {}

	local desc = entry.desc or entry.title

	if entry.creator or entry.email then
		if entry.creator and entry.email then
			desc = desc .. "\n" .. entry.creator .. " (" .. entry.email .. ")"
		else
			desc = desc .. "\n" .. (entry.creator or entry.email)
		end
	end

	menu:setHeaderWidget(Textarea("help_text", desc))

	-- status may be INSTALL, INSTALLED, REINSTALL, UPDATES
	if status == "UPDATES" then
		items[#items+1] = {
			text  = tostring(self:string("UPDATE")) .. " : " .. entry.version,
			sound = "WINDOWSHOW",
			callback = function(event, menuItem)
						   self.toremove[entry.name] = 1
						   self.todownload[entry.name] = { url = entry.url, ver = entry.version, sha = entry.sha }
						   self:action()
					   end,
			
		}
	end
	if status == "INSTALLED" or status == "UPDATES" then
		local current = self:getSettings()[entry.name]
		items[#items+1] = {
			text  = tostring(self:string("REMOVE")) .. " : " .. current,
			sound = "WINDOWSHOW",
			callback = function(event, menuItem)
						   self.toremove[entry.name] = 1
						   self:action()
					   end,
		}
	end
	if status == "INSTALL" or status == "REINSTALL" then
		items[#items+1] = {
			text  = tostring(self:string(status)) .. " : " .. entry.version,
			sound = "WINDOWSHOW",
			callback = function(event, menuItem)
						   self.toremove[entry.name] = 1
						   self.todownload[entry.name] = { url = entry.url, ver = entry.version, sha = entry.sha }
						   self:action()
					   end,
		}
	end

	menu:setItems(items)
	self:tieAndShowWindow(window)
	return window
end


function _nonRepoEntry(self, menuItem, name, ver)
	local window = Window("text_list", menuItem.text)
	local menu = SimpleMenu("menu")
	window:addWidget(menu)

	menu:addItem({
		text = tostring(self:string("REMOVE")) .. " : " .. ver, 
		sound = "WINDOWSHOW",
		callback = function(event, menuItem)
					   self.toremove[name] = 1
					   self:action()
				   end,
	})

	self:tieAndShowWindow(window)
	return window
end


-- action changes
function action(self)
	-- generate animated downloading screen
	local icon = Icon("icon_connecting")
	self.animatelabel = Label("text", self:string("DOWNLOADING"))
	self.animatewindow = Popup("waiting_popup")
	self.animatewindow:addWidget(icon)
	self.animatewindow:addWidget(self.animatelabel)
	self.animatewindow:show()

	self.task = Task("applet download", self, function()
												  self:_remove()
												  self:_download()
												  self:_finished(label)
											  end)

	self.task:addTask()
end


-- remove applets
function _remove(self)
	for applet, _ in pairs(self.toremove) do
		local dir = self.appletdir .. "/" .. applet
		_removedir(dir)
	end
end


function _removedir(dir)
	local attr = lfs.attributes(dir)
	if attr and attr.mode == "directory" then
		for file in lfs.dir(dir) do
			if file ~= "." and file ~= ".." then
				local path = dir .. "/" .. file
				if lfs.attributes(path).mode == "directory" then
					_removedir(path)
				else
					pcall(os.remove, path)
				end
			end
		end

		log:info("removing: ", dir)
		pcall(lfs.rmdir, dir)
	else
		log:info("ignoring non directory: ", dir)
	end
end


-- download each applet in turn
function _download(self)

	for applet, appletdata in pairs(self.todownload) do
		local dir = self.appletdir .. "/" .. applet .. "/"

		log:info("downloading: ", appletdata.url, " to: ", dir, " sha1: ", appletdata.sha or "")

		if lfs.attributes(dir) == nil then
			lfs.mkdir(dir)
		end

		-- fetch each zip twice if sha present: 
		-- 1) to verify sha1
		if appletdata.sha then

			self.fetched = false
			self.fetchedsha = nil
			
			local req = RequestHttp(self:_sha1Sink(), 'GET', appletdata.url, { stream = true })
			local uri = req:getURI()

			local http = SocketHttp(jnt, uri.host, uri.port, uri.host)
			http:fetch(req)
			
			while not self.fetched do
				self.task:yield()
			end
			
			if self.fetchedsha == nil or appletdata.sha ~= self.fetchedsha then
				log:warn("sha1 missmatch expected: ", appletdata.sha, " got: ", self.fetchedsha or "nil")
				break
			else
				log:info("sha1 verified")
			end
		end

		-- 2) to extract the file
		self.fetched = false

		local sink = ltn12.sink.chain(zip.filter(), self:_zipSink(dir))

		req = RequestHttp(sink, 'GET', appletdata.url, { stream = true })
		uri = req:getURI()

		http = SocketHttp(jnt, uri.host, uri.port, uri.host)
		http:fetch(req)

		while not self.fetched do
			self.task:yield()
		end
	end
end


-- called when download / removal is complete
function _finished(self, label)
	-- save new version numbers
	for applet, _ in pairs(self.toremove) do
		self:getSettings()[applet] = nil
	end
	for applet, appletdata in pairs(self.todownload) do
		self:getSettings()[applet] = appletdata.ver
	end
	self:storeSettings()

	if lfs.attributes("/bin/busybox") ~= nil then
		self.animatelabel:setValue(self:string("RESTART_JIVE"))
		-- two second delay
		local t = Framework:getTicks()
		while (t + 2000) > Framework:getTicks() do
			Task:yield(true)
		end
		log:info("RESTARTING JIVE...")
		appletManager:callService("reboot")
	else
		self.animatewindow:hide()
		if self.appletwindow then
			self.appletwindow:hide()
		end
		self.window:removeWidget(self.menu)
		self.window:addWidget(Textarea("help_text", self:string("RESTART_APP")))
	end
end


-- sink for writing out files once they have been unziped by zipfilter
function _zipSink(self, dir)
	local fh = nil

	return function(chunk)

		if chunk == nil then
			if fh and fh ~= DIR then
				fh:close()
				fh = nil
				self.fetched = true
				return nil
			end

		elseif type(chunk) == "table" then

			if fh then
				fh:close()
				fh = nil
			end

			local filename = dir .. chunk.filename

			if string.sub(filename, -1) == "/" then
				log:info("creating directory: " .. filename)
				lfs.mkdir(filename)
				fh = 'DIR'
			else
				log:info("extracting file: " .. filename)
				fh = io.open(filename, "w")
			end

		else
			if fh == nil then
				return nil
			end

			if fh ~= 'DIR' then
				fh:write(chunk)
			end
		end

		return 1
	end
end


-- sink for calculating sha1 of downloaded file
function _sha1Sink(self)
	local sha1 = sha1:new()

	return function(chunk)
		if chunk == nil then
			self.fetched = true
			self.fetchedsha = sha1:digest()
			return nil
		end
		sha1:update(chunk)
	end
end


--[[ Extended Storage

The radio's applets live on the Extended Storage volume bound over /usr/share/jive/applets, but the stock
installer picks the first applet directory on package.path. Here the installer is pointed at the tree
actually used, its download and verification errors are reported instead of passing as success, and ZIP
members are written by a stricter extractor (Unix or older Windows separators, no unsafe paths). The stock
functions above are kept and called.
--]]

local UESR_ACTIVE = "/usr/share/jive/applets"

local function uesrRoute(self)
	local mounts = io.open("/proc/mounts", "r")
	if not mounts then return end
	local bound = false
	for line in mounts:lines() do
		local device, path, kind = line:match("^(%S+)%s+(%S+)%s+(%S+)")
		if path == UESR_ACTIVE and (kind == "sbubifs" or kind == "ubifs")
			and (device == "ubi0:sbdata" or device == "/dev/ubi0_5") then bound = true end
	end
	mounts:close()
	if bound and lfs.attributes(UESR_ACTIVE .. "/SetupAppletInstaller", "mode") == "directory" then
		if self.appletdir ~= UESR_ACTIVE then
			self._uesrOriginalDir = self.appletdir
			uesrLog:info("Applet Installer uses the active Extended Storage tree")
		end
		self.appletdir = UESR_ACTIVE
	elseif self.appletdir == UESR_ACTIVE and self._uesrOriginalDir then
		self.appletdir = self._uesrOriginalDir
	end
end

local stockMenu, stockDownload, stockRemove = appletInstallerMenu, _download, _remove
local stockSha1Sink, stockFinished = _sha1Sink, _finished

function appletInstallerMenu(self, ...)
	local result = stockMenu(self, ...)
	uesrRoute(self)   -- the stock menu chooses the first physical package.path entry
	return result
end

function _download(self, ...)
	uesrRoute(self)
	self._uesrError = nil
	self._uesrCompleted = {}
	local result = stockDownload(self, ...)
	for name in pairs(self.todownload or {}) do
		if not self._uesrCompleted[name] then
			self._uesrError = self._uesrError or ("Download or verification did not complete: " .. name)
		end
	end
	return result
end

function _remove(self, ...)
	uesrRoute(self)
	return stockRemove(self, ...)
end

function _sha1Sink(self, ...)
	local sink = stockSha1Sink(self, ...)
	return function(chunk, err)
		if err then
			self._uesrError = tostring(err)
			self.fetchedsha = nil; self.fetched = true
			return nil, err
		end
		return sink(chunk)
	end
end

function _finished(self, ...)
	if not self._uesrError then return stockFinished(self, ...) end
	local message = self._uesrError
	uesrLog:warn("Applet Installer stopped: ", message)
	if self.animatewindow then self.animatewindow:hide() end
	local window = Window("text_list", "Installation failed")
	window:addWidget(Textarea("help_text", message))
	self._uesrErrorWindow = window
	window:show()
end

-- Limits on what one applet zip may unpack, so a bad or hostile zip cannot fill the applet volume:
-- a member name over 1,024 characters, a file listed twice, more than 4,096 members (files and folders
-- both counted) or more than 64 MiB unpacked is refused the same way as a bad path.
local UESR_ZIP_NAME_MAX = 1024
local UESR_ZIP_MEMBERS_MAX = 4096
local UESR_ZIP_BYTES_MAX = 64 * 1024 * 1024

function _zipSink(self, directory)
	local handle, failed
	local members, count, total = {}, 0, 0   -- bookkeeping for the zip limits
	local reject
	local function close()
		if handle then
			local file = handle; handle = nil
			if not file:close() then reject("cannot close member") end
		end
	end
	reject = function(reason)
		failed = true
		self._uesrError = "Applet ZIP extraction failed: " .. reason
		self.fetched = true   -- wakes the stock download task even on a sink failure
		close()
		uesrError("Applet ZIP extraction failed: " .. reason)
	end
	local root = directory:gsub("/+$", "")
	local function directoryExists(path)
		local attr = lfs.symlinkattributes and lfs.symlinkattributes(path) or lfs.attributes(path)
		if attr and attr.mode ~= "directory" then reject("non-directory path component") end
		if not attr and not lfs.mkdir(path) then reject("cannot create directory") end
	end
	return function(chunk, err)
		if failed then return nil, self._uesrError end
		if err then reject(tostring(err)) end
		if chunk == nil then
			close(); self.fetched = true
			if self._uesrCompleted then
				self._uesrCompleted[root:match("/([^/]+)$")] = true
			end
			return nil
		elseif type(chunk) == "table" then
			close()
			local name = type(chunk.filename) == "string" and chunk.filename:gsub("\\", "/") or ""
			-- the name length limit joins the path checks
			if name == "" or #name > UESR_ZIP_NAME_MAX or name:find("[%z%c:]") or name:sub(1, 1) == "/"
				or name:find("//", 1, true) then
				reject("invalid member path")
			end
			-- member count limit
			count = count + 1
			if count > UESR_ZIP_MEMBERS_MAX then reject("too many members") end
			for part in name:gmatch("[^/]+") do
				if part == "." or part == ".." then reject("unsafe member path") end
			end
			directoryExists(root)
			local path = root
			local parts = {}
			for part in name:gmatch("[^/]+") do parts[#parts + 1] = part end
			for i = 1, #parts - 1 do path = path .. "/" .. parts[i]; directoryExists(path) end
			path = path .. "/" .. parts[#parts]
			if name:sub(-1) == "/" then
				directoryExists(path)
			else
				-- a file listed twice is refused
				if members[name] then reject("duplicate file member") end
				members[name] = true
				local attr = lfs.symlinkattributes and lfs.symlinkattributes(path) or lfs.attributes(path)
				if attr and attr.mode ~= "file" then reject("non-file member destination") end
				handle = io.open(path, "wb")
				if not handle then reject("cannot open member") end
			end
		elseif type(chunk) == "string" then
			-- unpacked size limit, counted before the bytes are written
			total = total + #chunk
			if total > UESR_ZIP_BYTES_MAX then reject("uncompressed archive exceeds 64 MiB") end
			if handle and not handle:write(chunk) then reject("cannot write member") end
		else
			reject("invalid ZIP chunk")
		end
		return 1
	end
end

