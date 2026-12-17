-- DivineHub/tabs/system/Config.luau
local ConfigMod = {}

function ConfigMod.build(parentPage, ctx, rows, orderBase: number)
	local state = ctx.state
	local showQuickBar = (state.showQuickBar ~= false)

	local section = Instance.new("Frame")
	section.Name = "Section_Config"
	section.LayoutOrder = orderBase
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundTransparency = 1
	section.Parent = parentPage

	local secLayout = Instance.new("UIListLayout")
	secLayout.Padding = UDim.new(0, 6)
	secLayout.SortOrder = Enum.SortOrder.LayoutOrder
	secLayout.Parent = section

	local _, defaultBody = rows.createCollapsibleGroup(section, "MẶC ĐỊNH", "↻", 1, true)

	rows.createPillButton(defaultBody, "Về mặc định", "Đặt lại", 1, function()
		state.paletteIndex = 1
		state.uiScalePercent = 100
		state.opacityPercent = 96
		state.hueTone = 40
		state.dimGamePercent = 55
		if ctx.window and ctx.window.mainFrame then
			local sc = ctx.window.mainFrame:FindFirstChildOfClass("UIScale")
			if sc then
				sc.Scale = 1
			end
		end
		if type(ctx.applyDimGame) == "function" then
			ctx.applyDimGame()
		end
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end, true, true)

	rows.createPillButton(defaultBody, "Tắt mọi nút", "Tắt", 2, function()
		state.autoTrainEnabled = false
		state.autoTapX2Enabled = false
		state.autoUpgradeAll = false
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end, false, false)

	local _, quickBody = rows.createCollapsibleGroup(section, "QUICK BAR", "⚡", 2, true)

	rows.createToggleRow(quickBody, "Hiện Quick Bar", showQuickBar, 1, function(v)
		showQuickBar = v
		state.showQuickBar = v
	end, false)

	return { section = section }
end

return ConfigMod