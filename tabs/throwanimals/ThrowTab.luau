--!strict
local ThrowTab = {}

export type MountDeps = {
	ctx: { [string]: any }?,
	state: { [string]: any }?,
	loader: ((string) -> any)?,
	modules: {
		ThrowTeleport: any?,
		DigGreenSkillCheck: any?,
		RevealHandler: any?,
		AutoThrow: any?,
	}?,
}

local function resolveModule(deps: MountDeps, name: string): any
	if deps.modules and deps.modules[name] then
		return deps.modules[name]
	end
	if deps.loader then
		return deps.loader(name)
	end
	local parent = script.Parent
	if parent then
		local child = parent:FindFirstChild(name)
		if child and child:IsA("ModuleScript") then
			return require(child)
		end
	end
	error("[ThrowTab] Missing module: " .. name)
end

function ThrowTab.mount(deps: MountDeps)
	local state = deps.state or {}
	local ctx = deps.ctx

	local ThrowTeleport = resolveModule(deps, "ThrowTeleport")
	local DigGreenSkillCheck = resolveModule(deps, "DigGreenSkillCheck")
	local RevealHandler = resolveModule(deps, "RevealHandler")
	local AutoThrow = resolveModule(deps, "AutoThrow")

	local tpCtrl = ThrowTeleport.new({
		minDistToTp = 8,
		cooldownSec = 0.8,
		yOffset = 3.2,
	})
	local digCtrl = DigGreenSkillCheck.new(state)
	local revealCtrl = RevealHandler.new(state)
	local controller = AutoThrow.new({
		state = state,
		ctx = ctx,
		teleport = tpCtrl,
		digGreen = digCtrl,
		reveal = revealCtrl,
		onLog = function(msg: string)
			if ctx and type(ctx.log) == "function" then
				pcall(ctx.log, "[Throw] " .. msg)
			end
		end,
	})

	return {
		toggleAutoThrow = function(enabled: boolean)
			if enabled then
				controller.start()
			else
				controller.stop()
			end
		end,
		setAutoCrackReveal = function(enabled: boolean)
			state.autoCrackReveal = enabled
		end,
		setAutoDigGreen = function(enabled: boolean)
			state.autoDigSpace = enabled
		end,
		setAutoTeleport = function(enabled: boolean)
			state.autoTeleportToLaunch = enabled
		end,
		throwOnce = function()
			return controller.throwOnce()
		end,
		teleportNow = function()
			return controller.teleportNow()
		end,
		getStats = function()
			local hits, lastDeg = digCtrl.getStats()
			return {
				hits = hits,
				lastDeg = lastDeg,
				note = controller.getLastNote(),
				snapshot = controller.getSnapshot(),
			}
		end,
		destroy = function()
			controller.destroy()
			digCtrl.destroy()
		end,
	}
end

return ThrowTab