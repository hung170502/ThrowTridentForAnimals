-- DivineHub/assets/Icons.luau
local Icons = {}

export type IconSpec = {
	id: string,
	size: UDim2?,
	rectOffset: Vector2?,
	rectSize: Vector2?,
	color: Color3?,
	transparency: number?,
}

export type ApplyOptions = {
	name: string?,
	size: UDim2?,
	pos: UDim2?,
	anchor: Vector2?,
	color: Color3?,
	transparency: number?,
	rotation: number?,
	zIndex: number?,
}

local DEFAULT_SIZE = UDim2.fromOffset(14, 14)

local CATALOG: { [string]: IconSpec } = {
	sliders = {
		id = "rbxassetid://75780544616650",
		size = UDim2.fromOffset(14, 14),
	},
	ui_color = {
		id = "rbxassetid://127369887384101",
		size = UDim2.fromOffset(14, 14),
	},
	hub_game = {
		id = "rbxassetid://72669221096319",
		size = UDim2.fromOffset(14, 14),
	},
	default_icon = {
		id = "rbxassetid://112330254035751",
		size = UDim2.fromOffset(14, 14),
	},
	quick_bar = {
		id = "rbxassetid://109718589733073",
		size = UDim2.fromOffset(14, 14),
	},
	chevron_right = {
		id = "rbxassetid://101007429951147",
		size = UDim2.fromOffset(14, 14),
	},
	home = {
		id = "rbxassetid://109841253338329",
		size = UDim2.fromOffset(14, 14),
	},
	farm = {
		id = "rbxassetid://100976494216154",
		size = UDim2.fromOffset(14, 14),
	},
	players = {
		id = "rbxassetid://114567720540659",
		size = UDim2.fromOffset(14, 14),
	},
	circle_dot = {
		id = "rbxassetid://122878673716704",
		size = UDim2.fromOffset(14, 14),
	},
	settings = {
		id = "rbxassetid://106205298246017",
		size = UDim2.fromOffset(14, 14),
	},
	custom48 = {
		id = "rbxassetid://71457658246709",
		size = UDim2.fromOffset(48, 48),
	},
}

local ALIASES: { [string]: string } = {
	["sliders"] = "sliders",
	["interface"] = "sliders",
	["ui"] = "sliders",
	["giao dien"] = "sliders",
	["giao diện"] = "sliders",
	["he thong"] = "sliders",
	["hệ thống"] = "sliders",
	["system"] = "sliders",
	["cau hinh"] = "sliders",
	["cấu hình"] = "sliders",
	["config"] = "sliders",

	["ui_color"] = "ui_color",
	["giao dien mau"] = "ui_color",
	["giao diện màu"] = "ui_color",
	["color_ui"] = "ui_color",
	["theme_color"] = "ui_color",

	["hub_game"] = "hub_game",
	["hub game"] = "hub_game",
	["hud game"] = "hub_game",
	["hud_game"] = "hub_game",
	["game"] = "hub_game",
	["hub"] = "hub_game",
	["hud"] = "hub_game",
	["su kien"] = "hub_game",
	["sự kiện"] = "hub_game",
	["event"] = "hub_game",
	["events"] = "hub_game",
	["trom"] = "hub_game",
	["trộm"] = "hub_game",
	["steal"] = "hub_game",
	["server"] = "hub_game",
	["webhook"] = "hub_game",

	["default_icon"] = "default_icon",
	["mac dinh"] = "default_icon",
	["mặc định"] = "default_icon",
	["default"] = "default_icon",
	["reset"] = "default_icon",
	["toi uu"] = "default_icon",
	["tối ưu"] = "default_icon",
	["optimize"] = "default_icon",

	["quick_bar"] = "quick_bar",
	["quick bar"] = "quick_bar",
	["quickbar"] = "quick_bar",

	["chevron-right"] = "chevron_right",
	["chevron_right"] = "chevron_right",
	["chevronright"] = "chevron_right",
	["chevron"] = "chevron_right",
	["arrow_right"] = "chevron_right",
	["v"] = "chevron_right",
	[">"] = "chevron_right",

	["home"] = "home",
	["nha"] = "home",
	["nhà"] = "home",
	["trang chu"] = "home",
	["trang chủ"] = "home",
	["main"] = "home",

	["farm"] = "farm",
	["auto farm"] = "farm",
	["autofarm"] = "farm",
	["cay cuoc"] = "farm",
	["cày cuốc"] = "farm",

	["players"] = "players",
	["player"] = "players",
	["nguoi choi"] = "players",
	["người chơi"] = "players",
	["nguoi_choi"] = "players",

	["circle-dot"] = "circle_dot",
	["circle_dot"] = "circle_dot",
	["circledot"] = "circle_dot",
	["circle"] = "circle_dot",
	["dot"] = "circle_dot",

	["settings"] = "settings",
	["setting"] = "settings",
	["cai dat"] = "settings",
	["cài đặt"] = "settings",
	["gear"] = "settings",
	["cog"] = "settings",

	["custom48"] = "custom48",
	["custom_48"] = "custom48",
	["icon48"] = "custom48",
}

local function normalizeKey(rawKey: any, titleHint: any?): string
	local candidates = { rawKey, titleHint }

	for _, item in ipairs(candidates) do
		if item ~= nil then
			local s = string.lower(string.gsub(tostring(item), "^%s*(.-)%s*$", "%1"))
			if ALIASES[s] then
				return ALIASES[s]
			end
			if CATALOG[s] then
				return s
			end

			local upper = string.upper(s)
			if string.find(upper, "CIRCLE", 1, true) or string.find(upper, "DOT", 1, true) then
				return "circle_dot"
			end
			if string.find(upper, "SETTING", 1, true) or string.find(upper, "GEAR", 1, true) or string.find(upper, "COG", 1, true) or string.find(upper, "T", 1, true) then
				return "settings"
			end
			if string.find(upper, "CHEVRON", 1, true) or s == "v" or s == ">" then
				return "chevron_right"
			end
			if string.find(upper, "HOME", 1, true) or string.find(upper, "NH", 1, true) or string.find(upper, "TRANG CH", 1, true) then
				return "home"
			end
			if string.find(upper, "FARM", 1, true) then
				return "farm"
			end
			if (string.find(upper, "NG", 1, true) and string.find(upper, "CH", 1, true)) or string.find(upper, "PLAYER", 1, true) then
				return "players"
			end
			if string.find(upper, "GIAO DI", 1, true) and string.find(upper, "M", 1, true) then
				return "ui_color"
			end
			if string.find(upper, "GIAO DI", 1, true) or string.find(upper, "TH", 1, true) or string.find(upper, "C", 1, true) then
				return "sliders"
			end
			if string.find(upper, "HUD", 1, true)
				or string.find(upper, "HUB", 1, true)
				or string.find(upper, "GAME", 1, true)
				or string.find(upper, "KI", 1, true)
				or string.find(upper, "TR", 1, true)
				or string.find(upper, "SERVER", 1, true)
				or string.find(upper, "WEBHOOK", 1, true)
			then
				return "hub_game"
			end
			if string.find(upper, "M", 1, true) or string.find(upper, "T", 1, true) then
				return "default_icon"
			end
			if string.find(upper, "QUICK", 1, true) or string.find(upper, "BAR", 1, true) then
				return "quick_bar"
			end
		end
	end

	local rawStr = string.lower(string.gsub(tostring(rawKey or ""), "^%s*(.-)%s*$", "%1"))
	if rawStr == "" or not string.find(rawStr, "[%w_]") then
		return "sliders"
	end

	return rawStr
end

local function normalizeAssetId(idOrNumber: any): string
	if type(idOrNumber) == "number" then
		return "rbxassetid://" .. tostring(math.floor(idOrNumber))
	end
	local s = tostring(idOrNumber or "")
	s = string.gsub(s, "^%s*(.-)%s*$", "%1")
	if s == "" then
		return ""
	end
	if string.match(s, "^%d+$") then
		return "rbxassetid://" .. s
	end
	return s
end

function Icons.register(key: string, spec: IconSpec)
	if type(key) ~= "string" or key == "" or type(spec) ~= "table" then
		return
	end
	local cleanKey = string.lower(string.gsub(key, "^%s*(.-)%s*$", "%1"))
	local assetId = normalizeAssetId(spec.id)
	if assetId == "" then
		return
	end

	CATALOG[cleanKey] = {
		id = assetId,
		size = spec.size or DEFAULT_SIZE,
		rectOffset = spec.rectOffset,
		rectSize = spec.rectSize,
		color = spec.color,
		transparency = spec.transparency,
	}
end

function Icons.alias(aliasName: string, targetKey: string)
	if type(aliasName) == "string" and type(targetKey) == "string" then
		ALIASES[string.lower(aliasName)] = string.lower(targetKey)
	end
end

function Icons.get(key: any, titleHint: any?): IconSpec?
	return CATALOG[normalizeKey(key, titleHint)]
end

function Icons.has(key: any, titleHint: any?): boolean
	return Icons.get(key, titleHint) ~= nil
end

function Icons.apply(img: ImageLabel, key: any, opts: ApplyOptions?, titleHint: any?): boolean
	if typeof(img) ~= "Instance" or not img:IsA("ImageLabel") then
		return false
	end

	local resolvedKey = normalizeKey(key, titleHint)
	local spec = CATALOG[resolvedKey]
	if not spec then
		return false
	end

	local o = opts or {}
	if o.name then
		img.Name = tostring(o.name)
	end

	img.Image = spec.id
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ScaleType = Enum.ScaleType.Fit

	if spec.rectOffset and spec.rectSize then
		img.ImageRectOffset = spec.rectOffset
		img.ImageRectSize = spec.rectSize
	else
		img.ImageRectOffset = Vector2.zero
		img.ImageRectSize = Vector2.zero
	end

	if typeof(o.size) == "UDim2" then
		img.Size = o.size
	elseif typeof(spec.size) == "UDim2" then
		img.Size = spec.size
	else
		img.Size = DEFAULT_SIZE
	end

	if typeof(o.anchor) == "Vector2" then
		img.AnchorPoint = o.anchor
	end
	if typeof(o.pos) == "UDim2" then
		img.Position = o.pos
	end
	if type(o.rotation) == "number" then
		img.Rotation = o.rotation
	end
	if type(o.zIndex) == "number" then
		img.ZIndex = o.zIndex
	end

	if typeof(o.color) == "Color3" then
		img.ImageColor3 = o.color
	elseif typeof(spec.color) == "Color3" then
		img.ImageColor3 = spec.color
	end

	if type(o.transparency) == "number" then
		img.ImageTransparency = o.transparency
	elseif type(spec.transparency) == "number" then
		img.ImageTransparency = spec.transparency
	end

	return true
end

function Icons.create(parent: Instance?, key: any, opts: ApplyOptions?, titleHint: any?): ImageLabel?
	local resolvedKey = normalizeKey(key, titleHint)
	local spec = CATALOG[resolvedKey]
	if not spec then
		return nil
	end

	local o = opts or {}
	local img = Instance.new("ImageLabel")
	img.Name = o.name or ("Icon_" .. resolvedKey)
	img.AnchorPoint = o.anchor or Vector2.new(0.5, 0.5)
	img.Position = o.pos or UDim2.fromScale(0.5, 0.5)
	Icons.apply(img, resolvedKey, o, titleHint)

	if typeof(parent) == "Instance" then
		img.Parent = parent
	end
	return img
end

return Icons