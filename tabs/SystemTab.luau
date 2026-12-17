-- DivineHub/tabs/SystemTab.luau
local SystemTab = {}

function SystemTab.build(parentPage, ctx)
	local comp = ctx.components
	local state = ctx.state
	local applyDimGame = ctx.applyDimGame

	comp.createSectionHeader(parentPage, "02", "HỆ THỐNG", 1)
	local sysCard = comp.createSubGroupCard(parentPage, "PHÍM TẮT & HIỂN THỊ", 2, "System")

	comp.createRowKeybind(sysCard, "Hiện / ẩn UI", state.toggleKey, 2, "System", function(kc)
		state.toggleKey = kc
	end)

	comp.createRowSlider(sysCard, "Làm tối game", 0, 100, state.dimGamePercent, "%", 3, "System", function(v)
		state.dimGamePercent = v
		applyDimGame()
	end)

	return {}
end

return SystemTab
