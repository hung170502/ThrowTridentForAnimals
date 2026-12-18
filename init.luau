-- DivineHub/init.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 10)

for _, name in ipairs({ "DivineStyleHubUI", "DivineGameDimOverlay" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

-- Module loader: ưu tiên tải từ GitHub Raw của repo hung170502/ThrowTridentForAnimals, có dự phòng local
local BASE_URL = "https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/"
local BASE_PATH = ""
local moduleCache = {}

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

local function loadModule(relPath: string)
	if moduleCache[relPath] ~= nil then
		return moduleCache[relPath]
	end

	local src: string?
	local chunkName = "@" .. relPath

	local okHttp, body = pcall(function()
		return game:HttpGet(BASE_URL .. relPath .. "?t=" .. tostring(os.clock()))
	end)
	if okHttp and type(body) == "string" and #body > 0 then
		src = stripBom(body)
	end

	if not src then
		local fullPath = BASE_PATH .. relPath
		if typeof(loadfile) == "function" then
			local fn, err = loadfile(fullPath)
			assert(fn, "Không thể load module " .. fullPath .. ": " .. tostring(err))
			local loaded = fn()
			moduleCache[relPath] = loaded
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
	moduleCache[relPath] = loaded
	return loaded
end

local StateMod = loadModule("core/State.luau")
local ThemeMod = loadModule("core/Theme.luau")
local AutomationMod = loadModule("core/Automation.luau")
local ComponentsMod = loadModule("ui/Components.luau")
local WindowMod = loadModule("ui/Window.luau")
local SidebarMod = loadModule("ui/Sidebar.luau")
local TrainTab = loadModule("tabs/farm/TrainTab.luau")
local UpgradeTab = loadModule("tabs/farm/UpgradeTab.luau")
local SystemTab = loadModule("tabs/SystemTab.luau")
local UITab = loadModule("tabs/UITab.luau")
local ThrowTab = loadModule("tabs/throwanimals/ThrowTab.luau")
local PlayerTab = loadModule("tabs/customers/PlayerTab.luau")

local DEFAULT_PALETTE = {
	Accent = Color3.fromRGB(115, 125, 245),
	BgMain = Color3.fromRGB(20, 22, 34),
	BgSidebar = Color3.fromRGB(16, 18, 28),
	BgCard = Color3.fromRGB(28, 31, 46),
	BgControl = Color3.fromRGB(38, 42, 62),
	ActiveTabBg = Color3.fromRGB(46, 50, 74),
	OrbB = Color3.fromRGB(115, 125, 245),
	Line = Color3.fromRGB(54, 60, 86),
	Text = Color3.fromRGB(238, 241, 255),
	Muted = Color3.fromRGB(152, 160, 192),
}

local function normalizePalette(pal)
	if type(pal) ~= "table" then
		return table.clone(DEFAULT_PALETTE)
	end
	local out = table.clone(pal)
	for k, v in pairs(DEFAULT_PALETTE) do
		if typeof(out[k]) ~= "Color3" then
			out[k] = v
		end
	end
	return out
end

local function safeLerp(c1, c2, alpha: number): Color3
	local a = (typeof(c1) == "Color3") and c1 or Color3.fromRGB(54, 60, 86)
	local b = (typeof(c2) == "Color3") and c2 or Color3.fromRGB(152, 160, 192)
	return a:Lerp(b, alpha)
end

local function resolveBasePalette(st, themeModule)
	local mod = themeModule or ThemeMod
	if type(mod) == "table" and type(mod.getActivePalette) == "function" then
		local ok, pal = pcall(mod.getActivePalette, st)
		if ok and type(pal) == "table" then
			return normalizePalette(pal)
		end
	elseif type(mod) == "table" and type(mod.Palettes) == "table" then
		local idx = (type(st) == "table" and tonumber(st.paletteIndex)) or 1
		return normalizePalette(mod.Palettes[idx] or mod.Palettes[1] or DEFAULT_PALETTE)
	end
	return table.clone(DEFAULT_PALETTE)
end

local function adjustTone(col: Color3, tone: number, surfaceFactor: number?): Color3
	if typeof(col) ~= "Color3" or type(tone) ~= "number" or tone == 0 then
		return col
	end
	local h, s, v = col:ToHSV()
	local t = math.clamp(tone, -100, 100) / 100
	local factor = surfaceFactor or 1

	if t < 0 then
		local amt = (-t) * factor
		return Color3.fromHSV(
			h,
			math.clamp(s + amt * 0.16, 0, 1),
			math.clamp(v * (1 - amt * 0.35), 0.10, 1)
		)
	else
		local amt = t * factor
		return Color3.fromHSV(
			h,
			math.clamp(s * (1 - amt * 0.18), 0.14, 1),
			math.clamp(v + (1 - v) * (amt * 0.42), 0, 0.90)
		)
	end
end

local function getTonedPalette(st, themeModule)
	local base = resolveBasePalette(st, themeModule)
	local tone = (type(st) == "table" and tonumber(st.hueTone)) or 0
	if tone == 0 then
		return base
	end

	local out = table.clone(base)
	if typeof(out.Accent) == "Color3" then out.Accent = adjustTone(out.Accent, tone, 1.0) end
	if typeof(out.BgMain) == "Color3" then out.BgMain = adjustTone(out.BgMain, tone, 0.75) end
	if typeof(out.BgSidebar) == "Color3" then out.BgSidebar = adjustTone(out.BgSidebar, tone, 0.75) end
	if typeof(out.BgCard) == "Color3" then out.BgCard = adjustTone(out.BgCard, tone, 0.75) end
	if typeof(out.BgControl) == "Color3" then out.BgControl = adjustTone(out.BgControl, tone, 0.75) end
	if typeof(out.Line) == "Color3" then out.Line = adjustTone(out.Line, tone, 0.65) end
	return normalizePalette(out)
end

local function safeWindowNew(pg, st)
	local mod = WindowMod or rawget(_G, "WindowMod")
	if type(mod) == "table" and type(mod.new) == "function" then
		local ok, res = pcall(mod.new, pg, st)
		if ok and type(res) == "table" then
			return res
		end
		warn("[DivineHub] WindowMod.new failed:", tostring(res))
	end
	return { mainFrame = nil, navScroll = nil, contentScroll = nil }
end

local function safeSidebarNew(navScroll, contentScroll)
	local mod = SidebarMod or rawget(_G, "SidebarMod")
	if type(mod) == "table" and type(mod.new) == "function" then
		local ok, res = pcall(mod.new, navScroll, contentScroll)
		if ok and type(res) == "table" then
			return res
		end
		warn("[DivineHub] SidebarMod.new failed:", tostring(res))
	end

	local fallbackPages = {}
	return {
		navButtons = {},
		routePages = fallbackPages,
		activeRoute = "Server",
		createRoutePage = function(routeId: string)
			local f = Instance.new("Frame")
			f.Name = tostring(routeId) .. "Page"
			f.BackgroundTransparency = 1
			f.Size = UDim2.new(1, 0, 0, 0)
			f.AutomaticSize = Enum.AutomaticSize.Y
			if typeof(contentScroll) == "Instance" then
				f.Parent = contentScroll
			end
			fallbackPages[routeId] = f
			return f
		end,
		createMainNavItem = function(_routeId: string, titleText: string, _iconKey: string, order: number)
			local b = Instance.new("TextButton")
			b.LayoutOrder = order
			b.Size = UDim2.new(1, -16, 0, 34)
			b.Text = tostring(titleText or "")
			b.TextColor3 = Color3.fromRGB(238, 241, 255)
			b.BackgroundColor3 = Color3.fromRGB(38, 42, 62)
			b.BorderSizePixel = 0
			if typeof(navScroll) == "Instance" then
				b.Parent = navScroll
			end
			return b
		end,
		createSubNavItem = function(_routeId: string, labelText: string, _parentGroup: string, order: number)
			local b = Instance.new("TextButton")
			b.LayoutOrder = order
			b.Size = UDim2.new(1, -16, 0, 28)
			b.Text = "  • " .. tostring(labelText or "")
			b.TextColor3 = Color3.fromRGB(180, 190, 220)
			b.BackgroundColor3 = Color3.fromRGB(28, 31, 46)
			b.BorderSizePixel = 0
			if typeof(navScroll) == "Instance" then
				b.Parent = navScroll
			end
			return b
		end,
		connectZigZagLines = function() end,
		setGroupExpanded = function() end,
		collapseOtherGroups = function() end,
		toggleGroup = function() return true end,
	}
end

local state = (type(StateMod) == "table" and type(StateMod.state) == "table") and StateMod.state or {}
if type(state.autoUpgradePen) ~= "boolean" then state.autoUpgradePen = false end
if type(state.autoUpgradePond) ~= "boolean" then state.autoUpgradePond = false end

local applyDimGame = function() end
if type(ThemeMod) == "table" and type(ThemeMod.createDimOverlay) == "function" then
	local okDim, _, _, dimFn = pcall(ThemeMod.createDimOverlay, playerGui, state)
	if okDim and type(dimFn) == "function" then
		applyDimGame = dimFn
	end
end

local automation = (type(AutomationMod) == "table" and type(AutomationMod.new) == "function")
	and AutomationMod.new(localPlayer, playerGui, remotes)
	or {}

local components = (type(ComponentsMod) == "table" and type(ComponentsMod.new) == "function")
	and ComponentsMod.new(function()
		return getTonedPalette(state, ThemeMod)
	end)
	or {}

local window = safeWindowNew(playerGui, state)
local sidebar = safeSidebarNew(window and window.navScroll, window and window.contentScroll)

local homePage = sidebar.createRoutePage("Home")
local stealPage = sidebar.createRoutePage("Steal")
local farmPage = sidebar.createRoutePage("Farm")
local eventsPage = sidebar.createRoutePage("Events")
local playerPage = sidebar.createRoutePage("Player")
local sysPage = sidebar.createRoutePage("System")
local uiPage = sidebar.createRoutePage("UI")

local homeBtn = sidebar.createMainNavItem("Home", "Nhà", "home", 1, false)
local stealBtn = sidebar.createMainNavItem("Steal", "Trộm", "egg", 2, false)
local farmBtn = sidebar.createMainNavItem("Farm", "Farm", "farm", 3, false)
local eventsBtn = sidebar.createMainNavItem("Events", "Sự kiện", "event", 4, false)
local playerBtn = sidebar.createMainNavItem("Player", "Người chơi", "player", 5, false)

local sysBtn = sidebar.createMainNavItem("System", "Hệ thống", "settings", 6, true)
local serverSubBtn = sidebar.createSubNavItem("Server", "Server", "System", 7, 16, 48)
local webhookSubBtn = sidebar.createSubNavItem("Webhook", "Webhook", "System", 8, 28, 48)
local optimizeSubBtn = sidebar.createSubNavItem("Optimize", "Tối ưu", "System", 9, 16, 48)
local uiSubBtn = sidebar.createSubNavItem("UI", "Giao diện", "System", 10, 28, 48)
local configSubBtn = sidebar.createSubNavItem("Config", "Cấu hình", "System", 11, 16, 48)

if type(sidebar.setGroupExpanded) == "function" then
	pcall(sidebar.setGroupExpanded, "System", true)
end

local trainRefs, upgradeRefs, throwRefs, systemRefs, uiRefs, playerRefs
local isProgrammaticScroll = false

local function applyNavSelectionStyles(pal)
	pal = normalizePalette(pal)
	if not sidebar or type(sidebar.navButtons) ~= "table" then
		return
	end
	local activeNav = sidebar.navButtons[sidebar.activeRoute]
	local activeParentGroup = activeNav and activeNav.parentGroup or nil

	for rId, item in pairs(sidebar.navButtons) do
		if type(item) == "table" then
			local selected = (sidebar.activeRoute == rId)
			if item.isSub then
				if item.ringOuter then item.ringOuter.BackgroundColor3 = pal.BgSidebar end
				if item.ringStroke then
					item.ringStroke.Color = selected and Color3.fromRGB(255, 255, 255) or safeLerp(pal.Line, pal.Muted, 0.35)
					item.ringStroke.Thickness = selected and 1.6 or 1.25
				end
				if item.centerDot then
					item.centerDot.Visible = true
					item.centerDot.BackgroundColor3 = selected and Color3.fromRGB(255, 255, 255) or safeLerp(pal.Muted, pal.Text, 0.3)
					item.centerDot.Size = selected and UDim2.fromOffset(6, 6) or UDim2.fromOffset(4, 4)
				end
				if item.label then
					item.label.TextColor3 = selected and pal.Text or safeLerp(pal.Muted, pal.Text, 0.58)
					item.label.Font = selected and Enum.Font.GothamBold or Enum.Font.GothamMedium
				end
			else
				local groupActive = selected or (activeParentGroup == rId)
				if item.button then
					item.button.BackgroundColor3 = groupActive and pal.ActiveTabBg or Color3.fromRGB(0, 0, 0)
					item.button.BackgroundTransparency = groupActive and 0.04 or 1
				end
				if item.bar then
					item.bar.Visible = groupActive
					item.bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				end
				local fg = groupActive and pal.Text or safeLerp(pal.Muted, pal.Text, 0.55)
				if type(item.setIconColor) == "function" then
					pcall(item.setIconColor, fg)
				end
				if item.label then
					item.label.TextColor3 = fg
					item.label.Font = Enum.Font.GothamMedium
				end
				if item.arrow then
					item.arrow.TextColor3 = pal.Muted
				end
			end
		end
	end
end

local function applyAllStyles()
	local ok, err = pcall(function()
		local pal = getTonedPalette(state, ThemeMod)
		local opacity = tonumber(state and state.opacityPercent) or 100
		local transp = math.clamp((100 - opacity) / 100, 0, 0.55)

		if window and window.mainFrame then
			window.mainFrame.BackgroundColor3 = pal.BgMain
			window.mainFrame.BackgroundTransparency = transp
			if window.mainStroke then
				window.mainStroke.Color = pal.Line
			end
		end

		if window and window.sidebar then
			window.sidebar.BackgroundColor3 = pal.BgSidebar
			window.sidebar.BackgroundTransparency = math.clamp(transp + 0.01, 0, 0.6)
			if window.sideRightBorder then
				window.sideRightBorder.BackgroundColor3 = pal.Line
			end
		end

		if window and window.logoBadge then
			window.logoBadge.BackgroundColor3 = pal.OrbB
			if window.logoCutout then window.logoCutout.BackgroundColor3 = pal.BgSidebar end
			if window.cutoutStroke then window.cutoutStroke.Color = pal.BgCard end
			if window.logoGlyph then window.logoGlyph.TextColor3 = pal.Text end
			if window.brandTitle then window.brandTitle.TextColor3 = pal.Text end
			if window.brandSub then window.brandSub.TextColor3 = pal.Muted end
		end

		if window and window.searchWrap then
			window.searchWrap.BackgroundColor3 = pal.BgCard
			if window.searchStroke then window.searchStroke.Color = pal.Line end
			if window.searchIconParts then
				for _, s in ipairs(window.searchIconParts.strokes or {}) do
					s.Color = pal.Muted
				end
				for _, f in ipairs(window.searchIconParts.fills or {}) do
					f.BackgroundColor3 = pal.Muted
				end
			end
			if window.searchBox then
				window.searchBox.TextColor3 = pal.Text
				window.searchBox.PlaceholderColor3 = pal.Muted
			end
		end

		if window and window.topBar then
			window.topBar.BackgroundTransparency = 1
			if window.topDivider then window.topDivider.BackgroundColor3 = pal.Line end
			if window.pageTitleLabel then window.pageTitleLabel.TextColor3 = pal.Text end
			if window.statusPill then
				window.statusPill.BackgroundColor3 = pal.BgCard
				local activeFlag = (state and (state.autoTrainEnabled or state.autoThrowEnabled or state.autoUpgradePen or state.autoUpgradePond or state.autoUpgradeAll)) and true or false
				window.statusPill.TextColor3 = activeFlag and pal.Accent or pal.Muted
			end
			if window.collapseBtn then
				window.collapseBtn.BackgroundColor3 = pal.BgControl
				window.collapseBtn.TextColor3 = pal.Text
			end
		end

		applyNavSelectionStyles(pal)

		if sidebar and type(sidebar.connectZigZagLines) == "function" then
			pcall(sidebar.connectZigZagLines, safeLerp(pal.Line, pal.Muted, 0.2))
		end

		if type(components) == "table" then
			for _, hTag in ipairs(components.headerTags or {}) do
				if hTag then hTag.TextColor3 = pal.Muted end
			end
			for _, hTitle in ipairs(components.headerTitles or {}) do
				if hTitle then hTitle.TextColor3 = pal.Text end
			end
			for _, cardBundle in ipairs(components.cardBundles or {}) do
				if type(cardBundle) == "table" then
					if cardBundle.card then
						cardBundle.card.BackgroundColor3 = pal.BgCard
						cardBundle.card.BackgroundTransparency = math.clamp(transp + 0.03, 0, 0.6)
					end
					if cardBundle.stroke then cardBundle.stroke.Color = pal.Line end
					if cardBundle.grip then cardBundle.grip.TextColor3 = pal.Muted end
					if cardBundle.lbl then cardBundle.lbl.TextColor3 = pal.Text end
					if cardBundle.div then cardBundle.div.BackgroundColor3 = pal.Line end
				end
			end

			for _, tItem in ipairs(components.toggleRegistry or {}) do
				if type(tItem) == "table" then
					if tItem.label then tItem.label.TextColor3 = pal.Text end
					if type(tItem.paint) == "function" then
						pcall(tItem.paint, pal.Accent, pal.BgControl)
					end
				end
			end

			for _, sItem in ipairs(components.sliderRegistry or {}) do
				if type(sItem) == "table" then
					if sItem.label then sItem.label.TextColor3 = pal.Text end
					if sItem.track then sItem.track.BackgroundColor3 = pal.BgControl end
					if sItem.fill then sItem.fill.BackgroundColor3 = pal.Accent end
					if sItem.valBox then
						sItem.valBox.BackgroundColor3 = pal.BgControl
						sItem.valBox.TextColor3 = pal.Text
					end
					if sItem.valStroke then sItem.valStroke.Color = pal.Line end
				end
			end

			for _, kItem in ipairs(components.keybindRegistry or {}) do
				if type(kItem) == "table" then
					if kItem.label then kItem.label.TextColor3 = pal.Text end
					if kItem.btn then
						kItem.btn.BackgroundColor3 = pal.BgControl
						kItem.btn.TextColor3 = pal.Text
					end
					if kItem.stroke then kItem.stroke.Color = pal.Line end
				end
			end
		end

		if trainRefs and type(trainRefs.infoCells) == "table" then
			for _, infoCell in ipairs(trainRefs.infoCells) do
				if infoCell then infoCell.TextColor3 = pal.Text end
			end
		end

		if throwRefs and type(throwRefs.infoCells) == "table" then
			for _, infoCell in ipairs(throwRefs.infoCells) do
				if infoCell then infoCell.TextColor3 = pal.Text end
			end
		end

		if playerRefs and type(playerRefs.applyTheme) == "function" then
			pcall(playerRefs.applyTheme)
		end

		if systemRefs and type(systemRefs.applyTheme) == "function" then
			pcall(systemRefs.applyTheme)
		end

		if uiRefs and type(uiRefs.swatchCards) == "table" then
			for _, sw in ipairs(uiRefs.swatchCards) do
				if type(sw) == "table" then
					local chosen = (sw.index == (state and state.paletteIndex))
					if sw.btn then
						sw.btn.BackgroundColor3 = pal.BgCard
						sw.btn.BackgroundTransparency = math.clamp(transp + 0.02, 0, 0.58)
					end
					if sw.stroke then
						sw.stroke.Color = chosen and pal.Text or pal.Line
						sw.stroke.Thickness = chosen and 1.6 or 1
					end
					if sw.label then
						sw.label.TextColor3 = chosen and pal.Text or pal.Muted
					end
				end
			end
		end
	end)

	if not ok then
		warn("[DivineHub] applyAllStyles caught error:", tostring(err))
	end
end

local function setHubStatus(text: string, color: Color3?)
	if window and window.statusPill then
		window.statusPill.Text = tostring(text)
		if typeof(color) == "Color3" then
			window.statusPill.TextColor3 = color
		end
	end
end

local function appendHubLog(msg: string)
	print("[DivineHub] " .. tostring(msg))
end

local function makeUpgradeCard(parent: Instance, titleText: string)
	if type(components) == "table" and type(components.createSubGroupCard) == "function" then
		local okCard, resCard = pcall(components.createSubGroupCard, parent, titleText, 10, "Farm")
		if okCard and typeof(resCard) == "Instance" then
			return resCard
		end
	end
	local f = Instance.new("Frame")
	f.Name = titleText .. "Card"
	f.BackgroundColor3 = Color3.fromRGB(28, 31, 46)
	f.BorderSizePixel = 0
	f.Size = UDim2.new(1, 0, 0, 140)
	f.Parent = parent
	return f
end

local function makeUpgradeToggleRow(parent: Instance, labelText: string, _desc: string, defaultVal: boolean, onChanged)
	if type(components) == "table" and type(components.createToggleRow) == "function" then
		local okRow, resRow = pcall(components.createToggleRow, parent, labelText, defaultVal, onChanged)
		if okRow and type(resRow) == "table" then
			return resRow
		end
	end
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.Text = labelText .. ": " .. (defaultVal and "ON" or "OFF")
	btn.Parent = parent
	local cur = defaultVal
	btn.MouseButton1Click:Connect(function()
		cur = not cur
		btn.Text = labelText .. ": " .. (cur and "ON" or "OFF")
		if type(onChanged) == "function" then onChanged(cur) end
	end)
	return {
		Set = function(v: boolean, silent: boolean?)
			cur = (v == true)
			btn.Text = labelText .. ": " .. (cur and "ON" or "OFF")
			if not silent and type(onChanged) == "function" then onChanged(cur) end
		end,
	}
end

local function makeUpgradeActionRow(parent: Instance, labelText: string, _desc: string, btnText: string, onClick)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.Text = labelText .. " [" .. btnText .. "]"
	btn.Parent = parent
	btn.MouseButton1Click:Connect(function()
		if type(onClick) == "function" then onClick() end
	end)
	return btn
end

local ctx = {
	state = state,
	theme = ThemeMod,
	automation = automation,
	components = components,
	window = window,
	sidebar = sidebar,
	SidebarMod = SidebarMod,
	applyDimGame = applyDimGame,
	applyAllStyles = applyAllStyles,
	loadModule = loadModule,
}

local function buildInfoPage(page: Instance, idxTag: string, titleText: string, cardTitle: string, routeId: string)
	if type(components) == "table" then
		if type(components.createSectionHeader) == "function" then
			local okH, errH = pcall(components.createSectionHeader, page, idxTag, titleText, 1)
			if not okH then warn("[DivineHub] createSectionHeader failed:", tostring(errH)) end
		end
		if type(components.createSubGroupCard) == "function" then
			local okC, errC = pcall(components.createSubGroupCard, page, cardTitle, 2, routeId)
			if not okC then warn("[DivineHub] createSubGroupCard failed:", tostring(errC)) end
		end
	end
end

buildInfoPage(homePage, "01", "NHÀ", "TỔNG QUAN", "Home")
buildInfoPage(stealPage, "02", "TRỘM", "CHỨC NĂNG TRỘM", "Steal")

if type(ThrowTab) == "table" and type(ThrowTab.build) == "function" then
	local okTh, resTh = pcall(ThrowTab.build, stealPage, ctx)
	if okTh then
		throwRefs = resTh
	else
		warn("[DivineHub] ThrowTab.build failed:", tostring(resTh))
	end
end

if type(TrainTab) == "table" and type(TrainTab.build) == "function" then
	local okTrain, resTrain = pcall(TrainTab.build, farmPage, ctx)
	if okTrain then
		trainRefs = resTrain
	else
		warn("[DivineHub] TrainTab.build failed:", tostring(resTrain))
	end
end

if type(UpgradeTab) == "table" and type(UpgradeTab.build) == "function" then
	local upgradeCtx = table.clone(ctx)
	upgradeCtx.ui = { palette = getTonedPalette(state, ThemeMod) }
	upgradeCtx.farmPage = farmPage
	upgradeCtx.setStatus = setHubStatus
	upgradeCtx.appendLog = appendHubLog
	upgradeCtx.makeCard = makeUpgradeCard
	upgradeCtx.makeToggleRow = makeUpgradeToggleRow
	upgradeCtx.makeActionRow = makeUpgradeActionRow

	local okUpg, resUpg = pcall(UpgradeTab.build, upgradeCtx)
	if okUpg then
		upgradeRefs = resUpg
	else
		warn("[DivineHub] UpgradeTab.build failed:", tostring(resUpg))
	end
end

buildInfoPage(eventsPage, "04", "SỰ KIỆN", "SỰ KIỆN HIỆN TẠI", "Events")

if type(PlayerTab) == "table" and type(PlayerTab.build) == "function" then
	local okP, resP = pcall(PlayerTab.build, playerPage, ctx)
	if okP then
		playerRefs = resP
	else
		warn("[DivineHub] PlayerTab.build failed:", tostring(resP))
		buildInfoPage(playerPage, "05", "NGƯỜI CHƠI", "THÔNG TIN NGƯỜI CHƠI", "Player")
	end
else
	buildInfoPage(playerPage, "05", "NGƯỜI CHƠI", "THÔNG TIN NGƯỜI CHƠI", "Player")
end

if type(SystemTab) == "table" and type(SystemTab.build) == "function" then
	local okSys, resSys = pcall(SystemTab.build, sysPage, ctx)
	if okSys then
		systemRefs = resSys
	else
		warn("[DivineHub] SystemTab.build failed:", tostring(resSys))
	end
end

if type(UITab) == "table" and type(UITab.build) == "function" then
	local okUi, resUi = pcall(UITab.build, uiPage, ctx)
	if okUi then
		uiRefs = resUi
	else
		warn("[DivineHub] UITab.build failed:", tostring(resUi))
	end
end

applyAllStyles()

local function scrollToSystemSection(targetKey: string)
	isProgrammaticScroll = true
	task.defer(function()
		local scroll = window and window.contentScroll
		if not scroll then
			isProgrammaticScroll = false
			return
		end
		if targetKey == "Server" or targetKey == "System" then
			scroll.CanvasPosition = Vector2.new(0, 0)
		else
			local sec = systemRefs and systemRefs.sections and systemRefs.sections[targetKey]
			if sec and sec.AbsolutePosition and scroll.AbsolutePosition then
				local deltaY = sec.AbsolutePosition.Y - scroll.AbsolutePosition.Y
				local targetY = math.max(0, scroll.CanvasPosition.Y + deltaY - 8)
				scroll.CanvasPosition = Vector2.new(0, targetY)
			end
		end
		task.wait(0.05)
		isProgrammaticScroll = false
	end)
end

local function selectRoute(routeId: string)
	if routeId == "Train" then
		routeId = "Farm"
	end
	if routeId == "System" then
		routeId = "Server"
	end

	local isSystemGroup = (routeId == "Server" or routeId == "Webhook" or routeId == "Optimize" or routeId == "UI" or routeId == "Config")
	local pageKey = isSystemGroup and "System" or routeId

	sidebar.activeRoute = routeId
	for k, page in pairs(sidebar.routePages or {}) do
		if typeof(page) == "Instance" and page:IsA("GuiObject") then
			page.Visible = (k == pageKey)
		end
	end

	if isSystemGroup then
		if type(sidebar.setGroupExpanded) == "function" then
			pcall(sidebar.setGroupExpanded, "System", true)
		end
	elseif type(sidebar.collapseOtherGroups) == "function" then
		pcall(sidebar.collapseOtherGroups, nil)
	end

	local navInfo = sidebar.navButtons and sidebar.navButtons[routeId]
	if navInfo and window and window.pageTitleLabel then
		window.pageTitleLabel.Text = isSystemGroup and "HỆ THỐNG" or (navInfo.title or routeId)
	end

	applyAllStyles()

	if isSystemGroup then
		scrollToSystemSection(routeId)
	end
end

local systemOrderKeys = { "Server", "Webhook", "Optimize", "UI", "Config" }
if window and typeof(window.contentScroll) == "Instance" then
	window.contentScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if isProgrammaticScroll or not sysPage.Visible or not systemRefs or not systemRefs.sections then
			return
		end
		local scroll = window.contentScroll
		local scrollTop = scroll.AbsolutePosition.Y + 24
		local matchedKey = "Server"

		for _, key in ipairs(systemOrderKeys) do
			local sec = systemRefs.sections[key]
			if sec and sec.Visible and sec.AbsolutePosition.Y <= scrollTop then
				matchedKey = key
			end
		end

		if sidebar.activeRoute ~= matchedKey then
			sidebar.activeRoute = matchedKey
			applyNavSelectionStyles(getTonedPalette(state, ThemeMod))
		end
	end)
end

local function bindClick(btn, routeId: string)
	if typeof(btn) == "Instance" and btn:IsA("GuiButton") then
		btn.MouseButton1Click:Connect(function()
			selectRoute(routeId)
		end)
	end
end

bindClick(homeBtn, "Home")
bindClick(stealBtn, "Steal")
bindClick(farmBtn, "Farm")
bindClick(eventsBtn, "Events")
bindClick(playerBtn, "Player")
bindClick(sysBtn, "System")
bindClick(serverSubBtn, "Server")
bindClick(webhookSubBtn, "Webhook")
bindClick(optimizeSubBtn, "Optimize")
bindClick(uiSubBtn, "UI")
bindClick(configSubBtn, "Config")

if window and typeof(window.searchBox) == "Instance" and window.searchBox:IsA("TextBox") then
	window.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local q = string.lower(string.gsub(window.searchBox.Text, "^%s*(.-)%s*$", "%1"))
		if q == "" then
			for _, entry in ipairs((type(components) == "table" and components.searchableEntries) or {}) do
				if entry.widget then entry.widget.Visible = true end
			end
			return
		end
		local firstMatchRoute = nil
		for _, entry in ipairs((type(components) == "table" and components.searchableEntries) or {}) do
			local kw = string.lower(tostring(entry.keyword or ""))
			local matched = string.find(kw, q, 1, true) ~= nil
			if entry.widget then entry.widget.Visible = matched end
			if matched and not firstMatchRoute then
				firstMatchRoute = entry.routeId
			end
		end
		if firstMatchRoute and sidebar.activeRoute ~= firstMatchRoute then
			selectRoute(firstMatchRoute)
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard and state.toggleKey and input.KeyCode == state.toggleKey then
		if window and window.mainFrame then
			window.mainFrame.Visible = not window.mainFrame.Visible
		end
	end
end)

selectRoute("Server")

-- [PATCH 1] Train & Tap x2: thêm guard EnPeche + cooldown để không spam
local lastTrainStartAt = 0
local lastTapAt = 0

task.spawn(function()
	while window and typeof(window.screenGui) == "Instance" and window.screenGui.Parent do
		local isFishing = localPlayer:GetAttribute("EnPeche") == true
		if type(automation) == "table" and type(automation.readRealTrainSnapshot) == "function" then
			local okSnap, snap = pcall(automation.readRealTrainSnapshot)
			if okSnap and type(snap) == "table" and trainRefs then
				pcall(function()
					if trainRefs.lblLv then trainRefs.lblLv.Text = "Level: " .. tostring(snap.levelText) .. " (" .. tostring(snap.xpText) .. ")" end
					if trainRefs.lblPower then trainRefs.lblPower.Text = "Power: " .. tostring(snap.throwPower) .. " (" .. tostring(snap.adminTrain2x) .. ")" end
					if trainRefs.lblMoney then trainRefs.lblMoney.Text = "Money: " .. tostring(snap.money) .. " (" .. tostring(snap.income) .. ")" end
					if trainRefs.lblOwner then trainRefs.lblOwner.Text = "Owner: " .. (snap.ownedOk and ("OK (" .. tostring(snap.ownerTag) .. ")") or "NO OWNER") end
					if trainRefs.lblDummy then trainRefs.lblDummy.Text = "Dummy: " .. (snap.dummy and (snap.dummy.isMax and "MAX" or tostring(snap.dummy.costText)) or "N/A") end
					if trainRefs.lblPlot then trainRefs.lblPlot.Text = "Plot: " .. (snap.plot and (snap.plot.isMax and "MAX" or tostring(snap.plot.costText)) or "N/A") end
				end)

				local now = os.clock()
				if state.autoTrainEnabled and not isFishing and snap.ownedOk and not snap.isTraining and (now - lastTrainStartAt) >= 3 then
					lastTrainStartAt = now
					if type(automation.startTraining) == "function" then
						pcall(automation.startTraining)
					elseif type(automation.invokeRemoteFn) == "function" then
						pcall(automation.invokeRemoteFn, "Training_Start")
					end
				end
				if state.autoTapX2Enabled and not isFishing and (snap.isTraining or state.autoTrainEnabled) and (now - lastTapAt) >= 2.5 then
					lastTapAt = now
					if type(automation.triggerTapBonus) == "function" then
						pcall(automation.triggerTapBonus)
					end
				end
			end
		end

		if throwRefs and type(throwRefs.refreshTelemetry) == "function" then
			pcall(throwRefs.refreshTelemetry)
		end

		task.wait((type(StateMod) == "table" and tonumber(StateMod.DEFAULT_TRAIN_INTERVAL)) or 0.5)
	end
end)

-- [PATCH 2] Upgrade: khớp sign theo Pen hiện tại, bỏ qua khi MAX, refresh UpgradeTab
local penUpgradeRemote = ReplicatedStorage:FindFirstChild("PenUpgrade") and ReplicatedStorage.PenUpgrade:FindFirstChild("PenAction")
local pondUpgradeRemote = ReplicatedStorage:FindFirstChild("PondUpgrade") and ReplicatedStorage.PondUpgrade:FindFirstChild("PondAction")

task.spawn(function()
	while window and typeof(window.screenGui) == "Instance" and window.screenGui.Parent do
		local penIdx = tonumber(localPlayer:GetAttribute("Pen")) or 1
		local penSignName = "UpgradeSign_Pen" .. tostring(penIdx)
		local pondSignName = "UpgradeSign_Pond" .. tostring(penIdx)

		local wantPen = (state and (state.autoUpgradePen or state.autoUpgradeAll)) == true
		local wantPond = (state and (state.autoUpgradePond or state.autoUpgradeAll)) == true

		if type(automation) == "table" then
			if wantPen then
				if type(automation.tryUpgrade) == "function" then
					local info = type(automation.readUpgradeSign) == "function" and automation.readUpgradeSign(penSignName) or nil
					if not (info and info.isMax) then
						pcall(automation.tryUpgrade, penSignName, "PenAction")
					end
				elseif penUpgradeRemote and penUpgradeRemote:IsA("RemoteEvent") then
					pcall(function() penUpgradeRemote:FireServer() end)
				end
			end
			if wantPond then
				if type(automation.tryUpgrade) == "function" then
					local info = type(automation.readUpgradeSign) == "function" and automation.readUpgradeSign(pondSignName) or nil
					if not (info and info.isMax) then
						pcall(automation.tryUpgrade, pondSignName, "PondAction")
					end
				elseif pondUpgradeRemote and pondUpgradeRemote:IsA("RemoteEvent") then
					pcall(function() pondUpgradeRemote:FireServer() end)
				end
			end
		end

		if upgradeRefs and type(upgradeRefs.refresh) == "function" then
			pcall(upgradeRefs.refresh)
		end

		task.wait((type(StateMod) == "table" and tonumber(StateMod.DEFAULT_UPGRADE_COOLDOWN)) or 1.5)
	end
end)

-- [PATCH 3] Throw: giữ nguyên luồng, đảm bảo autoThrowBusy luôn được giải phóng
local autoThrowBusy = false
task.spawn(function()
	while window and typeof(window.screenGui) == "Instance" and window.screenGui.Parent do
		if state and state.autoThrowEnabled and not autoThrowBusy and type(automation) == "table" then
			autoThrowBusy = true
			local okThrow, errThrow = pcall(function()
				if (state.autoTpThrowSpot == nil or state.autoTpThrowSpot == true) and type(automation.teleportToThrowSpot) == "function" then
					automation.teleportToThrowSpot()
				end
				if type(automation.stepAutoThrow) == "function" then
					automation.stepAutoThrow(tonumber(state.throwTargetMarker) or 20)
				end
			end)
			autoThrowBusy = false
			if not okThrow then
				warn("[DivineHub] autoThrow failed:", tostring(errThrow))
			end
		end
		task.wait(0.25)
	end
end)