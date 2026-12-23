--!strict
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer

local AutoTapX2 = {}

local lastRushTap = 0

function AutoTapX2.getTrainHud(): Instance?
	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	return playerGui and playerGui:FindFirstChild("GaleTrainHUD") or nil
end

function AutoTapX2.isVisibleInHierarchy(inst: Instance?): boolean
	local cur: Instance? = inst
	while cur do
		if cur:IsA("ScreenGui") then
			return cur.Enabled
		end
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return true
end

local function resolveClickable(inst: Instance?): GuiButton?
	if not inst then
		return nil
	end
	if inst:IsA("GuiButton") then
		return inst
	end
	return inst:FindFirstChildWhichIsA("GuiButton", true)
end

local function fireGuiButton(btn: GuiButton?): boolean
	if not btn or not AutoTapX2.isVisibleInHierarchy(btn) then
		return false
	end
	local sigFn = (firesignal :: any)
	if type(sigFn) ~= "function" then
		return false
	end
	local fired = false
	if btn.Activated then
		fired = pcall(sigFn, btn.Activated) or fired
	end
	if btn.MouseButton1Click then
		fired = pcall(sigFn, btn.MouseButton1Click) or fired
	end
	return fired
end

-- Auto Tap X2 miễn phí (TrainRushBtn), tuyệt đối bỏ qua StrengthBoost2xBtn
function AutoTapX2.tryAutoTapX2(force: boolean?): boolean
	local now = os.clock()
	if not force and (now - lastRushTap) < 0.35 then
		return false
	end
	local hud = AutoTapX2.getTrainHud()
	if not hud then
		return false
	end
	local rushNode = hud:FindFirstChild("TrainRushBtn")
	if not rushNode or not AutoTapX2.isVisibleInHierarchy(rushNode) then
		return false
	end
	local btn = resolveClickable(rushNode)
	if fireGuiButton(btn) then
		lastRushTap = now
		return true
	end
	return false
end

function AutoTapX2.tapOnce(force: boolean?): boolean
	return AutoTapX2.tryAutoTapX2(force)
end

function AutoTapX2.clickNativeStopButton(): boolean
	local hud = AutoTapX2.getTrainHud()
	local practiceHud = hud and hud:FindFirstChild("PracticeHud")
	if not practiceHud then
		return false
	end

	for _, desc in ipairs(practiceHud:GetDescendants()) do
		if desc:IsA("GuiButton") and AutoTapX2.isVisibleInHierarchy(desc) then
			local nameUp = string.upper(tostring(desc.Name))
			local txtUp = desc:IsA("TextButton") and string.upper(tostring(desc.Text)) or ""
			if string.find(nameUp, "STOP", 1, true) or string.find(txtUp, "STOP", 1, true) then
				if fireGuiButton(desc) then
					return true
				end
			end
		end
	end
	return false
end

return AutoTapX2