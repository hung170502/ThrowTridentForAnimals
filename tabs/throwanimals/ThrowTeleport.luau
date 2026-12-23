--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local ThrowTeleport = {}

export type Config = {
	minDistToTp: number?,
	cooldownSec: number?,
	yOffset: number?,
}

function ThrowTeleport.new(config: Config?)
	local cfg = config or {}
	local minDist = cfg.minDistToTp or 8
	local cooldown = cfg.cooldownSec or 0.8
	local yOffset = cfg.yOffset or 3.2
	local lastTpAt = 0

	local function getLaunchPart(): BasePart?
		local map = Workspace:FindFirstChild("Map")
		local spawnHub = map and map:FindFirstChild("SpawnHub")
		local layout = spawnHub and spawnHub:FindFirstChild("Layout")
		local launchStrip = layout and layout:FindFirstChild("LaunchStrip")
		if not launchStrip then
			return nil
		end

		local golden = launchStrip:FindFirstChild("GoldenLaunchZone")
		if golden and golden:IsA("BasePart") then
			return golden
		end
		local tee = launchStrip:FindFirstChild("TeeStartLine")
		if tee and tee:IsA("BasePart") then
			return tee
		end
		local deck = launchStrip:FindFirstChild("StoneLaunchDeck")
		if deck and deck:IsA("BasePart") then
			return deck
		end
		return nil
	end

	local function getTargetCFrame(): CFrame
		local part = getLaunchPart()
		local basePos = part and part.Position or Vector3.new(0, 24.1, 4.0)
		local targetPos = basePos + Vector3.new(0, yOffset, 0)
		-- Hướng ném là về phía -Z (từ ThrowFoulLine Z=14.6 sang LaunchEdgeTrim Z=-6.4)
		return CFrame.lookAt(targetPos, targetPos + Vector3.new(0, 0, -1))
	end

	local function getHrp(): BasePart?
		local char = Players.LocalPlayer.Character
		if not char then
			return nil
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			return hrp
		end
		return nil
	end

	local function isSafeToTp(): boolean
		local lp = Players.LocalPlayer
		local phase = tostring(lp:GetAttribute("ThrowPhase") or "Idle")
		local serverState = tostring(lp:GetAttribute("ThrowServerState") or "IDLE")
		local inSeq = lp:GetAttribute("InThrowSequence") == true
		if inSeq then
			return false
		end
		return (phase == "Idle" or phase == "") and (serverState == "IDLE" or serverState == "")
	end

	local function isAtLaunch(maxDist: number?): boolean
		local hrp = getHrp()
		if not hrp then
			return false
		end
		local targetPos = getTargetCFrame().Position
		local flatDiff = Vector3.new(hrp.Position.X - targetPos.X, 0, hrp.Position.Z - targetPos.Z)
		return flatDiff.Magnitude <= (maxDist or minDist)
	end

	local function teleportToLaunch(force: boolean?): (boolean, string)
		local now = os.clock()
		if not force and (now - lastTpAt) < cooldown then
			return false, "Cooldown"
		end

		if not force and not isSafeToTp() then
			return false, "Busy in sequence"
		end

		local hrp = getHrp()
		local char = Players.LocalPlayer.Character
		if not hrp or not char then
			return false, "No character"
		end

		local targetCf = getTargetCFrame()
		local flatDiff = Vector3.new(hrp.Position.X - targetCf.Position.X, 0, hrp.Position.Z - targetCf.Position.Z)
		if not force and flatDiff.Magnitude <= minDist then
			return true, "Already at launch"
		end

		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		char:PivotTo(targetCf)
		lastTpAt = now
		return true, string.format("TP -> (%.1f, %.1f, %.1f)", targetCf.Position.X, targetCf.Position.Y, targetCf.Position.Z)
	end

	return {
		getTargetCFrame = getTargetCFrame,
		isSafeToTp = isSafeToTp,
		isAtLaunch = isAtLaunch,
		teleportToLaunch = teleportToLaunch,
	}
end

return ThrowTeleport