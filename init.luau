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

local function loadBootstrap()
	local ok, src = pcall(function()
		return game:HttpGet(BASE_URL .. "core/ModuleLoader.luau?t=" .. tostring(os.clock()))
	end)
	if ok and type(src) == "string" and #src > 0 then
		local fn = loadstring(src, "@core/ModuleLoader.luau")
		if fn then
			return fn().new({ baseUrl = BASE_URL })
		end
	end
	error("Không tải được core/ModuleLoader.luau")
end

local loader = loadBootstrap()
local loadModule = loader.load

local StateMod = loadModule("core/State.luau")
local ThemeMod = loadModule("core/Theme.luau")
local AutomationMod = loadModule("core/Automation.luau")
local ComponentsMod = loadModule("ui/Components.luau")
local WindowMod = loadModule("ui/Window.luau")
local SidebarMod = loadModule("ui/Sidebar.luau")
local HubShellMod = loader.tryLoad("ui/HubShell.luau")

local TrainTab = loader.tryLoad("tabs/farm/TrainTab.luau") or loadModule("tabs/TrainTab.luau")
local ThrowTab = loader.tryLoad("tabs/throwanimals/ThrowTab.luau")
local PlayerTab = loader.tryLoad("tabs/customers/PlayerTab.luau") or loader.tryLoad("tabs/PlayerTab.luau")
local SystemTab = loadModule("tabs/SystemTab.luau")
local UITab = loadModule("tabs/UITab.luau")

local state = (type(StateMod) == "table" and type(StateMod.state) == "table") and StateMod.state or {}
local automation = (type(AutomationMod) == "table" and type(AutomationMod.new) == "function")
	and AutomationMod.new(localPlayer, playerGui, remotes)
	or {}

local refs = {}
local ctx = {
	state = state,
	stateMod = StateMod,
	theme = ThemeMod,
	automation = automation,
	loadModule = loadModule,
	refs = refs,
}

local shell = HubShellMod.new({
	playerGui = playerGui,
	state = state,
	themeMod = ThemeMod,
	componentsMod = ComponentsMod,
	windowMod = WindowMod,
	sidebarMod = SidebarMod,
	ctx = ctx,
})

ctx.components = shell.components
ctx.window = shell.window
ctx.sidebar = shell.sidebar
ctx.applyDimGame = shell.applyDimGame
ctx.applyAllStyles = shell.applyAllStyles

local function mountTab(tabMod, page, key: string, fallback: { string }?)
	if type(tabMod) == "table" and type(tabMod.build) == "function" then
		local ok, res = pcall(tabMod.build, page, ctx)
		if ok then
			refs[key] = res
			return
		end
		warn("[DivineHub] " .. key .. ".build failed:", tostring(res))
	end
	if fallback then
		shell.buildFallbackPage(page, fallback[1], fallback[2], fallback[3], fallback[4])
	end
end

shell.buildFallbackPage(shell.pages.home, "01", "NHÀ", "TỔNG QUAN", "Home")
shell.buildFallbackPage(shell.pages.steal, "02", "TRỘM", "CHỨC NĂNG TRỘM", "Steal")
mountTab(ThrowTab, shell.pages.steal, "throw")
mountTab(TrainTab, shell.pages.farm, "train")
shell.buildFallbackPage(shell.pages.events, "04", "SỰ KIỆN", "SỰ KIỆN HIỆN TẠI", "Events")
mountTab(PlayerTab, shell.pages.player, "player", { "05", "NGƯỜI CHƠI", "THÔNG TIN NGƯỜI CHƠI", "Player" })
mountTab(SystemTab, shell.pages.sys, "system")
mountTab(UITab, shell.pages.ui, "ui")

shell.applyAllStyles()
shell.bindNavigation()
shell.selectRoute("Server")

if shell.window and typeof(shell.window.searchBox) == "Instance" then
	shell.window.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local q = string.lower(string.gsub(shell.window.searchBox.Text, "^%s*(.-)%s*$", "%1"))
		local firstMatchRoute = nil
		for _, entry in ipairs((shell.components and shell.components.searchableEntries) or {}) do
			local matched = (q == "") or (string.find(string.lower(tostring(entry.keyword or "")), q, 1, true) ~= nil)
			if entry.widget then entry.widget.Visible = matched end
			if q ~= "" and matched and not firstMatchRoute then
				firstMatchRoute = entry.routeId
			end
		end
		if firstMatchRoute and shell.sidebar.activeRoute ~= firstMatchRoute then
			shell.selectRoute(firstMatchRoute)
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.Keyboard and state.toggleKey and input.KeyCode == state.toggleKey then
		if shell.window and shell.window.mainFrame then
			shell.window.mainFrame.Visible = not shell.window.mainFrame.Visible
		end
	end
end)