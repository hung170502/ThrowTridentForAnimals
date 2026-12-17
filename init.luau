-- DivineHub/init.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

for _, name in ipairs({ "DivineStyleHubUI", "DivineGameDimOverlay" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

-- Module loader: ưu tiên tải từ GitHub Raw của repo hung170502/ThrowTridentForAnimals, có dự phòng local
local BASE_URL = "https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/"
local BASE_PATH = "DivineHub/"
local moduleCache = {}

local function stripBom(text: string): string
	if type(text) ~= "string" then
		return text
	end
	-- UTF-8 BOM (EF BB BF)
	if string.sub(text, 1, 3) == "\239\187\191" then
		text = string.sub(text, 4)
	end
	-- UTF-16 BE BOM (FE FF) hoặc UTF-16 LE BOM (FF FE) nếu có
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

	if typeof(game.HttpGet) == "function" or pcall(function() return game:HttpGet(BASE_URL .. relPath) end) then
		local okHttp, body = pcall(function()
			return game:HttpGet(BASE_URL .. relPath .. "?t=" .. tostring(os.clock()))
		end)
		if okHttp and type(body) == "string" and #body > 0 then
			src = stripBom(body)
		end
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
local TrainTab = loadModule("tabs/TrainTab.luau")
local SystemTab = loadModule("tabs/SystemTab.luau")
local UITab = loadModule("tabs/UITab.luau")
local okPlayerTab, PlayerTab = pcall(loadModule, "tabs/customers/PlayerTab.luau")
if not okPlayerTab then
	PlayerTab = nil
end

local function __safeWindowNew(pg, st)
	local mod = WindowMod or rawget(_G, "WindowMod")
	if type(mod) == "table" and type(mod.new) == "function" then
		return mod.new(pg, st)
	end
	return { mainFrame = nil, navScroll = nil, contentScroll = nil }
end

local function __safeSidebarNew(navScroll, contentScroll)
	local mod = SidebarMod or rawget(_G, "SidebarMod")
	if type(mod) == "table" and type(mod.new) == "function" then
		return mod.new(navScroll, contentScroll)
	end
	return {
		createRoutePage = function()
			local f = Instance.new("Frame")
			f.BackgroundTransparency = 1
			f.Size = UDim2.fromScale(1, 1)
			return f
		end,
		connectZigZagLines = function() end,
		setGroupExpanded = function() end,
		collapseOtherGroups = function() end,
		toggleGroup = function() return true end,
	}
end

local state = StateMod.state
local _, _, applyDimGame = ThemeMod.createDimOverlay(playerGui, state)
local automation = AutomationMod.new(localPlayer, playerGui, remotes)
local components = ComponentsMod.new(function()
	return getTonedPalette(state, ThemeMod)
end)
local window = __safeWindowNew(playerGui, state)
local sidebar = __safeSidebarNew(window.navScroll, window.contentScroll)

-- Khởi tạo các trang
local homePage = sidebar.createRoutePage("Home")
local stealPage = sidebar.createRoutePage("Steal")
local farmPage = sidebar.createRoutePage("Farm")
local eventsPage = sidebar.createRoutePage("Events")
local playerPage = sidebar.createRoutePage("Player")
local sysPage = sidebar.createRoutePage("System")
local uiPage = sidebar.createRoutePage("UI")

-- Sidebar: tab chính + sub-tab zig-zag cho Người chơi và Hệ thống
local homeBtn = sidebar.createMainNavItem("Home", "Nhà", "home", 1, false)
local stealBtn = sidebar.createMainNavItem("Steal", "Trộm", "egg", 2, false)
local farmBtn = sidebar.createMainNavItem("Farm", "Farm", "farm", 3, false)
local eventsBtn = sidebar.createMainNavItem("Events", "Sự kiện", "event", 4, false)

local playerBtn = sidebar.createMainNavItem("Player", "Người chơi", "player", 5, true)
local espSubBtn = sidebar.createSubNavItem("PlayerESP", "ESP", "Player", 6, 16, 48)
local moveSubBtn = sidebar.createSubNavItem("PlayerMove", "Di chuyển", "Player", 7, 28, 48)
local combatSubBtn = sidebar.createSubNavItem("PlayerCombat", "Chiến đấu", "Player", 8, 16, 48)

local sysBtn = sidebar.createMainNavItem("System", "Hệ thống", "settings", 9, true)
local serverSubBtn = sidebar.createSubNavItem("Server", "Server", "System", 10, 16, 48)
local webhookSubBtn = sidebar.createSubNavItem("Webhook", "Webhook", "System", 11, 28, 48)
local optimizeSubBtn = sidebar.createSubNavItem("Optimize", "Tối ưu", "System", 12, 16, 48)
local uiSubBtn = sidebar.createSubNavItem("UI", "Giao diện", "System", 13, 28, 48)
local configSubBtn = sidebar.createSubNavItem("Config", "Cấu hình", "System", 14, 16, 48)

-- Mặc định mở System và thu gọn Player; khi nhấn Người chơi sẽ đảo lại
if type(sidebar.setGroupExpanded) == "function" then
	sidebar.setGroupExpanded("Player", false)
	sidebar.setGroupExpanded("System", true)
end

local trainRefs, systemRefs, uiRefs, playerRefs
local isProgrammaticScroll = false

local function applyNavSelectionStyles(pal)
	local activeNav = sidebar.navButtons[sidebar.activeRoute]
	local activeParentGroup = activeNav and activeNav.parentGroup or nil

	for rId, item in pairs(sidebar.navButtons) do
		local selected = (sidebar.activeRoute == rId)
		if item.isSub then
			item.ringOuter.BackgroundColor3 = pal.BgSidebar
			item.ringStroke.Color = selected and Color3.fromRGB(255, 255, 255) or pal.Line:Lerp(pal.Muted, 0.35)
			item.ringStroke.Thickness = selected and 1.6 or 1.25
			item.centerDot.Visible = true
			item.centerDot.BackgroundColor3 = selected and Color3.fromRGB(255, 255, 255) or pal.Muted:Lerp(pal.Text, 0.3)
			item.centerDot.Size = selected and UDim2.fromOffset(6, 6) or UDim2.fromOffset(4, 4)
			item.label.TextColor3 = selected and pal.Text or pal.Muted:Lerp(pal.Text, 0.58)
			item.label.Font = selected and Enum.Font.GothamBold or Enum.Font.GothamMedium
		else
			local groupActive = selected or (activeParentGroup == rId)
			item.button.BackgroundColor3 = groupActive and pal.ActiveTabBg or Color3.fromRGB(0, 0, 0)
			item.button.BackgroundTransparency = groupActive and 0.04 or 1
			item.bar.Visible = groupActive
			item.bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			local fg = groupActive and pal.Text or pal.Muted:Lerp(pal.Text, 0.55)
			item.setIconColor(fg)
			item.label.TextColor3 = fg
			item.label.Font = Enum.Font.GothamMedium
			item.arrow.TextColor3 = pal.Muted
		end
	end
end

local function shiftTone(col: Color3, tone: number): Color3
	if typeof(col) ~= "Color3" or type(tone) ~= "number" or tone == 0 then
		return col
	end
	local h, s, v = col:ToHSV()
	local shiftedH = (h + (tone / 100) * 0.45) % 1
	if shiftedH < 0 then
		shiftedH += 1
	end
	return Color3.fromHSV(shiftedH, s, v)
end

local DEFAULT_PALETTE = {
	Accent = Color3.fromRGB(115, 125, 245),
	BgMain = Color3.fromRGB(20, 22, 34),
	BgSidebar = Color3.fromRGB(16, 18, 28),
	BgCard = Color3.fromRGB(28, 31, 46),
	BgControl = Color3.fromRGB(38, 42, 62),
	Line = Color3.fromRGB(54, 60, 86),
	Text = Color3.fromRGB(238, 241, 255),
	Muted = Color3.fromRGB(152, 160, 192),
}

local function resolveBasePalette(state, themeModule)
	local mod = themeModule or ThemeMod
	if type(mod) == "table" and type(mod.getActivePalette) == "function" then
		local ok, pal = pcall(mod.getActivePalette, state)
		if ok and type(pal) == "table" then
			return pal
		end
	elseif type(mod) == "table" and type(mod.Palettes) == "table" then
		local idx = (type(state) == "table" and tonumber(state.paletteIndex)) or 1
		return mod.Palettes[idx] or mod.Palettes[1] or DEFAULT_PALETTE
	end
	return DEFAULT_PALETTE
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

local function getTonedPalette(state, themeModule)
	local base = resolveBasePalette(state, themeModule)
	local tone = (type(state) == "table" and tonumber(state.hueTone)) or 0
	if tone == 0 or type(base) ~= "table" then
		return base
	end

	local out = table.clone(base)
	if out.Accent then out.Accent = adjustTone(out.Accent, tone, 1.0) end
	if out.BgMain then out.BgMain = adjustTone(out.BgMain, tone, 0.75) end
	if out.BgSidebar then out.BgSidebar = adjustTone(out.BgSidebar, tone, 0.75) end
	if out.BgCard then out.BgCard = adjustTone(out.BgCard, tone, 0.75) end
	if out.BgControl then out.BgControl = adjustTone(out.BgControl, tone, 0.75) end
	if out.Line then out.Line = adjustTone(out.Line, tone, 0.65) end
	return out
end

local function __setUiVisible(visible: boolean)
	pcall(function()
		local w = rawget(_G, "window") or window
		if type(w) == "table" then
			if typeof(w.mainFrame) == "Instance" then
				w.mainFrame.Visible = visible
			end
			if typeof(w.screenGui) == "Instance" then
				w.screenGui.Enabled = visible
			elseif typeof(w.mainFrame) == "Instance" then
				local sg = w.mainFrame:FindFirstAncestorOfClass("ScreenGui")
				if sg then
					sg.Enabled = visible
				end
			end
		end
	end)
end

local function applyAllStyles()
	local pal = getTonedPalette(state, ThemeMod)
	local transp = math.clamp((100 - state.opacityPercent) / 100, 0, 0.55)

	window.mainFrame.BackgroundColor3 = pal.BgMain
	window.mainFrame.BackgroundTransparency = transp
	window.mainStroke.Color = pal.Line

	window.sidebar.BackgroundColor3 = pal.BgSidebar
	window.sidebar.BackgroundTransparency = math.clamp(transp + 0.01, 0, 0.6)
	window.sideRightBorder.BackgroundColor3 = pal.Line

	window.logoBadge.BackgroundColor3 = pal.OrbB
	window.logoCutout.BackgroundColor3 = pal.BgSidebar
	window.cutoutStroke.Color = pal.BgCard
	window.logoGlyph.TextColor3 = pal.Text
	window.brandTitle.TextColor3 = pal.Text
	window.brandSub.TextColor3 = pal.Muted

	window.searchWrap.BackgroundColor3 = pal.BgCard
	window.searchStroke.Color = pal.Line
	for _, s in ipairs(window.searchIconParts.strokes) do
		s.Color = pal.Muted
	end
	for _, f in ipairs(window.searchIconParts.fills) do
		f.BackgroundColor3 = pal.Muted
	end
	window.searchBox.TextColor3 = pal.Text
	window.searchBox.PlaceholderColor3 = pal.Muted

	window.topBar.BackgroundTransparency = 1
	window.topDivider.BackgroundColor3 = pal.Line
	window.pageTitleLabel.TextColor3 = pal.Text

	window.statusPill.BackgroundColor3 = pal.BgCard
	window.statusPill.TextColor3 = state.autoTrainEnabled and pal.Accent or pal.Muted

	window.collapseBtn.BackgroundColor3 = pal.BgControl
	window.collapseBtn.TextColor3 = pal.Text

	applyNavSelectionStyles(pal)
	sidebar.connectZigZagLines(pal.Line:Lerp(pal.Muted, 0.2))

	for _, hTag in ipairs(components.headerTags) do
		hTag.TextColor3 = pal.Muted
	end
	for _, hTitle in ipairs(components.headerTitles) do
		hTitle.TextColor3 = pal.Text
	end
	for _, cardBundle in ipairs(components.cardBundles) do
		cardBundle.card.BackgroundColor3 = pal.BgCard
		cardBundle.card.BackgroundTransparency = math.clamp(transp + 0.03, 0, 0.6)
		cardBundle.stroke.Color = pal.Line
		cardBundle.grip.TextColor3 = pal.Muted
		cardBundle.lbl.TextColor3 = pal.Text
		cardBundle.div.BackgroundColor3 = pal.Line
	end

	if trainRefs then
		for _, infoCell in ipairs(trainRefs.infoCells) do
			infoCell.TextColor3 = pal.Text
		end
	end

	if playerRefs and playerRefs.applyTheme then
		playerRefs.applyTheme()
	end

	if systemRefs and systemRefs.applyTheme then
		systemRefs.applyTheme()
	end

	for _, tItem in ipairs(components.toggleRegistry) do
		tItem.label.TextColor3 = pal.Text
		tItem.paint(pal.Accent, pal.BgControl)
	end
	for _, sItem in ipairs(components.sliderRegistry) do
		sItem.label.TextColor3 = pal.Text
		sItem.track.BackgroundColor3 = pal.BgControl
		sItem.fill.BackgroundColor3 = pal.Accent
		sItem.valBox.BackgroundColor3 = pal.BgControl
		sItem.valBox.TextColor3 = pal.Text
		sItem.valStroke.Color = pal.Line
	end
	for _, kItem in ipairs(components.keybindRegistry) do
		kItem.label.TextColor3 = pal.Text
		kItem.btn.BackgroundColor3 = pal.BgControl
		kItem.btn.TextColor3 = pal.Text
		kItem.stroke.Color = pal.Line
	end

	if uiRefs then
		for _, sw in ipairs(uiRefs.swatchCards) do
			local chosen = (sw.index == state.paletteIndex)
			sw.btn.BackgroundColor3 = pal.BgCard
			sw.btn.BackgroundTransparency = math.clamp(transp + 0.02, 0, 0.58)
			sw.stroke.Color = chosen and pal.Text or pal.Line
			sw.stroke.Thickness = chosen and 1.6 or 1
			sw.label.TextColor3 = chosen and pal.Text or pal.Muted
		end
	end
end

local ctx = {
	state = state,
	theme = ThemeMod,
	automation = automation,
	components = components,
	window = window,
	applyDimGame = applyDimGame,
	applyAllStyles = applyAllStyles,
	loadModule = loadModule,
}
__setUiVisible(false)

local function buildInfoPage(page: Instance, idxTag: string, titleText: string, cardTitle: string, routeId: string)
	components.createSectionHeader(page, idxTag, titleText, 1)
	components.createSubGroupCard(page, cardTitle, 2, routeId)
end

buildInfoPage(homePage, "01", "NHÀ", "TỔNG QUAN", "Home")
buildInfoPage(stealPage, "02", "TRỘM", "CHỨC NĂNG TRỘM", "Steal")
trainRefs = TrainTab.build(farmPage, ctx)
buildInfoPage(eventsPage, "04", "SỰ KIỆN", "SỰ KIỆN HIỆN TẠI", "Events")

if type(PlayerTab) == "table" and type(PlayerTab.build) == "function" then
	playerRefs = PlayerTab.build(playerPage, ctx)
else
	buildInfoPage(playerPage, "05", "NGƯỜI CHƠI", "THÔNG TIN NGƯỜI CHƠI", "Player")
end

systemRefs = SystemTab.build(sysPage, ctx)
uiRefs = UITab.build(uiPage, ctx)

applyAllStyles()
__setUiVisible(true)

local function scrollToSystemSection(targetKey: string)
	isProgrammaticScroll = true
	task.defer(function()
		local scroll = window.contentScroll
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
	if routeId == "Player" then
		routeId = "PlayerESP"
	end

	local isSystemGroup = (routeId == "Server" or routeId == "Webhook" or routeId == "Optimize" or routeId == "UI" or routeId == "Config")
	local isPlayerGroup = (routeId == "PlayerESP" or routeId == "PlayerMove" or routeId == "PlayerCombat")

	local pageKey = routeId
	if isSystemGroup then
		pageKey = "System"
	elseif isPlayerGroup then
		pageKey = "Player"
	end

	sidebar.activeRoute = routeId
	for k, page in pairs(sidebar.routePages) do
		page.Visible = (k == pageKey)
	end

	-- Thu gọn nhóm còn lại và mở nhóm đang chọn để vẽ đường zig-zag chính xác
	if isPlayerGroup then
		if type(sidebar.collapseOtherGroups) == "function" then
			sidebar.collapseOtherGroups("Player")
		end
		if type(sidebar.setGroupExpanded) == "function" then
			sidebar.setGroupExpanded("Player", true)
		end
	elseif isSystemGroup then
		if type(sidebar.collapseOtherGroups) == "function" then
			sidebar.collapseOtherGroups("System")
		end
		if type(sidebar.setGroupExpanded) == "function" then
			sidebar.setGroupExpanded("System", true)
		end
	else
		if type(sidebar.collapseOtherGroups) == "function" then
			sidebar.collapseOtherGroups(nil)
		end
	end

	local navInfo = sidebar.navButtons[routeId]
	if navInfo then
		if isSystemGroup then
			window.pageTitleLabel.Text = "HỆ THỐNG"
		elseif isPlayerGroup then
			window.pageTitleLabel.Text = "NGƯỜI CHƠI"
		else
			window.pageTitleLabel.Text = navInfo.title
		end
	end

	applyAllStyles()

	if isSystemGroup then
		scrollToSystemSection(routeId)
	end
end

-- Khi cuộn nội dung System, tự động sáng node sub-tab tương ứng ở sidebar
local systemOrderKeys = { "Server", "Webhook", "Optimize", "UI", "Config" }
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

homeBtn.MouseButton1Click:Connect(function()
	selectRoute("Home")
end)
stealBtn.MouseButton1Click:Connect(function()
	selectRoute("Steal")
end)
farmBtn.MouseButton1Click:Connect(function()
	selectRoute("Farm")
end)
eventsBtn.MouseButton1Click:Connect(function()
	selectRoute("Events")
end)

playerBtn.MouseButton1Click:Connect(function()
	selectRoute("Player")
end)
espSubBtn.MouseButton1Click:Connect(function()
	selectRoute("PlayerESP")
end)
moveSubBtn.MouseButton1Click:Connect(function()
	selectRoute("PlayerMove")
end)
combatSubBtn.MouseButton1Click:Connect(function()
	selectRoute("PlayerCombat")
end)

sysBtn.MouseButton1Click:Connect(function()
	selectRoute("System")
end)
serverSubBtn.MouseButton1Click:Connect(function()
	selectRoute("Server")
end)
webhookSubBtn.MouseButton1Click:Connect(function()
	selectRoute("Webhook")
end)
optimizeSubBtn.MouseButton1Click:Connect(function()
	selectRoute("Optimize")
end)
uiSubBtn.MouseButton1Click:Connect(function()
	selectRoute("UI")
end)
configSubBtn.MouseButton1Click:Connect(function()
	selectRoute("Config")
end)

-- Search filter
window.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(string.gsub(window.searchBox.Text, "^%s*(.-)%s*$", "%1"))
	if q == "" then
		for _, entry in ipairs(components.searchableEntries) do
			entry.widget.Visible = true
		end
		return
	end
	local firstMatchRoute = nil
	for _, entry in ipairs(components.searchableEntries) do
		local matched = string.find(entry.keyword, q, 1, true) ~= nil
		entry.widget.Visible = matched
		if matched and not firstMatchRoute then
			firstMatchRoute = entry.routeId
		end
	end
	if firstMatchRoute and sidebar.activeRoute ~= firstMatchRoute then
		selectRoute(firstMatchRoute)
	end
end)

-- Toggle visibility hotkey
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == state.toggleKey then
		window.mainFrame.Visible = not window.mainFrame.Visible
	end
end)

selectRoute("Server")

-- Real automation loops
task.spawn(function()
	while window.screenGui.Parent do
		local snap = automation.readRealTrainSnapshot()
		trainRefs.lblLv.Text = "Level: " .. snap.levelText .. " (" .. snap.xpText .. ")"
		trainRefs.lblPower.Text = "Power: " .. snap.throwPower .. " (" .. snap.adminTrain2x .. ")"
		trainRefs.lblMoney.Text = "Money: " .. snap.money .. " (" .. snap.income .. ")"
		trainRefs.lblOwner.Text = "Owner: " .. (snap.ownedOk and "OK (" .. snap.ownerTag .. ")" or "NO OWNER")
		trainRefs.lblDummy.Text = "Dummy: " .. (snap.dummy and (snap.dummy.isMax and "MAX" or snap.dummy.costText) or "N/A")
		trainRefs.lblPlot.Text = "Plot: " .. (snap.plot and (snap.plot.isMax and "MAX" or snap.plot.costText) or "N/A")

		if state.autoTrainEnabled and snap.ownedOk and not snap.isTraining then
			automation.invokeRemoteFn("Training_Start")
		end
		if state.autoTapX2Enabled and (snap.isTraining or state.autoTrainEnabled) then
			automation.triggerTapBonus()
		end

		task.wait(StateMod.DEFAULT_TRAIN_INTERVAL)
	end
end)

task.spawn(function()
	while window.screenGui.Parent do
		if state.autoUpgradeAll then
			automation.tryUpgrade("DummyUpgradeSign", "Stand_Upgrade")
			automation.tryUpgrade("PlotUpgradeSign", "Plot_UpgradeFence")
		end
		task.wait(StateMod.DEFAULT_UPGRADE_COOLDOWN)
	end
end)