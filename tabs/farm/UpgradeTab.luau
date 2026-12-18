-- DivineHub/tabs/farm/UpgradeTab.luau
local UpgradeTab = {}

function UpgradeTab.build(ctx)
	local ui = ctx.ui
	local farmPage = ctx.farmPage
	local automation = ctx.automation
	local state = ctx.state
	local setStatus = ctx.setStatus
	local appendLog = ctx.appendLog
	local makeCard = ctx.makeCard
	local makeToggleRow = ctx.makeToggleRow
	local makeActionRow = ctx.makeActionRow

	local card = makeCard(farmPage, "Upgrade")

	local upgradeStatusLabel = Instance.new("TextLabel")
	upgradeStatusLabel.Name = "UpgradeStatusLabel"
	upgradeStatusLabel.BackgroundTransparency = 1
	upgradeStatusLabel.Size = UDim2.new(1, 0, 0, 20)
	upgradeStatusLabel.Font = Enum.Font.GothamMedium
	upgradeStatusLabel.Text = "Pen: Level ? -> ? | Pond: Level ? -> ?"
	upgradeStatusLabel.TextColor3 = ui.palette.textDim
	upgradeStatusLabel.TextSize = 11
	upgradeStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
	upgradeStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	upgradeStatusLabel.Parent = card

	local upgradeCostLabel = Instance.new("TextLabel")
	upgradeCostLabel.Name = "UpgradeCostLabel"
	upgradeCostLabel.BackgroundTransparency = 1
	upgradeCostLabel.Size = UDim2.new(1, 0, 0, 18)
	upgradeCostLabel.Font = Enum.Font.Gotham
	upgradeCostLabel.Text = "Cost: Pen N/A | Pond N/A"
	upgradeCostLabel.TextColor3 = ui.palette.textDim
	upgradeCostLabel.TextSize = 11
	upgradeCostLabel.TextXAlignment = Enum.TextXAlignment.Left
	upgradeCostLabel.TextTruncate = Enum.TextTruncate.AtEnd
	upgradeCostLabel.Parent = card

	local penToggle = makeToggleRow(card, "Auto Upgrade Pen", "Bắn PenAction theo Pen hiện tại (tự dừng khi MAX)", false, function(v)
		state.autoUpgradePen = v
		setStatus("Auto Upgrade Pen: " .. (v and "ON" or "OFF"), v and ui.palette.ok or ui.palette.warn)
		appendLog("Auto Upgrade Pen -> " .. tostring(v))
	end)

	local pondToggle = makeToggleRow(card, "Auto Upgrade Pond", "Bắn PondAction theo Pen hiện tại (tự dừng khi MAX)", false, function(v)
		state.autoUpgradePond = v
		setStatus("Auto Upgrade Pond: " .. (v and "ON" or "OFF"), v and ui.palette.ok or ui.palette.warn)
		appendLog("Auto Upgrade Pond -> " .. tostring(v))
	end)

	makeActionRow(card, "Upgrade Pen Now", "Gọi PenAction 1 lần", "Pen", function()
		local signName = automation.getUpgradeSignName and automation.getUpgradeSignName("Pen") or "UpgradeSign_Pen1"
		local sign = automation.readUpgradeSign and automation.readUpgradeSign(signName)
		if sign and sign.isMax then
			setStatus("Pen đã đạt MAX", ui.palette.warn)
			appendLog("Skip PenAction: " .. signName .. " is MAX")
			return
		end
		local ok, reason = automation.tryUpgrade(signName, "PenAction")
		setStatus("Upgrade Pen: " .. tostring(reason), ok and ui.palette.ok or ui.palette.warn)
		appendLog("Manual Upgrade Pen -> " .. tostring(ok) .. " (" .. tostring(reason) .. ")")
	end)

	makeActionRow(card, "Upgrade Pond Now", "Gọi PondAction 1 lần", "Pond", function()
		local signName = automation.getUpgradeSignName and automation.getUpgradeSignName("Pond") or "UpgradeSign_Pond1"
		local sign = automation.readUpgradeSign and automation.readUpgradeSign(signName)
		if sign and sign.isMax then
			setStatus("Pond đã đạt MAX", ui.palette.warn)
			appendLog("Skip PondAction: " .. signName .. " is MAX")
			return
		end
		local ok, reason = automation.tryUpgrade(signName, "PondAction")
		setStatus("Upgrade Pond: " .. tostring(reason), ok and ui.palette.ok or ui.palette.warn)
		appendLog("Manual Upgrade Pond -> " .. tostring(ok) .. " (" .. tostring(reason) .. ")")
	end)

	local function refresh()
		local penSignName = automation.getUpgradeSignName and automation.getUpgradeSignName("Pen") or "UpgradeSign_Pen1"
		local pondSignName = automation.getUpgradeSignName and automation.getUpgradeSignName("Pond") or "UpgradeSign_Pond1"

		local penInfo = automation.readUpgradeSign and automation.readUpgradeSign(penSignName)
		local pondInfo = automation.readUpgradeSign and automation.readUpgradeSign(pondSignName)

		local penText = penInfo
			and (penInfo.isMax and "MAX" or (penInfo.statText ~= "" and penInfo.statText or penSignName))
			or "N/A"
		local pondText = pondInfo
			and (pondInfo.isMax and "MAX" or (pondInfo.statText ~= "" and pondInfo.statText or pondSignName))
			or "N/A"

		upgradeStatusLabel.Text = string.format("Pen (%s): %s | Pond (%s): %s", penSignName, penText, pondSignName, pondText)

		local penCost = (penInfo and penInfo.isMax) and "MAX"
			or ((penInfo and penInfo.costText ~= "" and penInfo.costText) or "N/A")
		local pondCost = (pondInfo and pondInfo.isMax) and "MAX"
			or ((pondInfo and pondInfo.costText ~= "" and pondInfo.costText) or "N/A")

		upgradeCostLabel.Text = string.format("Cost: Pen %s | Pond %s", penCost, pondCost)

		if penToggle and penToggle.Set then
			penToggle.Set(state.autoUpgradePen == true, true)
		end
		if pondToggle and pondToggle.Set then
			pondToggle.Set(state.autoUpgradePond == true, true)
		end
	end

	return {
		card = card,
		refresh = refresh,
	}
end

return UpgradeTab