--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AutoThrow = {}

export type Deps = {
	state: { [string]: any }?,
	ctx: { [string]: any }?,
	teleport: any,
	digGreen: any,
	reveal: any,
	onLog: ((string) -> ())?,
}

function AutoThrow.new(deps: Deps)
	local state = deps.state or {}
	if state.autoCrackReveal == nil then
		state.autoCrackReveal = true
	end
	if state.autoDigSpace == nil then
		state.autoDigSpace = true
	end
	if state.autoTeleportToLaunch == nil then
		state.autoTeleportToLaunch = true
	end

	local ctx = deps.ctx
	local tp = deps.teleport
	local dig = deps.digGreen
	local reveal = deps.reveal
	local onLog = deps.onLog

	local localPlayer = Players.LocalPlayer
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local requestThrowRemote = remotes and remotes:FindFirstChild("RequestThrow")
	local throwStartedRemote = remotes and remotes:FindFirstChild("ThrowStarted")
	local finishThrowRemote = remotes and remotes:FindFirstChild("FinishThrowSequence")
	local submitDigRemote = remotes and remotes:FindFirstChild("SubmitDigResult")

	local sessionId = 0
	local lastClickAt = 0
	local lastReleaseAt = 0
	local chargingStartedAt = 0
	local lastChargingPhase = ""
	local lastEventNote = "Ready"
	local connections: { RBXScriptConnection } = {}

	local function setStatus(text: string)
		lastEventNote = text
		if ctx and type(ctx.setHubStatus) == "function" then
			pcall(ctx.setHubStatus, text)
		end
	end

	local function log(msg: string)
		if onLog then
			pcall(onLog, msg)
		end
	end

	local function getNowSec(): number
		local ok, t = pcall(function()
			return workspace:GetServerTimeNow()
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
		local cam = workspace.CurrentCamera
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
		local cam = workspace.CurrentCamera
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
		if dig and type(dig.stop) == "function" then
			dig.stop()
		end
		setStatus("Throw stopped")
	end

	local function start()
		sessionId += 1
		local mySession = sessionId
		state.autoThrowEnabled = true
		chargingStartedAt = 0
		lastChargingPhase = ""

		if dig and type(dig.start) == "function" then
			dig.start()
		end
		log("AutoThrow started")

		task.spawn(function()
			while state.autoThrowEnabled == true and mySession == sessionId do
				local snap = getSnapshot()

				if snap.phase == "Revealing" or snap.serverState == "REVEALING" then
					chargingStartedAt = 0
					lastChargingPhase = ""
					if reveal then
						local _, note = reveal.tryHandle()
						setStatus("THROW: " .. note)
					end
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
					local digNote = (dig and dig.getLastNote()) or "DIGGING"
					setStatus("THROW: " .. digNote)
					task.wait(0.05)
				elseif snap.isIdle then
					chargingStartedAt = 0
					lastChargingPhase = ""
					if state.autoTeleportToLaunch and tp and not tp.isAtLaunch(10) then
						local okTp, noteTp = tp.teleportToLaunch(false)
						setStatus("THROW: " .. noteTp)
						if okTp then
							task.wait(0.25)
						else
							task.wait(0.5)
						end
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

	local function destroy()
		stop()
		for _, conn in ipairs(connections) do
			conn:Disconnect()
		end
		table.clear(connections)
	end

	return {
		start = start,
		stop = stop,
		throwOnce = triggerThrowOnce,
		teleportNow = function()
			if tp then
				local ok, note = tp.teleportToLaunch(true)
				setStatus("THROW: " .. note)
				return ok, note
			end
			return false, "No teleport module"
		end,
		getSnapshot = getSnapshot,
		getLastNote = function()
			return lastEventNote
		end,
		destroy = destroy,
	}
end

return AutoThrow