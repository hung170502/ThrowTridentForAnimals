--!strict
local RunService = game:GetService("RunService")

local SidebarZigZag = {}

function SidebarZigZag.new(navScroll: Instance?, getSubTabRows: () -> { any }, getNavButtons: () -> { [string]: any }, defaultMuted: Color3)
	local overlay = Instance.new("Frame")
	overlay.Name = "ZigZagOverlay"
	overlay.Size = (typeof(navScroll) == "Instance" and navScroll.Size) or UDim2.fromScale(1, 1)
	overlay.Position = (typeof(navScroll) == "Instance" and navScroll.Position) or UDim2.fromOffset(0, 0)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.ClipsDescendants = false
	overlay.ZIndex = ((typeof(navScroll) == "Instance" and navScroll.ZIndex) or 2) + 3
	if typeof(navScroll) == "Instance" and navScroll.Parent then
		overlay.Parent = navScroll.Parent
	end

	local lastLineCol: Color3? = nil
	local drawToken = 0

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

	local function connect(lineCol: Color3)
		lastLineCol = lineCol
		drawToken += 1
		local token = drawToken
		syncOverlayBounds()
		clearOverlay()

		task.spawn(function()
			RunService.Heartbeat:Wait()
			if token ~= drawToken or not overlay or not overlay.Parent then
				return
			end
			syncOverlayBounds()
			clearOverlay()

			local navButtons = getNavButtons()
			local subTabRows = getSubTabRows()
			local visibleItems = {}

			for _, entry in ipairs(subTabRows) do
				local row = entry.row
				local nav = navButtons[entry.routeId]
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
					seg.BackgroundColor3 = (typeof(lineCol) == "Color3") and lineCol or defaultMuted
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
				if lastLineCol then
					connect(lastLineCol)
				end
			end)
		end)
	end

	return {
		connect = connect,
		getLastLineCol = function()
			return lastLineCol
		end,
	}
end

return SidebarZigZag