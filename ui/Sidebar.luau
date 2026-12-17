-- DivineHub/ui/Sidebar.luau
local RunService = game:GetService("RunService")

local Sidebar = {}

function Sidebar.new(navScroll, contentScroll)
	local self = {
		activeRoute = "Server",
		routePages = {},
		navButtons = {},
		subTabRows = {},
		zigZagNodes = {},
		lastLineCol = nil,
		drawToken = 0,
	}

	local parentContainer = navScroll.Parent or navScroll
	local overlay = Instance.new("Frame")
	overlay.Name = "ZigZagOverlay"
	overlay.Size = navScroll.Size
	overlay.Position = navScroll.Position
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.ClipsDescendants = false
	overlay.ZIndex = navScroll.ZIndex + 3
	overlay.Parent = parentContainer

	local function syncOverlayBounds()
		overlay.Size = navScroll.Size
		overlay.Position = navScroll.Position
	end

	local function clearOverlay()
		for _, child in ipairs(overlay:GetChildren()) do
			child:Destroy()
		end
	end

	local GLYPH_MAP = {
		home = "⌂",
		egg = "◈",
		farm = "❖",
		event = "✦",
		player = "◉",
		system = "⚙",
	}

	function self.connectZigZagLines(lineCol: Color3)
		self.lastLineCol = lineCol
		self.drawToken += 1
		local token = self.drawToken
		syncOverlayBounds()
		clearOverlay()

		task.spawn(function()
			RunService.Heartbeat:Wait()
			if token ~= self.drawToken then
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
					seg.BackgroundColor3 = lineCol
					seg.BackgroundTransparency = 0.2
					seg.BorderSizePixel = 0
					seg.ZIndex = overlay.ZIndex + 1
					seg.Parent = overlay
				end
			end
		end)
	end

	navScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if self.lastLineCol then
			self.connectZigZagLines(self.lastLineCol)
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

	function self.createMainNavItem(routeId: string, titleText: string, iconGlyph: string, order: number, hasChildren: any)
		local showArrow = (hasChildren == true or hasChildren == "v" or hasChildren == "▾")
		local displayGlyph = GLYPH_MAP[string.lower(tostring(iconGlyph))] or iconGlyph

		local btn = Instance.new("TextButton")
		btn.LayoutOrder = order
		btn.Size = UDim2.new(1, -16, 0, 34)
		btn.Position = UDim2.fromOffset(8, 0)
		btn.Text = ""
		btn.BackgroundTransparency = 1
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.ZIndex = 3
		btn.Parent = navScroll
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(3, 16)
		bar.Position = UDim2.new(0, 6, 0.5, -8)
		bar.BorderSizePixel = 0
		bar.Visible = false
		bar.ZIndex = 4
		bar.Parent = btn
		Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

		local icon = Instance.new("TextLabel")
		icon.Size = UDim2.fromOffset(18, 18)
		icon.Position = UDim2.new(0, 14, 0.5, -9)
		icon.BackgroundTransparency = 1
		icon.Font = Enum.Font.GothamBold
		icon.TextSize = 13
		icon.Text = displayGlyph
		icon.ZIndex = 4
		icon.Parent = btn

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -56, 1, 0)
		lbl.Position = UDim2.fromOffset(38, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12.5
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
		arrow.Text = showArrow and "v" or ""
		arrow.ZIndex = 4
		arrow.Parent = btn

		self.navButtons[routeId] = {
			button = btn,
			bar = bar,
			icon = icon,
			label = lbl,
			arrow = arrow,
			title = string.upper(titleText),
			setIconColor = function(col: Color3)
				icon.TextColor3 = col
			end,
		}

		return btn
	end

	function self.createSubNavItem(routeId: string, labelText: string, parentGroup: string, order: number, xOffset: number, _extraOffset: number?)
		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 28)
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
		ringOuter.BorderSizePixel = 0
		ringOuter.ZIndex = 4
		ringOuter.Parent = row
		Instance.new("UICorner", ringOuter).CornerRadius = UDim.new(1, 0)

		local ringStroke = Instance.new("UIStroke")
		ringStroke.Thickness = 1.4
		ringStroke.Parent = ringOuter

		local centerDot = Instance.new("Frame")
		centerDot.Size = UDim2.fromOffset(4, 4)
		centerDot.Position = UDim2.fromScale(0.5, 0.5)
		centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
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