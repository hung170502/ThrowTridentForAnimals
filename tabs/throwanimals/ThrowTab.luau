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

	local function getMetricsSafe()
		if type(auto) == "table" and type(auto.getThrowSpotMetrics) == "function" then
			local okM, m = pcall(auto.getThrowSpotMetrics)
			if okM and type(m) == "table" then
				return m
			end
		end
		return nil
	end

	local function doTeleportIfNeeded(force: boolean?)
		if not state.autoTpThrowSpot then
			return
		end
		if type(auto) ~= "table" or type(auto.teleportToThrowSpot) ~= "function" then
			return
		end
		if not force then
			local m = getMetricsSafe()
			if m and type(m.distance) == "number" and m.distance <= RE_TP_DISTANCE_THRESHOLD then
				return
			end
		end
		local okTp, msg = pcall(auto.teleportToThrowSpot)
		if not okTp then
			warn("[ThrowTab] teleportToThrowSpot error:", tostring(msg))
		end
	end

	comp.createRowToggle(throwCard, "Auto Throw", state.autoThrowEnabled, 2, "Throw", function(enabled)
		state.autoThrowEnabled = enabled
		if statusPill then
			statusPill.Text = enabled and "• Auto Throw: ON" or "• Auto Throw: OFF"
		end
		if enabled then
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
		l.Parent = infoGrid
		return l
	end

	local lblDist = makeCell(0, 0)
	local lblSpot = makeCell(0.5, 0)
	local lblMarker = makeCell(0, 26)
	local lblTarget = makeCell(0.5, 26)

	local function refreshTelemetry()
		local distText = "Distance: N/A"
		local spotText = "Spot: None"
		local markerText = "Marker: -"
		local targetText = "Target: +" .. tostring(state.throwTargetMarker or TARGET_MARKER_DEFAULT)

		local m = getMetricsSafe()
		if m then
			if type(m.distance) == "number" then
				distText = string.format("Distance: %.1f studs", m.distance)
			end
			if typeof(m.spotInst) == "Instance" then
				spotText = "Spot: " .. m.spotInst.Name
			end
		end

		if type(auto) == "table" and type(auto.readThrowMarker) == "function" then
			local okMk, mk = pcall(auto.readThrowMarker)
			if okMk and type(mk) == "table" and mk.rawText ~= "" then
				markerText = "Marker: " .. tostring(mk.rawText)
			end
		end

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

			if state and state.autoThrowEnabled and not autoThrowBusy and type(auto) == "table" then
				autoThrowBusy = true
				pcall(function()
					doTeleportIfNeeded(false)
					if type(auto.stepAutoThrow) == "function" then
						auto.stepAutoThrow(tonumber(state.throwTargetMarker) or TARGET_MARKER_DEFAULT)
					end
				end)
				autoThrowBusy = false
			end
			task.wait(0.35)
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