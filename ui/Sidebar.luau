-- DivineHub/ui/Sidebar.luau
local RunService = game:GetService("RunService")

local Sidebar = {}

local FALLBACK_IDS = {
	home = "rbxassetid://109841253338329",
	egg = "rbxassetid://72669221096319",
	farm = "rbxassetid://100976494216154",
	event = "rbxassetid://72669221096319",
	player = "rbxassetid://114567720540659",
	players = "rbxassetid://114567720540659",
	settings = "rbxassetid://106205298246017",
	system = "rbxassetid://106205298246017",
	sliders = "rbxassetid://75780544616650",
	ui_color = "rbxassetid://127369887384101",
	default_icon = "rbxassetid://112330254035751",
	quick_bar = "rbxassetid://109718589733073",
	chevron_right = "rbxassetid://101007429951147",
}

local KEY_ALIASES = {
	["home"] = "home",
	["nha"] = "home",
	["nhà"] = "home",
	["egg"] = "egg",
	["trom"] = "egg",
	["trộm"] = "egg",
	["farm"] = "farm",
	["event"] = "event",
	["events"] = "event",
	["su kien"] = "event",
	["sự kiện"] = "event",
	["player"] = "players",
	["players"] = "players",
	["nguoi choi"] = "players",
	["người chơi"] = "players",
	["settings"] = "settings",
	["setting"] = "settings",
	["system"] = "settings",
	["he thong"] = "settings",
	["hệ thống"] = "settings",
	["sliders"] = "sliders",
	["giao dien"] = "sliders",
	["giao diện"] = "sliders",
}

local DEFAULT_TEXT = Color3.fromRGB(238, 241, 255)
local DEFAULT_MUTED = Color3.fromRGB(165, 175, 205)
local DEFAULT_SIDEBAR_BG = Color3.fromRGB(16, 18, 28)

local function resolveSidebarIconKey(rawKey: any, titleHint: any?): string
	for _, candidate in ipairs({ rawKey, titleHint }) do
		if candidate ~= nil then
			local s = string.lower(string.gsub(tostring(candidate), "^%s*(.-)%s*$", "%1"))
			if KEY_ALIASES[s] then
				return KEY_ALIASES[s]
			end
			if FALLBACK_IDS[s] then
				return s
			end

			local upper = string.upper(s)
			if string.find(upper, "HOME", 1, true) or string.find(upper, "NH", 1, true) then
				return "home"
			end
			if string.find(upper, "FARM", 1, true) then
				return "farm"
			end
			if (string.find(upper, "NG", 1, true) and string.find(upper, "CH", 1, true)) or string.find(upper, "PLAYER", 1, true) then
				return "players"
			end
			if string.find(upper, "KI", 1, true) or string.find(upper, "EVENT", 1, true) then
				return "event"
			end
			if string.find(upper, "TR", 1, true) or string.find(upper, "EGG", 1, true) then
				return "egg"
			end
			if string.find(upper, "TH", 1, true) or string.find(upper, "SYSTEM", 1, true) or string.find(upper, "SETTING", 1, true) then
				return "settings"
			end
			if string.find(upper, "GIAO DI", 1, true) then
				return "sliders"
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

function Sidebar.new(navScroll, contentScroll, iconsMod)
	local activeIcons = resolveIconsModule(iconsMod)

	local self = {
		activeRoute = "Server",
		routePages = {},
		navButtons = {},
		subTabRows = {},
		expandedGroups = {},
		zigZagNodes = {},
		lastLineCol = nil,
		drawToken = 0,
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

	local parentContainer = (typeof(navScroll) == "Instance" and navScroll.Parent) or navScroll
	local overlay = Instance.new("Frame")
	overlay.Name = "ZigZagOverlay"
	overlay.Size = (typeof(navScroll) == "Instance" and navScroll.Size) or UDim2.fromScale(1, 1)
	overlay.Position = (typeof(navScroll) == "Instance" and navScroll.Position) or UDim2.fromOffset(0, 0)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.ClipsDescendants = false
	overlay.ZIndex = ((typeof(navScroll) == "Instance" and navScroll.ZIndex) or 2) + 3
	if typeof(parentContainer) == "Instance" then
		overlay.Parent = parentContainer
	end

	local function syncOverlayBounds()
		if typeof(navScroll) == "Instance" and overlay and overlay.Parent then
			overlay.Size = navScroll.Size
			overlay.Position = navScroll.Position
		end
	end

	local function clearOverlay()
		if overlay and overlay.Parent then
			for _, child in ipairs(overlay:GetChildren()) do
				child:Destroy()
			end
		end
	end

	local function mountNavIcon(parent: Instance, iconKey: any, titleText: string, zIndex: number): ImageLabel
		local resolvedKey = resolveSidebarIconKey(iconKey, titleText)
		local img: ImageLabel? = nil

		if activeIcons then
			local okIcon, resIcon = pcall(activeIcons.create, parent, resolvedKey, {
				name = "NavIcon_" .. resolvedKey,
				size = UDim2.fromOffset(15, 15),
				pos = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5),
				zIndex = zIndex,
			}, titleText)
			if okIcon and typeof(resIcon) == "Instance" and resIcon:IsA("ImageLabel") then
				img = resIcon
			end
		end

		if not img then
			local created = Instance.new("ImageLabel")
			created.Name = "NavIcon_" .. resolvedKey
			created.AnchorPoint = Vector2.new(0.5, 0.5)
			created.Position = UDim2.fromScale(0.5, 0.5)
			created.Size = UDim2.fromOffset(15, 15)
			created.BackgroundTransparency = 1
			created.BorderSizePixel = 0
			created.Image = FALLBACK_IDS[resolvedKey] or FALLBACK_IDS.sliders
			created.ImageColor3 = DEFAULT_TEXT
			created.ScaleType = Enum.ScaleType.Fit
			created.ZIndex = zIndex
			created.Parent = parent
			img = created
		end

		return img
	end

	function self.connectZigZagLines(lineCol: Color3)
		self.lastLineCol = lineCol
		self.drawToken += 1
		local token = self.drawToken
		syncOverlayBounds()
		clearOverlay()

		task.spawn(function()
			RunService.Heartbeat:Wait()
			if token ~= self.drawToken or not overlay or not overlay.Parent then
				return
			end
			syncOverlayBounds()
			clearOverlay()

			local visibleItems = {}
			for _, entry in ipairs(self.subTabRows) do
				local row = entry.row
				local nav = self.navButtons[entry.routeId]
				if row and row.Visible and nav and nav.ringOuter and nav.ringOuter.Visible then
					table.insert(visibleItems, {
						row = row,
						node = nav.ringOuter,
						order = row.LayoutOrder,
					})
				end
			end

			table.sort(visibleItems, function(a, b)
				return a.order < b.order
			end)

			if #visibleItems < 2 then
				return
			end

			local ovAbs = overlay.AbsolutePosition
			local points = {}
			for _, item in ipairs(visibleItems) do
				local n = item.node
				local cx = (n.AbsolutePosition.X - ovAbs.X) + (n.AbsoluteSize.X * 0.5)
				local cy = (n.AbsolutePosition.Y - ovAbs.Y) + (n.AbsoluteSize.Y * 0.5)
				table.insert(points, { x = cx, y = cy })
			end

			local circleRadius = 7
			local edgeGap = 2

			for i = 1, #points - 1 do
				local ax, ay = points[i].x, points[i].y
				local bx, by = points[i + 1].x, points[i + 1].y

				local dx = bx - ax
				local dy = by - ay
				local dist = math.sqrt(dx * dx + dy * dy)
				local trim = circleRadius + edgeGap
				local segLen = dist - (trim * 2)

				if segLen > 2 then
					local deg = math.deg(math.atan2(dy, dx))

					local seg = Instance.new("Frame")
					seg.Name = "Seg_" .. tostring(i)
					seg.Size = UDim2.fromOffset(segLen, 1.5)
					seg.Position = UDim2.fromOffset((ax + bx) * 0.5, (ay + by) * 0.5)
					seg.AnchorPoint = Vector2.new(0.5, 0.5)
					seg.Rotation = deg
					seg.BackgroundColor3 = (typeof(lineCol) == "Color3") and lineCol or DEFAULT_MUTED
					seg.BackgroundTransparency = 0.2
					seg.BorderSizePixel = 0
					seg.ZIndex = overlay.ZIndex + 1
					seg.Parent = overlay
				end
			end
		end)
	end

	if typeof(navScroll) == "Instance" then
		pcall(function()
			navScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				if self.lastLineCol then
					self.connectZigZagLines(self.lastLineCol)
				end
			end)
		end)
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

		local iconImg = mountNavIcon(iconHolder, iconKey, titleText, 4)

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