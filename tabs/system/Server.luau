-- DivineHub/tabs/system/Server.luau
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local ServerMod = {}

function ServerMod.build(parentPage, ctx, orderBase: number)
	local localPlayer = Players.LocalPlayer
	local serverModes = { "Ít người nhất", "Ngẫu nhiên", "Đông người" }
	local modeIdx = 1
	local targetJobId = ""
	local autoRejoin = false
	local autoLoad = false

	local card = Instance.new("Frame")
	card.Name = "ServerCard"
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
	titleLbl.Text = "# SERVER"
	titleLbl.Parent = card

	local infoLbl = Instance.new("TextLabel")
	infoLbl.LayoutOrder = 2
	infoLbl.Size = UDim2.new(1, 0, 0, 18)
	infoLbl.BackgroundTransparency = 1
	infoLbl.Font = Enum.Font.Gotham
	infoLbl.TextSize = 11.5
	infoLbl.TextXAlignment = Enum.TextXAlignment.Left
	infoLbl.Text = string.format("| %d/%d players  -  %s", #Players:GetPlayers(), Players.MaxPlayers, string.sub(tostring(game.JobId), 1, 13))
	infoLbl.Parent = card

	local switchBtn = Instance.new("TextButton")
	switchBtn.LayoutOrder = 3
	switchBtn.Size = UDim2.new(1, 0, 0, 28)
	switchBtn.Font = Enum.Font.GothamMedium
	switchBtn.TextSize = 12
	switchBtn.Text = "Đổi sang: " .. serverModes[modeIdx]
	switchBtn.BorderSizePixel = 0
	switchBtn.AutoButtonColor = false
	switchBtn.Parent = card
	Instance.new("UICorner", switchBtn).CornerRadius = UDim.new(0, 8)

	switchBtn.MouseButton1Click:Connect(function()
		modeIdx = (modeIdx % #serverModes) + 1
		switchBtn.Text = "Đổi sang: " .. serverModes[modeIdx]
	end)

	local hopBtn = Instance.new("TextButton")
	hopBtn.LayoutOrder = 4
	hopBtn.Size = UDim2.new(1, 0, 0, 28)
	hopBtn.Font = Enum.Font.GothamMedium
	hopBtn.TextSize = 12
	hopBtn.Text = "Đổi server"
	hopBtn.BorderSizePixel = 0
	hopBtn.AutoButtonColor = false
	hopBtn.Parent = card
	Instance.new("UICorner", hopBtn).CornerRadius = UDim.new(0, 8)

	hopBtn.MouseButton1Click:Connect(function()
		hopBtn.Text = "Đang tìm server..."
		local ok, data = pcall(function()
			local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
			return HttpService:JSONDecode(game:HttpGet(url))
		end)
		if ok and type(data) == "table" and type(data.data) == "table" then
			for _, srv in ipairs(data.data) do
				if srv.id and srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 1) then
					TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, localPlayer)
					return
				end
			end
		end
		hopBtn.Text = "Đổi server"
	end)

	local jobBox = Instance.new("TextBox")
	jobBox.LayoutOrder = 5
	jobBox.Size = UDim2.new(1, 0, 0, 28)
	jobBox.Font = Enum.Font.Gotham
	jobBox.TextSize = 11.5
	jobBox.PlaceholderText = "Dán Job ID để vào server đó"
	jobBox.Text = ""
	jobBox.ClearTextOnFocus = false
	jobBox.BorderSizePixel = 0
	jobBox.Parent = card
	Instance.new("UICorner", jobBox).CornerRadius = UDim.new(0, 8)
	jobBox:GetPropertyChangedSignal("Text"):Connect(function()
		targetJobId = string.gsub(jobBox.Text, "%s+", "")
	end)

	local joinJobBtn = Instance.new("TextButton")
	joinJobBtn.LayoutOrder = 6
	joinJobBtn.Size = UDim2.new(1, 0, 0, 28)
	joinJobBtn.Font = Enum.Font.GothamMedium
	joinJobBtn.TextSize = 12
	joinJobBtn.Text = "Vào server đó"
	joinJobBtn.BorderSizePixel = 0
	joinJobBtn.AutoButtonColor = false
	joinJobBtn.Parent = card
	Instance.new("UICorner", joinJobBtn).CornerRadius = UDim.new(0, 8)
	joinJobBtn.MouseButton1Click:Connect(function()
		if targetJobId ~= "" then
			TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, localPlayer)
		end
	end)

	local function applyTheme()
		local pal = ctx.theme.getActivePalette(ctx.state)
		card.BackgroundColor3 = pal.BgCard
		stroke.Color = pal.Line
		titleLbl.TextColor3 = pal.Text
		infoLbl.TextColor3 = pal.Muted
		for _, b in ipairs({ switchBtn, hopBtn, joinJobBtn }) do
			b.BackgroundColor3 = pal.BgControl
			b.TextColor3 = pal.Text
		end
		jobBox.BackgroundColor3 = pal.BgControl
		jobBox.TextColor3 = pal.Text
		jobBox.PlaceholderColor3 = pal.Muted
	end

	GuiService.ErrorMessageChanged:Connect(function(msg)
		if autoRejoin and msg and msg ~= "" then
			task.wait(1.5)
			pcall(function()
				TeleportService:Teleport(game.PlaceId, localPlayer)
			end)
		end
	end)

	localPlayer.OnTeleport:Connect(function(tpState)
		if autoLoad and tpState == Enum.TeleportState.Started and typeof(queue_on_teleport) == "function" then
			pcall(queue_on_teleport, [[loadstring(game:HttpGet("https://raw.githubusercontent.com/hung170502/ThrowTridentForAnimals/main/init.luau"))()]])
		end
	end)

	applyTheme()

	return {
		section = card,
		applyTheme = applyTheme,
	}
end

return ServerMod