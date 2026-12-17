-- DivineHub/tabs/system/Config.luau
local HttpService = game:GetService("HttpService")

local ConfigMod = {}

function ConfigMod.build(parentPage, ctx, orderBase: number)
	local state = ctx.state

	local card = Instance.new("Frame")
	card.Name = "ConfigCard"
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
	titleLbl.Text = "# CẤU HÌNH"
	titleLbl.Parent = card

	local saveBtn = Instance.new("TextButton")
	saveBtn.LayoutOrder = 2
	saveBtn.Size = UDim2.new(1, 0, 0, 28)
	saveBtn.Font = Enum.Font.GothamMedium
	saveBtn.TextSize = 12
	saveBtn.Text = "Lưu cấu hình"
	saveBtn.BorderSizePixel = 0
	saveBtn.AutoButtonColor = false
	saveBtn.Parent = card
	Instance.new("UICorner", saveBtn).CornerRadius = UDim.new(0, 8)

	saveBtn.MouseButton1Click:Connect(function()
		if typeof(writefile) == "function" then
			local ok = pcall(function()
				writefile(
					"DivineHub_Config.json",
					HttpService:JSONEncode({
						paletteIndex = state.paletteIndex,
						opacityPercent = state.opacityPercent,
						dimGamePercent = state.dimGamePercent,
						autoTrainEnabled = state.autoTrainEnabled,
						autoTapX2Enabled = state.autoTapX2Enabled,
						autoUpgradeAll = state.autoUpgradeAll,
					})
				)
			end)
			saveBtn.Text = ok and "Đã lưu cấu hình" or "Lỗi lưu"
		else
			saveBtn.Text = "Đã ghi nhớ phiên này"
		end
		task.delay(1.2, function()
			if saveBtn.Parent then
				saveBtn.Text = "Lưu cấu hình"
			end
		end)
	end)

	local resetBtn = Instance.new("TextButton")
	resetBtn.LayoutOrder = 3
	resetBtn.Size = UDim2.new(1, 0, 0, 28)
	resetBtn.Font = Enum.Font.GothamMedium
	resetBtn.TextSize = 12
	resetBtn.Text = "Đặt lại mặc định"
	resetBtn.BorderSizePixel = 0
	resetBtn.AutoButtonColor = false
	resetBtn.Parent = card
	Instance.new("UICorner", resetBtn).CornerRadius = UDim.new(0, 8)

	resetBtn.MouseButton1Click:Connect(function()
		state.opacityPercent = 92
		state.dimGamePercent = 0
		if type(ctx.applyDimGame) == "function" then
			ctx.applyDimGame()
		end
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
		resetBtn.Text = "Đã đặt lại"
		task.delay(1.2, function()
			if resetBtn.Parent then
				resetBtn.Text = "Đặt lại mặc định"
			end
		end)
	end)

	local function applyTheme()
		local pal = ctx.theme.getActivePalette(state)
		card.BackgroundColor3 = pal.BgCard
		stroke.Color = pal.Line
		titleLbl.TextColor3 = pal.Text
		for _, b in ipairs({ saveBtn, resetBtn }) do
			b.BackgroundColor3 = pal.BgControl
			b.TextColor3 = pal.Text
		end
	end

	applyTheme()

	return {
		section = card,
		applyTheme = applyTheme,
	}
end

return ConfigMod