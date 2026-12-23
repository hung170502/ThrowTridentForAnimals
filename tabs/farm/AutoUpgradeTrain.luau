--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 10)
local upgradeTrainingRemote = Remotes and Remotes:FindFirstChild("UpgradeTraining")

export type TrainUpgradeInfo = {
	stationName: string,
	levelText: string,
	priceText: string,
	canAfford: boolean,
	clickDetector: ClickDetector?,
	prompt: ProximityPrompt?,
}

local AutoUpgradeTrain = {}

local activeToken = 0
local isRunning = false
local lastAttemptAt = 0

local function getMyStation(): Model?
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

function AutoUpgradeTrain.readInfo(station: Model?): TrainUpgradeInfo?
	local st = station or getMyStation()
	if not st then
		return nil
	end

	local signPlate = st:FindFirstChild("TrainUpgradeSign", true)
	local plate = signPlate and signPlate:FindFirstChild("TrainSignPlate")
	local gui = plate and plate:FindFirstChild("UpgradeGui_Front")
	if not gui or not plate then
		return nil
	end

	local title = gui:FindFirstChild("Title") :: TextLabel?
	local price = gui:FindFirstChild("Price") :: TextLabel?
	local actionBtn = gui:FindFirstChild("ActionBtn")
	local afford = actionBtn and actionBtn:GetAttribute("_AffordState")

	local clickInst = plate:FindFirstChild("TrainUpgrade")
	local promptInst = plate:FindFirstChild("GaleUpgradeTrain")

	return {
		stationName = st.Name,
		levelText = title and title.Text or "?",
		priceText = price and price.Text or "?",
		canAfford = afford == "GREEN",
		clickDetector = (clickInst and clickInst:IsA("ClickDetector")) and clickInst or nil,
		prompt = (promptInst and promptInst:IsA("ProximityPrompt")) and promptInst or nil,
	}
end

function AutoUpgradeTrain.tryUpgrade(cooldown: number?): (boolean, string)
	local cd = tonumber(cooldown) or 1.2
	local now = os.clock()
	if (now - lastAttemptAt) < cd then
		return false, "COOLDOWN"
	end

	local info = AutoUpgradeTrain.readInfo(nil)
	if not info then
		return false, "NO_SIGN"
	end
	if not info.canAfford then
		return false, "NOT_AFFORD"
	end

	lastAttemptAt = now
	local fired = false

	if upgradeTrainingRemote and upgradeTrainingRemote:IsA("RemoteEvent") then
		local ok = pcall(function()
			upgradeTrainingRemote:FireServer()
		end)
		fired = ok or fired
	end

	local clickFn = (fireclickdetector :: any)
	local promptFn = (fireproximityprompt :: any)
	if info.clickDetector and type(clickFn) == "function" then
		pcall(clickFn, info.clickDetector)
		fired = true
	elseif info.prompt and type(promptFn) == "function" then
		pcall(promptFn, info.prompt)
		fired = true
	end

	return fired, info.levelText
end

function AutoUpgradeTrain.stopLoop()
	activeToken += 1
	isRunning = false
end

function AutoUpgradeTrain.startLoop(interval: number?, isEnabledFn: (() -> boolean)?, onResult: ((ok: boolean, reason: string) -> ())?)
	AutoUpgradeTrain.stopLoop()
	activeToken += 1
	local myToken = activeToken
	isRunning = true

	local waitSec = math.max(0.5, tonumber(interval) or 2)

	task.spawn(function()
		while isRunning and myToken == activeToken do
			if isEnabledFn and not isEnabledFn() then
				break
			end
			local ok, reason = AutoUpgradeTrain.tryUpgrade(math.max(0.8, waitSec * 0.6))
			if onResult then
				pcall(onResult, ok, reason)
			end
			task.wait(waitSec)
		end
		if myToken == activeToken then
			isRunning = false
		end
	end)
end

function AutoUpgradeTrain.isRunning(): boolean
	return isRunning
end

return AutoUpgradeTrain
