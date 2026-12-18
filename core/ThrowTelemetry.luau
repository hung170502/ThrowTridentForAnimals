-- DivineHub/core/ThrowTelemetry.luau
local ThrowTelemetry = {}

local THROW_BASE_POS = Vector3.new(0.0, 2.0, -45.0)
local THROW_SPOT_POS = Vector3.new(0.0, 5.6, -45.0)
local THROW_LOOK_DIR = Vector3.new(0.0, 0.0, -1.0)

function ThrowTelemetry.new(localPlayer, playerGui, remotes, isOwnedFn)
	local self = {
		lastStart = nil :: any,
		lastResolve = nil :: any,
		activeThrowStartedAt = nil :: number?,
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

	local function getHrp(): BasePart?
		local char = localPlayer and localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		return (hrp and hrp:IsA("BasePart")) and hrp or nil
	end

	function self.isSequenceActive(): boolean
		if not localPlayer then
			return false
		end
		return workspace:FindFirstChild("ThrowSequence_" .. localPlayer.Name) ~= nil
	end

	function self.readSpotMetrics()
		local starterArea = workspace:FindFirstChild("StarterArea")
		local crossLine = starterArea and starterArea:FindFirstChild("CrossLine")
		local spotInst = crossLine or starterArea

		local basePos = (crossLine and crossLine:IsA("BasePart")) and crossLine.Position or THROW_BASE_POS
		local spotPos = THROW_SPOT_POS
		local hrp = getHrp()
		local playerDistance = hrp and (spotPos - hrp.Position).Magnitude or nil
		local baseDistance = (spotPos - basePos).Magnitude

		return {
			spotInst = spotInst,
			spotPath = spotInst and spotInst:GetFullName() or "StarterArea.CrossLine",
			isFallback = spotInst == nil,
			requiresTeleport = playerDistance ~= nil and playerDistance > 5,
			basePos = basePos,
			spotPos = spotPos,
			spotCFrame = CFrame.lookAt(spotPos, spotPos + THROW_LOOK_DIR),
			playerDistance = playerDistance,
			baseDistance = baseDistance,
			distance = playerDistance or baseDistance,
			ownedPlot = isOwnedFn == nil or true,
		}
	end

	function self.readPowerSlider()
		local hud = playerGui and playerGui:FindFirstChild("HUD")
		local slider = hud and hud:FindFirstChild("PowerSlider")
		if not slider or not slider:IsA("GuiObject") then
			return { exists = false, visible = false, rawText = "", value = nil }
		end

		local body = slider:FindFirstChild("Body")
		local valLbl = body and body:FindFirstChild("Value")
		local areaLbl = body and body:FindFirstChild("Area")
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
			areaText = (areaLbl and areaLbl:IsA("TextLabel")) and areaLbl.Text or "",
			fillRatio = fillRatio,
			knobRatio = knobRatio,
		}
	end

	function self.readSessionState()
		local slider = self.readPowerSlider()
		return {
			guiExists = slider.exists,
			visible = slider.visible,
			isThrowing = self.activeThrowStartedAt ~= nil or self.isSequenceActive(),
			power = type(self.lastStart) == "table" and tonumber(self.lastStart.Power) or nil,
			foodIndex = type(self.lastStart) == "table" and tonumber(self.lastStart.FoodIndex) or nil,
			saved = type(self.lastStart) == "table" and tonumber(self.lastStart.Saved) or nil,
			superOffer = type(self.lastStart) == "table" and (self.lastStart.SuperOffer == true) or false,
		}
	end

	function self.recordStart(res: any)
		self.activeThrowStartedAt = os.clock()
		self.stats.attempts += 1
		if type(res) == "table" then
			self.lastStart = res
			if res.Ok == true then
				self.stats.started += 1
				self.stats.lastReason = "Started"
			else
				self.stats.lastReason = tostring(res.Reason or "StartFailed")
			end
		end
	end

	function self.recordComplete(res: any)
		if type(res) == "table" then
			if res.Ok == true then
				self.stats.completed += 1
			else
				self.stats.lastReason = tostring(res.Reason or "NoThrow")
			end
		end
	end

	function self.recordResolve(res: any)
		self.activeThrowStartedAt = nil
		if type(res) ~= "table" then
			self.stats.lastReason = "ResolveEmpty"
			return
		end

		self.lastResolve = res
		if res.Ok == true then
			self.stats.resolved += 1
			self.stats.lastReason = "Resolved"
		else
			self.stats.lastReason = tostring(res.Reason or "ResolveFailed")
		end

		if res.Perfect == true then
			self.stats.perfectHits += 1
		end
		if type(res.Distance) == "number" then
			self.stats.lastDistance = res.Distance
			if res.Distance > self.stats.bestDistance then
				self.stats.bestDistance = res.Distance
			end
		end
		if type(res.FlightTime) == "number" then
			self.stats.lastFlightTime = res.FlightTime
		end
		if type(res.DisplayName) == "string" then
			self.stats.lastDisplayName = res.DisplayName
		end
		if type(res.Rarity) == "string" then
			self.stats.lastRarity = res.Rarity
		end
		if type(res.Income) == "number" then
			self.stats.lastIncome = res.Income
		end
		if typeof(res.LandingPosition) == "Vector3" then
			self.stats.lastLanding = res.LandingPosition
		end
	end

	function self.getStatsSnapshot()
		return {
			attempts = self.stats.attempts,
			started = self.stats.started,
			completed = self.stats.completed,
			resolved = self.stats.resolved,
			perfectHits = self.stats.perfectHits,
			bestDistance = self.stats.bestDistance,
			lastDistance = self.stats.lastDistance,
			lastFlightTime = self.stats.lastFlightTime,
			lastDisplayName = self.stats.lastDisplayName,
			lastRarity = self.stats.lastRarity,
			lastIncome = self.stats.lastIncome,
			lastLanding = self.stats.lastLanding,
			lastReason = self.stats.lastReason,
			hasStartRemote = remotes and remotes:FindFirstChild("Throw_Start") ~= nil,
			hasResolveRemote = remotes and remotes:FindFirstChild("Throw_Resolve") ~= nil,
		}
	end

	return self
end

return ThrowTelemetry