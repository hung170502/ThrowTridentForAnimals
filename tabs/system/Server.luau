-- DivineHub/tabs/system/Server.luau
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local ServerMod = {}

function ServerMod.build(parentPage, ctx, rows, orderBase: number)
	local localPlayer = Players.LocalPlayer
	local modes = { "Ít người nhất", "Ngẫu nhiên", "Đông người" }
	local modeIdx = 1
	local targetJobId = ""
	local autoRejoin = false
	local autoLoad = false

	local section = Instance.new("Frame")
	section.Name = "Section_Server"
	section.LayoutOrder = orderBase
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundTransparency = 1
	section.Parent = parentPage

	local secLayout = Instance.new("UIListLayout")
	secLayout.Padding = UDim.new(0, 6)
	secLayout.SortOrder = Enum.SortOrder.LayoutOrder
	secLayout.Parent = section

	local _, serverBody = rows.createCollapsibleGroup(section, "SERVER", "[]", 1, true)

	local shortJob = string.sub(tostring(game.JobId), 1, 13)
	rows.createSublineInfo(
		serverBody,
		string.format("| %d / %d players  -  %s", #Players:GetPlayers(), Players.MaxPlayers, shortJob),
		1,
		true
	)

	rows.createDropdownRow(serverBody, "Đổi sang", modes, modeIdx, 2, function(_, idx)
		modeIdx = idx
	end, true)

	rows.createPillButton(serverBody, "Đổi server", "Đổi server", 3, function(btn)
		btn.Text = "Đang tìm..."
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
		btn.Text = "Đổi server"
	end, false, true)

	rows.createPillButton(serverBody, "Vào lại server này", "Vào lại", 4, function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer)
	end, false, true)

	rows.createPillButton(serverBody, "Sao chép Job ID", "Sao chép", 5, function(btn)
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, tostring(game.JobId))
			btn.Text = "Đã chép"
			task.delay(1.1, function()
				if btn.Parent then
					btn.Text = "Sao chép"
				end
			end)
		end
	end, false, false)

	local _, rejoinBody = rows.createCollapsibleGroup(section, "VÀO VÀ Ở LẠI", "↻", 2, true)

	rows.createUnderlineInputRow(rejoinBody, "Job ID", "Dán Job ID", "", 1, function(txt)
		targetJobId = string.gsub(txt, "%s+", "")
	end, true)

	rows.createPillButton(rejoinBody, "Vào server đó", "Vào", 2, function()
		if targetJobId ~= "" then
			TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, localPlayer)
		end
	end, false, true)

	rows.createToggleRow(rejoinBody, "Vào lại khi bị kick", autoRejoin, 3, function(v)
		autoRejoin = v
	end, true)

	rows.createToggleRow(rejoinBody, "Auto load script", autoLoad, 4, function(v)
		autoLoad = v
	end, false)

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

	return { section = section }
end

return ServerMod