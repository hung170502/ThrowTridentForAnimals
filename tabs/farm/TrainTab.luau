-- DivineHub/tabs/farm/TrainTab.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local TrainTab = {}

local function getTrainingRemotes()
	local trainingFolder = ReplicatedStorage:FindFirstChild("Training")
	return {
		stopEvent = trainingFolder and trainingFolder:FindFirstChild("Stop"),
		bonus2xEvent = trainingFolder and trainingFolder:FindFirstChild("Bonus2x"),
		luckyFishEvent = ReplicatedStorage:FindFirstChild("LuckyFishActiver"),
		freeChestEvent = ReplicatedStorage:FindFirstChild("CoffreGratuit"),
		penUpgradeEvent = ReplicatedStorage:FindFirstChild("PenUpgrade")
			and ReplicatedStorage.PenUpgrade:FindFirstChild("PenAction"),
		pondUpgradeEvent = ReplicatedStorage:FindFirstChild("PondUpgrade")
			and ReplicatedStorage.PondUpgrade:FindFirstChild("PondAction"),
	}
end

local function safeFireEvent(remote: Instance?, ...: any)
	if not remote or not remote:IsA("RemoteEvent") then
		return false
	end
	local args = { ... }
	local ok = pcall(function()
		remote:FireServer(unpack(args))
	end)
	return ok
end

function TrainTab.build(parentPage, ctx)
	local comp = ctx.components
	local state = ctx.state
	local auto = ctx.automation
	local statusPill = ctx.window.statusPill
	local remotes = getTrainingRemotes()

	comp.createSectionHeader(parentPage, "01", "TRAIN AUTOMATION", 1)
	local trainCard = comp.createSubGroupCard(parentPage, "ĐIỀU KHIỂN CHÍNH", 2, "Train")

	comp.createRowToggle(trainCard, "Auto Train", false, 2, "Train", function(enabled)
		state.autoTrainEnabled = enabled
		if statusPill then
			statusPill.Text = enabled and "• Auto Train: ON" or "• Auto Train: OFF"
		end

		if enabled then
			local isFishing = LocalPlayer:GetAttribute("EnPeche") == true
			local okOwner = (auto and type(auto.canTrainSafely) == "function")
				and auto.canTrainSafely()
				or (not isFishing)

			if okOwner then
				if auto and type(auto.captureReturnPosition) == "function" then
					pcall(auto.captureReturnPosition)
				end
				if auto and type(auto.startTraining) == "function" then
					local okStart, reason = auto.startTraining()
					if statusPill and reason then
						statusPill.Text = okStart and "• Auto Train: TP" or ("• Auto Train: " .. tostring(reason))
					end
				elseif auto and type(auto.invokeRemoteFn) == "function" then
					pcall(auto.invokeRemoteFn, "Training_Start")
				end
			else
				state.autoTrainEnabled = false
				if statusPill then
					statusPill.Text = "• Auto Train: PAUSED (EnPeche)"
				end
			end
		else
			if auto and type(auto.stopTraining) == "function" then
				pcall(auto.stopTraining)
			elseif not safeFireEvent(remotes.stopEvent) and auto and type(auto.invokeRemoteFn) == "function" then
				pcall(auto.invokeRemoteFn, "Training_Stop")
			end
		end
	end)

	comp.createRowToggle(trainCard, "Auto Tap x2", true, 3, "Train", function(enabled)
		state.autoTapX2Enabled = enabled
		if enabled and LocalPlayer:GetAttribute("Training") == true then
			safeFireEvent(remotes.bonus2xEvent)
		end
	end)

	comp.createRowToggle(trainCard, "Auto Upgrade", false, 4, "Train", function(enabled)
		state.autoUpgradeAll = enabled
		if enabled and auto and type(auto.setAutoUpgrade) == "function" then
			pcall(auto.setAutoUpgrade, true)
		end
	end)

	local statusCard = comp.createSubGroupCard(parentPage, "TRẠNG THÁI TRỰC TIẾP", 3, "Train")
	local infoGrid = Instance.new("Frame")
	infoGrid.LayoutOrder = 2
	infoGrid.Size = UDim2.new(1, 0, 0, 76)
	infoGrid.BackgroundTransparency = 1
	infoGrid.Parent = statusCard

	local function makeInfoCell(xScale: number, yOff: number, defaultText: string)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(0.5, -6, 0, 22)
		l.Position = UDim2.new(xScale, xScale > 0 and 6 or 0, 0, yOff)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.Gotham
		l.TextSize = 12
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = Color3.fromRGB(220, 226, 238)
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Text = defaultText
		l.Parent = infoGrid
		return l
	end

	local lblLv = makeInfoCell(0, 0, "Pond/Pen: -")
	local lblPower = makeInfoCell(0.5, 0, "Power: -")
	local lblMoney = makeInfoCell(0, 26, "Money/s: -")
	local lblOwner = makeInfoCell(0.5, 26, "Train/Fish: -")
	local lblDummy = makeInfoCell(0, 52, "LuckyFish: -")
	local lblPlot = makeInfoCell(0.5, 52, "RebirthReady: -")

	return {
		infoCells = { lblLv, lblPower, lblMoney, lblOwner, lblDummy, lblPlot },
		lblLv = lblLv,
		lblPower = lblPower,
		lblMoney = lblMoney,
		lblOwner = lblOwner,
		lblDummy = lblDummy,
		lblPlot = lblPlot,
		remotes = remotes,
	}
end

return TrainTab