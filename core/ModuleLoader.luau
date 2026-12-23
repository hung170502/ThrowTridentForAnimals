--!strict
export type LoaderOptions = {
	baseUrl: string?,
	basePath: string?,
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

function ModuleLoader.new(opts: LoaderOptions?): ModuleLoaderInstance
	local cfg: LoaderOptions = (type(opts) == "table" and (opts :: LoaderOptions)) or {}
	local baseUrl = normalizeBaseUrl(tostring(cfg.baseUrl or DEFAULT_BASE_URL))
	local basePath = normalizeBasePath(tostring(cfg.basePath or ""))
	local cache: { [string]: any } = {}

	local function loadModule(relPath: string): any
		if cache[relPath] ~= nil then
			return cache[relPath]
		end

		local src: string? = nil
		local chunkName = "@" .. relPath

		local httpGet = (game :: any).HttpGet
		if type(httpGet) == "function" then
			local okHttp, body = pcall(function()
				return httpGet(game, baseUrl .. relPath .. "?t=" .. tostring(os.clock()))
			end)
			if okHttp and type(body) == "string" and #body > 0 then
				src = stripBom(body)
			end
		end

		if not src then
			local fullPath = basePath .. relPath
			local loadfileFn = (loadfile :: any)
			local readfileFn = (readfile :: any)

			if type(loadfileFn) == "function" then
				local fn, err = loadfileFn(fullPath)
				assert(fn, "Không thể load module " .. fullPath .. ": " .. tostring(err))
				local loaded = fn()
				cache[relPath] = loaded
				return loaded
			elseif type(readfileFn) == "function" then
				local okRead, diskSrc = pcall(readfileFn, fullPath)
				assert(okRead and type(diskSrc) == "string", "Không đọc được file local " .. fullPath)
				src = stripBom(diskSrc)
				chunkName = fullPath
			else
				error("Không tải được từ GitHub và executor không hỗ trợ loadfile/readfile cho: " .. relPath)
			end
		end

		local loadstringFn = (loadstring :: any)
		assert(type(loadstringFn) == "function", "Executor không hỗ trợ loadstring")

		local fn, compileErr = loadstringFn(src, chunkName)
		assert(fn, "Lỗi biên dịch " .. relPath .. ": " .. tostring(compileErr))

		local loaded = fn()
		cache[relPath] = loaded
		return loaded
	end

	local function tryLoad(relPath: string): any
		local ok, mod = pcall(loadModule, relPath)
		return ok and mod or nil
	end

	local function preload(relPaths: { string })
		for _, relPath in ipairs(relPaths) do
			tryLoad(relPath)
		end
	end

	local function getCached(relPath: string): any
		return cache[relPath]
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