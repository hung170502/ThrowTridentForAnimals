-- DivineHub/tabs/system/Rows.luau
local UserInputService = game:GetService("UserInputService")

local Rows = {}

local function applyToneShade(col: Color3, tone: number): Color3
    if typeof(col) ~= "Color3" or type(tone) ~= "number" or tone == 0 then
        return col
    end
    local h, s, v = col:ToHSV()
    local t = math.clamp(tone, -100, 100) / 100

    if t < 0 then
        local amt = -t
        local nextV = math.clamp(v * (1 - amt * 0.45), 0.15, 1)
        local nextS = math.clamp(s + amt * 0.2, 0, 1)
        return Color3.fromHSV(h, nextS, nextV)
    else
        local amt = t
        local nextV = math.clamp(v + (1 - v) * (amt * 0.55), 0, 1)
        local nextS = math.clamp(s * (1 - amt * 0.35), 0, 1)
        return Color3.fromHSV(h, nextS, nextV)
    end
end

function Rows.new(themeMod, state, onStyleDirty)
    local registry = {
        headers = {},
        subHeaders = {},
        dividers = {},
        labels = {},
        mutedLabels = {},
        pills = {},
        inputs = {},
        toggles = {},
        sliders = {},
        swatches = {},
    }

    local function getPal()
        local base = themeMod.getActivePalette(state)
        local tone = tonumber(state.hueTone) or 50
        if tone == 0 then
            return base
        end

        local pal = table.clone(base)
        if pal.Accent then
            pal.Accent = applyToneShade(pal.Accent, tone)
        end
        if pal.BgMain then
            pal.BgMain = applyToneShade(pal.BgMain, tone * 0.35)
        end
        if pal.BgSidebar then
            pal.BgSidebar = applyToneShade(pal.BgSidebar, tone * 0.35)
        end
        if pal.BgCard then
            pal.BgCard = applyToneShade(pal.BgCard, tone * 0.4)
        end
        if pal.BgControl then
            pal.BgControl = applyToneShade(pal.BgControl, tone * 0.45)
        end
        if pal.Line then
            pal.Line = applyToneShade(pal.Line, tone * 0.4)
        end
        return pal
    end

    local function createGroupHeader(parent: Instance, idxText: string?, titleText: string, order: number)
        local wrap = Instance.new("Frame")
        wrap.Name = "SectionHeader_" .. tostring(order)
        wrap.LayoutOrder = order
        wrap.Size = UDim2.new(1, 0, 0, idxText and 28 or 24)
        wrap.BackgroundTransparency = 1
        wrap.Parent = parent

        local xOffset = 0
        if idxText then
            local idxLbl = Instance.new("TextLabel")
            idxLbl.Position = UDim2.new(0, 0, 0, 0)
            idxLbl.Size = UDim2.new(0, 24, 1, 0)
            idxLbl.BackgroundTransparency = 1
            idxLbl.Font = Enum.Font.GothamBold
            idxLbl.TextSize = 11
            idxLbl.TextXAlignment = Enum.TextXAlignment.Left
            idxLbl.Text = idxText
            idxLbl.Parent = wrap
            table.insert(registry.mutedLabels, idxLbl)
            xOffset = 26
        end

        local titleLbl = Instance.new("TextLabel")
        titleLbl.Position = UDim2.new(0, xOffset, 0, 0)
        titleLbl.AutomaticSize = Enum.AutomaticSize.X
        titleLbl.Size = UDim2.new(0, 0, 1, 0)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = Enum.Font.GothamBold
        titleLbl.TextSize = 11.5
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.Text = string.upper(titleText)
        titleLbl.Parent = wrap
        table.insert(registry.headers, titleLbl)

        local line = Instance.new("Frame")
        line.AnchorPoint = Vector2.new(1, 0.5)
        line.Position = UDim2.new(1, 0, 0.5, 0)
        line.Size = UDim2.new(0.62, 0, 0, 1)
        line.BorderSizePixel = 0
        line.Parent = wrap
        table.insert(registry.dividers, line)

        return wrap
    end

    local function createCollapsibleGroup(parent: Instance, titleText: string, iconKind: string, order: number, defaultExpanded: boolean?)
        local expanded = (defaultExpanded ~= false)

        local container = Instance.new("Frame")
        container.Name = "Group_" .. titleText
        container.LayoutOrder = order
        container.Size = UDim2.new(1, 0, 0, 0)
        container.AutomaticSize = Enum.AutomaticSize.Y
        container.BackgroundTransparency = 1
        container.Parent = parent

        local mainLayout = Instance.new("UIListLayout")
        mainLayout.Padding = UDim.new(0, 0)
        mainLayout.SortOrder = Enum.SortOrder.LayoutOrder
        mainLayout.Parent = container

        local headerBtn = Instance.new("TextButton")
        headerBtn.LayoutOrder = 1
        headerBtn.Size = UDim2.new(1, 0, 0, 34)
        headerBtn.BackgroundTransparency = 1
        headerBtn.Text = ""
        headerBtn.AutoButtonColor = false
        headerBtn.Parent = container

        local badge = Instance.new("Frame")
        badge.Position = UDim2.new(0, 0, 0.5, -11)
        badge.Size = UDim2.fromOffset(22, 22)
        badge.BorderSizePixel = 0
        badge.Parent = headerBtn
        Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

        local badgeStroke = Instance.new("UIStroke")
        badgeStroke.Thickness = 1
        badgeStroke.Parent = badge

        local iconLbl = Instance.new("TextLabel")
        iconLbl.Size = UDim2.fromScale(1, 1)
        iconLbl.BackgroundTransparency = 1
        iconLbl.Font = Enum.Font.GothamBold
        iconLbl.TextSize = 11
        iconLbl.Text = iconKind
        iconLbl.Parent = badge

        local titleLbl = Instance.new("TextLabel")
        titleLbl.Position = UDim2.new(0, 30, 0, 0)
        titleLbl.Size = UDim2.new(0, 150, 1, 0)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = Enum.Font.GothamBold
        titleLbl.TextSize = 11
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.Text = string.upper(titleText)
        titleLbl.Parent = headerBtn

        local line = Instance.new("Frame")
        line.Position = UDim2.new(0, 184, 0.5, 0)
        line.Size = UDim2.new(1, -206, 0, 1)
        line.BorderSizePixel = 0
        line.Parent = headerBtn

        local chevron = Instance.new("TextLabel")
        chevron.AnchorPoint = Vector2.new(1, 0.5)
        chevron.Position = UDim2.new(1, -2, 0.5, 0)
        chevron.Size = UDim2.fromOffset(16, 16)
        chevron.BackgroundTransparency = 1
        chevron.Font = Enum.Font.GothamBold
        chevron.TextSize = 12
        chevron.Text = expanded and "v" or ">"
        chevron.Parent = headerBtn

        local body = Instance.new("Frame")
        body.Name = "Body"
        body.LayoutOrder = 2
        body.Size = UDim2.new(1, 0, 0, 0)
        body.AutomaticSize = Enum.AutomaticSize.Y
        body.BackgroundTransparency = 1
        body.Visible = expanded
        body.Parent = container

        local bodyLayout = Instance.new("UIListLayout")
        bodyLayout.Padding = UDim.new(0, 0)
        bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
        bodyLayout.Parent = body

        headerBtn.MouseButton1Click:Connect(function()
            expanded = not expanded
            body.Visible = expanded
            chevron.Text = expanded and "v" or ">"
        end)

        table.insert(registry.subHeaders, {
            badge = badge,
            badgeStroke = badgeStroke,
            iconLbl = iconLbl,
            titleLbl = titleLbl,
            line = line,
            chevron = chevron,
        })

        return container, body
    end

    local function attachRowDivider(parent: Instance, showDivider: boolean?)
        if showDivider == false then
            return
        end
        local div = Instance.new("Frame")
        div.Name = "RowDivider"
        div.Position = UDim2.new(0, 0, 1, -1)
        div.Size = UDim2.new(1, 0, 0, 1)
        div.BorderSizePixel = 0
        div.Parent = parent
        table.insert(registry.dividers, div)
    end

    local function createBaseRow(parent: Instance, labelText: string, order: number, showDivider: boolean?)
        local row = Instance.new("Frame")
        row.Name = "Row_" .. tostring(order)
        row.LayoutOrder = order
        row.Size = UDim2.new(1, 0, 0, 44)
        row.BackgroundTransparency = 1
        row.Parent = parent

        local lbl = Instance.new("TextLabel")
        lbl.Position = UDim2.new(0, 0, 0, 0)
        lbl.Size = UDim2.new(0.56, 0, 1, -1)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 12.5
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Text = labelText
        lbl.Parent = row
        table.insert(registry.labels, lbl)

        attachRowDivider(row, showDivider)
        return row, lbl
    end

    local function createSublineInfo(parent: Instance, text: string, order: number, showDivider: boolean?)
        local row = Instance.new("Frame")
        row.LayoutOrder = order
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundTransparency = 1
        row.Parent = parent

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, -1)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 11.5
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Text = text
        lbl.Parent = row
        table.insert(registry.mutedLabels, lbl)

        attachRowDivider(row, showDivider)
        return lbl
    end

    local function createPillButton(parent: Instance, labelText: string, btnText: string, order: number, onClick: (TextButton) -> (), danger: boolean?, showDivider: boolean?)
        local row = createBaseRow(parent, labelText, order, showDivider)

        local btn = Instance.new("TextButton")
        btn.AnchorPoint = Vector2.new(1, 0.5)
        btn.Position = UDim2.new(1, 0, 0.5, 0)
        btn.AutomaticSize = Enum.AutomaticSize.X
        btn.Size = UDim2.new(0, 0, 0, 30)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11.5
        btn.AutoButtonColor = false
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 14)
        pad.PaddingRight = UDim.new(0, 14)
        pad.Parent = btn

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 1
        stroke.Parent = btn

        btn.Text = btnText
        btn.MouseButton1Click:Connect(function()
            onClick(btn)
        end)

        table.insert(registry.pills, {
            btn = btn,
            stroke = stroke,
            danger = danger == true,
        })
        return row, btn
    end

    local function createDropdownRow(parent: Instance, labelText: string, options: { string }, initialIdx: number, order: number, onChange: (string, number) -> (), showDivider: boolean?)
        local row = createBaseRow(parent, labelText, order, showDivider)
        local idx = math.clamp(initialIdx or 1, 1, math.max(1, #options))

        local btn = Instance.new("TextButton")
        btn.AnchorPoint = Vector2.new(1, 0.5)
        btn.Position = UDim2.new(1, 0, 0.5, 0)
        btn.Size = UDim2.new(0, 168, 0, 30)
        btn.Font = Enum.Font.GothamMedium
        btn.TextSize = 11.5
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.AutoButtonColor = false
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 12)
        pad.PaddingRight = UDim.new(0, 10)
        pad.Parent = btn

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 1
        stroke.Parent = btn

        local arrow = Instance.new("TextLabel")
        arrow.AnchorPoint = Vector2.new(1, 0.5)
        arrow.Position = UDim2.new(1, 0, 0.5, 0)
        arrow.Size = UDim2.fromOffset(14, 14)
        arrow.BackgroundTransparency = 1
        arrow.Font = Enum.Font.GothamBold
        arrow.TextSize = 11
        arrow.Text = "v"
        arrow.Parent = btn

        local function refresh()
            btn.Text = options[idx] or ""
        end
        refresh()

        btn.MouseButton1Click:Connect(function()
            if #options > 0 then
                idx = (idx % #options) + 1
                refresh()
                onChange(options[idx], idx)
            end
        end)

        table.insert(registry.pills, {
            btn = btn,
            stroke = stroke,
            arrow = arrow,
            danger = false,
        })
        return row, btn
    end

    local function createUnderlineInputRow(parent: Instance, labelText: string, placeholder: string, initialText: string, order: number, onChanged: (string) -> (), showDivider: boolean?)
        local row = createBaseRow(parent, labelText, order, showDivider)

        local boxWrap = Instance.new("Frame")
        boxWrap.AnchorPoint = Vector2.new(1, 0.5)
        boxWrap.Position = UDim2.new(1, 0, 0.5, 0)
        boxWrap.Size = UDim2.new(0, 184, 0, 32)
        boxWrap.BorderSizePixel = 0
        boxWrap.Parent = row
        Instance.new("UICorner", boxWrap).CornerRadius = UDim.new(0, 6)

        local box = Instance.new("TextBox")
        box.Size = UDim2.new(1, -16, 1, -4)
        box.Position = UDim2.new(0, 8, 0, 2)
        box.BackgroundTransparency = 1
        box.Font = Enum.Font.GothamMedium
        box.TextSize = 11.5
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.ClearTextOnFocus = false
        box.PlaceholderText = placeholder
        box.Text = initialText or ""
        box.Parent = boxWrap

        local underline = Instance.new("Frame")
        underline.Position = UDim2.new(0, 8, 1, -5)
        underline.Size = UDim2.new(1, -16, 0, 1)
        underline.BorderSizePixel = 0
        underline.Parent = boxWrap

        box:GetPropertyChangedSignal("Text"):Connect(function()
            onChanged(box.Text)
        end)

        table.insert(registry.inputs, {
            wrap = boxWrap,
            box = box,
            underline = underline,
        })
        return row, box
    end

    local function createToggleRow(parent: Instance, labelText: string, initial: boolean, order: number, onChanged: (boolean) -> (), showDivider: boolean?)
        local row, lbl = createBaseRow(parent, labelText, order, showDivider)
        local active = initial == true

        local track = Instance.new("TextButton")
        track.AnchorPoint = Vector2.new(1, 0.5)
        track.Position = UDim2.new(1, 0, 0.5, 0)
        track.Size = UDim2.fromOffset(44, 24)
        track.Text = ""
        track.AutoButtonColor = false
        track.BorderSizePixel = 0
        track.Parent = row
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(18, 18)
        knob.Position = active and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
        knob.BorderSizePixel = 0
        knob.Parent = track
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

        local function paint(pal)
            track.BackgroundColor3 = active and pal.Accent or pal.BgControl
            knob.BackgroundColor3 = active and Color3.fromRGB(255, 255, 255) or pal.Text
            knob.Position = active and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
        end

        track.MouseButton1Click:Connect(function()
            active = not active
            paint(getPal())
            onChanged(active)
        end)

        table.insert(registry.toggles, {
            label = lbl,
            paint = paint,
        })
        return row, track, function(v: boolean)
            active = v
            paint(getPal())
        end
    end

    local function createSliderRow(parent: Instance, labelText: string, minVal: number, maxVal: number, initialVal: number, suffix: string, order: number, onChanged: (number) -> (), showDivider: boolean?)
        local row, lbl = createBaseRow(parent, labelText, order, showDivider)
        local current = math.clamp(initialVal or minVal, minVal, maxVal)

        local valBadge = Instance.new("TextLabel")
        valBadge.AnchorPoint = Vector2.new(1, 0.5)
        valBadge.Position = UDim2.new(1, 0, 0.5, 0)
        valBadge.Size = UDim2.fromOffset(54, 26)
        valBadge.Font = Enum.Font.GothamBold
        valBadge.TextSize = 11.5
        valBadge.Parent = row
        Instance.new("UICorner", valBadge).CornerRadius = UDim.new(0, 7)

        local valStroke = Instance.new("UIStroke")
        valStroke.Thickness = 1
        valStroke.Parent = valBadge

        local track = Instance.new("TextButton")
        track.AnchorPoint = Vector2.new(1, 0.5)
        track.Position = UDim2.new(1, -66, 0.5, 0)
        track.Size = UDim2.new(0.36, 0, 0, 4)
        track.Text = ""
        track.AutoButtonColor = false
        track.BorderSizePixel = 0
        track.Parent = row
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(0, 0, 1, 0)
        fill.BorderSizePixel = 0
        fill.Parent = track
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

        local thumb = Instance.new("Frame")
        thumb.AnchorPoint = Vector2.new(0.5, 0.5)
        thumb.Position = UDim2.new(0, 0, 0.5, 0)
        thumb.Size = UDim2.fromOffset(12, 12)
        thumb.Rotation = 45
        thumb.BorderSizePixel = 0
        thumb.Parent = track
        Instance.new("UICorner", thumb).CornerRadius = UDim.new(0, 2)

        local dragging = false

        local function syncVisual(v: number)
            current = math.clamp(math.floor(v + 0.5), minVal, maxVal)
            local ratio = (maxVal > minVal) and ((current - minVal) / (maxVal - minVal)) or 0
            fill.Size = UDim2.new(ratio, 0, 1, 0)
            thumb.Position = UDim2.new(ratio, 0, 0.5, 0)
            valBadge.Text = tostring(current) .. (suffix or "")
        end

        local function updateFromX(xPos: number)
            local absPos = track.AbsolutePosition.X
            local absSize = math.max(1, track.AbsoluteSize.X)
            local ratio = math.clamp((xPos - absPos) / absSize, 0, 1)
            local nextVal = minVal + ratio * (maxVal - minVal)
            syncVisual(nextVal)
            onChanged(current)
        end

        track.MouseButton1Down:Connect(function(x)
            dragging = true
            updateFromX(x)
        end)

        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                updateFromX(input.Position.X)
            end
        end)

        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)

        syncVisual(current)

        table.insert(registry.sliders, {
            label = lbl,
            track = track,
            fill = fill,
            thumb = thumb,
            valBadge = valBadge,
            valStroke = valStroke,
        })
        return row, syncVisual
    end

    local function createKeybindRow(parent: Instance, labelText: string, initialKey: Enum.KeyCode, order: number, onChanged: (Enum.KeyCode) -> (), showDivider: boolean?)
        local row = createBaseRow(parent, labelText, order, showDivider)
        local currentKey = initialKey or Enum.KeyCode.LeftControl
        local listening = false

        local btn = Instance.new("TextButton")
        btn.AnchorPoint = Vector2.new(1, 0.5)
        btn.Position = UDim2.new(1, 0, 0.5, 0)
        btn.Size = UDim2.fromOffset(58, 28)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11.5
        btn.AutoButtonColor = false
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 1
        stroke.Parent = btn

        local function formatKey(kc: Enum.KeyCode): string
            if kc == Enum.KeyCode.LeftControl then
                return "LCtrl"
            elseif kc == Enum.KeyCode.RightControl then
                return "RCtrl"
            end
            return kc.Name
        end

        btn.Text = formatKey(currentKey)

        btn.MouseButton1Click:Connect(function()
            listening = true
            btn.Text = "..."
        end)

        UserInputService.InputBegan:Connect(function(input, gp)
            if listening and not gp and input.UserInputType == Enum.UserInputType.Keyboard then
                listening = false
                currentKey = input.KeyCode
                btn.Text = formatKey(currentKey)
                onChanged(currentKey)
            end
        end)

        table.insert(registry.pills, {
            btn = btn,
            stroke = stroke,
            danger = false,
        })
        return row, btn
    end

    local function createStatsRow(parent: Instance, leftTitle: string, leftVal: string, rightTitle: string, rightVal: string, order: number, showDivider: boolean?)
        local row = Instance.new("Frame")
        row.Name = "StatsRow_" .. tostring(order)
        row.LayoutOrder = order
        row.Size = UDim2.new(1, 0, 0, 54)
        row.BackgroundTransparency = 1
        row.Parent = parent

        local function makeHalf(halfParent: Instance, okType: boolean, tText: string, vText: string)
            local icon = Instance.new("TextLabel")
            icon.AnchorPoint = Vector2.new(0, 0.5)
            icon.Position = UDim2.new(0, 2, 0.5, 0)
            icon.Size = UDim2.fromOffset(22, 22)
            icon.BackgroundTransparency = 1
            icon.Font = Enum.Font.GothamBold
            icon.TextSize = 13
            icon.Text = okType and "✓" or "⌛"
            icon.TextColor3 = okType and Color3.fromRGB(98, 204, 132) or Color3.fromRGB(235, 178, 86)
            icon.Parent = halfParent

            local tLbl = Instance.new("TextLabel")
            tLbl.Position = UDim2.new(0, 30, 0, 9)
            tLbl.Size = UDim2.new(1, -34, 0, 14)
            tLbl.BackgroundTransparency = 1
            tLbl.Font = Enum.Font.GothamBold
            tLbl.TextSize = 10.5
            tLbl.TextXAlignment = Enum.TextXAlignment.Left
            tLbl.Text = tText
            tLbl.Parent = halfParent
            table.insert(registry.mutedLabels, tLbl)

            local vLbl = Instance.new("TextLabel")
            vLbl.Position = UDim2.new(0, 30, 0, 24)
            vLbl.Size = UDim2.new(1, -34, 0, 18)
            vLbl.BackgroundTransparency = 1
            vLbl.Font = Enum.Font.GothamBold
            vLbl.TextSize = 13.5
            vLbl.TextXAlignment = Enum.TextXAlignment.Left
            vLbl.Text = vText
            vLbl.Parent = halfParent
            table.insert(registry.labels, vLbl)

            return vLbl
        end

        local leftHalf = Instance.new("Frame")
        leftHalf.Size = UDim2.new(0.5, -8, 1, -2)
        leftHalf.Position = UDim2.new(0, 0, 0, 0)
        leftHalf.BackgroundTransparency = 1
        leftHalf.Parent = row

        local midBar = Instance.new("Frame")
        midBar.AnchorPoint = Vector2.new(0.5, 0.5)
        midBar.Position = UDim2.new(0.5, 0, 0.5, -1)
        midBar.Size = UDim2.new(0, 2, 0, 34)
        midBar.BorderSizePixel = 0
        midBar.Parent = row
        table.insert(registry.dividers, midBar)

        local rightHalf = Instance.new("Frame")
        rightHalf.Size = UDim2.new(0.5, -8, 1, -2)
        rightHalf.Position = UDim2.new(0.5, 14, 0, 0)
        rightHalf.BackgroundTransparency = 1
        rightHalf.Parent = row

        local leftV = makeHalf(leftHalf, true, leftTitle, leftVal)
        local rightV = makeHalf(rightHalf, false, rightTitle, rightVal)

        attachRowDivider(row, showDivider)
        return leftV, rightV
    end

    local function createPaletteGrid(parent: Instance, palettes: { any }, order: number, onSelect: (number) -> (), showDivider: boolean?)
        local wrap = Instance.new("Frame")
        wrap.LayoutOrder = order
        wrap.Size = UDim2.new(1, 0, 0, 0)
        wrap.AutomaticSize = Enum.AutomaticSize.Y
        wrap.BackgroundTransparency = 1
        wrap.Parent = parent

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 12)
        pad.Parent = wrap

        local grid = Instance.new("UIGridLayout")
        grid.CellSize = UDim2.new(0.25, -6, 0, 86)
        grid.CellPadding = UDim2.fromOffset(8, 8)
        grid.SortOrder = Enum.SortOrder.LayoutOrder
        grid.Parent = wrap

        for i, palDef in ipairs(palettes) do
            local cardBtn = Instance.new("TextButton")
            cardBtn.Name = "Palette_" .. tostring(i)
            cardBtn.LayoutOrder = i
            cardBtn.Text = ""
            cardBtn.AutoButtonColor = false
            cardBtn.Parent = wrap
            Instance.new("UICorner", cardBtn).CornerRadius = UDim.new(0, 10)

            local stroke = Instance.new("UIStroke")
            stroke.Thickness = 1
            stroke.Parent = cardBtn

            local cA = palDef.OrbA or palDef.Accent or Color3.fromRGB(115, 125, 245)
            local cB = palDef.OrbB or cA

            local orb = Instance.new("Frame")
            orb.AnchorPoint = Vector2.new(0.5, 0)
            orb.Position = UDim2.new(0.5, 0, 0, 12)
            orb.Size = UDim2.fromOffset(36, 36)
            orb.BackgroundColor3 = cA
            orb.BorderSizePixel = 0
            orb.Parent = cardBtn
            Instance.new("UICorner", orb).CornerRadius = UDim.new(1, 0)

            local grad = Instance.new("UIGradient")
            grad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, cA),
                ColorSequenceKeypoint.new(1, cB),
            })
            grad.Rotation = 135
            grad.Parent = orb

            local highlight = Instance.new("Frame")
            highlight.Position = UDim2.new(0.2, 0, 0.18, 0)
            highlight.Size = UDim2.fromOffset(7, 7)
            highlight.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            highlight.BackgroundTransparency = 0.25
            highlight.BorderSizePixel = 0
            highlight.Parent = orb
            Instance.new("UICorner", highlight).CornerRadius = UDim.new(1, 0)

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Position = UDim2.new(0, 4, 1, -24)
            nameLbl.Size = UDim2.new(1, -8, 0, 18)
            nameLbl.BackgroundTransparency = 1
            nameLbl.Font = Enum.Font.GothamMedium
            nameLbl.TextSize = 11
            nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nameLbl.Text = palDef.Name or ("Theme " .. tostring(i))
            nameLbl.Parent = cardBtn

            cardBtn.MouseButton1Click:Connect(function()
                onSelect(i)
                if type(onStyleDirty) == "function" then
                    onStyleDirty()
                end
            end)

            table.insert(registry.swatches, {
                index = i,
                btn = cardBtn,
                stroke = stroke,
                label = nameLbl,
            })
        end

        attachRowDivider(wrap, showDivider)
        return wrap
    end

    local function applyTheme()
        local pal = getPal()

        for _, h in ipairs(registry.headers) do
            h.TextColor3 = pal.Text
        end
        for _, m in ipairs(registry.mutedLabels) do
            m.TextColor3 = pal.Muted
        end
        for _, l in ipairs(registry.labels) do
            l.TextColor3 = pal.Text
        end
        for _, d in ipairs(registry.dividers) do
            d.BackgroundColor3 = pal.Line
        end
        for _, sh in ipairs(registry.subHeaders) do
            sh.badge.BackgroundColor3 = pal.BgCard
            sh.badgeStroke.Color = pal.Line
            sh.iconLbl.TextColor3 = pal.Accent
            sh.titleLbl.TextColor3 = pal.Text
            sh.line.BackgroundColor3 = pal.Line
            sh.chevron.TextColor3 = pal.Muted
        end
        for _, p in ipairs(registry.pills) do
            p.btn.BackgroundColor3 = pal.BgControl
            p.btn.TextColor3 = p.danger and Color3.fromRGB(238, 108, 128) or pal.Text
            p.stroke.Color = p.danger and Color3.fromRGB(165, 62, 82) or pal.Line
            if p.arrow then
                p.arrow.TextColor3 = pal.Muted
            end
        end
        for _, inp in ipairs(registry.inputs) do
            inp.wrap.BackgroundColor3 = pal.BgCard
            inp.box.TextColor3 = pal.Text
            inp.box.PlaceholderColor3 = pal.Muted
            inp.underline.BackgroundColor3 = pal.Line:Lerp(pal.Accent, 0.35)
        end
        for _, t in ipairs(registry.toggles) do
            t.label.TextColor3 = pal.Text
            t.paint(pal)
        end
        for _, sl in ipairs(registry.sliders) do
            sl.label.TextColor3 = pal.Text
            sl.track.BackgroundColor3 = pal.BgControl
            sl.fill.BackgroundColor3 = pal.Accent
            sl.thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            sl.valBadge.BackgroundColor3 = pal.BgControl
            sl.valBadge.TextColor3 = pal.Text
            sl.valStroke.Color = pal.Line
        end
        for _, sw in ipairs(registry.swatches) do
            local active = (sw.index == (state.paletteIndex or 1))
            sw.btn.BackgroundColor3 = pal.BgCard
            sw.stroke.Color = active and pal.Text or pal.Line
            sw.stroke.Thickness = active and 1.6 or 1
            sw.label.TextColor3 = active and pal.Text or pal.Muted
        end
    end

    return {
        createGroupHeader = createGroupHeader,
        createCollapsibleGroup = createCollapsibleGroup,
        createSublineInfo = createSublineInfo,
        createPillButton = createPillButton,
        createDropdownRow = createDropdownRow,
        createUnderlineInputRow = createUnderlineInputRow,
        createToggleRow = createToggleRow,
        createSliderRow = createSliderRow,
        createKeybindRow = createKeybindRow,
        createStatsRow = createStatsRow,
        createPaletteGrid = createPaletteGrid,
        applyTheme = applyTheme,
    }
end

return Rows