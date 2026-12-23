--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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

	if state.autoCrackReveal == nil then
		state.autoCrackReveal = true
	end
	if state.autoDigSpace == nil then
		state.autoDigSpace = true
	end
	if state.autoTeleportToLaunch == nil then
		state.autoTeleportToLaunch = true
	end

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
	local lastClickAt = 0
	local lastReleaseAt = 0
	local chargingStartedAt = 0
	local lastChargingPhase = ""
	local lastEventNote = "Ready"
	local connections: { RBXScriptConnection } = {}
	local statusLbl: TextLabel? = nil
	local repaintThrowFn: (() -> ())? = nil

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

	local function stop()
		sessionId += 1
		state.autoThrowEnabled = false
		chargingStartedAt = 0
		lastChargingPhase = ""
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
		chargingStartedAt = 0
		lastChargingPhase = ""

		dig.start()
		log("AutoThrow started")
		if repaintThrowFn then
			repaintThrowFn()
		end

		task.spawn(function()
			while state.autoThrowEnabled == true and mySession == sessionId do
				local snap = getSnapshot()

				if snap.phase == "Revealing" or snap.serverState == "REVEALING" then
					chargingStartedAt = 0
					lastChargingPhase = ""
					local _, note = reveal.tryHandle()
					setStatus("THROW: " .. note)
					task.wait(0.18)
				elseif snap.waitLeft > 0.1 then
					chargingStartedAt = 0
					lastChargingPhase = ""
					setStatus(string.format("THROW: Wait %.1fs", snap.waitLeft))
					task.wait(math.min(0.5, snap.waitLeft))
				elseif snap.phase == "Charging" or snap.serverState == "ON_TEE" then
					if lastChargingPhase ~= "Charging" then
						lastChargingPhase = "Charging"
						chargingStartedAt = os.clock()
					end
					if os.clock() - chargingStartedAt >= 0.9 then
						releaseChargeThrow()
					end
					setStatus("THROW: Charging")
					task.wait(0.25)
				elseif snap.phase == "Digging" or snap.serverState == "DIGGING" then
					chargingStartedAt = 0
					lastChargingPhase = ""
					setStatus("THROW: " .. dig.getLastNote())
					task.wait(0.05)
				elseif snap.isIdle then
					chargingStartedAt = 0
					lastChargingPhase = ""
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
		local accent = (pal and typeof(pal.Accent) == "Color3") and pal.Accent or Color3.fromRGB(115, 125, 245)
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
		pad.PaddingBottom = UDim.new(0, 4)
		pad.Parent = holder

		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 7)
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

		local function makeToggle(title: string, getter: () -> boolean, setter: (boolean) -> (), order: number)
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, 0, 0, 30)
			btn.BackgroundColor3 = bgBtn
			btn.BorderSizePixel = 0
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 12
			btn.TextColor3 = textCol
			btn.LayoutOrder = order
			btn.Parent = holder

			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = btn

			local function paint()
				local on = getter()
				btn.Text = string.format("%s: %s", title, on and "ON" or "OFF")
				btn.BackgroundColor3 = on and accent or bgBtn
			end
			paint()

			btn.MouseButton1Click:Connect(function()
				setter(not getter())
				paint()
			end)
			return paint
		end

		repaintThrowFn = makeToggle("Auto Throw", function() return state.autoThrowEnabled == true end, function(v)
			if v then start() else stop() end
		end, 2)
		makeToggle("Auto Dig Green", function() return state.autoDigSpace ~= false end, function(v) state.autoDigSpace = v end, 3)
		makeToggle("Auto Crack Reveal", function() return state.autoCrackReveal ~= false end, function(v) state.autoCrackReveal = v end, 4)
		makeToggle("Auto TP Launch", function() return state.autoTeleportToLaunch ~= false end, function(v) state.autoTeleportToLaunch = v end, 5)

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 30)
		row.BackgroundTransparency = 1
		row.LayoutOrder = 6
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

		table.insert(connections, localPlayer:GetAttributeChangedSignal("ThrowPhase"):Connect(function()
			if repaintThrowFn then
				repaintThrowFn()
			end
			refreshTelemetry()
		end))
	end

	local function destroy()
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
		toggleAutoThrow = function(enabled: boolean)
			if enabled then
				start()
			else
				stop()
			end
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