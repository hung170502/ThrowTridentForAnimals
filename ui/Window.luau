-- DivineHub/ui/Window.luau
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")

local FPS_ICON_ID = "rbxassetid://128279962545721"
local PING_ICON_ID = "rbxassetid://104941258142372"

local Window = {}

function Window.new(playerGui, state)
	state = type(state) == "table" and state or {}
	local localPlayer = Players.LocalPlayer

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "DivineStyleHubUI"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainWindow"
	mainFrame.Size = UDim2.fromOffset(780, 480)
	mainFrame.Position = UDim2.fromScale(0.5, 0.5)
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 39)
	mainFrame.BorderSizePixel = 0
	mainFrame.Parent = screenGui
	Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

	local mainStroke = Instance.new("UIStroke")
	mainStroke.Thickness = 1.2
	mainStroke.Color = Color3.fromRGB(56, 58, 88)
	mainStroke.Parent = mainFrame

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = tonumber(state.uiScale) or 1
	uiScale.Parent = mainFrame

	local SIDEBAR_WIDTH = 200

	-- Left Sidebar
	local sidebar = Instance.new("Frame")
	sidebar.Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0)
	sidebar.BackgroundColor3 = Color3.fromRGB(19, 21, 38)
	sidebar.BorderSizePixel = 0
	sidebar.ClipsDescendants = true
	sidebar.Parent = mainFrame
	Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 14)

	local starCoords = {
		{ 0.14, 0.16, 1.5, 0.45 },
		{ 0.84, 0.11, 1.5, 0.50 },
		{ 0.12, 0.25, 2.0, 0.35 },
		{ 0.78, 0.34, 1.5, 0.40 },
		{ 0.88, 0.48, 1.5, 0.45 },
		{ 0.16, 0.62, 1.5, 0.40 },
		{ 0.82, 0.76, 2.0, 0.38 },
		{ 0.18, 0.84, 1.5, 0.45 },
		{ 0.66, 0.89, 1.5, 0.40 },
	}
	for _, st in ipairs(starCoords) do
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(st[3], st[3])
		dot.Position = UDim2.fromScale(st[1], st[2])
		dot.BackgroundColor3 = Color3.fromRGB(220, 226, 255)
		dot.BackgroundTransparency = st[4]
		dot.BorderSizePixel = 0
		dot.ZIndex = 1
		dot.Parent = sidebar
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
	end

	local sideRightBorder = Instance.new("Frame")
	sideRightBorder.Size = UDim2.new(0, 1, 1, 0)
	sideRightBorder.Position = UDim2.new(1, -1, 0, 0)
	sideRightBorder.BackgroundColor3 = Color3.fromRGB(56, 58, 88)
	sideRightBorder.BorderSizePixel = 0
	sideRightBorder.ZIndex = 3
	sideRightBorder.Parent = sidebar

	-- Brand Header
	local brandBox = Instance.new("Frame")
	brandBox.Size = UDim2.new(1, 0, 0, 62)
	brandBox.BackgroundTransparency = 1
	brandBox.ZIndex = 3
	brandBox.Parent = sidebar

	local logoBadge = Instance.new("Frame")
	logoBadge.Size = UDim2.fromOffset(34, 34)
	logoBadge.Position = UDim2.fromOffset(14, 13)
	logoBadge.BackgroundColor3 = Color3.fromRGB(76, 82, 198)
	logoBadge.BackgroundTransparency = 0.72
	logoBadge.BorderSizePixel = 0
	logoBadge.ZIndex = 3
	logoBadge.Parent = brandBox
	Instance.new("UICorner", logoBadge).CornerRadius = UDim.new(1, 0)

	local logoMoon = Instance.new("Frame")
	logoMoon.Size = UDim2.fromOffset(25, 25)
	logoMoon.Position = UDim2.fromScale(0.5, 0.5)
	logoMoon.AnchorPoint = Vector2.new(0.5, 0.5)
	logoMoon.BackgroundColor3 = Color3.fromRGB(244, 246, 255)
	logoMoon.BorderSizePixel = 0
	logoMoon.ZIndex = 4
	logoMoon.Parent = logoBadge
	Instance.new("UICorner", logoMoon).CornerRadius = UDim.new(1, 0)

	local moonGrad = Instance.new("UIGradient")
	moonGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 198, 255))
	moonGrad.Rotation = 135
	moonGrad.Parent = logoMoon

	local logoCutout = Instance.new("Frame")
	logoCutout.Size = UDim2.fromOffset(15, 15)
	logoCutout.Position = UDim2.fromOffset(11, -1)
	logoCutout.BackgroundColor3 = Color3.fromRGB(12, 13, 24)
	logoCutout.BorderSizePixel = 0
	logoCutout.ZIndex = 5
	logoCutout.Parent = logoMoon
	Instance.new("UICorner", logoCutout).CornerRadius = UDim.new(1, 0)

	local cutoutStroke = Instance.new("UIStroke")
	cutoutStroke.Thickness = 1.2
	cutoutStroke.Color = Color3.fromRGB(26, 28, 48)
	cutoutStroke.Parent = logoCutout

	local logoGlyph = Instance.new("TextLabel")
	logoGlyph.Size = UDim2.fromScale(1, 1)
	logoGlyph.Position = UDim2.fromOffset(0, -1)
	logoGlyph.BackgroundTransparency = 1
	logoGlyph.Font = Enum.Font.GothamBold
	logoGlyph.TextSize = 10
	logoGlyph.Text = "×"
	logoGlyph.TextColor3 = Color3.fromRGB(242, 244, 255)
	logoGlyph.ZIndex = 6
	logoGlyph.Parent = logoCutout

	local brandTitle = Instance.new("TextLabel")
	brandTitle.Size = UDim2.new(1, -58, 0, 22)
	brandTitle.Position = UDim2.fromOffset(54, 10)
	brandTitle.BackgroundTransparency = 1
	brandTitle.Font = Enum.Font.GothamBold
	brandTitle.TextSize = 19
	brandTitle.TextXAlignment = Enum.TextXAlignment.Left
	brandTitle.TextColor3 = Color3.fromRGB(242, 244, 255)
	brandTitle.Text = "DIVINE"
	brandTitle.ZIndex = 4
	brandTitle.Parent = brandBox

	local brandSub = Instance.new("TextLabel")
	brandSub.Size = UDim2.new(1, -58, 0, 15)
	brandSub.Position = UDim2.fromOffset(54, 33)
	brandSub.BackgroundTransparency = 1
	brandSub.Font = Enum.Font.Gotham
	brandSub.TextSize = 10.5
	brandSub.TextXAlignment = Enum.TextXAlignment.Left
	brandSub.TextColor3 = Color3.fromRGB(152, 156, 188)
	brandSub.Text = "Steal An Egg  v5.30"
	brandSub.ZIndex = 4
	brandSub.Parent = brandBox

	-- Nav List
	local navScroll = Instance.new("ScrollingFrame")
	navScroll.Size = UDim2.new(1, 0, 1, -114)
	navScroll.Position = UDim2.fromOffset(0, 64)
	navScroll.CanvasSize = UDim2.fromScale(0, 0)
	navScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	navScroll.ScrollBarThickness = 2
	navScroll.BackgroundTransparency = 1
	navScroll.BorderSizePixel = 0
	navScroll.ZIndex = 3
	navScroll.Parent = sidebar

	local navLayout = Instance.new("UIListLayout")
	navLayout.Padding = UDim.new(0, 3)
	navLayout.SortOrder = Enum.SortOrder.LayoutOrder
	navLayout.Parent = navScroll

	local navPad = Instance.new("UIPadding")
	navPad.PaddingLeft = UDim.new(0, 10)
	navPad.PaddingRight = UDim.new(0, 10)
	navPad.Parent = navScroll

	-- Bottom Search Box
	local searchWrap = Instance.new("Frame")
	searchWrap.Size = UDim2.new(1, -24, 0, 33)
	searchWrap.Position = UDim2.new(0, 12, 1, -45)
	searchWrap.BackgroundColor3 = Color3.fromRGB(27, 29, 50)
	searchWrap.BorderSizePixel = 0
	searchWrap.ZIndex = 3
	searchWrap.Parent = sidebar
	Instance.new("UICorner", searchWrap).CornerRadius = UDim.new(0, 9)

	local searchStroke = Instance.new("UIStroke")
	searchStroke.Thickness = 1
	searchStroke.Color = Color3.fromRGB(56, 58, 88)
	searchStroke.Transparency = 0.25
	searchStroke.Parent = searchWrap

	local searchIcon = Instance.new("Frame")
	searchIcon.Size = UDim2.fromOffset(18, 18)
	searchIcon.Position = UDim2.new(0, 9, 0.5, -9)
	searchIcon.BackgroundTransparency = 1
	searchIcon.ZIndex = 4
	searchIcon.Parent = searchWrap

	local searchLens = Instance.new("Frame")
	searchLens.Size = UDim2.fromOffset(9, 9)
	searchLens.Position = UDim2.fromOffset(3, 3)
	searchLens.BackgroundTransparency = 1
	searchLens.ZIndex = 4
	searchLens.Parent = searchIcon
	Instance.new("UICorner", searchLens).CornerRadius = UDim.new(1, 0)

	local searchLensStroke = Instance.new("UIStroke")
	searchLensStroke.Thickness = 1.4
	searchLensStroke.Color = Color3.fromRGB(152, 156, 188)
	searchLensStroke.Parent = searchLens

	local searchHandle = Instance.new("Frame")
	searchHandle.Size = UDim2.fromOffset(5, 1.5)
	searchHandle.Position = UDim2.fromOffset(12.5, 12.5)
	searchHandle.AnchorPoint = Vector2.new(0.5, 0.5)
	searchHandle.Rotation = 45
	searchHandle.BackgroundColor3 = Color3.fromRGB(152, 156, 188)
	searchHandle.BorderSizePixel = 0
	searchHandle.ZIndex = 4
	searchHandle.Parent = searchIcon
	Instance.new("UICorner", searchHandle).CornerRadius = UDim.new(1, 0)

	local sparkleH = Instance.new("Frame")
	sparkleH.Size = UDim2.fromOffset(5, 1)
	sparkleH.Position = UDim2.fromOffset(0, -1)
	sparkleH.BackgroundColor3 = Color3.fromRGB(152, 156, 188)
	sparkleH.BorderSizePixel = 0
	sparkleH.BackgroundTransparency = 0.35
	sparkleH.ZIndex = 4
	sparkleH.Parent = searchWrap

	local sparkleV = Instance.new("Frame")
	sparkleV.Size = UDim2.fromOffset(1, 5)
	sparkleV.Position = UDim2.fromOffset(2, -3)
	sparkleV.BackgroundColor3 = Color3.fromRGB(152, 156, 188)
	sparkleV.BorderSizePixel = 0
	sparkleV.BackgroundTransparency = 0.35
	sparkleV.ZIndex = 4
	sparkleV.Parent = searchWrap

	local searchBox = Instance.new("TextBox")
	searchBox.Size = UDim2.new(1, -36, 1, 0)
	searchBox.Position = UDim2.fromOffset(32, 0)
	searchBox.BackgroundTransparency = 1
	searchBox.Font = Enum.Font.Gotham
	searchBox.TextSize = 11.5
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.TextColor3 = Color3.fromRGB(242, 244, 255)
	searchBox.PlaceholderColor3 = Color3.fromRGB(152, 156, 188)
	searchBox.PlaceholderText = "Search features"
	searchBox.Text = ""
	searchBox.ClearTextOnFocus = false
	searchBox.ZIndex = 4
	searchBox.Parent = searchWrap

	-- Right Panel
	local rightPanel = Instance.new("Frame")
	rightPanel.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, 0)
	rightPanel.Position = UDim2.fromOffset(SIDEBAR_WIDTH, 0)
	rightPanel.BackgroundTransparency = 1
	rightPanel.Parent = mainFrame

	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, 0, 0, 48)
	topBar.BackgroundTransparency = 1
	topBar.Parent = rightPanel

	local topDivider = Instance.new("Frame")
	topDivider.Size = UDim2.new(1, 0, 0, 1)
	topDivider.Position = UDim2.new(0, 0, 1, -1)
	topDivider.BackgroundColor3 = Color3.fromRGB(56, 58, 88)
	topDivider.BorderSizePixel = 0
	topDivider.Parent = topBar

	local pageTitleLabel = Instance.new("TextLabel")
	pageTitleLabel.Size = UDim2.new(1, -240, 1, 0)
	pageTitleLabel.Position = UDim2.fromOffset(22, 0)
	pageTitleLabel.BackgroundTransparency = 1
	pageTitleLabel.Font = Enum.Font.GothamBold
	pageTitleLabel.TextSize = 14
	pageTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	pageTitleLabel.TextColor3 = Color3.fromRGB(242, 244, 255)
	pageTitleLabel.Text = "TRAIN"
	pageTitleLabel.Parent = topBar

	local collapseBtn = Instance.new("TextButton")
	collapseBtn.Size = UDim2.fromOffset(26, 24)
	collapseBtn.Position = UDim2.new(1, -38, 0.5, -12)
	collapseBtn.BackgroundColor3 = Color3.fromRGB(36, 38, 63)
	collapseBtn.TextColor3 = Color3.fromRGB(242, 244, 255)
	collapseBtn.Font = Enum.Font.GothamBold
	collapseBtn.TextSize = 14
	collapseBtn.Text = "-"
	collapseBtn.BorderSizePixel = 0
	collapseBtn.Parent = topBar
	Instance.new("UICorner", collapseBtn).CornerRadius = UDim.new(0, 6)

	local statusPill = Instance.new("TextLabel")
	statusPill.Size = UDim2.fromOffset(132, 24)
	statusPill.Position = UDim2.new(1, -178, 0.5, -12)
	statusPill.AnchorPoint = Vector2.new(1, 0)
	statusPill.BackgroundColor3 = Color3.fromRGB(27, 29, 50)
	statusPill.TextColor3 = Color3.fromRGB(152, 156, 188)
	statusPill.Font = Enum.Font.GothamMedium
	statusPill.TextSize = 11
	statusPill.Text = "IDLE"
	statusPill.BorderSizePixel = 0
	statusPill.Parent = topBar
	Instance.new("UICorner", statusPill).CornerRadius = UDim.new(1, 0)

	local pillPad = Instance.new("UIPadding")
	pillPad.PaddingLeft = UDim.new(0, 10)
	pillPad.PaddingRight = UDim.new(0, 10)
	pillPad.Parent = statusPill

	-- Floating FPS | MS Pill (tách rời hoàn toàn khỏi MainWindow, nổi phía trên mép phải ngoài)
	local perfPill = Instance.new("Frame")
	perfPill.Name = "PerfPill"
	perfPill.AutomaticSize = Enum.AutomaticSize.X
	perfPill.Size = UDim2.fromOffset(0, 32)
	perfPill.Position = UDim2.new(0.5, 0, 0, 12)
	perfPill.AnchorPoint = Vector2.new(0.5, 0)
	perfPill.BackgroundColor3 = Color3.fromRGB(20, 22, 39)
	perfPill.BackgroundTransparency = 0.04
	perfPill.BorderSizePixel = 0
	perfPill.ZIndex = 50
	perfPill.Parent = screenGui
	Instance.new("UICorner", perfPill).CornerRadius = UDim.new(1, 0)

	local perfStroke = Instance.new("UIStroke")
	perfStroke.Color = Color3.fromRGB(72, 76, 118)
	perfStroke.Thickness = 1.1
	perfStroke.Transparency = 0.25
	perfStroke.Parent = perfPill

	local perfPad = Instance.new("UIPadding")
	perfPad.PaddingLeft = UDim.new(0, 12)
	perfPad.PaddingRight = UDim.new(0, 12)
	perfPad.Parent = perfPill

	local perfLayout = Instance.new("UIListLayout")
	perfLayout.FillDirection = Enum.FillDirection.Horizontal
	perfLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	perfLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	perfLayout.Padding = UDim.new(0, 7)
	perfLayout.Parent = perfPill

	local fpsIcon = Instance.new("ImageLabel")
	fpsIcon.Name = "FpsIcon"
	fpsIcon.Size = UDim2.fromOffset(15, 15)
	fpsIcon.BackgroundTransparency = 1
	fpsIcon.Image = FPS_ICON_ID
	fpsIcon.ImageColor3 = Color3.fromRGB(235, 198, 92)
	fpsIcon.ScaleType = Enum.ScaleType.Fit
	fpsIcon.ZIndex = 51
	fpsIcon.Parent = perfPill

	local fpsVal = Instance.new("TextLabel")
	fpsVal.AutomaticSize = Enum.AutomaticSize.X
	fpsVal.Size = UDim2.fromOffset(0, 18)
	fpsVal.BackgroundTransparency = 1
	fpsVal.Font = Enum.Font.GothamBlack
	fpsVal.TextSize = 13
	fpsVal.TextColor3 = Color3.fromRGB(235, 198, 92)
	fpsVal.Text = "60"
	fpsVal.ZIndex = 51
	fpsVal.Parent = perfPill

	local fpsUnit = Instance.new("TextLabel")
	fpsUnit.AutomaticSize = Enum.AutomaticSize.X
	fpsUnit.Size = UDim2.fromOffset(0, 18)
	fpsUnit.BackgroundTransparency = 1
	fpsUnit.Font = Enum.Font.GothamBold
	fpsUnit.TextSize = 10.5
	fpsUnit.TextColor3 = Color3.fromRGB(135, 143, 172)
	fpsUnit.Text = "FPS"
	fpsUnit.ZIndex = 51
	fpsUnit.Parent = perfPill

	local perfDiv = Instance.new("Frame")
	perfDiv.Size = UDim2.fromOffset(1, 14)
	perfDiv.BackgroundColor3 = Color3.fromRGB(88, 94, 124)
	perfDiv.BorderSizePixel = 0
	perfDiv.ZIndex = 51
	perfDiv.Parent = perfPill

	local pingIcon = Instance.new("ImageLabel")
	pingIcon.Name = "PingIcon"
	pingIcon.Size = UDim2.fromOffset(15, 15)
	pingIcon.BackgroundTransparency = 1
	pingIcon.Image = PING_ICON_ID
	pingIcon.ImageColor3 = Color3.fromRGB(122, 226, 142)
	pingIcon.ScaleType = Enum.ScaleType.Fit
	pingIcon.ZIndex = 51
	pingIcon.Parent = perfPill

	local pingVal = Instance.new("TextLabel")
	pingVal.AutomaticSize = Enum.AutomaticSize.X
	pingVal.Size = UDim2.fromOffset(0, 18)
	pingVal.BackgroundTransparency = 1
	pingVal.Font = Enum.Font.GothamBlack
	pingVal.TextSize = 13
	pingVal.TextColor3 = Color3.fromRGB(122, 226, 142)
	pingVal.Text = "0"
	pingVal.ZIndex = 51
	pingVal.Parent = perfPill

	local pingUnit = Instance.new("TextLabel")
	pingUnit.AutomaticSize = Enum.AutomaticSize.X
	pingUnit.Size = UDim2.fromOffset(0, 18)
	pingUnit.BackgroundTransparency = 1
	pingUnit.Font = Enum.Font.GothamBold
	pingUnit.TextSize = 10.5
	pingUnit.TextColor3 = Color3.fromRGB(135, 143, 172)
	pingUnit.Text = "MS"
	pingUnit.ZIndex = 51
	pingUnit.Parent = perfPill

	local function syncPerfPillPosition()
		if not perfPill.Parent or not mainFrame.Parent then
			return
		end
		local absPos = mainFrame.AbsolutePosition
		local absSize = mainFrame.AbsoluteSize
		local pillW = perfPill.AbsoluteSize.X
		local targetX = absPos.X + absSize.X - pillW
		local targetY = absPos.Y - 40
		if targetY < 8 then
			targetY = 8
		end
		perfPill.AnchorPoint = Vector2.new(0, 0)
		perfPill.Position = UDim2.fromOffset(targetX, targetY)
	end

	task.defer(syncPerfPillPosition)
	mainFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(syncPerfPillPosition)
	mainFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncPerfPillPosition)
	perfPill:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncPerfPillPosition)

	-- Perf Loop
	do
		local frames = 0
		local elapsed = 0
		local conn: RBXScriptConnection?
		conn = RunService.RenderStepped:Connect(function(dt: number)
			if not screenGui.Parent then
				if conn then
					conn:Disconnect()
				end
				return
			end
			frames += 1
			elapsed += dt
			if elapsed < 0.5 then
				return
			end

			local fps = math.clamp(math.round(frames / elapsed), 1, 999)
			frames = 0
			elapsed = 0

			fpsVal.Text = tostring(fps)
			local fpsColor = (fps >= 55) and Color3.fromRGB(122, 226, 142)
				or (fps >= 35) and Color3.fromRGB(235, 198, 92)
				or Color3.fromRGB(245, 108, 122)
			fpsVal.TextColor3 = fpsColor
			fpsIcon.ImageColor3 = fpsColor

			local pingMs = 0
			local okPing, pingItem = pcall(function()
				return Stats.Network.ServerStatsItem["Data Ping"]
			end)
			if okPing and pingItem then
				pingMs = math.round(tonumber(pingItem:GetValue()) or 0)
			elseif localPlayer then
				local okAttr, netPing = pcall(function()
					return localPlayer:GetNetworkPing() * 1000
				end)
				if okAttr then
					pingMs = math.round(tonumber(netPing) or 0)
				end
			end

			pingVal.Text = tostring(pingMs)
			local pingColor = (pingMs <= 90) and Color3.fromRGB(122, 226, 142)
				or (pingMs <= 180) and Color3.fromRGB(235, 198, 92)
				or Color3.fromRGB(245, 108, 122)
			pingVal.TextColor3 = pingColor
			pingIcon.ImageColor3 = pingColor
		end)
	end

	-- Dragging TopBar
	do
		local dragging = false
		local dragStart, startPos
		topBar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = mainFrame.Position
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				mainFrame.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	local contentScroll = Instance.new("ScrollingFrame")
	contentScroll.Size = UDim2.new(1, 0, 1, -48)
	contentScroll.Position = UDim2.fromOffset(0, 48)
	contentScroll.CanvasSize = UDim2.fromScale(0, 0)
	contentScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	contentScroll.ScrollBarThickness = 4
	contentScroll.BackgroundTransparency = 1
	contentScroll.BorderSizePixel = 0
	contentScroll.Parent = rightPanel

	local contentLayout = Instance.new("UIListLayout")
	contentLayout.Padding = UDim.new(0, 12)
	contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
	contentLayout.Parent = contentScroll

	local contentPad = Instance.new("UIPadding")
	contentPad.PaddingTop = UDim.new(0, 14)
	contentPad.PaddingBottom = UDim.new(0, 18)
	contentPad.PaddingLeft = UDim.new(0, 22)
	contentPad.PaddingRight = UDim.new(0, 22)
	contentPad.Parent = contentScroll

	collapseBtn.MouseButton1Click:Connect(function()
		state.minimized = not state.minimized
		sidebar.Visible = not state.minimized
		contentScroll.Visible = not state.minimized
		rightPanel.Size = state.minimized and UDim2.fromScale(1, 1) or UDim2.new(1, -SIDEBAR_WIDTH, 1, 0)
		rightPanel.Position = state.minimized and UDim2.fromOffset(0, 0) or UDim2.fromOffset(SIDEBAR_WIDTH, 0)
		mainFrame.Size = state.minimized and UDim2.fromOffset(420, 48) or UDim2.fromOffset(780, 480)
		collapseBtn.Text = state.minimized and "+" or "-"
		task.defer(syncPerfPillPosition)
	end)

	return {
		screenGui = screenGui,
		mainFrame = mainFrame,
		mainStroke = mainStroke,
		uiScale = uiScale,
		sidebar = sidebar,
		sideRightBorder = sideRightBorder,
		logoBadge = logoBadge,
		logoCutout = logoCutout,
		cutoutStroke = cutoutStroke,
		logoGlyph = logoGlyph,
		brandTitle = brandTitle,
		brandSub = brandSub,
		navScroll = navScroll,
		searchWrap = searchWrap,
		searchStroke = searchStroke,
		searchIcon = searchIcon,
		searchIconParts = {
			strokes = { searchLensStroke },
			fills = { searchHandle, sparkleH, sparkleV },
		},
		searchBox = searchBox,
		topBar = topBar,
		topDivider = topDivider,
		pageTitleLabel = pageTitleLabel,
		statusPill = statusPill,
		perfPill = perfPill,
		collapseBtn = collapseBtn,
		contentScroll = contentScroll,
	}
end

return Window