-- ToolkitAgentMeta.lua - lets the UE Smart Radio Toolkit start a firmware install on the radio with nobody at it: every 2 s a command the Toolkit left in /tmp is taken and done, and the radio's own updater (SetupFirmwareUpgrade) does all of the flash work, with its own progress screen
local oo = require("loop.simple")
local io = require("io")
local os = require("os")
local string = require("string")
local AppletMeta = require("jive.AppletMeta")
local Timer = require("jive.ui.Timer")
local pcall, tostring, type = pcall, tostring, type
local appletManager = appletManager

-- Both files are on the RAM disk: a command left behind is gone at the next boot, so it can never act twice.
local CMD = "/tmp/toolkit_agent.cmd"
local STATUS = "/tmp/toolkit_agent.status"
local VERSION = "1"

-- Only a file the updater would list itself: <machine>_<version>_r<revision>.bin in a folder directly under /media.
local IMAGE = "^/media/[%w_%.%-]+/baby_[^/_]+_r%d+%.bin$"

module(...)
oo.class(_M, AppletMeta)

-- one line for the Toolkit; written whole and then renamed, so it is never read half written
local function status(line)
	local f = io.open(STATUS .. ".tmp", "w")
	if f then
		f:write(line, "\n")
		f:close()
		os.rename(STATUS .. ".tmp", STATUS)
	end
end

-- why the radio must not start an install now, or nil when it may
local function refusal(path)
	if type(path) ~= "string" or not string.match(path, IMAGE) then
		return "not-an-image-path"
	end
	local f = io.open(path, "r")
	if not f then
		return "no-such-file"
	end
	f:close()
	-- running from the backup slot, the updater writes over the main slot and the radio has no way back
	local c = io.open("/proc/cmdline", "r")
	local cmdline = c and c:read("*a") or ""
	if c then
		c:close()
	end
	if string.match(cmdline, "cramfs_bak") then
		return "running-from-backup-slot"
	end
	-- the updater would stop at its "charge the battery" screen, which needs a person
	if appletManager:hasService("isBatteryLow") and appletManager:callService("isBatteryLow") then
		return "battery-low"
	end
	return nil
end

local function install(path)
	local why = refusal(path)
	if why then
		status("refused " .. why)
		return
	end
	local updater = appletManager:loadApplet("SetupFirmwareUpgrade")
	if not updater then
		status("refused no-updater")
		return
	end
	if updater.updating then
		status("refused already-updating")
		return
	end
	-- the updater's own progress lines and its failure window are followed, not replaced
	local setText, failed = updater._t_setText, updater._upgradeFailed
	local last = nil
	updater._t_setText = function(self, done, msg, count, ...)
		local line = done and "restarting" or ("installing " .. tostring(msg) .. " " .. tostring(count or ""))
		if line ~= last then
			last = line
			status(line)
		end
		return setText(self, done, msg, count, ...)
	end
	updater._upgradeFailed = function(self, ...)
		status("failed")
		self._t_setText, self._upgradeFailed = setText, failed
		return failed(self, ...)
	end
	status("started " .. path)
	updater:_upgrade("file:" .. path)
end

local function take()
	local c = io.open(CMD, "r")
	if not c then
		return
	end
	local line = c:read("*l") or ""
	c:close()
	os.remove(CMD)
	local ok, problem = pcall(function()
		if line == "ping" then
			status("pong " .. VERSION)
		elseif string.match(line, "^install ") then
			install(string.match(line, "^install%s+(%S+)%s*$"))
		else
			status("refused unknown-command")
		end
	end)
	if not ok then
		status("error " .. string.gsub(tostring(problem), "%s+", " "))
	end
end

function jiveVersion(self)
	return 1, 1
end

function defaultSettings(self)
	return {}
end

-- Nothing runs at registration but one timer: a file test every 2 s on the RAM disk, after the interface's loop has
-- begun (a timer cannot fire before it), so the boot's watchdog margin is not spent.
function registerApplet(meta)
	pcall(function()
		local timer = Timer(2000, function()
			pcall(take)
		end)
		timer:start()
		meta.agentTimer = timer
	end)
end
