-- DivineHub/tabs/system/UI.luau
local UIMod = {}

local FALLBACK_PALETTES = {
	{ Name = "Nightfall",   OrbA = Color3.fromRGB(115, 125, 245), OrbB = Color3.fromRGB(72, 62, 165) },
	{ Name = "Moonstone",   OrbA = Color3.fromRGB(130, 152, 178), OrbB = Color3.fromRGB(74, 88, 112) },
	{ Name = "Stardust",    OrbA = Color3.fromRGB(184, 108, 224), OrbB = Color3.fromRGB(108, 56, 154) },
	{ Name = "Eclipse",     OrbA = Color3.fromRGB(142, 136, 178), OrbB = Color3.fromRGB(66, 62, 92) },
	{ Name = "Nebula Rose", OrbA = Color3.fromRGB(218, 102, 134), OrbB = Color3.fromRGB(136, 52, 84) },
	{ Name = "Polaris",     OrbA = Color3.fromRGB(78, 148, 238),  OrbB = Color3.fromRGB(42, 84, 164) },
	{ Name = "Comet",       OrbA = Color3.fromRGB(46, 176, 178),  OrbB = Color3.fromRGB(26, 98, 116) },
	{ Name = "Dawnlight",   OrbA = Color3.fromRGB(204, 194, 255), OrbB = Color3.fromRGB(132, 118, 214) },
}

local function toNum(val, fallback: number): number
	return (type(val) == "number") and val or fallback
end

function UIMod.build(parentPage, ctx, rows, orderBase: number)
	local state = (type(ctx) == "table" and type(ctx.state) == "table") and ctx.state or {}
	local themeMod = (type(ctx) == "table") and ctx.theme or nil
	local palettes = (type(themeMod) == "table" and type(themeMod.Palettes) == "table" and #themeMod.Palettes > 0)
		and themeMod.Palettes
		or FALLBACK_PALETTES

	local baseOrder = toNum(orderBase, 40)

	state.uiScalePercent = toNum(state.uiScalePercent, 100)
	state.opacityPercent = toNum(state.opacityPercent, 96)
	state.hueTone = toNum(state.hueTone, 50)
	state.dimGamePercent = toNum(state.dimGamePercent, 55)
	state.showStealHud = (state.showStealHud ~= false)
	state.showFinderHud = (state.showFinderHud ~= false)

	local section = Instance.new("Frame")
	section.Name = "Section_UI"
	section.LayoutOrder = baseOrder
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

	rows.createSliderRow(uiBody, "Tỉ lệ UI", 50, 150, toNum(state.uiScalePercent, 100), "%", 1, function(v)
		state.uiScalePercent = toNum(v, 100)
		if ctx.window and ctx.window.mainFrame then
			local sc = ctx.window.mainFrame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", ctx.window.mainFrame)
			sc.Scale = state.uiScalePercent / 100
		end
	end, true)

	rows.createKeybindRow(uiBody, "Hiện / ẩn UI", state.toggleKey or Enum.KeyCode.LeftControl, 2, function(kc)
		state.toggleKey = kc
	end, true)

	rows.createSliderRow(uiBody, "Độ mờ", 0, 100, toNum(state.opacityPercent, 96), "%", 3, function(v)
		state.opacityPercent = toNum(v, 96)
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end, true)

	rows.createSliderRow(uiBody, "Tông màu", -100, 100, toNum(state.hueTone, 50), "", 4, function(v)
		state.hueTone = toNum(v, 50)
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end, true)

	rows.createSliderRow(uiBody, "Làm tối game", 0, 100, toNum(state.dimGamePercent, 55), "%", 5, function(v)
		state.dimGamePercent = toNum(v, 55)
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
		state.showStealHud = (v == true)
	end, true)

	rows.createToggleRow(hudBody, "Nút Chilli Finder trên HUD game", state.showFinderHud, 2, function(v)
		state.showFinderHud = (v == true)
	end, false)

	return { section = section }
end

return UIMod