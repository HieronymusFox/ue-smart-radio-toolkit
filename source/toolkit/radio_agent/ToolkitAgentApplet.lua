-- ToolkitAgentApplet.lua - the ToolkitAgent applet has no menu and no window: all of its work is in ToolkitAgentMeta.lua; this file is here because the radio's applet manager expects one
local oo = require("loop.simple")
local Applet = require("jive.Applet")

module(...)
oo.class(_M, Applet)
