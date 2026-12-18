-- DivineHub/core/ModuleLoader.luau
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

function ModuleLoader.new(opts)
	opts = type(opts) == "table" and opts or {}
	local baseUrl = tostring(opts.baseUrl or DEFAULT_BASE_URL)
	local basePath = tostring(opts.basePath or "")
	local cache = {}

	local function loadModule(relPath: string)
		if cache[relPath] ~= nil then
			return cache[relPath]
		end

		local src: string?
		local chunkName = "@" .. relPath

		local okHttp, body = pcall(function()
			return game:HttpGet(baseUrl .. relPath .. "?t=" .. tostring(os.clock()))
		end)
		if okHttp and type(body) == "string" and #body > 0 then
			src = stripBom(body)
		end

		if not src then
			local fullPath = basePath .. relPath
			if typeof(loadfile) == "function" then
				local fn, err = loadfile(fullPath)
				assert(fn, "Không thể load module " .. fullPath .. ": " .. tostring(err))
				local loaded = fn()
				cache[relPath] = loaded
				return loaded
			elseif typeof(readfile) == "function" then
				local okRead, diskSrc = pcall(readfile, fullPath)
				assert(okRead and type(diskSrc) == "string", "Không đọc được file local " .. fullPath)
				src = stripBom(diskSrc)
				chunkName = fullPath
			else
				error("Không tải được từ GitHub và executor không hỗ trợ loadfile/readfile cho: " .. relPath)
			end
		end

		local fn, compileErr = loadstring(src, chunkName)
		assert(fn, "Lỗi biên dịch " .. relPath .. ": " .. tostring(compileErr))

		local loaded = fn()
		cache[relPath] = loaded
		return loaded
	end

	local function tryLoad(relPath: string)
		local ok, mod = pcall(loadModule, relPath)
		return ok and mod or nil
	end

	return {
		load = loadModule,
		tryLoad = tryLoad,
		clearCache = function()
			table.clear(cache)
		end,
	}
end

return ModuleLoader