local ATP = AscenssionTalentPresets

ATP.UI = ATP.UI or {}
local UI = ATP.UI

local ROW_COUNT = 9
local ROW_HEIGHT = 25

local statusColors = {
    info = { 0.85, 0.85, 0.85 },
    success = { 0.30, 1.00, 0.45 },
    warning = { 1.00, 0.78, 0.20 },
    error = { 1.00, 0.30, 0.30 },
    progress = { 0.35, 0.80, 1.00 },
}

local function Trim(value)
    if type(value) ~= "string" then
        return ""
    end
    return string.gsub(value, "^%s*(.-)%s*$", "%1")
end

local function CreateLabel(parent, text, font, x, y)
    local label = parent:CreateFontString(nil, "ARTWORK", font or "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetText(text)
    return label
end

local function SetButtonEnabled(button, enabled)
    if enabled then
        button:Enable()
    else
        button:Disable()
    end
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
        self.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    end
end

function UI:CreatePresetRows()
    self.rows = {}

    for index = 1, ROW_COUNT do
        local row = CreateFrame("Button", nil, self.frame)
        row:SetWidth(178)
        row:SetHeight(ROW_HEIGHT - 2)
        row:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 18, -55 - ((index - 1) * ROW_HEIGHT))
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

        local background = row:CreateTexture(nil, "BACKGROUND")
        background:SetAllPoints(row)
        background:SetTexture(1, 1, 1, 0.06)
        row.background = background

        local text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        text:SetPoint("LEFT", row, "LEFT", 7, 0)
        text:SetPoint("RIGHT", row, "RIGHT", -7, 0)
        text:SetJustifyH("LEFT")
        row.text = text

        row:SetScript("OnClick", function(button)
            if button.presetId then
                ATP:SelectPreset(button.presetId)
                local preset = ATP:GetPreset(button.presetId)
                if preset then
                    UI.nameInput:SetText(preset.name or "")
                    UI.nameInput:ClearFocus()
                end
            end
        end)

        self.rows[index] = row
    end
end

function UI:CreateFrame()
    local frame = CreateFrame("Frame", "AscenssionTalentPresetsFrame", UIParent)
    frame:SetWidth(560)
    frame:SetHeight(410)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:EnableMouseWheel(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    frame:SetBackdropColor(0.05, 0.05, 0.08, 0.97)
    frame:Hide()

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
    title:SetText("Ascenssion Talent Presets")

    local closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -5)

    CreateLabel(frame, "Saved presets", "GameFontNormal", 20, -39)

    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetTexture(1, 1, 1, 0.12)
    divider:SetWidth(1)
    divider:SetHeight(310)
    divider:SetPoint("TOPLEFT", frame, "TOPLEFT", 208, -45)

    self.frame = frame
    self.listOffset = 0
    self:CreatePresetRows()

    self.previousButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    self.previousButton:SetWidth(55)
    self.previousButton:SetHeight(22)
    self.previousButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -285)
    self.previousButton:SetText("Prev")
    self.previousButton:SetScript("OnClick", function()
        UI:SetListOffset(UI.listOffset - ROW_COUNT)
    end)

    self.pageLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    self.pageLabel:SetWidth(55)
    self.pageLabel:SetPoint("LEFT", self.previousButton, "RIGHT", 5, 0)
    self.pageLabel:SetJustifyH("CENTER")

    self.nextButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    self.nextButton:SetWidth(55)
    self.nextButton:SetHeight(22)
    self.nextButton:SetPoint("LEFT", self.pageLabel, "RIGHT", 5, 0)
    self.nextButton:SetText("Next")
    self.nextButton:SetScript("OnClick", function()
        UI:SetListOffset(UI.listOffset + ROW_COUNT)
    end)

    CreateLabel(frame, "Preset name", "GameFontNormal", 228, -55)

    self.nameInput = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    self.nameInput:SetWidth(295)
    self.nameInput:SetHeight(24)
    self.nameInput:SetPoint("TOPLEFT", frame, "TOPLEFT", 230, -72)
    self.nameInput:SetAutoFocus(false)
    self.nameInput:SetMaxLetters(40)
    self.nameInput:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    self.nameInput:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        UI:SaveCurrentPreset()
    end)

    self.saveButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    self.saveButton:SetWidth(142)
    self.saveButton:SetHeight(25)
    self.saveButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 225, -108)
    self.saveButton:SetText("Save Talents + Bars")
    self.saveButton:SetScript("OnClick", function()
        UI:SaveCurrentPreset()
    end)

    self.deleteButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    self.deleteButton:SetWidth(142)
    self.deleteButton:SetHeight(25)
    self.deleteButton:SetPoint("LEFT", self.saveButton, "RIGHT", 8, 0)
    self.deleteButton:SetText("Delete")
    self.deleteButton:SetScript("OnClick", function()
        UI:ConfirmDelete()
    end)

    self.applyButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    self.applyButton:SetWidth(198)
    self.applyButton:SetHeight(30)
    self.applyButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 225, -148)
    self.applyButton:SetText("Apply Preset")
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

    self.cancelButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    self.cancelButton:SetWidth(94)
    self.cancelButton:SetHeight(30)
    self.cancelButton:SetPoint("LEFT", self.applyButton, "RIGHT", 8, 0)
    self.cancelButton:SetText("Cancel")
    self.cancelButton:SetScript("OnClick", function()
        ATP:CancelApply()
    end)

    self.barsButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    self.barsButton:SetWidth(302)
    self.barsButton:SetHeight(24)
    self.barsButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 225, -184)
    self.barsButton:SetText("Apply Saved Action Bars")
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

    CreateLabel(frame, "Preset details", "GameFontNormal", 228, -221)

    self.summary = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    self.summary:SetPoint("TOPLEFT", frame, "TOPLEFT", 228, -240)
    self.summary:SetWidth(302)
    self.summary:SetHeight(64)
    self.summary:SetJustifyH("LEFT")
    self.summary:SetJustifyV("TOP")

    local help = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    help:SetPoint("TOPLEFT", frame, "TOPLEFT", 228, -307)
    help:SetWidth(302)
    help:SetHeight(36)
    help:SetJustifyH("LEFT")
    help:SetJustifyV("TOP")
    help:SetText("CoA: Apply talents, then click native Save Changes. ATP restores the saved bars after the abilities update.")

    local statusBox = CreateFrame("Frame", nil, frame)
    statusBox:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 18)
    statusBox:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -18, 18)
    statusBox:SetHeight(45)
    statusBox:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    statusBox:SetBackdropColor(0, 0, 0, 0.75)

    self.status = statusBox:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    self.status:SetPoint("LEFT", statusBox, "LEFT", 10, 0)
    self.status:SetPoint("RIGHT", statusBox, "RIGHT", -10, 0)
    self.status:SetJustifyH("LEFT")
end

function UI:SetListOffset(offset)
    local count = #ATP:GetPresetList()
    local maximum = math.max(0, count - ROW_COUNT)
    self.listOffset = math.max(0, math.min(maximum, offset or 0))
    self:Refresh()
end

function UI:SaveCurrentPreset()
    local name = Trim(self.nameInput:GetText())
    if name == "" then
        ATP:SetStatus("Enter a preset name first.", "error")
        return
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

    local presets = ATP:GetPresetList()
    local maximum = math.max(0, #presets - ROW_COUNT)
    self.listOffset = math.max(0, math.min(maximum, self.listOffset or 0))

    local _, selectedId = ATP:GetSelectedPreset()

    for rowIndex = 1, ROW_COUNT do
        local row = self.rows[rowIndex]
        local entry = presets[self.listOffset + rowIndex]

        if entry then
            row.presetId = entry.id
            row.text:SetText(entry.preset.name or "Unnamed")
            if entry.id == selectedId then
                row.background:SetTexture(0.15, 0.55, 0.85, 0.38)
                row.text:SetTextColor(1, 1, 1)
            else
                row.background:SetTexture(1, 1, 1, 0.06)
                row.text:SetTextColor(0.82, 0.82, 0.82)
            end
            row:Show()
        else
            row.presetId = nil
            row:Hide()
        end
    end

    local totalPages = math.max(1, math.ceil(#presets / ROW_COUNT))
    local currentPage = math.floor(self.listOffset / ROW_COUNT) + 1
    self.pageLabel:SetText(currentPage .. "/" .. totalPages)
    SetButtonEnabled(self.previousButton, self.listOffset > 0)
    SetButtonEnabled(self.nextButton, self.listOffset < maximum)

    local selectedPreset = ATP:GetSelectedPreset()
    self.summary:SetText(ATP:GetPresetSummary(selectedPreset))
    SetButtonEnabled(self.deleteButton, selectedPreset ~= nil and ATP.applyState == nil)

    if ATP.applyState then
        if ATP.applyState.paused then
            self.applyButton:SetText("Continue")
            self.applyButton:Enable()
        else
            self.applyButton:SetText("Applying...")
            self.applyButton:Disable()
        end
        self.cancelButton:Enable()
        self.saveButton:Disable()
        self.barsButton:Disable()
    else
        self.applyButton:SetText("Apply Preset")
        SetButtonEnabled(self.applyButton, selectedPreset ~= nil)
        self.cancelButton:Disable()
        self.saveButton:Enable()
        SetButtonEnabled(self.barsButton, selectedPreset ~= nil and selectedPreset.actionBars ~= nil)
    end

    local color = statusColors[ATP.lastStatusKind] or statusColors.info
    self.status:SetTextColor(color[1], color[2], color[3])
    self.status:SetText(ATP.lastStatus or "Ready.")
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
