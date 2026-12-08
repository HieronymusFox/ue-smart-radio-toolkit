local oo = require("loop.simple")
local AppletMeta = require("jive.AppletMeta")
local appletManager = appletManager
local jiveMain = jiveMain
local require, pcall, io = require, pcall, io
local log = require("jive.utils.log").logger("StandaloneBase")
module(...)
oo.class(_M, AppletMeta)

-- the font filter (DisplayFilter.lua) is called by the firmware's Label.lua and Textarea.lua, not installed
-- from here; off with the file show-all-characters in the settings folder

function jiveVersion(meta) return 1, 1 end
function defaultSettings(meta) return { enabled = true, customFirmwareUpdates = false } end
function registerApplet(meta)
    meta:registerService("getStandaloneStorageInfo")
    meta:registerService("getStandaloneStorageCompatibility")
    meta:registerService("getStandaloneImageURL")
    meta:registerService("getStandaloneArtworkURL")
    local applet = appletManager:loadApplet("StandaloneBase")
    -- under Settings, not on Home, with this radio's picture; the stock icon stays if the file cannot be loaded
    local item = meta:menuItem("standaloneBase", "settings", "STANDALONE_BASE",
        function() applet:menu() end, 90)
    jiveMain:addItem(item)
    pcall(function()
        local image = require("jive.ui.Surface"):loadImage("applets/SiriusXM/base_icon.png")
        if image and item.icon then item.icon:setValue(image) end
    end)
end

return _M
