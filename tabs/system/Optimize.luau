-- DivineHub/tabs/system/Optimize.luau
local Lighting = game:GetService("Lighting")

local OptimizeMod = {}

function OptimizeMod.build(parentPage, ctx, orderBase: number)
	local lowFps = false
	local noShadows = false

	local card = Instance.new("Frame")
	card.Name = "OptimizeCard"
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
	titleLbl.Text = "# TỐI ƯU"
	titleLbl.Parent = card

	local fpsBtn = Instance.new("TextButton")
	fpsBtn.LayoutOrder = 2
	fpsBtn.Size = UDim2.new(1, 0, 0, 28)
	fpsBtn.Font = Enum.Font.GothamMedium
	fpsBtn.TextSize = 12
	fpsBtn.Text = "Chế độ nhẹ (Boost FPS): TẮT"
	fpsBtn.BorderSizePixel = 0
	fpsBtn.AutoButtonColor = false
	fpsBtn.Parent = card
	Instance.new("UICorner", fpsBtn).CornerRadius = UDim.new(0, 8)

	fpsBtn.MouseButton1Click:Connect(function()
		lowFps = not lowFps
		fpsBtn.Text = "Chế độ nhẹ (Boost FPS): " .. (lowFps and "BẬT" or "TẮT")
		pcall(function()
			settings().Rendering.QualityLevel = lowFps and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
		end)
	end)

	local shadowBtn = Instance.new("TextButton")
	shadowBtn.LayoutOrder = 3
	shadowBtn.Size = UDim2.new(1, 0, 0, 28)
	shadowBtn.Font = Enum.Font.GothamMedium
	shadowBtn.TextSize = 12
	shadowBtn.Text = "Tắt đổ bóng: TẮT"
	shadowBtn.BorderSizePixel = 0
	shadowBtn.AutoButtonColor = false
	shadowBtn.Parent = card
	Instance.new("UICorner", shadowBtn).CornerRadius = UDim.new(0, 8)

	shadowBtn.MouseButton1Click:Connect(function()
		noShadows = not noShadows
		shadowBtn.Text = "Tắt đổ bóng: " .. (noShadows and "BẬT" or "TẮT")
		pcall(function()
			Lighting.GlobalShadows = not noShadows
		end)
	end)

	local cleanBtn = Instance.new("TextButton")
	cleanBtn.LayoutOrder = 4
	cleanBtn.Size = UDim2.new(1, 0, 0, 28)
	cleanBtn.Font = Enum.Font.GothamMedium
	cleanBtn.TextSize = 12
	cleanBtn.Text = "Dọn hiệu ứng / hạt tạm"
	cleanBtn.BorderSizePixel = 0
	cleanBtn.AutoButtonColor = false
	cleanBtn.Parent = card
	Instance.new("UICorner", cleanBtn).CornerRadius = UDim.new(0, 8)

	cleanBtn.MouseButton1Click:Connect(function()
		local count = 0
		for _, inst in ipairs(workspace:GetDescendants()) do
			if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
				inst.Enabled = false
				count += 1
			end
		end
		cleanBtn.Text = "Đã tắt " .. tostring(count) .. " hiệu ứng"
		task.delay(1.3, function()
			if cleanBtn.Parent then
				cleanBtn.Text = "Dọn hiệu ứng / hạt tạm"
			end
		end)
	end)

	local function applyTheme()
		local pal = ctx.theme.getActivePalette(ctx.state)
		card.BackgroundColor3 = pal.BgCard
		stroke.Color = pal.Line
		titleLbl.TextColor3 = pal.Text
		for _, b in ipairs({ fpsBtn, shadowBtn, cleanBtn }) do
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

return OptimizeMod