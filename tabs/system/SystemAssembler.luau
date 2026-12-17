-- DivineHub/tabs/system/SystemAssembler.luau
local SystemAssembler = {}

local SUB_MODULES = {
	{ key = "Server",   path = "tabs/system/Server.luau",   order = 1 },
	{ key = "Webhook",  path = "tabs/system/Webhook.luau",  order = 2 },
	{ key = "Optimize", path = "tabs/system/Optimize.luau", order = 3 },
	{ key = "UI",       path = "tabs/system/UI.luau",       order = 4 },
	{ key = "Config",   path = "tabs/system/Config.luau",   order = 5 },
}

function SystemAssembler.assemble(parentPage, ctx)
	assert(type(ctx.loadModule) == "function", "Cần ctx.loadModule để nạp các file lẻ")

	local RowsMod = ctx.loadModule("tabs/system/Rows.luau")
	assert(type(RowsMod) == "table" and type(RowsMod.new) == "function", "Rows.luau không hợp lệ")

	local rows = RowsMod.new(ctx.theme, ctx.state, ctx.applyAllStyles)
	local sections = {}

	for _, item in ipairs(SUB_MODULES) do
		local ok, mod = pcall(ctx.loadModule, item.path)
		assert(ok and type(mod) == "table" and type(mod.build) == "function", "Lỗi nạp module " .. item.path)

		local built = mod.build(parentPage, ctx, rows, item.order)
		if type(built) == "table" and built.section then
			sections[item.key] = built.section
		end
	end

	rows.applyTheme()

	return {
		sections = sections,
		applyTheme = rows.applyTheme,
	}
end

return SystemAssembler