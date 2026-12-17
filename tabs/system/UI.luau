-- DivineHub/tabs/system/UI.luau
local UIMod = {}

function UIMod.build(parentPage, ctx, orderBase: number)
	local comp = ctx.components
	local state = ctx.state

	local card = Instance.new("Frame")
	card.Name = "UICard"
	card.LayoutOrder = orderBase
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BorderSizePixel = 0
	card.Parent = parentPage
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
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = card

	local titleLbl = Instance.new("TextLabel")
	titleLbl.LayoutOrder = 1
	titleLbl.Size = UDim2.new(1, 0, 0, 20)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 12
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Text = "# GIAO DIỆN"
	titleLbl.Parent = card

	comp.createRowKeybind(card, "Hiện / ẩn UI", state.toggleKey, 2, "UI", function(kc)
		state.toggleKey = kc
	end)

	comp.createRowSlider(card, "Độ mờ UI", 45, 100, state.opacityPercent or 92, "%", 3, "UI", function(v)
		state.opacityPercent = v
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end)

	comp.createRowSlider(card, "Làm tối game", 0, 100, state.dimGamePercent or 0, "%", 4, "UI", function(v)
		state.dimGamePercent = v
		if type(ctx.applyDimGame) == "function" then
			ctx.applyDimGame()
		end
	end)

	local function applyTheme()
		local pal = ctx.theme.getActivePalette(state)
		card.BackgroundColor3 = pal.BgCard
		stroke.Color = pal.Line
		titleLbl.TextColor3 = pal.Text
	end

	applyTheme()

	return {
		section = card,
		applyTheme = applyTheme,
	}
end

return UIMod