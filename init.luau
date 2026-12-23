-- DivineHub/init.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local BASE_PATH = ""

local BootstrapLoader = loadstring(game:HttpGet(BASE_URL .. "core/BootstrapLoader.luau?t=" .. tostring(os.clock())))()
local repo = BootstrapLoader.new({
	baseUrl = BASE_URL,
	basePath = BASE_PATH,
	verboseWarnings = true,
})

local StateMod = repo.load("core/State.luau")
local ThemeMod = repo.load("core/Theme.luau")
local HubStatusMod = repo.load("core/HubStatus.luau")
local StyleControllerMod = repo.load("ui/StyleController.luau")
local HubRouterMod = repo.load("core/HubRouter.luau")
local TelemetryLoopMod = repo.load("jobs/TelemetryLoop.luau")
local AutoUpgradePenPondMod = repo.safeLoad("tabs/farm/AutoUpgradePenPond.luau")

local ComponentsMod = repo.load("ui/Components.luau")
local WindowMod = repo.load("ui/Window.luau")
local SidebarMod = repo.load("ui/Sidebar.luau")

local TrainTab = repo.load("tabs/farm/TrainTab.luau")
local SystemTab = repo.load("tabs/SystemTab.luau")
local UITab = repo.load("tabs/UITab.luau")
local ThrowTab = repo.load("tabs/throwanimals/ThrowTab.luau")
local PlayerTab = repo.load("tabs/customers/PlayerTab.luau")
local AutoTapX2Mod = repo.safeLoad("tabs/farm/AutoTapX2.luau")
local AutoUpgradeTrainMod = repo.safeLoad("tabs/farm/AutoUpgradeTrain.luau")

local state = (type(StateMod) == "table" and type(StateMod.state) == "table") and StateMod.state or {}
state.autoUpgradePen = (type(state.autoUpgradePen) == "boolean") and state.autoUpgradePen or false
state.autoUpgradePond = (type(state.autoUpgradePond) == "boolean") and state.autoUpgradePond or false
state.autoUpgradeTrain = (type(state.autoUpgradeTrain) == "boolean") and state.autoUpgradeTrain or false

local applyDimGame = function() end
if type(ThemeMod) == "table" and type(ThemeMod.createDimOverlay) == "function" then
	local okDim, _, _, dimFn = pcall(ThemeMod.createDimOverlay, playerGui, state)
	if okDim and type(dimFn) == "function" then
		applyDimGame = dimFn
	end
end

local window = StyleControllerMod.createWindow(WindowMod, playerGui, state)
local sidebar = StyleControllerMod.createSidebar(SidebarMod, window.navScroll, window.contentScroll)
local hubStatus = HubStatusMod.new(window, state, function()
	return ThemeMod.getTonedPalette(state, ThemeMod)
end)

local components = (type(ComponentsMod) == "table" and type(ComponentsMod.new) == "function")
	and ComponentsMod.new(function()
		return ThemeMod.getTonedPalette(state, ThemeMod)
	end)
	or {}

local refs = {}
local styleCtrl = StyleControllerMod.new({
	state = state,
	themeMod = ThemeMod,
	window = window,
	sidebar = sidebar,
	components = components,
	hubStatus = hubStatus,
	refs = refs,
})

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
	applyAllStyles = styleCtrl.applyAll,
	loadModule = repo.load,
	setHubStatus = hubStatus.setOverride,
}

hubStatus.render()

local router = HubRouterMod.new({
	window = window,
	sidebar = sidebar,
	components = components,
	state = state,
	themeMod = ThemeMod,
	styleCtrl = styleCtrl,
	refs = refs,
})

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

buildInfoPage(router.pages.Home, "01", "NHÀ", "TỔNG QUAN", "Home")
buildInfoPage(router.pages.Steal, "02", "TRỘM", "CHỨC NĂNG TRỘM", "Steal")
buildInfoPage(router.pages.Events, "04", "SỰ KIỆN", "SỰ KIỆN HIỆN TẠI", "Events")

local function mountTab(key: string, mod: any, page: Instance, fallbackCard: string?)
	if type(mod) == "table" and type(mod.build) == "function" then
		local ok, res = pcall(mod.build, page, ctx)
		if ok then
			refs[key] = res
			return
		end
		warn("[DivineHub] " .. key .. ".build failed:", tostring(res))
	end
	if fallbackCard then
		buildInfoPage(page, "05", "NGƯỜI CHƠI", fallbackCard, key)
	end
end

mountTab("throw", ThrowTab, router.pages.Steal, nil)
mountTab("train", TrainTab, router.pages.Farm, nil)
mountTab("player", PlayerTab, router.pages.Player, "THÔNG TIN NGƯỜI CHƠI")
mountTab("system", SystemTab, router.pages.System, nil)
mountTab("ui", UITab, router.pages.UI, nil)

styleCtrl.applyAll()
router.selectRoute("Server")

local upgradePenPond = (type(AutoUpgradePenPondMod) == "table" and type(AutoUpgradePenPondMod.new) == "function")
	and AutoUpgradePenPondMod.new(state, (type(StateMod) == "table" and tonumber(StateMod.DEFAULT_UPGRADE_COOLDOWN)) or 2)
	or nil

local telemetryLoop = (type(TelemetryLoopMod) == "table" and type(TelemetryLoopMod.new) == "function")
	and TelemetryLoopMod.new(
		(type(StateMod) == "table" and tonumber(StateMod.DEFAULT_TRAIN_INTERVAL)) or 0.5,
		function()
			if refs.throw and type(refs.throw.refreshTelemetry) == "function" then
				pcall(refs.throw.refreshTelemetry)
			end
			hubStatus.render()
		end
	)
	or nil

if window and typeof(window.screenGui) == "Instance" then
	window.screenGui.Destroying:Connect(function()
		router.destroy()
		if telemetryLoop then pcall(telemetryLoop.stop) end
		if upgradePenPond then pcall(upgradePenPond.stop) end
		if refs.throw and type(refs.throw.destroy) == "function" then pcall(refs.throw.destroy) end
	end)
end

if telemetryLoop then telemetryLoop.start() end
if upgradePenPond then upgradePenPond.start() end