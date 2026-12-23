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

local BASE_URL = "https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/"
local moduleCache: { [string]: any } = {}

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

local function compileLua(src: string, chunkName: string)
	local fn, err = loadstring(src, chunkName)
	if type(fn) == "function" then
		return fn
	end
	local fn1, err1 = loadstring(src)
	if type(fn1) == "function" then
		return fn1
	end
	error("Compile lỗi " .. chunkName .. ": " .. tostring(err or err1))
end

local function loadRemote(relPath: string)
	if moduleCache[relPath] ~= nil then
		return moduleCache[relPath]
	end

	local okHttp, body = pcall(function()
		return game:HttpGet(BASE_URL .. relPath .. "?t=" .. tostring(os.clock()))
	end)
	assert(okHttp and type(body) == "string" and #body > 0, "HttpGet lỗi: " .. relPath)

	local cleaned = stripBom(body)
	local head = string.lower(string.sub(cleaned, 1, 160))
	if string.find(head, "<!doctype", 1, true)
		or string.find(head, "<html", 1, true)
		or string.find(head, "404: not found", 1, true) then
		error("GitHub trả về 404/HTML cho: " .. relPath)
	end

	local fn = compileLua(cleaned, "@" .. relPath)
	local okRun, mod = pcall(fn)
	assert(okRun, "Runtime lỗi " .. relPath .. ": " .. tostring(mod))

	moduleCache[relPath] = mod
	return mod
end

local function safeLoadRemote(relPath: string)
	local ok, mod = pcall(loadRemote, relPath)
	if not ok then
		warn("[DivineHub] safeLoadRemote failed for " .. relPath .. ":", tostring(mod))
		return nil
	end
	return mod
end

local StateMod = loadRemote("core/State.luau")
local ThemeMod = loadRemote("core/Theme.luau")
local HubStatusMod = safeLoadRemote("core/HubStatus.luau")
local TelemetryLoopMod = safeLoadRemote("jobs/TelemetryLoop.luau")
local AutoUpgradePenPondMod = safeLoadRemote("tabs/farm/AutoUpgradePenPond.luau")

local SubGroupIconsMod = safeLoadRemote("ui/SubGroupIcons.luau")
local SidebarIconsMod = safeLoadRemote("assets/SidebarIcons.luau")
local SidebarZigZagMod = safeLoadRemote("ui/SidebarZigZag.luau")
local ComponentsMod = loadRemote("ui/Components.luau")
local WindowMod = loadRemote("ui/Window.luau")
local SidebarMod = loadRemote("ui/Sidebar.luau")

local TrainTab = loadRemote("tabs/farm/TrainTab.luau")
local SystemTab = loadRemote("tabs/SystemTab.luau")
local UITab = loadRemote("tabs/UITab.luau")
local ThrowTab = loadRemote("tabs/throwanimals/ThrowTab.luau")
local PlayerTab = safeLoadRemote("tabs/customers/PlayerTab.luau")

local AutoTapX2Mod = safeLoadRemote("tabs/farm/AutoTapX2.luau")
local AutoUpgradeTrainMod = safeLoadRemote("tabs/farm/AutoUpgradeTrain.luau")

local state = (type(StateMod) == "table" and type(StateMod.state) == "table") and StateMod.state or {}
state.autoUpgradePen = (type(state.autoUpgradePen) == "boolean") and state.autoUpgradePen or false
state.autoUpgradePond = (type(state.autoUpgradePond) == "boolean") and state.autoUpgradePond or false
state.autoUpgradeTrain = (type(state.autoUpgradeTrain) == "boolean") and state.autoUpgradeTrain or false
state.autoThrowEnabled = (type(state.autoThrowEnabled) == "boolean") and state.autoThrowEnabled or false
state.autoCrackReveal = (state.autoCrackReveal == nil) and true or state.autoCrackReveal
state.autoDigSpace = (state.autoDigSpace == nil) and true or state.autoDigSpace
state.autoTeleportToLaunch = (state.autoTeleportToLaunch == nil) and true or state.autoTeleportToLaunch

local applyDimGame = function() end
if type(ThemeMod) == "table" and type(ThemeMod.createDimOverlay) == "function" then
	local okDim, _, _, dimFn = pcall(ThemeMod.createDimOverlay, playerGui, state)
	if okDim and type(dimFn) == "function" then
		applyDimGame = dimFn
	end
end

local function getPalette()
	if type(ThemeMod) == "table" and type(ThemeMod.getTonedPalette) == "function" then
		return ThemeMod.getTonedPalette(state, ThemeMod)
	end
	return ThemeMod.DEFAULT_PALETTE
end

local components = (type(ComponentsMod) == "table" and type(ComponentsMod.new) == "function")
	and ComponentsMod.new(getPalette, SubGroupIconsMod)
	or {}

local window = WindowMod.new(playerGui, state)
local sidebar = (type(SidebarMod.new) == "function")
	and SidebarMod.new(window.navScroll, window.contentScroll, nil, {
		SidebarIcons = SidebarIconsMod,
		SidebarZigZag = SidebarZigZagMod,
	})
	or nil

local hubStatus = (type(HubStatusMod) == "table" and type(HubStatusMod.new) == "function")
	and HubStatusMod.new(window, state, getPalette)
	or nil

local trainRefs, throwRefs, systemRefs, uiRefs, playerRefs
local isProgrammaticScroll = false

local function applyAllStyles()
	if type(ThemeMod) == "table" and type(ThemeMod.applyHubStyles) == "function" then
		ThemeMod.applyHubStyles({
			state = state,
			themeMod = ThemeMod,
			window = window,
			sidebar = sidebar,
			components = components,
			hubStatus = hubStatus,
			refs = {
				train = trainRefs,
				throw = throwRefs,
				player = playerRefs,
				system = systemRefs,
				ui = uiRefs,
			},
		})
	end
end

local ctx = {
	state = state,
	theme = ThemeMod,
	automation = {
		remotes = remotes,
		tapX2 = AutoTapX2Mod,
		upgradeTrain = AutoUpgradeTrainMod,
	},
	components = components,
	window = window,
	sidebar = sidebar,
	SidebarMod = SidebarMod,
	applyDimGame = applyDimGame,
	applyAllStyles = applyAllStyles,
	loadModule = loadRemote,
	setHubStatus = function(text: string?, active: boolean?)
		if hubStatus and type(hubStatus.setOverride) == "function" then
			hubStatus.setOverride(text, active)
		elseif window and typeof(window.statusPill) == "Instance" and window.statusPill:IsA("TextLabel") then
			local pal = getPalette()
			local pill = window.statusPill :: TextLabel
			if type(text) == "string" and text ~= "" then
				pill.Text = text
				pill.TextColor3 = (active == true) and pal.Accent or pal.Muted
			else
				pill.Text = (state.autoThrowEnabled and "AUTO THROW: ON")
					or (state.autoTrainEnabled and "AUTO TRAIN: ON")
					or "IDLE"
				pill.TextColor3 = (state.autoThrowEnabled or state.autoTrainEnabled) and pal.Accent or pal.Muted
			end
		end
	end,
}

if hubStatus then
	hubStatus.render()
end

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

local function buildInfoPage(page: Instance, idxTag: string, titleText: string, cardTitle: string, routeId: string)
	if type(components) == "table" then
		if type(components.createSectionHeader) == "function" then
			pcall(components.createSectionHeader, page, idxTag, titleText, 1)
		end
		if type(components.createSubGroupCard) == "function" then
			pcall(components.createSubGroupCard, page, cardTitle, 2, routeId)
		end
	end
end

buildInfoPage(homePage, "01", "NHÀ", "TỔNG QUAN", "Home")
buildInfoPage(stealPage, "02", "TRỘM", "CHỨC NĂNG TRỘM", "Steal")
buildInfoPage(eventsPage, "04", "SỰ KIỆN", "SỰ KIỆN HIỆN TẠI", "Events")

if type(ThrowTab) == "table" and type(ThrowTab.build) == "function" then
	local okTh, resTh = pcall(ThrowTab.build, stealPage, ctx)
	if okTh then
		throwRefs = resTh
		ctx.throwRefs = resTh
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

if type(PlayerTab) == "table" and type(PlayerTab.build) == "function" then
	local okP, resP = pcall(PlayerTab.build, playerPage, ctx)
	if okP then
		playerRefs = resP
	else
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
				scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.CanvasPosition.Y + deltaY - 8))
			end
		end
		task.wait(0.05)
		isProgrammaticScroll = false
	end)
end

local function selectRoute(routeId: string)
	if routeId == "Train" then routeId = "Farm" end
	if routeId == "System" then routeId = "Server" end

	local isSystemGroup = (routeId == "Server" or routeId == "Webhook" or routeId == "Optimize" or routeId == "UI" or routeId == "Config")
	local pageKey = isSystemGroup and "System" or routeId

	sidebar.activeRoute = routeId
	for k, page in pairs(sidebar.routePages or {}) do
		if typeof(page) == "Instance" and page:IsA("GuiObject") then
			page.Visible = (k == pageKey)
		end
	end

	if isSystemGroup then
		if type(sidebar.setGroupExpanded) == "function" then pcall(sidebar.setGroupExpanded, "System", true) end
	elseif type(sidebar.collapseOtherGroups) == "function" then
		pcall(sidebar.collapseOtherGroups, nil)
	end

	local navInfo = sidebar.navButtons and sidebar.navButtons[routeId]
	if navInfo and window and window.pageTitleLabel then
		window.pageTitleLabel.Text = isSystemGroup and "HỆ THỐNG" or (navInfo.title or routeId)
	end

	applyAllStyles()
	if isSystemGroup then scrollToSystemSection(routeId) end
end

local systemOrderKeys = { "Server", "Webhook", "Optimize", "UI", "Config" }
if window and typeof(window.contentScroll) == "Instance" then
	window.contentScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if isProgrammaticScroll or not sysPage.Visible or not systemRefs or not systemRefs.sections then return end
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
			ThemeMod.applyNavSelectionStyles(sidebar, getPalette())
		end
	end)
end

local function bindClick(btn, routeId: string)
	if typeof(btn) == "Instance" and btn:IsA("GuiButton") then
		btn.MouseButton1Click:Connect(function() selectRoute(routeId) end)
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
			if matched and not firstMatchRoute then firstMatchRoute = entry.routeId end
		end
		if firstMatchRoute and sidebar.activeRoute ~= firstMatchRoute then
			selectRoute(firstMatchRoute)
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.Keyboard and state.toggleKey and input.KeyCode == state.toggleKey then
		if window and window.mainFrame then
			window.mainFrame.Visible = not window.mainFrame.Visible
		end
	end
end)

selectRoute("Server")

local upgradePenPond = (type(AutoUpgradePenPondMod) == "table" and type(AutoUpgradePenPondMod.new) == "function")
	and AutoUpgradePenPondMod.new(state, (type(StateMod) == "table" and tonumber(StateMod.DEFAULT_UPGRADE_COOLDOWN)) or 2)
	or nil

local telemetryLoop = (type(TelemetryLoopMod) == "table" and type(TelemetryLoopMod.new) == "function")
	and TelemetryLoopMod.new(
		(type(StateMod) == "table" and tonumber(StateMod.DEFAULT_TRAIN_INTERVAL)) or 0.5,
		function()
			if throwRefs and type(throwRefs.refreshTelemetry) == "function" then
				pcall(throwRefs.refreshTelemetry)
			end
			if hubStatus then
				hubStatus.render()
			end
		end
	)
	or nil

if window and typeof(window.screenGui) == "Instance" then
	window.screenGui.Destroying:Connect(function()
		if telemetryLoop then pcall(telemetryLoop.stop) end
		if upgradePenPond then pcall(upgradePenPond.stop) end
		if throwRefs and type(throwRefs.destroy) == "function" then pcall(throwRefs.destroy) end
	end)
end

if telemetryLoop then telemetryLoop.start() end
if upgradePenPond then upgradePenPond.start() end