-- DivineHub/init.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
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
local ENTRY_URL = BASE_URL .. "init.luau"
local BASE_PATH = ""
local CONFIG_FILE = "DivineHub_recovery.json"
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

local function isHtml404(text: string): boolean
	local head = string.lower(string.sub(text, 1, 256))
	return string.find(head, "<!doctype", 1, true) ~= nil
		or string.find(head, "<html", 1, true) ~= nil
		or string.find(head, "404: not found", 1, true) ~= nil
end

local function resolveLoadstring()
	if typeof(loadstring) == "function" then
		return loadstring
	end
	local envFn = rawget(_G, "getgenv")
	if typeof(envFn) == "function" then
		local ok, env = pcall(envFn)
		if ok and type(env) == "table" and typeof(env.loadstring) == "function" then
			return env.loadstring
		end
	end
	return nil
end

local function resolveQueueOnTeleport(): ((string) -> ())?
	local candidates = {
		rawget(_G, "queue_on_teleport"),
		rawget(_G, "queueonteleport"),
	}
	local envFn = rawget(_G, "getgenv")
	if typeof(envFn) == "function" then
		local ok, env = pcall(envFn)
		if ok and type(env) == "table" then
			table.insert(candidates, env.queue_on_teleport)
			table.insert(candidates, env.queueonteleport)
			if type(env.syn) == "table" then
				table.insert(candidates, env.syn.queue_on_teleport)
			end
		end
	end
	for _, fn in ipairs(candidates) do
		if typeof(fn) == "function" then
			return fn :: (string) -> ()
		end
	end
	return nil
end

local function compileSource(src: string, chunkName: string)
	local lsFn = resolveLoadstring()
	assert(typeof(lsFn) == "function", "Executor không hỗ trợ loadstring cho: " .. chunkName)

	local ok2, fn2, err2 = pcall(lsFn, src, chunkName)
	if ok2 and type(fn2) == "function" then
		return fn2
	end

	local ok1, fn1, err1 = pcall(lsFn, src)
	if ok1 and type(fn1) == "function" then
		return fn1
	end

	error("Lỗi biên dịch " .. chunkName .. ": " .. tostring(err2 or err1 or fn2 or fn1))
end

local function loadModule(relPath: string)
	local key = string.gsub(string.gsub(relPath, "\\", "/"), "^%./", "")
	if moduleCache[key] ~= nil then
		return moduleCache[key]
	end

	local src: string?
	local chunkName = "@" .. key

	local okHttp, body = pcall(function()
		return game:HttpGet(BASE_URL .. key .. "?t=" .. tostring(os.clock()))
	end)
	if okHttp and type(body) == "string" and #body > 0 then
		local cleaned = stripBom(body)
		if not isHtml404(cleaned) then
			src = cleaned
		else
			warn("[DivineHub] HttpGet returned HTML/404 for " .. key)
		end
	end

	if not src then
		local fullPath = BASE_PATH .. key
		if typeof(readfile) == "function" then
			local okRead, diskSrc = pcall(readfile, fullPath)
			if okRead and type(diskSrc) == "string" and #diskSrc > 0 then
				src = stripBom(diskSrc)
				chunkName = fullPath
			end
		end

		if not src and typeof(loadfile) == "function" then
			local fn, err = loadfile(fullPath)
			assert(type(fn) == "function", "Không thể load module " .. fullPath .. ": " .. tostring(err))
			local loaded = fn()
			moduleCache[key] = loaded
			return loaded
		end

		if not src then
			error("Không tải được từ GitHub và executor không hỗ trợ loadfile/readfile cho: " .. key)
		end
	end

	local fn = compileSource(src, chunkName)
	local okRun, loaded = pcall(fn)
	assert(okRun, "Runtime lỗi " .. key .. ": " .. tostring(loaded))
	moduleCache[key] = loaded
	return loaded
end

local function safeLoad(relPath: string)
	local ok, mod = pcall(loadModule, relPath)
	if not ok then
		warn("[DivineHub] safeLoad failed for " .. tostring(relPath) .. ":", tostring(mod))
		return nil
	end
	return mod
end

local LoaderMod = safeLoad("core/ModuleLoader.luau")
local loader = (type(LoaderMod) == "table" and type(LoaderMod.new) == "function")
	and LoaderMod.new({
		baseUrl = BASE_URL,
		basePath = BASE_PATH,
		verboseWarnings = true,
	})
	or nil

local function loadRepoModule(relPath: string)
	if loader and type(loader.load) == "function" then
		return loader.load(relPath)
	end
	return loadModule(relPath)
end

local StateMod = loadRepoModule("core/State.luau")
local ThemeMod = loadRepoModule("core/Theme.luau")
local ComponentsMod = loadRepoModule("ui/Components.luau")
local WindowMod = loadRepoModule("ui/Window.luau")
local SidebarMod = loadRepoModule("ui/Sidebar.luau")
local SidebarIconsMod = safeLoad("assets/SidebarIcons.luau")
local SidebarZigZagMod = safeLoad("ui/SidebarZigZag.luau")
local SubGroupIconsMod = safeLoad("ui/SubGroupIcons.luau")

local TrainTab = loadRepoModule("tabs/farm/TrainTab.luau")
local PetTab = safeLoad("tabs/pet/PetTab.luau")
local SystemTab = loadRepoModule("tabs/SystemTab.luau")
local UITab = loadRepoModule("tabs/UITab.luau")
local ThrowTab = loadRepoModule("tabs/throwanimals/ThrowTab.luau")
local PlayerTab = safeLoad("tabs/customers/PlayerTab.luau")

local AutoTapX2Mod = safeLoad("tabs/farm/AutoTapX2.luau")
local AutoUpgradeTrainMod = safeLoad("tabs/farm/AutoUpgradeTrain.luau")
local AutoUpgradePenPondMod = safeLoad("tabs/farm/AutoUpgradePenPond.luau")

local AutoThrowMod = safeLoad("tabs/throwanimals/AutoThrow.luau")
local DigGreenSkillCheckMod = safeLoad("tabs/throwanimals/DigGreenSkillCheck.luau")
local RevealHandlerMod = safeLoad("tabs/throwanimals/RevealHandler.luau")
local ThrowTeleportMod = safeLoad("tabs/throwanimals/ThrowTeleport.luau")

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
	elseif type(mod) == "table" and type(mod.PALETTES) == "table" then
		local idx = (type(st) == "table" and tonumber(st.paletteIndex)) or 1
		return normalizePalette(mod.PALETTES[idx] or mod.PALETTES[1] or DEFAULT_PALETTE)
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
		return Color3.fromHSV(h, math.clamp(s + amt * 0.16, 0, 1), math.clamp(v * (1 - amt * 0.35), 0.10, 1))
	end
	local amt = t * factor
	return Color3.fromHSV(h, math.clamp(s * (1 - amt * 0.18), 0.14, 1), math.clamp(v + (1 - v) * (amt * 0.42), 0, 0.90))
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

local function safeWindowNew(mod, pg, st)
	if type(mod) == "table" and type(mod.new) == "function" then
		local ok, res = pcall(mod.new, pg, st)
		if ok and type(res) == "table" then
			return res
		end
		warn("[DivineHub] WindowMod.new failed:", tostring(res))
	end
	return { mainFrame = nil, navScroll = nil, contentScroll = nil }
end

local function safeSidebarNew(mod, navScroll, contentScroll)
	if type(mod) == "table" and type(mod.new) == "function" then
		local ok, res = pcall(mod.new, navScroll, contentScroll, nil, {
			SidebarIcons = SidebarIconsMod,
			SidebarZigZag = SidebarZigZagMod,
		})
		if ok and type(res) == "table" then
			return res
		end
		warn("[DivineHub] SidebarMod.new failed:", tostring(res))
	end
	return nil
end

local state = (type(StateMod) == "table" and type(StateMod.state) == "table") and StateMod.state or {}
state.autoUpgradePen = (type(state.autoUpgradePen) == "boolean") and state.autoUpgradePen or false
state.autoUpgradePond = (type(state.autoUpgradePond) == "boolean") and state.autoUpgradePond or false
state.autoUpgradeTrain = (type(state.autoUpgradeTrain) == "boolean") and state.autoUpgradeTrain or false

local function loadRecoveryPrefs(): (boolean, boolean)
	local rejoinOnKick = true
	local autoLoadScript = true
	if typeof(isfile) == "function" and typeof(readfile) == "function" then
		local okExists, exists = pcall(isfile, CONFIG_FILE)
		if okExists and exists then
			local okRead, raw = pcall(readfile, CONFIG_FILE)
			if okRead and type(raw) == "string" then
				if string.find(raw, '"rejoin"%s*:%s*false') then rejoinOnKick = false end
				if string.find(raw, '"autoload"%s*:%s*false') then autoLoadScript = false end
			end
		end
	end
	return rejoinOnKick, autoLoadScript
end

local function saveRecoveryPrefs(rejoinOnKick: boolean, autoLoadScript: boolean)
	if typeof(writefile) == "function" then
		pcall(writefile, CONFIG_FILE, string.format('{"rejoin":%s,"autoload":%s}', tostring(rejoinOnKick), tostring(autoLoadScript)))
	end
end

local savedRejoin, savedAutoLoad = loadRecoveryPrefs()
state.autoRejoinOnKick = (type(state.autoRejoinOnKick) == "boolean") and state.autoRejoinOnKick or savedRejoin
state.autoLoadScript = (type(state.autoLoadScript) == "boolean") and state.autoLoadScript or savedAutoLoad
if state.autoRejoinOnKick == nil then state.autoRejoinOnKick = true end
if state.autoLoadScript == nil then state.autoLoadScript = true end

local queuedThisSession = false
local function queueHubAutoLoad()
	if state.autoLoadScript ~= true or queuedThisSession then
		return
	end
	local queueFn = resolveQueueOnTeleport()
	if not queueFn then
		return
	end
	local payload = string.format(
		'pcall(function() loadstring(game:HttpGet("%s?t=" .. tostring(os.clock())))() end)',
		ENTRY_URL
	)
	local ok = pcall(queueFn, payload)
	if ok then
		queuedThisSession = true
	end
end

local rejoinInProgress = false
local function rejoinCurrentServer(reason: string?)
	if state.autoRejoinOnKick ~= true or rejoinInProgress then
		return
	end
	rejoinInProgress = true
	queueHubAutoLoad()

	local placeId = game.PlaceId
	local jobId = game.JobId
	warn("[DivineHub] Rejoin triggered:", tostring(reason or "kick/disconnect"))

	task.spawn(function()
		task.wait(0.8)
		if jobId ~= "" then
			local okSame = pcall(function()
				TeleportService:TeleportToPlaceInstance(placeId, jobId, localPlayer)
			end)
			if okSame then
				task.wait(4)
			end
		end
		pcall(function()
			TeleportService:Teleport(placeId, localPlayer)
		end)
		task.wait(5)
		rejoinInProgress = false
	end)
end

queueHubAutoLoad()

GuiService.ErrorMessageChanged:Connect(function(msg: string)
	if state.autoRejoinOnKick == true and msg ~= "" then
		rejoinCurrentServer(msg)
	end
end)

TeleportService.TeleportInitFailed:Connect(function(_, result, errMsg)
	if state.autoRejoinOnKick == true then
		rejoinInProgress = false
		rejoinCurrentServer(tostring(result) .. " " .. tostring(errMsg))
	end
end)

local applyDimGame = function() end
if type(ThemeMod) == "table" and type(ThemeMod.createDimOverlay) == "function" then
	local okDim, _, _, dimFn = pcall(ThemeMod.createDimOverlay, playerGui, state)
	if okDim and type(dimFn) == "function" then
		applyDimGame = dimFn
	end
end

local automation: { [string]: any } = {
	remotes = remotes,
	tapX2 = AutoTapX2Mod,
	upgradeTrain = AutoUpgradeTrainMod,
	upgradePenPond = AutoUpgradePenPondMod,
	throw = AutoThrowMod,
	digGreen = DigGreenSkillCheckMod,
	reveal = RevealHandlerMod,
	throwTeleport = ThrowTeleportMod,
}

local components = (type(ComponentsMod) == "table" and type(ComponentsMod.new) == "function")
	and ComponentsMod.new(function() return getTonedPalette(state, ThemeMod) end, SubGroupIconsMod)
	or {}

local window = safeWindowNew(WindowMod, playerGui, state)
local sidebar = safeSidebarNew(SidebarMod, window and window.navScroll, window and window.contentScroll)
assert(sidebar, "[DivineHub] SidebarMod.new trả về nil")

if window and typeof(window.statusPill) == "Instance" and window.statusPill:IsA("TextLabel") then
	local pill = window.statusPill :: TextLabel
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.TextTruncate = Enum.TextTruncate.None
	pill.TextWrapped = false
end

local overrideHubStatusText: string? = nil
local overrideHubStatusActive: boolean? = nil

local function renderHubStatus()
	if not (window and typeof(window.statusPill) == "Instance" and window.statusPill:IsA("TextLabel")) then
		return
	end
	local pill = window.statusPill :: TextLabel
	local pal = getTonedPalette(state, ThemeMod)
	if overrideHubStatusText and overrideHubStatusText ~= "" then
		pill.Text = overrideHubStatusText
		pill.TextColor3 = (overrideHubStatusActive == true) and pal.Accent or pal.Muted
	elseif state.autoThrowEnabled then
		pill.Text = "AUTO THROW: ON"
		pill.TextColor3 = pal.Accent
	elseif state.autoTrainEnabled then
		pill.Text = "AUTO TRAIN: ON"
		pill.TextColor3 = pal.Accent
	elseif state.autoEquipBest then
		pill.Text = "AUTO PET: ON"
		pill.TextColor3 = pal.Accent
	else
		pill.Text = "IDLE"
		pill.TextColor3 = pal.Muted
	end
end

local homePage = sidebar.createRoutePage("Home")
local stealPage = sidebar.createRoutePage("Steal")
local farmPage = sidebar.createRoutePage("Farm")
local petPage = sidebar.createRoutePage("Pet")
local eventsPage = sidebar.createRoutePage("Events")
local playerPage = sidebar.createRoutePage("Player")
local sysPage = sidebar.createRoutePage("System")
local uiPage = sidebar.createRoutePage("UI")

local homeBtn = sidebar.createMainNavItem("Home", "Nhà", "home", 1, false)
local stealBtn = sidebar.createMainNavItem("Steal", "Trộm", "egg", 2, false)
local farmBtn = sidebar.createMainNavItem("Farm", "Farm", "farm", 3, false)
local petBtn = sidebar.createMainNavItem("Pet", "Pet", "egg", 4, false)
local eventsBtn = sidebar.createMainNavItem("Events", "Sự kiện", "event", 5, false)
local playerBtn = sidebar.createMainNavItem("Player", "Người chơi", "player", 6, false)

local sysBtn = sidebar.createMainNavItem("System", "Hệ thống", "settings", 7, true)
local serverSubBtn = sidebar.createSubNavItem("Server", "Server", "System", 8, 16, 48)
local webhookSubBtn = sidebar.createSubNavItem("Webhook", "Webhook", "System", 9, 28, 48)
local optimizeSubBtn = sidebar.createSubNavItem("Optimize", "Tối ưu", "System", 10, 16, 48)
local uiSubBtn = sidebar.createSubNavItem("UI", "Giao diện", "System", 11, 28, 48)
local configSubBtn = sidebar.createSubNavItem("Config", "Cấu hình", "System", 12, 16, 48)

if type(sidebar.setGroupExpanded) == "function" then
	pcall(sidebar.setGroupExpanded, "System", true)
end

local trainRefs, throwRefs, petRefs, systemRefs, uiRefs, playerRefs
local isProgrammaticScroll = false

local function applyNavSelectionStyles(pal)
	pal = normalizePalette(pal)
	if not sidebar or type(sidebar.navButtons) ~= "table" then return end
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
				if type(item.setIconColor) == "function" then pcall(item.setIconColor, fg) end
				if item.label then item.label.TextColor3 = fg; item.label.Font = Enum.Font.GothamMedium end
				if item.arrow then item.arrow.TextColor3 = pal.Muted end
			end
		end
	end
end

local function applyAllStyles()
	local ok, err = pcall(function()
		local pal = getTonedPalette(state, ThemeMod)
		local opacity = tonumber(state.opacityPercent) or 100
		local transp = math.clamp((100 - opacity) / 100, 0, 0.55)

		if window and window.mainFrame then
			window.mainFrame.BackgroundColor3 = pal.BgMain
			window.mainFrame.BackgroundTransparency = transp
			if window.mainStroke then window.mainStroke.Color = pal.Line end
		end
		if window and window.sidebar then
			window.sidebar.BackgroundColor3 = pal.BgSidebar
			window.sidebar.BackgroundTransparency = math.clamp(transp + 0.01, 0, 0.6)
			if window.sideRightBorder then window.sideRightBorder.BackgroundColor3 = pal.Line end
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
				for _, s in ipairs(window.searchIconParts.strokes or {}) do s.Color = pal.Muted end
				for _, f in ipairs(window.searchIconParts.fills or {}) do f.BackgroundColor3 = pal.Muted end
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
			if window.statusPill then window.statusPill.BackgroundColor3 = pal.BgCard; renderHubStatus() end
			if window.collapseBtn then window.collapseBtn.BackgroundColor3 = pal.BgControl; window.collapseBtn.TextColor3 = pal.Text end
		end

		applyNavSelectionStyles(pal)
		if sidebar and type(sidebar.connectZigZagLines) == "function" then
			pcall(sidebar.connectZigZagLines, safeLerp(pal.Line, pal.Muted, 0.2))
		end

		if type(components) == "table" then
			for _, hTag in ipairs(components.headerTags or {}) do if hTag then hTag.TextColor3 = pal.Muted end end
			for _, hTitle in ipairs(components.headerTitles or {}) do if hTitle then hTitle.TextColor3 = pal.Text end end
			for _, cardBundle in ipairs(components.cardBundles or {}) do
				if type(cardBundle) == "table" then
					if cardBundle.card then cardBundle.card.BackgroundColor3 = pal.BgCard; cardBundle.card.BackgroundTransparency = math.clamp(transp + 0.03, 0, 0.6) end
					if cardBundle.stroke then cardBundle.stroke.Color = pal.Line end
					if cardBundle.grip then cardBundle.grip.TextColor3 = pal.Muted end
					if cardBundle.lbl then cardBundle.lbl.TextColor3 = pal.Text end
					if cardBundle.div then cardBundle.div.BackgroundColor3 = pal.Line end
				end
			end
			for _, tItem in ipairs(components.toggleRegistry or {}) do
				if type(tItem) == "table" then
					if tItem.label then tItem.label.TextColor3 = pal.Text end
					if type(tItem.paint) == "function" then pcall(tItem.paint, pal.Accent, pal.BgControl) end
				end
			end
			for _, sItem in ipairs(components.sliderRegistry or {}) do
				if type(sItem) == "table" then
					if sItem.label then sItem.label.TextColor3 = pal.Text end
					if sItem.track then sItem.track.BackgroundColor3 = pal.BgControl end
					if sItem.fill then sItem.fill.BackgroundColor3 = pal.Accent end
					if sItem.valBox then sItem.valBox.BackgroundColor3 = pal.BgControl; sItem.valBox.TextColor3 = pal.Text end
					if sItem.valStroke then sItem.valStroke.Color = pal.Line end
				end
			end
			for _, kItem in ipairs(components.keybindRegistry or {}) do
				if type(kItem) == "table" then
					if kItem.label then kItem.label.TextColor3 = pal.Text end
					if kItem.btn then kItem.btn.BackgroundColor3 = pal.BgControl; kItem.btn.TextColor3 = pal.Text end
					if kItem.stroke then kItem.stroke.Color = pal.Line end
				end
			end
		end

		for _, r in ipairs({ trainRefs, throwRefs, petRefs }) do
			if r and type(r.infoCells) == "table" then
				for _, infoCell in ipairs(r.infoCells) do if infoCell then infoCell.TextColor3 = pal.Text end end
			end
		end
		if playerRefs and type(playerRefs.applyTheme) == "function" then pcall(playerRefs.applyTheme) end
		if systemRefs and type(systemRefs.applyTheme) == "function" then pcall(systemRefs.applyTheme) end
		if uiRefs and type(uiRefs.swatchCards) == "table" then
			for _, sw in ipairs(uiRefs.swatchCards) do
				if type(sw) == "table" then
					local chosen = (sw.index == state.paletteIndex)
					if sw.btn then sw.btn.BackgroundColor3 = pal.BgCard; sw.btn.BackgroundTransparency = math.clamp(transp + 0.02, 0, 0.58) end
					if sw.stroke then sw.stroke.Color = chosen and pal.Text or pal.Line; sw.stroke.Thickness = chosen and 1.6 or 1 end
					if sw.label then sw.label.TextColor3 = chosen and pal.Text or pal.Muted end
				end
			end
		end
	end)
	if not ok then warn("[DivineHub] applyAllStyles caught error:", tostring(err)) end
end

local ctx: { [string]: any } = {
	state = state,
	theme = ThemeMod,
	automation = automation,
	components = components,
	window = window,
	sidebar = sidebar,
	SidebarMod = SidebarMod,
	applyDimGame = applyDimGame,
	applyAllStyles = applyAllStyles,
	loadModule = loadRepoModule,
	pages = {
		Home = homePage,
		Steal = stealPage,
		Farm = farmPage,
		Pet = petPage,
		Events = eventsPage,
		Player = playerPage,
		System = sysPage,
		UI = uiPage,
	},
	homePage = homePage,
	stealPage = stealPage,
	farmPage = farmPage,
	petPage = petPage,
	eventsPage = eventsPage,
	playerPage = playerPage,
	sysPage = sysPage,
	uiPage = uiPage,
	setHubStatus = function(text: string?, active: boolean?)
		overrideHubStatusText = (text and text ~= "") and text or nil
		overrideHubStatusActive = overrideHubStatusText and (active == true) or nil
		renderHubStatus()
	end,
	queueHubAutoLoad = queueHubAutoLoad,
	rejoinCurrentServer = rejoinCurrentServer,
	saveRecoveryPrefs = function()
		saveRecoveryPrefs(state.autoRejoinOnKick == true, state.autoLoadScript == true)
		if state.autoLoadScript == true then
			queuedThisSession = false
			queueHubAutoLoad()
		end
	end,
	togglePet = function(petId: any)
		if petRefs and type(petRefs.togglePet) == "function" then
			pcall(petRefs.togglePet, petId)
		end
	end,
}
renderHubStatus()

local throwModules = {
	ThrowTeleport = ThrowTeleportMod,
	DigGreenSkillCheck = DigGreenSkillCheckMod,
	RevealHandler = RevealHandlerMod,
	AutoThrow = AutoThrowMod,
}

local function throwLoader(name: string)
	if throwModules[name] ~= nil then
		return throwModules[name]
	end
	local aliases = {
		ThrowTeleport = "tabs/throwanimals/ThrowTeleport.luau",
		DigGreenSkillCheck = "tabs/throwanimals/DigGreenSkillCheck.luau",
		RevealHandler = "tabs/throwanimals/RevealHandler.luau",
		AutoThrow = "tabs/throwanimals/AutoThrow.luau",
	}
	local rel = aliases[name] or name
	local loaded = safeLoad(rel)
	if loaded ~= nil then
		throwModules[name] = loaded
	end
	return loaded
end

local function mountTab(mod, page: Instance, tabCtx)
	if type(mod) ~= "table" then
		return nil
	end
	if type(mod.build) == "function" then
		return mod.build(page, tabCtx)
	end
	if type(mod.mount) == "function" then
		local deps: { [string]: any } = {
			ctx = tabCtx,
			state = tabCtx and tabCtx.state or state,
			loader = throwLoader,
			modules = throwModules,
			page = page,
			parent = (tabCtx and tabCtx.stealCard) or page,
			card = tabCtx and tabCtx.stealCard,
		}
		local okDeps, resDeps = pcall(mod.mount, deps)
		if okDeps then
			return resDeps
		end
		local okPage, resPage = pcall(mod.mount, page, tabCtx)
		if okPage then
			return resPage
		end
		error(tostring(resDeps))
	end
	return nil
end

local function buildInfoPage(page: Instance, idxTag: string, titleText: string, cardTitle: string, routeId: string, headerOrder: number?, cardOrder: number?)
	local subCard: any = nil
	if type(components) == "table" then
		if type(components.createSectionHeader) == "function" then
			pcall(components.createSectionHeader, page, idxTag, titleText, headerOrder or 1)
		end
		if type(components.createSubGroupCard) == "function" then
			local ok, card = pcall(components.createSubGroupCard, page, cardTitle, cardOrder or 2, routeId)
			if ok then
				subCard = card
			end
		end
	end
	return subCard
end

buildInfoPage(homePage, "01", "NHÀ", "TỔNG QUAN", "Home", 1, 2)
local stealCard = buildInfoPage(stealPage, "01", "Main", "CHỨC NĂNG Ném", "Throw", 1, 2)
ctx.stealCard = stealCard
local rotationCard = buildInfoPage(stealPage, "02", "Xoay vòng ưu tiên", "XOAY VÒNG ƯU TIÊN", "Throw", 3, 4)
ctx.rotationCard = rotationCard
buildInfoPage(eventsPage, "04", "SỰ KIỆN", "SỰ KIỆN HIỆN TẠI", "Events", 1, 2)

if ThrowTab then
	local okTh, resTh = pcall(mountTab, ThrowTab, stealPage, ctx)
	if okTh then throwRefs = resTh else warn("[DivineHub] ThrowTab mount failed:", tostring(resTh)) end
end
if TrainTab then
	local okTrain, resTrain = pcall(mountTab, TrainTab, farmPage, ctx)
	if okTrain then trainRefs = resTrain else warn("[DivineHub] TrainTab mount failed:", tostring(resTrain)) end
end
if PetTab then
	local okPet, resPet = pcall(mountTab, PetTab, petPage, ctx)
	if okPet then petRefs = resPet else warn("[DivineHub] PetTab mount failed:", tostring(resPet)) end
end
if PlayerTab then
	local okP, resP = pcall(mountTab, PlayerTab, playerPage, ctx)
	if okP then playerRefs = resP else buildInfoPage(playerPage, "05", "NGƯỜI CHƠI", "THÔNG TIN NGƯỜI CHƠI", "Player", 1, 2) end
else
	buildInfoPage(playerPage, "05", "NGƯỜI CHƠI", "THÔNG TIN NGƯỜI CHƠI", "Player", 1, 2)
end
if SystemTab then
	local okSys, resSys = pcall(mountTab, SystemTab, sysPage, ctx)
	if okSys then systemRefs = resSys else warn("[DivineHub] SystemTab mount failed:", tostring(resSys)) end
end
if UITab then
	local okUi, resUi = pcall(mountTab, UITab, uiPage, ctx)
	if okUi then uiRefs = resUi else warn("[DivineHub] UITab mount failed:", tostring(resUi)) end
end

ctx.setAutoTrain = function(enabled: boolean)
	local want = enabled == true
	state.autoTrainEnabled = want
	if trainRefs then
		if want then
			if type(trainRefs.startTraining) == "function" then
				pcall(trainRefs.startTraining)
			elseif type(trainRefs.start) == "function" then
				pcall(trainRefs.start)
			end
		else
			if type(trainRefs.stopTraining) == "function" then
				pcall(trainRefs.stopTraining, "Xoay vòng -> dừng Train")
			elseif type(trainRefs.stop) == "function" then
				pcall(trainRefs.stop)
			end
		end
	end
	renderHubStatus()
end

applyAllStyles()

local function scrollToSystemSection(targetKey: string)
	isProgrammaticScroll = true
	task.defer(function()
		local scroll = window and window.contentScroll
		if not scroll then isProgrammaticScroll = false; return end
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
		if typeof(page) == "Instance" and page:IsA("GuiObject") then page.Visible = (k == pageKey) end
	end
	if isSystemGroup then
		if type(sidebar.setGroupExpanded) == "function" then pcall(sidebar.setGroupExpanded, "System", true) end
	elseif type(sidebar.collapseOtherGroups) == "function" then
		pcall(sidebar.collapseOtherGroups, nil)
	end
	local navInfo = sidebar.navButtons and sidebar.navButtons[routeId]
	if navInfo and window and window.pageTitleLabel then
		window.pageTitleLabel.Text = isSystemGroup and "HỆ THỐNG" or (navInfo.title or routeId)
	elseif window and window.pageTitleLabel then
		window.pageTitleLabel.Text = string.upper(routeId)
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
			if sec and sec.Visible and sec.AbsolutePosition.Y <= scrollTop then matchedKey = key end
		end
		if sidebar.activeRoute ~= matchedKey then
			sidebar.activeRoute = matchedKey
			applyNavSelectionStyles(getTonedPalette(state, ThemeMod))
		end
	end)
end

local function bindClick(btn, routeId: string)
	local target = (type(btn) == "table" and btn.button) or btn
	if typeof(target) == "Instance" and target:IsA("GuiButton") then
		target.MouseButton1Click:Connect(function() selectRoute(routeId) end)
	end
end
bindClick(homeBtn, "Home"); bindClick(stealBtn, "Steal"); bindClick(farmBtn, "Farm")
bindClick(petBtn, "Pet"); bindClick(eventsBtn, "Events"); bindClick(playerBtn, "Player")
bindClick(sysBtn, "System")
bindClick(serverSubBtn, "Server"); bindClick(webhookSubBtn, "Webhook"); bindClick(optimizeSubBtn, "Optimize")
bindClick(uiSubBtn, "UI"); bindClick(configSubBtn, "Config")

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
		if firstMatchRoute and sidebar.activeRoute ~= firstMatchRoute then selectRoute(firstMatchRoute) end
	end)
end

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.Keyboard and state.toggleKey and input.KeyCode == state.toggleKey then
		if window and window.mainFrame then window.mainFrame.Visible = not window.mainFrame.Visible end
	end
end)

selectRoute("Server")

local alive = true
if window and typeof(window.screenGui) == "Instance" then
	window.screenGui.Destroying:Connect(function()
		alive = false
		state.autoEquipBest = false
		if throwRefs and type(throwRefs.destroy) == "function" then pcall(throwRefs.destroy) end
		if trainRefs and type(trainRefs.stopTraining) == "function" then pcall(trainRefs.stopTraining, "Hub destroyed") end
		if petRefs and type(petRefs.stop) == "function" then pcall(petRefs.stop) end
	end)
end

task.spawn(function()
	local interval = (type(StateMod) == "table" and tonumber(StateMod.DEFAULT_TRAIN_INTERVAL)) or 0.5
	while alive and window and typeof(window.screenGui) == "Instance" and window.screenGui.Parent do
		if throwRefs and type(throwRefs.refreshTelemetry) == "function" then pcall(throwRefs.refreshTelemetry) end
		renderHubStatus()
		task.wait(interval)
	end
end)

local penUpgradeRemote = ReplicatedStorage:FindFirstChild("PenUpgrade") and ReplicatedStorage.PenUpgrade:FindFirstChild("PenAction")
local pondUpgradeRemote = ReplicatedStorage:FindFirstChild("PondUpgrade") and ReplicatedStorage.PondUpgrade:FindFirstChild("PondAction")

task.spawn(function()
	while alive and window and typeof(window.screenGui) == "Instance" and window.screenGui.Parent do
		local penIdx = tonumber(localPlayer:GetAttribute("Pen")) or 1
		local wantPen = (state.autoUpgradePen or state.autoUpgradeAll) == true
		local wantPond = (state.autoUpgradePond or state.autoUpgradeAll) == true
		if wantPen and penUpgradeRemote and penUpgradeRemote:IsA("RemoteEvent") then pcall(function() penUpgradeRemote:FireServer(penIdx) end) end
		if wantPond and pondUpgradeRemote and pondUpgradeRemote:IsA("RemoteEvent") then pcall(function() pondUpgradeRemote:FireServer(penIdx) end) end
		task.wait(2)
	end
end)