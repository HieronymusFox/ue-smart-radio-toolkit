local setmetatable, tonumber, tostring, type = setmetatable, tonumber, tostring, type

local string = require("string")
local os = require("os")

local Process = require("jive.net.Process")
local traceOk, HttpTrace = pcall(require,"applets.StandaloneBase.HttpTrace")

local jnt = jnt

module(...)


local Resolver = {}
Resolver.__index = Resolver

-- the name cache: host -> { ip, at }; five minutes, at most 32 names (then started over)
local CACHE_SECONDS = 300
local CACHE_MAX = 32
local cache, cacheCount = {}, 0


local function isValidHost(host)
	return type(host) == "string"
		and string.match(host, "^[%w%.%-]+$")
		and not string.match(host, "^%.")
		and not string.match(host, "^%-")
		and not string.match(host, "%.$")
		and not string.match(host, "%.%.")
end


local function isIpv4(address)
	if type(address) ~= "string" then
		return false
	end

	local a, b, c, d = string.match(address, "^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
	a, b, c, d = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
	return a and b and c and d
		and a >= 0 and a <= 255
		and b >= 0 and b <= 255
		and c >= 0 and c <= 255
		and d >= 0 and d <= 255
end


local function firstNslookupAddress(output)
	local answer = string.match(output, "Name:[%s%S]*")
	if not answer then
		return nil
	end

	for ip in string.gmatch(answer, "Address%s*%d*:%s*(%d+%.%d+%.%d+%.%d+)") do
		if isIpv4(ip) then
			return ip
		end
	end

	return nil
end


function new(options)
	return setmetatable({
		log = options.log,
	}, Resolver)
end


function Resolver:_resolveWithNslookup(host, nativeErr, callback)
	local output = ""
	local process = Process(jnt, "nslookup " .. host .. " 2>&1")

	process:read(function(chunk, err)
		if chunk then
			output = output .. chunk
			return
		end

		local ip = firstNslookupAddress(output)
		if ip then
			self.log:info("StandaloneRadio: nslookup DNS resolved ", host, " to ", ip)
			callback(ip, "nslookup")
		else
			self.log:warn("StandaloneRadio: nslookup DNS failed for ", host, ": ", tostring(err or output))
			callback(nil, "nslookup", err or nativeErr)
		end
	end)
end


function Resolver:resolve(host, callback)
	local original=callback
	callback=function(ip,method,err)
		if traceOk then HttpTrace.dns(host,ip,err) end
		return original(ip,method,err)
	end
	if not isValidHost(host) then
		self.log:warn("StandaloneRadio: invalid DNS host ", tostring(host))
		callback(nil, "invalid-host", "invalid host")
		return
	end
	if isIpv4(host) then
		callback(host, "literal")
		return
	end

	-- each lookup runs nslookup through a pipe, which forks the whole player (about 25 MB), and a station start
	-- asks twice for the same name (the redirect probe, then the stream). An address found is kept for
	-- CACHE_SECONDS; a failure is not kept.
	local now = os.time()
	local kept = cache[host]
	if kept and now - kept.at < CACHE_SECONDS and now >= kept.at then
		callback(kept.ip, "cache")
		return
	end

	self:_resolveWithNslookup(host, "nslookup", function(ip, method, err)
		if ip then
			if not cache[host] then
				cacheCount = cacheCount + 1
				if cacheCount > CACHE_MAX then
					cache, cacheCount = {}, 1
				end
			end
			cache[host] = { ip = ip, at = os.time() }
		end
		return callback(ip, method, err)
	end)
end
