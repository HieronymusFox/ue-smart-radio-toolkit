-- AirPlayDaemon.lua - starts, stops and finds the AirPlay receiver (uesr-airplay); used by the Meta at boot and by
-- the applet's Settings page, so the command lives in one place.

local os = require("os")
local string = require("string")
local tostring = tostring

module(...)

local BINARY = "/usr/share/jive/applets/AirPlay/uesr-airplay"
local LOG = "/tmp/airplay.log"
-- Run in the starting shell before the receiver: closes every descriptor the shell inherited from the player
-- except 0, 1 and 2. Otherwise a helper started while a station plays keeps a copy of that station's socket, and
-- the connection stays open after the player closes it.
local NO_INHERIT = "for f in /proc/$$/fd/*; do f=${f##*/}; case $f in 0|1|2) ;; *) eval \"exec $f>&-\" 2>/dev/null ;; esac; done; "

-- a name inside single quotes for the shell
local function quoted(text)
	return "'" .. string.gsub(tostring(text or ""), "'", "'\\''") .. "'"
end

-- true when a receiver is running
function running()
	return os.execute("pidof uesr-airplay >/dev/null 2>&1") == 0
end

-- starts one receiver with this name unless one runs; raw PCM to Standalone Radio's "pcm" decoder
function start(name)
	if not name or name == "" then name = "UE Smart Radio" end
	os.execute("pidof uesr-airplay >/dev/null 2>&1 || (" .. NO_INHERIT .. quoted(BINARY) .. " " .. quoted(name)
		.. " spcm >>" .. LOG .. " 2>&1 &)")   -- appended, so Standalone Base's memory guard can cut it
end

-- stops every running receiver, each by its pid; its state file goes too (a killed receiver leaves "playing")
function stop()
	os.execute("for p in $(pidof uesr-airplay); do kill $p; done; rm -f /tmp/airplay.state")
end

-- the same, forced, for one that has not exited after stop()
function kill()
	os.execute("for p in $(pidof uesr-airplay); do kill -9 $p; done; rm -f /tmp/airplay.state")
end
