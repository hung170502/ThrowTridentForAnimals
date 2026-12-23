--!strict
local SubGroupIcons = {}

function SubGroupIcons.build(parent: Instance, iconKind: string?): GuiObject?
	if iconKind ~= "sliders" and iconKind ~= "palette" then
		return nil
	end

	local baseZ = (parent:IsA("GuiObject") and parent.ZIndex or 1) + 15

	local badge = Instance.new("Frame")
	badge.Name = "SubGroupIconBadge_" .. tostring(iconKind)
	badge.Size = UDim2.fromOffset(24, 24)
	badge.Position = UDim2.fromOffset(-2, -2)
	badge.BackgroundColor3 = Color3.fromRGB(44, 47, 84)
	badge.BackgroundTransparency = 0.2
	badge.BorderSizePixel = 0
	badge.ZIndex = baseZ
	badge.Parent = parent
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 7)

	local badgeStroke = Instance.new("UIStroke")
	badgeStroke.Thickness = 1
	badgeStroke.Color = Color3.fromRGB(104, 113, 176)
	badgeStroke.Transparency = 0.45
	badgeStroke.Parent = badge

	local canvas = Instance.new("Frame")
	canvas.Name = "GlyphCanvas"
	canvas.Size = UDim2.fromOffset(18, 18)
	canvas.Position = UDim2.fromOffset(3, 3)
	canvas.BackgroundTransparency = 1
	canvas.BorderSizePixel = 0
	canvas.ZIndex = baseZ + 1
	canvas.Parent = badge

	local axisCol = Color3.fromRGB(168, 177, 232)
	local pipCol = Color3.fromRGB(224, 229, 255)

	if iconKind == "sliders" then
		local function px(v24: number): number
			return math.round(v24 * 18 / 24)
		end

		local slidersSpec = {
			{ x24 = 5, barY24 = 14 },
			{ x24 = 12, barY24 = 8 },
			{ x24 = 19, barY24 = 16 },
		}

		for _, item in ipairs(slidersSpec) do
			local cx = px(item.x24)
			local by = px(item.barY24)
			local topStart = px(3)
			local botEnd = px(21)

			local topH = math.max(0, (by - 1) - topStart)
			if topH > 0 then
				local topSeg = Instance.new("Frame")
				topSeg.Name = "SliderTop"
				topSeg.Size = UDim2.fromOffset(2, topH)
				topSeg.Position = UDim2.fromOffset(cx, topStart)
				topSeg.BackgroundColor3 = axisCol
				topSeg.BackgroundTransparency = 0.08
				topSeg.BorderSizePixel = 0
				topSeg.ZIndex = baseZ + 1
				topSeg.Parent = canvas
				Instance.new("UICorner", topSeg).CornerRadius = UDim.new(1, 0)
			end

			local botStart = by + 2
			local botH = math.max(0, botEnd - botStart)
			if botH > 0 then
				local botSeg = Instance.new("Frame")
				botSeg.Name = "SliderBottom"
				botSeg.Size = UDim2.fromOffset(2, botH)
				botSeg.Position = UDim2.fromOffset(cx, botStart)
				botSeg.BackgroundColor3 = axisCol
				botSeg.BackgroundTransparency = 0.08
				botSeg.BorderSizePixel = 0
				botSeg.ZIndex = baseZ + 1
				botSeg.Parent = canvas
				Instance.new("UICorner", botSeg).CornerRadius = UDim.new(1, 0)
			end

			local bar = Instance.new("Frame")
			bar.Name = "SliderBar"
			bar.Size = UDim2.fromOffset(6, 2)
			bar.Position = UDim2.fromOffset(cx - 2, by)
			bar.BackgroundColor3 = pipCol
			bar.BorderSizePixel = 0
			bar.ZIndex = baseZ + 2
			bar.Parent = canvas
			Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
		end
	elseif iconKind == "palette" then
		local ringHolder = Instance.new("Frame")
		ringHolder.Name = "PaletteRingHolder"
		ringHolder.Size = UDim2.fromOffset(14, 14)
		ringHolder.Position = UDim2.fromOffset(2, 2)
		ringHolder.BackgroundTransparency = 1
		ringHolder.BorderSizePixel = 0
		ringHolder.ZIndex = baseZ + 1
		ringHolder.Parent = canvas
		Instance.new("UICorner", ringHolder).CornerRadius = UDim.new(1, 0)

		local ringStroke = Instance.new("UIStroke")
		ringStroke.Thickness = 1.4
		ringStroke.Color = pipCol
		ringStroke.Transparency = 0.08
		ringStroke.Parent = ringHolder

		local dots = {
			{ 4, 4, pipCol },
			{ 9, 4, axisCol },
			{ 4, 9, axisCol },
		}
		for _, pt in ipairs(dots) do
			local pip = Instance.new("Frame")
			pip.Name = "PaletteDot"
			pip.Size = UDim2.fromOffset(2, 2)
			pip.Position = UDim2.fromOffset(pt[1], pt[2])
			pip.BackgroundColor3 = pt[3]
			pip.BorderSizePixel = 0
			pip.ZIndex = baseZ + 2
			pip.Parent = ringHolder
			Instance.new("UICorner", pip).CornerRadius = UDim.new(1, 0)
		end
	end

	return badge
end

return SubGroupIcons