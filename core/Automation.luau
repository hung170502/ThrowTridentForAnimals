-- DivineHub/core/Automation.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Automation = {}

local DEFAULT_BASE_POS = Vector3.new(0.0, 2.0, -45.0)
local DEFAULT_THROW_POS = Vector3.new(0.0, 5.6, -45.0)
local DEFAULT_THROW_LOOK_DIR = Vector3.new(0.0, 0.0, -1.0)

local DEFAULT_TRAIN_CFRAME = CFrame.new(
	-27.9956093, 6.04763031, -119.501404,
	-0.831218719, -9.54427364e-08, 0.555945575,
	-1.04412607e-07, 1, 1.55645239e-08,
	-0.555945575, -4.51101982e-08, -0.831218719
)
local DEFAULT_RETURN_CFRAME = CFrame.new(0, 5.7460494, -84.5, -1, 0, 0, 0, 1, 0, 0, 0, -1)

local function resolvePosition(inst: Instance?): Vector3?
	if not inst then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Position
	end
	if inst:IsA("Attachment") then
		return inst.WorldPosition
	end
	if inst:IsA("Model") then
		if inst.PrimaryPart then
			return inst.PrimaryPart.Position
		end
		local ok, cf = pcall(function()
			return inst:GetPivot()
		end)
		if ok and typeof(cf) == "CFrame" then
			return cf.Position
		end
		local part = inst:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.Position
		end
	end
	return nil
end

function Automation.new(localPlayer, playerGui, remotes)
	local self = {}

	local lastBonusProbeAt = 0
	local lastPenUpgradeAt = 0
	local lastPondUpgradeAt = 0
	local lastTrainTpAt = 0

	local customTrainCFrame: CFrame? = nil
	local savedReturnCFrame: CFrame? = nil

	local bonus2xGui = playerGui and playerGui:FindFirstChild("Bonus2xGui")

	local throwState = {
		activeStartedAt = nil :: number?,
		lastRejectedAt = 0 :: number,
		lastStart = nil :: any,
		lastResolve = nil :: any,
		stats = {
			attempts = 0,
			started = 0,
			completed = 0,
			resolved = 0,
			perfectHits = 0,
			bestDistance = 0,
			lastDistance = nil :: number?,
			lastFlightTime = nil :: number?,
			lastDisplayName = "",
			lastRarity = "",
			lastIncome = 0,
			lastLanding = nil :: Vector3?,
			lastReason = "Idle",
		},
	}

	local function findRemote(path: { string }): Instance?
		local cur: Instance? = ReplicatedStorage
		for _, name in ipairs(path) do
			cur = cur and cur:FindFirstChild(name)
		end
		if cur then
			return cur
		end
		if remotes then
			return remotes:FindFirstChild(path[#path])
		end
		return nil
	end

	local trainingBonus2x = findRemote({ "Training", "Bonus2x" })
	local trainingStop = findRemote({ "Training", "Stop" })
	local luckyFishEvent = findRemote({ "LuckyFishActiver" })
	local freeChestEvent = findRemote({ "CoffreGratuit" })
	local penUpgradeEvent = findRemote({ "PenUpgrade", "PenAction" })
	local pondUpgradeEvent = findRemote({ "PondUpgrade", "PondAction" })

	local function fireEvent(inst: Instance?, ...: any): boolean
		if not inst or not inst:IsA("RemoteEvent") then
			return false
		end
		local args = { ... }
		local ok = pcall(function()
			inst:FireServer(table.unpack(args))
		end)
		return ok
	end

	local function getHRP(): BasePart?
		local char = localPlayer and localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		return (hrp and hrp:IsA("BasePart")) and hrp or nil
	end

	local function teleportCharacterTo(cf: CFrame): boolean
		local char = localPlayer and localPlayer.Character
		local hrp = getHRP()
		if not char or not hrp then
			return false
		end
		if char:IsA("Model") then
			pcall(function()
				char:PivotTo(cf)
			end)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = cf
		return true
	end

	local function tryActivateGuiButtons(gui: Instance?, keywords: { string }): boolean
		if not gui then
			return false
		end
		for _, obj in ipairs(gui:GetDescendants()) do
			if obj:IsA("TextButton") or obj:IsA("ImageButton") then
				local nameLower = string.lower(obj.Name)
				local matched = false
				for _, kw in ipairs(keywords) do
					if string.find(nameLower, kw, 1, true) then
						matched = true
						break
					end
				end
				if matched and obj.Visible and obj.Active and typeof(getconnections) == "function" then
					local okConn, conns = pcall(getconnections, obj.MouseButton1Click)
					if okConn and type(conns) == "table" and #conns > 0 then
						for _, c in ipairs(conns) do
							pcall(function()
								c:Fire()
							end)
						end
						return true
					end
				end
			end
		end
		return false
	end

	local function isOwnedInstanceStrict(inst: Instance?): boolean
		if not inst or not localPlayer then
			return false
		end
		local ownerIdAttr = inst:GetAttribute("OwnerId") or inst:GetAttribute("UserId")
		if ownerIdAttr ~= nil then
			return tonumber(ownerIdAttr) == localPlayer.UserId
		end
		local ownerAttr = inst:GetAttribute("Owner")
		if ownerAttr ~= nil then
			return tostring(ownerAttr) == localPlayer.Name or tonumber(ownerAttr) == localPlayer.UserId
		end
		local ownerObj = inst:FindFirstChild("Owner") or inst:FindFirstChild("OwnerId")
		if ownerObj and ownerObj:IsA("ValueBase") then
			local v = tostring(ownerObj.Value)
			return v == localPlayer.Name or tonumber(v) == localPlayer.UserId
		end
		return false
	end

	local function findOwnedTrainingZone(): Instance?
		local map = workspace:FindFirstChild("FishAnEggMap")
		local zonesFolder = map and map:FindFirstChild("TrainingZones")
		if not zonesFolder then
			return nil
		end

		local penIndex = localPlayer and localPlayer:GetAttribute("Pen")
		if penIndex ~= nil then
			local exact = zonesFolder:FindFirstChild("TrainingZone" .. tostring(penIndex))
			if exact then
				return exact
			end
		end

		for _, child in ipairs(zonesFolder:GetChildren()) do
			if isOwnedInstanceStrict(child) then
				return child
			end
		end

		return nil
	end

	local function findOwnedPenOrPlot(): Instance?
		local penIndex = localPlayer and localPlayer:GetAttribute("Pen")
		local searchRoots = {
			workspace:FindFirstChild("FishAnEggMap"),
			workspace:FindFirstChild("Plots"),
			workspace:FindFirstChild("Pens"),
		}

		for _, root in ipairs(searchRoots) do
			if root then
				for _, child in ipairs(root:GetDescendants()) do
					local nameLower = string.lower(child.Name)
					if not string.find(nameLower, "cell", 1, true)
						and (child:IsA("Model") or child:IsA("Folder"))
						and isOwnedInstanceStrict(child)
					then
						return child
					end
				end
			end
		end

		if penIndex ~= nil then
			local key1 = "pen" .. tostring(penIndex)
			local key2 = "pen_" .. tostring(penIndex)
			for _, root in ipairs(searchRoots) do
				if root then
					for _, child in ipairs(root:GetDescendants()) do
						if child:IsA("Model") or child:IsA("Folder") then
							local nameLower = string.lower(child.Name)
							if nameLower == key1 or nameLower == key2 then
								return child
							end
						end
					end
				end
			end
		end

		return nil
	end

	local function getBonus2xRemaining(): number?
		if not localPlayer then
			return nil
		end
		local fin = tonumber(localPlayer:GetAttribute("Bonus2xFin"))
		if not fin then
			return nil
		end
		return fin - workspace:GetServerTimeNow()
	end

	function self.getBonus2xState()
		local rem = getBonus2xRemaining()
		local guiVisible = false
		if bonus2xGui and bonus2xGui:IsA("ScreenGui") then
			guiVisible = bonus2xGui.Enabled == true
		end
		return {
			remaining = rem,
			active = (rem ~= nil and rem > 0) or false,
			guiVisible = guiVisible,
		}
	end

	function self.setTrainCFrame(cf: CFrame?)
		customTrainCFrame = cf
	end

	function self.getOwnedTrainCFrame(): (CFrame, string)
		if customTrainCFrame then
			return customTrainCFrame, "Custom"
		end

		local zone = findOwnedTrainingZone()
		if zone then
			local targetInst: Instance = zone
			for _, d in ipairs(zone:GetDescendants()) do
				if d:IsA("BasePart") and d:FindFirstChildWhichIsA("TouchTransmitter", true) then
					targetInst = d
					break
				end
			end
			local pos = resolvePosition(targetInst) or resolvePosition(zone)
			if pos then
				local targetPos = Vector3.new(pos.X, math.max(pos.Y + 2.9, 6.0), pos.Z)
				local lookCf = (targetInst:IsA("BasePart") and targetInst.CFrame)
					or (zone:IsA("Model") and zone:GetPivot())
					or CFrame.new(pos)
				local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = lookCf:GetComponents()
				return CFrame.new(targetPos.X, targetPos.Y, targetPos.Z, r00, r01, r02, r10, r11, r12, r20, r21, r22), zone.Name
			end
		end

		local owned = findOwnedPenOrPlot()
		if owned then
			for _, d in ipairs(owned:GetDescendants()) do
				if d:IsA("BasePart") or d:IsA("Model") then
					local n = string.lower(d.Name)
					if string.find(n, "train", 1, true) or string.find(n, "tread", 1, true) or string.find(n, "pad", 1, true) then
						local pos = resolvePosition(d)
						if pos then
							return CFrame.new(pos + Vector3.new(0, 3, 0)), owned.Name .. "." .. d.Name
						end
					end
				end
			end

			local basePos = resolvePosition(owned)
			if basePos then
				return CFrame.new(basePos + Vector3.new(0, 3, 0)), owned.Name
			end
		end

		return DEFAULT_TRAIN_CFRAME, "FallbackCFrame"
	end

	function self.getTrainCFrame(): CFrame
		local cf = self.getOwnedTrainCFrame()
		return cf
	end

	function self.captureReturnPosition(): boolean
		if not localPlayer or localPlayer:GetAttribute("Training") == true then
			return false
		end
		local hrp = getHRP()
		if not hrp then
			return false
		end
		savedReturnCFrame = hrp.CFrame
		return true
	end

	function self.isOwnedByLocalPlayer(inst: Instance?): boolean
		if not inst or not localPlayer then
			return false
		end
		local ownerIdAttr = inst:GetAttribute("OwnerId") or inst:GetAttribute("UserId")
		if ownerIdAttr ~= nil then
			return tonumber(ownerIdAttr) == localPlayer.UserId
		end
		local ownerAttr = inst:GetAttribute("Owner")
		if ownerAttr ~= nil then
			return tostring(ownerAttr) == localPlayer.Name or tonumber(ownerAttr) == localPlayer.UserId
		end
		return true
	end

	function self.canTrainSafely(): (boolean, string)
		if not localPlayer then
			return false, "NoPlayer"
		end
		if localPlayer:GetAttribute("EnPeche") == true then
			return false, "EnPeche"
		end
		local pondLv = localPlayer:GetAttribute("PondLevel")
		local penLv = localPlayer:GetAttribute("PenLevel")
		if pondLv ~= nil or penLv ~= nil then
			return true, string.format("Pond%s/Pen%s", tostring(pondLv or 0), tostring(penLv or 0))
		end
		return true, "OwnerOK"
	end

	function self.stripRichText(str: string): string
		return (string.gsub(str, "<[^>]+>", ""))
	end

	function self.parseMoney(rawText: string?): number?
		if not rawText or rawText == "" then
			return nil
		end
		local cleaned = string.gsub(self.stripRichText(rawText), "[$,/s%s]", "")
		local numStr, suffix = string.match(cleaned, "^([%d%.]+)([KkMmBbTt]?)$")
		local val = tonumber(numStr)
		if not val then
			return nil
		end
		local mults = {
			K = 1e3, k = 1e3,
			M = 1e6, m = 1e6,
			B = 1e9, b = 1e9,
			T = 1e12, t = 1e12,
		}
		return val * (suffix and mults[suffix] or 1)
	end

	function self.getMoneyNumber(): number
		local leaderstats = localPlayer and localPlayer:FindFirstChild("leaderstats")
		local moneyObj = leaderstats and (leaderstats:FindFirstChild("Money/s") or leaderstats:FindFirstChild("Money"))
		if moneyObj and moneyObj:IsA("ValueBase") then
			return self.parseMoney(tostring(moneyObj.Value)) or 0
		end
		return 0
	end

	function self.readUpgradeSign(signName: string)
		local sign = playerGui and playerGui:FindFirstChild(signName)
		if not sign then
			return nil
		end
		local maxObj = sign:FindFirstChild("Max", true)
		return {
			statText = sign.Name,
			costText = "",
			costNum = nil,
			isMax = (maxObj and maxObj:IsA("GuiObject")) and maxObj.Visible or false,
		}
	end

	function self.invokeRemoteFn(remoteName: string, ...): (boolean, any)
		if remoteName == "Training_Stop" then
			return self.stopTraining()
		elseif remoteName == "Training_Start" then
			return self.startTraining()
		elseif remoteName == "Training_TapBonus" or remoteName == "Training_Bonus2x" then
			return self.triggerTapBonus(), nil
		elseif remoteName == "LuckyFish" then
			return fireEvent(luckyFishEvent, ...), nil
		elseif remoteName == "FreeChest" then
			return fireEvent(freeChestEvent, ...), nil
		end

		local rf = remotes and remotes:FindFirstChild(remoteName)
		if rf and rf:IsA("RemoteFunction") then
			local args = { ... }
			return pcall(function()
				return rf:InvokeServer(table.unpack(args))
			end)
		end
		if rf and rf:IsA("RemoteEvent") then
			return fireEvent(rf, ...), nil
		end
		return false, nil
	end

	function self.startTraining(): (boolean, string)
		local okSafe, reason = self.canTrainSafely()
		if not okSafe then
			return false, "Blocked:" .. tostring(reason)
		end
		if localPlayer and localPlayer:GetAttribute("Training") == true then
			return true, "AlreadyTraining"
		end

		local hrp = getHRP()
		if not hrp then
			return false, "MissingHRP"
		end

		local now = os.clock()
		if (now - lastTrainTpAt) < 2.5 then
			return false, "TpCooldown"
		end
		lastTrainTpAt = now

		if not savedReturnCFrame then
			savedReturnCFrame = hrp.CFrame
		end

		local targetCf, targetTag = self.getOwnedTrainCFrame()
		if not teleportCharacterTo(targetCf) then
			return false, "TeleportFailed"
		end

		task.delay(0.4, function()
			if not localPlayer or localPlayer:GetAttribute("Training") == true then
				return
			end
			local curHrp = getHRP()
			if curHrp and (curHrp.Position - targetCf.Position).Magnitude > 15 then
				warn("[DivineHub] Train TP bị kéo lệch (tag=" .. tostring(targetTag) .. "), thử lại DEFAULT_TRAIN_CFRAME")
				teleportCharacterTo(DEFAULT_TRAIN_CFRAME)
			end
		end)

		return true, "TeleportedTo:" .. targetTag
	end

	function self.stopTraining(): (boolean, string)
		local fired = fireEvent(trainingStop)
		local returnCf = savedReturnCFrame or DEFAULT_RETURN_CFRAME
		local moved = teleportCharacterTo(returnCf)
		savedReturnCFrame = nil

		if fired and moved then
			return true, "FiredStopAndReturn"
		elseif moved then
			return true, "ReturnedOnly"
		end
		return fired, fired and "FiredStop" or "MissingStop"
	end

	function self.triggerTapBonus(): (boolean, string)
		if not localPlayer or localPlayer:GetAttribute("EnPeche") == true then
			return false, "EnPeche"
		end
		if localPlayer:GetAttribute("Training") ~= true then
			return false, "NotTraining"
		end

		local rem = getBonus2xRemaining()
		if rem ~= nil and rem > 1.0 then
			return false, string.format("BonusActive:%.1fs", rem)
		end

		local now = os.clock()
		if (now - lastBonusProbeAt) < 2.0 then
			return false, "Cooldown"
		end
		lastBonusProbeAt = now

		if trainingBonus2x and trainingBonus2x:IsA("RemoteEvent") then
			local ok = fireEvent(trainingBonus2x)
			if ok then
				return true, "FiredBonus2x"
			end
		end

		if bonus2xGui and tryActivateGuiButtons(bonus2xGui, { "tape", "bonus", "2x", "claim", "btn" }) then
			return true, "ClickedBonus2xGui"
		end

		return false, "MissingBonus2x"
	end

	function self.tryUpgrade(signName: string, remoteName: string): (boolean, string)
		local now = os.clock()

		if remoteName == "PenAction" then
			if (now - lastPenUpgradeAt) < 2.0 then
				return false, "PenCooldown"
			end
			lastPenUpgradeAt = now
			local ok = fireEvent(penUpgradeEvent)
			if ok then
				return true, "FiredPenAction"
			end
		elseif remoteName == "PondAction" then
			if (now - lastPondUpgradeAt) < 2.0 then
				return false, "PondCooldown"
			end
			lastPondUpgradeAt = now
			local ok = fireEvent(pondUpgradeEvent)
			if ok then
				return true, "FiredPondAction"
			end
		end

		local sign = playerGui and playerGui:FindFirstChild(signName)
		if sign and tryActivateGuiButtons(sign, { "upgrade", "buy", "lev", "plus", "btn" }) then
			return true, "ClickedSign:" .. signName
		end

		return false, "UnknownUpgrade"
	end

	function self.readRealTrainSnapshot()
		local leaderstats = localPlayer and localPlayer:FindFirstChild("leaderstats")
		local powerObj = leaderstats and (leaderstats:FindFirstChild("Power") or leaderstats:FindFirstChild("Throw Power"))
		local moneyObj = leaderstats and (leaderstats:FindFirstChild("Money/s") or leaderstats:FindFirstChild("Money"))

		local isAttrTraining = localPlayer and (localPlayer:GetAttribute("Training") == true) or false
		local isFishing = localPlayer and (localPlayer:GetAttribute("EnPeche") == true) or false
		local since = localPlayer and tonumber(localPlayer:GetAttribute("TrainingSince")) or 0
		local elapsed = (since > 0) and math.max(0, math.floor(workspace:GetServerTimeNow() - since)) or 0
		local pondLv = localPlayer and tostring(localPlayer:GetAttribute("PondLevel") or "?") or "?"
		local penLv = localPlayer and tostring(localPlayer:GetAttribute("PenLevel") or "?") or "?"
		local luckyActive = localPlayer and tostring(localPlayer:GetAttribute("LuckyFishActif") or false) or "false"
		local rebirthReady = localPlayer and tostring(localPlayer:GetAttribute("RebirthReady") or false) or "false"

		local bonusRem = getBonus2xRemaining()
		local bonusText = bonusRem and string.format("%.1fs", math.max(0, bonusRem)) or "N/A"

		local ownedOk, ownerTag = self.canTrainSafely()

		return {
			isTraining = isAttrTraining,
			isFishing = isFishing,
			ownedOk = ownedOk,
			ownerTag = ownerTag,
			throwPower = powerObj and tostring((powerObj :: any).Value) or "N/A",
			money = moneyObj and tostring((moneyObj :: any).Value) or "$0/s",
			income = tostring(elapsed) .. "s",
			levelText = "Pond " .. pondLv .. " / Pen " .. penLv,
			xpText = isFishing and "Fishing" or (isAttrTraining and "Training" or "Idle"),
			adminTrain2x = "2x:" .. bonusText .. " | Lucky:" .. luckyActive,
			nextArea = "RebirthReady:" .. rebirthReady,
			dummy = self.readUpgradeSign("UpgradeSign_Pen1"),
			plot = self.readUpgradeSign("UpgradeSign_Pond1"),
		}
	end

	-- Stub Throw API giữ tương thích với init.luau & ThrowTab.luau
	function self.getThrowFolder()
		return workspace:FindFirstChild("FishAnEggMap")
	end

	function self.isThrowSequenceActive()
		return false
	end

	function self.readSuperThrowHUD()
		return { exists = false, enabled = false }
	end

	function self.getThrowSpotMetrics()
		local spawnInst = workspace:FindFirstChild("FishAnEggMap")
			and workspace.FishAnEggMap:FindFirstChild("Ground")
			and workspace.FishAnEggMap.Ground:FindFirstChild("Spawn")
		local pos = resolvePosition(spawnInst) or DEFAULT_THROW_POS
		return {
			spotInst = spawnInst,
			isFallback = spawnInst == nil,
			requiresTeleport = false,
			basePos = DEFAULT_BASE_POS,
			spotPos = pos,
			spotCFrame = CFrame.lookAt(pos, pos + DEFAULT_THROW_LOOK_DIR),
			playerDistance = 0,
			baseDistance = 0,
			distance = 0,
		}
	end

	function self.teleportToThrowSpot()
		local m = self.getThrowSpotMetrics()
		if not teleportCharacterTo(m.spotCFrame) then
			return false, "Thiếu HumanoidRootPart"
		end
		return true, "TP tới Spawn"
	end

	function self.readThrowMarker()
		return { exists = false, visible = false, rawText = "", value = nil }
	end

	function self.waitForThrowMarker()
		return false
	end

	function self.getThrowSession()
		return { guiExists = false, visible = false, isThrowing = false }
	end

	function self.getThrowStats()
		return throwState.stats
	end

	function self.stepAutoThrow()
		return false
	end

	self.throw = {
		getFolder = self.getThrowFolder,
		getMetrics = self.getThrowSpotMetrics,
		teleport = self.teleportToThrowSpot,
		readMarker = self.readThrowMarker,
		waitMarker = self.waitForThrowMarker,
		readSession = self.getThrowSession,
		getStats = self.getThrowStats,
		isSequenceActive = self.isThrowSequenceActive,
		readSuperHUD = self.readSuperThrowHUD,
		step = self.stepAutoThrow,
	}

	return self
end

return Automation