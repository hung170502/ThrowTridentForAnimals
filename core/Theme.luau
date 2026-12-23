-- DivineHub/core/Theme.luau
local Theme = {}

Theme.PALETTES = {
	{
		Key = "Nightfall",
		Label = "Nightfall",
		BgMain = Color3.fromRGB(20, 22, 39),
		BgSidebar = Color3.fromRGB(19, 21, 38),
		BgCard = Color3.fromRGB(27, 29, 50),
		BgControl = Color3.fromRGB(36, 38, 63),
		ActiveTabBg = Color3.fromRGB(45, 46, 70),
		Line = Color3.fromRGB(56, 58, 88),
		Text = Color3.fromRGB(242, 244, 255),
		Muted = Color3.fromRGB(152, 156, 188),
		Accent = Color3.fromRGB(122, 130, 255),
		OrbA = Color3.fromRGB(155, 162, 255),
		OrbB = Color3.fromRGB(76, 82, 198),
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

Theme.DEFAULT_PALETTE = Theme.PALETTES[1]

function Theme.normalizePalette(pal)
	if type(pal) ~= "table" then
		return table.clone(Theme.DEFAULT_PALETTE)
	end
	local out = table.clone(pal)
	for k, v in pairs(Theme.DEFAULT_PALETTE) do
		if typeof(out[k]) ~= "Color3" then
			out[k] = v
		end
	end
	return out
end

function Theme.safeLerp(c1, c2, alpha: number): Color3
	local a = (typeof(c1) == "Color3") and c1 or Color3.fromRGB(56, 58, 88)
	local b = (typeof(c2) == "Color3") and c2 or Color3.fromRGB(152, 156, 188)
	return a:Lerp(b, alpha)
end

function Theme.getActivePalette(state)
	state = type(state) == "table" and state or {}
	local idx = tonumber(state.paletteIndex) or 1
	local base = Theme.PALETTES[idx] or Theme.PALETTES[1]
	local hueShift = tonumber(state.hueShift)
	if type(hueShift) ~= "number" then
		return Theme.normalizePalette(base)
	end

	local hShift = ((hueShift - 40) / 100) * 0.12
	if math.abs(hShift) < 0.001 then
		return Theme.normalizePalette(base)
	end

	local function shiftCol(c: Color3): Color3
		local h, s, v = c:ToHSV()
		return Color3.fromHSV((h + hShift) % 1, s, v)
	end

	return Theme.normalizePalette({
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
	})
end

function Theme.adjustTone(col: Color3, tone: number, surfaceFactor: number?): Color3
	if typeof(col) ~= "Color3" or type(tone) ~= "number" or tone == 0 then
		return col
	end
	local h, s, v = col:ToHSV()
	local t = math.clamp(tone, -100, 100) / 100
	local factor = surfaceFactor or 1

	if t < 0 then
		local amt = (-t) * factor
		return Color3.fromHSV(
			h,
			math.clamp(s + amt * 0.16, 0, 1),
			math.clamp(v * (1 - amt * 0.35), 0.10, 1)
		)
	else
		local amt = t * factor
		return Color3.fromHSV(
			h,
			math.clamp(s * (1 - amt * 0.18), 0.14, 1),
			math.clamp(v + (1 - v) * (amt * 0.42), 0, 0.90)
		)
	end
end

function Theme.getTonedPalette(state, themeModule)
	local mod = themeModule or Theme
	local base = (type(mod.getActivePalette) == "function")
		and Theme.normalizePalette(mod.getActivePalette(state))
		or Theme.getActivePalette(state)

	local tone = (type(state) == "table" and tonumber(state.hueTone)) or 0
	if tone == 0 then
		return base
	end

	local out = table.clone(base)
	out.Accent = Theme.adjustTone(out.Accent, tone, 1.0)
	out.BgMain = Theme.adjustTone(out.BgMain, tone, 0.75)
	out.BgSidebar = Theme.adjustTone(out.BgSidebar, tone, 0.75)
	out.BgCard = Theme.adjustTone(out.BgCard, tone, 0.75)
	out.BgControl = Theme.adjustTone(out.BgControl, tone, 0.75)
	out.Line = Theme.adjustTone(out.Line, tone, 0.65)
	return Theme.normalizePalette(out)
end

function Theme.applyNavSelectionStyles(sidebar, pal)
	pal = Theme.normalizePalette(pal)
	if not sidebar or type(sidebar.navButtons) ~= "table" then
		return
	end
	local activeNav = sidebar.navButtons[sidebar.activeRoute]
	local activeParentGroup = activeNav and activeNav.parentGroup or nil

	for rId, item in pairs(sidebar.navButtons) do
		if type(item) == "table" then
			local selected = (sidebar.activeRoute == rId)
			if item.isSub then
				if item.ringOuter then item.ringOuter.BackgroundColor3 = pal.BgSidebar end
				if item.ringStroke then
					item.ringStroke.Color = selected and Color3.fromRGB(255, 255, 255) or Theme.safeLerp(pal.Line, pal.Muted, 0.35)
					item.ringStroke.Thickness = selected and 1.6 or 1.25
				end
				if item.centerDot then
					item.centerDot.Visible = true
					item.centerDot.BackgroundColor3 = selected and Color3.fromRGB(255, 255, 255) or Theme.safeLerp(pal.Muted, pal.Text, 0.3)
					item.centerDot.Size = selected and UDim2.fromOffset(6, 6) or UDim2.fromOffset(4, 4)
				end
				if item.label then
					item.label.TextColor3 = selected and pal.Text or Theme.safeLerp(pal.Muted, pal.Text, 0.58)
					item.label.Font = selected and Enum.Font.GothamBold or Enum.Font.GothamMedium
				end
			else
				local groupActive = selected or (activeParentGroup == rId)
				if item.button then
					item.button.BackgroundColor3 = groupActive and pal.ActiveTabBg or Color3.fromRGB(0, 0, 0)
					item.button.BackgroundTransparency = groupActive and 0.04 or 1
				end
				if item.bar then
					item.bar.Visible = groupActive
					item.bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				end
				local fg = groupActive and pal.Text or Theme.safeLerp(pal.Muted, pal.Text, 0.55)
				if type(item.setIconColor) == "function" then
					pcall(item.setIconColor, fg)
				end
				if item.label then
					item.label.TextColor3 = fg
					item.label.Font = Enum.Font.GothamMedium
				end
				if item.arrow then
					item.arrow.TextColor3 = pal.Muted
				end
			end
		end
	end
end

function Theme.applyHubStyles(opts)
	opts = type(opts) == "table" and opts or {}
	local state = type(opts.state) == "table" and opts.state or {}
	local themeMod = opts.themeMod or Theme
	local window = opts.window
	local sidebar = opts.sidebar
	local components = opts.components
	local hubStatus = opts.hubStatus
	local refs = type(opts.refs) == "table" and opts.refs or {}

	local ok, err = pcall(function()
		local pal = Theme.getTonedPalette(state, themeMod)
		local opacity = tonumber(state.opacityPercent)
		if type(opacity) ~= "number" then
			opacity = 100
		end
		local transp = math.clamp((100 - opacity) / 100, 0, 0.55)

		if window and window.mainFrame then
			window.mainFrame.BackgroundColor3 = pal.BgMain
			window.mainFrame.BackgroundTransparency = transp
			if window.mainStroke then window.mainStroke.Color = pal.Line end
		end

		if window and window.sidebar then
			window.sidebar.BackgroundColor3 = pal.BgSidebar
			window.sidebar.BackgroundTransparency = math.clamp(transp + 0.01, 0, 0.6)
			if window.sideRightBorder then window.sideRightBorder.BackgroundColor3 = pal.Line end
		end

		if window and window.logoBadge then
			window.logoBadge.BackgroundColor3 = pal.OrbB
			if window.logoCutout then window.logoCutout.BackgroundColor3 = pal.BgSidebar end
			if window.cutoutStroke then window.cutoutStroke.Color = pal.BgCard end
			if window.logoGlyph then window.logoGlyph.TextColor3 = pal.Text end
			if window.brandTitle then window.brandTitle.TextColor3 = pal.Text end
			if window.brandSub then window.brandSub.TextColor3 = pal.Muted end
		end

		if window and window.searchWrap then
			window.searchWrap.BackgroundColor3 = pal.BgCard
			if window.searchStroke then window.searchStroke.Color = pal.Line end
			if window.searchIconParts then
				for _, s in ipairs(window.searchIconParts.strokes or {}) do s.Color = pal.Muted end
				for _, f in ipairs(window.searchIconParts.fills or {}) do f.BackgroundColor3 = pal.Muted end
			end
			if window.searchBox then
				window.searchBox.TextColor3 = pal.Text
				window.searchBox.PlaceholderColor3 = pal.Muted
			end
		end

		if window and window.topBar then
			window.topBar.BackgroundTransparency = 1
			if window.topDivider then window.topDivider.BackgroundColor3 = pal.Line end
			if window.pageTitleLabel then window.pageTitleLabel.TextColor3 = pal.Text end
			if window.statusPill then
				window.statusPill.BackgroundColor3 = pal.BgCard
			end
			if window.collapseBtn then
				window.collapseBtn.BackgroundColor3 = pal.BgControl
				window.collapseBtn.TextColor3 = pal.Text
			end
		end

		Theme.applyNavSelectionStyles(sidebar, pal)

		if sidebar and type(sidebar.connectZigZagLines) == "function" then
			pcall(sidebar.connectZigZagLines, Theme.safeLerp(pal.Line, pal.Muted, 0.2))
		end

		if type(components) == "table" then
			for _, hTag in ipairs(components.headerTags or {}) do if hTag then hTag.TextColor3 = pal.Muted end end
			for _, hTitle in ipairs(components.headerTitles or {}) do if hTitle then hTitle.TextColor3 = pal.Text end end
			for _, cardBundle in ipairs(components.cardBundles or {}) do
				if type(cardBundle) == "table" then
					if cardBundle.card then
						cardBundle.card.BackgroundColor3 = pal.BgCard
						cardBundle.card.BackgroundTransparency = math.clamp(transp + 0.03, 0, 0.6)
					end
					if cardBundle.stroke then cardBundle.stroke.Color = pal.Line end
					if cardBundle.grip then cardBundle.grip.TextColor3 = pal.Muted end
					if cardBundle.lbl then cardBundle.lbl.TextColor3 = pal.Text end
					if cardBundle.div then cardBundle.div.BackgroundColor3 = pal.Line end
				end
			end

			for _, tItem in ipairs(components.toggleRegistry or {}) do
				if type(tItem) == "table" then
					if tItem.label then tItem.label.TextColor3 = pal.Text end
					if type(tItem.paint) == "function" then
						pcall(tItem.paint, pal.Accent, pal.BgControl)
					end
				end
			end

			for _, sItem in ipairs(components.sliderRegistry or {}) do
				if type(sItem) == "table" then
					if sItem.label then sItem.label.TextColor3 = pal.Text end
					if sItem.track then sItem.track.BackgroundColor3 = pal.BgControl end
					if sItem.fill then sItem.fill.BackgroundColor3 = pal.Accent end
					if sItem.valBox then
						sItem.valBox.BackgroundColor3 = pal.BgControl
						sItem.valBox.TextColor3 = pal.Text
					end
					if sItem.valStroke then sItem.valStroke.Color = pal.Line end
				end
			end

			for _, kItem in ipairs(components.keybindRegistry or {}) do
				if type(kItem) == "table" then
					if kItem.label then kItem.label.TextColor3 = pal.Text end
					if kItem.btn then
						kItem.btn.BackgroundColor3 = pal.BgControl
						kItem.btn.TextColor3 = pal.Text
					end
					if kItem.stroke then kItem.stroke.Color = pal.Line end
				end
			end
		end

		for _, key in ipairs({ "train", "throw" }) do
			local r = refs[key]
			if r and type(r.infoCells) == "table" then
				for _, infoCell in ipairs(r.infoCells) do
					if infoCell then infoCell.TextColor3 = pal.Text end
				end
			end
		end

		if refs.player and type(refs.player.applyTheme) == "function" then pcall(refs.player.applyTheme) end
		if refs.system and type(refs.system.applyTheme) == "function" then pcall(refs.system.applyTheme) end

		if refs.ui and type(refs.ui.swatchCards) == "table" then
			for _, sw in ipairs(refs.ui.swatchCards) do
				if type(sw) == "table" then
					local chosen = (sw.index == state.paletteIndex)
					if sw.btn then
						sw.btn.BackgroundColor3 = pal.BgCard
						sw.btn.BackgroundTransparency = math.clamp(transp + 0.02, 0, 0.58)
					end
					if sw.stroke then
						sw.stroke.Color = chosen and pal.Text or pal.Line
						sw.stroke.Thickness = chosen and 1.6 or 1
					end
					if sw.label then sw.label.TextColor3 = chosen and pal.Text or pal.Muted end
				end
			end
		end

		if hubStatus and type(hubStatus.render) == "function" then
			pcall(hubStatus.render)
		elseif window and window.statusPill then
			local activeFlag = (state.autoTrainEnabled or state.autoThrowEnabled) and true or false
			window.statusPill.TextColor3 = activeFlag and pal.Accent or pal.Muted
		end
	end)

	if not ok then
		warn("[DivineHub] Theme.applyHubStyles error:", tostring(err))
	end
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
	dimFrame.BackgroundTransparency = 1
	dimFrame.BorderSizePixel = 0
	dimFrame.Parent = dimGui

	local function applyDimGame()
		local pct = math.clamp((type(state) == "table" and tonumber(state.dimGamePercent)) or 0, 0, 100)
		if pct <= 0 then
			dimFrame.Visible = false
			dimFrame.BackgroundTransparency = 1
			return
		end
		dimFrame.Visible = true
		local amt = (pct / 100) * 0.85
		dimFrame.BackgroundTransparency = math.clamp(1 - amt, 0.15, 1)
	end
	applyDimGame()

	return dimGui, dimFrame, applyDimGame
end

return Theme