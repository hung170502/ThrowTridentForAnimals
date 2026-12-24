--!strict
local SidebarIcons = {}

SidebarIcons.FALLBACK_IDS = {
	home = "rbxassetid://109841253338329",
	egg = "rbxassetid://72669221096319",
	farm = "rbxassetid://100976494216154",
	event = "rbxassetid://72669221096319",
	player = "rbxassetid://114567720540659",
	players = "rbxassetid://114567720540659",
	settings = "rbxassetid://106205298246017",
	system = "rbxassetid://106205298246017",
	sliders = "rbxassetid://75780544616650",
	ui_color = "rbxassetid://127369887384101",
	default_icon = "rbxassetid://112330254035751",
	quick_bar = "rbxassetid://109718589733073",
	chevron_right = "rbxassetid://101007429951147",
	fps = "rbxassetid://128279962545721",
	ping = "rbxassetid://104941258142372",
}

SidebarIcons.KEY_ALIASES = {
	["home"] = "home",
	["nha"] = "home",
	["nhà"] = "home",
	["egg"] = "egg",
	["trom"] = "egg",
	["trộm"] = "egg",
	["farm"] = "farm",
	["event"] = "event",
	["events"] = "event",
	["su kien"] = "event",
	["sự kiện"] = "event",
	["player"] = "players",
	["players"] = "players",
	["nguoi choi"] = "players",
	["người chơi"] = "players",
	["settings"] = "settings",
	["setting"] = "settings",
	["system"] = "settings",
	["he thong"] = "settings",
	["hệ thống"] = "settings",
	["sliders"] = "sliders",
	["giao dien"] = "sliders",
	["giao diện"] = "sliders",
	["fps"] = "fps",
	["ping"] = "ping",
	["ms"] = "ping",
	["wifi"] = "ping",
}

function SidebarIcons.resolveKey(rawKey: any, titleHint: any?): string
	for _, candidate in ipairs({ rawKey, titleHint }) do
		if candidate ~= nil then
			local s = string.lower(string.gsub(tostring(candidate), "^%s*(.-)%s*$", "%1"))
			if SidebarIcons.KEY_ALIASES[s] then
				return SidebarIcons.KEY_ALIASES[s]
			end
			if SidebarIcons.FALLBACK_IDS[s] then
				return s
			end

			local upper = string.upper(s)
			if string.find(upper, "HOME", 1, true) or string.find(upper, "NH", 1, true) then
				return "home"
			end
			if string.find(upper, "FARM", 1, true) then
				return "farm"
			end
			if (string.find(upper, "NG", 1, true) and string.find(upper, "CH", 1, true)) or string.find(upper, "PLAYER", 1, true) then
				return "players"
			end
			if string.find(upper, "KI", 1, true) or string.find(upper, "EVENT", 1, true) then
				return "event"
			end
			if string.find(upper, "TR", 1, true) or string.find(upper, "EGG", 1, true) then
				return "egg"
			end
			if string.find(upper, "TH", 1, true) or string.find(upper, "SYSTEM", 1, true) or string.find(upper, "SETTING", 1, true) then
				return "settings"
			end
			if string.find(upper, "GIAO DI", 1, true) then
				return "sliders"
			end
		end
	end
	return "sliders"
end

function SidebarIcons.resolveModule(iconsMod: any)
	if type(iconsMod) == "table" and type(iconsMod.create) == "function" then
		return iconsMod
	end

	local okEnv, env = pcall(function()
		local fn = rawget(_G, "getgenv")
		return (typeof(fn) == "function") and fn() or nil
	end)
	if okEnv and type(env) == "table" then
		local sharedHub = env.DivineHub or env.DivineHubShared
		if type(sharedHub) == "table" then
			if type(sharedHub.Icons) == "table" and type(sharedHub.Icons.create) == "function" then
				return sharedHub.Icons
			end
			if type(sharedHub.assets) == "table"
				and type(sharedHub.assets.Icons) == "table"
				and type(sharedHub.assets.Icons.create) == "function"
			then
				return sharedHub.assets.Icons
			end
		end
	end

	local okScript, cur = pcall(function()
		return script and script.Parent or nil
	end)
	if not okScript or typeof(cur) ~= "Instance" then
		return nil
	end

	for _ = 1, 6 do
		if typeof(cur) ~= "Instance" then
			break
		end
		local assetsFolder = cur:FindFirstChild("assets")
		local candidate = assetsFolder and assetsFolder:FindFirstChild("Icons")
		if candidate and candidate:IsA("ModuleScript") then
			local ok, mod = pcall(require, candidate)
			if ok and type(mod) == "table" and type(mod.create) == "function" then
				return mod
			end
		end
		local okParent, nextParent = pcall(function()
			return cur.Parent
		end)
		if not okParent or typeof(nextParent) ~= "Instance" then
			break
		end
		cur = nextParent
	end

	return nil
end

function SidebarIcons.mount(parent: Instance, activeIcons: any, iconKey: any, titleText: string, zIndex: number, defaultColor: Color3): ImageLabel
	local resolvedKey = SidebarIcons.resolveKey(iconKey, titleText)
	local img: ImageLabel? = nil

	if activeIcons then
		local okIcon, resIcon = pcall(activeIcons.create, parent, resolvedKey, {
			name = "NavIcon_" .. resolvedKey,
			size = UDim2.fromOffset(15, 15),
			pos = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			zIndex = zIndex,
		}, titleText)
		if okIcon and typeof(resIcon) == "Instance" and resIcon:IsA("ImageLabel") then
			img = resIcon
		end
	end

	if not img then
		local created = Instance.new("ImageLabel")
		created.Name = "NavIcon_" .. resolvedKey
		created.AnchorPoint = Vector2.new(0.5, 0.5)
		created.Position = UDim2.fromScale(0.5, 0.5)
		created.Size = UDim2.fromOffset(15, 15)
		created.BackgroundTransparency = 1
		created.BorderSizePixel = 0
		created.Image = SidebarIcons.FALLBACK_IDS[resolvedKey] or SidebarIcons.FALLBACK_IDS.sliders
		created.ImageColor3 = defaultColor
		created.ScaleType = Enum.ScaleType.Fit
		created.ZIndex = zIndex
		created.Parent = parent
		img = created
	end

	return img
end

return SidebarIcons