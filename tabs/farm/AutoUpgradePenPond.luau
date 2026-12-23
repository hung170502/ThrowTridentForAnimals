--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AutoUpgradePenPond = {}

export type Controller = {
	start: () -> (),
	stop: () -> (),
}

function AutoUpgradePenPond.new(state: { [string]: any }?, intervalSec: number?): Controller
	local st = state or {}
	local interval = intervalSec or 2
	local localPlayer = Players.LocalPlayer
	local running = false
	local sessionId = 0

	local penFolder = ReplicatedStorage:FindFirstChild("PenUpgrade")
	local penUpgradeRemote = penFolder and penFolder:FindFirstChild("PenAction")
	local pondFolder = ReplicatedStorage:FindFirstChild("PondUpgrade")
	local pondUpgradeRemote = pondFolder and pondFolder:FindFirstChild("PondAction")

	local function stop()
		running = false
		sessionId += 1
	end

	local function start()
		if running then
			return
		end
		running = true
		sessionId += 1
		local mySession = sessionId

		task.spawn(function()
			while running and mySession == sessionId do
				local penIdx = tonumber(localPlayer:GetAttribute("Pen")) or 1
				local wantPen = (st.autoUpgradePen == true) or (st.autoUpgradeAll == true)
				local wantPond = (st.autoUpgradePond == true) or (st.autoUpgradeAll == true)

				if wantPen and penUpgradeRemote and penUpgradeRemote:IsA("RemoteEvent") then
					pcall(function()
						penUpgradeRemote:FireServer(penIdx)
					end)
				end

				if wantPond and pondUpgradeRemote and pondUpgradeRemote:IsA("RemoteEvent") then
					pcall(function()
						pondUpgradeRemote:FireServer(penIdx)
					end)
				end

				task.wait(interval)
			end
		end)
	end

	return {
		start = start,
		stop = stop,
	}
end

return AutoUpgradePenPond