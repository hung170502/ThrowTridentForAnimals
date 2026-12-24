--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ThrowTab = {}

export type MountDeps = {
	ctx: { [string]: any }?,
	state: { [string]: any }?,
	page: Instance?,
	parent: Instance?,
	card: any?,
	loader: ((string) -> any)?,
	modules: {
		ThrowTeleport: any?,
		DigGreenSkillCheck: any?,
		RevealHandler: any?,
		AutoThrow: any?,
	}?,
}

type DigResult = {
	hit: boolean,
	note: string,
	hitCount: number,
	lastDeg: number?,
}

local function normalizeDeg(deg: number): number
	local r = deg % 360
	if r < 0 then
		r += 360
	end
	return r
end

local function getNodeDeg(center: Vector2, node: GuiObject?): number?
	if not node or not node.Visible then
		return nil
	end
	local p = node.AbsolutePosition + node.AbsoluteSize * 0.5
	return normalizeDeg(math.deg(math.atan2(p.X - center.X, -(p.Y - center.Y))))
end

local function isAngleInArc(deg: number, startDeg: number, endDeg: number): boolean
	local d = normalizeDeg(deg)
	local s = normalizeDeg(startDeg)
	local e = normalizeDeg(endDeg)
	if s <= e then
		return d >= s and d <= e
	end
	return d >= s or d <= e
end

local function fireGuiButton(btn: GuiButton?): boolean
	if not btn or not btn.Visible then
		return false
	end
	local firesignalFn = (firesignal :: any)
	if type(firesignalFn) ~= "function" then
		return false
	end
	local fired = false
	if btn.Activated then
		fired = pcall(firesignalFn, btn.Activated) or fired
	end
	if btn.MouseButton1Click then
		fired = pcall(firesignalFn, btn.MouseButton1Click) or fired
	end
	return fired
end

local function resolveHostContainer(raw: any): GuiObject?
	if typeof(raw) == "Instance" and raw:IsA("GuiObject") then
		return raw
	end
	if type(raw) == "table" then
		for _, key in ipairs({ "content", "body", "container", "card", "frame" }) do
			local candidate = raw[key]
			if typeof(candidate) == "Instance" and candidate:IsA("GuiObject") then
				return candidate
			end
		end
	end
	return nil
end

local function formatMMSS(sec: number): string
	local s = math.max(0, math.floor(sec))
	local m = math.floor(s / 60)
	local r = s % 60
	return string.format("%02d:%02d", m, r)
end

local function createTeleportController(minDistToTp: number, cooldownSec: number, yOffset: number)
	local lastTpAt = 0

	local function getLaunchPart(): BasePart?
		local map = Workspace:FindFirstChild("Map")
		local spawnHub = map and map:FindFirstChild("SpawnHub")
		local layout = spawnHub and spawnHub:FindFirstChild("Layout")
		local launchStrip = layout and layout:FindFirstChild("LaunchStrip")
		if not launchStrip then
			return nil
		end

		for _, name in ipairs({ "GoldenLaunchZone", "TeeStartLine", "StoneLaunchDeck" }) do
			local part = launchStrip:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				return part
			end
		end
		return nil
	end

	local function getTargetCFrame(): CFrame
		local part = getLaunchPart()
		local basePos = part and part.Position or Vector3.new(0, 24.1, 4.0)
		local targetPos = basePos + Vector3.new(0, yOffset, 0)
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
		return flatDiff.Magnitude <= (maxDist or minDistToTp)
	end

	local function teleportToLaunch(force: boolean?): (boolean, string)
		local now = os.clock()
		if not force and (now - lastTpAt) < cooldownSec then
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
		if not force and flatDiff.Magnitude <= minDistToTp then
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

local function createDigController(state: { [string]: any })
	local localPlayer = Players.LocalPlayer
	local lastSpaceAt = 0
	local spaceReleaseScheduled = false
	local hitCount = 0
	local lastHitDeg: number? = nil
	local lastNote = "Dig ready"
	local renderConn: RBXScriptConnection? = nil
	local active = false

	local function sendVirtualSpaceFast(reason: string, cooldown: number): boolean
		if os.clock() - lastSpaceAt < cooldown then
			return false
		end
		local okVim, vim = pcall(function()
			return game:GetService("VirtualInputManager")
		end)
		if not (okVim and vim) then
			return false
		end

		local okDown = pcall(function()
			vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
		end)
		if not okDown then
			return false
		end

		lastSpaceAt = os.clock()
		lastNote = reason
		if not spaceReleaseScheduled then
			spaceReleaseScheduled = true
			task.delay(0.025, function()
				spaceReleaseScheduled = false
				pcall(function()
					vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
				end)
			end)
		end
		return true
	end

	local function step(): DigResult
		if state.autoDigSpace == false then
			return { hit = false, note = lastNote, hitCount = hitCount, lastDeg = lastHitDeg }
		end

		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		local circleGui = playerGui and playerGui:FindFirstChild("SimpleBounceCircleUI")
		local sideways = circleGui and (circleGui:FindFirstChild("SidewaysCircle") :: GuiObject?)
		if not (sideways and sideways.Visible) then
			return { hit = false, note = lastNote, hitCount = hitCount, lastDeg = lastHitDeg }
		end

		local needle = sideways:FindFirstChild("Needle") :: GuiObject?
		local seamA = sideways:FindFirstChild("SeamA") :: GuiObject?
		local seamB = sideways:FindFirstChild("SeamB") :: GuiObject?
		if not (needle and needle.Visible and seamA and seamB) then
			return { hit = false, note = lastNote, hitCount = hitCount, lastDeg = lastHitDeg }
		end

		local center = sideways.AbsolutePosition + sideways.AbsoluteSize * 0.5
		local needleDeg = getNodeDeg(center, needle)
		local seamADeg = getNodeDeg(center, seamA)
		local seamBDeg = getNodeDeg(center, seamB)
		if not needleDeg or not seamADeg or not seamBDeg then
			return { hit = false, note = lastNote, hitCount = hitCount, lastDeg = lastHitDeg }
		end

		local pad = tonumber(localPlayer:GetAttribute("DigGreenPad")) or 3
		local lead = tonumber(localPlayer:GetAttribute("DigGreenLeadDeg")) or 0
		local startDeg = normalizeDeg(seamADeg - pad)
		local endDeg = normalizeDeg(seamBDeg - lead + pad)

		if isAngleInArc(needleDeg, startDeg, endDeg) then
			local reason = string.format("Hit %.0f° [%.0f°..%.0f°]", needleDeg, seamADeg, seamBDeg)
			local fired = sendVirtualSpaceFast(reason, 0.35)
			if fired then
				hitCount += 1
				lastHitDeg = needleDeg
			end
			return { hit = fired, note = lastNote, hitCount = hitCount, lastDeg = lastHitDeg }
		end

		lastNote = string.format("Needle %.0f° [%.0f°..%.0f°]", needleDeg, seamADeg, seamBDeg)
		return { hit = false, note = lastNote, hitCount = hitCount, lastDeg = lastHitDeg }
	end

	local function stop()
		active = false
		if renderConn then
			renderConn:Disconnect()
			renderConn = nil
		end
	end

	local function start()
		if active then
			return
		end
		active = true
		renderConn = RunService.RenderStepped:Connect(function()
			if not active or state.autoThrowEnabled ~= true or state.autoDigSpace == false then
				return
			end
			local phase = tostring(localPlayer:GetAttribute("ThrowPhase") or "")
			local serverState = tostring(localPlayer:GetAttribute("ThrowServerState") or "")
			if phase == "Digging" or serverState == "DIGGING" then
				step()
			end
		end)
	end

	return {
		start = start,
		stop = stop,
		step = step,
		getStats = function()
			return hitCount, lastHitDeg
		end,
		getLastNote = function()
			return lastNote
		end,
		destroy = stop,
	}
end

local function createRevealController(state: { [string]: any })
	local lastCrackAt = 0

	local function tryHandle(): (boolean, string)
		if state.autoCrackReveal == false then
			return false, "Reveal auto disabled"
		end
		if os.clock() - lastCrackAt < 0.22 then
			return false, "Reveal cooldown"
		end

		local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
		local revealGui = playerGui and playerGui:FindFirstChild("GaleOddsRevealUI")
		local catcher = revealGui and revealGui:FindFirstChild("RevealDismissCatcher")
		if catcher and catcher:IsA("GuiButton") and catcher.Visible then
			if fireGuiButton(catcher) then
				lastCrackAt = os.clock()
				return true, "Dismissed Reveal"
			end
		end

		local cam = Workspace.CurrentCamera
		local okVim, vim = pcall(function()
			return game:GetService("VirtualInputManager")
		end)
		if okVim and vim and cam then
			local x = cam.ViewportSize.X * 0.5
			local y = cam.ViewportSize.Y * 0.55
			local okSend = pcall(function()
				vim:SendMouseButtonEvent(x, y, 0, true, game, 1)
				task.wait(0.08)
				vim:SendMouseButtonEvent(x, y, 0, false, game, 1)
			end)
			if okSend then
				lastCrackAt = os.clock()
				return true, "Cracking Reveal"
			end
		end

		return false, "Reveal waiting"
	end

	return {
		tryHandle = tryHandle,
	}
end

function ThrowTab.mount(deps: MountDeps)
	local safeDeps = deps or {}
	local state = safeDeps.state or {}
	local ctx = safeDeps.ctx

	if state.autoCrackReveal == nil then state.autoCrackReveal = true end
	if state.autoDigSpace == nil then state.autoDigSpace = true end
	if state.autoTeleportToLaunch == nil then state.autoTeleportToLaunch = true end
	if state.autoPerfectCharge == nil then state.autoPerfectCharge = true end
	if type(state.perfectChargeSec) ~= "number" then state.perfectChargeSec = 0.9 end

	-- State xoay vòng ưu tiên giữa Throw & Train
	if state.priorityRotateEnabled == nil then state.priorityRotateEnabled = false end
	if type(state.priorityRotateMode) ~= "string" then state.priorityRotateMode = "Throw + Train" end
	if type(state.prioritySwitchMode) ~= "string" then state.prioritySwitchMode = "Hẹn giờ" end
	if type(state.priorityThrowMinutes) ~= "number" then state.priorityThrowMinutes = 5 end
	if type(state.priorityTrainMinutes) ~= "number" then state.priorityTrainMinutes = 5 end

	local localPlayer = Players.LocalPlayer
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local requestThrowRemote = remotes and remotes:FindFirstChild("RequestThrow")
	local throwStartedRemote = remotes and remotes:FindFirstChild("ThrowStarted")
	local finishThrowRemote = remotes and remotes:FindFirstChild("FinishThrowSequence")
	local submitDigRemote = remotes and remotes:FindFirstChild("SubmitDigResult")

	local tp = createTeleportController(8, 0.8, 3.2)
	local dig = createDigController(state)
	local reveal = createRevealController(state)

	local sessionId = 0
	local rotateSessionId = 0
	local lastClickAt = 0
	local lastReleaseAt = 0
	local chargingStartedAt = 0
	local lastChargingPhase = ""
	local chargeReleasedInCycle = false
	local lastEventNote = "Ready"
	local connections: { RBXScriptConnection } = {}
	local statusLbl: TextLabel? = nil
	local holdLbl: TextLabel? = nil
	local repaintThrowFn: (() -> ())? = nil

	-- UI refs cho Xoay vòng ưu tiên
	local curValLbl: TextLabel? = nil
	local afterValLbl: TextLabel? = nil
	local nextValLbl: TextLabel? = nil
	local activeRotateTarget: string = "--"
	local nextRotateTarget: string = "--"
	local rotateEndsAt: number = 0

	local function getHoldSec(): number
		local val = tonumber(state.perfectChargeSec) or 0.9
		val = math.clamp(math.floor(val * 100 + 0.5) / 100, 0.15, 5.0)
		state.perfectChargeSec = val
		return val
	end

	local function refreshHoldLabel()
		if holdLbl then
			holdLbl.Text = string.format("Hold: %.2fs", getHoldSec())
		end
	end

	local function setStatus(text: string)
		lastEventNote = text
		if ctx and type(ctx.setHubStatus) == "function" then
			pcall(ctx.setHubStatus, text)
		end
	end

	local function log(msg: string)
		if ctx and type(ctx.log) == "function" then
			pcall(ctx.log, "[Throw] " .. msg)
		end
	end

	local function getNowSec(): number
		local ok, t = pcall(function()
			return Workspace:GetServerTimeNow()
		end)
		if ok and type(t) == "number" and t > 0 then
			return t
		end
		return os.time()
	end

	local function getSnapshot()
		local phase = tostring(localPlayer:GetAttribute("ThrowPhase") or "Idle")
		local serverState = tostring(localPlayer:GetAttribute("ThrowServerState") or "IDLE")
		local inSeq = localPlayer:GetAttribute("InThrowSequence") == true
		local unlockAt = tonumber(localPlayer:GetAttribute("ThrowUnlockAt")) or 0
		local totalThrows = tonumber(localPlayer:GetAttribute("TotalThrows")) or 0
		local waitLeft = math.max(0, unlockAt - getNowSec())
		local isIdle = (not inSeq)
			and (phase == "Idle" or phase == "")
			and (serverState == "IDLE" or serverState == "")
			and (waitLeft <= 0.05)

		return {
			phase = phase,
			serverState = serverState,
			inSeq = inSeq,
			waitLeft = waitLeft,
			totalThrows = totalThrows,
			isIdle = isIdle,
		}
	end

	local function sendVirtualClick(): boolean
		if os.clock() - lastClickAt < 0.7 then
			return false
		end
		local cam = Workspace.CurrentCamera
		local okVim, vim = pcall(function()
			return game:GetService("VirtualInputManager")
		end)
		if not (okVim and vim and cam) then
			return false
		end
		local x = cam.ViewportSize.X * 0.5
		local y = cam.ViewportSize.Y * 0.5
		local okSend = pcall(function()
			vim:SendMouseButtonEvent(x, y, 0, true, game, 1)
			task.wait(0.05)
			vim:SendMouseButtonEvent(x, y, 0, false, game, 1)
		end)
		if okSend then
			lastClickAt = os.clock()
			setStatus("Sent MouseButton1")
			return true
		end
		return false
	end

	local function releaseChargeThrow(): boolean
		if os.clock() - lastReleaseAt < 0.9 then
			return false
		end
		local okVim, vim = pcall(function()
			return game:GetService("VirtualInputManager")
		end)
		local cam = Workspace.CurrentCamera
		if not (okVim and vim) then
			return false
		end
		local ok = pcall(function()
			if cam then
				local x = cam.ViewportSize.X * 0.5
				local y = cam.ViewportSize.Y * 0.5
				vim:SendMouseButtonEvent(x, y, 0, false, game, 1)
			end
			task.wait(0.05)
			vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
			task.wait(0.04)
			vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
		end)
		if ok then
			lastReleaseAt = os.clock()
			setStatus("Released Charge (Space)")
			return true
		end
		return false
	end

	local function triggerThrowOnce(): boolean
		if sendVirtualClick() then
			return true
		end
		if state.allowRemoteFallback and requestThrowRemote and requestThrowRemote:IsA("RemoteEvent") then
			local ok = pcall(function()
				requestThrowRemote:FireServer()
			end)
			if ok then
				setStatus("Fired RequestThrow")
				return true
			end
		end
		setStatus("No trigger fired")
		return false
	end

	local function bindRemote(remote: Instance?, label: string)
		if remote and remote:IsA("RemoteEvent") then
			table.insert(connections, remote.OnClientEvent:Connect(function()
				setStatus(label)
			end))
		end
	end

	bindRemote(throwStartedRemote, "ThrowStarted")
	bindRemote(finishThrowRemote, "FinishThrowSequence")
	bindRemote(submitDigRemote, "DigSubmitted")

	local function resetChargeCycle()
		chargingStartedAt = 0
		lastChargingPhase = ""
		chargeReleasedInCycle = false
	end

	local function stop()
		sessionId += 1
		state.autoThrowEnabled = false
		resetChargeCycle()
		dig.stop()
		setStatus("Throw stopped")
		if repaintThrowFn then
			repaintThrowFn()
		end
	end

	local function start()
		sessionId += 1
		local mySession = sessionId
		state.autoThrowEnabled = true
		resetChargeCycle()

		dig.start()
		log("AutoThrow started")
		if repaintThrowFn then
			repaintThrowFn()
		end

		task.spawn(function()
			while state.autoThrowEnabled == true and mySession == sessionId do
				local snap = getSnapshot()

				if snap.phase == "Revealing" or snap.serverState == "REVEALING" then
					resetChargeCycle()
					local _, note = reveal.tryHandle()
					setStatus("THROW: " .. note)
					task.wait(0.18)
				elseif snap.waitLeft > 0.1 then
					resetChargeCycle()
					setStatus(string.format("THROW: Wait %.1fs", snap.waitLeft))
					task.wait(math.min(0.5, snap.waitLeft))
				elseif snap.phase == "Charging" or snap.serverState == "ON_TEE" then
					if lastChargingPhase ~= "Charging" then
						lastChargingPhase = "Charging"
						chargingStartedAt = os.clock()
						chargeReleasedInCycle = false
					end
					local targetHold = (state.autoPerfectCharge ~= false) and getHoldSec() or 0.9
					local elapsed = os.clock() - chargingStartedAt
					if not chargeReleasedInCycle and elapsed >= targetHold then
						if releaseChargeThrow() then
							chargeReleasedInCycle = true
						end
					end
					setStatus(string.format("THROW: Charging %.2f/%.2fs", math.min(elapsed, targetHold), targetHold))
					task.wait(0.05)
				elseif snap.phase == "Digging" or snap.serverState == "DIGGING" then
					resetChargeCycle()
					setStatus("THROW: " .. dig.getLastNote())
					task.wait(0.05)
				elseif snap.isIdle then
					resetChargeCycle()
					if state.autoTeleportToLaunch and not tp.isAtLaunch(10) then
						local okTp, noteTp = tp.teleportToLaunch(false)
						setStatus("THROW: " .. noteTp)
						task.wait(okTp and 0.25 or 0.5)
					else
						triggerThrowOnce()
						task.wait(0.8)
					end
				else
					task.wait(0.35)
				end
			end
		end)
	end

	-- Logic Xoay vòng ưu tiên (Throw <-> Train)
	local function setTrainEnabled(on: boolean)
		state.autoTrainEnabled = on
		if ctx and type(ctx.setAutoTrain) == "function" then
			pcall(ctx.setAutoTrain, on)
		end
	end

	local function getRotationQueue(): { string }
		local mode = state.priorityRotateMode
		if mode == "Chỉ Throw" then
			return { "Throw" }
		elseif mode == "Chỉ Train" then
			return { "Train" }
		end
		return { "Throw", "Train" }
	end

	local function getDurationSec(target: string): number
		if state.prioritySwitchMode == "Mỗi ngày" then
			return 60 * 60
		end
		local mins = (target == "Train")
			and (tonumber(state.priorityTrainMinutes) or 5)
			or (tonumber(state.priorityThrowMinutes) or 5)
		return math.max(1, math.floor(mins + 0.5)) * 60
	end

	local function applyRotateTarget(target: string)
		if target == "Throw" then
			setTrainEnabled(false)
			if state.autoThrowEnabled ~= true then
				start()
			end
		elseif target == "Train" then
			if state.autoThrowEnabled == true then
				stop()
			end
			setTrainEnabled(true)
		end
		if repaintThrowFn then
			repaintThrowFn()
		end
	end

	local function updateRotateHeader()
		if curValLbl then
			curValLbl.Text = activeRotateTarget
		end
		if nextValLbl then
			nextValLbl.Text = nextRotateTarget
		end
		if afterValLbl then
			if state.priorityRotateEnabled and rotateEndsAt > 0 then
				afterValLbl.Text = formatMMSS(rotateEndsAt - os.clock())
			else
				afterValLbl.Text = "--"
			end
		end
	end

	local function stopRotation()
		rotateSessionId += 1
		state.priorityRotateEnabled = false
		activeRotateTarget = "--"
		nextRotateTarget = "--"
		rotateEndsAt = 0
		updateRotateHeader()
	end

	local function startRotation()
		rotateSessionId += 1
		local myRot = rotateSessionId
		state.priorityRotateEnabled = true

		task.spawn(function()
			local idx = 1
			while state.priorityRotateEnabled and myRot == rotateSessionId do
				local q = getRotationQueue()
				if idx > #q then
					idx = 1
				end
				local cur = q[idx]
				local nxt = (#q > 1) and q[(idx % #q) + 1] or cur
				local dur = getDurationSec(cur)

				activeRotateTarget = cur
				nextRotateTarget = nxt
				rotateEndsAt = os.clock() + dur
				applyRotateTarget(cur)
				updateRotateHeader()

				while state.priorityRotateEnabled and myRot == rotateSessionId and os.clock() < rotateEndsAt do
					updateRotateHeader()
					task.wait(0.5)
				end
				idx += 1
			end
		end)
	end

	local function refreshTelemetry()
		local hits, lastDeg = dig.getStats()
		local snap = getSnapshot()
		if statusLbl then
			statusLbl.Text = string.format(
				"Phase: %s | Hits: %d%s | %s",
				snap.phase,
				hits,
				lastDeg and string.format(" (%.0f°)", lastDeg) or "",
				lastEventNote
			)
		end
		updateRotateHeader()
		return {
			hits = hits,
			lastDeg = lastDeg,
			note = lastEventNote,
			snapshot = snap,
		}
	end

	local host = resolveHostContainer(safeDeps.card)
		or resolveHostContainer(ctx and ctx.stealCard)
		or resolveHostContainer(safeDeps.page)
		or resolveHostContainer(safeDeps.parent)
		or resolveHostContainer(ctx and (ctx.stealPage or (ctx.pages and ctx.pages.Steal)))

	if host then
		if host:IsA("GuiObject") and host.AutomaticSize == Enum.AutomaticSize.None then
			host.AutomaticSize = Enum.AutomaticSize.Y
		end

		local pal = (ctx and ctx.theme and type(ctx.theme.getActivePalette) == "function")
			and ctx.theme.getActivePalette(state)
			or nil
		local bgBtn = (pal and typeof(pal.BgControl) == "Color3") and pal.BgControl or Color3.fromRGB(38, 42, 62)
		local bgCard = (pal and typeof(pal.BgCard) == "Color3") and pal.BgCard or Color3.fromRGB(28, 31, 46)
		local lineCol = (pal and typeof(pal.Line) == "Color3") and pal.Line or Color3.fromRGB(54, 60, 86)
		local accent = (pal and typeof(pal.Accent) == "Color3") and pal.Accent or Color3.fromRGB(145, 140, 255)
		local textCol = (pal and typeof(pal.Text) == "Color3") and pal.Text or Color3.fromRGB(238, 241, 255)
		local mutedCol = (pal and typeof(pal.Muted) == "Color3") and pal.Muted or Color3.fromRGB(152, 160, 192)

		local holder = Instance.new("Frame")
		holder.Name = "DivineAutoThrowMain"
		holder.Size = UDim2.new(1, 0, 0, 0)
		holder.AutomaticSize = Enum.AutomaticSize.Y
		holder.BackgroundTransparency = 1
		holder.LayoutOrder = 50
		holder.Parent = host

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 6)
		pad.PaddingBottom = UDim.new(0, 6)
		pad.Parent = holder

		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 8)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = holder

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 18)
		lbl.BackgroundTransparency = 1
		lbl.Text = "Phase: Idle | Hits: 0 | Ready"
		lbl.TextColor3 = mutedCol
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.LayoutOrder = 1
		lbl.Parent = holder
		statusLbl = lbl

		-- Helper: Hàng công tắc gạt (Toggle switch) thay cho nút button
		local function makeToggleRow(
			title: string,
			getter: () -> boolean,
			setter: (boolean) -> (),
			order: number,
			parentObj: Instance?
		)
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 32)
			row.BackgroundTransparency = 1
			row.LayoutOrder = order
			row.Parent = parentObj or holder

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Size = UDim2.new(1, -56, 1, 0)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Text = title
			titleLbl.TextColor3 = textCol
			titleLbl.Font = Enum.Font.GothamMedium
			titleLbl.TextSize = 13
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.Parent = row

			local switch = Instance.new("TextButton")
			switch.Size = UDim2.fromOffset(44, 24)
			switch.Position = UDim2.new(1, -44, 0.5, -12)
			switch.BackgroundColor3 = bgBtn
			switch.BorderSizePixel = 0
			switch.Text = ""
			switch.AutoButtonColor = false
			switch.Parent = row

			local swCorner = Instance.new("UICorner")
			swCorner.CornerRadius = UDim.new(1, 0)
			swCorner.Parent = switch

			local swStroke = Instance.new("UIStroke")
			swStroke.Color = lineCol
			swStroke.Thickness = 1
			swStroke.Parent = switch

			local knob = Instance.new("Frame")
			knob.Size = UDim2.fromOffset(18, 18)
			knob.Position = UDim2.fromOffset(3, 3)
			knob.BackgroundColor3 = Color3.fromRGB(235, 238, 255)
			knob.BorderSizePixel = 0
			knob.Parent = switch

			local knobCorner = Instance.new("UICorner")
			knobCorner.CornerRadius = UDim.new(1, 0)
			knobCorner.Parent = knob

			local function paint()
				local on = getter()
				switch.BackgroundColor3 = on and accent or Color3.fromRGB(24, 26, 38)
				swStroke.Color = on and accent or lineCol
				knob.Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
				knob.BackgroundColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(175, 180, 215)
			end
			paint()

			switch.MouseButton1Click:Connect(function()
				setter(not getter())
				paint()
			end)
			return paint
		end

		-- Các dòng Toggle chính của Auto Throw
		repaintThrowFn = makeToggleRow("Auto Throw", function() return state.autoThrowEnabled == true end, function(v)
			if v then start() else stop() end
		end, 2)
		makeToggleRow("Auto Perfect (+20)", function() return state.autoPerfectCharge ~= false end, function(v)
			state.autoPerfectCharge = v
		end, 3)
		makeToggleRow("Auto Dig Green", function() return state.autoDigSpace ~= false end, function(v)
			state.autoDigSpace = v
		end, 4)
		makeToggleRow("Auto Crack Reveal", function() return state.autoCrackReveal ~= false end, function(v)
			state.autoCrackReveal = v
		end, 5)
		makeToggleRow("Auto TP Launch", function() return state.autoTeleportToLaunch ~= false end, function(v)
			state.autoTeleportToLaunch = v
		end, 6)

		-- Hàng căn thời gian nhả lực
		local calRow = Instance.new("Frame")
		calRow.Size = UDim2.new(1, 0, 0, 30)
		calRow.BackgroundTransparency = 1
		calRow.LayoutOrder = 7
		calRow.Parent = holder

		local function makeCalBtn(text: string, xScale: number, widthScale: number, delta: number?)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(widthScale, 0, 1, 0)
			b.Position = UDim2.new(xScale, 0, 0, 0)
			b.BackgroundColor3 = bgBtn
			b.BorderSizePixel = 0
			b.Text = text
			b.TextColor3 = textCol
			b.Font = Enum.Font.GothamMedium
			b.TextSize = 12
			b.Parent = calRow
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = b
			if delta then
				b.MouseButton1Click:Connect(function()
					state.perfectChargeSec = getHoldSec() + delta
					refreshHoldLabel()
				end)
			end
			return b
		end

		makeCalBtn("-0.05s", 0, 0.24, -0.05)
		local holdBtn = makeCalBtn(string.format("Hold: %.2fs", getHoldSec()), 0.26, 0.48, nil)
		holdLbl = holdBtn
		makeCalBtn("+0.05s", 0.76, 0.24, 0.05)

		-- Hàng thao tác nhanh
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 30)
		row.BackgroundTransparency = 1
		row.LayoutOrder = 8
		row.Parent = holder

		local function makeAction(text: string, xScale: number, cb: () -> ())
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0.49, 0, 1, 0)
			b.Position = UDim2.new(xScale, 0, 0, 0)
			b.BackgroundColor3 = bgBtn
			b.BorderSizePixel = 0
			b.Text = text
			b.TextColor3 = textCol
			b.Font = Enum.Font.GothamMedium
			b.TextSize = 12
			b.Parent = row
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = b
			b.MouseButton1Click:Connect(cb)
		end

		makeAction("Throw Once", 0, triggerThrowOnce)
		makeAction("TP Launch", 0.51, function()
			local ok, note = tp.teleportToLaunch(true)
			setStatus("THROW: " .. note)
			if not ok and statusLbl then
				statusLbl.Text = "TP fail: " .. note
			end
		end)

		-- ==============================================================
		-- KHỐI XOAY VÒNG ƯU TIÊN (GIỐNG ẢNH MẪU)
		-- ==============================================================
		local rotCard = Instance.new("Frame")
		rotCard.Name = "PriorityRotationCard"
		rotCard.Size = UDim2.new(1, 0, 0, 0)
		rotCard.AutomaticSize = Enum.AutomaticSize.Y
		rotCard.BackgroundColor3 = bgCard
		rotCard.BorderSizePixel = 0
		rotCard.LayoutOrder = 9
		rotCard.Parent = holder

		local rotCorner = Instance.new("UICorner")
		rotCorner.CornerRadius = UDim.new(0, 10)
		rotCorner.Parent = rotCard

		local rotStroke = Instance.new("UIStroke")
		rotStroke.Color = lineCol
		rotStroke.Thickness = 1
		rotStroke.Parent = rotCard

		local rotPad = Instance.new("UIPadding")
		rotPad.PaddingTop = UDim.new(0, 10)
		rotPad.PaddingBottom = UDim.new(0, 10)
		rotPad.PaddingLeft = UDim.new(0, 10)
		rotPad.PaddingRight = UDim.new(0, 10)
		rotPad.Parent = rotCard

		local rotList = Instance.new("UIListLayout")
		rotList.Padding = UDim.new(0, 8)
		rotList.SortOrder = Enum.SortOrder.LayoutOrder
		rotList.Parent = rotCard

		local rotHeader = Instance.new("Frame")
		rotHeader.Size = UDim2.new(1, 0, 0, 22)
		rotHeader.BackgroundTransparency = 1
		rotHeader.LayoutOrder = 1
		rotHeader.Parent = rotCard

		local rotIconBg = Instance.new("Frame")
		rotIconBg.Size = UDim2.fromOffset(22, 22)
		rotIconBg.BackgroundColor3 = bgBtn
		rotIconBg.BorderSizePixel = 0
		rotIconBg.Parent = rotHeader
		local rotIconCorner = Instance.new("UICorner")
		rotIconCorner.CornerRadius = UDim.new(0, 6)
		rotIconCorner.Parent = rotIconBg

		local rotIconTxt = Instance.new("TextLabel")
		rotIconTxt.Size = UDim2.fromScale(1, 1)
		rotIconTxt.BackgroundTransparency = 1
		rotIconTxt.Text = "↻"
		rotIconTxt.TextColor3 = accent
		rotIconTxt.Font = Enum.Font.GothamBold
		rotIconTxt.TextSize = 13
		rotIconTxt.Parent = rotIconBg

		local rotTitle = Instance.new("TextLabel")
		rotTitle.Size = UDim2.new(1, -30, 1, 0)
		rotTitle.Position = UDim2.fromOffset(30, 0)
		rotTitle.BackgroundTransparency = 1
		rotTitle.Text = "XOAY VÒNG ƯU TIÊN"
		rotTitle.TextColor3 = textCol
		rotTitle.Font = Enum.Font.GothamBold
		rotTitle.TextSize = 12
		rotTitle.TextXAlignment = Enum.TextXAlignment.Left
		rotTitle.Parent = rotHeader

		local topLine = Instance.new("Frame")
		topLine.Size = UDim2.new(1, 0, 0, 1)
		topLine.BackgroundColor3 = lineCol
		topLine.BorderSizePixel = 0
		topLine.LayoutOrder = 2
		topLine.Parent = rotCard

		-- 3 cột: HIỆN TẠI | ĐỔI SAU | TIẾP THEO
		local statsRow = Instance.new("Frame")
		statsRow.Size = UDim2.new(1, 0, 0, 42)
		statsRow.BackgroundTransparency = 1
		statsRow.LayoutOrder = 3
		statsRow.Parent = rotCard

		local function makeStatCol(caption: string, glyph: string, xScale: number): TextLabel
			local col = Instance.new("Frame")
			col.Size = UDim2.new(0.32, 0, 1, 0)
			col.Position = UDim2.new(xScale, 0, 0, 0)
			col.BackgroundTransparency = 1
			col.Parent = statsRow

			local bar = Instance.new("Frame")
			bar.Size = UDim2.new(0, 2, 0.72, 0)
			bar.Position = UDim2.new(0, 0, 0.14, 0)
			bar.BackgroundColor3 = accent
			bar.BorderSizePixel = 0
			bar.Parent = col

			local badge = Instance.new("Frame")
			badge.Size = UDim2.fromOffset(22, 22)
			badge.Position = UDim2.new(0, 8, 0.5, -11)
			badge.BackgroundColor3 = bgBtn
			badge.BorderSizePixel = 0
			badge.Parent = col
			local bCorner = Instance.new("UICorner")
			bCorner.CornerRadius = UDim.new(1, 0)
			bCorner.Parent = badge

			local bTxt = Instance.new("TextLabel")
			bTxt.Size = UDim2.fromScale(1, 1)
			bTxt.BackgroundTransparency = 1
			bTxt.Text = glyph
			bTxt.TextColor3 = accent
			bTxt.Font = Enum.Font.GothamBold
			bTxt.TextSize = 11
			bTxt.Parent = badge

			local cap = Instance.new("TextLabel")
			cap.Size = UDim2.new(1, -36, 0, 14)
			cap.Position = UDim2.fromOffset(36, 4)
			cap.BackgroundTransparency = 1
			cap.Text = caption
			cap.TextColor3 = mutedCol
			cap.Font = Enum.Font.GothamBold
			cap.TextSize = 9
			cap.TextXAlignment = Enum.TextXAlignment.Left
			cap.Parent = col

			local val = Instance.new("TextLabel")
			val.Size = UDim2.new(1, -36, 0, 18)
			val.Position = UDim2.fromOffset(36, 18)
			val.BackgroundTransparency = 1
			val.Text = "--"
			val.TextColor3 = textCol
			val.Font = Enum.Font.GothamBold
			val.TextSize = 12
			val.TextXAlignment = Enum.TextXAlignment.Left
			val.Parent = col
			return val
		end

		curValLbl = makeStatCol("HIỆN TẠI", "↻", 0)
		afterValLbl = makeStatCol("ĐỔI SAU", "◷", 0.34)
		nextValLbl = makeStatCol("TIẾP THEO", "◷", 0.68)

		local function makeDivider(order: number)
			local d = Instance.new("Frame")
			d.Size = UDim2.new(1, 0, 0, 1)
			d.BackgroundColor3 = lineCol
			d.BorderSizePixel = 0
			d.LayoutOrder = order
			d.Parent = rotCard
		end

		makeToggleRow("Xoay vòng ưu tiên", function()
			return state.priorityRotateEnabled == true
		end, function(v)
			if v then
				startRotation()
			else
				stopRotation()
			end
		end, 4, rotCard)
		makeDivider(5)

		local function makePillCycleRow(labelText: string, options: { string }, getVal: () -> string, setVal: (string) -> (), order: number)
			local r = Instance.new("Frame")
			r.Size = UDim2.new(1, 0, 0, 30)
			r.BackgroundTransparency = 1
			r.LayoutOrder = order
			r.Parent = rotCard

			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(0.46, 0, 1, 0)
			t.BackgroundTransparency = 1
			t.Text = labelText
			t.TextColor3 = textCol
			t.Font = Enum.Font.GothamMedium
			t.TextSize = 13
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Parent = r

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0.50, 0, 0, 26)
			btn.Position = UDim2.new(0.50, 0, 0.5, -13)
			btn.BackgroundColor3 = bgBtn
			btn.BorderSizePixel = 0
			btn.TextColor3 = textCol
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 12
			btn.Text = getVal() .. "   ▾"
			btn.Parent = r
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = btn
			local st = Instance.new("UIStroke")
			st.Color = lineCol
			st.Thickness = 1
			st.Parent = btn

			btn.MouseButton1Click:Connect(function()
				local cur = getVal()
				local idx = 1
				for i, opt in ipairs(options) do
					if opt == cur then
						idx = i
						break
					end
				end
				local nxt = options[(idx % #options) + 1]
				setVal(nxt)
				btn.Text = nxt .. "   ▾"
			end)
		end

		makePillCycleRow(
			"Xoay vòng giữa",
			{ "Throw + Train", "Chỉ Throw", "Chỉ Train" },
			function() return state.priorityRotateMode end,
			function(v) state.priorityRotateMode = v end,
			6
		)
		makeDivider(7)

		makePillCycleRow(
			"Chuyển",
			{ "Hẹn giờ", "Mỗi ngày" },
			function() return state.prioritySwitchMode end,
			function(v) state.prioritySwitchMode = v end,
			8
		)
		makeDivider(9)

		-- Thanh kéo Slider kiểu hình thoi + pill "5 min"
		local function makeMinuteSliderRow(
			labelText: string,
			getMin: () -> number,
			setMin: (number) -> (),
			order: number
		)
			local minVal, maxVal = 1, 60
			local r = Instance.new("Frame")
			r.Size = UDim2.new(1, 0, 0, 30)
			r.BackgroundTransparency = 1
			r.LayoutOrder = order
			r.Parent = rotCard

			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(0.40, 0, 1, 0)
			t.BackgroundTransparency = 1
			t.Text = labelText
			t.TextColor3 = textCol
			t.Font = Enum.Font.GothamMedium
			t.TextSize = 12
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Parent = r

			local track = Instance.new("TextButton")
			track.Size = UDim2.new(0.40, 0, 0, 4)
			track.Position = UDim2.new(0.41, 0, 0.5, -2)
			track.BackgroundColor3 = bgBtn
			track.BorderSizePixel = 0
			track.Text = ""
			track.AutoButtonColor = false
			track.Parent = r
			local trCorner = Instance.new("UICorner")
			trCorner.CornerRadius = UDim.new(1, 0)
			trCorner.Parent = track

			local fill = Instance.new("Frame")
			fill.Size = UDim2.new(0, 0, 1, 0)
			fill.BackgroundColor3 = accent
			fill.BorderSizePixel = 0
			fill.Parent = track
			local fCorner = Instance.new("UICorner")
			fCorner.CornerRadius = UDim.new(1, 0)
			fCorner.Parent = fill

			local thumbOuter = Instance.new("Frame")
			thumbOuter.Size = UDim2.fromOffset(14, 14)
			thumbOuter.AnchorPoint = Vector2.new(0.5, 0.5)
			thumbOuter.Position = UDim2.new(0, 0, 0.5, 0)
			thumbOuter.Rotation = 45
			thumbOuter.BackgroundColor3 = Color3.fromRGB(240, 242, 255)
			thumbOuter.BorderSizePixel = 0
			thumbOuter.Parent = track
			local thStroke = Instance.new("UIStroke")
			thStroke.Color = accent
			thStroke.Thickness = 2
			thStroke.Parent = thumbOuter

			local badge = Instance.new("TextLabel")
			badge.Size = UDim2.new(0.16, 0, 0, 24)
			badge.Position = UDim2.new(0.84, 0, 0.5, -12)
			badge.BackgroundColor3 = bgBtn
			badge.BorderSizePixel = 0
			badge.Text = string.format("%d min", getMin())
			badge.TextColor3 = textCol
			badge.Font = Enum.Font.GothamMedium
			badge.TextSize = 11
			badge.Parent = r
			local bCorner = Instance.new("UICorner")
			bCorner.CornerRadius = UDim.new(1, 0)
			bCorner.Parent = badge
			local bStroke = Instance.new("UIStroke")
			bStroke.Color = lineCol
			bStroke.Thickness = 1
			bStroke.Parent = badge

			local function render(val: number)
				local clamped = math.clamp(math.floor(val + 0.5), minVal, maxVal)
				local alpha = (clamped - minVal) / (maxVal - minVal)
				fill.Size = UDim2.new(alpha, 0, 1, 0)
				thumbOuter.Position = UDim2.new(alpha, 0, 0.5, 0)
				badge.Text = string.format("%d min", clamped)
			end
			render(getMin())

			local dragging = false
			local function applyFromX(absX: number)
				local width = math.max(1, track.AbsoluteSize.X)
				local alpha = math.clamp((absX - track.AbsolutePosition.X) / width, 0, 1)
				local newVal = math.floor(minVal + (maxVal - minVal) * alpha + 0.5)
				setMin(newVal)
				render(newVal)
			end

			table.insert(connections, track.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					applyFromX(input.Position.X)
				end
			end))
			table.insert(connections, UserInputService.InputChanged:Connect(function(input: InputObject)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					applyFromX(input.Position.X)
				end
			end))
			table.insert(connections, UserInputService.InputEnded:Connect(function(input: InputObject)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					dragging = false
				end
			end))
		end

		makeMinuteSliderRow(
			"Số phút Throw",
			function() return tonumber(state.priorityThrowMinutes) or 5 end,
			function(v) state.priorityThrowMinutes = v end,
			10
		)
		makeDivider(11)

		makeMinuteSliderRow(
			"Số phút Train",
			function() return tonumber(state.priorityTrainMinutes) or 5 end,
			function(v) state.priorityTrainMinutes = v end,
			12
		)

		table.insert(connections, localPlayer:GetAttributeChangedSignal("ThrowPhase"):Connect(function()
			if repaintThrowFn then
				repaintThrowFn()
			end
			refreshTelemetry()
		end))
	end

	local function destroy()
		stopRotation()
		stop()
		for _, conn in ipairs(connections) do
			conn:Disconnect()
		end
		table.clear(connections)
		dig.destroy()
	end

	return {
		start = start,
		stop = stop,
		startRotation = startRotation,
		stopRotation = stopRotation,
		toggleAutoThrow = function(enabled: boolean)
			if enabled then
				start()
			else
				stop()
			end
		end,
		setAutoPerfectCharge = function(enabled: boolean)
			state.autoPerfectCharge = enabled
		end,
		setPerfectChargeSec = function(sec: number)
			state.perfectChargeSec = sec
			refreshHoldLabel()
		end,
		setAutoCrackReveal = function(enabled: boolean)
			state.autoCrackReveal = enabled
		end,
		setAutoDigGreen = function(enabled: boolean)
			state.autoDigSpace = enabled
		end,
		setAutoTeleport = function(enabled: boolean)
			state.autoTeleportToLaunch = enabled
		end,
		throwOnce = triggerThrowOnce,
		teleportNow = function()
			local ok, note = tp.teleportToLaunch(true)
			setStatus("THROW: " .. note)
			return ok, note
		end,
		getSnapshot = getSnapshot,
		getStats = function()
			local hits, lastDeg = dig.getStats()
			return {
				hits = hits,
				lastDeg = lastDeg,
				note = lastEventNote,
				snapshot = getSnapshot(),
			}
		end,
		refreshTelemetry = refreshTelemetry,
		destroy = destroy,
	}
end

return ThrowTab