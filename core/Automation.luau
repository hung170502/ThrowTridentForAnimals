-- DivineHub/core/Automation.luau
local Automation = {}

local DEFAULT_BASE_POS = Vector3.new(0.0, 2.0, -45.0) -- Workspace.StarterArea
local DEFAULT_THROW_POS = Vector3.new(0.0, 5.6, -45.0) -- Vị trí ThrowSequence_<Player>
local DEFAULT_THROW_LOOK_DIR = Vector3.new(0.0, 0.0, -1.0)

local THROW_SPOT_NAMES = {
	"ThrowSpot",
	"ThrowingSpot",
	"ThrowZone",
	"ThrowArea",
	"ThrowPad",
	"LaunchSpot",
	"ThrowAnchor",
}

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
	local latestBonusToken = nil
	local latestBonusTs = nil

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

	local bonusEvent = remotes and remotes:FindFirstChild("Training_Bonus")
	if bonusEvent and bonusEvent:IsA("RemoteEvent") then
		bonusEvent.OnClientEvent:Connect(function(token, ts)
			latestBonusToken = token
			latestBonusTs = ts
		end)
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
		local ownerObj = inst:FindFirstChild("Owner") or inst:FindFirstChild("OwnerId")
		if ownerObj and ownerObj:IsA("ValueBase") then
			local v = tostring(ownerObj.Value)
			return v == localPlayer.Name or tonumber(v) == localPlayer.UserId
		end
		local plotIdx = inst:GetAttribute("PlotIndex")
		local myPlotIdx = localPlayer:GetAttribute("PlotIndex")
		if plotIdx ~= nil and myPlotIdx ~= nil then
			return tostring(plotIdx) == tostring(myPlotIdx)
		end
		return true
	end

	function self.canTrainSafely(): (boolean, string)
		local myPlotIdx = localPlayer:GetAttribute("PlotIndex")
		if myPlotIdx ~= nil then
			return true, "Plot#" .. tostring(myPlotIdx)
		end
		local plotsFolder = workspace:FindFirstChild("Plots")
		if plotsFolder then
			for _, plot in ipairs(plotsFolder:GetChildren()) do
				if self.isOwnedByLocalPlayer(plot) then
					return true, plot.Name
				end
			end
			return false, "NoOwner"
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
		local leaderstats = localPlayer:FindFirstChild("leaderstats")
		local moneyObj = leaderstats and leaderstats:FindFirstChild("Money")
		if moneyObj and moneyObj:IsA("ValueBase") then
			return self.parseMoney(tostring(moneyObj.Value)) or 0
		end
		return 0
	end

	function self.readUpgradeSign(signName: string)
		local sign = playerGui:FindFirstChild(signName)
		local root = sign and sign:FindFirstChild("Root")
		if not root then
			return nil
		end
		local slotsLbl = root:FindFirstChild("Slots") and root.Slots:FindFirstChild("Text")
		local priceLbl = root:FindFirstChild("Upgrade") and root.Upgrade:FindFirstChild("Label")
		local maxObj = root:FindFirstChild("Max")
		local costText = (priceLbl and priceLbl:IsA("TextLabel")) and self.stripRichText(priceLbl.Text) or ""
		return {
			statText = (slotsLbl and slotsLbl:IsA("TextLabel")) and self.stripRichText(slotsLbl.Text) or "",
			costText = costText,
			costNum = self.parseMoney(costText),
			isMax = (maxObj and maxObj:IsA("GuiObject")) and maxObj.Visible or false,
		}
	end

	function self.invokeRemoteFn(remoteName: string, ...): (boolean, any)
		local rf = remotes and remotes:FindFirstChild(remoteName)
		if not rf or not rf:IsA("RemoteFunction") then
			return false, nil
		end
		local args = { ... }
		return pcall(function()
			return rf:InvokeServer(table.unpack(args))
		end)
	end

	function self.triggerTapBonus()
		if latestBonusToken ~= nil then
			local ok = self.invokeRemoteFn("Training_TapBonus", latestBonusToken, latestBonusTs)
			if ok then
				return true
			end
		end
		local okNoArg = self.invokeRemoteFn("Training_TapBonus")
		return okNoArg == true
	end

	function self.tryUpgrade(signName: string, remoteName: string): boolean
		local info = self.readUpgradeSign(signName)
		if not info or info.isMax or not info.costNum then
			return false
		end
		if self.getMoneyNumber() < info.costNum then
			return false
		end
		local ok = self.invokeRemoteFn(remoteName)
		return ok == true
	end

	function self.readRealTrainSnapshot()
		local leaderstats = localPlayer:FindFirstChild("leaderstats")
		local throwPowerObj = leaderstats and leaderstats:FindFirstChild("Throw Power")
		local moneyObj = leaderstats and leaderstats:FindFirstChild("Money")
		local incomeObj = leaderstats and leaderstats:FindFirstChild("Income")

		local xpBar = playerGui:FindFirstChild("TrainingGui") and playerGui.TrainingGui:FindFirstChild("XPBar")
		local levelLabel = xpBar and xpBar:FindFirstChild("LevelLabel")
		local xpLabel = xpBar and xpBar:FindFirstChild("XPLabel")
		local nextArea = xpBar and xpBar:FindFirstChild("NextArea")
		local nextAreaTitle = nextArea and nextArea:FindFirstChild("AreaCard")
			and nextArea.AreaCard:FindFirstChild("Frame")
			and nextArea.AreaCard.Frame:FindFirstChild("Title")

		local adminEffects = playerGui:FindFirstChild("AdminAbuseEffects")
		local adminTrainMult = adminEffects
			and adminEffects:FindFirstChild("Training")
			and adminEffects.Training:FindFirstChild("Multiplier")

		local isAttrTraining = localPlayer:GetAttribute("Training") == true
		local nextAreaVis = nextArea and nextArea:IsA("GuiObject") and nextArea.Visible or false
		local ownedOk, ownerTag = self.canTrainSafely()

		return {
			isTraining = isAttrTraining,
			ownedOk = ownedOk,
			ownerTag = ownerTag,
			throwPower = throwPowerObj and tostring(throwPowerObj:GetAttribute("Raw") or (throwPowerObj :: StringValue).Value) or "N/A",
			money = moneyObj and tostring((moneyObj :: StringValue).Value) or "$0",
			income = incomeObj and tostring((incomeObj :: StringValue).Value) or "$0/s",
			levelText = (levelLabel and levelLabel:IsA("TextLabel")) and levelLabel.Text or "N/A",
			xpText = (xpLabel and xpLabel:IsA("TextLabel")) and xpLabel.Text or "N/A",
			adminTrain2x = (adminTrainMult and adminTrainMult:IsA("TextLabel")) and adminTrainMult.Text or "1x",
			nextArea = (isAttrTraining or nextAreaVis) and nextAreaTitle and nextAreaTitle:IsA("TextLabel") and nextAreaTitle.Text or "Idle",
			dummy = self.readUpgradeSign("DummyUpgradeSign"),
			plot = self.readUpgradeSign("PlotUpgradeSign"),
		}
	end

	local throwFolder: Folder? = nil
	local function ensureThrowFolder(): Folder?
		if throwFolder and throwFolder.Parent then
			return throwFolder
		end
		local existing = workspace:FindFirstChild("DivineThrowFolder")
		if existing and existing:IsA("Folder") then
			throwFolder = existing
			return throwFolder
		end
		local ok, created = pcall(function()
			local f = Instance.new("Folder")
			f.Name = "DivineThrowFolder"
			f.Parent = workspace

			local anchor = Instance.new("Part")
			anchor.Name = "ThrowSpotAnchor"
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.Transparency = 1
			anchor.Size = Vector3.new(2, 1, 2)
			anchor.Position = DEFAULT_THROW_POS
			anchor.Parent = f

			local baseVal = Instance.new("Vector3Value")
			baseVal.Name = "BasePos"
			baseVal.Value = DEFAULT_BASE_POS
			baseVal.Parent = f

			local spotVal = Instance.new("Vector3Value")
			spotVal.Name = "ThrowSpotPos"
			spotVal.Value = DEFAULT_THROW_POS
			spotVal.Parent = f

			local distVal = Instance.new("NumberValue")
			distVal.Name = "DistanceFromBase"
			distVal.Value = (DEFAULT_THROW_POS - DEFAULT_BASE_POS).Magnitude
			distVal.Parent = f

			return f
		end)
		if ok and typeof(created) == "Instance" then
			throwFolder = created
		end
		return throwFolder
	end

	function self.getThrowFolder(): Folder?
		return ensureThrowFolder()
	end

	local function getActiveThrowSequence(): Instance?
		if not localPlayer then
			return nil
		end
		return workspace:FindFirstChild("ThrowSequence_" .. localPlayer.Name)
	end

	function self.isThrowSequenceActive(): boolean
		return getActiveThrowSequence() ~= nil
	end

	function self.readSuperThrowHUD()
		local gui = playerGui and playerGui:FindFirstChild("SuperThrowHUD")
		local enabled = (gui and gui:IsA("ScreenGui")) and gui.Enabled or false
		local btn = gui and gui:FindFirstChild("SuperThrowButton")
		local body = btn and btn:FindFirstChild("Body")
		local hitArea = body and body:FindFirstChild("HitArea")
		local faceBtn = body and body:FindFirstChild("Face")
		local detailsBtn = btn and btn:FindFirstChild("DetailsButton") and btn.DetailsButton:FindFirstChild("Button")

		return {
			exists = gui ~= nil,
			enabled = enabled,
			hasHitArea = hitArea ~= nil,
			hasFace = faceBtn ~= nil,
			hasDetails = detailsBtn ~= nil,
			hitArea = hitArea,
			faceButton = faceBtn,
			detailsButton = detailsBtn,
		}
	end

	local function findThrowSpotInstance(): Instance?
		local starterArea = workspace:FindFirstChild("StarterArea")
		if starterArea then
			local crossLine = starterArea:FindFirstChild("CrossLine")
			if crossLine and resolvePosition(crossLine) then
				return crossLine
			end
		end

		local roots = {}
		local lpp = workspace:FindFirstChild("LocalPlotProps")
		if lpp then
			table.insert(roots, lpp)
		end

		local plotsFolder = workspace:FindFirstChild("Plots")
		if plotsFolder then
			for _, plot in ipairs(plotsFolder:GetChildren()) do
				if self.isOwnedByLocalPlayer(plot) then
					table.insert(roots, plot)
				end
			end
		end

		for _, root in ipairs(roots) do
			for _, name in ipairs(THROW_SPOT_NAMES) do
				local found = root:FindFirstChild(name, true)
				if found and resolvePosition(found) then
					return found
				end
			end
		end

		return starterArea
	end

	function self.getThrowSpotMetrics()
		local spotInst = findThrowSpotInstance()
		local crossPos = resolvePosition(spotInst)
		local basePos = crossPos or DEFAULT_BASE_POS
		local spotPos = DEFAULT_THROW_POS
		local isFallback = spotInst == nil

		local char = localPlayer and localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local playerPos = (hrp and hrp:IsA("BasePart")) and hrp.Position or nil

		local playerDistance = playerPos and (spotPos - playerPos).Magnitude or nil
		local baseDistance = (spotPos - basePos).Magnitude
		local distance = playerDistance or baseDistance

		local folder = ensureThrowFolder()
		if folder then
			local baseVal = folder:FindFirstChild("BasePos")
			local spotVal = folder:FindFirstChild("ThrowSpotPos")
			local distVal = folder:FindFirstChild("DistanceFromBase")
			local anchor = folder:FindFirstChild("ThrowSpotAnchor")
			if baseVal and baseVal:IsA("Vector3Value") then baseVal.Value = basePos end
			if spotVal and spotVal:IsA("Vector3Value") then spotVal.Value = spotPos end
			if distVal and distVal:IsA("NumberValue") then distVal.Value = baseDistance end
			if anchor and anchor:IsA("Part") then anchor.Position = spotPos end
		end

		return {
			spotInst = spotInst,
			isFallback = isFallback,
			requiresTeleport = playerDistance ~= nil and playerDistance > 5,
			basePos = basePos,
			spotPos = spotPos,
			spotCFrame = CFrame.lookAt(spotPos, spotPos + DEFAULT_THROW_LOOK_DIR),
			playerDistance = playerDistance,
			baseDistance = baseDistance,
			distance = distance,
			folder = folder,
		}
	end

	function self.teleportToThrowSpot(): (boolean, string)
		local metrics = self.getThrowSpotMetrics()
		local char = localPlayer and localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp or not hrp:IsA("BasePart") then
			return false, "Thiếu HumanoidRootPart"
		end

		local cf = metrics.spotCFrame or CFrame.lookAt(metrics.spotPos, metrics.spotPos + DEFAULT_THROW_LOOK_DIR)
		if char:IsA("Model") then
			pcall(function()
				char:PivotTo(cf)
			end)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = cf

		local tag = metrics.spotInst and metrics.spotInst.Name or "StarterArea"
		return true, string.format("TP tới %s (cách %.1f studs)", tag, metrics.distance)
	end

	function self.readThrowMarker()
		local hud = playerGui and playerGui:FindFirstChild("HUD")
		local slider = hud and hud:FindFirstChild("PowerSlider")
		if not slider or not slider:IsA("GuiObject") then
			return { exists = false, visible = false, rawText = "", value = nil }
		end

		local body = slider:FindFirstChild("Body")
		local valLbl = body and body:FindFirstChild("Value")
		local track = body and body:FindFirstChild("Track")
		local fill = track and track:FindFirstChild("Fill")
		local knob = track and track:FindFirstChild("Knob")

		local rawText = (valLbl and valLbl:IsA("TextLabel")) and tostring(valLbl.Text) or ""
		local numVal = tonumber(string.match(rawText, "%-?%d+%.?%d*"))

		local fillRatio = (track and fill and track:IsA("GuiObject") and fill:IsA("GuiObject"))
			and math.clamp(fill.AbsoluteSize.X / math.max(track.AbsoluteSize.X, 1), 0, 1) or nil
		local knobRatio = (track and knob and track:IsA("GuiObject") and knob:IsA("GuiObject"))
			and math.clamp((knob.AbsolutePosition.X + knob.AbsoluteSize.X * 0.5 - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1) or nil

		return {
			exists = true,
			visible = slider.Visible,
			rawText = rawText,
			value = numVal,
			fillRatio = fillRatio,
			knobRatio = knobRatio,
		}
	end

	function self.waitForThrowMarker(targetNum: number, timeoutSec: number?): boolean
		local goal = tonumber(targetNum) or 20
		local deadline = os.clock() + (tonumber(timeoutSec) or 1.5)
		while os.clock() < deadline do
			local m = self.readThrowMarker()
			if m.visible and m.value and m.value >= goal then
				return true
			end
			task.wait(0.05)
		end
		return false
	end

	function self.getThrowSession()
		local mk = self.readThrowMarker()
		local lastStart = throwState.lastStart
		return {
			guiExists = mk.exists,
			visible = mk.visible,
			isThrowing = throwState.activeStartedAt ~= nil or self.isThrowSequenceActive(),
			power = type(lastStart) == "table" and tonumber(lastStart.Power) or nil,
			foodIndex = type(lastStart) == "table" and tonumber(lastStart.FoodIndex) or nil,
			saved = type(lastStart) == "table" and tonumber(lastStart.Saved) or nil,
			superOffer = type(lastStart) == "table" and (lastStart.SuperOffer == true) or false,
		}
	end

	function self.getThrowStats()
		local s = throwState.stats
		return {
			attempts = s.attempts,
			started = s.started,
			completed = s.completed,
			resolved = s.resolved,
			perfectHits = s.perfectHits,
			bestDistance = s.bestDistance,
			lastDistance = s.lastDistance,
			lastFlightTime = s.lastFlightTime,
			lastDisplayName = s.lastDisplayName,
			lastRarity = s.lastRarity,
			lastIncome = s.lastIncome,
			lastLanding = s.lastLanding,
			lastReason = s.lastReason,
		}
	end

	local function applyResolveTelemetry(resolveRes: any): boolean
		local st = throwState.stats
		throwState.lastResolve = resolveRes
		if type(resolveRes) ~= "table" then
			st.lastReason = "ResolveEmpty"
			return false
		end
		if resolveRes.Ok == true then
			st.resolved += 1
			st.lastReason = "Resolved"
		else
			st.lastReason = tostring(resolveRes.Reason or "ResolveFailed")
		end
		if resolveRes.Perfect == true then
			st.perfectHits += 1
		end
		if type(resolveRes.Distance) == "number" then
			st.lastDistance = resolveRes.Distance
			if resolveRes.Distance > st.bestDistance then
				st.bestDistance = resolveRes.Distance
			end
		end
		if type(resolveRes.FlightTime) == "number" then
			st.lastFlightTime = resolveRes.FlightTime
		end
		if type(resolveRes.DisplayName) == "string" then
			st.lastDisplayName = resolveRes.DisplayName
		end
		if type(resolveRes.Rarity) == "string" then
			st.lastRarity = resolveRes.Rarity
		end
		if type(resolveRes.Income) == "number" then
			st.lastIncome = resolveRes.Income
		end
		if typeof(resolveRes.LandingPosition) == "Vector3" then
			st.lastLanding = resolveRes.LandingPosition
		end
		return resolveRes.Ok == true
	end

	function self.stepAutoThrow(targetNum: number?)
		local st = throwState.stats

		if self.isThrowSequenceActive() then
			st.lastReason = "InSequence"
			local okRes, resolveRes = self.invokeRemoteFn("Throw_Resolve")
			if okRes and type(resolveRes) == "table" and resolveRes.Ok == true then
				throwState.activeStartedAt = nil
				applyResolveTelemetry(resolveRes)
				return true
			end
			task.wait(0.5)
			return false
		end

		if throwState.lastRejectedAt > 0 and (os.clock() - throwState.lastRejectedAt) < 1.2 then
			return false
		end

		st.attempts += 1
		throwState.activeStartedAt = os.clock()

		local okStart, startRes = self.invokeRemoteFn("Throw_Start")
		if not okStart or type(startRes) ~= "table" or startRes.Ok == false then
			throwState.activeStartedAt = nil
			throwState.lastRejectedAt = os.clock()
			local reason = (type(startRes) == "table" and startRes.Reason ~= nil)
				and tostring(startRes.Reason)
				or (okStart and "BadTable" or tostring(startRes))
			st.lastReason = reason
			warn("[Automation] Throw_Start rejected:", okStart, reason)
			return false
		end

		throwState.lastRejectedAt = 0
		throwState.lastStart = startRes
		st.started += 1
		st.lastReason = "Started"

		local flightWait = tonumber(startRes.FlightTime)
		if flightWait and flightWait > 0 then
			task.wait(math.clamp(flightWait * 0.35, 0.25, 1.5))
		else
			self.waitForThrowMarker(targetNum or 20, 0.35)
		end

		local okComp, compRes = self.invokeRemoteFn("Throw_Complete")
		if okComp and type(compRes) == "table" then
			if compRes.Ok == true then
				st.completed += 1
			else
				st.lastReason = tostring(compRes.Reason or "NoThrow")
			end
		end

		local okRes, resolveRes = self.invokeRemoteFn("Throw_Resolve")
		throwState.activeStartedAt = nil

		if okRes and type(resolveRes) == "table" then
			return applyResolveTelemetry(resolveRes)
		end

		st.lastReason = "ResolveFailed"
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