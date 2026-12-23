--!strict
local Players = game:GetService("Players")

local RevealHandler = {}

export type Controller = {
	tryHandle: () -> (boolean, string),
}

local function fireGuiButton(btn: GuiButton?): boolean
	if not btn or not btn.Visible then
		return false
	end
	local firesignalFn = (firesignal :: any)
	if type(firesignalFn) ~= "function" then
		return false
	end
	local fired = false
	if btn.Activated then
		fired = pcall(firesignalFn, btn.Activated) or fired
	end
	if btn.MouseButton1Click then
		fired = pcall(firesignalFn, btn.MouseButton1Click) or fired
	end
	return fired
end

function RevealHandler.new(state: { [string]: any }?): Controller
	local st = state or {}
	local lastCrackAt = 0

	local function tryHandle(): (boolean, string)
		if st.autoCrackReveal == false then
			return false, "Reveal auto disabled"
		end
		if os.clock() - lastCrackAt < 0.22 then
			return false, "Reveal cooldown"
		end

		local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
		local revealGui = playerGui and playerGui:FindFirstChild("GaleOddsRevealUI")
		local catcher = revealGui and revealGui:FindFirstChild("RevealDismissCatcher")
		if catcher and catcher:IsA("GuiButton") and catcher.Visible then
			if fireGuiButton(catcher) then
				lastCrackAt = os.clock()
				return true, "Dismissed Reveal"
			end
		end

		local cam = workspace.CurrentCamera
		local okVim, vim = pcall(function()
			return game:GetService("VirtualInputManager")
		end)
		if okVim and vim and cam then
			local x = cam.ViewportSize.X * 0.5
			local y = cam.ViewportSize.Y * 0.55
			local okSend = pcall(function()
				vim:SendMouseButtonEvent(x, y, 0, true, game, 1)
				task.wait(0.08)
				vim:SendMouseButtonEvent(x, y, 0, false, game, 1)
			end)
			if okSend then
				lastCrackAt = os.clock()
				return true, "Cracking Reveal"
			end
		end

		return false, "Reveal waiting"
	end

	return {
		tryHandle = tryHandle,
	}
end

return RevealHandler