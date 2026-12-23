--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DigGreenSkillCheck = {}

export type DigResult = {
	hit: boolean,
	note: string,
	hitCount: number,
	lastDeg: number?,
}

export type Controller = {
	start: () -> (),
	stop: () -> (),
	step: () -> DigResult,
	getStats: () -> (number, number?),
	getLastNote: () -> string,
	destroy: () -> (),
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

function DigGreenSkillCheck.new(state: { [string]: any }?): Controller
	local st = state or {}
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
		if st.autoDigSpace == false then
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
			if not active or st.autoThrowEnabled ~= true or st.autoDigSpace == false then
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

return DigGreenSkillCheck