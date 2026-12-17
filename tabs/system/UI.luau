-- DivineHub/tabs/system/UI.luau
local UIMod = {}

function UIMod.build(parentPage, ctx, rows, orderBase: number)
	local state = ctx.state
	local themeMod = ctx.theme
	local palettes = themeMod.Palettes or {}

	state.uiScalePercent = state.uiScalePercent or 100
	state.opacityPercent = state.opacityPercent or 96
	state.hueTone = state.hueTone or 40
	state.dimGamePercent = state.dimGamePercent or 55
	state.showStealHud = (state.showStealHud ~= false)
	state.showFinderHud = (state.showFinderHud ~= false)

	local section = Instance.new("Frame")
	section.Name = "Section_UI"
	section.LayoutOrder = orderBase
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundTransparency = 1
	section.Parent = parentPage

	local secLayout = Instance.new("UIListLayout")
	secLayout.Padding = UDim.new(0, 6)
	secLayout.SortOrder = Enum.SortOrder.LayoutOrder
	secLayout.Parent = section

	rows.createGroupHeader(section, "04", "GIAO DIỆN", 1)

	local _, uiBody = rows.createCollapsibleGroup(section, "GIAO DIỆN", "⊞", 2, true)

	rows.createSliderRow(uiBody, "Tỉ lệ UI", 50, 150, state.uiScalePercent, "%", 1, function(v)
		state.uiScalePercent = v
		if ctx.window and ctx.window.mainFrame then
			local sc = ctx.window.mainFrame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", ctx.window.mainFrame)
			sc.Scale = v / 100
		end
	end, true)

	rows.createKeybindRow(uiBody, "Hiện / ẩn UI", state.toggleKey or Enum.KeyCode.LeftControl, 2, function(kc)
		state.toggleKey = kc
	end, true)

	rows.createSliderRow(uiBody, "Độ mờ", 0, 100, state.opacityPercent, "%", 3, function(v)
		state.opacityPercent = v
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end, true)

	rows.createSliderRow(uiBody, "Tông màu", 0, 100, state.hueTone, "", 4, function(v)
		state.hueTone = v
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end, true)

	rows.createSliderRow(uiBody, "Làm tối game", 0, 100, state.dimGamePercent, "%", 5, function(v)
		state.dimGamePercent = v
		if type(ctx.applyDimGame) == "function" then
			ctx.applyDimGame()
		end
	end, false)

	local _, paletteBody = rows.createCollapsibleGroup(section, "GIAO DIỆN MÀU", "◉", 3, true)

	rows.createPaletteGrid(paletteBody, palettes, 1, function(idx)
		state.paletteIndex = idx
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end, false)

	local _, hudBody = rows.createCollapsibleGroup(section, "HUD GAME", "☆", 4, true)

	rows.createToggleRow(hudBody, "Nút bảng trộm trên HUD game", state.showStealHud, 1, function(v)
		state.showStealHud = v
	end, true)

	rows.createToggleRow(hudBody, "Nút Chilli Finder trên HUD game", state.showFinderHud, 2, function(v)
		state.showFinderHud = v
	end, false)

	return { section = section }
end

return UIMod