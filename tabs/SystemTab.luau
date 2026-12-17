-- DivineHub/tabs/SystemTab.luau
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local SystemTab = {}

function SystemTab.build(parentPage, ctx)
	local comp = ctx.components
	local state = ctx.state
	local applyDimGame = ctx.applyDimGame
	local getPal = function()
		return ctx.theme.getActivePalette(state)
	end

	local localPlayer = Players.LocalPlayer
	local serverModes = { "Ít người nhất", "Ngẫu nhiên", "Đông người" }
	local selectedModeIdx = 1
	local autoRejoinOnKick = false
	local autoLoadScript = false
	local targetJobId = ""
	local webhookUrl = ""
	local notifyEggSpawn = true
	local notifySteal = true
	local lowGraphicsMode = false
	local disableShadows = false

	local themedFrames = {}
	local themedLabels = {}
	local themedButtons = {}
	local themedInputs = {}
	local themedToggles = {}
	local sections = {}

	local function registerCard(titleText: string, order: number, routeTag: string?)
		local card = Instance.new("Frame")
		card.Name = (routeTag or titleText) .. "Card"
		card.LayoutOrder = order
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

		local hdrRow = Instance.new("Frame")
		hdrRow.LayoutOrder = 0
		hdrRow.Size = UDim2.new(1, 0, 0, 22)
		hdrRow.BackgroundTransparency = 1
		hdrRow.Parent = card

		local iconLbl = Instance.new("TextLabel")
		iconLbl.Size = UDim2.fromOffset(20, 20)
		iconLbl.BackgroundTransparency = 1
		iconLbl.Font = Enum.Font.GothamBold
		iconLbl.TextSize = 12
		iconLbl.Text = "#"
		iconLbl.Parent = hdrRow

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -46, 1, 0)
		titleLbl.Position = UDim2.fromOffset(24, 0)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 11.5
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.Text = string.upper(titleText)
		titleLbl.Parent = hdrRow

		local chevronLbl = Instance.new("TextLabel")
		chevronLbl.Size = UDim2.fromOffset(18, 20)
		chevronLbl.Position = UDim2.new(1, -18, 0, 0)
		chevronLbl.BackgroundTransparency = 1
		chevronLbl.Font = Enum.Font.GothamBold
		chevronLbl.TextSize = 11
		chevronLbl.Text = "v"
		chevronLbl.Parent = hdrRow

		local div = Instance.new("Frame")
		div.LayoutOrder = 1
		div.Size = UDim2.new(1, 0, 0, 1)
		div.BorderSizePixel = 0
		div.Parent = card

		table.insert(themedFrames, { frame = card, stroke = stroke, isCard = true })
		table.insert(themedFrames, { frame = div, isLine = true })
		table.insert(themedLabels, { lbl = iconLbl, muted = true })
		table.insert(themedLabels, { lbl = titleLbl, muted = false })
		table.insert(themedLabels, { lbl = chevronLbl, muted = true })

		table.insert(comp.searchableEntries, {
			widget = card,
			keyword = string.lower(titleText),
			routeId = routeTag or "System",
		})

		return card
	end

	local function addActionRow(parentCard: Instance, textLabel: string, btnText: string, order: number, routeTag: string, onClick: (TextButton) -> ())
		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundTransparency = 1
		row.Parent = parentCard

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -126, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = textLabel
		lbl.Parent = row

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(112, 26)
		btn.Position = UDim2.new(1, -112, 0.5, -13)
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 11.5
		btn.Text = btnText
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Parent = row
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

		local st = Instance.new("UIStroke")
		st.Thickness = 1
		st.Parent = btn

		btn.MouseButton1Click:Connect(function()
			onClick(btn)
		end)

		table.insert(themedLabels, { lbl = lbl, muted = false })
		table.insert(themedButtons, { btn = btn, stroke = st })
		table.insert(comp.searchableEntries, {
			widget = row,
			keyword = string.lower(textLabel),
			routeId = routeTag,
		})
		return btn
	end

	local function addToggleRow(parentCard: Instance, textLabel: string, initial: boolean, order: number, routeTag: string, onChanged: (boolean) -> ())
		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundTransparency = 1
		row.Parent = parentCard

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -64, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = textLabel
		lbl.Parent = row

		local switch = Instance.new("TextButton")
		switch.Size = UDim2.fromOffset(44, 24)
		switch.Position = UDim2.new(1, -44, 0.5, -12)
		switch.Text = ""
		switch.BorderSizePixel = 0
		switch.AutoButtonColor = false
		switch.Parent = row
		Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(18, 18)
		knob.Position = initial and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
		knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		knob.BorderSizePixel = 0
		knob.Parent = switch
		Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

		local active = initial
		local function paint()
			local pal = getPal()
			switch.BackgroundColor3 = active and pal.Accent or pal.BgControl
			knob.Position = active and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
		end
		paint()

		switch.MouseButton1Click:Connect(function()
			active = not active
			paint()
			onChanged(active)
		end)

		table.insert(themedLabels, { lbl = lbl, muted = false })
		table.insert(themedToggles, { paint = paint })
		table.insert(comp.searchableEntries, {
			widget = row,
			keyword = string.lower(textLabel),
			routeId = routeTag,
		})
	end

	local function addInputRow(parentCard: Instance, textLabel: string, placeholder: string, order: number, routeTag: string, onChanged: (string) -> ())
		local row = Instance.new("Frame")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundTransparency = 1
		row.Parent = parentCard

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.42, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = textLabel
		lbl.Parent = row

		local box = Instance.new("TextBox")
		box.Size = UDim2.new(0.55, 0, 0, 26)
		box.Position = UDim2.new(0.45, 0, 0.5, -13)
		box.Font = Enum.Font.Gotham
		box.TextSize = 11.5
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.PlaceholderText = placeholder
		box.Text = ""
		box.ClearTextOnFocus = false
		box.BorderSizePixel = 0
		box.Parent = row
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

		local st = Instance.new("UIStroke")
		st.Thickness = 1
		st.Parent = box

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.Parent = box

		box:GetPropertyChangedSignal("Text"):Connect(function()
			onChanged(string.gsub(box.Text, "^%s*(.-)%s*$", "%1"))
		end)

		table.insert(themedLabels, { lbl = lbl, muted = false })
		table.insert(themedInputs, { box = box, stroke = st })
		table.insert(comp.searchableEntries, {
			widget = row,
			keyword = string.lower(textLabel),
			routeId = routeTag,
		})
		return box
	end

	local function fetchTargetServerJobId(modeName: string): string?
		local ok, res = pcall(function()
			local url = string.format(
				"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
				game.PlaceId
			)
			return HttpService:JSONDecode(game:HttpGet(url))
		end)
		if not ok or type(res) ~= "table" or type(res.data) ~= "table" then
			return nil
		end

		local candidates = {}
		for _, srv in ipairs(res.data) do
			if type(srv) == "table" and srv.id and srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 1) then
				table.insert(candidates, srv)
			end
		end
		if #candidates == 0 then
			return nil
		end

		if modeName == "Ít người nhất" then
			table.sort(candidates, function(a, b)
				return (a.playing or 0) < (b.playing or 0)
			end)
			return candidates[1].id
		elseif modeName == "Đông người" then
			table.sort(candidates, function(a, b)
				return (a.playing or 0) > (b.playing or 0)
			end)
			return candidates[1].id
		else
			return candidates[math.random(1, #candidates)].id
		end
	end

	-- 1. SERVER
	local serverCard = registerCard("SERVER", 1, "Server")
	sections.Server = serverCard

	local shortJob = string.sub(tostring(game.JobId), 1, 13)
	local metaLbl = Instance.new("TextLabel")
	metaLbl.LayoutOrder = 2
	metaLbl.Size = UDim2.new(1, 0, 0, 18)
	metaLbl.BackgroundTransparency = 1
	metaLbl.Font = Enum.Font.Gotham
	metaLbl.TextSize = 11.5
	metaLbl.TextXAlignment = Enum.TextXAlignment.Left
	metaLbl.Text = string.format("| %d/%d players  -  %s", #Players:GetPlayers(), Players.MaxPlayers, shortJob)
	metaLbl.Parent = serverCard
	table.insert(themedLabels, { lbl = metaLbl, muted = true })

	task.spawn(function()
		while parentPage.Parent do
			local jobShort = string.sub(tostring(game.JobId), 1, 13)
			metaLbl.Text = string.format("| %d/%d players  -  %s", #Players:GetPlayers(), Players.MaxPlayers, jobShort)
			task.wait(3)
		end
	end)

	local modeBtn = addActionRow(serverCard, "Đổi sang", serverModes[selectedModeIdx] .. "  v", 3, "Server", function(btn)
		selectedModeIdx = (selectedModeIdx % #serverModes) + 1
		btn.Text = serverModes[selectedModeIdx] .. "  v"
	end)

	addActionRow(serverCard, "Đổi server", "Đổi server", 4, "Server", function(btn)
		btn.Text = "Đang tìm..."
		local jobId = fetchTargetServerJobId(serverModes[selectedModeIdx])
		if jobId then
			btn.Text = "Đang vào..."
			TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, localPlayer)
		else
			btn.Text = "Không có"
			task.delay(1.2, function()
				if btn.Parent then
					btn.Text = "Đổi server"
				end
			end)
		end
	end)

	addActionRow(serverCard, "Vào lại server này", "Vào lại", 5, "Server", function(btn)
		btn.Text = "Đang vào..."
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer)
	end)

	addActionRow(serverCard, "Sao chép Job ID", "Sao chép", 6, "Server", function(btn)
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, tostring(game.JobId))
			btn.Text = "Đã chép"
		else
			btn.Text = tostring(game.JobId)
		end
		task.delay(1.2, function()
			if btn.Parent then
				btn.Text = "Sao chép"
			end
		end)
	end)

	-- 2. VÀO VÀ Ở LẠI
	local rejoinCard = registerCard("VÀO VÀ Ở LẠI", 2, "Server")
	addInputRow(rejoinCard, "Job ID", "Dán Job ID", 2, "Server", function(val)
		targetJobId = string.gsub(val, "%s+", "")
	end)

	addActionRow(rejoinCard, "Vào server đó", "Vào", 3, "Server", function(btn)
		if targetJobId == "" then
			btn.Text = "Thiếu ID"
			task.delay(1.1, function()
				if btn.Parent then
					btn.Text = "Vào"
				end
			end)
			return
		end
		btn.Text = "Đang vào..."
		TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, localPlayer)
	end)

	addToggleRow(rejoinCard, "Vào lại khi bị kick", false, 4, "Server", function(enabled)
		autoRejoinOnKick = enabled
	end)

	addToggleRow(rejoinCard, "Auto load script", false, 5, "Server", function(enabled)
		autoLoadScript = enabled
		if enabled and typeof(queue_on_teleport) == "function" then
			pcall(queue_on_teleport, [[loadstring(game:HttpGet("https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/init.luau"))()]])
		end
	end)

	-- 3. WEBHOOK
	local webhookCard = registerCard("WEBHOOK", 3, "Webhook")
	sections.Webhook = webhookCard

	addInputRow(webhookCard, "Webhook URL", "Dán Discord Webhook URL", 2, "Webhook", function(val)
		webhookUrl = val
	end)

	addToggleRow(webhookCard, "Thông báo Egg Spawn", notifyEggSpawn, 3, "Webhook", function(enabled)
		notifyEggSpawn = enabled
	end)

	addToggleRow(webhookCard, "Thông báo bị trộm / sự kiện", notifySteal, 4, "Webhook", function(enabled)
		notifySteal = enabled
	end)

	addActionRow(webhookCard, "Kiểm tra Webhook", "Gửi test", 5, "Webhook", function(btn)
		if webhookUrl == "" then
			btn.Text = "Thiếu URL"
			task.delay(1.1, function()
				if btn.Parent then
					btn.Text = "Gửi test"
				end
			end)
			return
		end
		btn.Text = "Đang gửi..."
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
		btn.Text = ok and "Đã gửi" or "Lỗi gửi"
		task.delay(1.3, function()
			if btn.Parent then
				btn.Text = "Gửi test"
			end
		end)
	end)

	-- 4. TỐI ƯU
	local optimizeCard = registerCard("TỐI ƯU", 4, "Optimize")
	sections.Optimize = optimizeCard

	addToggleRow(optimizeCard, "Chế độ nhẹ (Boost FPS)", lowGraphicsMode, 2, "Optimize", function(enabled)
		lowGraphicsMode = enabled
		pcall(function()
			settings().Rendering.QualityLevel = enabled and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
		end)
	end)

	addToggleRow(optimizeCard, "Tắt đổ bóng", disableShadows, 3, "Optimize", function(enabled)
		disableShadows = enabled
		pcall(function()
			game:GetService("Lighting").GlobalShadows = not enabled
		end)
	end)

	addActionRow(optimizeCard, "Dọn dẹp hiệu ứng / rác tạm", "Dọn ngay", 4, "Optimize", function(btn)
		local count = 0
		for _, inst in ipairs(workspace:GetDescendants()) do
			if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
				inst.Enabled = false
				count += 1
			end
		end
		btn.Text = "Đã tắt " .. tostring(count)
		task.delay(1.3, function()
			if btn.Parent then
				btn.Text = "Dọn ngay"
			end
		end)
	end)

	-- 5. GIAO DIỆN
	local uiCard = registerCard("GIAO DIỆN", 5, "UI")
	sections.UI = uiCard

	comp.createRowKeybind(uiCard, "Hiện / ẩn UI", state.toggleKey, 2, "UI", function(kc)
		state.toggleKey = kc
	end)

	comp.createRowSlider(uiCard, "Làm tối game", 0, 100, state.dimGamePercent, "%", 3, "UI", function(v)
		state.dimGamePercent = v
		applyDimGame()
	end)

	-- 6. CẤU HÌNH
	local configCard = registerCard("CẤU HÌNH", 6, "Config")
	sections.Config = configCard

	addActionRow(configCard, "Lưu cấu hình hiện tại", "Lưu cấu hình", 2, "Config", function(btn)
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
			btn.Text = ok and "Đã lưu" or "Lỗi lưu"
		else
			btn.Text = "Đã ghi nhớ"
		end
		task.delay(1.2, function()
			if btn.Parent then
				btn.Text = "Lưu cấu hình"
			end
		end)
	end)

	addActionRow(configCard, "Đặt lại mặc định", "Đặt lại", 3, "Config", function(btn)
		state.opacityPercent = 92
		state.dimGamePercent = 0
		applyDimGame()
		ctx.applyAllStyles()
		btn.Text = "Đã đặt lại"
		task.delay(1.2, function()
			if btn.Parent then
				btn.Text = "Đặt lại"
			end
		end)
	end)

	localPlayer.OnTeleport:Connect(function(teleportState)
		if autoLoadScript and teleportState == Enum.TeleportState.Started and typeof(queue_on_teleport) == "function" then
			pcall(queue_on_teleport, [[loadstring(game:HttpGet("https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/init.luau"))()]])
		end
	end)

	GuiService.ErrorMessageChanged:Connect(function(msg)
		if autoRejoinOnKick and msg and msg ~= "" then
			task.wait(1.5)
			pcall(function()
				TeleportService:Teleport(game.PlaceId, localPlayer)
			end)
		end
	end)

	local function applySystemTheme()
		local pal = getPal()
		for _, item in ipairs(themedFrames) do
			if item.isCard then
				item.frame.BackgroundColor3 = pal.BgCard
				if item.stroke then
					item.stroke.Color = pal.Line
				end
			elseif item.isLine then
				item.frame.BackgroundColor3 = pal.Line
			end
		end
		for _, item in ipairs(themedLabels) do
			item.lbl.TextColor3 = item.muted and pal.Muted or pal.Text
		end
		for _, item in ipairs(themedButtons) do
			item.btn.BackgroundColor3 = pal.BgControl
			item.btn.TextColor3 = pal.Text
			if item.stroke then
				item.stroke.Color = pal.Line
			end
		end
		for _, item in ipairs(themedInputs) do
			item.box.BackgroundColor3 = pal.BgControl
			item.box.TextColor3 = pal.Text
			item.box.PlaceholderColor3 = pal.Muted
			if item.stroke then
				item.stroke.Color = pal.Line
			end
		end
		for _, item in ipairs(themedToggles) do
			item.paint()
		end
	end

	applySystemTheme()

	return {
		applyTheme = applySystemTheme,
		modeBtn = modeBtn,
		sections = sections,
	}
end

return SystemTab