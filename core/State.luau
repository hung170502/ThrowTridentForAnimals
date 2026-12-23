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
		hueTone = 0,
		dimGamePercent = 0,
		minimized = false,
		-- Real automation states
		autoTrainEnabled = false,
		autoTapX2Enabled = true,
		autoUpgradeAll = false,
		autoUpgradePen = false,
		autoUpgradePond = false,
		autoUpgradeTrain = false,
		-- Throw automation states
		autoThrowEnabled = false,
		autoCrackReveal = true,
		autoDigSpace = true,
		autoTeleportToLaunch = true,
		allowRemoteFallback = false,
	},
}

return State