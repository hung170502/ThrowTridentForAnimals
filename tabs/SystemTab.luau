-- DivineHub/tabs/SystemTab.luau
local SystemTab = {}

function SystemTab.build(parentPage, ctx)
	local Assembler = ctx.loadModule("tabs/system/SystemAssembler.luau")
	return Assembler.assemble(parentPage, ctx)
end

return SystemTab