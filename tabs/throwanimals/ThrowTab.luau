-- DivineHub/tabs/throwanimals/ThrowTab.luau
local ThrowTab = {}

local TARGET_MARKER_DEFAULT = 20
local RE_TP_DISTANCE_THRESHOLD = 6

function ThrowTab.build(parentPage, ctx)
	local comp = ctx.components
	local state = ctx.state
	local auto = ctx.automation
	local window = ctx.window
	local statusPill = window and window.statusPill

	if type(state.autoThrowEnabled) ~= "boolean" then
		state.autoThrowEnabled = false
	end
	if type(state.throwTargetMarker) ~= "number" then
		state.throwTargetMarker = TARGET_MARKER_DEFAULT
	end
	if type(state.autoTpThrowSpot) ~= "boolean" then
		state.autoTpThrowSpot = false
	end

	comp.createSectionHeader(parentPage, "01", "THROW & ANIMALS", 1)

	local throwCard = comp.createSubGroupCard(parentPage, "ĐIỀU KHIỂN NÉM (PERFECT 20)", 2, "Throw")

	local lastLoggedErr = ""
	local function logOnce(msg: string)
		if msg ~= lastLoggedErr then
			lastLoggedErr = msg
			warn("[ThrowTab] " .. msg)
		end
	end

	local function callAutoFn(name: string, ...): (boolean, any)
		if type(auto) ~= "table" then
			return false, nil
		end
		local fn = auto[name]
		if type(fn) ~= "function" and type(auto.throw) == "table" then
			local map = {
				getThrowSpotMetrics = "getMetrics",
				teleportToThrowSpot = "teleport",
				readThrowMarker = "readMarker",
				stepAutoThrow = "step",
			}
			fn = auto.throw[map[name]]
		end
		if type(fn) ~= "function" then
			return false, nil
		end
		return pcall(fn, ...)
	end

	local function getMetricsSafe()
		local ok, m = callAutoFn("getThrowSpotMetrics")
		return (ok and type(m) == "table") and m or nil
	end

	local function getStatsSafe()
		if type(auto) == "table" then
			if type(auto.getThrowStats) == "function" then
				local ok, s = pcall(auto.getThrowStats)
				if ok and type(s) == "table" then
					return s
				end
			end
			if type(auto.throw) == "table" and type(auto.throw.getStats) == "function" then
				local ok, s = pcall(auto.throw.getStats)
				if ok and type(s) == "table" then
					return s
				end
			end
		end
		return nil
	end

	local function getSessionSafe()
		if type(auto) == "table" then
			if type(auto.getThrowSession) == "function" then
				local ok, s = pcall(auto.getThrowSession)
				if ok and type(s) == "table" then
					return s
				end
			end
			if type(auto.throw) == "table" and type(auto.throw.readSession) == "function" then
				local ok, s = pcall(auto.throw.readSession)
				if ok and type(s) == "table" then
					return s
				end
			end
		end
		return nil
	end

	local function doTeleportIfNeeded(force: boolean?)
		if not state.autoTpThrowSpot then
			return
		end
		local m = getMetricsSafe()
		if m and m.isFallback == true and typeof(state.customThrowPos) ~= "Vector3" then
			logOnce("Bỏ qua Auto TP: chưa có tọa độ ThrowSpot xác nhận")
			return
		end
		if m and m.requiresTeleport == false and not force then
			return
		end
		if not force and m and type(m.distance) == "number" and m.distance <= RE_TP_DISTANCE_THRESHOLD then
			return
		end
		local okTp, resOrErr = callAutoFn("teleportToThrowSpot")
		if not okTp then
			logOnce("teleportToThrowSpot error: " .. tostring(resOrErr))
		end
	end

	comp.createRowToggle(throwCard, "Auto Throw", state.autoThrowEnabled, 2, "Throw", function(enabled)
		state.autoThrowEnabled = enabled
		if statusPill then
			statusPill.Text = enabled and "• Auto Throw: ON" or "• Auto Throw: OFF"
		end
		if enabled then
			lastLoggedErr = ""
			doTeleportIfNeeded(false)
		end
	end)

	comp.createRowToggle(throwCard, "Auto TP To Throw Spot", state.autoTpThrowSpot, 3, "Throw", function(enabled)
		state.autoTpThrowSpot = enabled
		if enabled then
			doTeleportIfNeeded(true)
		end
	end)

	comp.createRowSlider(throwCard, "Target Marker", 1, 20, state.throwTargetMarker, "", 4, "Throw", function(val)
		state.throwTargetMarker = val
	end)

	local infoCard = comp.createSubGroupCard(parentPage, "THÔNG TIN KHOẢNG CÁCH & METER", 3, "Throw")
	local infoGrid = Instance.new("Frame")
	infoGrid.LayoutOrder = 2
	infoGrid.Size = UDim2.new(1, 0, 0, 52)
	infoGrid.BackgroundTransparency = 1
	infoGrid.Parent = infoCard

	local function makeCell(xScale: number, yOff: number)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(0.5, -6, 0, 22)
		l.Position = UDim2.new(xScale, xScale > 0 and 6 or 0, 0, yOff)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.Gotham
		l.TextSize = 12
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Parent = infoGrid
		return l
	end

	local lblDist = makeCell(0, 0)
	local lblSpot = makeCell(0.5, 0)
	local lblMarker = makeCell(0, 26)
	local lblTarget = makeCell(0.5, 26)

	local function refreshTelemetry()
		local m = getMetricsSafe()
		local stats = getStatsSafe()
		local session = getSessionSafe()

		local distText = "Distance: N/A"
		if stats and type(stats.lastDistance) == "number" then
			distText = string.format("ThrowDist: %.1f", stats.lastDistance)
		elseif m and type(m.distance) == "number" then
			distText = string.format("SpotDist: %.1f", m.distance)
		end

		local spotText = "Spot: CrossLine"
		if stats and type(stats.lastDisplayName) == "string" and stats.lastDisplayName ~= "" then
			if type(stats.lastRarity) == "string" and stats.lastRarity ~= "" then
				spotText = string.format("Last: %s (%s)", stats.lastDisplayName, stats.lastRarity)
			else
				spotText = "Last: " .. stats.lastDisplayName
			end
		elseif m and typeof(m.spotInst) == "Instance" then
			spotText = "Spot: " .. m.spotInst.Name
		end

		local markerText = "Power: -"
		local okMk, mk = callAutoFn("readThrowMarker")
		if okMk and type(mk) == "table" and mk.visible and mk.rawText ~= "" then
			markerText = "Meter: " .. tostring(mk.rawText)
		elseif session and type(session.power) == "number" then
			markerText = "Power: " .. tostring(session.power)
		end

		local reasonTag = (stats and type(stats.lastReason) == "string" and stats.lastReason ~= "")
			and stats.lastReason
			or ("+" .. tostring(state.throwTargetMarker or TARGET_MARKER_DEFAULT))
		local resolvedCount = (stats and tonumber(stats.resolved)) or 0
		local targetText = string.format("State: %s (%d)", reasonTag, resolvedCount)

		lblDist.Text = distText
		lblSpot.Text = spotText
		lblMarker.Text = markerText
		lblTarget.Text = targetText
	end

	refreshTelemetry()

	local autoThrowBusy = false
	task.spawn(function()
		while window and typeof(window.screenGui) == "Instance" and window.screenGui.Parent do
			pcall(refreshTelemetry)

			local waitAfterStep = 0.35
			if state and state.autoThrowEnabled and not autoThrowBusy and type(auto) == "table" then
				autoThrowBusy = true
				local okLoop, ranOrErr = pcall(function()
					doTeleportIfNeeded(false)
					local okFn, res = callAutoFn("stepAutoThrow", tonumber(state.throwTargetMarker) or TARGET_MARKER_DEFAULT)
					if not okFn then
						error(tostring(res))
					end
					return res
				end)
				if not okLoop then
					logOnce("AutoThrow error: " .. tostring(ranOrErr))
					waitAfterStep = 1.2
				elseif ranOrErr == false then
					local stats = getStatsSafe()
					local reason = (stats and stats.lastReason) or "Rejected"
					logOnce("stepAutoThrow false (" .. tostring(reason) .. ")")
					waitAfterStep = 1.2
				else
					lastLoggedErr = ""
					local stats = getStatsSafe()
					local ft = stats and tonumber(stats.lastFlightTime)
					if ft and ft > 0 then
						waitAfterStep = math.clamp(ft * 0.4, 0.5, 2.0)
					end
				end
				pcall(refreshTelemetry)
				autoThrowBusy = false
			end
			task.wait(waitAfterStep)
		end
	end)

	return {
		infoCells = { lblDist, lblSpot, lblMarker, lblTarget },
		lblDist = lblDist,
		lblSpot = lblSpot,
		lblMarker = lblMarker,
		lblTarget = lblTarget,
		refreshTelemetry = refreshTelemetry,
	}
end

return ThrowTab