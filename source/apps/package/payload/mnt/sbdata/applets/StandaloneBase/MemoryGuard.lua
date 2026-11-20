-- MemoryGuard.lua - keeps the RAM-backed logs small and tells the kernel which process to sacrifice first when memory runs out
-- Called from StandaloneBaseApplet.lua, supervise, every 15 s; does its work once a minute.
--
-- Logs: /tmp is ramfs on this radio (etc/init.d/rcS), so a log in it holds RAM until a reboot. The helpers' logs and
-- the test hooks' marks have no limit of their own (only sxmrelay caps its own). A file past CAP is cut to its last
-- KEEP bytes; every writer opens these files to append, so it goes on at the new end.
--
-- Out-of-memory order: the kernel (2.6.26) kills the process with the most "badness"; the player (jive) is the
-- largest, and its death reboots the radio through the watchdog. Its oom_adj is set to PLAYER_ADJ (badness divided
-- by 2^10), and each helper's to HELPER_ADJ (doubled per step), so a helper is killed first: Standalone Base restarts
-- its own services, the applets start theirs again.
-- The helpers are started by the player and would inherit its value, so they are set by name each minute.

local io, ipairs, pairs, pcall, tonumber, tostring, string = io, ipairs, pairs, pcall, tonumber, tostring, string
local okLfs, lfs = pcall(require, "lfs")

module(...)

local CAP = 200 * 1024
local KEEP = 32 * 1024
local EVERY = 4                      -- supervise ticks (15 s each): once a minute
local PLAYER_ADJ = "-10"
local HELPER_ADJ = "5"

local LOGS = {
	"/tmp/pdrelay.log", "/tmp/lorelay.log", "/tmp/sxmrelay.log", "/tmp/airplay.log",
	"/tmp/pd_result", "/tmp/lo_result", "/tmp/ih_result", "/tmp/sxm_cmd_result", "/tmp/sxm_find_result",
}

local HELPERS = {
	sbbase = true, sbwebserver = true, sbproxy = true, svgpngrenderer = true,
	sxmrelay = true, lorelay = true, pdrelay = true, ["uesr-airplay"] = true,
}

local ticks = 0
local playerSet = false

local function readAll(path)
	local f = io.open(path, "r")
	if not f then return nil end
	local s = f:read("*a")
	f:close()
	return s
end

local function writeAll(path, text)
	local f = io.open(path, "w")
	if not f then return false end
	f:write(text)
	f:close()
	return true
end

local function trimLogs(log)
	for _, path in ipairs(LOGS) do
		local f = io.open(path, "r")
		if f then
			local size = f:seek("end")
			local tail
			if size and size > CAP then
				f:seek("set", size - KEEP)
				tail = f:read("*a")
			end
			f:close()
			if tail then
				-- start at a whole line
				local cut = string.find(tail, "\n", 1, true)
				if cut then tail = string.sub(tail, cut + 1) end
				writeAll(path, tail)
				if log then log:warn("StandaloneBase: memory guard cut ", path, " from ", tostring(size), " bytes") end
			end
		end
	end
end

local function setAdj(pid, value)
	local path = "/proc/" .. pid .. "/oom_adj"
	local now = readAll(path)
	if now and tonumber(now) ~= tonumber(value) then
		writeAll(path, value)
	end
end

local function orderProcesses(log)
	if not playerSet then
		-- this code runs inside the player
		local now = readAll("/proc/self/oom_adj")
		if now then
			writeAll("/proc/self/oom_adj", PLAYER_ADJ)
			playerSet = true
			if log then log:warn("StandaloneBase: memory guard: the player is the last to be killed (oom_adj ", PLAYER_ADJ, ")") end
		end
	end
	if not okLfs or not lfs then return end
	for name in lfs.dir("/proc") do
		if string.find(name, "^%d+$") then
			local stat = readAll("/proc/" .. name .. "/stat")
			local comm = stat and string.match(stat, "^%d+ %(([^)]*)%)")
			if comm and HELPERS[comm] then
				setAdj(name, HELPER_ADJ)
			end
		end
	end
end

-- one call per supervise tick
function tick(log)
	ticks = ticks + 1
	if ticks % EVERY ~= 1 then return end
	pcall(trimLogs, log)
	pcall(orderProcesses, log)
end
