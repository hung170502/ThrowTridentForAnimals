-- DivineHub/core/Automation.luau
local Automation = {}

function Automation.new(localPlayer, playerGui, remotes)
	local self = {}
	local latestBonusToken = nil
	local latestBonusTs = nil

	local bonusEvent = remotes:FindFirstChild("Training_Bonus")
	if bonusEvent and bonusEvent:IsA("RemoteEvent") then
		bonusEvent.OnClientEvent:Connect(function(token, ts)
			latestBonusToken = token
			latestBonusTs = ts
		end)
	end

	function self.isOwnedByLocalPlayer(inst: Instance?): boolean
		if not inst or not localPlayer then
			return false
		end
		local ownerIdAttr = inst:GetAttribute("OwnerId") or inst:GetAttribute("UserId")
		if ownerIdAttr ~= nil then
			return tonumber(ownerIdAttr) == localPlayer.UserId
		end
		local ownerAttr = inst:GetAttribute("Owner")
		if ownerAttr ~= nil then
			return tostring(ownerAttr) == localPlayer.Name or tonumber(ownerAttr) == localPlayer.UserId
		end
		local ownerObj = inst:FindFirstChild("Owner") or inst:FindFirstChild("OwnerId")
		if ownerObj and ownerObj:IsA("ValueBase") then
			local v = tostring(ownerObj.Value)
			return v == localPlayer.Name or tonumber(v) == localPlayer.UserId
		end
		local plotIdx = inst:GetAttribute("PlotIndex")
		local myPlotIdx = localPlayer:GetAttribute("PlotIndex")
		if plotIdx ~= nil and myPlotIdx ~= nil then
			return tostring(plotIdx) == tostring(myPlotIdx)
		end
		return true
	end

	function self.canTrainSafely(): (boolean, string)
		local myPlotIdx = localPlayer:GetAttribute("PlotIndex")
		if myPlotIdx ~= nil then
			return true, "Plot#" .. tostring(myPlotIdx)
		end
		local plotsFolder = workspace:FindFirstChild("Plots")
		if plotsFolder then
			for _, plot in ipairs(plotsFolder:GetChildren()) do
				if self.isOwnedByLocalPlayer(plot) then
					return true, plot.Name
				end
			end
			return false, "NoOwner"
		end
		return true, "OwnerOK"
	end

	function self.stripRichText(str: string): string
		return (string.gsub(str, "<[^>]+>", ""))
	end

	function self.parseMoney(rawText: string?): number?
		if not rawText or rawText == "" then
			return nil
		end
		local cleaned = string.gsub(self.stripRichText(rawText), "[$,/s%s]", "")
		local numStr, suffix = string.match(cleaned, "^([%d%.]+)([KkMmBbTt]?)$")
		local val = tonumber(numStr)
		if not val then
			return nil
		end
		local mults = {
			K = 1e3, k = 1e3,
			M = 1e6, m = 1e6,
			B = 1e9, b = 1e9,
			T = 1e12, t = 1e12,
		}
		return val * (suffix and mults[suffix] or 1)
	end

	function self.getMoneyNumber(): number
		local leaderstats = localPlayer:FindFirstChild("leaderstats")
		local moneyObj = leaderstats and leaderstats:FindFirstChild("Money")
		if moneyObj and moneyObj:IsA("ValueBase") then
			return self.parseMoney(tostring(moneyObj.Value)) or 0
		end
		return 0
	end

	function self.readUpgradeSign(signName: string)
		local sign = playerGui:FindFirstChild(signName)
		local root = sign and sign:FindFirstChild("Root")
		if not root then
			return nil
		end
		local slotsLbl = root:FindFirstChild("Slots") and root.Slots:FindFirstChild("Text")
		local priceLbl = root:FindFirstChild("Upgrade") and root.Upgrade:FindFirstChild("Label")
		local maxObj = root:FindFirstChild("Max")
		local costText = (priceLbl and priceLbl:IsA("TextLabel")) and self.stripRichText(priceLbl.Text) or ""
		return {
			statText = (slotsLbl and slotsLbl:IsA("TextLabel")) and self.stripRichText(slotsLbl.Text) or "",
			costText = costText,
			costNum = self.parseMoney(costText),
			isMax = (maxObj and maxObj:IsA("GuiObject")) and maxObj.Visible or false,
		}
	end

	function self.invokeRemoteFn(remoteName: string, ...): (boolean, any)
		local rf = remotes:FindFirstChild(remoteName)
		if not rf or not rf:IsA("RemoteFunction") then
			return false, nil
		end
		local args = { ... }
		return pcall(function()
			return rf:InvokeServer(table.unpack(args))
		end)
	end

	function self.triggerTapBonus()
		if latestBonusToken ~= nil then
			local ok = self.invokeRemoteFn("Training_TapBonus", latestBonusToken, latestBonusTs)
			if ok then
				return true
			end
		end
		local okNoArg = self.invokeRemoteFn("Training_TapBonus")
		return okNoArg == true
	end

	function self.tryUpgrade(signName: string, remoteName: string): boolean
		local info = self.readUpgradeSign(signName)
		if not info or info.isMax or not info.costNum then
			return false
		end
		if self.getMoneyNumber() < info.costNum then
			return false
		end
		local ok = self.invokeRemoteFn(remoteName)
		return ok == true
	end

	function self.readRealTrainSnapshot()
		local leaderstats = localPlayer:FindFirstChild("leaderstats")
		local throwPowerObj = leaderstats and leaderstats:FindFirstChild("Throw Power")
		local moneyObj = leaderstats and leaderstats:FindFirstChild("Money")
		local incomeObj = leaderstats and leaderstats:FindFirstChild("Income")

		local xpBar = playerGui:FindFirstChild("TrainingGui") and playerGui.TrainingGui:FindFirstChild("XPBar")
		local levelLabel = xpBar and xpBar:FindFirstChild("LevelLabel")
		local xpLabel = xpBar and xpBar:FindFirstChild("XPLabel")
		local nextArea = xpBar and xpBar:FindFirstChild("NextArea")
		local nextAreaTitle = nextArea and nextArea:FindFirstChild("AreaCard")
			and nextArea.AreaCard:FindFirstChild("Frame")
			and nextArea.AreaCard.Frame:FindFirstChild("Title")

		local adminEffects = playerGui:FindFirstChild("AdminAbuseEffects")
		local adminTrainMult = adminEffects
			and adminEffects:FindFirstChild("Training")
			and adminEffects.Training:FindFirstChild("Multiplier")

		local isAttrTraining = localPlayer:GetAttribute("Training") == true
		local nextAreaVis = nextArea and nextArea:IsA("GuiObject") and nextArea.Visible or false
		local ownedOk, ownerTag = self.canTrainSafely()

		return {
			isTraining = isAttrTraining,
			ownedOk = ownedOk,
			ownerTag = ownerTag,
			throwPower = throwPowerObj and tostring(throwPowerObj:GetAttribute("Raw") or (throwPowerObj :: StringValue).Value) or "N/A",
			money = moneyObj and tostring((moneyObj :: StringValue).Value) or "$0",
			income = incomeObj and tostring((incomeObj :: StringValue).Value) or "$0/s",
			levelText = (levelLabel and levelLabel:IsA("TextLabel")) and levelLabel.Text or "N/A",
			xpText = (xpLabel and xpLabel:IsA("TextLabel")) and xpLabel.Text or "N/A",
			adminTrain2x = (adminTrainMult and adminTrainMult:IsA("TextLabel")) and adminTrainMult.Text or "1x",
			nextArea = (isAttrTraining or nextAreaVis) and nextAreaTitle and nextAreaTitle:IsA("TextLabel") and nextAreaTitle.Text or "Idle",
			dummy = self.readUpgradeSign("DummyUpgradeSign"),
			plot = self.readUpgradeSign("PlotUpgradeSign"),
		}
	end

	return self
end

return Automation
