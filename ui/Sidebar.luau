-- DivineHub/ui/Sidebar.luau
local Sidebar = {}

local DEFAULT_TEXT = Color3.fromRGB(238, 241, 255)
local DEFAULT_MUTED = Color3.fromRGB(165, 175, 205)
local DEFAULT_SIDEBAR_BG = Color3.fromRGB(16, 18, 28)

local function resolveHelper(name: string)
	local okEnv, env = pcall(function()
		local fn = rawget(_G, "getgenv")
		return (typeof(fn) == "function") and fn() or nil
	end)
	if okEnv and type(env) == "table" then
		local sharedHub = env.DivineHub or env.DivineHubShared
		if type(sharedHub) == "table" and type(sharedHub[name]) == "table" then
			return sharedHub[name]
		end
	end

	local okScript, cur = pcall(function()
		return script and script.Parent or nil
	end)
	if okScript and typeof(cur) == "Instance" then
		local mod = cur:FindFirstChild(name)
		if mod and mod:IsA("ModuleScript") then
			local okReq, loaded = pcall(require, mod)
			if okReq and type(loaded) == "table" then
				return loaded
			end
		end
		if name == "SidebarIcons" then
			local root = cur.Parent
			local assets = root and root:FindFirstChild("assets")
			local assetMod = assets and assets:FindFirstChild("SidebarIcons")
			if assetMod and assetMod:IsA("ModuleScript") then
				local okReq, loaded = pcall(require, assetMod)
				if okReq and type(loaded) == "table" then
					return loaded
				end
			end
		end
	end
	return nil
end

function Sidebar.new(navScroll, contentScroll, iconsMod, helpers: { SidebarIcons: any?, SidebarZigZag: any? }?)
	local sidebarIcons = (helpers and helpers.SidebarIcons) or resolveHelper("SidebarIcons")
	local sidebarZigZagMod = (helpers and helpers.SidebarZigZag) or resolveHelper("SidebarZigZag")
	local activeIcons = (sidebarIcons and type(sidebarIcons.resolveModule) == "function")
		and sidebarIcons.resolveModule(iconsMod)
		or iconsMod

	local self = {
		activeRoute = "Server",
		routePages = {},
		navButtons = {},
		subTabRows = {},
		expandedGroups = {},
		zigZagNodes = {},
		lastLineCol = nil,
	}

	if typeof(navScroll) == "Instance" then
		pcall(function()
			if navScroll:IsA("ScrollingFrame") then
				navScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
				navScroll.ScrollBarThickness = navScroll.ScrollBarThickness > 0 and navScroll.ScrollBarThickness or 3
			end
			if not navScroll:FindFirstChildOfClass("UIListLayout") then
				local list = Instance.new("UIListLayout")
				list.Padding = UDim.new(0, 4)
				list.SortOrder = Enum.SortOrder.LayoutOrder
				list.Parent = navScroll
			end
		end)
	end

	local zigZag = (sidebarZigZagMod and type(sidebarZigZagMod.new) == "function")
		and sidebarZigZagMod.new(
			navScroll,
			function() return self.subTabRows end,
			function() return self.navButtons end,
			DEFAULT_MUTED
		)
		or nil

	function self.connectZigZagLines(lineCol: Color3)
		self.lastLineCol = lineCol
		if zigZag then
			zigZag.connect(lineCol)
		end
	end

	function self.createRoutePage(routeId: string)
		local holder = Instance.new("Frame")
		holder.Name = routeId .. "Page"
		holder.Size = UDim2.new(1, 0, 0, 0)
		holder.AutomaticSize = Enum.AutomaticSize.Y
		holder.BackgroundTransparency = 1
		holder.Visible = false
		if typeof(contentScroll) == "Instance" then
			holder.Parent = contentScroll
		end

		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 14)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = holder

		self.routePages[routeId] = holder
		return holder
	end

	function self.createMainNavItem(routeId: string, titleText: string, iconKey: string, order: number, _hasChildren: any)
		local btn = Instance.new("TextButton")
		btn.LayoutOrder = order
		btn.Size = UDim2.new(1, -16, 0, 34)
		btn.Position = UDim2.fromOffset(8, 0)
		btn.Text = ""
		btn.BackgroundTransparency = 1
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.ZIndex = 3
		if typeof(navScroll) == "Instance" then
			btn.Parent = navScroll
		end
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(3, 16)
		bar.Position = UDim2.new(0, 6, 0.5, -8)
		bar.BorderSizePixel = 0
		bar.Visible = false
		bar.ZIndex = 4
		bar.Parent = btn
		Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

		local iconHolder = Instance.new("Frame")
		iconHolder.Name = "NavIconHolder"
		iconHolder.Size = UDim2.fromOffset(18, 18)
		iconHolder.Position = UDim2.new(0, 14, 0.5, -9)
		iconHolder.BackgroundTransparency = 1
		iconHolder.ZIndex = 4
		iconHolder.Parent = btn

		local iconImg: ImageLabel? = nil
		if sidebarIcons and type(sidebarIcons.mount) == "function" then
			iconImg = sidebarIcons.mount(iconHolder, activeIcons, iconKey, titleText, 4, DEFAULT_TEXT)
		else
			local created = Instance.new("ImageLabel")
			created.Size = UDim2.fromOffset(15, 15)
			created.Position = UDim2.fromScale(0.5, 0.5)
			created.AnchorPoint = Vector2.new(0.5, 0.5)
			created.BackgroundTransparency = 1
			created.ImageColor3 = DEFAULT_TEXT
			created.ZIndex = 4
			created.Parent = iconHolder
			iconImg = created
		end

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -56, 1, 0)
		lbl.Position = UDim2.fromOffset(38, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12.5
		lbl.TextColor3 = DEFAULT_TEXT
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = titleText
		lbl.ZIndex = 4
		lbl.Parent = btn

		local arrow = Instance.new("TextLabel")
		arrow.Size = UDim2.fromOffset(14, 14)
		arrow.Position = UDim2.new(1, -20, 0.5, -7)
		arrow.BackgroundTransparency = 1
		arrow.Font = Enum.Font.GothamBold
		arrow.TextSize = 10
		arrow.TextColor3 = DEFAULT_MUTED
		arrow.Text = ""
		arrow.Visible = false
		arrow.ZIndex = 4
		arrow.Parent = btn

		self.navButtons[routeId] = {
			button = btn,
			bar = bar,
			icon = iconImg,
			label = lbl,
			arrow = arrow,
			title = string.upper(titleText),
			setIconColor = function(col: Color3)
				if iconImg and iconImg.Parent and typeof(col) == "Color3" then
					iconImg.ImageColor3 = col
				end
			end,
		}

		return btn
	end

	function self.createSubNavItem(routeId: string, labelText: string, parentGroup: string, order: number, xOffset: number, _extraOffset: number?)
		local isExpanded = (self.expandedGroups[parentGroup] ~= false)

		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 28)
		row.BackgroundTransparency = 1
		row.Visible = isExpanded
		row.ZIndex = 3
		if typeof(navScroll) == "Instance" then
			row.Parent = navScroll
		end

		local hitBtn = Instance.new("TextButton")
		hitBtn.Size = UDim2.fromScale(1, 1)
		hitBtn.BackgroundTransparency = 1
		hitBtn.Text = ""
		hitBtn.ZIndex = 6
		hitBtn.Parent = row

		local ringOuter = Instance.new("Frame")
		ringOuter.Size = UDim2.fromOffset(12, 12)
		ringOuter.Position = UDim2.new(0, xOffset, 0.5, -6)
		ringOuter.BackgroundColor3 = DEFAULT_SIDEBAR_BG
		ringOuter.BorderSizePixel = 0
		ringOuter.ZIndex = 4
		ringOuter.Parent = row
		Instance.new("UICorner", ringOuter).CornerRadius = UDim.new(1, 0)

		local ringStroke = Instance.new("UIStroke")
		ringStroke.Color = DEFAULT_MUTED
		ringStroke.Thickness = 1.4
		ringStroke.Parent = ringOuter

		local centerDot = Instance.new("Frame")
		centerDot.Size = UDim2.fromOffset(4, 4)
		centerDot.Position = UDim2.fromScale(0.5, 0.5)
		centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
		centerDot.BackgroundColor3 = DEFAULT_MUTED
		centerDot.BorderSizePixel = 0
		centerDot.ZIndex = 5
		centerDot.Parent = ringOuter
		Instance.new("UICorner", centerDot).CornerRadius = UDim.new(1, 0)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -(xOffset + 22), 1, 0)
		lbl.Position = UDim2.fromOffset(xOffset + 20, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12
		lbl.TextColor3 = DEFAULT_MUTED
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = labelText
		lbl.ZIndex = 4
		lbl.Parent = row

		self.navButtons[routeId] = {
			button = hitBtn,
			ringOuter = ringOuter,
			ringStroke = ringStroke,
			centerDot = centerDot,
			label = lbl,
			isSub = true,
			parentGroup = parentGroup,
			title = string.upper(labelText),
		}
		table.insert(self.zigZagNodes, ringOuter)
		table.insert(self.subTabRows, { row = row, parentGroup = parentGroup, routeId = routeId })

		return hitBtn
	end

	function self.setGroupExpanded(parentGroup: string, isExpanded: boolean)
		local expandedBool = (isExpanded == true)
		self.expandedGroups[parentGroup] = expandedBool

		for _, entry in ipairs(self.subTabRows) do
			if entry.parentGroup == parentGroup and entry.row then
				entry.row.Visible = expandedBool
			end
		end

		local parentNav = self.navButtons[parentGroup]
		if parentNav and parentNav.arrow then
			parentNav.arrow.Text = ""
			parentNav.arrow.Visible = false
		end

		if self.lastLineCol then
			self.connectZigZagLines(self.lastLineCol)
		end
	end

	function self.collapseOtherGroups(keepGroup: string?)
		local seenGroups = {}
		for _, entry in ipairs(self.subTabRows) do
			local g = entry.parentGroup
			if g and g ~= keepGroup and not seenGroups[g] then
				seenGroups[g] = true
				self.setGroupExpanded(g, false)
			end
		end
	end

	function self.toggleGroup(parentGroup: string)
		local cur = (self.expandedGroups[parentGroup] ~= false)
		self.setGroupExpanded(parentGroup, not cur)
		return not cur
	end

	return self
end

return Sidebar