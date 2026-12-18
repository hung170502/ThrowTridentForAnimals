-- DivineHub/ui/HubShell.luau
local HubShell = {}

local SYSTEM_ORDER_KEYS = { "Server", "Webhook", "Optimize", "UI", "Config" }

local function safeWindowNew(windowMod, pg, st)
	if type(windowMod) == "table" and type(windowMod.new) == "function" then
		local ok, res = pcall(windowMod.new, pg, st)
		if ok and type(res) == "table" then
			return res
		end
		warn("[DivineHub] WindowMod.new failed:", tostring(res))
	end
	return { mainFrame = nil, navScroll = nil, contentScroll = nil }
end

local function safeSidebarNew(sidebarMod, navScroll, contentScroll)
	if type(sidebarMod) == "table" and type(sidebarMod.new) == "function" then
		local ok, res = pcall(sidebarMod.new, navScroll, contentScroll)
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
			if typeof(contentScroll) == "Instance" then f.Parent = contentScroll end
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
			if typeof(navScroll) == "Instance" then b.Parent = navScroll end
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
			if typeof(navScroll) == "Instance" then b.Parent = navScroll end
			return b
		end,
		connectZigZagLines = function() end,
		setGroupExpanded = function() end,
		collapseOtherGroups = function() end,
		toggleGroup = function() return true end,
	}
end

function HubShell.new(opts)
	local state = opts.state or {}
	local themeMod = opts.themeMod
	local componentsMod = opts.componentsMod
	local ctx = opts.ctx or {}

	local applyDimGame = function() end
	if type(themeMod) == "table" and type(themeMod.createDimOverlay) == "function" then
		local okDim, _, _, dimFn = pcall(themeMod.createDimOverlay, opts.playerGui, state)
		if okDim and type(dimFn) == "function" then
			applyDimGame = dimFn
		end
	end

	local components = (type(componentsMod) == "table" and type(componentsMod.new) == "function")
		and componentsMod.new(function()
			if type(themeMod) == "table" and type(themeMod.getTonedPalette) == "function" then
				local okP, pal = pcall(themeMod.getTonedPalette, state, themeMod)
				if okP and type(pal) == "table" then return pal end
			end
			return {}
		end)
		or {}

	local window = safeWindowNew(opts.windowMod, opts.playerGui, state)
	local sidebar = safeSidebarNew(opts.sidebarMod, window and window.navScroll, window and window.contentScroll)

	local pages = {
		home = sidebar.createRoutePage("Home"),
		steal = sidebar.createRoutePage("Steal"),
		farm = sidebar.createRoutePage("Farm"),
		events = sidebar.createRoutePage("Events"),
		player = sidebar.createRoutePage("Player"),
		sys = sidebar.createRoutePage("System"),
		ui = sidebar.createRoutePage("UI"),
	}

	local navButtons = {
		home = sidebar.createMainNavItem("Home", "Nhà", "home", 1, false),
		steal = sidebar.createMainNavItem("Steal", "Trộm", "egg", 2, false),
		farm = sidebar.createMainNavItem("Farm", "Farm", "farm", 3, false),
		events = sidebar.createMainNavItem("Events", "Sự kiện", "event", 4, false),
		player = sidebar.createMainNavItem("Player", "Người chơi", "player", 5, false),
		sys = sidebar.createMainNavItem("System", "Hệ thống", "settings", 6, true),
		server = sidebar.createSubNavItem("Server", "Server", "System", 7, 16, 48),
		webhook = sidebar.createSubNavItem("Webhook", "Webhook", "System", 8, 28, 48),
		optimize = sidebar.createSubNavItem("Optimize", "Tối ưu", "System", 9, 16, 48),
		ui = sidebar.createSubNavItem("UI", "Giao diện", "System", 10, 28, 48),
		config = sidebar.createSubNavItem("Config", "Cấu hình", "System", 11, 16, 48),
	}

	if type(sidebar.setGroupExpanded) == "function" then
		pcall(sidebar.setGroupExpanded, "System", true)
	end

	local isProgrammaticScroll = false

	local function applyAllStyles()
		if type(themeMod) == "table" and type(themeMod.applyHubStyles) == "function" then
			themeMod.applyHubStyles({
				state = state,
				themeMod = themeMod,
				window = window,
				sidebar = sidebar,
				components = components,
				refs = ctx.refs,
			})
		end
	end

	local function scrollToSystemSection(targetKey: string)
		local systemRefs = ctx.refs and ctx.refs.system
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

		if isSystemGroup then
			scrollToSystemSection(routeId)
		end
	end

	local function bindNavigation()
		local map = {
			{ navButtons.home, "Home" },
			{ navButtons.steal, "Steal" },
			{ navButtons.farm, "Farm" },
			{ navButtons.events, "Events" },
			{ navButtons.player, "Player" },
			{ navButtons.sys, "System" },
			{ navButtons.server, "Server" },
			{ navButtons.webhook, "Webhook" },
			{ navButtons.optimize, "Optimize" },
			{ navButtons.ui, "UI" },
			{ navButtons.config, "Config" },
		}
		for _, pair in ipairs(map) do
			local btn, routeId = pair[1], pair[2]
			if typeof(btn) == "Instance" and btn:IsA("GuiButton") then
				btn.MouseButton1Click:Connect(function()
					selectRoute(routeId)
				end)
			end
		end

		if window and typeof(window.contentScroll) == "Instance" then
			window.contentScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				local systemRefs = ctx.refs and ctx.refs.system
				if isProgrammaticScroll or not pages.sys.Visible or not systemRefs or not systemRefs.sections then
					return
				end
				local scroll = window.contentScroll
				local scrollTop = scroll.AbsolutePosition.Y + 24
				local matchedKey = "Server"
				for _, key in ipairs(SYSTEM_ORDER_KEYS) do
					local sec = systemRefs.sections[key]
					if sec and sec.Visible and sec.AbsolutePosition.Y <= scrollTop then
						matchedKey = key
					end
				end
				if sidebar.activeRoute ~= matchedKey then
					sidebar.activeRoute = matchedKey
					if type(themeMod) == "table" and type(themeMod.applyNavSelectionStyles) == "function" then
						themeMod.applyNavSelectionStyles(sidebar, themeMod.getTonedPalette(state, themeMod))
					end
				end
			end)
		end
	end

	local function buildFallbackPage(page: Instance, idxTag: string, titleText: string, cardTitle: string, routeId: string)
		if type(components) == "table" then
			if type(components.createSectionHeader) == "function" then
				pcall(components.createSectionHeader, page, idxTag, titleText, 1)
			end
			if type(components.createSubGroupCard) == "function" then
				pcall(components.createSubGroupCard, page, cardTitle, 2, routeId)
			end
		end
	end

	return {
		window = window,
		sidebar = sidebar,
		components = components,
		pages = pages,
		applyDimGame = applyDimGame,
		applyAllStyles = applyAllStyles,
		selectRoute = selectRoute,
		bindNavigation = bindNavigation,
		buildFallbackPage = buildFallbackPage,
	}
end

return HubShell