local oo = require("loop.simple")
local Applet = require("jive.Applet")
local Framework = require("jive.ui.Framework")
local SimpleMenu = require("jive.ui.SimpleMenu")
local Textarea = require("jive.ui.Textarea")
local Window = require("jive.ui.Window")
local Timer = require("jive.ui.Timer")
local SlimServer = require("jive.slim.SlimServer")
local Player = require("jive.slim.Player")
local migrationLog = require("jive.utils.log").logger("StandaloneBase")
local Platform = require("applets.StandaloneBase.Platform")
local platform = Platform.detect()
local StorageManager = require("applets.StandaloneBase.StorageManager")
local ExtendedStorageState = require("applets.StandaloneBase.ExtendedStorageState")
local TimeSync = require("applets.StandaloneBase.TimeSync")
local RemoteBridge = require("applets.StandaloneBase.RemoteBridge")
local ServerMigration = require("applets.StandaloneBase.ServerMigration")
local NetworkAddress = require("applets.StandaloneBase.NetworkAddress")
local ImageRender = require("applets.StandaloneBase.ImageRender")
local Artwork = require("applets.StandaloneBase.Artwork")
local HttpTrace = require("applets.StandaloneBase.HttpTrace")
local FirmwareUpdates = require("applets.StandaloneBase.FirmwareUpdates")
local AlarmPlayback = require("applets.StandaloneBase.AlarmPlayback")
local MemoryGuard = require("applets.StandaloneBase.MemoryGuard")
local io, os, tonumber, tostring = io, os, tonumber, tostring
local ipairs, pairs, math, pcall, string, table = ipairs, pairs, math, pcall, string, table
local appletManager = appletManager
local jnt = jnt
module(..., Framework.constants)
oo.class(_M, Applet)

local ROOT = "/usr/share/jive/applets/StandaloneBase"
local RUN = "/tmp/standalonebase"
local CONFIG = "/mnt/storage/standalonebase/config.json"
local SERVICES = {
    -- certificates are checked against the CA list the author ships
    { name="HTTPS Proxy", exe="sbproxy", env="SB_PROXY_VERIFY=1 ",
      args="--listen 127.0.0.1:8765 --ca-bundle /usr/share/jive/applets/StandaloneBase/cacert.pem" },
    { name="Bootstrap service", exe="sbbase", args="--config "..CONFIG },
    -- the author's applet catalog sync is off: it would fetch the catalog from
    -- GitHub 10 s after start and every 6 hours and rewrite the radio's copy.
    { name="Webserver", exe="sbwebserver", args="--web-root "..ROOT.." --config-dir /mnt/storage/standalonebase",
      env="export SB_CATALOG_SYNC_DISABLED=1; " },
}
local VERSION = "0.7.0-custom (build 0.1.37)"
local started = false
local checkedInitialPlayerSelection = false

function getStandaloneImageURL(self, url, width, height, mime)
    return ImageRender.artworkUrl(url, width, height, mime)
end

function getStandaloneArtworkURL(self, url, width, height)
    return Artwork.route(url, width, height)
end

local storage = StorageManager:new(ROOT)
local SETTINGS_DIR = "/etc/squeezeplay/userpath/settings"
local SERVER_SETTINGS = {
    "ChooseMusicSource.lua",
    "Playback.lua",
    "SlimDiscovery.lua",
}
local ARTWORK_PATCH = ROOT.."/patch-squeezeplay-artwork.sh"

-- the patch script runs only when a firmware file still needs it: one that
-- holds the legacy imageproxy address and not the marker the script writes.
local ARTWORK_TARGETS = {
    "/usr/share/jive/jive/slim/SlimServer.lua",
    "/usr/share/jive/applets/ImageViewer/ImageSourceServer.lua",
}
local function artworkPatchNeeded()
    for _,path in ipairs(ARTWORK_TARGETS) do
        local f=io.open(path,"r")
        if f then
            local text=f:read("*a") or ""; f:close()
            if not text:find("StandaloneBase artwork routing v2",1,true)
                and text:find("/public/imageproxy",1,true) then return true end
        end
    end
    return false
end
local function patchArtworkRouting()
    -- On an Applet Installer reboot this prepares the active firmware file for
    -- the next SqueezePlay process. Package deployment runs the same helper
    -- before restarting SqueezePlay, so the change takes effect immediately.
    if not artworkPatchNeeded() then return true end
    os.execute("chmod 755 "..ARTWORK_PATCH.." >/dev/null 2>&1")
    return os.execute(ARTWORK_PATCH.." >>"..RUN.."/artwork-patch.log 2>&1") == 0
end

-- mysqueezebox.com has been retired, but older SqueezePlay builds can retain
-- its SlimServer object and continuously retry its Comet connection.  Besides
-- wasting resources, those retries make the Radio show a misleading
-- "Connecting to Standalone Base" overlay while the loopback server is fine.
-- Disconnect only the retired cloud object; never touch the local LMS object.
local function suppressRetiredCloudServer()
    for _,server in SlimServer:iterate() do
        local ok,name=pcall(function() return server:getName() end)
        if ok and name == "mysqueezebox.com" then
            -- connect() and reconnect() of this one object do nothing in the firmware's own
            -- jive/slim/SlimServer.lua, so a disconnect keeps it down
            pcall(function() server:disconnect() end)
        end
    end
end

local function redirectBootstrapServer()
    for _,name in ipairs(SERVER_SETTINGS) do
        local path=SETTINGS_DIR.."/"..name
        local f=io.open(path,"r")
        if f then
            local original=f:read("*a"); f:close()
            local updated,changed=ServerMigration.migrateSettingsText(name,original)
            if changed then
                local backup=path..".pre-standalonebase"
                local b=io.open(backup,"r")
                if b then b:close() else
                    b=io.open(backup,"w")
                    if b then b:write(original); b:close() end
                end
                local tmp=path..".standalonebase.tmp"
                local out=io.open(tmp,"w")
                if out then
                    out:write(updated); out:close()
                    os.rename(tmp,path)
                end
            end
        end
    end
end

local function redirectLiveBootstrapServer()
    local ok,choose=pcall(function() return appletManager:loadApplet("ChooseMusicSource") end)
    local chooseSettings=ok and choose and choose:getSettings() or nil
    local okDiscovery,discovery=pcall(function() return appletManager:loadApplet("SlimDiscovery") end)
    local discoverySettings=okDiscovery and discovery and discovery:getSettings() or nil
    local changedChoose,changedDiscovery=ServerMigration.migrateLiveSettings(chooseSettings,discoverySettings)
    if changedChoose then
        pcall(function()
            appletManager:callService("setPollList",chooseSettings.poll)
            choose:storeSettings()
        end)
    end
    if changedDiscovery then pcall(function() discovery:storeSettings() end) end
    return changedChoose or changedDiscovery
end

local function connectToLocalServer()
    local localServer
    for _,server in SlimServer:iterate() do
        if server.id == ServerMigration.LOCAL_UUID then localServer=server; break end
    end
    if not localServer then return false end
    pcall(function() localServer:connect() end)
    local ok,player=pcall(function() return appletManager:callService("getCurrentPlayer") end)
    if not ok or not player then return false end
    if not checkedInitialPlayerSelection then
        local localPlayer = Player:getLocalPlayer()
        if localPlayer and localPlayer:getSlimServer() then
            checkedInitialPlayerSelection = true
            local discovery = appletManager:loadApplet("SlimDiscovery")
            local replacement = ServerMigration.localPlayerForOrphanSelection(
                discovery and discovery:getSettings(), player, localPlayer)
            if replacement then
                migrationLog:info("StandaloneBase: recovering stale local player selection ",
                    player:getId(), " -> ", replacement:getId())
                Player:setCurrentPlayer(replacement)
                player = replacement
            end
        end
    end
    local current=player:getSlimServer()
    if current ~= localServer and current
        and (current.id == ServerMigration.BOOTSTRAP_UUID or current:getName() == ServerMigration.BOOTSTRAP_NAME) then
        return pcall(function() player:connectToServer(localServer) end)
    end
    return current == localServer
end

local function pidPath(s) return RUN.."/"..s.exe..".pid" end
-- reads /proc itself: no shell and grep for each service every 15 seconds
local function alive(s)
    local f=io.open(pidPath(s),"r"); if not f then return false end
    local pid=tonumber(f:read("*l")); f:close()
    if not pid then return false end
    local c=io.open("/proc/"..tostring(pid).."/cmdline","r"); if not c then return false end
    local line=c:read("*a") or ""; c:close()
    local exe=ROOT.."/"..s.exe
    return line:sub(1,#exe) == exe
end
-- where a service's output goes: nowhere by default, since /tmp is RAM and
-- nothing trims it. A file named <exe>.keeplog in the settings folder brings
-- the log file back for a diagnosis.
local function output(s)
    local f=io.open("/mnt/storage/standalonebase/"..s.exe..".keeplog","r")
    if f then f:close(); return ">>"..RUN.."/"..s.exe..".log 2>&1" end
    return ">/dev/null 2>&1"
end
-- no wait: the service is started in the background and its process id
-- written at once. A service that dies is found by supervise(). The id is
-- the subshell's, which becomes the program's by exec.
local function launchCommand(s)
    local exe=ROOT.."/"..s.exe
    return "( chmod 755 "..exe.." 2>/dev/null; "..(s.env or "").."exec "..exe.." "..s.args.." "..output(s).." ) & echo $! >"..pidPath(s)
end
local function launch(s)
    if alive(s) then return true end
    os.execute(launchCommand(s))
    return true
end
local function stop(s)
    local f=io.open(pidPath(s),"r"); if not f then return end
    local pid=tonumber(f:read("*l")); f:close()
    if pid and alive(s) then os.execute("kill "..tostring(pid).." >/dev/null 2>&1") end
    os.remove(pidPath(s))
end
-- true when the boot hook, its script and the volume's bind are all
-- there, read without a process.
local function fileHas(path, text)
    local f=io.open(path,"r"); if not f then return false end
    local body=f:read("*a") or ""; f:close()
    return body:find(text,1,true) ~= nil
end
local function bootSupportPresent()
    return fileHas("/etc/init.d/rcS.local","/etc/standalonebase/storage-boot.sh")
        and fileHas("/etc/standalonebase/storage-boot.sh","sbdata")
        and fileHas("/proc/mounts","ubi0:sbdata /usr/share/jive/applets ")
end
local function traceWanted()
    local f=io.open("/mnt/storage/standalonebase/http-trace","r")
    if f then f:close(); return true end
    return false
end
local function refreshConfig()
    local f=io.open(CONFIG,"r")
    if f then f:close() else os.execute("cp "..ROOT.."/config.json "..CONFIG) end
end
function init(self)
    if started then return end
    if platform.name == "unknown" or not Platform.packageMatches(platform.name) then
        migrationLog:error("StandaloneBase: unsupported board; services not started")
        return
    end
    if platform.name == "fab4" then
        local conflicts=Platform.portConflicts()
        if #conflicts > 0 then
            migrationLog:error("StandaloneBase: ports occupied: ", table.concat(conflicts,", "),
                "; inspect TinySC via Settings > Advanced > Squeezebox Server, then retry")
            return
        end
    end
    started=true
    -- one shell for the folders and the helpers' modes, in the background
    os.execute("mkdir -p "..RUN.." /mnt/storage/standalonebase; chmod 755 "..ROOT.."/svgpngrenderer "..ROOT.."/sb-storage-helper "..ROOT.."/storage-setup.sh "..ROOT.."/storage-boot.sh >/dev/null 2>&1 &")
    redirectBootstrapServer()
    patchArtworkRouting()
    -- the request trace only when the file http-trace is in the
    -- settings folder (/mnt/storage/standalonebase)
    HttpTrace.apply(nil, traceWanted())
    suppressRetiredCloudServer()
    self.failures={}; self.backoff={}
    refreshConfig()
    -- the three services in one shell, none waited for
    local all={}
    for _,s in ipairs(SERVICES) do if not alive(s) then all[#all+1]=launchCommand(s) end end
    if #all > 0 then os.execute(table.concat(all,"; ")) end
    self.timeSync=TimeSync.new(); self.timeSync:start()
    self.remoteBridge=RemoteBridge(); self.remoteBridge:init()
    -- The author's custom firmware feature is never started, so the menu entry below is never added and the web
    -- page's firmware upload stays refused (sbwebserver's firmware.c accepts one only while this applet has switched
    -- the feature on and keeps renewing it).
    self.firmwareUpdates=nil
    self.alarmPlayback=AlarmPlayback.new()
    jnt:subscribe(self.alarmPlayback)
    redirectLiveBootstrapServer()
    self.monitor=Timer(15000,function() self:supervise() end); self.monitor:start()
    -- A firmware upgrade can leave sbdata intact while removing its boot
    -- support. Recover asynchronously after reinstall, never during check().
    if platform.extended_storage then
    self.storageRecoveryTimer=Timer(2000,function()
        self.storageRecoveryTimer=nil
        -- the check script (about 150 programs and 2 MB of hashing,
        -- waited for by the interface) runs only when the boot support it would
        -- repair is not all in place
        if bootSupportPresent() then return end
        local status=storage:check()
        if tonumber(status.REPAIR_SUPPORTED)==1 or tonumber(status.RECOVERY_SUPPORTED)==1 then
            local operation=tonumber(status.REPAIR_SUPPORTED)==1 and storage.startRepair or storage.startRecovery
            operation(storage,nil,function(exitCode, result)
                self.storageRecoveryResult=result
                self.storageRecoveryFailed=exitCode~=0
            end)
        end
    end,true)
    self.storageRecoveryTimer:start()
    end
end
function startServices(self)
    for _,s in ipairs(SERVICES) do if not launch(s) then self.failures[s.exe]=1 end end
end
function supervise(self)
    -- RAM-backed logs kept small, the player spared by the out-of-memory killer (MemoryGuard.lua)
    pcall(MemoryGuard.tick, migrationLog)
    if self.firmwareUpdates and self.firmwareUpdates:busy() then return end
    suppressRetiredCloudServer()
    redirectLiveBootstrapServer()
    connectToLocalServer()
    for _,s in ipairs(SERVICES) do
        if not alive(s) then
            local n=(self.failures[s.exe] or 0)+1; self.failures[s.exe]=n
            if n <= 5 and not self.backoff[s.exe] then
                self.backoff[s.exe]=Timer(math.min(60000,n*5000),function() self.backoff[s.exe]=nil; launch(s) end,true)
                self.backoff[s.exe]:start()
            end
        else self.failures[s.exe]=0 end
    end
end
function menu(self)
    local window=Window("text_list","Standalone Base")
    local menu=SimpleMenu("menu")
    for _,s in ipairs(SERVICES) do menu:addItem({text=s.name..": "..(alive(s) and "Running" or "Stopped")}) end
    if platform.extended_storage then menu:addItem({text="Extended Storage",callback=function() self:storageMenu() end}) end
    menu:addItem({text="Web Access",callback=function() if not self.remoteBridge:isInjecting() then self:webAccessMenu() end end})
    if self.firmwareUpdates then menu:addItem({text="Custom Firmware Updates",callback=function() self.firmwareUpdates:menu() end}) end
	menu:addItem({text="Version: "..VERSION})
    window:addWidget(menu); window:show()
end
function webAccessMenu(self)
    local window=Window("text_list","Web Access")
    local menu=SimpleMenu("menu")
    menu:setHeaderWidget(Textarea("help_text","Pair a browser without SSH. Pairing actions must be selected on the physical Radio."))
    menu:addItem({text="Show Pairing Code",callback=function() if not self.remoteBridge:isInjecting() then self:showPairingCode(window) end end})
    menu:addItem({text="Revoke All Web Sessions",callback=function() if not self.remoteBridge:isInjecting() then self:confirmWebRevoke(window) end end})
    window:addWidget(menu); window:show()
end
function showPairingCode(self,previous)
    self.remoteBridge:webAccess("start",function(data,err)
        if err or not data then self:webAccessError(previous,"Could not create a pairing code."); return end
        local pin=data:match('"pin"%s*:%s*"(%d%d%d%d%d%d)"')
        local seconds=tonumber(data:match('"expiresIn"%s*:%s*(%d+)')) or 120
        if not pin then self:webAccessError(previous,"The pairing service returned an invalid response."); return end
        if previous then previous:hide() end
        local window=Window("text_list","Web Access")
        window:setAllowScreensaver(false)
        local menu=SimpleMenu("menu")
        menu:setHeaderWidget(Textarea("help_text","Enter this code in the Standalone Base web page. Remote screen capture is disabled while the code is active."))
        -- the code is drawn in the normal menu font, not the small item_info one, so it reads
        -- from across a room
        local pinItem={text="Pairing code: "..pin:sub(1,3).." "..pin:sub(4,6)}
        local address=NetworkAddress.current()
        local addressItem={text=address and ("Web access: http://"..address) or "Web access: IP address unavailable",style="item_info"}
        local expiresItem={text="Expires in 02:00",style="item_info"}
        menu:addItem(pinItem); menu:addItem(addressItem); menu:addItem(expiresItem)
        local remaining=seconds
        local timer
        timer=Timer(1000,function()
            remaining=remaining-1
            if remaining<=0 then timer:stop(); menu:setText(expiresItem,"Code expired")
            else menu:setText(expiresItem,string.format("Expires in %02d:%02d",math.floor(remaining/60),remaining%60)) end
        end); timer:start()
        menu:addItem({text="Cancel Pairing",callback=function() timer:stop(); self.remoteBridge:webAccess("cancel",function() end); window:hide() end})
        window:addWidget(menu); window:show()
    end)
end
function confirmWebRevoke(self,previous)
    local window=Window("text_list","Revoke Web Sessions?")
    local menu=SimpleMenu("menu")
    menu:setHeaderWidget(Textarea("help_text","Every paired browser will be logged out immediately."))
    menu:addItem({text="Cancel",callback=function() window:hide() end})
    menu:addItem({text="Revoke All",callback=function()
        if self.remoteBridge:isInjecting() then return end
        self.remoteBridge:webAccess("revoke-all",function(data,err)
            window:hide(); if err or not data then self:webAccessError(previous,"Session revocation failed.") else self:webAccessError(previous,"All web sessions were revoked.") end
        end)
    end})
    window:addWidget(menu); window:show()
end
function webAccessError(self,previous,message)
    if previous then previous:hide() end
    local window=Window("text_list","Web Access")
    local menu=SimpleMenu("menu"); menu:setHeaderWidget(Textarea("help_text",message))
    menu:addItem({text="Close",callback=function() window:hide() end})
    window:addWidget(menu); window:show()
end
-- the window opens at once and fills in when the check has finished
function storageMenu(self)
    local window=Window("text_list","Extended Storage")
    local menu=SimpleMenu("menu")
    local statusItem={text="Status: Checking...",style="item_info"}
    menu:addItem(statusItem)
    window:addWidget(menu); window:show()
    storage:checkAsync(function(s) self:_fillStorageMenu(window,menu,statusItem,s) end)
end
-- a check before a step that erases: a press of Back while it runs cancels the step
function _withStorageCheck(self,action)
    local wait=Window("text_list","Extended Storage")
    local menu=SimpleMenu("menu")
    menu:addItem({text="Checking storage...",style="item_info"})
    wait:addWidget(menu)
    local finished=false
    wait:addListener(EVENT_WINDOW_POP,function() finished=true; return EVENT_UNUSED end)
    wait:show()
    storage:checkAsync(function(s)
        if finished then return end
        finished=true
        wait:hide()
        action(s)
    end)
end
function _fillStorageMenu(self,window,menu,statusItem,s)
    menu:setText(statusItem,"Status: "..ExtendedStorageState.statusLabel(s.STATUS))
    if storage.process then
        menu:setHeaderWidget(Textarea("help_text","Recovering Extended Storage after firmware update. Please wait; do not restart yet."))
    elseif self.storageRecoveryFailed and s.STATUS~="ACTIVE" and s.STATUS~="REBOOT_REQUIRED" then
        menu:setHeaderWidget(Textarea("help_text","Extended Storage recovery stopped safely. See /tmp/sbstorage.log. Existing data and the previous applet tree were retained."))
    elseif s.STATUS=="ACTIVE" then
        menu:addItem({text="Capacity: "..ExtendedStorageState.mibFromKb(s.TOTAL_KB),style="item_info"})
        menu:addItem({text="Used: "..ExtendedStorageState.mibFromKb(s.USED_KB),style="item_info"})
        menu:addItem({text="Free: "..ExtendedStorageState.mibFromKb(s.FREE_KB),style="item_info"})
        menu:addItem({text="Applet storage: Extended Storage",style="item_info"})
    elseif tonumber(s.REPAIR_SUPPORTED)==1 then
        menu:setHeaderWidget(Textarea("help_text","Existing Extended Storage data is intact. Repair startup integration to restore boot support without erasing or replacing the applets."))
    elseif tonumber(s.RECOVERY_SUPPORTED)==1 then
        menu:setHeaderWidget(Textarea("help_text","Existing Extended Storage needs recovery, not initialization. Recovery runs automatically after Standalone Base starts. See /tmp/sbstorage.log if it cannot complete."))
    elseif s.STATUS=="AVAILABLE" then
        menu:setHeaderWidget(Textarea("help_text","Additional internal storage is available on this Radio."))
        if tonumber(s.INITIALIZATION_SUPPORTED)==1 then
            menu:addItem({text="Initialize Storage",callback=function() self:confirmStorageInitialization() end})
        else menu:addItem({text="Initialization prerequisites unavailable. See /tmp/sbstorage-check.log",style="item_info"}) end
    elseif s.STATUS=="REBOOT_REQUIRED" then
        menu:setHeaderWidget(Textarea("help_text","Extended Storage is ready. Restart the Radio to activate it."))
        menu:addItem({text="Restart Now",callback=function() appletManager:callService("reboot") end})
    else
        menu:setHeaderWidget(Textarea("help_text","Extended Storage cannot be initialized on the detected storage layout. Diagnostic details: /tmp/sbstorage-check.log."))
    end
    if not storage.process and tonumber(s.REINITIALIZATION_SUPPORTED)==1 then
        menu:addItem({text="Erase and reinitialize Extended Storage",callback=function()
            self:confirmStorageErasure()
        end})
    end
    if not storage.process and tonumber(s.REPAIR_SUPPORTED)==1 then
        menu:addItem({text="Repair startup integration (preserve data)",callback=function()
            if self.remoteBridge and self.remoteBridge:isInjecting() then return end
            storage:startRepair(nil,function(exitCode,result)
                self.storageRecoveryFailed=exitCode~=0
                self.storageRecoveryResult=result
                window:hide(); self:storageMenu()
            end)
        end})
    end
end

function confirmStorageInitialization(self)
    local window=Window("text_list","Initialize Extended Storage?")
    local menu=SimpleMenu("menu")
    menu:setHeaderWidget(Textarea("help_text","This creates or erases a dedicated approximately 64 MB storage volume in internal flash and migrates current applets to it. The normal firmware and settings storage will not be erased. A restart will be required."))
    menu:addItem({text="Cancel",callback=function() window:hide() end})
    menu:addItem({text="Initialize",callback=function() window:hide(); self:startStorageInitialization() end})
    window:addWidget(menu); window:show()
end

function confirmStorageErasure(self)
    if self.remoteBridge and self.remoteBridge:isInjecting() then return end
    self:_withStorageCheck(function(s)
    if storage.process or tonumber(s.REINITIALIZATION_SUPPORTED)~=1 then return end
    local window=Window("text_list","Erase Extended Storage?")
    local menu=SimpleMenu("menu")
    menu:setHeaderWidget(Textarea("help_text","Permanently erase ALL data on Extended Storage: installed applets, custom stations, caches and backups. Only the dedicated sbdata volume is erased; firmware and normal settings outside it remain unchanged. Current applets will be copied back. This cannot be undone. A restart is required."))
    menu:addItem({text="Cancel",callback=function() window:hide() end})
    menu:addItem({text="Erase all data and reinitialize",callback=function()
        if self.remoteBridge and self.remoteBridge:isInjecting() then return end
        window:hide()
        self:startStorageInitialization(true)
    end})
    window:addWidget(menu); window:show()
    end)
end

function startStorageInitialization(self,eraseExisting)
    if eraseExisting then
        if self.remoteBridge and self.remoteBridge:isInjecting() then return end
        self:_withStorageCheck(function(s)
            if storage.process or tonumber(s.REINITIALIZATION_SUPPORTED)~=1 then return end
            self:_runStorageInitialization(true)
        end)
        return
    end
    self:_runStorageInitialization(false)
end
function _runStorageInitialization(self,eraseExisting)
    local window=Window("text_list","Extended Storage")
    window:setAllowScreensaver(false)
    local menu=SimpleMenu("menu")
    local stageItem={text="Checking system...",style="item_info"}
    menu:addItem(stageItem); window:addWidget(menu); window:show()
    local function progress(status)
        local text=ExtendedStorageState.stageText(status.STAGE)
        if text then menu:setText(stageItem,text) end
    end
    local function done(exitCode,status)
        if exitCode==0 then self:storageSuccess(window)
        else self:storageError(window,tonumber(status.EXIT_CODE) or exitCode,status.ERROR) end
    end
    local ok
    if eraseExisting then ok=storage:startReinitialization(progress,done)
    else ok=storage:startInitialization(progress,done) end
    if not ok then self:storageError(window,1) end
end

function storageSuccess(self,previous)
    if previous then previous:hide() end
    local window=Window("text_list","Extended Storage")
    local menu=SimpleMenu("menu")
    menu:setHeaderWidget(Textarea("help_text","Extended Storage initialized successfully. Your applets have been migrated. Restart the Radio to activate Extended Storage."))
    menu:addItem({text="Restart Now",callback=function() appletManager:callService("reboot") end})
    menu:addItem({text="Later",callback=function() window:hide() end})
    window:addWidget(menu); window:show()
end

function storageError(self,previous,exitCode,reason)
    if previous then previous:hide() end
    local window=Window("text_list","Extended Storage")
    local menu=SimpleMenu("menu")
    menu:setHeaderWidget(Textarea("help_text",ExtendedStorageState.errorText(exitCode,reason)))
    menu:addItem({text="Error code: "..tostring(exitCode),style="item_info"})
    menu:addItem({text="Close",callback=function() window:hide() end})
    window:addWidget(menu); window:show()
end
function getStandaloneStorageInfo(self) return storage:getStorageInfo() end
function getStandaloneStorageCompatibility(self) return storage:getCompatibility() end
function getStandaloneStorageStatus(self) return storage:getStorageStatus() end
function getStandaloneStoragePreparation(self) return storage:getStoragePreparation() end
function verifyStandaloneStorage(self) return storage:verifyStorage() end
function free(self)
    if self.firmwareUpdates then self.firmwareUpdates:stop(); self.firmwareUpdates=nil end
    if self.monitor then self.monitor:stop() end
    if self.storageRecoveryTimer then self.storageRecoveryTimer:stop(); self.storageRecoveryTimer=nil end
    if self.timeSync then self.timeSync:stop(); self.timeSync=nil end
    if self.remoteBridge then self.remoteBridge:stop(); self.remoteBridge=nil end
    storage:stop()
    for _,t in pairs(self.backoff or {}) do t:stop() end
    for i=#SERVICES,1,-1 do stop(SERVICES[i]) end
    started=false; return true
end

return _M
