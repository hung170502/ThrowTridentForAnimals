-- DivineHub/tabs/system/Optimize.luau
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local OptimizeMod = {}

function OptimizeMod.build(parentPage, ctx, rows, orderBase: number)
	local lowGraphics = false
	local optimizeModes = { "Cân bằng", "Siêu nhẹ", "Tối đa" }
	local disable3D = false
	local bgColors = { "Đen", "Tối xanh", "Xám" }
	local hideGameUi = false
	local fpsCap = 360
	local showFpsPing = true
	local hideOthersBase = true
	local hideMyBase = true

	local section = Instance.new("Frame")
	section.Name = "Section_Optimize"
	section.LayoutOrder = orderBase
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundTransparency = 1
	section.Parent = parentPage

	local secLayout = Instance.new("UIListLayout")
	secLayout.Padding = UDim.new(0, 6)
	secLayout.SortOrder = Enum.SortOrder.LayoutOrder
	secLayout.Parent = section

	rows.createGroupHeader(section, "03", "TỐI ƯU", 1)

	local _, gfxBody = rows.createCollapsibleGroup(section, "ĐỒ HỌA", "◎", 2, true)

	rows.createToggleRow(gfxBody, "Đồ họa thấp", lowGraphics, 1, function(v)
		lowGraphics = v
		pcall(function()
			settings().Rendering.QualityLevel = v and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
			Lighting.GlobalShadows = not v
		end)
	end, true)

	rows.createDropdownRow(gfxBody, "Chế độ tối ưu", optimizeModes, 1, 2, function(_, idx)
		pcall(function()
			if idx == 2 then
				Lighting.GlobalShadows = false
				settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
			elseif idx == 3 then
				Lighting.GlobalShadows = false
				settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
			else
				Lighting.GlobalShadows = true
				settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
			end
		end)
	end, true)

	rows.createToggleRow(gfxBody, "Tắt render 3D", disable3D, 3, function(v)
		disable3D = v
		pcall(function()
			RunService:Set3dRenderingEnabled(not v)
		end)
	end, true)

	rows.createDropdownRow(gfxBody, "Màu nền", bgColors, 1, 4, function()
		if type(ctx.applyAllStyles) == "function" then
			ctx.applyAllStyles()
		end
	end, true)

	rows.createToggleRow(gfxBody, "Ẩn UI game", hideGameUi, 5, function(v)
		hideGameUi = v
		pcall(function()
			local starterGui = game:GetService("StarterGui")
			starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, not v)
		end)
	end, false)

	local _, fpsBody = rows.createCollapsibleGroup(section, "KHUNG HÌNH", "◔", 3, true)

	rows.createSliderRow(fpsBody, "Giới hạn FPS", 30, 360, fpsCap, "", 1, function(v)
		fpsCap = v
		if typeof(setfpscap) == "function" then
			pcall(setfpscap, v)
		end
	end, true)

	rows.createToggleRow(fpsBody, "Hiện FPS và ping", showFpsPing, 2, function(v)
		showFpsPing = v
		pcall(function()
			local perf = game:GetService("StarterGui"):FindFirstChild("PerformanceStats")
			if perf then
				perf.Enabled = v
			end
		end)
	end, false)

	local _, basesBody = rows.createCollapsibleGroup(section, "BASES", "▼", 4, true)

	rows.createToggleRow(basesBody, "Ẩn pet và trứng của người khác", hideOthersBase, 1, function(v)
		hideOthersBase = v
	end, true)

	rows.createToggleRow(basesBody, "Ẩn pet và trứng của tôi", hideMyBase, 2, function(v)
		hideMyBase = v
	end, false)

	return { section = section }
end

return OptimizeMod