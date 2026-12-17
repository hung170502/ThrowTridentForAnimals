-- DivineHub/ui/Sidebar.luau
local RunService = game:GetService("RunService")

local Sidebar = {}

function Sidebar.new(navScroll, contentScroll)
	local self = {
		activeRoute = "Train",
		routePages = {},
		navButtons = {},
		subTabRows = {},
		zigZagNodes = {},
		lastLineCol = nil,
		drawToken = 0,
	}

	local overlay = Instance.new("Frame")
	overlay.Name = "ZigZagOverlay"
	overlay.Size = UDim2.new(1, 0, 0, 600)
	overlay.Position = UDim2.fromOffset(0, 0)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 2
	overlay.Parent = navScroll

	local function clearOverlay()
		for _, child in ipairs(overlay:GetChildren()) do
			child:Destroy()
		end
	end

	local function getPaddingOffset(): number
		local list = navScroll:FindFirstChildOfClass("UIListLayout")
		return (list and list.Padding.Offset) or 2
	end

	function self.connectZigZagLines(lineCol: Color3)
		self.lastLineCol = lineCol
		self.drawToken += 1
		local token = self.drawToken
		clearOverlay()

		task.spawn(function()
			RunService.Heartbeat:Wait()
			if token ~= self.drawToken then
				return
			end
			clearOverlay()

			local orderedVisible = {}
			for _, child in ipairs(navScroll:GetChildren()) do
				if child ~= overlay and child:IsA("GuiObject") and child.Visible then
					table.insert(orderedVisible, child)
				end
			end

			table.sort(orderedVisible, function(a, b)
				if a.LayoutOrder ~= b.LayoutOrder then
					return a.LayoutOrder < b.LayoutOrder
				end
				return a.Name < b.Name
			end)

			local gapY = getPaddingOffset()
			local currentTop = 0
			local topByObj = {}

			for i, obj in ipairs(orderedVisible) do
				topByObj[obj] = currentTop
				local h = obj.Size.Y.Offset
				if h <= 0 then
					h = 28
				end
				currentTop += h
				if i < #orderedVisible then
					currentTop += gapY
				end
			end

			overlay.Size = UDim2.new(1, 0, 0, math.max(currentTop + 20, 200))

			local points = {}
			for _, entry in ipairs(self.subTabRows) do
				local row = entry.row
				local nav = self.navButtons[entry.routeId]
				if row and row.Visible and nav and nav.ringOuter and topByObj[row] ~= nil then
					local rowH = row.Size.Y.Offset > 0 and row.Size.Y.Offset or 28
					local cy = topByObj[row] + (rowH * 0.5)
					local cx = nav.ringOuter.Position.X.Offset + (nav.ringOuter.Size.X.Offset * 0.5)
					table.insert(points, {
						x = cx,
						y = cy,
						order = row.LayoutOrder,
					})
				end
			end

			table.sort(points, function(a, b)
				return a.order < b.order
			end)

			if #points < 2 then
				return
			end

			for i = 1, #points - 1 do
				local ax, ay = points[i].x, points[i].y
				local bx, by = points[i + 1].x, points[i + 1].y

				local dx = bx - ax
				local dy = by - ay
				local dist = math.sqrt(dx * dx + dy * dy)
				if dist > 2 then
					local deg = math.deg(math.atan2(dy, dx))

					local seg = Instance.new("Frame")
					seg.Name = "Seg_" .. tostring(i)
					seg.Size = UDim2.fromOffset(dist, 1.5)
					seg.Position = UDim2.fromOffset((ax + bx) * 0.5, (ay + by) * 0.5)
					seg.AnchorPoint = Vector2.new(0.5, 0.5)
					seg.Rotation = deg
					seg.BackgroundColor3 = lineCol
					seg.BackgroundTransparency = 0.2
					seg.BorderSizePixel = 0
					seg.ZIndex = 2
					seg.Parent = overlay
				end
			end
		end)
	end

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

	function self.createMainNavItem(routeId: string, titleText: string, iconGlyph: string, order: number, hasChildren: boolean?)
		local btn = Instance.new("TextButton")
		btn.LayoutOrder = order
		btn.Size = UDim2.new(1, -16, 0, 34)
		btn.Position = UDim2.fromOffset(8, 0)
		btn.Text = ""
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
		icon.TextSize = 12
		icon.Text = iconGlyph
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
		arrow.Text = hasChildren and "v" or ""
		arrow.ZIndex = 4
		arrow.Parent = btn

		self.navButtons[routeId] = {
			button = btn,
			bar = bar,
			icon = icon,
			label = lbl,
			arrow = arrow,
			title = string.upper(titleText),
		}

		return btn
	end

	function self.createSubNavItem(routeId: string, labelText: string, parentGroup: string, order: number, xOffset: number)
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
		hitBtn.ZIndex = 5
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
		centerDot.ZIndex = 4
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
			title = string.upper(labelText),
		}
		table.insert(self.zigZagNodes, ringOuter)
		table.insert(self.subTabRows, { row = row, parentGroup = parentGroup, routeId = routeId })

		return hitBtn
	end

	return self
end

return Sidebar