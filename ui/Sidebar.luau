-- DivineHub/ui/Sidebar.luau
local RunService = game:GetService("RunService")

local Sidebar = {}

local function createVectorIcon(iconName: string, parent: Instance)
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(18, 18)
	box.Position = UDim2.new(0, 13, 0.5, -9)
	box.BackgroundTransparency = 1
	box.ZIndex = 4
	box.Parent = parent

	local fills = {}
	local strokes = {}

	local function addFill(w: number, h: number, x: number, y: number, rot: number?, corner: UDim?, anchorCenter: boolean?)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(w, h)
		f.Position = UDim2.fromOffset(x, y)
		if anchorCenter then
			f.AnchorPoint = Vector2.new(0.5, 0.5)
		end
		if rot then
			f.Rotation = rot
		end
		f.BorderSizePixel = 0
		f.ZIndex = 4
		f.Parent = box
		if corner then
			Instance.new("UICorner", f).CornerRadius = corner
		end
		table.insert(fills, f)
		return f
	end

	local function addStrokeFrame(w: number, h: number, x: number, y: number, thickness: number, corner: UDim?, rot: number?, anchorCenter: boolean?, targetParent: Instance?)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(w, h)
		f.Position = UDim2.fromOffset(x, y)
		if anchorCenter then
			f.AnchorPoint = Vector2.new(0.5, 0.5)
		end
		if rot then
			f.Rotation = rot
		end
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.ZIndex = 4
		f.Parent = targetParent or box
		if corner then
			Instance.new("UICorner", f).CornerRadius = corner
		end
		local s = Instance.new("UIStroke")
		s.Thickness = thickness
		s.Parent = f
		table.insert(strokes, s)
		return f
	end

	if iconName == "home" then
		-- Roof + walls + floor + door + tiny top-right sparkle
		addFill(7, 1.4, 6.2, 5.8, -38, UDim.new(1, 0), true)
		addFill(7, 1.4, 11.2, 5.8, 38, UDim.new(1, 0), true)
		addFill(1.4, 6.5, 4.0, 7.8, nil, UDim.new(1, 0), false)
		addFill(1.4, 6.5, 12.0, 7.8, nil, UDim.new(1, 0), false)
		addFill(9.4, 1.4, 4.0, 13.5, nil, UDim.new(1, 0), false)
		addStrokeFrame(3.2, 4.2, 7.1, 10.2, 1.2, UDim.new(0, 1), nil, false)
		addFill(4, 1.2, 13.0, 4.2, nil, UDim.new(1, 0), false)
		addFill(1.2, 4, 14.4, 2.8, nil, UDim.new(1, 0), false)
	elseif iconName == "egg" then
		addStrokeFrame(10, 12.5, 4, 2.8, 1.4, UDim.new(0.5, 0), nil, false)
	elseif iconName == "farm" then
		addFill(1.4, 7.5, 8.3, 6.8, nil, UDim.new(1, 0), false)
		addFill(9, 1.3, 4.5, 14, nil, UDim.new(1, 0), false)
		addStrokeFrame(5.5, 3.2, 3.0, 6.2, 1.25, UDim.new(1, 0), 28, false)
		addStrokeFrame(5.5, 3.2, 9.5, 5.4, 1.25, UDim.new(1, 0), -28, false)
	elseif iconName == "event" then
		addFill(1.5, 12, 9, 9, nil, UDim.new(1, 0), true)
		addFill(12, 1.5, 9, 9, nil, UDim.new(1, 0), true)
		addStrokeFrame(5.2, 5.2, 9, 9, 1.3, UDim.new(0, 1), 45, true)
	elseif iconName == "player" then
		addStrokeFrame(5.5, 5.5, 6.2, 2.5, 1.35, UDim.new(1, 0), nil, false)
		local clip = Instance.new("Frame")
		clip.Size = UDim2.fromOffset(12, 5.5)
		clip.Position = UDim2.fromOffset(3, 10)
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.ZIndex = 4
		clip.Parent = box
		addStrokeFrame(10, 10, 1, 0.5, 1.35, UDim.new(1, 0), nil, false, clip)
	elseif iconName == "system" then
		addStrokeFrame(9.5, 9.5, 9, 9, 1.35, UDim.new(1, 0), nil, true)
		addStrokeFrame(3.8, 3.8, 9, 9, 1.25, UDim.new(1, 0), nil, true)
		for i = 0, 7 do
			local ang = math.rad(i * 45)
			local tx = 9 + math.cos(ang) * 5.7
			local ty = 9 + math.sin(ang) * 5.7
			addFill(2.0, 2.2, tx, ty, i * 45, UDim.new(0, 1), true)
		end
	else
		addStrokeFrame(8, 8, 9, 9, 1.4, UDim.new(1, 0), nil, true)
	end

	local function setColor(col: Color3)
		for _, f in ipairs(fills) do
			f.BackgroundColor3 = col
		end
		for _, s in ipairs(strokes) do
			s.Color = col
		end
	end

	return {
		container = box,
		setColor = setColor,
	}
end

function Sidebar.new(navScroll, contentScroll)
	local self = {
		activeRoute = "Server",
		routePages = {},
		navButtons = {},
		subTabRows = {},
		zigZagNodes = {},
		connectToken = 0,
		lastLineColor = nil,
	}

	local zigZagFolder = navScroll:FindFirstChild("ZigZagConnectors")
	if not zigZagFolder then
		zigZagFolder = Instance.new("Folder")
		zigZagFolder.Name = "ZigZagConnectors"
		zigZagFolder.Parent = navScroll
	end

	local function clearConnectors()
		for _, old in ipairs(zigZagFolder:GetChildren()) do
			old:Destroy()
		end
	end

	function self.connectZigZagLines(lineCol: Color3)
		self.lastLineColor = lineCol
		self.connectToken += 1
		local token = self.connectToken
		clearConnectors()

		task.spawn(function()
			RunService.Heartbeat:Wait()
			if token ~= self.connectToken then
				return
			end
			clearConnectors()

			local visibleItems = {}
			for _, entry in ipairs(self.subTabRows) do
				local row = entry.row
				local nav = self.navButtons[entry.routeId]
				if row and row.Visible and nav and nav.ringOuter and nav.ringOuter.Visible then
					table.insert(visibleItems, {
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

			local navAbsPos = navScroll.AbsolutePosition
			local canvasOffsetY = navScroll.CanvasPosition.Y
			local baseWidth = (navScroll.Parent and navScroll.Parent:IsA("GuiObject")) and navScroll.Parent.Size.X.Offset or 200
			if baseWidth <= 0 then
				baseWidth = 200
			end
			local scale = (navScroll.AbsoluteSize.X > 0) and (navScroll.AbsoluteSize.X / baseWidth) or 1
			if scale <= 0.01 then
				scale = 1
			end

			local centers = {}
			for _, item in ipairs(visibleItems) do
				local n = item.node
				local cx = ((n.AbsolutePosition.X - navAbsPos.X) + (n.AbsoluteSize.X * 0.5)) / scale
				local cy = ((n.AbsolutePosition.Y - navAbsPos.Y) + (n.AbsoluteSize.Y * 0.5)) / scale + canvasOffsetY
				table.insert(centers, { x = cx, y = cy })
			end

			for i = 1, #centers - 1 do
				local ax, ay = centers[i].x, centers[i].y
				local bx, by = centers[i + 1].x, centers[i + 1].y

				local dx = bx - ax
				local dy = by - ay
				local dist = math.sqrt(dx * dx + dy * dy)
				if dist > 2 then
					local deg = math.deg(math.atan2(dy, dx))

					local seg = Instance.new("Frame")
					seg:SetAttribute("ZigZagConnector", true)
					seg.Name = "ZigZagLine_" .. tostring(i)
					seg.Size = UDim2.fromOffset(dist, 1.3)
					seg.Position = UDim2.fromOffset((ax + bx) * 0.5, (ay + by) * 0.5)
					seg.AnchorPoint = Vector2.new(0.5, 0.5)
					seg.Rotation = deg
					seg.BackgroundColor3 = lineCol
					seg.BackgroundTransparency = 0.2
					seg.BorderSizePixel = 0
					seg.ZIndex = 2
					seg.Parent = zigZagFolder
				end
			end
		end)
	end

	navScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if self.lastLineColor then
			self.connectZigZagLines(self.lastLineColor)
		end
	end)

	function self.createRoutePage(routeId: string)
		local holder = Instance.new("Frame")
		holder.Name = routeId .. "Page"
		holder.Size = UDim2.new(1, 0, 0, 0)
		holder.AutomaticSize = Enum.AutomaticSize.Y
		holder.BackgroundTransparency = 1
		holder.Visible = false
		holder.Parent = contentScroll

		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 14)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = holder

		self.routePages[routeId] = holder
		return holder
	end

	function self.createMainNavItem(routeId: string, titleText: string, iconName: string, order: number, rightGlyph: string?)
		local btn = Instance.new("TextButton")
		btn.LayoutOrder = order
		btn.Size = UDim2.new(1, 0, 0, 34)
		btn.Text = ""
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.ZIndex = 3
		btn.Parent = navScroll
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)

		-- Active vertical pill flush on left edge of button
		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(3, 16)
		bar.Position = UDim2.new(0, 0, 0.5, -8)
		bar.BorderSizePixel = 0
		bar.Visible = false
		bar.ZIndex = 5
		bar.Parent = btn
		Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

		local iconCtrl = createVectorIcon(iconName, btn)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -58, 1, 0)
		lbl.Position = UDim2.fromOffset(40, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = titleText
		lbl.ZIndex = 4
		lbl.Parent = btn

		local arrow = Instance.new("TextLabel")
		arrow.Size = UDim2.fromOffset(14, 14)
		arrow.Position = UDim2.new(1, -20, 0.5, -7)
		arrow.BackgroundTransparency = 1
		arrow.Font = Enum.Font.GothamBold
		arrow.TextSize = 11
		arrow.Text = rightGlyph or ""
		arrow.ZIndex = 4
		arrow.Parent = btn

		self.navButtons[routeId] = {
			button = btn,
			bar = bar,
			iconContainer = iconCtrl.container,
			setIconColor = iconCtrl.setColor,
			label = lbl,
			arrow = arrow,
			title = string.upper(titleText),
		}

		return btn
	end

	function self.createSubNavItem(routeId: string, labelText: string, parentGroup: string, order: number, xOffset: number, labelX: number?)
		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 26)
		row.BackgroundTransparency = 1
		row.ZIndex = 3
		row.Parent = navScroll

		local hitBtn = Instance.new("TextButton")
		hitBtn.Size = UDim2.fromScale(1, 1)
		hitBtn.BackgroundTransparency = 1
		hitBtn.Text = ""
		hitBtn.ZIndex = 6
		hitBtn.Parent = row

		local ringOuter = Instance.new("Frame")
		ringOuter.Size = UDim2.fromOffset(12, 12)
		ringOuter.Position = UDim2.new(0, xOffset, 0.5, -6)
		ringOuter.BackgroundTransparency = 0
		ringOuter.BorderSizePixel = 0
		ringOuter.ZIndex = 4
		ringOuter.Parent = row
		Instance.new("UICorner", ringOuter).CornerRadius = UDim.new(1, 0)

		local ringStroke = Instance.new("UIStroke")
		ringStroke.Thickness = 1.3
		ringStroke.Parent = ringOuter

		local centerDot = Instance.new("Frame")
		centerDot.Size = UDim2.fromOffset(4, 4)
		centerDot.Position = UDim2.fromScale(0.5, 0.5)
		centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
		centerDot.BorderSizePixel = 0
		centerDot.ZIndex = 5
		centerDot.Parent = ringOuter
		Instance.new("UICorner", centerDot).CornerRadius = UDim.new(1, 0)

		local textX = labelX or 48
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -(textX + 6), 1, 0)
		lbl.Position = UDim2.fromOffset(textX, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12.5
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

	return self
end

return Sidebar
