-- DivineHub/tabs/UITab.luau
local UITab = {}

function UITab.build(parentPage, ctx)
	local comp = ctx.components
	local state = ctx.state
	local theme = ctx.theme
	local window = ctx.window
	local applyDimGame = ctx.applyDimGame
	local applyAllStyles = ctx.applyAllStyles

	if type(state.hueTone) ~= "number" then
		state.hueTone = 0
	end
	if type(state.dimGamePercent) ~= "number" then
		state.dimGamePercent = 0
	end

	comp.createSectionHeader(parentPage, "04", "GIAO DIỆN", 1)
	local uiCard = comp.createSubGroupCard(parentPage, "GIAO DIỆN", 2, "UI", "sliders")

	comp.createRowSlider(uiCard, "Tỉ lệ UI", 75, 125, math.floor((tonumber(state.uiScale) or 1) * 100), "%", 2, "UI", function(pct)
		state.uiScale = pct / 100
		if window and window.uiScale then
			window.uiScale.Scale = state.uiScale
		end
	end)

	comp.createRowKeybind(uiCard, "Hiện / ẩn UI", state.toggleKey, 3, "UI", function(kc)
		state.toggleKey = kc
	end)

	comp.createRowSlider(uiCard, "Độ mờ", 50, 100, tonumber(state.opacityPercent) or 96, "%", 4, "UI", function(pct)
		state.opacityPercent = pct
		if type(applyAllStyles) == "function" then
			applyAllStyles()
		end
	end)

	comp.createRowSlider(uiCard, "Tông màu", -100, 100, state.hueTone, "", 5, "UI", function(val)
		state.hueTone = val
		if type(applyAllStyles) == "function" then
			applyAllStyles()
		end
	end)

	comp.createRowSlider(uiCard, "Làm tối game", 0, 100, state.dimGamePercent, "%", 6, "UI", function(pct)
		state.dimGamePercent = pct
		if type(applyDimGame) == "function" then
			applyDimGame()
		end
	end)

	local colorCard = comp.createSubGroupCard(parentPage, "GIAO DIỆN MÀU", 3, "UI", "palette")

	local colorGridFrame = Instance.new("Frame")
	colorGridFrame.LayoutOrder = 4
	colorGridFrame.Size = UDim2.new(1, 0, 0, 196)
	colorGridFrame.BackgroundTransparency = 1
	colorGridFrame.Parent = colorCard or parentPage

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0.25, -9, 0, 90)
	gridLayout.CellPadding = UDim2.fromOffset(10, 10)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = colorGridFrame

	local swatchCards = {}
	local palettes = (type(theme) == "table" and type(theme.PALETTES) == "table") and theme.PALETTES or {}
	for idx, pal in ipairs(palettes) do
		local cardBtn = Instance.new("TextButton")
		cardBtn.LayoutOrder = idx
		cardBtn.Text = ""
		cardBtn.BorderSizePixel = 0
		cardBtn.AutoButtonColor = false
		cardBtn.Parent = colorGridFrame
		Instance.new("UICorner", cardBtn).CornerRadius = UDim.new(0, 10)

		local cStroke = Instance.new("UIStroke")
		cStroke.Thickness = 1
		cStroke.Parent = cardBtn

		local orbOuter = Instance.new("Frame")
		orbOuter.Size = UDim2.fromOffset(38, 38)
		orbOuter.Position = UDim2.new(0.5, -19, 0, 12)
		orbOuter.BorderSizePixel = 0
		orbOuter.Parent = cardBtn
		Instance.new("UICorner", orbOuter).CornerRadius = UDim.new(1, 0)

		local orbGrad = Instance.new("UIGradient")
		orbGrad.Color = ColorSequence.new(pal.OrbA, pal.OrbB)
		orbGrad.Rotation = 135
		orbGrad.Parent = orbOuter

		local orbHighlight = Instance.new("Frame")
		orbHighlight.Size = UDim2.fromOffset(7, 7)
		orbHighlight.Position = UDim2.fromOffset(15, 7)
		orbHighlight.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		orbHighlight.BackgroundTransparency = 0.25
		orbHighlight.BorderSizePixel = 0
		orbHighlight.Parent = orbOuter
		Instance.new("UICorner", orbHighlight).CornerRadius = UDim.new(1, 0)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(1, -8, 0, 20)
		nameLbl.Position = UDim2.new(0, 4, 1, -26)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamMedium
		nameLbl.TextSize = 11.5
		nameLbl.Text = pal.Label
		nameLbl.Parent = cardBtn

		cardBtn.MouseButton1Click:Connect(function()
			state.paletteIndex = idx
			if type(applyAllStyles) == "function" then
				applyAllStyles()
			end
		end)

		table.insert(swatchCards, {
			index = idx,
			btn = cardBtn,
			stroke = cStroke,
			label = nameLbl,
		})
	end

	return {
		swatchCards = swatchCards,
	}
end

return UITab