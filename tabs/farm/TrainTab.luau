-- DivineHub/tabs/TrainTab.luau
local TrainTab = {}

function TrainTab.build(parentPage, ctx)
	local comp = ctx.components
	local state = ctx.state
	local auto = ctx.automation
	local statusPill = ctx.window.statusPill

	comp.createSectionHeader(parentPage, "01", "TRAIN AUTOMATION", 1)
	local trainCard = comp.createSubGroupCard(parentPage, "ĐIỀU KHIỂN CHÍNH", 2, "Train")

	comp.createRowToggle(trainCard, "Auto Train", false, 2, "Train", function(enabled)
		state.autoTrainEnabled = enabled
		statusPill.Text = enabled and "• Auto Train: ON" or "• Auto Train: OFF"
		if enabled then
			local okOwner = auto.canTrainSafely()
			if okOwner then
				auto.invokeRemoteFn("Training_Start")
			end
		else
			auto.invokeRemoteFn("Training_Stop")
		end
	end)

	comp.createRowToggle(trainCard, "Auto Tap x2", true, 3, "Train", function(enabled)
		state.autoTapX2Enabled = enabled
	end)

	comp.createRowToggle(trainCard, "Auto Upgrade", false, 4, "Train", function(enabled)
		state.autoUpgradeAll = enabled
	end)

	local statusCard = comp.createSubGroupCard(parentPage, "TRẠNG THÁI TRỰC TIẾP", 3, "Train")
	local infoGrid = Instance.new("Frame")
	infoGrid.LayoutOrder = 2
	infoGrid.Size = UDim2.new(1, 0, 0, 76)
	infoGrid.BackgroundTransparency = 1
	infoGrid.Parent = statusCard

	local function makeInfoCell(xScale: number, yOff: number)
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

	local lblLv = makeInfoCell(0, 0)
	local lblPower = makeInfoCell(0.5, 0)
	local lblMoney = makeInfoCell(0, 26)
	local lblOwner = makeInfoCell(0.5, 26)
	local lblDummy = makeInfoCell(0, 52)
	local lblPlot = makeInfoCell(0.5, 52)

	return {
		infoCells = { lblLv, lblPower, lblMoney, lblOwner, lblDummy, lblPlot },
		lblLv = lblLv,
		lblPower = lblPower,
		lblMoney = lblMoney,
		lblOwner = lblOwner,
		lblDummy = lblDummy,
		lblPlot = lblPlot,
	}
end


return TrainTab
