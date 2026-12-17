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
			src = body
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
			src = diskSrc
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

local state = StateMod.state
local _, _, applyDimGame = ThemeMod.createDimOverlay(playerGui, state)
local automation = AutomationMod.new(localPlayer, playerGui, remotes)
local components = ComponentsMod.new(function()
	return ThemeMod.getActivePalette(state)
end)
local window = WindowMod.new(playerGui, state)
local sidebar = SidebarMod.new(window.navScroll, window.contentScroll)

-- Khởi tạo các trang
local trainPage = sidebar.createRoutePage("Train")
local sysPage = sidebar.createRoutePage("System")
local uiPage = sidebar.createRoutePage("UI")

-- Sidebar: tab cha + sub-tab zic-zac vòng tròn
local trainBtn = sidebar.createMainNavItem("Train", "Train", "⚡", 1, false)
local sysBtn = sidebar.createMainNavItem("System", "Hệ thống", "⚙", 2, true)
local serverSubBtn = sidebar.createSubNavItem("Server", "Server", "System", 3, 12)
local webhookSubBtn = sidebar.createSubNavItem("Webhook", "Webhook", "System", 4, 24)
local optimizeSubBtn = sidebar.createSubNavItem("Optimize", "Tối ưu", "System", 5, 12)
local uiSubBtn = sidebar.createSubNavItem("UI", "Giao diện", "System", 6, 24)
local configSubBtn = sidebar.createSubNavItem("Config", "Cấu hình", "System", 7, 12)

local trainRefs, uiRefs

local function applyAllStyles()
	local pal = ThemeMod.getActivePalette(state)
	local transp = math.clamp((100 - state.opacityPercent) / 100, 0, 0.55)

	window.mainFrame.BackgroundColor3 = pal.BgMain
	window.mainFrame.BackgroundTransparency = transp
	window.mainStroke.Color = pal.Line

	window.sidebar.BackgroundColor3 = pal.BgSidebar
	window.sidebar.BackgroundTransparency = math.clamp(transp + 0.02, 0, 0.6)
	window.sideRightBorder.BackgroundColor3 = pal.Line

	window.logoBadge.BackgroundColor3 = pal.ActiveTabBg
	window.logoGlyph.TextColor3 = pal.OrbA
	window.brandTitle.TextColor3 = pal.Text
	window.brandSub.TextColor3 = pal.Muted

	window.searchWrap.BackgroundColor3 = pal.BgCard
	window.searchStroke.Color = pal.Line
	window.searchIcon.TextColor3 = pal.Muted
	window.searchBox.TextColor3 = pal.Text
	window.searchBox.PlaceholderColor3 = pal.Muted

	window.topBar.BackgroundTransparency = 1
	window.topDivider.BackgroundColor3 = pal.Line
	window.pageTitleLabel.TextColor3 = pal.Text

	window.statusPill.BackgroundColor3 = pal.BgCard
	window.statusPill.TextColor3 = state.autoTrainEnabled and pal.Accent or pal.Muted

	window.collapseBtn.BackgroundColor3 = pal.BgControl
	window.collapseBtn.TextColor3 = pal.Text

	for rId, item in pairs(sidebar.navButtons) do
		local selected = (sidebar.activeRoute == rId)
		if item.isSub then
			item.ringOuter.BackgroundColor3 = pal.BgSidebar
			item.ringStroke.Color = selected and pal.Text or pal.Line
			item.ringStroke.Thickness = selected and 2 or 1.3
			item.centerDot.Visible = true
			item.centerDot.BackgroundColor3 = selected and pal.Text or pal.Muted
			item.centerDot.Size = selected and UDim2.fromOffset(6, 6) or UDim2.fromOffset(4, 4)
			item.label.TextColor3 = selected and pal.Text or pal.Muted
			item.label.Font = selected and Enum.Font.GothamMedium or Enum.Font.Gotham
		else
			local groupActive = selected or (rId == "System" and sidebar.activeRoute == "UI")
			item.button.BackgroundColor3 = selected and pal.ActiveTabBg or Color3.fromRGB(0, 0, 0)
			item.button.BackgroundTransparency = selected and 0.05 or 1
			item.bar.Visible = selected
			item.bar.BackgroundColor3 = pal.Text
			item.icon.TextColor3 = groupActive and pal.Text or pal.Muted
			item.label.TextColor3 = groupActive and pal.Text or pal.Muted
			item.label.Font = groupActive and Enum.Font.GothamMedium or Enum.Font.Gotham
			item.arrow.TextColor3 = pal.Muted
		end
	end

	sidebar.connectZigZagLines(pal.Line)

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
}

trainRefs = TrainTab.build(trainPage, ctx)
SystemTab.build(sysPage, ctx)
uiRefs = UITab.build(uiPage, ctx)

local function selectRoute(routeId: string)
	local pageKey = (routeId == "Server" or routeId == "Webhook" or routeId == "Optimize" or routeId == "Config") and "System" or routeId
	sidebar.activeRoute = routeId
	for k, page in pairs(sidebar.routePages) do
		page.Visible = (k == pageKey)
	end
	local navInfo = sidebar.navButtons[routeId]
	if navInfo then
		window.pageTitleLabel.Text = navInfo.title
	end
	applyAllStyles()
end

trainBtn.MouseButton1Click:Connect(function()
	selectRoute("Train")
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

selectRoute("Train")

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