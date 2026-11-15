-- Generic PNG/JPEG/SVG artwork helper. Decode and resizing stay in native code.
local ArtworkUrlNormalizer = require("applets.StandaloneBase.ArtworkUrlNormalizer")
local M = {}
-- Logging is optional so the URL helper remains usable in standalone fixtures.
local haveLog, Log = pcall(require, "jive.utils.log")
local log = haveLog and Log.logger("StandaloneBase")
local function diagnosticUrl(url)
    return (url:gsub("[?#].*", "?[redacted]")):sub(1, 512)
end

local function webPort()
    local f = io.open("/mnt/storage/standalonebase/settings.conf", "r")
    if not f then return 80 end
    local port = 80
    for line in f:lines() do
        local value = tonumber(line:match("^port=(%d+)$"))
        if value and value >= 1 and value <= 65535 then port = value end
    end
    f:close()
    return port
end

M.webPort = webPort

function M.artworkUrl(url, width, height, mime)
    if type(url) ~= "string" then return url end
    -- Never wrap the local renderer or proxy again.
    local host = url:lower():match("^https?://([^/:]+)")
    if host == "127.0.0.1" or host == "localhost" then return url end
    -- a picture on the local network (the AirPlay receiver's covers, at the radio's own LAN address) is not
    -- wrapped either: the renderer refuses such addresses (400 Bad Request); the screen fetches them itself, as
    -- Artwork.route already leaves local addresses alone
    local a, b = (host or ""):match("^(%d+)%.(%d+)%.%d+%.%d+$")
    a, b = tonumber(a), tonumber(b)
    if a and (a == 10 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) or (a == 169 and b == 254)) then
        return url
    end
    -- a Deezer or Apple picture already at the 143 x 143 the Small Art view shows (the song lookup asks for that
    -- size) is not wrapped: the renderer would fetch it, decode it and write it again at the same size as a larger
    -- PNG, seconds later. Standalone Radio wraps a picture here before Artwork.route sees it, so the rule is in both.
    if host and (host:match("%.dzcdn%.net$") or host:match("%.mzstatic%.com$")) and url:lower():match("^https://")
        and url:find("/143x143", 1, true) then
        return url
    end
    -- This service is also consulted by Radio's shared HTTP transport. Only
    -- artwork callers may force conversion of extensionless URLs; audio,
    -- playlists, directory JSON/XML and metadata requests must pass through.
    local path = url:lower():match("^[^?#]+") or ""
    if not path:match("%.png$") and not path:match("%.jpe?g$") and
       not path:match("%.svg$") and mime ~= "image/svg+xml" and mime ~= "image/*" then return url end
    if not url:match("^https?://") or url:find("[%s%z]") or #url > 4095 then return nil end
    width, height = tonumber(width) or 320, tonumber(height) or 240
    if width % 1 ~= 0 or height % 1 ~= 0 or width < 16 or width > 512 or height < 16 or height > 512 then return nil end
    width, height = math.min(width, 320), math.min(height, 240)
    local original = url
    url = ArtworkUrlNormalizer.normalize(url)
    if url ~= original and log and log.debug then
        log:debug("StandaloneBase: artwork_url rule=wikimedia_thumbnail original=", diagnosticUrl(original),
            " normalized=", diagnosticUrl(url))
    end
    local escaped = url:gsub("([^%w%-_%.~])", function(c) return string.format("%%%02X", string.byte(c)) end)
    return "http://127.0.0.1:" .. webPort() .. "/api/image/render?url=" .. escaped ..
        "&width=" .. width .. "&height=" .. height
end

return M
