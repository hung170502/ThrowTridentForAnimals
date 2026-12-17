-- DivineHub/tabs/system/Rows.luau
local UserInputService = game:GetService("UserInputService")

local Rows = {}

local FALLBACK_IDS = {
	sliders = "rbxassetid://75780544616650",
	ui_color = "rbxassetid://127369887384101",
	hub_game = "rbxassetid://72669221096319",
	default_icon = "rbxassetid://112330254035751",
	quick_bar = "rbxassetid://109718589733073",
	chevron_right = "rbxassetid://101007429951147",
	home = "rbxassetid://109841253338329",
	farm = "rbxassetid://100976494216154",
	players = "rbxassetid://114567720540659",
	custom48 = "rbxassetid://71457658246709",
}

local function toNum(val: any, fallback: number): number
	if type(val) == "number" then
		return val
	end
	local n = tonumber(val)
	return (type(n) == "number" and n == n) and n or fallback
end

local function applyToneShade(col: Color3, tone: number): Color3
	if typeof(col) ~= "Color3" or type(tone) ~= "number" or tone == 0 then
		return col
	end
	local h, s, v = col:ToHSV()
	local t = math.clamp(tone, -100, 100) / 100

	if t < 0 then
		local amt = -t
		local nextV = math.clamp(v * (1 - amt * 0.45), 0.15, 1)
		local nextS = math.clamp(s + amt * 0.2, 0, 1)
		return Color3.fromHSV(h, nextS, nextV)
	else
		local amt = t
		local nextV = math.clamp(v + (1 - v) * (amt * 0.55), 0, 1)
		local nextS = math.clamp(s * (1 - amt * 0.35), 0, 1)
		return Color3.fromHSV(h, nextS, nextV)
	end
end

local function resolveFallbackKey(iconKey: any, titleHint: any?): string
	local items = { iconKey, titleHint }
	for _, item in ipairs(items) do
		if item ~= nil then
			local s = string.lower(string.gsub(tostring(item), "^%s*(.-)%s*$", "%1"))
			if FALLBACK_IDS[s] then
				return s
			end
			if s == "chevron-right" or s == "chevron_right" or s == "chevron" or s == "v" or s == ">" then
				return "chevron_right"
			end
			if s == "home" or s == "nha" or s == "nhà" or s == "trang chu" or s == "trang chủ" then
				return "home"
			end
			if s == "farm" or s == "auto farm" or s == "autofarm" then
				return "farm"
			end
			if s == "players" or s == "player" or s == "nguoi choi" or s == "người chơi" then
				return "players"
			end
			if s == "giao dien mau" or s == "giao diện màu" or s == "color_ui" then
				return "ui_color"
			end
			if s == "giao dien"
				or s == "giao diện"
				or s == "interface"
				or s == "ui"
				or s == "he thong"
				or s == "hệ thống"
				or s == "cau hinh"
				or s == "cấu hình"
			then
				return "sliders"
			end
			if s == "hub game"
				or s == "hud game"
				or s == "hud_game"
				or s == "game"
				or s == "hud"
				or s == "hub"
				or s == "su kien"
				or s == "sự kiện"
				or s == "trom"
				or s == "trộm"
				or s == "server"
				or s == "webhook"
			then
				return "hub_game"
			end
			if s == "mac dinh" or s == "mặc định" or s == "default" or s == "toi uu" or s == "tối ưu" then
				return "default_icon"
			end
			if s == "quick bar" or s == "quickbar" then
				return "quick_bar"
			end

			local upper = string.upper(s)
			if string.find(upper, "CHEVRON", 1, true) then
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
	return "sliders"
end

local function resolveIconsModule(iconsMod: any)
	if type(iconsMod) == "table" and type(iconsMod.create) == "function" then
		return iconsMod
	end

	local okEnv, env = pcall(getgenv)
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

function Rows.new(themeMod, state, onStyleDirty, iconsMod)
	local safeState = (type(state) == "table") and state or {}
	local activeIcons = resolveIconsModule(iconsMod)

	local registry = {
		headers = {},
		subHeaders = {},
		dividers = {},
		labels = {},
		mutedLabels = {},
		pills = {},
		inputs = {},
		toggles = {},
		sliders = {},
		swatches = {},
		themedIcons = {},
		chevrons = {},
		sidebarItems = {},
		scrollFrames = {},
	}

	local function getPal()
		local base = (type(themeMod) == "table" and type(themeMod.getActivePalette) == "function")
			and themeMod.getActivePalette(safeState)
			or {
				Accent = Color3.fromRGB(115, 125, 245),
				BgMain = Color3.fromRGB(20, 22, 36),
				BgSidebar = Color3.fromRGB(24, 27, 44),
				BgCard = Color3.fromRGB(30, 33, 54),
				BgControl = Color3.fromRGB(40, 44, 70),
				Line = Color3.fromRGB(68, 74, 114),
				Text = Color3.fromRGB(238, 241, 255),
				Muted = Color3.fromRGB(154, 162, 202),
			}

		local tone = math.clamp(toNum(safeState.hueTone, 50), -100, 100)
		if tone == 0 then
			return base
		end

		local pal = table.clone(base)
		if typeof(pal.Accent) == "Color3" then
			pal.Accent = applyToneShade(pal.Accent, tone)
		end
		if typeof(pal.BgMain) == "Color3" then
			pal.BgMain = applyToneShade(pal.BgMain, tone * 0.35)
		end
		if typeof(pal.BgSidebar) == "Color3" then
			pal.BgSidebar = applyToneShade(pal.BgSidebar, tone * 0.35)
		end
		if typeof(pal.BgCard) == "Color3" then
			pal.BgCard = applyToneShade(pal.BgCard, tone * 0.4)
		end
		if typeof(pal.BgControl) == "Color3" then
			pal.BgControl = applyToneShade(pal.BgControl, tone * 0.45)
		end
		if typeof(pal.Line) == "Color3" then
			pal.Line = applyToneShade(pal.Line, tone * 0.4)
		end
		return pal
	end

	local function mountIcon(
		parent: Instance,
		iconKey: any,
		size: UDim2?,
		color: Color3?,
		name: string?,
		titleHint: any?,
		rotation: number?
	): ImageLabel?
		local resolvedColor = color or getPal().Accent or Color3.fromRGB(115, 125, 245)
		local resolvedSize = size or UDim2.fromOffset(14, 14)

		local img: ImageLabel? = nil
		if activeIcons then
			img = activeIcons.create(parent, iconKey, {
				name = name,
				size = resolvedSize,
				color = resolvedColor,
				rotation = rotation,
				pos = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5),
			}, titleHint)
		end

		if not img then
			local keyResolved = resolveFallbackKey(iconKey, titleHint)
			local fallbackAsset = FALLBACK_IDS[keyResolved] or FALLBACK_IDS.sliders
			local created = Instance.new("ImageLabel")
			created.Name = name or ("Icon_" .. keyResolved)
			created.AnchorPoint = Vector2.new(0.5, 0.5)
			created.Position = UDim2.fromScale(0.5, 0.5)
			created.Size = resolvedSize
			created.Rotation = rotation or 0
			created.BackgroundTransparency = 1
			created.BorderSizePixel = 0
			created.Image = fallbackAsset
			created.ImageColor3 = resolvedColor
			created.ScaleType = Enum.ScaleType.Fit
			created.Parent = parent
			img = created
		end

		if img then
			table.insert(registry.themedIcons, img)
		end
		return img
	end

	local function syncChevronVisual(entry, isExpanded: boolean, pal)
		local activePal = pal or getPal()
		if entry.icon then
			entry.icon.Rotation = isExpanded and 90 or 0
			entry.icon.ImageColor3 = activePal.Muted
		end
		if entry.fallbackLbl then
			entry.fallbackLbl.Text = isExpanded and "v" or ">"
			entry.fallbackLbl.TextColor3 = activePal.Muted
		end
	end

	local function attachRowDivider(parent: Instance, showDivider: boolean?)
		if showDivider == false then
			return
		end
		local div = Instance.new("Frame")
		div.Name = "RowDivider"
		div.Position = UDim2.new(0, 0, 1, -1)
		div.Size = UDim2.new(1, 0, 0, 1)
		div.BorderSizePixel = 0
		div.Parent = parent
		table.insert(registry.dividers, div)
	end

	-- Giữ thanh scroll nằm gọn trong khung bo góc, không chạm viền dưới
	local function polishScrollFrame(scroll: Instance?)
		if typeof(scroll) ~= "Instance" or not scroll:IsA("ScrollingFrame") then
			return
		end
		scroll.ClipsDescendants = true
		scroll.ScrollBarThickness = 4
		scroll.ScrollBarImageTransparency = 0.35
		scroll.TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
		scroll.BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
		scroll.Size = UDim2.new(1, -6, 1, -12)
		scroll.Position = UDim2.new(0, 0, 0, 6)

		if typeof(scroll.Parent) == "Instance" and (scroll.Parent:IsA("Frame") or scroll.Parent:IsA("CanvasGroup")) then
			scroll.Parent.ClipsDescendants = true
		end

		table.insert(registry.scrollFrames, scroll)
	end

	local function createCustomIcon48(parent: Instance, order: number, showDivider: boolean?)
		local safeOrder = toNum(order, 1)
		local initPal = getPal()

		local row = Instance.new("Frame")
		row.Name = "CustomIconRow_" .. tostring(safeOrder)
		row.LayoutOrder = safeOrder
		row.Size = UDim2.new(1, 0, 0, 56)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local icon = mountIcon(row, "custom48", UDim2.fromOffset(48, 48), initPal.Accent, "CustomIcon48", "custom48")
		attachRowDivider(row, showDivider)
		return row, icon
	end

	local function createIconBadgeRow(parent: Instance, labelText: string, iconKey: string, order: number, showDivider: boolean?)
		local safeOrder = toNum(order, 1)
		local initPal = getPal()

		local row = Instance.new("Frame")
		row.Name = "IconRow_" .. tostring(safeOrder)
		row.LayoutOrder = safeOrder
		row.Size = UDim2.new(1, 0, 0, 42)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local badge = Instance.new("Frame")
		badge.Position = UDim2.new(0, 0, 0.5, -11)
		badge.Size = UDim2.fromOffset(22, 22)
		badge.BorderSizePixel = 0
		badge.Parent = row
		Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1
		stroke.Parent = badge

		local iconImg = mountIcon(badge, iconKey, UDim2.fromOffset(14, 14), initPal.Accent, "RowIcon_" .. tostring(iconKey), labelText)

		local lbl = Instance.new("TextLabel")
		lbl.Position = UDim2.new(0, 30, 0, 0)
		lbl.Size = UDim2.new(1, -34, 1, -1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Text = tostring(labelText or "")
		lbl.Parent = row
		table.insert(registry.labels, lbl)

		attachRowDivider(row, showDivider)
		table.insert(registry.subHeaders, {
			badge = badge,
			badgeStroke = stroke,
			iconImg = iconImg,
			iconLbl = nil,
			titleLbl = lbl,
			line = nil,
			chevronEntry = nil,
		})
		return row, iconImg
	end

	local function createGroupHeader(parent: Instance, idxText: string?, titleText: string, order: number)
		local safeOrder = toNum(order, 1)
		local safeTitle = tostring(titleText or "")

		local wrap = Instance.new("Frame")
		wrap.Name = "SectionHeader_" .. tostring(safeOrder)
		wrap.LayoutOrder = safeOrder
		wrap.Size = UDim2.new(1, 0, 0, idxText and 28 or 24)
		wrap.BackgroundTransparency = 1
		wrap.Parent = parent

		local xOffset = 0
		if idxText then
			local idxLbl = Instance.new("TextLabel")
			idxLbl.Position = UDim2.new(0, 0, 0, 0)
			idxLbl.Size = UDim2.new(0, 24, 1, 0)
			idxLbl.BackgroundTransparency = 1
			idxLbl.Font = Enum.Font.GothamBold
			idxLbl.TextSize = 11
			idxLbl.TextXAlignment = Enum.TextXAlignment.Left
			idxLbl.Text = tostring(idxText)
			idxLbl.Parent = wrap
			table.insert(registry.mutedLabels, idxLbl)
			xOffset = 26
		end

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Position = UDim2.new(0, xOffset, 0, 0)
		titleLbl.AutomaticSize = Enum.AutomaticSize.X
		titleLbl.Size = UDim2.new(0, 0, 1, 0)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 11.5
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.Text = string.upper(safeTitle)
		titleLbl.Parent = wrap
		table.insert(registry.headers, titleLbl)

		-- Kéo line sát tiêu đề hơn để không bị hổng khoảng trống lớn bên trái
		local line = Instance.new("Frame")
		line.Name = "SectionRule"
		line.AnchorPoint = Vector2.new(0, 0.5)
		line.Position = UDim2.new(0, xOffset + 92, 0.5, 0)
		line.Size = UDim2.new(1, -(xOffset + 100), 0, 1)
		line.BorderSizePixel = 0
		line.Parent = wrap
		table.insert(registry.dividers, line)

		return wrap
	end

	local function createCollapsibleGroup(parent: Instance, titleText: string, iconKind: string, order: number, defaultExpanded: boolean?)
		local expanded = (defaultExpanded ~= false)
		local safeOrder = toNum(order, 1)
		local safeTitle = tostring(titleText or "")
		local safeIcon = tostring(iconKind or "")
		local initPal = getPal()

		local container = Instance.new("Frame")
		container.Name = "Group_" .. safeTitle
		container.LayoutOrder = safeOrder
		container.Size = UDim2.new(1, 0, 0, 0)
		container.AutomaticSize = Enum.AutomaticSize.Y
		container.BackgroundTransparency = 1
		container.Parent = parent

		local mainLayout = Instance.new("UIListLayout")
		mainLayout.Padding = UDim.new(0, 0)
		mainLayout.SortOrder = Enum.SortOrder.LayoutOrder
		mainLayout.Parent = container

		local headerBtn = Instance.new("TextButton")
		headerBtn.LayoutOrder = 1
		headerBtn.Size = UDim2.new(1, 0, 0, 34)
		headerBtn.BackgroundTransparency = 1
		headerBtn.Text = ""
		headerBtn.AutoButtonColor = false
		headerBtn.Parent = container

		local badge = Instance.new("Frame")
		badge.Position = UDim2.new(0, 0, 0.5, -11)
		badge.Size = UDim2.fromOffset(22, 22)
		badge.BorderSizePixel = 0
		badge.Parent = headerBtn
		Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

		local badgeStroke = Instance.new("UIStroke")
		badgeStroke.Thickness = 1
		badgeStroke.Parent = badge

		local iconImg = mountIcon(
			badge,
			safeIcon,
			UDim2.fromOffset(14, 14),
			initPal.Accent,
			"GroupIcon",
			safeTitle
		)

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Position = UDim2.new(0, 30, 0, 0)
		titleLbl.Size = UDim2.new(0, 104, 1, 0)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 11
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.Text = string.upper(safeTitle)
		titleLbl.Parent = headerBtn

		local line = Instance.new("Frame")
		line.Name = "HeaderRule"
		line.AnchorPoint = Vector2.new(0, 0.5)
		line.Position = UDim2.new(0, 124, 0.5, 0)
		line.Size = UDim2.new(1, -148, 0, 1)
		line.BorderSizePixel = 0
		line.Parent = headerBtn

		local chevronHolder = Instance.new("Frame")
		chevronHolder.Name = "ChevronHolder"
		chevronHolder.AnchorPoint = Vector2.new(1, 0.5)
		chevronHolder.Position = UDim2.new(1, -2, 0.5, 0)
		chevronHolder.Size = UDim2.fromOffset(16, 16)
		chevronHolder.BackgroundTransparency = 1
		chevronHolder.Parent = headerBtn

		local chevronIcon = mountIcon(
			chevronHolder,
			"chevron_right",
			UDim2.fromOffset(12, 12),
			initPal.Muted,
			"ChevronIcon",
			"chevron_right",
			expanded and 90 or 0
		)

		local chevronEntry = {
			icon = chevronIcon,
			fallbackLbl = nil,
			getExpanded = function()
				return expanded
			end,
		}
		table.insert(registry.chevrons, chevronEntry)

		local body = Instance.new("Frame")
		body.Name = "Body"
		body.LayoutOrder = 2
		body.Size = UDim2.new(1, 0, 0, 0)
		body.AutomaticSize = Enum.AutomaticSize.Y
		body.BackgroundTransparency = 1
		body.Visible = expanded
		body.Parent = container

		local bodyLayout = Instance.new("UIListLayout")
		bodyLayout.Padding = UDim.new(0, 0)
		bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
		bodyLayout.Parent = body

		headerBtn.MouseButton1Click:Connect(function()
			expanded = not expanded
			body.Visible = expanded
			syncChevronVisual(chevronEntry, expanded, getPal())
		end)

		table.insert(registry.subHeaders, {
			badge = badge,
			badgeStroke = badgeStroke,
			iconImg = iconImg,
			iconLbl = nil,
			titleLbl = titleLbl,
			line = line,
			chevronEntry = chevronEntry,
		})

		return container, body
	end

	-- Gắn icon lại sạch sẽ vào Sidebar (không chèn chồng vào chevron/search/divider/sub-dot)
	local function bindSidebarIcons(sidebarRoot: Instance?, itemMap: { [string]: string }?, activeMatcher: ((Instance, string) -> boolean)?)
		if typeof(sidebarRoot) ~= "Instance" then
			return
		end

		local customMap = itemMap or {}
		local defaultSidebarKeys = {
			["nha"] = "home",
			["nhà"] = "home",
			["home"] = "home",
			["trang chu"] = "home",
			["trang chủ"] = "home",

			["trom"] = "hub_game",
			["trộm"] = "hub_game",
			["farm"] = "farm",
			["su kien"] = "hub_game",
			["sự kiện"] = "hub_game",

			["nguoi choi"] = "players",
			["người chơi"] = "players",
			["players"] = "players",
			["player"] = "players",

			["he thong"] = "sliders",
			["hệ thống"] = "sliders",
			["system"] = "sliders",
			["giao dien"] = "sliders",
			["giao diện"] = "sliders",

			["server"] = "hub_game",
			["webhook"] = "hub_game",
			["toi uu"] = "default_icon",
			["tối ưu"] = "default_icon",
			["cau hinh"] = "sliders",
			["cấu hình"] = "sliders",
		}

		local function resolveSidebarKey(inst: Instance, textHint: string): string?
			local lowerName = string.lower(inst.Name)
			local lowerText = string.lower(string.gsub(textHint or "", "^%s*(.-)%s*$", "%1"))

			if customMap[inst.Name] then
				return customMap[inst.Name]
			end
			if customMap[lowerName] then
				return customMap[lowerName]
			end
			if lowerText ~= "" and customMap[lowerText] then
				return customMap[lowerText]
			end
			if defaultSidebarKeys[lowerName] then
				return defaultSidebarKeys[lowerName]
			end
			if lowerText ~= "" and defaultSidebarKeys[lowerText] then
				return defaultSidebarKeys[lowerText]
			end

			local combined = string.upper(inst.Name .. " " .. textHint)
			if string.find(combined, "HOME", 1, true) or string.find(combined, "NH", 1, true) then
				return "home"
			end
			if string.find(combined, "FARM", 1, true) then
				return "farm"
			end
			if (string.find(combined, "NG", 1, true) and string.find(combined, "CH", 1, true)) or string.find(combined, "PLAYER", 1, true) then
				return "players"
			end
			if string.find(combined, "TH", 1, true) or string.find(combined, "GIAO DI", 1, true) or string.find(combined, "SYSTEM", 1, true) then
				return "sliders"
			end
			if string.find(combined, "KI", 1, true) or string.find(combined, "TR", 1, true) or string.find(combined, "SERVER", 1, true) or string.find(combined, "WEBHOOK", 1, true) then
				return "hub_game"
			end
			if string.find(combined, "T", 1, true) or string.find(combined, "M", 1, true) then
				return "default_icon"
			end
			return nil
		end

		for _, desc in ipairs(sidebarRoot:GetDescendants()) do
			if (desc:IsA("TextButton") or desc:IsA("ImageButton") or desc:IsA("Frame"))
				and not string.find(string.lower(desc.Name), "search", 1, true)
				and not string.find(string.lower(desc.Name), "icon", 1, true)
				and not string.find(string.lower(desc.Name), "divider", 1, true)
				and not string.find(string.lower(desc.Name), "line", 1, true)
				and not desc:FindFirstAncestorWhichIsA("TextBox")
			then
				local lbl = desc:FindFirstChildWhichIsA("TextLabel", true)
				local hint = lbl and lbl.Text or (desc:IsA("TextButton") and desc.Text or "")
				if hint ~= "" and #hint <= 28 and not desc:FindFirstChild("SidebarNavIcon", true) then
					local key = resolveSidebarKey(desc, hint)
					if key then
						local existingImg = desc:FindFirstChildWhichIsA("ImageLabel", false)
						if existingImg and existingImg.Size.X.Offset <= 24 and existingImg.Size.Y.Offset <= 24 then
							existingImg.Name = "SidebarNavIcon"
							if activeIcons then
								activeIcons.apply(existingImg, key, {
									color = getPal().Muted,
								}, hint)
							else
								existingImg.Image = FALLBACK_IDS[key] or FALLBACK_IDS.sliders
								existingImg.ScaleType = Enum.ScaleType.Fit
								existingImg.ImageColor3 = getPal().Muted
							end
							table.insert(registry.sidebarItems, {
								container = desc,
								icon = existingImg,
								textHint = hint,
								matcher = activeMatcher,
							})
						else
							local holder = Instance.new("Frame")
							holder.Name = "SidebarIconHolder"
							holder.AnchorPoint = Vector2.new(0, 0.5)
							holder.Position = UDim2.new(0, 10, 0.5, 0)
							holder.Size = UDim2.fromOffset(16, 16)
							holder.BackgroundTransparency = 1
							holder.Parent = desc

							local created = mountIcon(
								holder,
								key,
								UDim2.fromOffset(14, 14),
								getPal().Muted,
								"SidebarNavIcon",
								hint
							)

							if lbl and lbl.Position.X.Offset < 28 then
								lbl.Position = UDim2.new(lbl.Position.X.Scale, math.max(lbl.Position.X.Offset, 32), lbl.Position.Y.Scale, lbl.Position.Y.Offset)
							end

							if created then
								table.insert(registry.sidebarItems, {
									container = desc,
									icon = created,
									textHint = hint,
									matcher = activeMatcher,
								})
							end
						end
					end
				end
			end
		end
	end

	local function createBaseRow(parent: Instance, labelText: string, order: number, showDivider: boolean?)
		local safeOrder = toNum(order, 1)
		local row = Instance.new("Frame")
		row.Name = "Row_" .. tostring(safeOrder)
		row.LayoutOrder = safeOrder
		row.Size = UDim2.new(1, 0, 0, 44)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local lbl = Instance.new("TextLabel")
		lbl.Position = UDim2.new(0, 0, 0, 0)
		lbl.Size = UDim2.new(0.56, 0, 1, -1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Text = tostring(labelText or "")
		lbl.Parent = row
		table.insert(registry.labels, lbl)

		attachRowDivider(row, showDivider)
		return row, lbl
	end

	local function createSublineInfo(parent: Instance, text: string, order: number, showDivider: boolean?)
		local safeOrder = toNum(order, 1)
		local row = Instance.new("Frame")
		row.LayoutOrder = safeOrder
		row.Size = UDim2.new(1, 0, 0, 28)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 1, -1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 11.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = tostring(text or "")
		lbl.Parent = row
		table.insert(registry.mutedLabels, lbl)

		attachRowDivider(row, showDivider)
		return lbl
	end

	local function createPillButton(parent: Instance, labelText: string, btnText: string, order: number, onClick: (TextButton) -> (), danger: boolean?, showDivider: boolean?)
		local row = createBaseRow(parent, labelText, order, showDivider)

		local btn = Instance.new("TextButton")
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, 0, 0.5, 0)
		btn.AutomaticSize = Enum.AutomaticSize.X
		btn.Size = UDim2.new(0, 0, 0, 30)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11.5
		btn.AutoButtonColor = false
		btn.Parent = row
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 14)
		pad.Parent = btn

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1
		stroke.Parent = btn

		btn.Text = tostring(btnText or "")
		btn.MouseButton1Click:Connect(function()
			onClick(btn)
		end)

		table.insert(registry.pills, {
			btn = btn,
			stroke = stroke,
			danger = danger == true,
		})
		return row, btn
	end

	local function createDropdownRow(parent: Instance, labelText: string, options: { string }, initialIdx: number, order: number, onChange: (string, number) -> (), showDivider: boolean?)
		local row = createBaseRow(parent, labelText, order, showDivider)
		local safeOptions = (type(options) == "table") and options or {}
		local idx = math.clamp(toNum(initialIdx, 1), 1, math.max(1, #safeOptions))

		local btn = Instance.new("TextButton")
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, 0, 0.5, 0)
		btn.Size = UDim2.new(0, 168, 0, 30)
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 11.5
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.AutoButtonColor = false
		btn.Parent = row
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = btn

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1
		stroke.Parent = btn

		local arrowHolder = Instance.new("Frame")
		arrowHolder.AnchorPoint = Vector2.new(1, 0.5)
		arrowHolder.Position = UDim2.new(1, 0, 0.5, 0)
		arrowHolder.Size = UDim2.fromOffset(14, 14)
		arrowHolder.BackgroundTransparency = 1
		arrowHolder.Parent = btn

		local arrowIcon = mountIcon(arrowHolder, "chevron_right", UDim2.fromOffset(10, 10), getPal().Muted, "DropdownArrowIcon", "chevron_right", 90)
		if arrowIcon then
			table.insert(registry.chevrons, {
				icon = arrowIcon,
				fallbackLbl = nil,
				getExpanded = function()
					return true
				end,
			})
		end

		local function refresh()
			btn.Text = tostring(safeOptions[idx] or "")
		end
		refresh()

		btn.MouseButton1Click:Connect(function()
			if #safeOptions > 0 then
				idx = (idx % #safeOptions) + 1
				refresh()
				onChange(safeOptions[idx], idx)
			end
		end)

		table.insert(registry.pills, {
			btn = btn,
			stroke = stroke,
			arrowIcon = arrowIcon,
			danger = false,
		})
		return row, btn
	end

	local function createUnderlineInputRow(parent: Instance, labelText: string, placeholder: string, initialText: string, order: number, onChanged: (string) -> (), showDivider: boolean?)
		local row = createBaseRow(parent, labelText, order, showDivider)

		local boxWrap = Instance.new("Frame")
		boxWrap.AnchorPoint = Vector2.new(1, 0.5)
		boxWrap.Position = UDim2.new(1, 0, 0.5, 0)
		boxWrap.Size = UDim2.new(0, 184, 0, 32)
		boxWrap.BorderSizePixel = 0
		boxWrap.Parent = row
		Instance.new("UICorner", boxWrap).CornerRadius = UDim.new(0, 6)

		local box = Instance.new("TextBox")
		box.Size = UDim2.new(1, -16, 1, -4)
		box.Position = UDim2.new(0, 8, 0, 2)
		box.BackgroundTransparency = 1
		box.Font = Enum.Font.GothamMedium
		box.TextSize = 11.5
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.ClearTextOnFocus = false
		box.PlaceholderText = tostring(placeholder or "")
		box.Text = tostring(initialText or "")
		box.Parent = boxWrap

		local underline = Instance.new("Frame")
		underline.Position = UDim2.new(0, 8, 1, -5)
		underline.Size = UDim2.new(1, -16, 0, 1)
		underline.BorderSizePixel = 0
		underline.Parent = boxWrap

		box:GetPropertyChangedSignal("Text"):Connect(function()
			onChanged(box.Text)
		end)

		table.insert(registry.inputs, {
			wrap = boxWrap,
			box = box,
			underline = underline,
		})
		return row, box
	end

	local function createToggleRow(parent: Instance, labelText: string, initial: boolean, order: number, onChanged: (boolean) -> (), showDivider: boolean?)
		local row, lbl = createBaseRow(parent, labelText, order, showDivider)
		local active = initial == true

		local track = Instance.new("TextButton")
		track.AnchorPoint = Vector2.new(1, 0.5)
		track.Position = UDim2.new(1, 0, 0.5, 0)
		track.Size = UDim2.fromOffset(44, 24)
		track.Text = ""
		track.AutoButtonColor = false
		track.BorderSizePixel = 0
		track.Parent = row
		Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(18, 18)
		knob.Position = active and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
		knob.BorderSizePixel = 0
		knob.Parent = track
		Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

		local function paint(pal)
			track.BackgroundColor3 = active and pal.Accent or pal.BgControl
			knob.BackgroundColor3 = active and Color3.fromRGB(255, 255, 255) or pal.Text
			knob.Position = active and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
		end

		track.MouseButton1Click:Connect(function()
			active = not active
			paint(getPal())
			onChanged(active)
		end)

		table.insert(registry.toggles, {
			label = lbl,
			paint = paint,
		})
		return row, track, function(v: boolean)
			active = (v == true)
			paint(getPal())
		end
	end

	local function createSliderRow(parent: Instance, labelText: string, minVal: number, maxVal: number, initialVal: number, suffix: string, order: number, onChanged: (number) -> (), showDivider: boolean?)
		local row, lbl = createBaseRow(parent, labelText, order, showDivider)
		local safeMin = toNum(minVal, 0)
		local safeMax = toNum(maxVal, 100)
		local current = math.clamp(toNum(initialVal, safeMin), safeMin, safeMax)
		local safeSuffix = tostring(suffix or "")

		local valBadge = Instance.new("TextLabel")
		valBadge.AnchorPoint = Vector2.new(1, 0.5)
		valBadge.Position = UDim2.new(1, 0, 0.5, 0)
		valBadge.Size = UDim2.fromOffset(54, 26)
		valBadge.Font = Enum.Font.GothamBold
		valBadge.TextSize = 11.5
		valBadge.Parent = row
		Instance.new("UICorner", valBadge).CornerRadius = UDim.new(0, 7)

		local valStroke = Instance.new("UIStroke")
		valStroke.Thickness = 1
		valStroke.Parent = valBadge

		local track = Instance.new("TextButton")
		track.AnchorPoint = Vector2.new(1, 0.5)
		track.Position = UDim2.new(1, -66, 0.5, 0)
		track.Size = UDim2.new(0.36, 0, 0, 4)
		track.Text = ""
		track.AutoButtonColor = false
		track.BorderSizePixel = 0
		track.Parent = row
		Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BorderSizePixel = 0
		fill.Parent = track
		Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

		local thumb = Instance.new("Frame")
		thumb.AnchorPoint = Vector2.new(0.5, 0.5)
		thumb.Position = UDim2.new(0, 0, 0.5, 0)
		thumb.Size = UDim2.fromOffset(12, 12)
		thumb.Rotation = 45
		thumb.BorderSizePixel = 0
		thumb.Parent = track
		Instance.new("UICorner", thumb).CornerRadius = UDim.new(0, 2)

		local dragging = false

		local function syncVisual(v: number)
			local numV = toNum(v, current)
			current = math.clamp(math.floor(numV + 0.5), safeMin, safeMax)
			local ratio = (safeMax > safeMin) and ((current - safeMin) / (safeMax - safeMin)) or 0
			ratio = math.clamp(ratio, 0, 1)
			fill.Size = UDim2.new(ratio, 0, 1, 0)
			thumb.Position = UDim2.new(ratio, 0, 0.5, 0)
			valBadge.Text = tostring(current) .. safeSuffix
		end

		local function updateFromX(xPos: number)
			local absPos = track.AbsolutePosition.X
			local absSize = math.max(1, track.AbsoluteSize.X)
			local ratio = math.clamp((toNum(xPos, absPos) - absPos) / absSize, 0, 1)
			local nextVal = safeMin + ratio * (safeMax - safeMin)
			syncVisual(nextVal)
			onChanged(current)
		end

		track.MouseButton1Down:Connect(function(x)
			dragging = true
			updateFromX(x)
		end)

		UserInputService.InputChanged:Connect(function(input)
			if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
				updateFromX(input.Position.X)
			end
		end)

		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = false
			end
		end)

		syncVisual(current)

		table.insert(registry.sliders, {
			label = lbl,
			track = track,
			fill = fill,
			thumb = thumb,
			valBadge = valBadge,
			valStroke = valStroke,
		})
		return row, syncVisual
	end

	local function createKeybindRow(parent: Instance, labelText: string, initialKey: Enum.KeyCode, order: number, onChanged: (Enum.KeyCode) -> (), showDivider: boolean?)
		local row = createBaseRow(parent, labelText, order, showDivider)
		local currentKey = (typeof(initialKey) == "EnumItem") and initialKey or Enum.KeyCode.LeftControl
		local listening = false

		local btn = Instance.new("TextButton")
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, 0, 0.5, 0)
		btn.Size = UDim2.fromOffset(58, 28)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11.5
		btn.AutoButtonColor = false
		btn.Parent = row
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1
		stroke.Parent = btn

		local function formatKey(kc: Enum.KeyCode): string
			if kc == Enum.KeyCode.LeftControl then
				return "LCtrl"
			elseif kc == Enum.KeyCode.RightControl then
				return "RCtrl"
			end
			return kc.Name
		end

		btn.Text = formatKey(currentKey)

		btn.MouseButton1Click:Connect(function()
			listening = true
			btn.Text = "..."
		end)

		UserInputService.InputBegan:Connect(function(input, gp)
			if listening and not gp and input.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				currentKey = input.KeyCode
				btn.Text = formatKey(currentKey)
				onChanged(currentKey)
			end
		end)

		table.insert(registry.pills, {
			btn = btn,
			stroke = stroke,
			danger = false,
		})
		return row, btn
	end

	local function createStatsRow(parent: Instance, leftTitle: string, leftVal: string, rightTitle: string, rightVal: string, order: number, showDivider: boolean?)
		local safeOrder = toNum(order, 1)
		local row = Instance.new("Frame")
		row.Name = "StatsRow_" .. tostring(safeOrder)
		row.LayoutOrder = safeOrder
		row.Size = UDim2.new(1, 0, 0, 54)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local function makeHalf(halfParent: Instance, okType: boolean, tText: string, vText: string)
			local icon = Instance.new("TextLabel")
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.new(0, 2, 0.5, 0)
			icon.Size = UDim2.fromOffset(22, 22)
			icon.BackgroundTransparency = 1
			icon.Font = Enum.Font.GothamBold
			icon.TextSize = 13
			icon.Text = okType and "✓" or "⌛"
			icon.TextColor3 = okType and Color3.fromRGB(98, 204, 132) or Color3.fromRGB(235, 178, 86)
			icon.Parent = halfParent

			local tLbl = Instance.new("TextLabel")
			tLbl.Position = UDim2.new(0, 30, 0, 9)
			tLbl.Size = UDim2.new(1, -34, 0, 14)
			tLbl.BackgroundTransparency = 1
			tLbl.Font = Enum.Font.GothamBold
			tLbl.TextSize = 10.5
			tLbl.TextXAlignment = Enum.TextXAlignment.Left
			tLbl.Text = tostring(tText or "")
			tLbl.Parent = halfParent
			table.insert(registry.mutedLabels, tLbl)

			local vLbl = Instance.new("TextLabel")
			vLbl.Position = UDim2.new(0, 30, 0, 24)
			vLbl.Size = UDim2.new(1, -34, 0, 18)
			vLbl.BackgroundTransparency = 1
			vLbl.Font = Enum.Font.GothamBold
			vLbl.TextSize = 13.5
			vLbl.TextXAlignment = Enum.TextXAlignment.Left
			vLbl.Text = tostring(vText or "")
			vLbl.Parent = halfParent
			table.insert(registry.labels, vLbl)

			return vLbl
		end

		local leftHalf = Instance.new("Frame")
		leftHalf.Size = UDim2.new(0.5, -8, 1, -2)
		leftHalf.Position = UDim2.new(0, 0, 0, 0)
		leftHalf.BackgroundTransparency = 1
		leftHalf.Parent = row

		local midBar = Instance.new("Frame")
		midBar.AnchorPoint = Vector2.new(0.5, 0.5)
		midBar.Position = UDim2.new(0.5, 0, 0.5, -1)
		midBar.Size = UDim2.new(0, 2, 0, 34)
		midBar.BorderSizePixel = 0
		midBar.Parent = row
		table.insert(registry.dividers, midBar)

		local rightHalf = Instance.new("Frame")
		rightHalf.Size = UDim2.new(0.5, -8, 1, -2)
		rightHalf.Position = UDim2.new(0.5, 14, 0, 0)
		rightHalf.BackgroundTransparency = 1
		rightHalf.Parent = row

		local leftV = makeHalf(leftHalf, true, leftTitle, leftVal)
		local rightV = makeHalf(rightHalf, false, rightTitle, rightVal)

		attachRowDivider(row, showDivider)
		return leftV, rightV
	end

	local function createPaletteGrid(parent: Instance, palettes: { any }, order: number, onSelect: (number) -> (), showDivider: boolean?)
		local safeOrder = toNum(order, 1)

		local wrap = Instance.new("Frame")
		wrap.LayoutOrder = safeOrder
		wrap.Size = UDim2.new(1, 0, 0, 0)
		wrap.AutomaticSize = Enum.AutomaticSize.Y
		wrap.BackgroundTransparency = 1
		wrap.Parent = parent

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 12)
		pad.Parent = wrap

		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(0.25, -6, 0, 86)
		grid.CellPadding = UDim2.fromOffset(8, 8)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = wrap

		local safePalettes = (type(palettes) == "table") and palettes or {}
		for i, palDef in ipairs(safePalettes) do
			local cardBtn = Instance.new("TextButton")
			cardBtn.Name = "Palette_" .. tostring(i)
			cardBtn.LayoutOrder = i
			cardBtn.Text = ""
			cardBtn.AutoButtonColor = false
			cardBtn.Parent = wrap
			Instance.new("UICorner", cardBtn).CornerRadius = UDim.new(0, 10)

			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 1
			stroke.Parent = cardBtn

			local cA = (type(palDef) == "table" and (palDef.OrbA or palDef.Accent)) or Color3.fromRGB(115, 125, 245)
			local cB = (type(palDef) == "table" and palDef.OrbB) or cA

			local orb = Instance.new("Frame")
			orb.AnchorPoint = Vector2.new(0.5, 0)
			orb.Position = UDim2.new(0.5, 0, 0, 12)
			orb.Size = UDim2.fromOffset(36, 36)
			orb.BackgroundColor3 = cA
			orb.BorderSizePixel = 0
			orb.Parent = cardBtn
			Instance.new("UICorner", orb).CornerRadius = UDim.new(1, 0)

			local grad = Instance.new("UIGradient")
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, cA),
				ColorSequenceKeypoint.new(1, cB),
			})
			grad.Rotation = 135
			grad.Parent = orb

			local highlight = Instance.new("Frame")
			highlight.Position = UDim2.new(0.2, 0, 0.18, 0)
			highlight.Size = UDim2.fromOffset(7, 7)
			highlight.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			highlight.BackgroundTransparency = 0.25
			highlight.BorderSizePixel = 0
			highlight.Parent = orb
			Instance.new("UICorner", highlight).CornerRadius = UDim.new(1, 0)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Position = UDim2.new(0, 4, 1, -24)
			nameLbl.Size = UDim2.new(1, -8, 0, 18)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamMedium
			nameLbl.TextSize = 11
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.Text = (type(palDef) == "table" and palDef.Name) and tostring(palDef.Name) or ("Theme " .. tostring(i))
			nameLbl.Parent = cardBtn

			cardBtn.MouseButton1Click:Connect(function()
				onSelect(i)
				if type(onStyleDirty) == "function" then
					onStyleDirty()
				end
			end)

			table.insert(registry.swatches, {
				index = i,
				btn = cardBtn,
				stroke = stroke,
				label = nameLbl,
			})
		end

		attachRowDivider(wrap, showDivider)
		return wrap
	end

	local function applyTheme()
		local pal = getPal()

		for _, h in ipairs(registry.headers) do
			h.TextColor3 = pal.Text
		end
		for _, m in ipairs(registry.mutedLabels) do
			m.TextColor3 = pal.Muted
		end
		for _, l in ipairs(registry.labels) do
			l.TextColor3 = pal.Text
		end
		for _, d in ipairs(registry.dividers) do
			d.BackgroundColor3 = pal.Line
		end
		for _, sf in ipairs(registry.scrollFrames) do
			if sf and sf.Parent then
				sf.ScrollBarImageColor3 = pal.Line
			end
		end
		for _, tIcon in ipairs(registry.themedIcons) do
			if tIcon and tIcon.Parent then
				tIcon.ImageColor3 = pal.Accent
			end
		end
		for _, ch in ipairs(registry.chevrons) do
			if ch.icon and ch.icon.Parent then
				local isExp = type(ch.getExpanded) == "function" and ch.getExpanded() or true
				ch.icon.Rotation = isExp and 90 or 0
				ch.icon.ImageColor3 = pal.Muted
			end
		end
		for _, sb in ipairs(registry.sidebarItems) do
			if sb.icon and sb.icon.Parent then
				local isSelected = type(sb.matcher) == "function" and sb.matcher(sb.container, sb.textHint) or false
				sb.icon.ImageColor3 = isSelected and pal.Accent or pal.Muted
			end
		end
		for _, sh in ipairs(registry.subHeaders) do
			sh.badge.BackgroundColor3 = pal.BgCard
			sh.badgeStroke.Color = pal.Line
			if sh.iconImg then
				sh.iconImg.ImageColor3 = pal.Accent
			end
			if sh.iconLbl then
				sh.iconLbl.TextColor3 = pal.Accent
			end
			sh.titleLbl.TextColor3 = pal.Text
			if sh.line then
				sh.line.BackgroundColor3 = pal.Line
			end
			if sh.chevronEntry then
				local isExp = type(sh.chevronEntry.getExpanded) == "function" and sh.chevronEntry.getExpanded() or true
				syncChevronVisual(sh.chevronEntry, isExp, pal)
			end
		end
		for _, p in ipairs(registry.pills) do
			p.btn.BackgroundColor3 = pal.BgControl
			p.btn.TextColor3 = p.danger and Color3.fromRGB(238, 108, 128) or pal.Text
			p.stroke.Color = p.danger and Color3.fromRGB(165, 62, 82) or pal.Line
			if p.arrowIcon then
				p.arrowIcon.ImageColor3 = pal.Muted
			end
		end
		for _, inp in ipairs(registry.inputs) do
			inp.wrap.BackgroundColor3 = pal.BgCard
			inp.box.TextColor3 = pal.Text
			inp.box.PlaceholderColor3 = pal.Muted
			inp.underline.BackgroundColor3 = pal.Line:Lerp(pal.Accent, 0.35)
		end
		for _, t in ipairs(registry.toggles) do
			t.label.TextColor3 = pal.Text
			t.paint(pal)
		end
		for _, sl in ipairs(registry.sliders) do
			sl.label.TextColor3 = pal.Text
			sl.track.BackgroundColor3 = pal.BgControl
			sl.fill.BackgroundColor3 = pal.Accent
			sl.thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			sl.valBadge.BackgroundColor3 = pal.BgControl
			sl.valBadge.TextColor3 = pal.Text
			sl.valStroke.Color = pal.Line
		end
		for _, sw in ipairs(registry.swatches) do
			local active = (sw.index == toNum(safeState.paletteIndex, 1))
			sw.btn.BackgroundColor3 = pal.BgCard
			sw.stroke.Color = active and pal.Text or pal.Line
			sw.stroke.Thickness = active and 1.6 or 1
			sw.label.TextColor3 = active and pal.Text or pal.Muted
		end
	end

	return {
		createGroupHeader = createGroupHeader,
		createCollapsibleGroup = createCollapsibleGroup,
		createIconBadgeRow = createIconBadgeRow,
		createCustomIcon48 = createCustomIcon48,
		createSublineInfo = createSublineInfo,
		createPillButton = createPillButton,
		createDropdownRow = createDropdownRow,
		createUnderlineInputRow = createUnderlineInputRow,
		createToggleRow = createToggleRow,
		createSliderRow = createSliderRow,
		createKeybindRow = createKeybindRow,
		createStatsRow = createStatsRow,
		createPaletteGrid = createPaletteGrid,
		bindSidebarIcons = bindSidebarIcons,
		polishScrollFrame = polishScrollFrame,
		applyTheme = applyTheme,
	}
end

return Rows