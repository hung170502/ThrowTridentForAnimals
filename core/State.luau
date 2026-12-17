-- DivineHub/core/State.luau
local State = {
	DEFAULT_TRAIN_INTERVAL = 0.35,
	DEFAULT_UPGRADE_COOLDOWN = 0.75,
	state = {
		paletteIndex = 1,
		uiScale = 1.0,
		toggleKey = Enum.KeyCode.LeftControl,
		opacityPercent = 96,
		hueShift = 40,
		dimGamePercent = 55,
		minimized = false,
		-- Real automation states
		autoTrainEnabled = false,
		autoTapX2Enabled = true,
		autoUpgradeAll = false,
	},
}

return State
