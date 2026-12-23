--!strict
local TelemetryLoop = {}

export type Controller = {
	start: () -> (),
	stop: () -> (),
}

function TelemetryLoop.new(intervalSec: number, tickFn: () -> ()): Controller
	local running = false
	local sessionId = 0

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
				pcall(tickFn)
				task.wait(intervalSec)
			end
		end)
	end

	return {
		start = start,
		stop = stop,
	}
end

return TelemetryLoop