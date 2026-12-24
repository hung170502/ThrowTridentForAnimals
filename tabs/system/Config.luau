-- DivineHub/tabs/system/Config.luau
local HttpService = game:GetService("HttpService")

local ConfigMod = {}

local STORAGE_FILE = "DivineHub_profiles_v1.json"

-- Thay bằng asset icon nếu muốn; để rỗng thì tự ẩn ImageLabel để không rớt ô vuông
local PROFILE_ICON_ID = "rbxassetid://106205298246017"
local CHEVRON_ICON_ID = "rbxassetid://101007429951147"

local STATE_KEYS = {
	"paletteIndex",
	"hueTone",
	"opacityPercent",
	"uiScalePercent",
	"dimGamePercent",
	"showQuickBar",
	"autoThrowEnabled",
	"autoPerfectCharge",
	"perfectChargeSec",
	"autoDigSpace",
	"autoCrackReveal",
	"autoTeleportToLaunch",
	"priorityRotateEnabled",
	"priorityRotateMode",
	"prioritySwitchMode",
	"priorityThrowMinutes",
	"priorityTrainMinutes",
	"autoTrainEnabled",
	"autoTapX2Enabled",
	"autoUpgradePen",
	"autoUpgradePond",
	"autoUpgradeTrain",
	"autoUpgradeAll",
	"autoEquipBest",
	"autoEquipBestInterval",
	"autoRejoinOnKick",
	"autoLoadScript",
}

local function encodeJson(tbl: any): string
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(tbl)
	end)
	if ok and type(encoded) == "string" then
		return encoded
	end
	return "{}"
end

local function decodeJson(raw: string): any
	if type(raw) ~= "string" or raw == "" then
		return nil
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if ok and type(decoded) == "table" then
		return decoded
	end
	return nil
end

local function cloneSnapshot(state: { [string]: any }): { [string]: any }
	local snap: { [string]: any } = {}
	for _, k in ipairs(STATE_KEYS) do
		local v = state[k]
		if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
			snap[k] = v
		end
	end
	return snap
end

local function applySnapshot(state: { [string]: any }, snap: any)
	if type(snap) ~= "table" then
		return
	end
	for _, k in ipairs(STATE_KEYS) do
		if snap[k] ~= nil then
			state[k] = snap[k]
		end
	end
end

local function findProfileIndexByName(list: { any }, targetName: any): number
	if type(targetName) ~= "string" or targetName == "" then
		return 0
	end
	for i, item in ipairs(list) do
		if type(item) == "table" and item.name == targetName then
			return i
		end
	end
	return 0
end

local function loadStore()
	local store = {
		profiles = {},
		trash = {},
		activeProfileName = nil :: string?,
		lastTrashName = nil :: string?,
	}
	if typeof(isfile) == "function" and typeof(readfile) == "function" then
		local okExists, exists = pcall(isfile, STORAGE_FILE)
		if okExists and exists then
			local okRead, raw = pcall(readfile, STORAGE_FILE)
			local parsed = okRead and decodeJson(raw) or nil
			if type(parsed) == "table" then
				if type(parsed.profiles) == "table" then
					store.profiles = parsed.profiles
				end
				if type(parsed.trash) == "table" then
					store.trash = parsed.trash
				end
				if type(parsed.activeProfileName) == "string" and parsed.activeProfileName ~= "" then
					store.activeProfileName = parsed.activeProfileName
				end
				if type(parsed.lastTrashName) == "string" and parsed.lastTrashName ~= "" then
					store.lastTrashName = parsed.lastTrashName
				end
			end
		end
	end
	return store
end

local function saveStore(store)
	if typeof(writefile) == "function" then
		pcall(writefile, STORAGE_FILE, encodeJson(store))
	end
end

local function encodeBase64Like(text: string): string
	local ok, b64 = pcall(function()
		return (HttpService :: any):Base64Encode(text)
	end)
	if ok and type(b64) == "string" then
		return b64
	end
	return text
end

local function decodeBase64Like(text: string): string
	local ok, raw = pcall(function()
		return (HttpService :: any):Base64Decode(text)
	end)
	if ok and type(raw) == "string" then
		return raw
	end
	return text
end

function ConfigMod.build(parentPage, ctx, rows, orderBase: number)
	local state = ctx.state
	if state.autoSaveConfig == nil then
		state.autoSaveConfig = true
	end

	local store = loadStore()
	local selectedDeleteIdx = findProfileIndexByName(store.profiles, store.activeProfileName)
	local selectedExportIdx = selectedDeleteIdx
	local selectedRestoreIdx = findProfileIndexByName(store.trash, store.lastTrashName)
	local lastExportText = ""

	local section = Instance.new("Frame")
	section.Name = "Section_Config"
	section.LayoutOrder = orderBase
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundTransparency = 1
	section.Parent = parentPage

	local secLayout = Instance.new("UIListLayout")
	secLayout.Padding = UDim.new(0, 6)
	secLayout.SortOrder = Enum.SortOrder.LayoutOrder
	secLayout.Parent = section

	local function refreshVisuals()
		if type(ctx.applyDimGame) == "function" then
			pcall(ctx.applyDimGame)
		end
		if type(ctx.applyAllStyles) == "function" then
			pcall(ctx.applyAllStyles)
		end
		if type(ctx.saveRecoveryPrefs) == "function" then
			pcall(ctx.saveRecoveryPrefs)
		end
	end

	local function makeRow(name: string, order: number, parentObj: Instance, height: number?): Frame
		local row = Instance.new("Frame")
		row.Name = name
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, height or 44)
		row.BackgroundTransparency = 1
		row.Parent = parentObj

		local div = Instance.new("Frame")
		div.Size = UDim2.new(1, 0, 0, 1)
		div.Position = UDim2.new(0, 0, 1, -1)
		div.BackgroundColor3 = Color3.fromRGB(58, 56, 92)
		div.BackgroundTransparency = 0.65
		div.BorderSizePixel = 0
		div.Parent = row
		return row
	end

	local function makeLabel(parentObj: Instance, text: string, bold: boolean?): TextLabel
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.54, 0, 1, -1)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = Color3.fromRGB(238, 240, 255)
		lbl.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
		lbl.TextSize = 13.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Parent = parentObj
		return lbl
	end

	-- 1. Tự động lưu (pill toggle tím/trắng giống ảnh mẫu)
	local autoSaveRow = makeRow("AutoSaveRow", 1, section, 46)
	makeLabel(autoSaveRow, "Tự động lưu", true)

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.fromOffset(50, 26)
	toggleBtn.Position = UDim2.new(1, -50, 0.5, -13)
	toggleBtn.BorderSizePixel = 0
	toggleBtn.Text = ""
	toggleBtn.AutoButtonColor = false
	toggleBtn.Parent = autoSaveRow
	Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(20, 20)
	knob.Position = UDim2.fromOffset(3, 3)
	knob.BorderSizePixel = 0
	knob.Parent = toggleBtn
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local function paintAutoSave()
		local on = state.autoSaveConfig == true
		toggleBtn.BackgroundColor3 = on and Color3.fromRGB(128, 114, 242) or Color3.fromRGB(42, 43, 66)
		knob.Position = on and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3)
		knob.BackgroundColor3 = Color3.fromRGB(246, 247, 255)
	end
	paintAutoSave()

	toggleBtn.MouseButton1Click:Connect(function()
		state.autoSaveConfig = not (state.autoSaveConfig == true)
		paintAutoSave()
		if state.autoSaveConfig and #store.profiles > 0 then
			local idx = math.clamp(selectedDeleteIdx > 0 and selectedDeleteIdx or 1, 1, #store.profiles)
			store.profiles[idx].data = cloneSnapshot(state)
			store.profiles[idx].updatedAt = os.time()
			store.activeProfileName = store.profiles[idx].name
			saveStore(store)
		end
	end)

	-- 2. HỒ SƠ (collapsible + đường kẻ ngang như ảnh mẫu)
	local profileGroup = Instance.new("Frame")
	profileGroup.Name = "ProfileGroup"
	profileGroup.LayoutOrder = 2
	profileGroup.Size = UDim2.new(1, 0, 0, 0)
	profileGroup.AutomaticSize = Enum.AutomaticSize.Y
	profileGroup.BackgroundTransparency = 1
	profileGroup.Parent = section

	local groupLayout = Instance.new("UIListLayout")
	groupLayout.SortOrder = Enum.SortOrder.LayoutOrder
	groupLayout.Parent = profileGroup

	local headerBtn = Instance.new("TextButton")
	headerBtn.LayoutOrder = 1
	headerBtn.Size = UDim2.new(1, 0, 0, 36)
	headerBtn.BackgroundTransparency = 1
	headerBtn.Text = ""
	headerBtn.AutoButtonColor = false
	headerBtn.Parent = profileGroup

	local headerIcon = Instance.new("ImageLabel")
	headerIcon.Size = UDim2.fromOffset(15, 15)
	headerIcon.Position = UDim2.new(0, 2, 0.5, -7.5)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Image = PROFILE_ICON_ID
	headerIcon.ImageColor3 = Color3.fromRGB(165, 172, 212)
	headerIcon.ScaleType = Enum.ScaleType.Fit
	headerIcon.Parent = headerBtn

	local headerTitle = Instance.new("TextLabel")
	headerTitle.Size = UDim2.new(1, -50, 1, 0)
	headerTitle.Position = UDim2.fromOffset(25, 0)
	headerTitle.BackgroundTransparency = 1
	headerTitle.Text = "HỒ SƠ"
	headerTitle.TextColor3 = Color3.fromRGB(178, 184, 222)
	headerTitle.Font = Enum.Font.GothamBold
	headerTitle.TextSize = 12.5
	headerTitle.TextXAlignment = Enum.TextXAlignment.Left
	headerTitle.Parent = headerBtn

	local headerLine = Instance.new("Frame")
	headerLine.Size = UDim2.new(1, -86, 0, 1)
	headerLine.Position = UDim2.new(0, 76, 0.5, 0)
	headerLine.BackgroundColor3 = Color3.fromRGB(64, 62, 104)
	headerLine.BackgroundTransparency = 0.45
	headerLine.BorderSizePixel = 0
	headerLine.Parent = headerBtn

	local chevron = Instance.new("ImageLabel")
	chevron.Size = UDim2.fromOffset(14, 14)
	chevron.Position = UDim2.new(1, -16, 0.5, -7)
	chevron.BackgroundTransparency = 1
	chevron.Image = CHEVRON_ICON_ID
	chevron.ImageColor3 = Color3.fromRGB(165, 172, 212)
	chevron.Rotation = 90
	chevron.ScaleType = Enum.ScaleType.Fit
	chevron.Parent = headerBtn

	local body = Instance.new("Frame")
	body.LayoutOrder = 2
	body.Size = UDim2.new(1, 0, 0, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.BackgroundTransparency = 1
	body.Parent = profileGroup

	local bodyLayout = Instance.new("UIListLayout")
	bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bodyLayout.Parent = body

	local expanded = true
	headerBtn.MouseButton1Click:Connect(function()
		expanded = not expanded
		body.Visible = expanded
		chevron.Rotation = expanded and 90 or 0
	end)

	local function makeRightBox(parentObj: Instance, placeholder: string, width: number): TextBox
		local box = Instance.new("TextBox")
		box.Size = UDim2.fromOffset(width, 30)
		box.Position = UDim2.new(1, -width, 0.5, -15)
		box.BackgroundColor3 = Color3.fromRGB(32, 33, 54)
		box.TextColor3 = Color3.fromRGB(238, 240, 255)
		box.PlaceholderText = placeholder
		box.PlaceholderColor3 = Color3.fromRGB(145, 150, 182)
		box.Text = ""
		box.Font = Enum.Font.GothamMedium
		box.TextSize = 12.5
		box.ClearTextOnFocus = false
		box.Parent = parentObj
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", box)
		st.Color = Color3.fromRGB(68, 70, 108)
		st.Thickness = 1
		st.Transparency = 0.45
		return box
	end

	local function makePillButton(parentObj: Instance, text: string, width: number, danger: boolean?): TextButton
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(width, 30)
		btn.Position = UDim2.new(1, -width, 0.5, -15)
		btn.BackgroundColor3 = danger and Color3.fromRGB(98, 42, 66) or Color3.fromRGB(40, 41, 66)
		btn.TextColor3 = danger and Color3.fromRGB(255, 148, 174) or Color3.fromRGB(224, 228, 250)
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 12.5
		btn.Text = text
		btn.AutoButtonColor = false
		btn.Parent = parentObj
		Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
		local st = Instance.new("UIStroke", btn)
		st.Color = danger and Color3.fromRGB(185, 76, 118) or Color3.fromRGB(84, 86, 130)
		st.Thickness = 1
		st.Transparency = 0.35
		return btn
	end

	local function makeDropdown(
		parentObj: Instance,
		width: number,
		getItems: () -> { string },
		getIdx: () -> number,
		setIdx: (number) -> (),
		onSelectName: ((string?) -> ())?
	)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(width, 30)
		btn.Position = UDim2.new(1, -width, 0.5, -15)
		btn.BackgroundColor3 = Color3.fromRGB(32, 33, 54)
		btn.TextColor3 = Color3.fromRGB(228, 232, 252)
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 12.5
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.Parent = parentObj
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", btn)
		st.Color = Color3.fromRGB(68, 70, 108)
		st.Thickness = 1
		st.Transparency = 0.45

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -30, 1, 0)
		lbl.Position = UDim2.fromOffset(12, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextColor3 = Color3.fromRGB(228, 232, 252)
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Text = "Không có"
		lbl.Parent = btn

		local arrow = Instance.new("ImageLabel")
		arrow.Size = UDim2.fromOffset(12, 12)
		arrow.Position = UDim2.new(1, -20, 0.5, -6)
		arrow.BackgroundTransparency = 1
		arrow.Image = CHEVRON_ICON_ID
		arrow.ImageColor3 = Color3.fromRGB(165, 172, 212)
		arrow.Rotation = 90
		arrow.ScaleType = Enum.ScaleType.Fit
		arrow.Parent = btn

		local function syncText()
			local items = getItems()
			local idx = getIdx()
			if #items == 0 then
				lbl.Text = "Không có"
			else
				if idx <= 0 then
					idx = 1
				else
					idx = math.clamp(idx, 1, #items)
				end
				setIdx(idx)
				lbl.Text = tostring(items[idx])
			end
		end

		btn.MouseButton1Click:Connect(function()
			local items = getItems()
			if #items == 0 then
				syncText()
				return
			end
			local cur = getIdx()
			local nextIdx = (cur <= 0) and 1 or ((cur % #items) + 1)
			setIdx(nextIdx)
			syncText()
			if onSelectName then
				onSelectName(items[nextIdx])
			end
		end)

		return btn, syncText
	end

	-- Tên cấu hình mới
	local nameRow = makeRow("NewProfileNameRow", 1, body, 46)
	makeLabel(nameRow, "Tên cấu hình mới", true)
	local nameBox = makeRightBox(nameRow, "Tự động nếu trống", 210)

	-- Tạo cấu hình
	local createRow = makeRow("CreateProfileRow", 2, body, 46)
	makeLabel(createRow, "Tạo cấu hình", true)
	local createBtn = makePillButton(createRow, "Tạo", 66, false)

	local syncDeleteDropdown: () -> () = function() end
	local syncRestoreDropdown: () -> () = function() end
	local syncExportDropdown: () -> () = function() end

	local function syncAllDropdowns()
		syncDeleteDropdown()
		syncRestoreDropdown()
		syncExportDropdown()
	end

	createBtn.MouseButton1Click:Connect(function()
		local rawName = string.gsub(nameBox.Text, "^%s*(.-)%s*$", "%1")
		if rawName == "" then
			rawName = "Config_" .. os.date("%H%M%S")
		end
		table.insert(store.profiles, {
			name = rawName,
			createdAt = os.time(),
			data = cloneSnapshot(state),
		})
		selectedDeleteIdx = #store.profiles
		selectedExportIdx = #store.profiles
		store.activeProfileName = rawName
		nameBox.Text = ""
		saveStore(store)
		syncAllDropdowns()
	end)

	-- Chọn để xóa
	local pickDeleteRow = makeRow("PickDeleteRow", 3, body, 46)
	makeLabel(pickDeleteRow, "Chọn để xóa", true)
	local _, sDel = makeDropdown(
		pickDeleteRow,
		210,
		function()
			local out = {}
			for _, p in ipairs(store.profiles) do
				table.insert(out, tostring(p.name or "Profile"))
			end
			return out
		end,
		function() return selectedDeleteIdx end,
		function(i) selectedDeleteIdx = i end,
		function(pickedName)
			store.activeProfileName = pickedName
			saveStore(store)
		end
	)
	syncDeleteDropdown = sDel

	-- Xóa mục đã chọn
	local deleteRow = makeRow("DeleteProfileRow", 4, body, 46)
	makeLabel(deleteRow, "Xóa mục đã chọn", true)
	local deleteBtn = makePillButton(deleteRow, "Xóa", 66, true)

	deleteBtn.MouseButton1Click:Connect(function()
		if #store.profiles == 0 then
			return
		end
		local idx = math.clamp(selectedDeleteIdx > 0 and selectedDeleteIdx or 1, 1, #store.profiles)
		local removed = table.remove(store.profiles, idx)
		if removed then
			table.insert(store.trash, removed)
			selectedRestoreIdx = #store.trash
			store.lastTrashName = removed.name
			if #store.profiles > 0 then
				local nextIdx = math.clamp(idx, 1, #store.profiles)
				selectedDeleteIdx = nextIdx
				selectedExportIdx = nextIdx
				store.activeProfileName = store.profiles[nextIdx].name
			else
				selectedDeleteIdx = 0
				selectedExportIdx = 0
				store.activeProfileName = nil
			end
			saveStore(store)
			syncAllDropdowns()
		end
	end)

	-- Khôi phục mục đã xóa
	local restoreRow = makeRow("RestoreProfileRow", 5, body, 46)
	makeLabel(restoreRow, "Khôi phục mục đã xóa", true)
	local _, sRes = makeDropdown(
		restoreRow,
		210,
		function()
			local out = {}
			for _, p in ipairs(store.trash) do
				table.insert(out, tostring(p.name or "Profile"))
			end
			return out
		end,
		function() return selectedRestoreIdx end,
		function(i) selectedRestoreIdx = i end,
		function(pickedName)
			store.lastTrashName = pickedName
			saveStore(store)
		end
	)
	syncRestoreDropdown = sRes

	-- Xuất cấu hình
	local exportRow = makeRow("ExportProfileRow", 6, body, 46)
	makeLabel(exportRow, "Xuất cấu hình", true)
	local exportBtn, sExp = makeDropdown(
		exportRow,
		210,
		function()
			local out = {}
			for _, p in ipairs(store.profiles) do
				table.insert(out, tostring(p.name or "Profile"))
			end
			return out
		end,
		function() return selectedExportIdx end,
		function(i) selectedExportIdx = i end,
		function(pickedName)
			store.activeProfileName = pickedName
			saveStore(store)
		end
	)
	syncExportDropdown = sExp

	exportBtn.MouseButton1Click:Connect(function()
		local idx = math.clamp(selectedExportIdx > 0 and selectedExportIdx or 1, 1, #store.profiles)
		local prof = store.profiles[idx]
		local payload = encodeJson(prof or { name = "Current", data = cloneSnapshot(state) })
		lastExportText = "DVH1:" .. encodeBase64Like(payload)
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, lastExportText)
		end
	end)

	-- Nhập text
	local importTextRow = makeRow("ImportTextRow", 7, body, 46)
	makeLabel(importTextRow, "Nhập text", true)
	local importBox = makeRightBox(importTextRow, "Dán text cấu hình", 210)

	-- Nhập cấu hình
	local importBtnRow = makeRow("ImportActionRow", 8, body, 46)
	makeLabel(importBtnRow, "Nhập cấu hình", true)
	local importBtn = makePillButton(importBtnRow, "Nhập", 72, false)

	importBtn.MouseButton1Click:Connect(function()
		local raw = string.gsub(importBox.Text, "^%s*(.-)%s*$", "%1")
		if raw == "" then
			raw = lastExportText
		end
		if raw == "" then
			return
		end
		if string.sub(raw, 1, 5) == "DVH1:" then
			raw = decodeBase64Like(string.sub(raw, 6))
		end
		local parsed = decodeJson(raw)
		if type(parsed) ~= "table" then
			return
		end
		local snap = (type(parsed.data) == "table") and parsed.data or parsed
		local profName = tostring(parsed.name or ("Imported_" .. os.date("%H%M%S")))
		table.insert(store.profiles, {
			name = profName,
			createdAt = os.time(),
			data = snap,
		})
		applySnapshot(state, snap)
		selectedDeleteIdx = #store.profiles
		selectedExportIdx = #store.profiles
		store.activeProfileName = profName
		importBox.Text = ""
		saveStore(store)
		syncAllDropdowns()
		refreshVisuals()
	end)

	syncAllDropdowns()

	if type(rows) == "table" and type(rows.registerExternal) == "function" then
		pcall(rows.registerExternal, section)
	end

	return {
		section = section,
		getStore = function()
			return store
		end,
	}
end

return ConfigMod