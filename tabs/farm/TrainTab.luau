--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 10)

local trainActionRemote = Remotes and Remotes:FindFirstChild("TrainAction")
local stateSyncRemote = Remotes and Remotes:FindFirstChild("StateSync")

-- Đổi thành true chỉ khi test thấy server có nhận tham số "Stop" qua TrainAction
local SEND_STOP_SIGNAL = false

local TrainTab = {}

local latestState: { [string]: any } = {}
local stateSyncConnected = false

local function ensureStateSync()
	if stateSyncConnected then
		return
	end
	if stateSyncRemote and stateSyncRemote:IsA("RemoteEvent") then
		stateSyncConnected = true
		stateSyncRemote.OnClientEvent:Connect(function(payload: any)
			if typeof(payload) == "table" then
				latestState = payload
			end
		end)
	end
end

local function formatShort(val: any): string
	local n = tonumber(val)
	if not n then
		return tostring(val or "?")
	end
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp" }
	local idx = 1
	local absN = math.abs(n)
	while absN >= 1000 and idx < #suffixes do
		absN /= 1000
		idx += 1
	end
	if idx == 1 then
		return tostring(math.floor(n))
	end
	local sign = n < 0 and "-" or ""
	return string.format("%s%.2f%s", sign, absN, suffixes[idx])
end

local function getMyStationByAttr(): Model?
	local map = workspace:FindFirstChild("Map")
	local spawnHub = map and map:FindFirstChild("SpawnHub")
	if not spawnHub then
		return nil
	end

	for _, child in ipairs(spawnHub:GetChildren()) do
		if child:IsA("Model")
			and string.find(child.Name, "PlotTrainStation_", 1, true)
			and child:GetAttribute("OwnerUserId") == LocalPlayer.UserId
		then
			return child
		end
	end

	local markers = workspace:FindFirstChild("GalePlotMarkers")
	if not markers then
		return nil
	end

	local myMarker: BasePart? = nil
	for _, child in ipairs(markers:GetChildren()) do
		if child:IsA("BasePart") and child:GetAttribute("UserId") == LocalPlayer.UserId then
			myMarker = child
			break
		end
	end
	if not myMarker then
		return nil
	end

	local bestStation: Model? = nil
	local bestDist = math.huge
	for _, child in ipairs(spawnHub:GetChildren()) do
		if child:IsA("Model") and string.find(child.Name, "PlotTrainStation_", 1, true) then
			local dist = (child:GetPivot().Position - myMarker.Position).Magnitude
			if dist < bestDist then
				bestDist = dist
				bestStation = child
			end
		end
	end
	return bestStation
end

local function getMyTrainTarget(): { stationName: string, targetCFrame: CFrame }?
	local station = getMyStationByAttr()
	if not station then
		return nil
	end

	local pad = station:FindFirstChild("TrainingPad", true)
	local baseCF = (pad and pad:IsA("BasePart")) and pad.CFrame or station:GetPivot()
	return {
		stationName = station.Name,
		targetCFrame = baseCF + Vector3.new(0, 3.2, 0),
	}
end

local function clearCharacterTrainLocks()
	local char = LocalPlayer.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and (char:FindFirstChild("HumanoidRootPart") :: BasePart?)
	if humanoid then
		humanoid.Sit = false
		humanoid.PlatformStand = false
	end
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

local function teleportToTrain(): boolean
	local info = getMyTrainTarget()
	local char = LocalPlayer.Character
	local root = char and (char:FindFirstChild("HumanoidRootPart") :: BasePart?)
	if not info or not root then
		return false
	end

	clearCharacterTrainLocks()
	char:PivotTo(info.targetCFrame)
	return true
end

local function loadFarmModule(ctx: any, relPath: string, fallbackKey: string?): any
	if ctx and type(ctx.loadModule) == "function" then
		local ok, mod = pcall(ctx.loadModule, relPath)
		if ok and type(mod) == "table" then
			return mod
		end
	end
	if fallbackKey and ctx and type(ctx.automation) == "table" and type(ctx.automation[fallbackKey]) == "table" then
		return ctx.automation[fallbackKey]
	end
	return nil
end

function TrainTab.build(parentPage: Instance, ctx: any)
	ensureStateSync()

	local comp = ctx.components
	local state = ctx.state
	local statusPill = ctx.window and ctx.window.statusPill

	local tapMod = loadFarmModule(ctx, "tabs/farm/AutoTapX2.luau", "tapX2")
	local upgradeMod = loadFarmModule(ctx, "tabs/farm/AutoUpgradeTrain.luau", "upgradeTrain")

	local trainSessionId = 0
	local isTrainingActive = false
	local x2LoopToken = 0
	local upgLoopToken = 0

	local function setStatus(text: string)
		if ctx and type(ctx.setHubStatus) == "function" then
			local active = state and state.autoTrainEnabled == true
			ctx.setHubStatus(active and "AUTO TRAIN: ON" or (text or "IDLE"), active)
		elseif statusPill then
			(statusPill :: TextLabel).Text = text
		end
	end

	local function tapX2(force: boolean?): boolean
		if tapMod and type(tapMod.tryAutoTapX2) == "function" then
			local ok, res = pcall(tapMod.tryAutoTapX2, force)
			return ok and res == true
		end
		return false
	end

	local function clickStopNative(): boolean
		if tapMod and type(tapMod.clickNativeStopButton) == "function" then
			local ok, res = pcall(tapMod.clickNativeStopButton)
			return ok and res == true
		end
		return false
	end

	local function tryUpgradeTrain(): boolean
		if upgradeMod and type(upgradeMod.tryUpgrade) == "function" then
			local ok, fired = pcall(upgradeMod.tryUpgrade)
			return ok and fired == true
		end
		return false
	end

	local function readUpgradeInfo(station: Model)
		if upgradeMod and type(upgradeMod.readInfo) == "function" then
			local ok, info = pcall(upgradeMod.readInfo, station)
			if ok then
				return info
			end
		end
		return nil
	end

	local function stopTraining(reason: string?)
		trainSessionId += 1
		state.autoTrainEnabled = false
		isTrainingActive = false

		if SEND_STOP_SIGNAL and trainActionRemote and trainActionRemote:IsA("RemoteEvent") then
			pcall(function()
				trainActionRemote:FireServer("Stop")
			end)
		end

		local stoppedNative = clickStopNative()
		clearCharacterTrainLocks()

		if not stoppedNative then
			local info = getMyTrainTarget()
			local char = LocalPlayer.Character
			if info and char then
				char:PivotTo(info.targetCFrame * CFrame.new(0, 0, 8))
			end
		end

		setStatus(reason or "Đã dừng Auto Train.")
	end

	local function startTraining()
		if isTrainingActive then
			return
		end

		trainSessionId += 1
		local mySession = trainSessionId
		state.autoTrainEnabled = true
		isTrainingActive = true

		local tpOk = teleportToTrain()
		local station = getMyStationByAttr()
		setStatus(tpOk and ("Station: " .. (station and station.Name or "PlotTrainStation_1")) or "Không tìm thấy Plot/Train.")

		task.spawn(function()
			while state.autoTrainEnabled and mySession == trainSessionId do
				local info = getMyTrainTarget()
				local char = LocalPlayer.Character
				local root = char and (char:FindFirstChild("HumanoidRootPart") :: BasePart?)
				if info and root and (root.Position - info.targetCFrame.Position).Magnitude > 8 then
					teleportToTrain()
				end

				if trainActionRemote and trainActionRemote:IsA("RemoteEvent") then
					pcall(function()
						trainActionRemote:FireServer()
					end)
				end

				if state.autoTapX2Enabled then
					tapX2(false)
				end

				task.wait(0.6)
			end

			if mySession == trainSessionId then
				isTrainingActive = false
				clearCharacterTrainLocks()
			end
		end)
	end

	comp.createSectionHeader(parentPage, "01", "TRAIN AUTOMATION", 1)
	local trainCard = comp.createSubGroupCard(parentPage, "ĐIỀU KHIỂN CHÍNH", 2, "Train")

	comp.createRowToggle(trainCard, "Auto Train", false, 2, "Train", function(enabled: boolean)
		if enabled then
			startTraining()
		else
			stopTraining("Đã tắt Auto Train.")
		end
	end)

	comp.createRowToggle(trainCard, "Auto Tap x2", false, 3, "Train", function(enabled: boolean)
		state.autoTapX2Enabled = enabled
		x2LoopToken += 1
		local myToken = x2LoopToken
		if enabled then
			tapX2(true)
			task.spawn(function()
				while state.autoTapX2Enabled and myToken == x2LoopToken do
					tapX2(false)
					task.wait(0.4)
				end
			end)
		end
	end)

	comp.createRowToggle(trainCard, "Auto Upgrade", false, 4, "Train", function(enabled: boolean)
		state.autoUpgradeTrain = enabled
		upgLoopToken += 1
		local myToken = upgLoopToken
		if enabled then
			task.spawn(function()
				while state.autoUpgradeTrain and myToken == upgLoopToken do
					tryUpgradeTrain()
					task.wait(2)
				end
			end)
		end
	end)

	local statusCard = comp.createSubGroupCard(parentPage, "TRẠNG THÁI TRỰC TIẾP", 3, "Train")
	local infoGrid = Instance.new("Frame")
	infoGrid.LayoutOrder = 2
	infoGrid.Size = UDim2.new(1, 0, 0, 52)
	infoGrid.BackgroundTransparency = 1
	infoGrid.Parent = statusCard

	local function makeInfoCell(xScale: number, yOff: number, defaultText: string): TextLabel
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

	local lblStation = makeInfoCell(0, 0, "Station: -")
	local lblUpgrade = makeInfoCell(0.5, 0, "Upgrade: -")
	local lblLv = makeInfoCell(0, 26, "Lv: -")
	local lblStr = makeInfoCell(0.5, 26, "Str: -")

	LocalPlayer.CharacterRemoving:Connect(function()
		if state.autoTrainEnabled or isTrainingActive then
			stopTraining("Nhân vật reset -> đã dừng Train.")
		end
	end)

	task.spawn(function()
		while parentPage.Parent do
			local station = getMyStationByAttr()
			local up = station and readUpgradeInfo(station) or nil
			lblStation.Text = "Station: " .. (station and station.Name or "None")
			lblUpgrade.Text = "Upgrade: " .. (up and (up.levelText .. " (" .. up.priceText .. ")") or "?")
			lblLv.Text = "Lv: " .. tostring(latestState.TrainingLevel or "?")
			lblStr.Text = "Str: " .. formatShort(latestState.Strength)
			task.wait(1.5)
		end
	end)

	return {
		infoCells = { lblStation, lblUpgrade, lblLv, lblStr },
		teleportToTrain = teleportToTrain,
		startTraining = startTraining,
		stopTraining = stopTraining,
	}
end

return TrainTab