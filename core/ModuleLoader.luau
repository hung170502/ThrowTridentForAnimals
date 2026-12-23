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
	local cleaned = string.gsub(relPath, "^%./", "")
	cleaned = string.gsub(cleaned, "^/", "")
	return cleaned
end

local function isHtml404(text: string): boolean
	local head = string.lower(string.sub(text, 1, 160))
	return string.find(head, "<!doctype", 1, true) ~= nil
		or string.find(head, "<html", 1, true) ~= nil
		or string.find(head, "404: not found", 1, true) ~= nil
end

local function resolveLoadstring(): ((string, string?) -> ((() -> any)?, string?))?
	local ls = (loadstring :: any)
	if type(ls) == "function" then
		return ls
	end

	local envFn = (getgenv :: any)
	if type(envFn) == "function" then
		local ok, env = pcall(envFn)
		if ok and type(env) == "table" and type(env.loadstring) == "function" then
			return env.loadstring
		end
	end

	return nil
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

		local httpGet = (game :: any).HttpGet
		if type(httpGet) == "function" then
			local okHttp, body = pcall(function()
				return httpGet(game, url)
			end)
			if okHttp and type(body) == "string" and #body > 0 then
				local cleaned = stripBom(body)
				if not isHtml404(cleaned) then
					src = cleaned
				elseif verboseWarnings then
					warn("[ModuleLoader] HttpGet returned 404/HTML for " .. key .. " (" .. url .. ")")
				end
			end
		end

		local readfileFn = (readfile :: any)
		local loadfileFn = (loadfile :: any)

		if not src then
			local fullPath = basePath .. key
			if type(readfileFn) == "function" then
				local okRead, diskSrc = pcall(readfileFn, fullPath)
				if okRead and type(diskSrc) == "string" and #diskSrc > 0 then
					src = stripBom(diskSrc)
					chunkName = fullPath
				end
			end

			if not src and type(loadfileFn) == "function" then
				local fn, err = loadfileFn(fullPath)
				assert(fn, "Không thể load module " .. fullPath .. ": " .. tostring(err))
				local loaded = fn()
				cache[key] = loaded
				return loaded
			end

			if not src then
				error("Không tải được từ GitHub và không đọc được file local cho: " .. key)
			end
		end

		local lsFn = resolveLoadstring()
		assert(type(lsFn) == "function", "Executor không hỗ trợ loadstring cho module: " .. key)

		local fn, compileErr = (lsFn :: any)(src, chunkName)
		assert(fn, "Lỗi biên dịch " .. key .. ": " .. tostring(compileErr))

		local loaded = fn()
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