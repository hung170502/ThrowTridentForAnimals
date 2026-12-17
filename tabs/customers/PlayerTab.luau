-- DivineHub/tabs/customers/PlayerTab.luau
local PlayerTab = {}

local function toNum(val: any, fallback: number): number
	if type(val) == "number" then
		return val
	end
	local n = tonumber(val)
	return (type(n) == "number" and n == n) and n or fallback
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

local function attachBadgeToDropdown(dropdownBtn: any, badgeText: string?)
	if not badgeText or badgeText == "" or typeof(dropdownBtn) ~= "Instance" then
		return
	end

	local existing = dropdownBtn:FindFirstChild("ExtraCountBadge")
	if existing then
		existing:Destroy()
	end

	local badge = Instance.new("TextLabel")
	badge.Name = "ExtraCountBadge"
	badge.AnchorPoint = Vector2.new(1, 0.5)
	badge.Position = UDim2.new(1, -22, 0.5, 0)
	badge.Size = UDim2.fromOffset(22, 18)
	badge.BackgroundColor3 = Color3.fromRGB(232, 98, 138)
	badge.BackgroundTransparency = 0.22
	badge.TextColor3 = Color3.fromRGB(255, 240, 246)
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 10
	badge.Text = tostring(badgeText)
	badge.ZIndex = dropdownBtn.ZIndex + 2
	badge.Parent = dropdownBtn
	Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)
end

local function createMinRateWithOffControl(
	parent: Instance,
	rowsMod,
	labelText: string,
	minVal: number,
	maxVal: number,
	initialVal: number,
	initialOff: boolean,
	order: number,
	onChanged: (number, boolean) -> (),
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
			onChanged(v, false)
		end,
		showDivider
	)

	for _, child in ipairs(row:GetChildren()) do
		if child:IsA("TextBox") then
			child.Visible = false
		elseif child:IsA("TextButton") then
			child.Position = UDim2.new(1, -64, 0.5, 0)
			child.Size = UDim2.new(0.28, 0, 0, 4)
		end
	end

	local isOff = (initialOff == true)
	local offBtn = Instance.new("TextButton")
	offBtn.Name = "MinRateOffBtn"
	offBtn.AnchorPoint = Vector2.new(1, 0.5)
	offBtn.Position = UDim2.new(1, 0, 0.5, 0)
	offBtn.Size = UDim2.fromOffset(52, 26)
	offBtn.Font = Enum.Font.GothamBold
	offBtn.TextSize = 11.5
	offBtn.Text = isOff and "Off" or "On"
	offBtn.BackgroundColor3 = Color3.fromRGB(50, 30, 46)
	offBtn.TextColor3 = Color3.fromRGB(255, 240, 246)
	offBtn.AutoButtonColor = false
	offBtn.Parent = row
	Instance.new("UICorner", offBtn).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = Color3.fromRGB(78, 48, 72)
	stroke.Parent = offBtn

	offBtn.MouseButton1Click:Connect(function()
		isOff = not isOff
		offBtn.Text = isOff and "Off" or "On"
		if isOff and type(syncSlider) == "function" then
			syncSlider(minVal)
		end
		onChanged(minVal, isOff)
	end)

	return row, offBtn
end

function PlayerTab.build(parentPage: Instance, ctx)
	local state = (type(ctx) == "table" and type(ctx.state) == "table") and ctx.state or {}
	local rowsMod = resolveRowsModule(ctx)

	local rootHolder = Instance.new("Frame")
	rootHolder.Name = "PlayerTabRoot"
	rootHolder.LayoutOrder = 1
	rootHolder.Size = UDim2.new(1, 0, 0, 0)
	rootHolder.AutomaticSize = Enum.AutomaticSize.Y
	rootHolder.BackgroundTransparency = 1
	rootHolder.Parent = parentPage

	local rootLayout = Instance.new("UIListLayout")
	rootLayout.Padding = UDim.new(0, 12)
	rootLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rootLayout.Parent = rootHolder

	local sections = {}

	if type(rowsMod) == "table" then
		-- 01 ESP
		local espSec = Instance.new("Frame")
		espSec.Name = "Section_PlayerESP"
		espSec.LayoutOrder = 1
		espSec.Size = UDim2.new(1, 0, 0, 0)
		espSec.AutomaticSize = Enum.AutomaticSize.Y
		espSec.BackgroundTransparency = 1
		espSec.Parent = rootHolder
		sections.PlayerESP = espSec

		local espLayout = Instance.new("UIListLayout")
		espLayout.Padding = UDim.new(0, 6)
		espLayout.SortOrder = Enum.SortOrder.LayoutOrder
		espLayout.Parent = espSec

		rowsMod.createGroupHeader(espSec, "01", "ESP", 1)

		local _, outsideBody = rowsMod.createCollapsibleGroup(espSec, "TRỨNG NGOÀI BÃI", "◉", 2, true)
		rowsMod.createToggleRow(outsideBody, "ESP trứng", state.espEggEnabled == true, 1, function(v)
			state.espEggEnabled = v
		end, true)

		local _, showBtn = rowsMod.createDropdownRow(outsideBody, "Hiện", { "Tên", "Khoảng cách", "Giá trị" }, 1, 2, function(opt)
			state.espShowMode = opt
		end, true)
		attachBadgeToDropdown(showBtn, "+2")

		local _, rarityBtn = rowsMod.createDropdownRow(outsideBody, "Độ hiếm", { "Divine", "Mythic", "Legendary", "Rare", "Common" }, 1, 3, function(opt)
			state.espRarity = opt
		end, true)
		attachBadgeToDropdown(rarityBtn, "+4")

		rowsMod.createDropdownRow(outsideBody, "Đột biến", { "Không có", "Gold", "Diamond", "Rainbow" }, 1, 4, function(opt)
			state.espMutation = opt
		end, true)

		createMinRateWithOffControl(
			outsideBody,
			rowsMod,
			"Giá trị /s tối thiểu",
			0,
			1000,
			toNum(state.espMinRate, 0),
			state.espMinRateOff ~= false,
			5,
			function(val, offState)
				state.espMinRate = val
				state.espMinRateOff = offState
			end,
			true
		)

		rowsMod.createToggleRow(outsideBody, "Cỡ cố định", state.espFixedSize == true, 6, function(v)
			state.espFixedSize = v
		end, false)

		local _, otherBody = rowsMod.createCollapsibleGroup(espSec, "KHÁC", "◎", 3, true)
		rowsMod.createToggleRow(otherBody, "ESP trứng trong chuồng", state.espCoopEggEnabled == true, 1, function(v)
			state.espCoopEggEnabled = v
		end, false)

		-- 02 DI CHUYỂN
		local moveSec = Instance.new("Frame")
		moveSec.Name = "Section_PlayerMove"
		moveSec.LayoutOrder = 2
		moveSec.Size = UDim2.new(1, 0, 0, 0)
		moveSec.AutomaticSize = Enum.AutomaticSize.Y
		moveSec.BackgroundTransparency = 1
		moveSec.Parent = rootHolder
		sections.PlayerMove = moveSec

		local moveLayout = Instance.new("UIListLayout")
		moveLayout.Padding = UDim.new(0, 6)
		moveLayout.SortOrder = Enum.SortOrder.LayoutOrder
		moveLayout.Parent = moveSec

		rowsMod.createGroupHeader(moveSec, "02", "DI CHUYỂN", 1)

		local _, speedBody = rowsMod.createCollapsibleGroup(moveSec, "TỐC ĐỘ & NHẢY", "➤", 2, false)
		rowsMod.createToggleRow(speedBody, "Tăng tốc chạy", state.speedBoostEnabled == true, 1, function(v)
			state.speedBoostEnabled = v
		end, true)
		rowsMod.createSliderRow(speedBody, "Tốc độ di chuyển", 16, 120, toNum(state.walkSpeedValue, 28), "", 2, function(v)
			state.walkSpeedValue = v
		end, true)
		rowsMod.createToggleRow(speedBody, "Nhảy cao", state.highJumpEnabled == true, 3, function(v)
			state.highJumpEnabled = v
		end, false)

		-- 03 CHIẾN ĐẤU
		local combatSec = Instance.new("Frame")
		combatSec.Name = "Section_PlayerCombat"
		combatSec.LayoutOrder = 3
		combatSec.Size = UDim2.new(1, 0, 0, 0)
		combatSec.AutomaticSize = Enum.AutomaticSize.Y
		combatSec.BackgroundTransparency = 1
		combatSec.Parent = rootHolder
		sections.PlayerCombat = combatSec

		local combatLayout = Instance.new("UIListLayout")
		combatLayout.Padding = UDim.new(0, 6)
		combatLayout.SortOrder = Enum.SortOrder.LayoutOrder
		combatLayout.Parent = combatSec

		rowsMod.createGroupHeader(combatSec, "03", "CHIẾN ĐẤU", 1)

		local _, combatBody = rowsMod.createCollapsibleGroup(combatSec, "TỰ ĐỘNG & PHÒNG THỦ", "⚔", 2, false)
		rowsMod.createToggleRow(combatBody, "Tự động đánh", state.autoAttackEnabled == true, 1, function(v)
			state.autoAttackEnabled = v
		end, true)
		rowsMod.createToggleRow(combatBody, "Chống đẩy lùi", state.antiKnockbackEnabled == true, 2, function(v)
			state.antiKnockbackEnabled = v
		end, false)

		if type(rowsMod.applyTheme) == "function" then
			rowsMod.applyTheme()
		end
	elseif type(ctx) == "table" and type(ctx.components) == "table" then
		ctx.components.createSectionHeader(rootHolder, "01", "ESP", 1)
		ctx.components.createSubGroupCard(rootHolder, "TRỨNG NGOÀI BÃI", 2, "Player")
	end

	return {
		section = rootHolder,
		sections = sections,
		applyTheme = (type(rowsMod) == "table" and rowsMod.applyTheme) or nil,
	}
end

return PlayerTab