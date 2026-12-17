-- DivineHub/core/Theme.luau
local Theme = {}

Theme.PALETTES = {
	{
		Key = "Nightfall",
		Label = "Nightfall",
		BgMain = Color3.fromRGB(16, 17, 30),
		BgSidebar = Color3.fromRGB(13, 14, 25),
		BgCard = Color3.fromRGB(22, 23, 40),
		BgControl = Color3.fromRGB(30, 32, 54),
		ActiveTabBg = Color3.fromRGB(43, 45, 70),
		Line = Color3.fromRGB(46, 48, 76),
		Text = Color3.fromRGB(238, 240, 255),
		Muted = Color3.fromRGB(145, 149, 182),
		Accent = Color3.fromRGB(118, 126, 255),
		OrbA = Color3.fromRGB(145, 152, 255),
		OrbB = Color3.fromRGB(72, 78, 196),
	},
	{
		Key = "Moonstone",
		Label = "Moonstone",
		BgMain = Color3.fromRGB(16, 20, 28),
		BgSidebar = Color3.fromRGB(12, 16, 23),
		BgCard = Color3.fromRGB(22, 28, 39),
		BgControl = Color3.fromRGB(31, 39, 54),
		ActiveTabBg = Color3.fromRGB(42, 53, 73),
		Line = Color3.fromRGB(48, 60, 82),
		Text = Color3.fromRGB(240, 245, 255),
		Muted = Color3.fromRGB(148, 162, 188),
		Accent = Color3.fromRGB(140, 176, 224),
		OrbA = Color3.fromRGB(186, 210, 242),
		OrbB = Color3.fromRGB(92, 126, 172),
	},
	{
		Key = "Stardust",
		Label = "Stardust",
		BgMain = Color3.fromRGB(22, 16, 30),
		BgSidebar = Color3.fromRGB(18, 13, 25),
		BgCard = Color3.fromRGB(31, 22, 42),
		BgControl = Color3.fromRGB(42, 30, 56),
		ActiveTabBg = Color3.fromRGB(58, 41, 76),
		Line = Color3.fromRGB(68, 49, 88),
		Text = Color3.fromRGB(248, 240, 255),
		Muted = Color3.fromRGB(174, 152, 196),
		Accent = Color3.fromRGB(196, 122, 242),
		OrbA = Color3.fromRGB(224, 162, 255),
		OrbB = Color3.fromRGB(134, 72, 188),
	},
	{
		Key = "Eclipse",
		Label = "Eclipse",
		BgMain = Color3.fromRGB(18, 17, 26),
		BgSidebar = Color3.fromRGB(14, 13, 21),
		BgCard = Color3.fromRGB(25, 24, 37),
		BgControl = Color3.fromRGB(34, 33, 50),
		ActiveTabBg = Color3.fromRGB(48, 46, 68),
		Line = Color3.fromRGB(56, 54, 78),
		Text = Color3.fromRGB(242, 241, 252),
		Muted = Color3.fromRGB(154, 152, 178),
		Accent = Color3.fromRGB(142, 138, 216),
		OrbA = Color3.fromRGB(188, 184, 246),
		OrbB = Color3.fromRGB(88, 84, 154),
	},
	{
		Key = "NebulaRose",
		Label = "Nebula Rose",
		BgMain = Color3.fromRGB(26, 16, 24),
		BgSidebar = Color3.fromRGB(21, 13, 19),
		BgCard = Color3.fromRGB(37, 22, 34),
		BgControl = Color3.fromRGB(50, 30, 46),
		ActiveTabBg = Color3.fromRGB(68, 40, 62),
		Line = Color3.fromRGB(78, 48, 72),
		Text = Color3.fromRGB(255, 240, 246),
		Muted = Color3.fromRGB(194, 150, 170),
		Accent = Color3.fromRGB(232, 98, 138),
		OrbA = Color3.fromRGB(252, 146, 176),
		OrbB = Color3.fromRGB(168, 56, 94),
	},
	{
		Key = "Polaris",
		Label = "Polaris",
		BgMain = Color3.fromRGB(15, 21, 30),
		BgSidebar = Color3.fromRGB(11, 16, 24),
		BgCard = Color3.fromRGB(21, 30, 43),
		BgControl = Color3.fromRGB(29, 41, 58),
		ActiveTabBg = Color3.fromRGB(39, 56, 78),
		Line = Color3.fromRGB(45, 65, 90),
		Text = Color3.fromRGB(238, 247, 255),
		Muted = Color3.fromRGB(142, 168, 198),
		Accent = Color3.fromRGB(64, 148, 232),
		OrbA = Color3.fromRGB(124, 196, 255),
		OrbB = Color3.fromRGB(38, 102, 176),
	},
	{
		Key = "Comet",
		Label = "Comet",
		BgMain = Color3.fromRGB(14, 23, 25),
		BgSidebar = Color3.fromRGB(11, 18, 20),
		BgCard = Color3.fromRGB(20, 33, 36),
		BgControl = Color3.fromRGB(28, 45, 49),
		ActiveTabBg = Color3.fromRGB(38, 62, 67),
		Line = Color3.fromRGB(44, 72, 78),
		Text = Color3.fromRGB(236, 252, 252),
		Muted = Color3.fromRGB(138, 178, 182),
		Accent = Color3.fromRGB(45, 196, 176),
		OrbA = Color3.fromRGB(110, 238, 218),
		OrbB = Color3.fromRGB(24, 134, 122),
	},
	{
		Key = "Dawnlight",
		Label = "Dawnlight",
		BgMain = Color3.fromRGB(21, 19, 30),
		BgSidebar = Color3.fromRGB(16, 15, 24),
		BgCard = Color3.fromRGB(30, 27, 42),
		BgControl = Color3.fromRGB(41, 37, 57),
		ActiveTabBg = Color3.fromRGB(56, 51, 78),
		Line = Color3.fromRGB(64, 59, 88),
		Text = Color3.fromRGB(248, 246, 255),
		Muted = Color3.fromRGB(174, 168, 202),
		Accent = Color3.fromRGB(216, 206, 255),
		OrbA = Color3.fromRGB(250, 246, 255),
		OrbB = Color3.fromRGB(154, 142, 214),
	},
}

function Theme.getActivePalette(state)
	local base = Theme.PALETTES[state.paletteIndex] or Theme.PALETTES[1]
	local hShift = ((state.hueShift - 40) / 100) * 0.12
	if math.abs(hShift) < 0.001 then
		return base
	end
	local function shiftCol(c: Color3): Color3
		local h, s, v = c:ToHSV()
		return Color3.fromHSV((h + hShift) % 1, s, v)
	end
	return {
		Key = base.Key,
		Label = base.Label,
		BgMain = shiftCol(base.BgMain),
		BgSidebar = shiftCol(base.BgSidebar),
		BgCard = shiftCol(base.BgCard),
		BgControl = shiftCol(base.BgControl),
		ActiveTabBg = shiftCol(base.ActiveTabBg),
		Line = shiftCol(base.Line),
		Text = base.Text,
		Muted = shiftCol(base.Muted),
		Accent = shiftCol(base.Accent),
		OrbA = shiftCol(base.OrbA),
		OrbB = shiftCol(base.OrbB),
	}
end

function Theme.createDimOverlay(playerGui, state)
	local dimGui = Instance.new("ScreenGui")
	dimGui.Name = "DivineGameDimOverlay"
	dimGui.ResetOnSpawn = false
	dimGui.DisplayOrder = -1
	dimGui.IgnoreGuiInset = true
	dimGui.Parent = playerGui

	local dimFrame = Instance.new("Frame")
	dimFrame.Size = UDim2.fromScale(1, 1)
	dimFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	dimFrame.BackgroundTransparency = 1 - (state.dimGamePercent / 100) * 0.85
	dimFrame.BorderSizePixel = 0
	dimFrame.Parent = dimGui

	local function applyDimGame()
		local amt = (state.dimGamePercent / 100) * 0.85
		dimFrame.BackgroundTransparency = math.clamp(1 - amt, 0.15, 1)
	end
	applyDimGame()

	return dimGui, dimFrame, applyDimGame
end

return Theme
