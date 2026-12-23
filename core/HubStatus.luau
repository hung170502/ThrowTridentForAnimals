--!strict
local HubStatus = {}

export type Controller = {
	render: () -> (),
	setOverride: (text: string?, active: boolean?) -> (),
}

function HubStatus.new(window: any, state: { [string]: any }?, getPalette: () -> { [string]: Color3 }): Controller
	local st = state or {}
	local overrideText: string? = nil
	local overrideActive: boolean? = nil

	if window and typeof(window.statusPill) == "Instance" and window.statusPill:IsA("TextLabel") then
		local pill = window.statusPill :: TextLabel
		pill.AutomaticSize = Enum.AutomaticSize.X
		pill.TextTruncate = Enum.TextTruncate.None
		pill.TextWrapped = false
	end

	local function render()
		if not (window and typeof(window.statusPill) == "Instance" and window.statusPill:IsA("TextLabel")) then
			return
		end
		local pill = window.statusPill :: TextLabel
		local pal = getPalette()

		if type(overrideText) == "string" and overrideText ~= "" then
			pill.Text = overrideText
			pill.TextColor3 = (overrideActive == true) and pal.Accent or pal.Muted
			return
		end

		if st.autoThrowEnabled == true then
			pill.Text = "AUTO THROW: ON"
			pill.TextColor3 = pal.Accent
			return
		end

		if st.autoTrainEnabled == true then
			pill.Text = "AUTO TRAIN: ON"
			pill.TextColor3 = pal.Accent
			return
		end

		pill.Text = "IDLE"
		pill.TextColor3 = pal.Muted
	end

	local function setOverride(text: string?, active: boolean?)
		if type(text) == "string" and text ~= "" then
			overrideText = text
			overrideActive = (active == true)
		else
			overrideText = nil
			overrideActive = nil
		end
		render()
	end

	return {
		render = render,
		setOverride = setOverride,
	}
end

return HubStatus