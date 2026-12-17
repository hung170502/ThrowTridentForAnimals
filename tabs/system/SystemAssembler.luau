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

    local sections = {}
    local themeFns = {}

    for _, item in ipairs(SUB_MODULES) do
        local ok, mod = pcall(ctx.loadModule, item.path)
        if ok and type(mod) == "table" and type(mod.build) == "function" then
            local built = mod.build(parentPage, ctx, item.order)
            if type(built) == "table" then
                if built.section then
                    sections[item.key] = built.section
                end
                if type(built.applyTheme) == "function" then
                    table.insert(themeFns, built.applyTheme)
                end
            end
        end
    end

    local function applyTheme()
        for _, fn in ipairs(themeFns) do
            pcall(fn)
        end
    end

    applyTheme()

    return {
        sections = sections,
        applyTheme = applyTheme,
    }
end

return SystemAssembler
