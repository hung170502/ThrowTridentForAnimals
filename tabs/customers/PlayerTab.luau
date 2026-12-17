-- DivineHub/tabs/customers/PlayerTab.luau
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local VirtualUser = game:GetService("VirtualUser")

local PlayerTab = {}

local function toNum(val: any, fallback: number): number
	if type(val) == "number" then
		return val
	end
	local n = tonumber(val)
	return (type(n) == "number" and n == n) and n or fallback
end

local function formatCommaInt(n: number): string
	local rounded = math.floor(n + 0.5)
	local sign = rounded < 0 and "-" or ""
	local s = tostring(math.abs(rounded))
	local rev = string.reverse(s)
	local grouped = string.gsub(rev, "(%d%d%d)", "%1,")
	grouped = string.reverse(grouped)
	if string.sub(grouped, 1, 1) == "," then
		grouped = string.sub(grouped, 2)
	end
	return sign .. grouped
end

local function resolveRowsModule(ctx)
	if type(ctx) == "table" and type(ctx.rows) == "table" then
		return ctx.rows
	end
	if type(ctx) == "table" and type(ctx.loadModule) == "function" then
		for _, candidatePath in ipairs({ "tabs/system/Rows.luau", "ui/Rows.luau" }) do
			local ok, mod = pcall(ctx.loadModule, candidatePath)
			if ok and type(mod) == "table" and type(mod.new) == "function" then
				return mod.new(ctx.theme, ctx.state, ctx.applyAllStyles, ctx.icons)
			end
		end
	end
	return nil
end

local function createCommaSliderRow(
	parent: Instance,
	rowsMod,
	labelText: string,
	minVal: number,
	maxVal: number,
	initialVal: number,
	order: number,
	onChanged: (number) -> (),
	showDivider: boolean?
)
	local row, syncSlider = rowsMod.createSliderRow(
		parent,
		labelText,
		minVal,
		maxVal,
		initialVal,
		"",
		order,
		function(v)
			onChanged(v)
		end,
		showDivider
	)

	for _, child in ipairs(row:GetChildren()) do
		if child:IsA("TextBox") then
			child.Text = formatCommaInt(initialVal)
			child.FocusLost:Connect(function()
				local raw = string.gsub(child.Text, ",", "")
				local parsed = tonumber(raw)
				if type(parsed) == "number" and parsed == parsed then
					local clamped = math.clamp(parsed, minVal, maxVal)
					if type(syncSlider) == "function" then
						syncSlider(clamped)
					end
					child.Text = formatCommaInt(clamped)
					onChanged(clamped)
				else
					child.Text = formatCommaInt(initialVal)
				end
			end)
		end
	end

	return row
end

local function startRuntimeControllers(state)
	local localPlayer = Players.LocalPlayer
	local connections: { RBXScriptConnection } = {}
	local promptOriginals: { [ProximityPrompt]: number } = {}
	local defaultWalkSpeed = 16
	local lastJumpTick = 0

	local function getHumanoid(): Humanoid?
		local char = localPlayer and localPlayer.Character
		if not char then
			return nil
		end
		return char:FindFirstChildOfClass("Humanoid")
	end

	local function applySpeedNow()
		local hum = getHumanoid()
		if not hum then
			return
		end
		if state.speedBoostEnabled == true then
			local targetSpeed = math.max(0, toNum(state.walkSpeedValue, 1000))
			if hum.WalkSpeed ~= targetSpeed then
				hum.WalkSpeed = targetSpeed
			end
		elseif hum.WalkSpeed ~= defaultWalkSpeed then
			hum.WalkSpeed = defaultWalkSpeed
		end
	end

	local function applyPromptDuration(prompt: ProximityPrompt, instant: boolean)
		if typeof(prompt) ~= "Instance" or not prompt:IsA("ProximityPrompt") then
			return
		end
		if instant then
			if promptOriginals[prompt] == nil then
				promptOriginals[prompt] = prompt.HoldDuration
			end
			prompt.HoldDuration = 0
		elseif promptOriginals[prompt] ~= nil then
			prompt.HoldDuration = promptOriginals[prompt]
			promptOriginals[prompt] = nil
		end
	end

	local function syncAllPrompts(instant: boolean)
		for _, desc in ipairs(workspace:GetDescendants()) do
			if desc:IsA("ProximityPrompt") then
				applyPromptDuration(desc, instant)
			end
		end
	end

	table.insert(connections, RunService.Heartbeat:Connect(function()
		if state.speedBoostEnabled == true then
			applySpeedNow()
		end
	end))

	table.insert(connections, localPlayer.CharacterAdded:Connect(function(char)
		task.defer(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				defaultWalkSpeed = hum.WalkSpeed
				if state.speedBoostEnabled == true then
					hum.WalkSpeed = math.max(0, toNum(state.walkSpeedValue, 1000))
				end
			end
		end)
	end))

	table.insert(connections, UserInputService.JumpRequest:Connect(function()
		if state.infJumpEnabled ~= true then
			return
		end
		local now = os.clock()
		if now - lastJumpTick < 0.12 then
			return
		end
		lastJumpTick = now
		local hum = getHumanoid()
		if hum and hum.Health > 0 then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end))

	table.insert(connections, ProximityPromptService.PromptShown:Connect(function(prompt)
		if state.instantPromptEnabled == true then
			applyPromptDuration(prompt, true)
		end
	end))

	table.insert(connections, workspace.DescendantAdded:Connect(function(inst)
		if state.instantPromptEnabled == true and inst:IsA("ProximityPrompt") then
			applyPromptDuration(inst, true)
		end
	end))

	if localPlayer and typeof(localPlayer.Idled) == "RBXScriptSignal" then
		table.insert(connections, localPlayer.Idled:Connect(function()
			if state.antiAfkEnabled ~= true then
				return
			end
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.new())
			end)
		end))
	end

	applySpeedNow()
	if state.instantPromptEnabled == true then
		syncAllPrompts(true)
	end

	return {
		applySpeedNow = applySpeedNow,
		syncAllPrompts = syncAllPrompts,
		destroy = function()
			for _, conn in ipairs(connections) do
				pcall(function()
					conn:Disconnect()
				end)
			end
			table.clear(connections)
			syncAllPrompts(false)
			table.clear(promptOriginals)
		end,
	}
end

function PlayerTab.build(parentPage: Instance, ctx)
	local state = (type(ctx) == "table" and type(ctx.state) == "table") and ctx.state or {}
	local rowsMod = resolveRowsModule(ctx)

	if state.speedBoostEnabled == nil then
		state.speedBoostEnabled = false
	end
	if state.walkSpeedValue == nil then
		state.walkSpeedValue = 1000
	end
	if state.infJumpEnabled == nil then
		state.infJumpEnabled = false
	end
	if state.instantPromptEnabled == nil then
		state.instantPromptEnabled = true
	end
	if state.antiAfkEnabled == nil then
		state.antiAfkEnabled = true
	end

	local runtime = startRuntimeControllers(state)

	local rootHolder = Instance.new("Frame")
	rootHolder.Name = "PlayerTabRoot"
	rootHolder.LayoutOrder = 1
	rootHolder.Size = UDim2.new(1, 0, 0, 0)
	rootHolder.AutomaticSize = Enum.AutomaticSize.Y
	rootHolder.BackgroundTransparency = 1
	rootHolder.Parent = parentPage

	local rootLayout = Instance.new("UIListLayout")
	rootLayout.Padding = UDim.new(0, 10)
	rootLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rootLayout.Parent = rootHolder

	local moveSec = Instance.new("Frame")
	moveSec.Name = "Section_PlayerMove"
	moveSec.LayoutOrder = 1
	moveSec.Size = UDim2.new(1, 0, 0, 0)
	moveSec.AutomaticSize = Enum.AutomaticSize.Y
	moveSec.BackgroundTransparency = 1
	moveSec.Parent = rootHolder

	local moveLayout = Instance.new("UIListLayout")
	moveLayout.Padding = UDim.new(0, 6)
	moveLayout.SortOrder = Enum.SortOrder.LayoutOrder
	moveLayout.Parent = moveSec

	if type(rowsMod) == "table" then
		rowsMod.createGroupHeader(moveSec, "02", "DI CHUYỂN", 1)

		local _, moveBody = rowsMod.createCollapsibleGroup(moveSec, "DI CHUYỂN", "⇄", 2, true)

		rowsMod.createToggleRow(moveBody, "Tăng tốc", state.speedBoostEnabled == true, 1, function(v)
			state.speedBoostEnabled = (v == true)
			runtime.applySpeedNow()
		end, true)

		createCommaSliderRow(moveBody, rowsMod, "Tăng tốc", 16, 1000, toNum(state.walkSpeedValue, 1000), 2, function(v)
			state.walkSpeedValue = v
			runtime.applySpeedNow()
		end, true)

		rowsMod.createToggleRow(moveBody, "Nhảy vô hạn", state.infJumpEnabled == true, 3, function(v)
			state.infJumpEnabled = (v == true)
		end, false)

		local _, protectBody = rowsMod.createCollapsibleGroup(moveSec, "BẢO VỆ", "🛡", 3, true)

		rowsMod.createToggleRow(protectBody, "Prompt tức thì", state.instantPromptEnabled == true, 1, function(v)
			local enabled = (v == true)
			state.instantPromptEnabled = enabled
			runtime.syncAllPrompts(enabled)
		end, true)

		rowsMod.createToggleRow(protectBody, "Anti AFK", state.antiAfkEnabled == true, 2, function(v)
			state.antiAfkEnabled = (v == true)
		end, false)

		if type(rowsMod.applyTheme) == "function" then
			rowsMod.applyTheme()
		end
	elseif type(ctx) == "table" and type(ctx.components) == "table" then
		ctx.components.createSectionHeader(moveSec, "02", "DI CHUYỂN", 1)
		ctx.components.createSubGroupCard(moveSec, "DI CHUYỂN", 2, "Player")
		ctx.components.createSubGroupCard(moveSec, "BẢO VỆ", 3, "Player")
	end

	return {
		section = rootHolder,
		sections = {
			PlayerMove = moveSec,
		},
		applyTheme = (type(rowsMod) == "table" and rowsMod.applyTheme) or nil,
		destroy = runtime.destroy,
	}
end

return PlayerTab