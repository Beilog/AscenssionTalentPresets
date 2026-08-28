local ATP = AscenssionTalentPresets

ATP.ActionBars = ATP.ActionBars or {}
local Bars = ATP.ActionBars

local LAYOUT_VERSION = 2
local CLIENT_ACTION_SLOT_COUNT = 144
local TEMPORARY_SLOT_FIRST = 121
local TEMPORARY_SLOT_LAST = 132
local POST_TALENT_DELAY = 0.50

local function Lower(value)
    return string.lower(value or "")
end

local function ProtectedCall(func, ...)
    if type(func) ~= "function" then
        return false
    end

    return pcall(func, ...)
end

local function IsPermanentSlot(slot)
    return slot < TEMPORARY_SLOT_FIRST or slot > TEMPORARY_SLOT_LAST
end

local function CursorKind()
    if type(GetCursorInfo) == "function" then
        return GetCursorInfo()
    end
end

local function CountRecords(records)
    local count = 0
    for _ in pairs(records or {}) do
        count = count + 1
    end
    return count
end

function Bars:CanManageBars()
    return type(GetActionInfo) == "function"
        and type(PickupAction) == "function"
        and type(PlaceAction) == "function"
        and type(ClearCursor) == "function"
end

function Bars:DescribeAction(slot)
    local actionKind, actionReference, actionVariant, stableID = GetActionInfo(slot)
    if not actionKind then
        return nil
    end

    if actionKind == "spell" and actionReference then
        local spellName, spellRank
        if type(GetSpellName) == "function" then
            spellName, spellRank = GetSpellName(actionReference, BOOKTYPE_SPELL)
        end
        if not spellName and stableID and type(GetSpellInfo) == "function" then
            spellName = GetSpellInfo(stableID)
        end

        if spellName then
            return {
                kind = "spell",
                spellID = stableID,
                spellName = spellName,
                spellRank = spellRank or "",
                originalBookIndex = actionReference,
            }
        end
    elseif actionKind == "item" and actionReference then
        local itemName = type(GetItemInfo) == "function" and GetItemInfo(actionReference) or nil
        return {
            kind = "item",
            itemID = actionReference,
            itemName = itemName or tostring(actionReference),
        }
    elseif actionKind == "macro" and actionReference and type(GetMacroInfo) == "function" then
        local macroName, macroTexture, macroText = GetMacroInfo(actionReference)
        if macroName then
            return {
                kind = "macro",
                originalMacroID = actionReference,
                macroName = macroName,
                macroTexture = macroTexture,
                macroText = macroText or "",
            }
        end
    elseif actionKind == "equipmentset" and actionReference then
        return {
            kind = "equipmentset",
            setName = tostring(actionReference),
        }
    elseif actionKind == "companion" and actionReference then
        return {
            kind = "companion",
            companionIndex = actionReference,
            companionType = actionVariant,
            companionID = stableID,
        }
    end

    return {
        kind = actionKind,
        rawReference = actionReference,
        rawVariant = actionVariant,
        stableID = stableID,
        cannotRestore = true,
    }
end

function Bars:SnapshotBars()
    if not self:CanManageBars() then
        return nil, "This client does not expose the expected action bar APIs."
    end

    local layout = {
        layoutVersion = LAYOUT_VERSION,
        slotCount = CLIENT_ACTION_SLOT_COUNT,
        records = {},
        filledSlots = 0,
        unresolvedSlots = 0,
    }

    for slot = 1, CLIENT_ACTION_SLOT_COUNT do
        if IsPermanentSlot(slot) then
            local record = self:DescribeAction(slot)
            if record then
                layout.records[slot] = record
                layout.filledSlots = layout.filledSlots + 1
                if record.cannotRestore then
                    layout.unresolvedSlots = layout.unresolvedSlots + 1
                end
            end
        end
    end

    return layout
end

function Bars:ConvertLegacyLayout(layout)
    if type(layout) ~= "table" then
        return nil
    end

    if type(layout.records) == "table" then
        return layout
    end

    if type(layout.slots) ~= "table" then
        return nil
    end

    local converted = {
        layoutVersion = LAYOUT_VERSION,
        slotCount = tonumber(layout.maxSlots) or CLIENT_ACTION_SLOT_COUNT,
        records = {},
        filledSlots = tonumber(layout.savedCount) or CountRecords(layout.slots),
        unresolvedSlots = tonumber(layout.unsupportedCount) or 0,
    }

    for slot, old in pairs(layout.slots) do
        local record
        if old.type == "spell" then
            record = {
                kind = "spell",
                spellID = old.spellId,
                spellName = old.name,
                spellRank = old.rank or "",
                originalBookIndex = old.id,
            }
        elseif old.type == "item" then
            record = { kind = "item", itemID = old.id, itemName = old.name }
        elseif old.type == "macro" then
            record = {
                kind = "macro",
                originalMacroID = old.id,
                macroName = old.name,
                macroTexture = old.icon,
                macroText = old.body or "",
            }
        elseif old.type == "equipmentset" then
            record = { kind = "equipmentset", setName = old.name or tostring(old.id) }
        elseif old.type == "companion" then
            record = {
                kind = "companion",
                companionIndex = old.id,
                companionType = old.subType,
                companionID = old.extraId,
            }
        else
            record = {
                kind = old.type,
                rawReference = old.id,
                rawVariant = old.subType,
                stableID = old.extraId,
                cannotRestore = true,
            }
        end
        converted.records[tonumber(slot) or slot] = record
    end

    return converted
end

function Bars:CatalogSpellbook()
    local catalog = {
        bySpellID = {},
        byName = {},
        byNameAndRank = {},
    }

    if type(GetSpellTabInfo) ~= "function" or type(GetSpellName) ~= "function" then
        return catalog
    end

    local tabCount = 0
    if type(GetNumSpellTabs) == "function" then
        tabCount = tonumber(GetNumSpellTabs()) or 0
    elseif type(MAX_SKILLLINE_TABS) == "number" then
        tabCount = MAX_SKILLLINE_TABS
    end

    for tabIndex = 1, tabCount do
        local _, _, firstSpell, numberOfSpells = GetSpellTabInfo(tabIndex)
        firstSpell = tonumber(firstSpell) or 0
        numberOfSpells = tonumber(numberOfSpells) or 0

        for offset = 1, numberOfSpells do
            local bookIndex = firstSpell + offset
            local spellName, spellRank = GetSpellName(bookIndex, BOOKTYPE_SPELL)
            if spellName then
                local nameKey = Lower(spellName)
                catalog.byName[nameKey] = bookIndex
                catalog.byNameAndRank[nameKey .. "\031" .. Lower(spellRank)] = bookIndex

                if type(GetSpellBookItemInfo) == "function" then
                    local _, spellID = GetSpellBookItemInfo(bookIndex, BOOKTYPE_SPELL)
                    if spellID then
                        catalog.bySpellID[tostring(spellID)] = bookIndex
                    end
                end
            end
        end
    end

    return catalog
end

function Bars:GetMacroScanLimit()
    local accountLimit = tonumber(_G.MAX_ACCOUNT_MACROS) or 36
    local characterLimit = tonumber(_G.MAX_CHARACTER_MACROS) or 36
    return math.max(72, accountLimit + characterLimit)
end

function Bars:CatalogMacros()
    local catalog = {
        byID = {},
        byText = {},
        byName = {},
    }

    if type(GetMacroInfo) ~= "function" then
        return catalog
    end

    for macroID = 1, self:GetMacroScanLimit() do
        local macroName, _, macroText = GetMacroInfo(macroID)
        if macroName then
            macroText = macroText or ""
            catalog.byID[macroID] = { name = macroName, text = macroText }
            catalog.byText[macroText] = catalog.byText[macroText] or macroID
            catalog.byName[Lower(macroName)] = catalog.byName[Lower(macroName)] or macroID
        end
    end

    return catalog
end

function Bars:FindExistingMacro(record, catalog)
    local original = catalog.byID[record.originalMacroID]
    if original and original.text == (record.macroText or "") then
        return record.originalMacroID
    end

    local exactText = catalog.byText[record.macroText or ""]
    if exactText then
        return exactText
    end

    if record.macroText == nil then
        return catalog.byName[Lower(record.macroName)]
    end

    return nil
end

function Bars:FindMacroTextureNumber(texture)
    if type(GetNumMacroIcons) ~= "function" or type(GetMacroIconInfo) ~= "function" then
        return 1
    end

    for iconNumber = 1, GetNumMacroIcons() do
        if GetMacroIconInfo(iconNumber) == texture then
            return iconNumber
        end
    end

    return 1
end

function Bars:RecreateMacro(record, catalog)
    if type(CreateMacro) ~= "function" then
        return nil
    end

    local macroName = record.macroName and record.macroName ~= "" and record.macroName or " "
    local iconNumber = self:FindMacroTextureNumber(record.macroTexture)
    local macroText = record.macroText or ""

    local ok, newMacroID = ProtectedCall(CreateMacro, macroName, iconNumber, macroText, nil, true)
    if not ok or not newMacroID then
        ok, newMacroID = ProtectedCall(CreateMacro, macroName, iconNumber, macroText, nil, false)
    end

    if ok and newMacroID then
        local freshCatalog = self:CatalogMacros()
        catalog.byID = freshCatalog.byID
        catalog.byText = freshCatalog.byText
        catalog.byName = freshCatalog.byName
        return newMacroID
    end

    return nil
end

function Bars:CatalogEquipmentSets()
    local byName = {}
    if type(GetNumEquipmentSets) ~= "function" or type(GetEquipmentSetInfo) ~= "function" then
        return byName
    end

    for setIndex = 1, GetNumEquipmentSets() do
        local setName = GetEquipmentSetInfo(setIndex)
        if setName then
            byName[tostring(setName)] = setIndex
        end
    end

    return byName
end

function Bars:BuildSourceCatalog()
    return {
        spells = self:CatalogSpellbook(),
        macros = self:CatalogMacros(),
        equipmentSets = self:CatalogEquipmentSets(),
    }
end

function Bars:ResolveRecord(record, sources)
    if record.cannotRestore then
        return nil, "unsupported action kind '" .. tostring(record.kind) .. "'"
    end

    if record.kind == "spell" then
        local bookIndex = record.spellID and sources.spells.bySpellID[tostring(record.spellID)] or nil
        bookIndex = bookIndex or sources.spells.byNameAndRank[Lower(record.spellName)
            .. "\031" .. Lower(record.spellRank)]
        bookIndex = bookIndex or sources.spells.byName[Lower(record.spellName)]
        if not bookIndex then
            return nil, "spell '" .. tostring(record.spellName or record.spellID) .. "' is not learned"
        end
        return { kind = "spell", cursorKind = "spell", bookIndex = bookIndex }
    end

    if record.kind == "item" then
        return { kind = "item", cursorKind = "item", itemID = record.itemID }
    end

    if record.kind == "macro" then
        local macroID = self:FindExistingMacro(record, sources.macros)
        macroID = macroID or self:RecreateMacro(record, sources.macros)
        if not macroID then
            return nil, "macro '" .. tostring(record.macroName) .. "' could not be found or recreated"
        end
        return { kind = "macro", cursorKind = "macro", macroID = macroID }
    end

    if record.kind == "equipmentset" then
        local setIndex = sources.equipmentSets[tostring(record.setName)]
        if not setIndex then
            return nil, "equipment set '" .. tostring(record.setName) .. "' no longer exists"
        end
        return { kind = "equipmentset", cursorKind = "equipmentset", setIndex = setIndex }
    end

    if record.kind == "companion" then
        return {
            kind = "companion",
            cursorKind = "companion",
            companionType = record.companionType,
            companionIndex = record.companionIndex,
        }
    end

    return nil, "unsupported action kind '" .. tostring(record.kind) .. "'"
end

function Bars:CreateRestorePlan(layout)
    layout = self:ConvertLegacyLayout(layout)
    if not layout then
        return nil, nil, "This preset does not contain a readable action bar layout."
    end

    local sources = self:BuildSourceCatalog()
    local steps = {}
    local problems = {}
    local slotCount = math.min(tonumber(layout.slotCount) or CLIENT_ACTION_SLOT_COUNT, CLIENT_ACTION_SLOT_COUNT)

    for slot = 1, slotCount do
        if IsPermanentSlot(slot) then
            local record = layout.records[slot] or layout.records[tostring(slot)]
            if not record then
                steps[slot] = { operation = "erase" }
            else
                local source, resolveError = self:ResolveRecord(record, sources)
                if source then
                    steps[slot] = { operation = "place", source = source }
                else
                    table.insert(problems, "Slot " .. slot .. ": " .. tostring(resolveError) .. ".")
                end
            end
        end
    end

    return steps, problems
end


function Bars:AcquireCursor(source)
    ClearCursor()

    local ok = false
    if source.kind == "spell" then
        ok = ProtectedCall(PickupSpell, source.bookIndex, BOOKTYPE_SPELL)
    elseif source.kind == "item" then
        ok = ProtectedCall(PickupItem, source.itemID)
    elseif source.kind == "macro" then
        ok = ProtectedCall(PickupMacro, source.macroID)
    elseif source.kind == "equipmentset" then
        ok = ProtectedCall(PickupEquipmentSet, source.setIndex)
    elseif source.kind == "companion" then
        ok = ProtectedCall(PickupCompanion, source.companionType, source.companionIndex)
    end

    if not ok or CursorKind() ~= source.cursorKind then
        ClearCursor()
        return false
    end

    return true
end

function Bars:EraseSlot(slot)
    local actionKind, actionReference = GetActionInfo(slot)
    if not actionKind and not actionReference then
        return false
    end

    local ok = ProtectedCall(PickupAction, slot)
    ClearCursor()
    return ok
end

function Bars:ExecuteRestorePlan(steps, initialProblems)
    local problems = initialProblems or {}
    local placed = 0
    local erased = 0

    ClearCursor()
    for slot = 1, CLIENT_ACTION_SLOT_COUNT do
        local step = steps[slot]
        if step then
            if step.operation == "erase" then
                if self:EraseSlot(slot) then
                    erased = erased + 1
                end
            elseif step.operation == "place" then
                if self:AcquireCursor(step.source) then
                    local ok = ProtectedCall(PlaceAction, slot)
                    ClearCursor()
                    if ok then
                        placed = placed + 1
                    else
                        table.insert(problems, "Slot " .. slot .. ": the client rejected the placement.")
                    end
                else
                    table.insert(problems, "Slot " .. slot .. ": the saved action could not be picked up.")
                end
            end
        end
    end
    ClearCursor()

    return placed, erased, problems
end

function Bars:RestoreLayout(layout, presetName)
    if not self:CanManageBars() then
        return false, "This client does not expose the expected action bar APIs."
    end

    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        return false, "Action bars cannot be restored during combat."
    end

    local plan, preflightProblems, planError = self:CreateRestorePlan(layout)
    if not plan then
        return false, planError
    end

    self.previousLayout = self:SnapshotBars()
    local placed, erased, problems = self:ExecuteRestorePlan(plan, preflightProblems)
    self.lastProblems = problems

    local name = presetName or "preset"
    if #problems > 0 then
        local message = "Restored action bars for '" .. name .. "' with " .. #problems .. " skipped slots."
        ATP:SetStatus(message, "warning")
        ATP:Print(message .. " Type |cffffffff/atp barerrors|r for details.")
    else
        local message = "Restored action bars for '" .. name .. "' (" .. placed .. " actions, "
            .. erased .. " empty slots)."
        ATP:SetStatus(message, "success")
        ATP:Print(message)
    end

    ATP:NotifyPresetChanged()
    return true, problems
end

function Bars:RestorePresetBars(presetID, talentCommitConfirmed)
    local preset = ATP:GetPreset(presetID)
    if not preset then
        return false, "Select a preset first."
    end

    if not preset.actionBars then
        return false, "'" .. tostring(preset.name or "This preset")
            .. "' does not contain saved action bars. Save it again to add them."
    end

    if not talentCommitConfirmed and type(C_CharacterAdvancement) == "table"
        and type(C_CharacterAdvancement.IsPending) == "function" then
        local ok, pending = ProtectedCall(C_CharacterAdvancement.IsPending)
        if ok and pending then
            return false, "Click Save Changes in Character Advancement before restoring the action bars."
        end
    end

    self.deferredRestore = nil
    return self:RestoreLayout(preset.actionBars, preset.name)
end

function Bars:DeferPresetBars(presetID, waitForTalentCommit)
    local preset = ATP:GetPreset(presetID)
    if not preset or not preset.actionBars then
        self.deferredRestore = nil
        return false
    end

    self.deferredRestore = {
        presetID = tostring(presetID),
        presetName = preset.name,
        waitingForTalentCommit = waitForTalentCommit and true or false,
        runAt = waitForTalentCommit and nil or (GetTime() + POST_TALENT_DELAY),
    }
    return true
end

function Bars:TalentCommitFinished(success)
    local deferred = self.deferredRestore
    if not deferred or not deferred.waitingForTalentCommit then
        return
    end

    if not success then
        local presetName = deferred.presetName
        self.deferredRestore = nil
        ATP:SetStatus("Ascension did not save the talents for '" .. tostring(presetName)
            .. "'; action bars were not changed.", "error")
        return
    end

    deferred.waitingForTalentCommit = false
    deferred.runAt = GetTime() + POST_TALENT_DELAY
end

function Bars:SpellbookChanged()
    local deferred = self.deferredRestore
    if deferred and not deferred.waitingForTalentCommit then
        deferred.runAt = GetTime() + 0.10
    end
end

function Bars:CombatFinished()
    local deferred = self.deferredRestore
    if deferred and not deferred.waitingForTalentCommit then
        deferred.combatReported = nil
        deferred.runAt = GetTime() + 0.10
    end
end

function Bars:ProcessDeferredRestore()
    local deferred = self.deferredRestore
    if not deferred or deferred.waitingForTalentCommit or not deferred.runAt or GetTime() < deferred.runAt then
        return
    end

    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        if not deferred.combatReported then
            deferred.combatReported = true
            ATP:SetStatus("Action bar restoration is waiting for combat to end.", "warning")
        end
        return
    end

    local presetID = deferred.presetID
    self.deferredRestore = nil
    local ok, errorMessage = self:RestorePresetBars(presetID, true)
    if not ok and errorMessage then
        ATP:SetStatus(errorMessage, "error")
        ATP:Print(errorMessage)
    end
end

function Bars:PrintLastFailures()
    if not self.lastProblems or #self.lastProblems == 0 then
        ATP:Print("No action bar restore errors.")
        return
    end

    ATP:Print("Action bar restore errors:")
    for _, errorMessage in ipairs(self.lastProblems) do
        ATP:Print(errorMessage)
    end
end
