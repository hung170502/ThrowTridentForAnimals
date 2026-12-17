-- DivineHub/tabs/system/Webhook.luau
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local WebhookMod = {}

function WebhookMod.build(parentPage, ctx, orderBase: number)
	local localPlayer = Players.LocalPlayer
	local webhookUrl = ""
	local notifyEggSpawn = true
	local notifySteal = true

	local card = Instance.new("Frame")
	card.Name = "WebhookCard"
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
	titleLbl.Text = "# WEBHOOK"
	titleLbl.Parent = card

	local urlBox = Instance.new("TextBox")
	urlBox.LayoutOrder = 2
	urlBox.Size = UDim2.new(1, 0, 0, 28)
	urlBox.Font = Enum.Font.Gotham
	urlBox.TextSize = 11.5
	urlBox.PlaceholderText = "Dán Discord Webhook URL"
	urlBox.Text = ""
	urlBox.ClearTextOnFocus = false
	urlBox.BorderSizePixel = 0
	urlBox.Parent = card
	Instance.new("UICorner", urlBox).CornerRadius = UDim.new(0, 8)
	urlBox:GetPropertyChangedSignal("Text"):Connect(function()
		webhookUrl = string.gsub(urlBox.Text, "^%s*(.-)%s*$", "%1")
	end)

	local function makeToggle(labelText: string, initial: boolean, order: number, onChanged: (boolean) -> ())
		local btn = Instance.new("TextButton")
		btn.LayoutOrder = order
		btn.Size = UDim2.new(1, 0, 0, 28)
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 12
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Parent = card
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

		local active = initial
		local function refreshText()
			btn.Text = labelText .. ": " .. (active and "BẬT" or "TẮT")
		end
		refreshText()

		btn.MouseButton1Click:Connect(function()
			active = not active
			refreshText()
			onChanged(active)
		end)
		return btn
	end

	local eggToggle = makeToggle("Thông báo Egg Spawn", notifyEggSpawn, 3, function(v)
		notifyEggSpawn = v
	end)
	local stealToggle = makeToggle("Thông báo bị trộm", notifySteal, 4, function(v)
		notifySteal = v
	end)

	local testBtn = Instance.new("TextButton")
	testBtn.LayoutOrder = 5
	testBtn.Size = UDim2.new(1, 0, 0, 28)
	testBtn.Font = Enum.Font.GothamMedium
	testBtn.TextSize = 12
	testBtn.Text = "Gửi test Webhook"
	testBtn.BorderSizePixel = 0
	testBtn.AutoButtonColor = false
	testBtn.Parent = card
	Instance.new("UICorner", testBtn).CornerRadius = UDim.new(0, 8)

	testBtn.MouseButton1Click:Connect(function()
		if webhookUrl == "" then
			testBtn.Text = "Thiếu Webhook URL"
			task.delay(1.2, function()
				if testBtn.Parent then
					testBtn.Text = "Gửi test Webhook"
				end
			end)
			return
		end
		testBtn.Text = "Đang gửi..."
		local reqFn = (typeof(request) == "function" and request)
			or (typeof(http_request) == "function" and http_request)
			or (syn and type(syn.request) == "function" and syn.request)
		local ok = false
		if reqFn then
			ok = pcall(function()
				reqFn({
					Url = webhookUrl,
					Method = "POST",
					Headers = { ["Content-Type"] = "application/json" },
					Body = HttpService:JSONEncode({
						content = "**DivineHub** — Webhook kết nối thành công! (" .. tostring(localPlayer.Name) .. ")",
					}),
				})
			end)
		end
		testBtn.Text = ok and "Đã gửi" or "Lỗi gửi"
		task.delay(1.3, function()
			if testBtn.Parent then
				testBtn.Text = "Gửi test Webhook"
			end
		end)
	end)

	local function applyTheme()
		local pal = ctx.theme.getActivePalette(ctx.state)
		card.BackgroundColor3 = pal.BgCard
		stroke.Color = pal.Line
		titleLbl.TextColor3 = pal.Text
		urlBox.BackgroundColor3 = pal.BgControl
		urlBox.TextColor3 = pal.Text
		urlBox.PlaceholderColor3 = pal.Muted
		for _, b in ipairs({ eggToggle, stealToggle, testBtn }) do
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

return WebhookMod