-- DivineHub/ui/Sidebar.luau
local Sidebar = {}

function Sidebar.new(navScroll, contentScroll)
	local self = {
		activeRoute = "Train",
		routePages = {},
		navButtons = {},
		subTabRows = {},
		zigZagNodes = {},
	}

	function self.connectZigZagLines(lineCol: Color3)
		for _, old in ipairs(navScroll:GetChildren()) do
			if old:GetAttribute("ZigZagConnector") then
				old:Destroy()
			end
		end
		task.defer(function()
			local visibleNodes = {}
			for _, node in ipairs(self.zigZagNodes) do
				local row = node.Parent
				if row and row:IsA("GuiObject") and row.Visible then
					table.insert(visibleNodes, node)
				end
			end
			for i = 1, #visibleNodes - 1 do
				local a = visibleNodes[i]
				local b = visibleNodes[i + 1]
				local ax = (a.AbsolutePosition.X - navScroll.AbsolutePosition.X) + (a.AbsoluteSize.X * 0.5)
				local ay = (a.AbsolutePosition.Y - navScroll.AbsolutePosition.Y) + (a.AbsoluteSize.Y * 0.5)
				local bx = (b.AbsolutePosition.X - navScroll.AbsolutePosition.X) + (b.AbsoluteSize.X * 0.5)
				local by = (b.AbsolutePosition.Y - navScroll.AbsolutePosition.Y) + (b.AbsoluteSize.Y * 0.5)

				local dx = bx - ax
				local dy = by - ay
				local dist = math.sqrt(dx * dx + dy * dy)
				local deg = math.deg(math.atan2(dy, dx))

				local seg = Instance.new("Frame")
				seg:SetAttribute("ZigZagConnector", true)
				seg.Size = UDim2.fromOffset(dist, 1.5)
				seg.Position = UDim2.fromOffset((ax + bx) * 0.5, (ay + by) * 0.5)
				seg.AnchorPoint = Vector2.new(0.5, 0.5)
				seg.Rotation = deg
				seg.BackgroundColor3 = lineCol
				seg.BorderSizePixel = 0
				seg.ZIndex = 2
				seg.Parent = navScroll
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
		btn.Size = UDim2.new(1, 0, 0, 36)
		btn.Text = ""
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.ZIndex = 3
		btn.Parent = navScroll
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)

		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(3, 16)
		bar.Position = UDim2.new(0, 6, 0.5, -8)
		bar.BorderSizePixel = 0
		bar.Visible = false
		bar.ZIndex = 4
		bar.Parent = btn
		Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

		local icon = Instance.new("TextLabel")
		icon.Size = UDim2.fromOffset(20, 20)
		icon.Position = UDim2.new(0, 15, 0.5, -10)
		icon.BackgroundTransparency = 1
		icon.Font = Enum.Font.GothamBold
		icon.TextSize = 13
		icon.Text = iconGlyph
		icon.ZIndex = 4
		icon.Parent = btn

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -60, 1, 0)
		lbl.Position = UDim2.fromOffset(40, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = titleText
		lbl.ZIndex = 4
		lbl.Parent = btn

		local arrow = Instance.new("TextLabel")
		arrow.Size = UDim2.fromOffset(16, 16)
		arrow.Position = UDim2.new(1, -22, 0.5, -8)
		arrow.BackgroundTransparency = 1
		arrow.Font = Enum.Font.GothamBold
		arrow.TextSize = 11
		arrow.Text = hasChildren and "▾" or ""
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
		row.Size = UDim2.new(1, 0, 0, 30)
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
		ringOuter.Size = UDim2.fromOffset(14, 14)
		ringOuter.Position = UDim2.new(0, xOffset, 0.5, -7)
		ringOuter.BorderSizePixel = 0
		ringOuter.ZIndex = 4
		ringOuter.Parent = row
		Instance.new("UICorner", ringOuter).CornerRadius = UDim.new(1, 0)

		local ringStroke = Instance.new("UIStroke")
		ringStroke.Thickness = 1.4
		ringStroke.Parent = ringOuter

		local centerDot = Instance.new("Frame")
		centerDot.Size = UDim2.fromOffset(5, 5)
		centerDot.Position = UDim2.fromScale(0.5, 0.5)
		centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
		centerDot.BorderSizePixel = 0
		centerDot.ZIndex = 4
		centerDot.Parent = ringOuter
		Instance.new("UICorner", centerDot).CornerRadius = UDim.new(1, 0)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -(xOffset + 24), 1, 0)
		lbl.Position = UDim2.fromOffset(xOffset + 22, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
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
			title = string.upper(labelText),
		}
		table.insert(self.zigZagNodes, ringOuter)
		table.insert(self.subTabRows, { row = row, parentGroup = parentGroup, routeId = routeId })

		return hitBtn
	end

	return self
end

return Sidebar
