local ATP = AscenssionTalentPresets

ATP.UI = ATP.UI or {}
local UI = ATP.UI

local LAYOUT = {
    frameWidth = 660,
    frameHeight = 480,
    headerHeight = 48,
    leftPanelX = 16,
    leftPanelY = 56,
    leftPanelWidth = 210,
    leftPanelHeight = 354,
    presetRowTop = 29,
    rightX = 244,
    rightWidth = 400,
    columnWidth = 195,
    columnGap = 10,
    nameLabelY = 62,
    nameRowY = 78,
    actionRowY = 117,
    secondaryRowY = 156,
    buttonHeight = 34,
    dividerY = 226,
    detailsLabelY = 238,
    detailsFirstRowY = 258,
    detailRowGap = 24,
    helpY = 356,
    helpHeight = 53,
    rowCount = 8,
    rowHeight = 34,
    statusX = 20,
    statusY = 425,
    statusWidth = 620,
    statusHeight = 39,
}

local COLORS = {
    frame = { 0.025, 0.040, 0.050, 0.985 },
    header = { 0.018, 0.030, 0.038, 1.000 },
    panel = { 0.022, 0.034, 0.042, 0.960 },
    panelRaised = { 0.032, 0.048, 0.058, 0.980 },
    control = { 0.025, 0.038, 0.047, 1.000 },
    controlHover = { 0.035, 0.105, 0.135, 1.000 },
    controlDisabled = { 0.025, 0.029, 0.033, 0.920 },
    row = { 0.030, 0.044, 0.052, 0.960 },
    rowHover = { 0.035, 0.105, 0.135, 0.960 },
    rowSelected = { 0.015, 0.165, 0.245, 0.980 },
    border = { 0.115, 0.165, 0.190, 1.000 },
    borderDark = { 0.045, 0.070, 0.082, 1.000 },
    borderLight = { 0.225, 0.290, 0.320, 1.000 },
    cyan = { 0.050, 0.735, 1.000, 1.000 },
    cyanDim = { 0.020, 0.315, 0.440, 1.000 },
    red = { 1.000, 0.225, 0.180, 1.000 },
    green = { 0.230, 0.950, 0.510, 1.000 },
    yellow = { 1.000, 0.760, 0.220, 1.000 },
    text = { 0.900, 0.935, 0.955, 1.000 },
    textMuted = { 0.570, 0.610, 0.630, 1.000 },
    textDisabled = { 0.390, 0.420, 0.435, 1.000 },
}

local statusColors = {
    info = COLORS.text,
    success = COLORS.green,
    warning = COLORS.yellow,
    error = COLORS.red,
    progress = COLORS.cyan,
}

local CLASS_ICON_TEXTURE = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
local QUESTION_MARK_TEXTURE = "Interface\\Icons\\INV_Misc_QuestionMark"
local ACTION_ICON_TEXTURES = {
    save = "Interface\\Icons\\INV_Misc_Note_01",
    apply = "Interface\\Icons\\Ability_Hunter_MarkedForDeath",
    bars = "Interface\\Icons\\INV_Misc_Gear_01",
    cancel = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
    delete = "Interface\\Icons\\INV_Misc_Bomb_04",
}

local function Trim(value)
    if type(value) ~= "string" then
        return ""
    end
    return string.gsub(value, "^%s*(.-)%s*$", "%1")
end

local function SetTextureColor(texture, color)
    texture:SetTexture(color[1], color[2], color[3], color[4] or 1)
end

local function CreateSolidTexture(parent, layer, color)
    local texture = parent:CreateTexture(nil, layer or "ARTWORK")
    SetTextureColor(texture, color)
    return texture
end

local function AddFrameSkin(frame, backgroundColor, borderColor)
    local background = CreateSolidTexture(frame, "BACKGROUND", backgroundColor)
    background:SetAllPoints(frame)

    local borders = {}
    borders.top = CreateSolidTexture(frame, "BORDER", borderColor)
    borders.top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    borders.top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    borders.top:SetHeight(1)

    borders.bottom = CreateSolidTexture(frame, "BORDER", borderColor)
    borders.bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    borders.bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    borders.bottom:SetHeight(1)

    borders.left = CreateSolidTexture(frame, "BORDER", borderColor)
    borders.left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    borders.left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    borders.left:SetWidth(1)

    borders.right = CreateSolidTexture(frame, "BORDER", borderColor)
    borders.right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    borders.right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    borders.right:SetWidth(1)

    frame.atpBackground = background
    frame.atpBorders = borders
end

local function SetFrameBackground(frame, color)
    if frame and frame.atpBackground then
        SetTextureColor(frame.atpBackground, color)
    end
end

local function SetFrameBorder(frame, color)
    if not frame or not frame.atpBorders then
        return
    end

    for _, texture in pairs(frame.atpBorders) do
        SetTextureColor(texture, color)
    end
end

local function CreatePanel(parent, x, y, width, height, backgroundColor, borderColor)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetWidth(width)
    panel:SetHeight(height)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    AddFrameSkin(panel, backgroundColor or COLORS.panel, borderColor or COLORS.border)
    return panel
end

local function CreateLabel(parent, text, font, x, y)
    local label = parent:CreateFontString(nil, "ARTWORK", font or "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    label:SetText(text)
    return label
end

local function CreateSectionLabel(parent, text, x, y)
    local label = CreateLabel(parent, text, "GameFontNormal", x, y)
    label:SetTextColor(COLORS.cyan[1], COLORS.cyan[2], COLORS.cyan[3])
    return label
end

local function CreateHorizontalLine(parent, x, y, width, color)
    local line = CreateSolidTexture(parent, "ARTWORK", color or COLORS.border)
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    line:SetWidth(width)
    line:SetHeight(1)
    return line
end

local function CreateActionGlyph(button, kind)
    local holder = CreateFrame("Frame", nil, button)
    holder:SetWidth(20)
    holder:SetHeight(20)
    holder:SetPoint("LEFT", button, "LEFT", 11, 0)

    local texture = holder:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(holder)
    texture:SetTexture(ACTION_ICON_TEXTURES[kind] or QUESTION_MARK_TEXTURE)
    texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if type(texture.SetDesaturated) == "function" then
        texture:SetDesaturated(true)
    end
    holder.texture = texture

    button.atpGlyph = holder
end

local function SetGlyphColor(button, color)
    local glyph = button.atpGlyph
    if not glyph then
        return
    end

    if glyph.texture then
        glyph.texture:SetVertexColor(color[1], color[2], color[3])
        glyph.texture:SetAlpha(button:IsEnabled() and 0.95 or 0.55)
    end
end

local function UpdateButtonStyle(button)
    local enabled = button:IsEnabled()
    local accent = button.atpAccent or COLORS.cyan
    local textColor = enabled and accent or COLORS.textDisabled
    local background = COLORS.control
    local border = COLORS.borderLight

    if not enabled then
        background = COLORS.controlDisabled
        border = COLORS.borderDark
    elseif button.atpHovered then
        background = COLORS.controlHover
        border = accent
    end

    SetFrameBackground(button, background)
    SetFrameBorder(button, border)
    button.atpLabel:SetTextColor(textColor[1], textColor[2], textColor[3])
    SetGlyphColor(button, textColor)
end

local function CreateStyledButton(parent, width, height, text, variant, glyph)
    local button = CreateFrame("Button", nil, parent)
    button:SetWidth(width)
    button:SetHeight(height)
    button.atpAccent = variant == "danger" and COLORS.red
        or variant == "neutral" and COLORS.textMuted
        or COLORS.cyan
    AddFrameSkin(button, COLORS.control, COLORS.borderLight)

    local label = button:CreateFontString(
        nil,
        "ARTWORK",
        glyph and "GameFontHighlightSmall" or "GameFontHighlight"
    )
    if glyph then
        label:SetPoint("LEFT", button, "LEFT", 38, 0)
        label:SetPoint("RIGHT", button, "RIGHT", -7, 0)
    else
        label:SetPoint("CENTER", button, "CENTER", 0, 0)
    end
    label:SetJustifyH("CENTER")
    button:SetFontString(label)
    button.atpLabel = label
    button:SetText(text)

    if glyph then
        CreateActionGlyph(button, glyph)
    end

    button:SetScript("OnEnter", function(self)
        self.atpHovered = true
        UpdateButtonStyle(self)
    end)
    button:SetScript("OnLeave", function(self)
        self.atpHovered = false
        UpdateButtonStyle(self)
    end)
    button:SetScript("OnEnable", UpdateButtonStyle)
    button:SetScript("OnDisable", UpdateButtonStyle)
    UpdateButtonStyle(button)
    return button
end

local function SetButtonEnabled(button, enabled)
    if enabled then
        button:Enable()
    else
        button:Disable()
    end
    UpdateButtonStyle(button)
end

local function CreateTextInput(parent, x, y, width, height)
    local input = CreateFrame("EditBox", nil, parent)
    input:SetWidth(width)
    input:SetHeight(height)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    input:SetFontObject("GameFontHighlight")
    input:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
    input:SetTextInsets(11, 11, 0, 0)
    input:SetAutoFocus(false)
    input:SetMultiLine(false)
    input:SetMaxLetters(40)
    AddFrameSkin(input, COLORS.control, COLORS.borderLight)
    input:SetScript("OnEditFocusGained", function(self)
        SetFrameBorder(self, COLORS.cyan)
    end)
    input:SetScript("OnEditFocusLost", function(self)
        SetFrameBorder(self, COLORS.borderLight)
        if UI.UpdateDefaultPresetName then
            UI:UpdateDefaultPresetName(false)
        end
    end)
    return input
end

local function NormalizeIcon(icon)
    if type(icon) == "number" then
        return icon
    end
    if type(icon) ~= "string" or icon == "" then
        return nil
    end

    icon = string.gsub(icon, "/", "\\")
    if string.find(icon, "\\", 1, true) then
        return icon
    end
    return "Interface\\Icons\\" .. icon
end

local function IconFromInfo(info)
    if type(info) ~= "table" then
        return nil
    end

    local icon = info.Icon
        or info.icon
        or info.SpecFilename
        or info.specFilename
        or info.Texture
        or info.texture
        or info.IconTexture
        or info.iconTexture
        or info.IconPath
        or info.iconPath
        or info.IconFileID
        or info.iconFileID
        or info.IconFileDataID
        or info.iconFileDataID

    if type(icon) == "table" then
        icon = icon.Path or icon.path or icon.FileID or icon.fileID or icon.ID or icon.id
    end

    return NormalizeIcon(icon)
end

local function GetCurrentSpecName()
    local advancement = type(C_CharacterAdvancement) == "table" and C_CharacterAdvancement or nil
    local specID

    if advancement and type(advancement.GetActiveChrSpec) == "function" then
        local ok, activeSpecID = pcall(advancement.GetActiveChrSpec)
        if ok then
            specID = activeSpecID
        end
    end

    if specID and type(C_ClassInfo) == "table" and type(C_ClassInfo.GetSpecInfoByID) == "function" then
        local ok, info = pcall(C_ClassInfo.GetSpecInfoByID, specID)
        if ok and type(info) == "table" then
            local name = Trim(info.Name or info.name or info.Spec or info.spec)
            if name ~= "" then
                return name
            end
        end
    end

    if ATP.CharacterAdvancement
        and type(ATP.CharacterAdvancement.IsAvailable) == "function"
        and ATP.CharacterAdvancement:IsAvailable()
        and type(ATP.CharacterAdvancement.GetContext) == "function" then
        local context = ATP.CharacterAdvancement:GetContext()
        local name = context and Trim(context.specName)
        if name and name ~= "" then
            return name
        end
    end

    if type(GetNumTalentTabs) == "function" and type(GetTalentTabInfo) == "function" then
        local bestName
        local bestPoints = -1
        for tabIndex = 1, (GetNumTalentTabs() or 0) do
            local name, _, pointsSpent = GetTalentTabInfo(tabIndex)
            pointsSpent = tonumber(pointsSpent) or 0
            if name and pointsSpent > bestPoints then
                bestName = name
                bestPoints = pointsSpent
            end
        end
        if bestName then
            return bestName
        end
    end

    return nil
end

local function ResolvePresetIcon(preset)
    if type(preset) ~= "table" then
        return QUESTION_MARK_TEXTURE
    end

    local icon = NormalizeIcon(preset.specIcon or preset.icon)
    local classInfo = type(C_ClassInfo) == "table" and C_ClassInfo or nil

    if not icon and preset.specId and classInfo and type(classInfo.GetSpecInfoByID) == "function" then
        local ok, info = pcall(classInfo.GetSpecInfoByID, preset.specId)
        if ok then
            icon = IconFromInfo(info)
        end
    end

    if not icon and classInfo and type(classInfo.GetSpecInfo) == "function" then
        local specPairs = {
            { preset.class, preset.specFile },
            { preset.class, preset.specName },
            {
                preset.class,
                type(preset.specFile) == "string" and string.upper(preset.specFile) or preset.specFile,
            },
            {
                preset.class,
                type(preset.specName) == "string" and string.upper(preset.specName) or preset.specName,
            },
            { preset.classDBC, preset.specDBC },
        }
        for _, identifiers in ipairs(specPairs) do
            if identifiers[1] ~= nil and identifiers[2] ~= nil then
                local ok, info = pcall(classInfo.GetSpecInfo, identifiers[1], identifiers[2])
                if ok then
                    icon = IconFromInfo(info)
                end
                if icon then
                    break
                end
            end
        end
    end

    if not icon and preset.specId and type(GetSpecializationInfoByID) == "function" then
        local ok, _, _, _, specIcon = pcall(GetSpecializationInfoByID, preset.specId)
        if ok then
            icon = NormalizeIcon(specIcon)
        end
    end

    if not icon then
        local highestPoints = -1
        for _, tree in pairs(preset.trees or {}) do
            local treeIcon = NormalizeIcon(tree.texture or tree.icon)
            local points = tonumber(tree.pointsSpent) or 0
            if treeIcon and points > highestPoints then
                highestPoints = points
                icon = treeIcon
            end
        end
    end

    if not icon then
        for _, talent in ipairs(preset.talents or {}) do
            if talent.tab == 2 then
                icon = NormalizeIcon(talent.icon)
                if icon then
                    break
                end
            end
        end
    end

    if not icon then
        for _, talent in ipairs(preset.talents or {}) do
            icon = NormalizeIcon(talent.icon)
            if icon then
                break
            end
        end
    end

    if icon then
        return icon
    end

    local classCoords = type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[preset.class]
    if classCoords then
        return CLASS_ICON_TEXTURE, classCoords
    end

    return QUESTION_MARK_TEXTURE
end

local function SetPresetRowIcon(row, preset)
    local texture, coords = ResolvePresetIcon(preset)
    row.icon:SetTexture(texture)
    if coords then
        row.icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    else
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
end

local function UpdatePresetRowStyle(row)
    local background = COLORS.row
    local border = COLORS.borderDark
    local text = COLORS.text

    if row.atpSelected then
        background = COLORS.rowSelected
        border = COLORS.cyan
        row.leftAccent:Show()
        row.rightAccent:Show()
    else
        row.leftAccent:Hide()
        row.rightAccent:Hide()
        if row.atpHovered then
            background = COLORS.rowHover
            border = COLORS.cyanDim
        end
    end

    SetFrameBackground(row, background)
    SetFrameBorder(row, border)
    SetFrameBorder(row.iconFrame, row.atpSelected and COLORS.cyan or COLORS.borderLight)
    row.text:SetTextColor(text[1], text[2], text[3])
end

function UI:SetNameInputValue(value, isCustom)
    if not self.nameInput then
        return
    end

    self.settingNameInput = true
    self.nameInput:SetText(value or "")
    self.settingNameInput = false
    self.nameInputIsCustom = isCustom == true
end

function UI:UpdateDefaultPresetName(force)
    if not self.nameInput then
        return nil
    end

    local specName = GetCurrentSpecName()
    if not specName then
        return nil
    end

    local currentName = Trim(self.nameInput:GetText())
    if force or currentName == "" or not self.nameInputIsCustom or currentName == self.defaultSpecName then
        self:SetNameInputValue(specName, false)
    end
    self.defaultSpecName = specName
    return specName
end

function UI:SaveWindowPosition()
    if not self.frame or not ATP.db then
        return
    end

    local point, _, relativePoint, x, y = self.frame:GetPoint(1)
    ATP.db.window.point = point
    ATP.db.window.relativePoint = relativePoint
    ATP.db.window.x = x
    ATP.db.window.y = y
end

function UI:RestoreWindowPosition()
    local position = ATP.db and ATP.db.window

    self.frame:ClearAllPoints()
    if position and position.point then
        self.frame:SetPoint(
            position.point,
            UIParent,
            position.relativePoint or position.point,
            position.x or 0,
            position.y or 0
        )
    else
        self.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    end
end

function UI:CreatePresetRows()
    self.rows = {}

    for index = 1, LAYOUT.rowCount do
        local row = CreateFrame("Button", nil, self.leftPanel)
        row:SetWidth(LAYOUT.leftPanelWidth - 10)
        row:SetHeight(LAYOUT.rowHeight - 2)
        row:SetPoint(
            "TOPLEFT",
            self.leftPanel,
            "TOPLEFT",
            5,
            -LAYOUT.presetRowTop - ((index - 1) * LAYOUT.rowHeight)
        )
        AddFrameSkin(row, COLORS.row, COLORS.borderDark)

        row.leftAccent = CreateSolidTexture(row, "OVERLAY", COLORS.cyan)
        row.leftAccent:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
        row.leftAccent:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
        row.leftAccent:SetWidth(3)

        row.rightAccent = CreateSolidTexture(row, "OVERLAY", COLORS.cyan)
        row.rightAccent:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
        row.rightAccent:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
        row.rightAccent:SetWidth(2)

        local iconFrame = CreateFrame("Frame", nil, row)
        iconFrame:SetWidth(24)
        iconFrame:SetHeight(24)
        iconFrame:SetPoint("LEFT", row, "LEFT", 8, 0)
        AddFrameSkin(iconFrame, COLORS.control, COLORS.borderLight)
        row.iconFrame = iconFrame

        local icon = iconFrame:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -2, 2)
        row.icon = icon

        local text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        text:SetPoint("LEFT", row, "LEFT", 41, 0)
        text:SetPoint("RIGHT", row, "RIGHT", -8, 0)
        text:SetJustifyH("LEFT")
        row.text = text

        row:SetScript("OnEnter", function(button)
            button.atpHovered = true
            UpdatePresetRowStyle(button)
        end)
        row:SetScript("OnLeave", function(button)
            button.atpHovered = false
            UpdatePresetRowStyle(button)
        end)
        row:SetScript("OnClick", function(button)
            if button.presetId then
                ATP:SelectPreset(button.presetId)
                local preset = ATP:GetPreset(button.presetId)
                if preset then
                    UI:SetNameInputValue(preset.name or "", true)
                    UI.nameInput:ClearFocus()
                end
            end
        end)

        self.rows[index] = row
    end
end

local function CreateDetailRow(parent, x, y, iconPath)
    local iconFrame = CreateFrame("Frame", nil, parent)
    iconFrame:SetWidth(21)
    iconFrame:SetHeight(21)
    iconFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    AddFrameSkin(iconFrame, COLORS.control, COLORS.borderLight)

    local icon = iconFrame:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -2, 2)
    icon:SetTexture(iconPath)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if type(icon.SetDesaturated) == "function" then
        icon:SetDesaturated(true)
    end
    icon:SetVertexColor(COLORS.textMuted[1], COLORS.textMuted[2], COLORS.textMuted[3])

    local text = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", iconFrame, "RIGHT", 10, 0)
    text:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
    text:SetJustifyH("LEFT")
    text:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])

    return { iconFrame = iconFrame, text = text }
end

local function SetDetailSummary(ui, summary)
    local lines = {}
    for line in string.gmatch((summary or "") .. "\n", "(.-)\n") do
        table.insert(lines, line)
    end

    for index, detail in ipairs(ui.detailRows) do
        local text = lines[index]
        if text and text ~= "" then
            detail.text:SetText(text)
            detail.iconFrame:Show()
            detail.text:Show()
        else
            detail.iconFrame:Hide()
            detail.text:Hide()
        end
    end
end

function UI:CreateFrame()
    local frame = CreateFrame("Frame", "AscenssionTalentPresetsFrame", UIParent)
    frame:SetWidth(LAYOUT.frameWidth)
    frame:SetHeight(LAYOUT.frameHeight)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:EnableMouseWheel(true)
    frame:RegisterForDrag("LeftButton")
    AddFrameSkin(frame, COLORS.frame, COLORS.borderLight)
    frame:Hide()

    local innerOutline = CreateFrame("Frame", nil, frame)
    innerOutline:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    innerOutline:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -5, 5)
    AddFrameSkin(innerOutline, { 0, 0, 0, 0 }, COLORS.borderDark)

    local headerBackground = CreateSolidTexture(frame, "BACKGROUND", COLORS.header)
    headerBackground:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    headerBackground:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    headerBackground:SetHeight(LAYOUT.headerHeight - 1)
    CreateHorizontalLine(frame, 12, LAYOUT.headerHeight, LAYOUT.frameWidth - 24, COLORS.cyanDim)

    local cornerAccent = CreateSolidTexture(frame, "OVERLAY", COLORS.cyan)
    cornerAccent:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)
    cornerAccent:SetWidth(36)
    cornerAccent:SetHeight(2)
    cornerAccent = CreateSolidTexture(frame, "OVERLAY", COLORS.cyan)
    cornerAccent:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)
    cornerAccent:SetWidth(2)
    cornerAccent:SetHeight(22)

    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        UI:SaveWindowPosition()
    end)
    frame:SetScript("OnMouseWheel", function(_, delta)
        UI:SetListOffset(UI.listOffset - delta)
    end)

    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOP", frame, "TOP", 0, -17)
    title:SetText("Ascension Talent Presets")
    title:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])

    local emblem = CreateFrame("Frame", nil, frame)
    emblem:SetWidth(16)
    emblem:SetHeight(16)
    emblem:SetPoint("TOP", frame, "TOP", 0, 4)
    AddFrameSkin(emblem, COLORS.cyanDim, COLORS.cyan)
    local emblemCore = CreateSolidTexture(emblem, "ARTWORK", COLORS.cyan)
    emblemCore:SetPoint("CENTER", emblem, "CENTER", 0, 0)
    emblemCore:SetWidth(5)
    emblemCore:SetHeight(5)

    local closeButton = CreateStyledButton(frame, 24, 24, "X", "neutral")
    closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -11)
    closeButton:SetScript("OnClick", function()
        UI:Hide()
    end)

    self.frame = frame
    self.listOffset = 0

    self.leftPanel = CreatePanel(
        frame,
        LAYOUT.leftPanelX,
        LAYOUT.leftPanelY,
        LAYOUT.leftPanelWidth,
        LAYOUT.leftPanelHeight,
        COLORS.panel,
        COLORS.border
    )
    CreateSectionLabel(self.leftPanel, "SAVED PRESETS", 11, 9)
    self:CreatePresetRows()

    self.previousButton = CreateStyledButton(self.leftPanel, 62, 28, "<  Prev", "neutral")
    self.previousButton:SetPoint("BOTTOMLEFT", self.leftPanel, "BOTTOMLEFT", 10, 11)
    self.previousButton:SetScript("OnClick", function()
        UI:SetListOffset(UI.listOffset - LAYOUT.rowCount)
    end)

    self.pageLabel = self.leftPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    self.pageLabel:SetWidth(52)
    self.pageLabel:SetPoint("BOTTOM", self.leftPanel, "BOTTOM", 0, 19)
    self.pageLabel:SetJustifyH("CENTER")
    self.pageLabel:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])

    self.nextButton = CreateStyledButton(self.leftPanel, 62, 28, "Next  >", "neutral")
    self.nextButton:SetPoint("BOTTOMRIGHT", self.leftPanel, "BOTTOMRIGHT", -10, 11)
    self.nextButton:SetScript("OnClick", function()
        UI:SetListOffset(UI.listOffset + LAYOUT.rowCount)
    end)

    CreateSectionLabel(frame, "PRESET NAME", LAYOUT.rightX, LAYOUT.nameLabelY)

    self.nameInput = CreateTextInput(
        frame,
        LAYOUT.rightX,
        LAYOUT.nameRowY,
        LAYOUT.columnWidth,
        LAYOUT.buttonHeight
    )
    self.nameInput:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    self.nameInput:SetScript("OnTextChanged", function(self)
        if not UI.settingNameInput then
            UI.nameInputIsCustom = Trim(self:GetText()) ~= ""
        end
    end)
    self.nameInput:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        UI:SaveCurrentPreset()
    end)

    local secondColumnX = LAYOUT.rightX + LAYOUT.columnWidth + LAYOUT.columnGap

    self.saveButton = CreateStyledButton(
        frame,
        LAYOUT.columnWidth,
        LAYOUT.buttonHeight,
        "Save Talents + Bars",
        "primary",
        "save"
    )
    self.saveButton:SetPoint("TOPLEFT", frame, "TOPLEFT", secondColumnX, -LAYOUT.nameRowY)
    self.saveButton:SetScript("OnClick", function()
        UI:SaveCurrentPreset()
    end)

    self.applyButton = CreateStyledButton(
        frame,
        LAYOUT.columnWidth,
        LAYOUT.buttonHeight,
        "Apply Preset",
        "primary",
        "apply"
    )
    self.applyButton:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.rightX, -LAYOUT.actionRowY)
    self.applyButton:SetScript("OnClick", function()
        if ATP.applyState then
            local ok, errorMessage = ATP:ContinueApply(true)
            if not ok and errorMessage then
                ATP:Print(errorMessage)
            end
        else
            local _, id = ATP:GetSelectedPreset()
            local ok, errorMessage = ATP:StartApply(id)
            if not ok and errorMessage then
                ATP:Print(errorMessage)
            end
        end
    end)

    self.barsButton = CreateStyledButton(
        frame,
        LAYOUT.columnWidth,
        LAYOUT.buttonHeight,
        "Apply Saved Action Bars",
        "primary",
        "bars"
    )
    self.barsButton:SetPoint("TOPLEFT", frame, "TOPLEFT", secondColumnX, -LAYOUT.actionRowY)
    self.barsButton:SetScript("OnClick", function()
        local _, id = ATP:GetSelectedPreset()
        local ok, errorMessage
        if ATP.ActionBars then
            ok, errorMessage = ATP.ActionBars:RestorePresetBars(id)
        else
            ok, errorMessage = false, "Action bar support is unavailable."
        end

        if not ok and errorMessage then
            ATP:SetStatus(errorMessage, "error")
            ATP:Print(errorMessage)
        end
    end)

    self.cancelButton = CreateStyledButton(
        frame,
        LAYOUT.columnWidth,
        LAYOUT.buttonHeight,
        "Cancel",
        "neutral",
        "cancel"
    )
    self.cancelButton:SetPoint("TOPLEFT", frame, "TOPLEFT", LAYOUT.rightX, -LAYOUT.secondaryRowY)
    self.cancelButton:SetScript("OnClick", function()
        ATP:CancelApply()
    end)

    self.deleteButton = CreateStyledButton(
        frame,
        LAYOUT.columnWidth,
        LAYOUT.buttonHeight,
        "Delete",
        "danger",
        "delete"
    )
    self.deleteButton:SetPoint("TOPLEFT", frame, "TOPLEFT", secondColumnX, -LAYOUT.secondaryRowY)
    self.deleteButton:SetScript("OnClick", function()
        UI:ConfirmDelete()
    end)

    CreateHorizontalLine(frame, LAYOUT.rightX, LAYOUT.dividerY, LAYOUT.rightWidth, COLORS.border)
    local dividerMark = CreateFrame("Frame", nil, frame)
    dividerMark:SetWidth(7)
    dividerMark:SetHeight(7)
    dividerMark:SetPoint(
        "TOP",
        frame,
        "TOPLEFT",
        LAYOUT.rightX + (LAYOUT.rightWidth / 2),
        -(LAYOUT.dividerY - 3)
    )
    AddFrameSkin(dividerMark, COLORS.frame, COLORS.borderLight)
    local dividerCore = CreateSolidTexture(dividerMark, "ARTWORK", COLORS.borderLight)
    dividerCore:SetPoint("CENTER", dividerMark, "CENTER", 0, 0)
    dividerCore:SetWidth(3)
    dividerCore:SetHeight(3)

    CreateSectionLabel(frame, "PRESET DETAILS", LAYOUT.rightX, LAYOUT.detailsLabelY)
    self.detailRows = {
        CreateDetailRow(
            frame,
            LAYOUT.rightX + 2,
            LAYOUT.detailsFirstRowY,
            "Interface\\Icons\\Ability_DualWield"
        ),
        CreateDetailRow(
            frame,
            LAYOUT.rightX + 2,
            LAYOUT.detailsFirstRowY + LAYOUT.detailRowGap,
            "Interface\\Icons\\INV_Misc_Map_01"
        ),
        CreateDetailRow(
            frame,
            LAYOUT.rightX + 2,
            LAYOUT.detailsFirstRowY + (LAYOUT.detailRowGap * 2),
            "Interface\\Icons\\INV_Misc_Gear_01"
        ),
        CreateDetailRow(
            frame,
            LAYOUT.rightX + 2,
            LAYOUT.detailsFirstRowY + (LAYOUT.detailRowGap * 3),
            "Interface\\Icons\\INV_Misc_PocketWatch_01"
        ),
    }

    local helpBox = CreatePanel(
        frame,
        LAYOUT.rightX - 4,
        LAYOUT.helpY,
        LAYOUT.rightWidth + 4,
        LAYOUT.helpHeight,
        COLORS.panelRaised,
        COLORS.border
    )
    local helpIcon = CreateFrame("Frame", nil, helpBox)
    helpIcon:SetWidth(21)
    helpIcon:SetHeight(21)
    helpIcon:SetPoint("LEFT", helpBox, "LEFT", 12, 0)
    AddFrameSkin(helpIcon, COLORS.control, COLORS.cyan)
    local helpGlyph = helpIcon:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    helpGlyph:SetPoint("CENTER", helpIcon, "CENTER", 0, 0)
    helpGlyph:SetText("i")
    helpGlyph:SetTextColor(COLORS.cyan[1], COLORS.cyan[2], COLORS.cyan[3])

    local help = helpBox:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("LEFT", helpIcon, "RIGHT", 10, 0)
    help:SetPoint("RIGHT", helpBox, "RIGHT", -9, 0)
    help:SetHeight(42)
    help:SetJustifyH("LEFT")
    help:SetJustifyV("MIDDLE")
    help:SetTextColor(0.700, 0.780, 0.825)
    help:SetText("CoA: Apply talents, then click native Save Changes.\nATP restores the saved bars after the abilities update.")

    CreateHorizontalLine(frame, 12, 417, LAYOUT.frameWidth - 24, COLORS.borderDark)
    local statusBox = CreatePanel(
        frame,
        LAYOUT.statusX,
        LAYOUT.statusY,
        LAYOUT.statusWidth,
        LAYOUT.statusHeight,
        COLORS.panel,
        COLORS.borderLight
    )

    self.statusIcon = CreateFrame("Frame", nil, statusBox)
    self.statusIcon:SetWidth(24)
    self.statusIcon:SetHeight(24)
    self.statusIcon:SetPoint("LEFT", statusBox, "LEFT", 14, 0)
    AddFrameSkin(self.statusIcon, COLORS.control, COLORS.cyan)
    self.statusIconText = self.statusIcon:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    self.statusIconText:SetPoint("CENTER", self.statusIcon, "CENTER", 0, 0)

    local statusAccent = CreateSolidTexture(statusBox, "OVERLAY", COLORS.cyan)
    statusAccent:SetPoint("TOPLEFT", statusBox, "TOPLEFT", 2, -2)
    statusAccent:SetPoint("BOTTOMLEFT", statusBox, "BOTTOMLEFT", 2, 2)
    statusAccent:SetWidth(2)

    self.status = statusBox:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    self.status:SetPoint("LEFT", self.statusIcon, "RIGHT", 12, 0)
    self.status:SetPoint("RIGHT", statusBox, "RIGHT", -12, 0)
    self.status:SetHeight(30)
    self.status:SetJustifyH("LEFT")
    self.status:SetJustifyV("MIDDLE")

    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, "AscenssionTalentPresetsFrame")
    end
end

function UI:SetListOffset(offset)
    local count = #ATP:GetPresetList()
    local maximum = math.max(0, count - LAYOUT.rowCount)
    self.listOffset = math.max(0, math.min(maximum, offset or 0))
    self:Refresh()
end

function UI:SaveCurrentPreset()
    local name = Trim(self.nameInput:GetText())
    if name == "" then
        self:UpdateDefaultPresetName(true)
        name = Trim(self.nameInput:GetText())
        if name == "" then
            ATP:SetStatus("Enter a preset name first.", "error")
            return
        end
    end

    local existing, existingId = ATP:FindPresetByName(name)
    if existing then
        StaticPopup_Show("ATP_OVERWRITE_PRESET", name, nil, { name = name, id = existingId })
        return
    end

    local id, errorMessage = ATP:SavePreset(name)
    if not id then
        ATP:SetStatus(errorMessage, "error")
        ATP:Print(errorMessage)
    end
end

function UI:ConfirmDelete()
    local preset, id = ATP:GetSelectedPreset()
    if not preset then
        ATP:SetStatus("Select a preset to delete.", "error")
        return
    end

    StaticPopup_Show("ATP_DELETE_PRESET", preset.name, nil, { id = id, name = preset.name })
end

function UI:Refresh()
    if not self.frame then
        return
    end

    self:UpdateDefaultPresetName(false)

    local presets = ATP:GetPresetList()
    local maximum = math.max(0, #presets - LAYOUT.rowCount)
    self.listOffset = math.max(0, math.min(maximum, self.listOffset or 0))

    local _, selectedId = ATP:GetSelectedPreset()

    for rowIndex = 1, LAYOUT.rowCount do
        local row = self.rows[rowIndex]
        local entry = presets[self.listOffset + rowIndex]

        if entry then
            row.presetId = entry.id
            row.atpSelected = entry.id == selectedId
            row.text:SetText(entry.preset.name or "Unnamed")
            SetPresetRowIcon(row, entry.preset)
            UpdatePresetRowStyle(row)
            row:Show()
        else
            row.presetId = nil
            row.atpSelected = false
            row:Hide()
        end
    end

    local totalPages = math.max(1, math.ceil(#presets / LAYOUT.rowCount))
    local currentPage = math.floor(self.listOffset / LAYOUT.rowCount) + 1
    self.pageLabel:SetText(currentPage .. "/" .. totalPages)
    SetButtonEnabled(self.previousButton, self.listOffset > 0)
    SetButtonEnabled(self.nextButton, self.listOffset < maximum)

    local selectedPreset = ATP:GetSelectedPreset()
    SetDetailSummary(self, ATP:GetPresetSummary(selectedPreset))
    SetButtonEnabled(self.deleteButton, selectedPreset ~= nil and ATP.applyState == nil)

    if ATP.applyState then
        if ATP.applyState.paused then
            self.applyButton:SetText("Continue")
            SetButtonEnabled(self.applyButton, true)
        else
            self.applyButton:SetText("Applying...")
            SetButtonEnabled(self.applyButton, false)
        end
        SetButtonEnabled(self.cancelButton, true)
        SetButtonEnabled(self.saveButton, false)
        SetButtonEnabled(self.barsButton, false)
    else
        self.applyButton:SetText("Apply Preset")
        SetButtonEnabled(self.applyButton, selectedPreset ~= nil)
        SetButtonEnabled(self.cancelButton, false)
        SetButtonEnabled(self.saveButton, true)
        SetButtonEnabled(self.barsButton, selectedPreset ~= nil and selectedPreset.actionBars ~= nil)
    end

    local color = statusColors[ATP.lastStatusKind] or statusColors.info
    self.status:SetTextColor(color[1], color[2], color[3])
    self.status:SetText(ATP.lastStatus or "Ready.")
    SetFrameBorder(self.statusIcon, color)
    self.statusIconText:SetTextColor(color[1], color[2], color[3])

    local statusGlyph = "i"
    if ATP.lastStatusKind == "success" or (ATP.lastStatus or "Ready.") == "Ready." then
        statusGlyph = "V"
    elseif ATP.lastStatusKind == "error" or ATP.lastStatusKind == "warning" then
        statusGlyph = "!"
    elseif ATP.lastStatusKind == "progress" then
        statusGlyph = ">"
    end
    self.statusIconText:SetText(statusGlyph)
end

function UI:Show()
    self.frame:Show()
    self:Refresh()
end

function UI:Hide()
    self.frame:Hide()
end

function UI:Toggle(forceShow)
    if forceShow or not self.frame:IsShown() then
        self:Show()
    else
        self:Hide()
    end
end

function ATP:InitializeUI()
    if UI.frame then
        return
    end

    StaticPopupDialogs["ATP_OVERWRITE_PRESET"] = {
        text = "Overwrite talent and action bar preset '%s'?",
        button1 = YES,
        button2 = NO,
        OnAccept = function(_, data)
            if not data then
                return
            end

            local id, errorMessage = ATP:SavePreset(data.name, data.id)
            if not id then
                ATP:SetStatus(errorMessage, "error")
                ATP:Print(errorMessage)
            end
        end,
        timeout = 0,
        whileDead = 1,
        hideOnEscape = 1,
        preferredIndex = 3,
    }

    StaticPopupDialogs["ATP_DELETE_PRESET"] = {
        text = "Delete talent preset '%s'?",
        button1 = YES,
        button2 = NO,
        OnAccept = function(_, data)
            if data then
                ATP:DeletePreset(data.id)
            end
        end,
        timeout = 0,
        whileDead = 1,
        hideOnEscape = 1,
        preferredIndex = 3,
    }

    UI:CreateFrame()
    UI:RestoreWindowPosition()
    UI:Refresh()
end
