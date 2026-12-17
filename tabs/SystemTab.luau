-- DivineHub/tabs/SystemTab.luau
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local SystemTab = {}

function SystemTab.build(parentPage, ctx)
	local comp = ctx.components
	local state = ctx.state
	local getPal = function()
		return ctx.theme.getActivePalette(state)
	end

	local localPlayer = Players.LocalPlayer
	local serverModes = { "Ít người nhất", "Ngẫu nhiên", "Đông người" }
	local selectedModeIdx = 1
	local autoRejoinOnKick = false
	local autoLoadScript = false
	local targetJobId = ""

	local themedFrames = {}
	local themedLabels = {}
	local themedButtons = {}
	local themedInputs = {}
	local themedToggles = {}

	local function registerCard(titleText: string, order: number)
		local card = Instance.new("Frame")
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
			routeId = "System",
		})

		return card
	end

	local function addActionRow(parentCard: Instance, textLabel: string, btnText: string, order: number, onClick: (TextButton) -> ())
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
			routeId = "System",
		})
		return btn
	end

	local function addToggleRow(parentCard: Instance, textLabel: string, initial: boolean, order: number, onChanged: (boolean) -> ())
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
			routeId = "System",
		})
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

	-- Card 1: SERVER
	local serverCard = registerCard("SERVER", 1)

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

	local modeBtn = addActionRow(serverCard, "Đổi sang", serverModes[selectedModeIdx] .. "  v", 3, function(btn)
		selectedModeIdx = (selectedModeIdx % #serverModes) + 1
		btn.Text = serverModes[selectedModeIdx] .. "  v"
	end)

	addActionRow(serverCard, "Đổi server", "Đổi server", 4, function(btn)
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

	addActionRow(serverCard, "Vào lại server này", "Vào lại", 5, function(btn)
		btn.Text = "Đang vào..."
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer)
	end)

	addActionRow(serverCard, "Sao chép Job ID", "Sao chép", 6, function(btn)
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

	-- Card 2: VÀO VÀ Ở LẠI
	local rejoinCard = registerCard("VÀO VÀ Ở LẠI", 2)

	local jobRow = Instance.new("Frame")
	jobRow.LayoutOrder = 2
	jobRow.Size = UDim2.new(1, 0, 0, 32)
	jobRow.BackgroundTransparency = 1
	jobRow.Parent = rejoinCard

	local jobLbl = Instance.new("TextLabel")
	jobLbl.Size = UDim2.new(0.45, 0, 1, 0)
	jobLbl.BackgroundTransparency = 1
	jobLbl.Font = Enum.Font.Gotham
	jobLbl.TextSize = 12.5
	jobLbl.TextXAlignment = Enum.TextXAlignment.Left
	jobLbl.Text = "Job ID"
	jobLbl.Parent = jobRow
	table.insert(themedLabels, { lbl = jobLbl, muted = false })

	local jobInput = Instance.new("TextBox")
	jobInput.Size = UDim2.new(0.52, 0, 0, 26)
	jobInput.Position = UDim2.new(0.48, 0, 0.5, -13)
	jobInput.Font = Enum.Font.Gotham
	jobInput.TextSize = 11.5
	jobInput.TextXAlignment = Enum.TextXAlignment.Left
	jobInput.PlaceholderText = "Dán Job ID"
	jobInput.Text = ""
	jobInput.ClearTextOnFocus = false
	jobInput.BorderSizePixel = 0
	jobInput.Parent = jobRow
	Instance.new("UICorner", jobInput).CornerRadius = UDim.new(0, 8)

	local jobStroke = Instance.new("UIStroke")
	jobStroke.Thickness = 1
	jobStroke.Parent = jobInput

	local jobPad = Instance.new("UIPadding")
	jobPad.PaddingLeft = UDim.new(0, 8)
	jobPad.PaddingRight = UDim.new(0, 8)
	jobPad.Parent = jobInput

	jobInput:GetPropertyChangedSignal("Text"):Connect(function()
		targetJobId = string.gsub(jobInput.Text, "%s+", "")
	end)
	table.insert(themedInputs, { box = jobInput, stroke = jobStroke })

	addActionRow(rejoinCard, "Vào server đó", "Vào", 3, function(btn)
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

	addToggleRow(rejoinCard, "Vào lại khi bị kick", false, 4, function(enabled)
		autoRejoinOnKick = enabled
	end)

	addToggleRow(rejoinCard, "Auto load script", false, 5, function(enabled)
		autoLoadScript = enabled
		if enabled and typeof(queue_on_teleport) == "function" then
			pcall(queue_on_teleport, [[loadstring(game:HttpGet("https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/init.luau"))()]])
		end
	end)

	localPlayer.OnTeleport:Connect(function(teleportState)
		if autoLoadScript and teleportState == Enum.TeleportState.Started and typeof(queue_on_teleport) == "function" then
			pcall(queue_on_teleport, [[loadstring(game:HttpGet("https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/init.luau"))()]])
		end
	end)

	local guiService = game:GetService("GuiService")
	guiService.ErrorMessageChanged:Connect(function(msg)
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
	}
end

return SystemTab