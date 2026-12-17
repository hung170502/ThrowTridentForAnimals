-- DivineHub/ui/Window.luau
local UserInputService = game:GetService("UserInputService")

local Window = {}

function Window.new(playerGui, state)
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
	mainFrame.BorderSizePixel = 0
	mainFrame.Parent = screenGui
	Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

	local mainStroke = Instance.new("UIStroke")
	mainStroke.Thickness = 1.2
	mainStroke.Parent = mainFrame

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = state.uiScale
	uiScale.Parent = mainFrame

	-- Left Sidebar
	local sidebar = Instance.new("Frame")
	sidebar.Size = UDim2.new(0, 192, 1, 0)
	sidebar.BorderSizePixel = 0
	sidebar.Parent = mainFrame
	Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 14)

	local sideRightBorder = Instance.new("Frame")
	sideRightBorder.Size = UDim2.new(0, 1, 1, 0)
	sideRightBorder.Position = UDim2.new(1, -1, 0, 0)
	sideRightBorder.BorderSizePixel = 0
	sideRightBorder.Parent = sidebar

	-- Brand Header
	local brandBox = Instance.new("Frame")
	brandBox.Size = UDim2.new(1, 0, 0, 58)
	brandBox.BackgroundTransparency = 1
	brandBox.Parent = sidebar

	local logoBadge = Instance.new("Frame")
	logoBadge.Size = UDim2.fromOffset(30, 30)
	logoBadge.Position = UDim2.fromOffset(14, 14)
	logoBadge.BorderSizePixel = 0
	logoBadge.Parent = brandBox
	Instance.new("UICorner", logoBadge).CornerRadius = UDim.new(0, 8)

	local logoGlyph = Instance.new("TextLabel")
	logoGlyph.Size = UDim2.fromScale(1, 1)
	logoGlyph.BackgroundTransparency = 1
	logoGlyph.Font = Enum.Font.GothamBold
	logoGlyph.TextSize = 15
	logoGlyph.Text = "☾"
	logoGlyph.Parent = logoBadge

	local brandTitle = Instance.new("TextLabel")
	brandTitle.Size = UDim2.new(1, -54, 0, 20)
	brandTitle.Position = UDim2.fromOffset(50, 11)
	brandTitle.BackgroundTransparency = 1
	brandTitle.Font = Enum.Font.GothamBold
	brandTitle.TextSize = 14
	brandTitle.TextXAlignment = Enum.TextXAlignment.Left
	brandTitle.Text = "DIVINE"
	brandTitle.Parent = brandBox

	local brandSub = Instance.new("TextLabel")
	brandSub.Size = UDim2.new(1, -54, 0, 16)
	brandSub.Position = UDim2.fromOffset(50, 30)
	brandSub.BackgroundTransparency = 1
	brandSub.Font = Enum.Font.Gotham
	brandSub.TextSize = 11
	brandSub.TextXAlignment = Enum.TextXAlignment.Left
	brandSub.Text = "Steal An Egg"
	brandSub.Parent = brandBox

	-- Nav List
	local navScroll = Instance.new("ScrollingFrame")
	navScroll.Size = UDim2.new(1, 0, 1, -106)
	navScroll.Position = UDim2.fromOffset(0, 60)
	navScroll.CanvasSize = UDim2.fromScale(0, 0)
	navScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	navScroll.ScrollBarThickness = 3
	navScroll.BackgroundTransparency = 1
	navScroll.BorderSizePixel = 0
	navScroll.Parent = sidebar

	local navLayout = Instance.new("UIListLayout")
	navLayout.Padding = UDim.new(0, 4)
	navLayout.SortOrder = Enum.SortOrder.LayoutOrder
	navLayout.Parent = navScroll

	local navPad = Instance.new("UIPadding")
	navPad.PaddingLeft = UDim.new(0, 10)
	navPad.PaddingRight = UDim.new(0, 10)
	navPad.Parent = navScroll

	-- Bottom Search Box
	local searchWrap = Instance.new("Frame")
	searchWrap.Size = UDim2.new(1, -20, 0, 34)
	searchWrap.Position = UDim2.new(0, 10, 1, -44)
	searchWrap.BorderSizePixel = 0
	searchWrap.Parent = sidebar
	Instance.new("UICorner", searchWrap).CornerRadius = UDim.new(0, 8)

	local searchStroke = Instance.new("UIStroke")
	searchStroke.Thickness = 1
	searchStroke.Parent = searchWrap

	local searchIcon = Instance.new("TextLabel")
	searchIcon.Size = UDim2.fromOffset(22, 22)
	searchIcon.Position = UDim2.new(0, 6, 0.5, -11)
	searchIcon.BackgroundTransparency = 1
	searchIcon.Font = Enum.Font.GothamBold
	searchIcon.TextSize = 12
	searchIcon.Text = "⌕"
	searchIcon.Parent = searchWrap

	local searchBox = Instance.new("TextBox")
	searchBox.Size = UDim2.new(1, -34, 1, 0)
	searchBox.Position = UDim2.fromOffset(28, 0)
	searchBox.BackgroundTransparency = 1
	searchBox.Font = Enum.Font.Gotham
	searchBox.TextSize = 12
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.PlaceholderText = "Search features"
	searchBox.Text = ""
	searchBox.ClearTextOnFocus = false
	searchBox.Parent = searchWrap

	-- Right Panel
	local rightPanel = Instance.new("Frame")
	rightPanel.Size = UDim2.new(1, -192, 1, 0)
	rightPanel.Position = UDim2.fromOffset(192, 0)
	rightPanel.BackgroundTransparency = 1
	rightPanel.Parent = mainFrame

	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, 0, 0, 48)
	topBar.BackgroundTransparency = 1
	topBar.Parent = rightPanel

	local topDivider = Instance.new("Frame")
	topDivider.Size = UDim2.new(1, 0, 0, 1)
	topDivider.Position = UDim2.new(0, 0, 1, -1)
	topDivider.BorderSizePixel = 0
	topDivider.Parent = topBar

	local pageTitleLabel = Instance.new("TextLabel")
	pageTitleLabel.Size = UDim2.new(1, -180, 1, 0)
	pageTitleLabel.Position = UDim2.fromOffset(22, 0)
	pageTitleLabel.BackgroundTransparency = 1
	pageTitleLabel.Font = Enum.Font.GothamBold
	pageTitleLabel.TextSize = 14
	pageTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	pageTitleLabel.Text = "TRAIN"
	pageTitleLabel.Parent = topBar

	local statusPill = Instance.new("TextLabel")
	statusPill.Size = UDim2.fromOffset(104, 24)
	statusPill.Position = UDim2.new(1, -116, 0.5, -12)
	statusPill.Font = Enum.Font.GothamMedium
	statusPill.TextSize = 11
	statusPill.Text = "• Auto Train: OFF"
	statusPill.BorderSizePixel = 0
	statusPill.Parent = topBar
	Instance.new("UICorner", statusPill).CornerRadius = UDim.new(1, 0)

	local collapseBtn = Instance.new("TextButton")
	collapseBtn.Size = UDim2.fromOffset(26, 24)
	collapseBtn.Position = UDim2.new(1, -38, 0.5, -12)
	collapseBtn.Font = Enum.Font.GothamBold
	collapseBtn.TextSize = 14
	collapseBtn.Text = "-"
	collapseBtn.BorderSizePixel = 0
	collapseBtn.Parent = topBar
	Instance.new("UICorner", collapseBtn).CornerRadius = UDim.new(0, 6)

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
		rightPanel.Size = state.minimized and UDim2.fromScale(1, 1) or UDim2.new(1, -192, 1, 0)
		rightPanel.Position = state.minimized and UDim2.fromOffset(0, 0) or UDim2.fromOffset(192, 0)
		mainFrame.Size = state.minimized and UDim2.fromOffset(420, 48) or UDim2.fromOffset(780, 480)
		collapseBtn.Text = state.minimized and "+" or "-"
	end)

	return {
		screenGui = screenGui,
		mainFrame = mainFrame,
		mainStroke = mainStroke,
		uiScale = uiScale,
		sidebar = sidebar,
		sideRightBorder = sideRightBorder,
		logoBadge = logoBadge,
		logoGlyph = logoGlyph,
		brandTitle = brandTitle,
		brandSub = brandSub,
		navScroll = navScroll,
		searchWrap = searchWrap,
		searchStroke = searchStroke,
		searchIcon = searchIcon,
		searchBox = searchBox,
		topBar = topBar,
		topDivider = topDivider,
		pageTitleLabel = pageTitleLabel,
		statusPill = statusPill,
		collapseBtn = collapseBtn,
		contentScroll = contentScroll,
	}
end

return Window
