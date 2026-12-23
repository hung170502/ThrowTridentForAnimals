--!strict
export type LoaderOptions = {
	baseUrl: string?,
	basePath: string?,
	verboseWarnings: boolean?,
}

export type ModuleLoaderInstance = {
	load: (relPath: string) -> any,
	tryLoad: (relPath: string) -> any,
	preload: (relPaths: { string }) -> (),
	getCached: (relPath: string) -> any,
	clearCache: () -> (),
}

local ModuleLoader = {}

local DEFAULT_BASE_URL = "https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/"

local function stripBom(text: string): string
	if type(text) ~= "string" then
		return text
	end
	if string.sub(text, 1, 3) == "\239\187\191" then
		text = string.sub(text, 4)
	end
	if string.sub(text, 1, 2) == "\254\255" or string.sub(text, 1, 2) == "\255\254" then
		text = string.sub(text, 3)
	end
	return text
end

local function normalizeBaseUrl(url: string): string
	if string.sub(url, -1) ~= "/" then
		return url .. "/"
	end
	return url
end

local function normalizeBasePath(path: string): string
	if path == "" then
		return ""
	end
	local last = string.sub(path, -1)
	if last ~= "/" and last ~= "\\" then
		return path .. "/"
	end
	return path
end

local function sanitizeRelPath(relPath: string): string
	local cleaned = string.gsub(relPath, "\\", "/")
	cleaned = string.gsub(cleaned, "^%./", "")
	cleaned = string.gsub(cleaned, "^/", "")
	return cleaned
end

local function isHtml404(text: string): boolean
	local sample = string.lower(string.sub(text, 1, 512))
	return string.find(sample, "<!doctype", 1, true) ~= nil
		or string.find(sample, "<html", 1, true) ~= nil
		or string.find(sample, "404: not found", 1, true) ~= nil
end

local function compileSource(src: string, chunkName: string): (() -> any)?
	local ls = (loadstring :: any)
	if type(ls) ~= "function" then
		return nil
	end

	local ok2, fn2, err2 = pcall(ls, src, chunkName)
	if ok2 and type(fn2) == "function" then
		return fn2
	end

	local ok1, fn1, err1 = pcall(ls, src)
	if ok1 and type(fn1) == "function" then
		return fn1
	end

	error("Lỗi biên dịch " .. chunkName .. ": " .. tostring(err2 or err1 or fn2 or fn1))
end

function ModuleLoader.new(opts: LoaderOptions?): ModuleLoaderInstance
	local rawOpts: any = opts
	local baseUrl = normalizeBaseUrl(tostring((rawOpts and rawOpts.baseUrl) or DEFAULT_BASE_URL))
	local basePath = normalizeBasePath(tostring((rawOpts and rawOpts.basePath) or ""))
	local verboseWarnings = (rawOpts and rawOpts.verboseWarnings ~= false) and true or false
	local cache: { [string]: any } = {}

	local function loadModule(relPath: string): any
		local key = sanitizeRelPath(relPath)
		if cache[key] ~= nil then
			return cache[key]
		end

		local src: string? = nil
		local chunkName = "@" .. key
		local url = baseUrl .. key .. "?t=" .. tostring(os.clock())

		local okHttp, body = pcall(function()
			return game:HttpGet(url)
		end)
		if okHttp and type(body) == "string" and #body > 0 then
			local cleaned = stripBom(body)
			if not isHtml404(cleaned) then
				src = cleaned
			elseif verboseWarnings then
				warn("[ModuleLoader] HttpGet returned 404/HTML for " .. key)
			end
		end

		if not src then
			local fullPath = basePath .. key
			local okRead, readFn = pcall(function()
				return rawget(_G, "readfile")
			end)
			if okRead and type(readFn) == "function" then
				local okDisk, diskSrc = pcall(readFn, fullPath)
				if okDisk and type(diskSrc) == "string" and #diskSrc > 0 then
					src = stripBom(diskSrc)
					chunkName = fullPath
				end
			end

			if not src then
				local okLoad, loadFn = pcall(function()
					return rawget(_G, "loadfile")
				end)
				if okLoad and type(loadFn) == "function" then
					local fn, err = loadFn(fullPath)
					assert(type(fn) == "function", "Không thể load module " .. fullPath .. ": " .. tostring(err))
					local loaded = fn()
					cache[key] = loaded
					return loaded
				end
			end

			if not src then
				error("Không tải được từ GitHub và không đọc được file local cho: " .. key)
			end
		end

		local fn = compileSource(src, chunkName)
		assert(type(fn) == "function", "Executor không hỗ trợ loadstring cho module: " .. key)

		local okRun, loaded = pcall(fn)
		assert(okRun, "Runtime lỗi " .. key .. ": " .. tostring(loaded))
		cache[key] = loaded
		return loaded
	end

	local function tryLoad(relPath: string): any
		local ok, mod = pcall(loadModule, relPath)
		if not ok then
			if verboseWarnings then
				warn("[ModuleLoader] tryLoad failed for " .. tostring(relPath) .. ":", tostring(mod))
			end
			return nil
		end
		return mod
	end

	local function preload(relPaths: { string })
		for _, relPath in ipairs(relPaths) do
			tryLoad(relPath)
		end
	end

	local function getCached(relPath: string): any
		return cache[sanitizeRelPath(relPath)]
	end

	return {
		load = loadModule,
		tryLoad = tryLoad,
		preload = preload,
		getCached = getCached,
		clearCache = function()
			table.clear(cache)
		end,
	}
end

return ModuleLoader