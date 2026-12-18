-- DivineHub/ui/Components.luau
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Components = {}

local FALLBACK_ACCENT = Color3.fromRGB(115, 125, 245)
local FALLBACK_MUTED = Color3.fromRGB(38, 42, 62)

function Components.new(getActivePalette)
	warn("[DivineHub] Components loaded 8a5083d")
	local self = {
		searchableEntries = {},
		headerTags = {},
		headerTitles = {},
		cardBundles = {},
		toggleRegistry = {},
		sliderRegistry = {},
		keybindRegistry = {},
	}

	local function safePalette()
		local pal = (type(getActivePalette) == "function") and getActivePalette() or nil
		if type(pal) ~= "table" then
			return { Accent = FALLBACK_ACCENT, BgControl = FALLBACK_MUTED }
		end
		return {
			Accent = (typeof(pal.Accent) == "Color3") and pal.Accent or FALLBACK_ACCENT,
			BgControl = (typeof(pal.BgControl) == "Color3") and pal.BgControl or FALLBACK_MUTED,
		}
	end

	function self.createSectionHeader(parent: Instance, indexTag: string, titleText: string, order: number)
		local hdr = Instance.new("Frame")
		hdr.LayoutOrder = order
		hdr.Size = UDim2.new(1, 0, 0, 22)
		hdr.BackgroundTransparency = 1
		hdr.Parent = parent

		local tagLbl = Instance.new("TextLabel")
		tagLbl.Size = UDim2.fromOffset(22, 22)
		tagLbl.BackgroundTransparency = 1
		tagLbl.Font = Enum.Font.GothamBold
		tagLbl.TextSize = 11
		tagLbl.TextXAlignment = Enum.TextXAlignment.Left
		tagLbl.Text = indexTag
		tagLbl.Parent = hdr

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -24, 1, 0)
		titleLbl.Position = UDim2.fromOffset(22, 0)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 11.5
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.Text = string.upper(titleText)
		titleLbl.Parent = hdr

		table.insert(self.headerTags, tagLbl)
		table.insert(self.headerTitles, titleLbl)
		return hdr, tagLbl, titleLbl
	end

	local function buildSubGroupIcon(parent: Instance, iconKind: string?): GuiObject?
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

	function self.createSubGroupCard(parent: Instance, subTitle: string, order: number, routeId: string, iconKind: string?)
		local card = Instance.new("Frame")
		card.LayoutOrder = order
		card.Size = UDim2.new(1, 0, 0, 0)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.BorderSizePixel = 0
		card.Parent = parent
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1
		stroke.Parent = card

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 10)
		pad.PaddingBottom = UDim.new(0, 10)
		pad.PaddingLeft = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 14)
		pad.Parent = card

		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 10)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = card

		local topRow = Instance.new("Frame")
		topRow.LayoutOrder = 0
		topRow.Size = UDim2.new(1, 0, 0, 20)
		topRow.BackgroundTransparency = 1
		topRow.Parent = card

		local customIcon = buildSubGroupIcon(topRow, iconKind)

		local grip = Instance.new("TextLabel")
		grip.Size = UDim2.fromOffset(18, 20)
		grip.BackgroundTransparency = 1
		grip.Font = Enum.Font.GothamBold
		grip.TextSize = 11
		grip.Text = "⋮⋮"
		grip.Visible = (customIcon == nil)
		grip.Parent = topRow

		local lbl = Instance.new("TextLabel")
		lbl.Size = customIcon and UDim2.new(1, -52, 1, 0) or UDim2.new(1, -24, 1, 0)
		lbl.Position = customIcon and UDim2.fromOffset(28, 0) or UDim2.fromOffset(20, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 11.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = string.upper(subTitle)
		lbl.Parent = topRow

		local divider = Instance.new("Frame")
		divider.LayoutOrder = 1
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.BorderSizePixel = 0
		divider.Parent = card

		table.insert(self.cardBundles, { card = card, stroke = stroke, grip = grip, lbl = lbl, div = divider, icon = customIcon })
		table.insert(self.searchableEntries, {
			widget = card,
			keyword = string.lower(subTitle),
			routeId = routeId,
		})

		return card, stroke, grip, lbl, divider
	end

	function self.createRowToggle(parent: Instance, labelText: string, initial: boolean, order: number, routeId: string, onToggle: (boolean) -> ())
		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -64, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = labelText
		lbl.Parent = row

		local switch = Instance.new("TextButton")
		switch.Size = UDim2.fromOffset(44, 24)
		switch.Position = UDim2.new(1, -44, 0.5, -12)
		switch.Text = ""
		switch.BorderSizePixel = 0
		switch.Parent = row
		Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(18, 18)
		knob.Position = initial and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
		knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		knob.BorderSizePixel = 0
		knob.Parent = switch
		Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

		local active = initial
		local function paintSwitch(accentCol: Color3?, mutedCol: Color3?)
			local onCol = (typeof(accentCol) == "Color3") and accentCol or FALLBACK_ACCENT
			local offCol = (typeof(mutedCol) == "Color3") and mutedCol or FALLBACK_MUTED
			switch.BackgroundColor3 = active and onCol or offCol
			TweenService:Create(knob, TweenInfo.new(0.14), {
				Position = active and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
			}):Play()
		end

		switch.MouseButton1Click:Connect(function()
			active = not active
			local pal = safePalette()
			paintSwitch(pal.Accent, pal.BgControl)
			onToggle(active)
		end)

		table.insert(self.toggleRegistry, {
			label = lbl,
			paint = paintSwitch,
			isActive = function()
				return active
			end,
		})
		table.insert(self.searchableEntries, {
			widget = row,
			keyword = string.lower(labelText),
			routeId = routeId,
		})
	end

	function self.createRowSlider(parent: Instance, labelText: string, minVal: number, maxVal: number, initial: number, suffix: string, order: number, routeId: string, onChange: (number) -> ())
		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.42, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = labelText
		lbl.Parent = row

		local trackBtn = Instance.new("TextButton")
		trackBtn.Size = UDim2.new(0.40, 0, 0, 6)
		trackBtn.Position = UDim2.new(0.44, 0, 0.5, -3)
		trackBtn.Text = ""
		trackBtn.BorderSizePixel = 0
		trackBtn.Parent = row
		Instance.new("UICorner", trackBtn).CornerRadius = UDim.new(1, 0)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BorderSizePixel = 0
		fill.Parent = trackBtn
		Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

		local thumb = Instance.new("Frame")
		thumb.Size = UDim2.fromOffset(14, 14)
		thumb.AnchorPoint = Vector2.new(0.5, 0.5)
		thumb.Position = UDim2.new(0, 0, 0.5, 0)
		thumb.BackgroundColor3 = Color3.fromRGB(240, 244, 255)
		thumb.BorderSizePixel = 0
		thumb.Parent = trackBtn
		Instance.new("UICorner", thumb).CornerRadius = UDim.new(1, 0)

		local valBox = Instance.new("TextLabel")
		valBox.Size = UDim2.fromOffset(56, 26)
		valBox.Position = UDim2.new(1, -56, 0.5, -13)
		valBox.Font = Enum.Font.GothamMedium
		valBox.TextSize = 11.5
		valBox.BorderSizePixel = 0
		valBox.Parent = row
		Instance.new("UICorner", valBox).CornerRadius = UDim.new(0, 6)

		local valStroke = Instance.new("UIStroke")
		valStroke.Thickness = 1
		valStroke.Parent = valBox

		local current = initial
		local function setVal(v: number)
			current = math.clamp(math.floor(v + 0.5), minVal, maxVal)
			local pct = (maxVal > minVal) and ((current - minVal) / (maxVal - minVal)) or 0
			pct = math.clamp(pct, 0, 1)
			fill.Size = UDim2.fromScale(pct, 1)
			thumb.Position = UDim2.new(pct, 0, 0.5, 0)
			valBox.Text = tostring(current) .. suffix
			onChange(current)
		end
		setVal(initial)

		local sliding = false
		local function updateAtX(xPos: number)
			local rel = math.clamp((xPos - trackBtn.AbsolutePosition.X) / math.max(trackBtn.AbsoluteSize.X, 1), 0, 1)
			setVal(minVal + rel * (maxVal - minVal))
		end

		trackBtn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				sliding = true
				updateAtX(input.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				updateAtX(input.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				sliding = false
			end
		end)

		table.insert(self.sliderRegistry, {
			label = lbl,
			track = trackBtn,
			fill = fill,
			valBox = valBox,
			valStroke = valStroke,
		})
		table.insert(self.searchableEntries, {
			widget = row,
			keyword = string.lower(labelText),
			routeId = routeId,
		})
	end

	function self.createRowKeybind(parent: Instance, labelText: string, initialKey: Enum.KeyCode, order: number, routeId: string, onBind: (Enum.KeyCode) -> ())
		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -90, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = labelText
		lbl.Parent = row

		local bindBtn = Instance.new("TextButton")
		bindBtn.Size = UDim2.fromOffset(64, 26)
		bindBtn.Position = UDim2.new(1, -64, 0.5, -13)
		bindBtn.Font = Enum.Font.GothamMedium
		bindBtn.TextSize = 11.5
		bindBtn.Text = (initialKey == Enum.KeyCode.LeftControl) and "LCtrl" or initialKey.Name
		bindBtn.BorderSizePixel = 0
		bindBtn.Parent = row
		Instance.new("UICorner", bindBtn).CornerRadius = UDim.new(0, 6)

		local bindStroke = Instance.new("UIStroke")
		bindStroke.Thickness = 1
		bindStroke.Parent = bindBtn

		local listening = false
		bindBtn.MouseButton1Click:Connect(function()
			listening = true
			bindBtn.Text = "..."
		end)

		UserInputService.InputBegan:Connect(function(input)
			if not listening then
				return
			end
			if input.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				local kc = input.KeyCode
				bindBtn.Text = (kc == Enum.KeyCode.LeftControl) and "LCtrl" or kc.Name
				onBind(kc)
			end
		end)

		table.insert(self.keybindRegistry, {
			label = lbl,
			btn = bindBtn,
			stroke = bindStroke,
		})
		table.insert(self.searchableEntries, {
			widget = row,
			keyword = string.lower(labelText),
			routeId = routeId,
		})
	end

	return self
end

return Components