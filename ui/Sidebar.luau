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
		connectToken = 0,
	}

	local function clearConnectors()
		for _, old in ipairs(navScroll:GetChildren()) do
			if old:GetAttribute("ZigZagConnector") then
				old:Destroy()
			end
		end
	end

	local function getListPaddingOffset(): number
		local layout = navScroll:FindFirstChildOfClass("UIListLayout")
		return (layout and layout.Padding.Offset) or 2
	end

	function self.connectZigZagLines(lineCol: Color3)
		self.connectToken += 1
		local token = self.connectToken
		clearConnectors()

		task.spawn(function()
			RunService.Heartbeat:Wait()
			task.wait()
			if token ~= self.connectToken then
				return
			end
			clearConnectors()

			-- Lấy toàn bộ GuiObject hiển thị trong navScroll theo thứ tự LayoutOrder
			local orderedChildren = {}
			for _, child in ipairs(navScroll:GetChildren()) do
				if child:IsA("GuiObject") and child.Visible and not child:GetAttribute("ZigZagConnector") then
					table.insert(orderedChildren, child)
				end
			end

			table.sort(orderedChildren, function(a, b)
				if a.LayoutOrder ~= b.LayoutOrder then
					return a.LayoutOrder < b.LayoutOrder
				end
				return a.Name < b.Name
			end)

			local gapY = getListPaddingOffset()
			local yCursor = 0
			local rowTopMap = {}

			for idx, obj in ipairs(orderedChildren) do
				rowTopMap[obj] = yCursor
				local h = obj.AbsoluteSize.Y > 0 and obj.AbsoluteSize.Y or obj.Size.Y.Offset
				yCursor += h
				if idx < #orderedChildren then
					yCursor += gapY
				end
			end

			local subCenters = {}
			for _, entry in ipairs(self.subTabRows) do
				local row = entry.row
				local nav = self.navButtons[entry.routeId]
				if row and row.Visible and nav and nav.ringOuter and rowTopMap[row] ~= nil then
					local h = row.AbsoluteSize.Y > 0 and row.AbsoluteSize.Y or row.Size.Y.Offset
					local cy = rowTopMap[row] + (h * 0.5)
					local cx = nav.ringOuter.Position.X.Offset + (nav.ringOuter.Size.X.Offset * 0.5)
					table.insert(subCenters, {
						x = cx,
						y = cy,
						order = row.LayoutOrder,
					})
				end
			end

			table.sort(subCenters, function(a, b)
				return a.order < b.order
			end)

			if #subCenters < 2 then
				return
			end

			for i = 1, #subCenters - 1 do
				local ax, ay = subCenters[i].x, subCenters[i].y
				local bx, by = subCenters[i + 1].x, subCenters[i + 1].y

				local dx = bx - ax
				local dy = by - ay
				local dist = math.sqrt(dx * dx + dy * dy)
				if dist > 2 then
					local deg = math.deg(math.atan2(dy, dx))

					local seg = Instance.new("Frame")
					seg:SetAttribute("ZigZagConnector", true)
					seg.Name = "ZigZagLine_" .. tostring(i)
					seg.Size = UDim2.fromOffset(dist, 1.5)
					seg.Position = UDim2.fromOffset((ax + bx) * 0.5, (ay + by) * 0.5)
					seg.AnchorPoint = Vector2.new(0.5, 0.5)
					seg.Rotation = deg
					seg.BackgroundColor3 = lineCol
					seg.BackgroundTransparency = 0.25
					seg.BorderSizePixel = 0
					seg.ZIndex = 2
					seg.Parent = navScroll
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