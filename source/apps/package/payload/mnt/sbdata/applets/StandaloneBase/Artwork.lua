-- Shared Jive artwork adapter. Raster bytes stay in the streaming proxy;
-- ImageRender owns shared URL normalization and bounded native conversion/cache.
local ImageRender = require("applets.StandaloneBase.ImageRender")
local M = {}
local log = require("jive.utils.log").logger("StandaloneBase")
local Timer = require("jive.ui.Timer")

local function localHost(host)
    if host == "localhost" or host:match("%.local$") or host:match("%.lan$") or
        not host:find("%.") then return true end
    local a, b = host:match("^(%d+)%.(%d+)%.%d+%.%d+$")
    a, b = tonumber(a), tonumber(b)
    return a and (a == 127 or a == 10 or a == 0 or
        (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) or
        (a == 169 and b == 254))
end

-- Preserve non-URL/LMS identifiers and local resources. Never decode/re-encode
-- source paths: signed queries and percent escapes must survive unchanged.
function M.route(url, width, height)
    if type(url) ~= "string" then return url end
    local original = url
    -- Existing integrations already wrap HTTPS. Upgrade only this exact known
    -- transport, once, so MIME-only SVG also reaches the conversion path.
    local wrappedScheme, wrappedSource = url:match("^http://127%.0%.0%.1:8765/(https?)/(.+)$")
    if wrappedScheme then url = wrappedScheme .. "://" .. wrappedSource end
    local scheme, authority, tail = url:match("^(https?)://([^/?#]+)(.*)$")
    if not scheme then return url end
    if tail:sub(1, 1) ~= "/" then tail = "/" .. tail end
    if #url > 4095 or url:find("[%c%s]") or authority:find("[@%%\\]") then
        return "http://127.0.0.1:8765/invalid-artwork"
    end
    local host = authority:match("^([^:]+)") or ""
    if localHost(host:lower()) or host:sub(1, 1) == "[" then return original end
    -- a Deezer or Apple picture already at the 143 x 143 the Small Art view shows (the song lookup asks for
    -- that size) is fetched through the proxy as it is: the renderer would fetch it, decode it and write it
    -- again at the same size, a slow step for nothing
    local lowerHost = host:lower()
    if scheme == "https" and (lowerHost:match("%.dzcdn%.net$") or lowerHost:match("%.mzstatic%.com$"))
        and tail:find("/143x143", 1, true) then
        return "http://127.0.0.1:8765/https/" .. authority .. tail
    end
    width, height = tonumber(width) or 320, tonumber(height) or 320
    width = math.max(16, math.min(512, math.floor(width)))
    height = math.max(16, math.min(512, math.floor(height)))
    local converted = ImageRender.artworkUrl(url, width, height, "image/*")
    if converted ~= url then return converted end
    -- Dimensions and web port let the proxy redirect MIME-identified SVG to
    -- the existing local renderer, without receiving SVG bytes in Lua.
    return "http://127.0.0.1:8765/artwork/" .. width .. "/" .. height .. "/" ..
        ImageRender.webPort() .. "/" .. scheme .. "/" .. authority .. tail
end

-- One terminal callback owns each slot. Late/duplicate callbacks cannot
-- decrement the count twice or overwrite a newer request for the same key.
function M.sink(self, key, size, url, decode)
    self._sbArtworkRequests = self._sbArtworkRequests or {}
    local token, finished = {}, false
    self._sbArtworkRequests[key] = token
    return function(chunk, err)
        if finished or (not chunk and not err) then return end
        finished = true
        self.artworkFetchCount = math.max(0, self.artworkFetchCount - 1)
        local current = self._sbArtworkRequests[key] == token
        if current then
            self._sbArtworkRequests[key] = nil
            local image
            if chunk and not err then
                local ok, result = pcall(decode, self, key, chunk, size)
                if ok then image = result end
            end
            -- a picture the local renderer did not deliver is asked for
            -- again, twice at most, 1.5 s apart. The renderer makes one new
            -- picture at a time and refuses the others at once (503), which
            -- would leave the picture blank. The waiting icons and the cache
            -- marker are left as they are, so a later answer still reaches
            -- them; a cancel in between (the marker gone) ends it.
            self._sbArtworkRetries = self._sbArtworkRetries or {}
            local tries = self._sbArtworkRetries[key] or 0
            -- the same for a picture from the AirPlay receiver (port 37200 at the radio's
            -- own address): its fetch can be closed unanswered while the sender's volume
            -- changes are being applied
            if not image and tries < 2 and type(url) == "string"
                and (url:find("^http://127%.0%.0%.1[:%d]*/api/image/render")
                     or url:find("^http://%d+%.%d+%.%d+%.%d+:37200/")) then
                self._sbArtworkRetries[key] = tries + 1
                local timer
                timer = Timer(1500, function()
                    if self._sbArtworkRetries[key] and self.artworkCache:get(key) == true
                        and not self._sbArtworkRequests[key] then
                        table.insert(self.artworkFetchQueue, { key = key, url = url, size = size })
                        self.artworkFetchTask:addTask()
                    else
                        self._sbArtworkRetries[key] = nil
                    end
                end, true)
                timer:start()
                self.artworkFetchTask:addTask()
                return
            end
            self._sbArtworkRetries[key] = nil
            if image then
                self.artworkCache:set(key, chunk)
                -- the moment a picture is ready for the screen, at the wall clock to the
                -- millisecond, so its delay can be read against the AirPlay receiver's log
                local okSocket, socket = pcall(require, "socket")
                log:warn("StandaloneBase: artwork ready bytes=", tostring(#chunk), " at=",
                    okSocket and string.format("%.3f", socket.gettime()) or "?", " url=", tostring(url):sub(1, 80))
            else
                log:warn("StandaloneBase: artwork failed bytes=", tostring(type(chunk) == "string" and #chunk or 0),
                    " reason=", tostring(err or "image decode failed"), " url=", tostring(url):sub(1, 160))
                self.artworkCache:set(key, nil)
                self.imageCache[key] = nil
            end
            for icon, waiting in pairs(self.artworkThumbIcons) do
                if waiting == key then
                    icon:setValue(image)
                    self.artworkThumbIcons[icon] = nil
                end
            end
        end
        self.artworkFetchTask:addTask()
    end
end

-- Retire active generations without pretending their sockets have finished.
-- Their terminal callbacks still release slots, but cannot update old icons.
function M.cancel(self)
    for key in pairs(self._sbArtworkRequests or {}) do
        self.artworkCache:set(key, nil)
        self._sbArtworkRequests[key] = nil
    end
    -- a picture waiting to be asked again is given up too
    for key in pairs(self._sbArtworkRetries or {}) do
        if self.artworkCache:get(key) == true then self.artworkCache:set(key, nil) end
    end
    self._sbArtworkRetries = {}
    for icon in pairs(self.artworkThumbIcons) do
        self.artworkThumbIcons[icon] = nil
    end
end

return M
