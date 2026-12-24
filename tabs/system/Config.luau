-- DivineHub/tabs/system/Config.luau
local HttpService = game:GetService("HttpService")

local ConfigMod = {}

local STORAGE_FILE = "DivineHub_profiles_v1.json"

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
	secLayout.Padding = UDim.new(0, 8)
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

	local function makeRowContainer(name: string, order: number, parentObj: Instance, height: number?): Frame
		local row = Instance.new("Frame")
		row.Name = name
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, height or 42)
		row.BackgroundTransparency = 1
		row.Parent = parentObj

		local div = Instance.new("Frame")
		div.Size = UDim2.new(1, 0, 0, 1)
		div.Position = UDim2.new(0, 0, 1, -1)
		div.BackgroundColor3 = Color3.fromRGB(54, 60, 86)
		div.BackgroundTransparency = 0.55
		div.BorderSizePixel = 0
		div.Parent = row
		return row
	end

	local function makeLabel(parentObj: Instance, text: string): TextLabel
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.55, 0, 1, -1)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = Color3.fromRGB(238, 241, 255)
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = parentObj
		return lbl
	end

	-- 1. Tự động lưu
	local autoSaveRow = makeRowContainer("AutoSaveRow", 1, section, 44)
	makeLabel(autoSaveRow, "Tự động lưu")

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.fromOffset(48, 26)
	toggleBtn.Position = UDim2.new(1, -48, 0.5, -13)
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
		toggleBtn.BackgroundColor3 = on and Color3.fromRGB(115, 125, 245) or Color3.fromRGB(38, 42, 62)
		knob.Position = on and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3)
		knob.BackgroundColor3 = Color3.fromRGB(245, 247, 255)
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

	-- 2. HỒ SƠ (collapsible)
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
	headerBtn.Size = UDim2.new(1, 0, 0, 34)
	headerBtn.BackgroundTransparency = 1
	headerBtn.Text = ""
	headerBtn.Parent = profileGroup

	local headerTitle = Instance.new("TextLabel")
	headerTitle.Size = UDim2.new(1, -24, 1, 0)
	headerTitle.BackgroundTransparency = 1
	headerTitle.Text = "❐  HỒ SƠ"
	headerTitle.TextColor3 = Color3.fromRGB(165, 175, 215)
	headerTitle.Font = Enum.Font.GothamBold
	headerTitle.TextSize = 12
	headerTitle.TextXAlignment = Enum.TextXAlignment.Left
	headerTitle.Parent = headerBtn

	local chevron = Instance.new("TextLabel")
	chevron.Size = UDim2.fromOffset(20, 34)
	chevron.Position = UDim2.new(1, -20, 0, 0)
	chevron.BackgroundTransparency = 1
	chevron.Text = "⌄"
	chevron.TextColor3 = Color3.fromRGB(165, 175, 215)
	chevron.Font = Enum.Font.GothamBold
	chevron.TextSize = 14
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
		chevron.Text = expanded and "⌄" or "›"
	end)

	-- Tên cấu hình mới
	local nameRow = makeRowContainer("NewProfileNameRow", 1, body, 42)
	makeLabel(nameRow, "Tên cấu hình mới")

	local nameBox = Instance.new("TextBox")
	nameBox.Size = UDim2.new(0.42, 0, 0, 28)
	nameBox.Position = UDim2.new(0.58, 0, 0.5, -14)
	nameBox.BackgroundColor3 = Color3.fromRGB(28, 31, 46)
	nameBox.TextColor3 = Color3.fromRGB(238, 241, 255)
	nameBox.PlaceholderText = "Tự động nếu trống"
	nameBox.PlaceholderColor3 = Color3.fromRGB(130, 140, 175)
	nameBox.Text = ""
	nameBox.Font = Enum.Font.Gotham
	nameBox.TextSize = 12
	nameBox.ClearTextOnFocus = false
	nameBox.Parent = nameRow
	Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 6)
	local nameStroke = Instance.new("UIStroke", nameBox)
	nameStroke.Color = Color3.fromRGB(54, 60, 86)
	nameStroke.Thickness = 1

	local function makeActionPill(parentObj: Instance, text: string, danger: boolean?): TextButton
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(72, 26)
		btn.Position = UDim2.new(1, -72, 0.5, -13)
		btn.BackgroundColor3 = danger and Color3.fromRGB(88, 32, 48) or Color3.fromRGB(38, 42, 62)
		btn.TextColor3 = danger and Color3.fromRGB(255, 130, 155) or Color3.fromRGB(210, 216, 245)
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 12
		btn.Text = text
		btn.Parent = parentObj
		Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
		local st = Instance.new("UIStroke", btn)
		st.Color = danger and Color3.fromRGB(190, 65, 95) or Color3.fromRGB(70, 78, 112)
		st.Thickness = 1
		return btn
	end

	local function makeDropdownPill(
		parentObj: Instance,
		getItems: () -> { string },
		getIdx: () -> number,
		setIdx: (number) -> (),
		onSelectName: ((string?) -> ())?
	)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.42, 0, 0, 28)
		btn.Position = UDim2.new(0.58, 0, 0.5, -14)
		btn.BackgroundColor3 = Color3.fromRGB(28, 31, 46)
		btn.TextColor3 = Color3.fromRGB(210, 216, 245)
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 12
		btn.Text = "Không có   ⌄"
		btn.Parent = parentObj
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
		local st = Instance.new("UIStroke", btn)
		st.Color = Color3.fromRGB(54, 60, 86)
		st.Thickness = 1

		local function syncText()
			local items = getItems()
			local idx = getIdx()
			if #items == 0 then
				btn.Text = "Không có   ⌄"
			else
				if idx <= 0 then
					idx = 1
				else
					idx = math.clamp(idx, 1, #items)
				end
				setIdx(idx)
				btn.Text = tostring(items[idx]) .. "   ⌄"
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

	local syncDeleteDropdown: () -> () = function() end
	local syncRestoreDropdown: () -> () = function() end
	local syncExportDropdown: () -> () = function() end

	local function syncAllDropdowns()
		syncDeleteDropdown()
		syncRestoreDropdown()
		syncExportDropdown()
	end

	-- Tạo cấu hình
	local createRow = makeRowContainer("CreateProfileRow", 2, body, 42)
	makeLabel(createRow, "Tạo cấu hình")
	local createBtn = makeActionPill(createRow, "Tạo", false)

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
	local pickDeleteRow = makeRowContainer("PickDeleteRow", 3, body, 42)
	makeLabel(pickDeleteRow, "Chọn để xóa")
	local _, sDel = makeDropdownPill(
		pickDeleteRow,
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
	local deleteRow = makeRowContainer("DeleteProfileRow", 4, body, 42)
	makeLabel(deleteRow, "Xóa mục đã chọn")
	local deleteBtn = makeActionPill(deleteRow, "Xóa", true)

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
	local restoreRow = makeRowContainer("RestoreProfileRow", 5, body, 42)
	makeLabel(restoreRow, "Khôi phục mục đã xóa")
	local restoreBtn, sRes = makeDropdownPill(
		restoreRow,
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

	restoreBtn.MouseButton1Click:Connect(function()
		if #store.trash == 0 then
			return
		end
		local idx = math.clamp(selectedRestoreIdx > 0 and selectedRestoreIdx or 1, 1, #store.trash)
		local restored = table.remove(store.trash, idx)
		if restored then
			table.insert(store.profiles, restored)
			selectedDeleteIdx = #store.profiles
			selectedExportIdx = #store.profiles
			store.activeProfileName = restored.name
			if #store.trash > 0 then
				selectedRestoreIdx = math.clamp(idx, 1, #store.trash)
				store.lastTrashName = store.trash[selectedRestoreIdx].name
			else
				selectedRestoreIdx = 0
				store.lastTrashName = nil
			end
			applySnapshot(state, restored.data)
			saveStore(store)
			syncAllDropdowns()
			refreshVisuals()
		end
	end)

	-- Xuất cấu hình
	local exportRow = makeRowContainer("ExportProfileRow", 6, body, 42)
	makeLabel(exportRow, "Xuất cấu hình")
	local exportBtn, sExp = makeDropdownPill(
		exportRow,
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
	local importTextRow = makeRowContainer("ImportTextRow", 7, body, 42)
	makeLabel(importTextRow, "Nhập text")

	local importBox = Instance.new("TextBox")
	importBox.Size = UDim2.new(0.42, 0, 0, 28)
	importBox.Position = UDim2.new(0.58, 0, 0.5, -14)
	importBox.BackgroundColor3 = Color3.fromRGB(28, 31, 46)
	importBox.TextColor3 = Color3.fromRGB(238, 241, 255)
	importBox.PlaceholderText = "Dán text cấu hình"
	importBox.PlaceholderColor3 = Color3.fromRGB(130, 140, 175)
	importBox.Text = ""
	importBox.Font = Enum.Font.Gotham
	importBox.TextSize = 12
	importBox.ClearTextOnFocus = false
	importBox.Parent = importTextRow
	Instance.new("UICorner", importBox).CornerRadius = UDim.new(0, 6)
	local impStroke = Instance.new("UIStroke", importBox)
	impStroke.Color = Color3.fromRGB(54, 60, 86)
	impStroke.Thickness = 1

	-- Nhập cấu hình
	local importBtnRow = makeRowContainer("ImportActionRow", 8, body, 42)
	makeLabel(importBtnRow, "Nhập cấu hình")
	local importBtn = makeActionPill(importBtnRow, "Nhập", false)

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