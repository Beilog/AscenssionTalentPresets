AscenssionTalentPresets = AscenssionTalentPresets or {}

local ATP = AscenssionTalentPresets
local ADDON_NAME = "AscenssionTalentPresets"
local DB_VERSION = 2
local PURCHASE_TIMEOUT = 1.25
local NEXT_PURCHASE_DELAY = 0.10

ATP.version = "0.3.2"
ATP.applyState = nil
ATP.lastStatus = "Ready."
ATP.lastStatusKind = "info"

local eventFrame = CreateFrame("Frame")

local function Trim(value)
    if type(value) ~= "string" then
        return ""
    end

    return string.gsub(value, "^%s*(.-)%s*$", "%1")
end

local function Lower(value)
    return string.lower(value or "")
end

local function SafeNumber(value, fallback)
    value = tonumber(value)
    if value == nil then
        return fallback or 0
    end

    return value
end

function ATP:BuildTalentMergeText(alreadyAppliedRanks, retainedRanks)
    alreadyAppliedRanks = SafeNumber(alreadyAppliedRanks, 0)
    retainedRanks = SafeNumber(retainedRanks, 0)

    local parts = {}
    if alreadyAppliedRanks > 0 then
        local noun = alreadyAppliedRanks == 1 and "rank" or "ranks"
        table.insert(parts, "Skipped " .. alreadyAppliedRanks .. " already-applied " .. noun .. ".")
    end
    if retainedRanks > 0 then
        local noun = retainedRanks == 1 and "rank" or "ranks"
        table.insert(parts, "Kept " .. retainedRanks .. " additional existing " .. noun .. " unchanged.")
    end

    if #parts == 0 then
        return ""
    end
    return " " .. table.concat(parts, " ")
end

function ATP:Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffATP:|r " .. tostring(message))
end

function ATP:SetStatus(message, kind)
    self.lastStatus = tostring(message or "")
    self.lastStatusKind = kind or "info"

    if self.UI and self.UI.Refresh then
        self.UI:Refresh()
    end
end

function ATP:NotifyPresetChanged()
    if self.UI and self.UI.Refresh then
        self.UI:Refresh()
    end
end

function ATP:InitializeDatabase()
    if type(AscenssionTalentPresetsDB) ~= "table" then
        AscenssionTalentPresetsDB = {}
    end

    local db = AscenssionTalentPresetsDB
    db.version = DB_VERSION
    db.presets = type(db.presets) == "table" and db.presets or {}
    db.nextId = SafeNumber(db.nextId, 1)
    db.window = type(db.window) == "table" and db.window or {}

    self.db = db
end

function ATP:GetPresetList()
    local result = {}

    if not self.db then
        return result
    end

    for id, preset in pairs(self.db.presets) do
        if type(preset) == "table" then
            table.insert(result, { id = id, preset = preset })
        end
    end

    table.sort(result, function(left, right)
        local leftName = Lower(left.preset.name)
        local rightName = Lower(right.preset.name)

        if leftName == rightName then
            return tostring(left.id) < tostring(right.id)
        end

        return leftName < rightName
    end)

    return result
end


function ATP:GetPreset(id)
    if not self.db or id == nil then
        return nil
    end

    return self.db.presets[tostring(id)]
end

function ATP:FindPresetByName(name)
    local wanted = Lower(Trim(name))

    if wanted == "" or not self.db then
        return nil, nil
    end

    for id, preset in pairs(self.db.presets) do
        if type(preset) == "table" and Lower(preset.name) == wanted then
            return preset, tostring(id)
        end
    end

    return nil, nil
end

function ATP:SelectPreset(id)
    id = id and tostring(id) or nil

    if id and not self:GetPreset(id) then
        return false
    end

    self.db.selectedPresetId = id
    self:NotifyPresetChanged()
    return true
end

function ATP:GetSelectedPreset()
    if not self.db then
        return nil, nil
    end

    local id = self.db.selectedPresetId
    return self:GetPreset(id), id
end

function ATP:ReadTalentSnapshot(includeUnspent)
    if self.CharacterAdvancement and self.CharacterAdvancement:IsAvailable() then
        return self.CharacterAdvancement:ReadSnapshot(includeUnspent)
    end

    if type(GetNumTalentTabs) ~= "function" or type(GetNumTalents) ~= "function" or type(GetTalentInfo) ~= "function" then
        return nil, "This client does not expose the expected Wrath talent APIs."
    end

    local tabCount = SafeNumber(GetNumTalentTabs(), 0)
    if tabCount < 1 then
        return nil, "No talent trees were found. Open the talent window and try again."
    end

    local snapshot = {
        talents = {},
        trees = {},
        totalPoints = 0,
        level = UnitLevel("player"),
        class = select(2, UnitClass("player")),
    }

    for tabIndex = 1, tabCount do
        local tabName, tabTexture, pointsSpent = GetTalentTabInfo(tabIndex)
        tabName = tabName or ("Tree " .. tabIndex)
        pointsSpent = SafeNumber(pointsSpent, 0)

        snapshot.trees[tabIndex] = {
            index = tabIndex,
            name = tabName,
            texture = tabTexture,
            pointsSpent = pointsSpent,
        }

        local talentCount = SafeNumber(GetNumTalents(tabIndex), 0)
        for talentIndex = 1, talentCount do
            local name, icon, tier, column, rank, maxRank = GetTalentInfo(tabIndex, talentIndex)
            rank = SafeNumber(rank, 0)
            maxRank = SafeNumber(maxRank, 0)

            if name and (includeUnspent or rank > 0) then
                local talent = {
                    tab = tabIndex,
                    index = talentIndex,
                    treeName = tabName,
                    name = name,
                    icon = icon,
                    tier = SafeNumber(tier, 0),
                    column = SafeNumber(column, 0),
                    rank = rank,
                    maxRank = maxRank,
                }

                table.insert(snapshot.talents, talent)
                snapshot.totalPoints = snapshot.totalPoints + rank
            end
        end
    end

    if type(GetUnspentTalentPoints) == "function" then
        snapshot.unspentPoints = SafeNumber(GetUnspentTalentPoints(), 0)
    end

    return snapshot
end

function ATP:SavePreset(name, overwriteId)
    name = Trim(name)

    if name == "" then
        return nil, "Enter a preset name first."
    end

    if string.len(name) > 40 then
        return nil, "Preset names can be at most 40 characters."
    end

    local existing, existingId = self:FindPresetByName(name)
    overwriteId = overwriteId and tostring(overwriteId) or nil

    if existing and existingId ~= overwriteId then
        return nil, "A preset with that name already exists.", existingId
    end

    if overwriteId and not self:GetPreset(overwriteId) then
        return nil, "The preset to overwrite no longer exists."
    end

    local snapshot, errorMessage = self:ReadTalentSnapshot(false)
    if not snapshot then
        return nil, errorMessage
    end

    if snapshot.totalPoints < 1 then
        return nil, "There are no spent talent points to save."
    end

    if self.ActionBars and self.ActionBars.SnapshotBars then
        local actionBars, actionBarError = self.ActionBars:SnapshotBars()
        if not actionBars then
            return nil, actionBarError
        end
        snapshot.actionBars = actionBars
    end

    local id = overwriteId
    local createdAt = time()

    if id then
        createdAt = self.db.presets[id].createdAt or createdAt
    else
        id = tostring(self.db.nextId)
        self.db.nextId = self.db.nextId + 1
    end

    snapshot.name = name
    snapshot.createdAt = createdAt
    snapshot.updatedAt = time()
    snapshot.formatVersion = DB_VERSION

    self.db.presets[id] = snapshot
    self.db.selectedPresetId = id

    local barCount = snapshot.actionBars
        and (snapshot.actionBars.filledSlots or snapshot.actionBars.savedCount) or 0
    self:SetStatus("Saved '" .. name .. "' with " .. snapshot.totalPoints .. " talent points and "
        .. barCount .. " action bar slots.", "success")
    self:Print("Saved preset |cffffffff" .. name .. "|r (" .. snapshot.totalPoints .. " points, "
        .. barCount .. " action bar slots).")
    self:NotifyPresetChanged()

    return id
end

function ATP:DeletePreset(id)
    id = id and tostring(id) or nil
    local preset = self:GetPreset(id)

    if not preset then
        return false, "That preset no longer exists."
    end

    local name = preset.name or "Unnamed"
    self.db.presets[id] = nil

    if self.db.selectedPresetId == id then
        self.db.selectedPresetId = nil
    end

    if self.applyState and self.applyState.presetId == id then
        self:CancelApply("The active preset was deleted.")
    end

    self:SetStatus("Deleted '" .. name .. "'.", "info")
    self:Print("Deleted preset |cffffffff" .. name .. "|r.")
    self:NotifyPresetChanged()

    return true
end

function ATP:BuildCurrentCatalog()
    local snapshot, errorMessage = self:ReadTalentSnapshot(true)
    if not snapshot then
        return nil, errorMessage
    end

    local byPosition = {}
    local byTreeAndName = {}
    local byName = {}

    for _, talent in ipairs(snapshot.talents) do
        local positionKey = talent.tab .. ":" .. talent.index
        local treeNameKey = Lower(talent.treeName) .. "\031" .. Lower(talent.name)
        local nameKey = Lower(talent.name)

        byPosition[positionKey] = talent
        byTreeAndName[treeNameKey] = byTreeAndName[treeNameKey] or {}
        byName[nameKey] = byName[nameKey] or {}

        table.insert(byTreeAndName[treeNameKey], talent)
        table.insert(byName[nameKey], talent)
    end

    snapshot.byPosition = byPosition
    snapshot.byTreeAndName = byTreeAndName
    snapshot.byName = byName

    return snapshot
end

function ATP:ResolveSavedTalent(savedTalent, catalog)
    local positionKey = savedTalent.tab .. ":" .. savedTalent.index
    local candidate = catalog.byPosition[positionKey]

    if candidate and Lower(candidate.name) == Lower(savedTalent.name) then
        return candidate
    end

    local treeNameKey = Lower(savedTalent.treeName) .. "\031" .. Lower(savedTalent.name)
    local matches = catalog.byTreeAndName[treeNameKey]
    if matches and #matches == 1 then
        return matches[1]
    end

    matches = catalog.byName[Lower(savedTalent.name)]
    if matches and #matches == 1 then
        return matches[1]
    end

    return nil
end

function ATP:PrepareApply(preset)
    if preset.system == "characterAdvancement" and self.CharacterAdvancement then
        return self.CharacterAdvancement:PrepareApply(preset)
    end

    local catalog, errorMessage = self:BuildCurrentCatalog()
    if not catalog then
        return nil, errorMessage
    end

    local targets = {}
    local targetByPosition = {}
    local requiredPoints = 0
    local alreadyAppliedRanks = 0
    local retainedRanks = 0

    for _, savedTalent in ipairs(preset.talents or {}) do
        local current = self:ResolveSavedTalent(savedTalent, catalog)

        if not current then
            return nil, "Could not find saved talent '" .. tostring(savedTalent.name) .. "'. The tree may have changed."
        end

        local targetRank = SafeNumber(savedTalent.rank, 0)
        if targetRank > current.maxRank then
            return nil, "Saved rank for '" .. savedTalent.name .. "' is higher than the current maximum rank."
        end

        local positionKey = current.tab .. ":" .. current.index
        local target = {
            key = positionKey,
            tab = current.tab,
            index = current.index,
            name = current.name,
            treeName = current.treeName,
            tier = current.tier,
            column = current.column,
            rank = targetRank,
        }

        targetByPosition[positionKey] = target
        if current.rank < targetRank then
            table.insert(targets, target)
        end
    end

    for _, current in ipairs(catalog.talents) do
        local positionKey = current.tab .. ":" .. current.index
        local targetRank = targetByPosition[positionKey] and targetByPosition[positionKey].rank or 0

        alreadyAppliedRanks = alreadyAppliedRanks + math.min(current.rank, targetRank)
        retainedRanks = retainedRanks + math.max(0, current.rank - targetRank)
        requiredPoints = requiredPoints + math.max(0, targetRank - current.rank)
    end

    local unspentPoints = catalog.unspentPoints or 0
    if requiredPoints > unspentPoints then
        return nil, "This preset needs " .. requiredPoints .. " more points, but only " .. unspentPoints .. " are available."
    end

    table.sort(targets, function(left, right)
        if left.tier ~= right.tier then
            return left.tier < right.tier
        end
        if left.tab ~= right.tab then
            return left.tab < right.tab
        end
        if left.column ~= right.column then
            return left.column < right.column
        end
        return left.index < right.index
    end)

    return {
        targets = targets,
        requiredPoints = requiredPoints,
        alreadyAppliedRanks = alreadyAppliedRanks,
        retainedRanks = retainedRanks,
    }
end

function ATP:GetLiveTalent(target)
    local name, _, tier, column, rank, maxRank, _, meetsPrerequisite = GetTalentInfo(target.tab, target.index)

    return {
        name = name,
        tier = SafeNumber(tier, target.tier),
        column = SafeNumber(column, target.column),
        rank = SafeNumber(rank, 0),
        maxRank = SafeNumber(maxRank, 0),
        meetsPrerequisite = meetsPrerequisite,
    }
end

function ATP:FindNextTarget()
    local blockedTarget = nil

    for _, target in ipairs(self.applyState.targets) do
        local live = self:GetLiveTalent(target)

        if live.rank < target.rank then
            if live.meetsPrerequisite ~= false then
                return target, live
            end

            blockedTarget = blockedTarget or target
        end
    end

    return nil, nil, blockedTarget
end

function ATP:StartApply(id)
    if self.applyState then
        return false, "A preset is already being applied. Cancel it first."
    end

    id = id and tostring(id) or self.db.selectedPresetId
    local preset = self:GetPreset(id)
    if not preset then
        return false, "Select a preset first."
    end

    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        return false, "Talents cannot be applied during combat."
    end

    local prepared, errorMessage = self:PrepareApply(preset)
    if not prepared then
        self:SetStatus(errorMessage, "error")
        return false, errorMessage
    end

    if prepared.requiredPoints == 0 then
        if prepared.mode == "characterAdvancement" and self.CharacterAdvancement then
            return self.CharacterAdvancement:ReportReady(
                preset.name,
                prepared.alreadyAppliedRanks,
                prepared.retainedRanks,
                id
            )
        end
        if self.ActionBars then
            self.ActionBars:DeferPresetBars(id, false)
        end
        self:SetStatus("'" .. preset.name .. "' has no missing talent ranks."
            .. self:BuildTalentMergeText(prepared.alreadyAppliedRanks, prepared.retainedRanks), "success")
        return true
    end

    if prepared.mode ~= "characterAdvancement" and type(LearnTalent) ~= "function" then
        return false, "This client does not expose LearnTalent."
    end

    self.applyState = {
        mode = prepared.mode or "wrath",
        presetId = id,
        presetName = preset.name,
        targets = prepared.targets,
        total = prepared.requiredPoints,
        purchased = 0,
        alreadyAppliedRanks = prepared.alreadyAppliedRanks or 0,
        retainedRanks = prepared.retainedRanks or 0,
        awaiting = nil,
        paused = false,
        nextAttemptAt = nil,
    }

    self:SetStatus("Applying missing ranks from '" .. preset.name .. "': 0/"
        .. prepared.requiredPoints .. " points.", "progress")
    self:NotifyPresetChanged()

    return self:ContinueApply(true)
end

function ATP:ContinueApply(userInitiated)
    local state = self.applyState
    if not state then
        return false, "No preset is currently being applied."
    end

    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        state.paused = true
        self:SetStatus("Application paused during combat. Click Continue after combat.", "warning")
        return false, "Talents cannot be applied during combat."
    end

    if state.mode == "characterAdvancement" and self.CharacterAdvancement then
        return self.CharacterAdvancement:ContinueApply(userInitiated)
    end

    if state.awaiting then
        local live = self:GetLiveTalent(state.awaiting.target)
        if live.rank > state.awaiting.beforeRank then
            state.purchased = state.purchased + (live.rank - state.awaiting.beforeRank)
        end
        state.awaiting = nil
    end

    state.paused = false
    state.nextAttemptAt = nil

    local target, live, blockedTarget = self:FindNextTarget()
    if not target then
        if blockedTarget then
            state.paused = true
            local message = "Cannot unlock '" .. blockedTarget.name .. "' yet. The preset may have an unavailable prerequisite."
            self:SetStatus(message, "error")
            return false, message
        end

        local presetName = state.presetName
        local presetID = state.presetId
        self.applyState = nil
        local mergeText = self:BuildTalentMergeText(state.alreadyAppliedRanks, state.retainedRanks)
        self:SetStatus("Applied missing ranks from '" .. presetName .. "' successfully." .. mergeText, "success")
        self:Print("Applied missing ranks from preset |cffffffff" .. presetName .. "|r successfully." .. mergeText)
        if self.ActionBars then
            self.ActionBars:DeferPresetBars(presetID, false)
        end
        self:NotifyPresetChanged()
        return true
    end

    local ok, purchaseError = pcall(LearnTalent, target.tab, target.index)
    if not ok then
        state.paused = true
        local message = "Ascension blocked the next purchase. Click Continue to retry."
        self:SetStatus(message, "warning")
        return false, purchaseError or message
    end

    state.awaiting = {
        target = target,
        beforeRank = live.rank,
        startedAt = GetTime(),
        userInitiated = userInitiated and true or false,
    }

    self:SetStatus("Applying '" .. state.presetName .. "': " .. state.purchased .. "/" .. state.total .. " points.", "progress")
    self:NotifyPresetChanged()
    return true
end

function ATP:CheckApplyProgress()
    local state = self.applyState
    if not state or not state.awaiting then
        return
    end

    if state.mode == "characterAdvancement" and self.CharacterAdvancement then
        self.CharacterAdvancement:CheckApplyProgress()
        return
    end

    local live = self:GetLiveTalent(state.awaiting.target)
    if live.rank > state.awaiting.beforeRank then
        state.purchased = state.purchased + (live.rank - state.awaiting.beforeRank)
        state.awaiting = nil
        state.nextAttemptAt = GetTime() + NEXT_PURCHASE_DELAY
        self:SetStatus("Applying '" .. state.presetName .. "': " .. state.purchased .. "/" .. state.total .. " points.", "progress")
        return
    end

    if GetTime() - state.awaiting.startedAt >= PURCHASE_TIMEOUT then
        state.paused = true
        state.awaiting = nil
        state.nextAttemptAt = nil
        self:SetStatus("The next talent purchase was not confirmed. Click Continue to retry.", "warning")
    end
end

function ATP:CancelApply(reason)
    if not self.applyState then
        return false
    end

    local mode = self.applyState.mode
    self.applyState = nil
    if not reason and mode == "characterAdvancement" then
        reason = "Preset loading cancelled. Any CoA pending changes remain; use Undo in Character Advancement to clear them."
    end
    self:SetStatus(reason or "Preset application cancelled.", "info")
    self:NotifyPresetChanged()
    return true
end

function ATP:GetPresetSummary(preset)
    if not preset then
        return "Select a preset to see its saved talents."
    end

    local treePoints = {}
    for _, talent in ipairs(preset.talents or {}) do
        local treeName = talent.treeName or ("Tree " .. tostring(talent.tab))
        treePoints[treeName] = (treePoints[treeName] or 0) + SafeNumber(talent.rank, 0)
    end

    local treeParts = {}
    local addedTrees = {}
    for _, tree in ipairs(preset.trees or {}) do
        local treeName = tree.name
        if treeName and treePoints[treeName] ~= nil and not addedTrees[treeName] then
            table.insert(treeParts, treeName .. ": " .. treePoints[treeName])
            addedTrees[treeName] = true
        end
    end

    local remainingTreeParts = {}
    for treeName, points in pairs(treePoints) do
        if not addedTrees[treeName] then
            table.insert(remainingTreeParts, treeName .. ": " .. points)
        end
    end
    table.sort(remainingTreeParts)
    for _, treePart in ipairs(remainingTreeParts) do
        table.insert(treeParts, treePart)
    end

    local updated = "Unknown"
    if preset.updatedAt and type(date) == "function" then
        updated = date("%Y-%m-%d %H:%M", preset.updatedAt)
    end

    local actionBarText = "Action bars: not saved"
    if preset.actionBars then
        local barCount = preset.actionBars.filledSlots or preset.actionBars.savedCount or 0
        actionBarText = "Action bars: " .. tostring(barCount) .. " populated slots"
    end

    return (preset.totalPoints or 0) .. " points\n"
        .. table.concat(treeParts, "  |  ") .. "\n"
        .. actionBarText .. "\n"
        .. "Saved: " .. updated
end

local function ShowHelp()
    ATP:Print("Commands:")
    ATP:Print("|cffffffff/atp|r - toggle the preset window")
    ATP:Print("|cffffffff/atp save <name>|r - save or overwrite the current build")
    ATP:Print("|cffffffff/atp apply <name>|r - apply a saved preset")
    ATP:Print("|cffffffff/atp bars <name>|r - restore only the saved action bars")
    ATP:Print("|cffffffff/atp barerrors|r - show skipped action bar slots")
    ATP:Print("|cffffffff/atp list|r - list saved presets")
    ATP:Print("|cffffffff/atp delete <name>|r - delete a preset")
    ATP:Print("|cffffffff/atp cancel|r - cancel an active application")
    ATP:Print("|cffffffff/atp debug|r - show the detected talent backend and CoA tree counts")
end

SLASH_ASCENSSIONTALENTPRESETS1 = "/atp"
SlashCmdList["ASCENSSIONTALENTPRESETS"] = function(message)
    local command, argument = string.match(message or "", "^%s*(%S*)%s*(.-)%s*$")
    command = Lower(command)
    argument = Trim(argument)

    if command == "" or command == "show" then
        if ATP.UI and ATP.UI.Toggle then
            ATP.UI:Toggle(command == "show")
        end
        return
    end

    if command == "hide" then
        if ATP.UI and ATP.UI.Hide then
            ATP.UI:Hide()
        end
        return
    end

    if command == "save" then
        if argument == "" then
            ATP:Print("Usage: /atp save <name>")
            return
        end

        local _, existingId = ATP:FindPresetByName(argument)
        local id, errorMessage = ATP:SavePreset(argument, existingId)
        if not id then
            ATP:Print(errorMessage)
        end
        return
    end

    if command == "apply" then
        if argument == "" then
            ATP:Print("Usage: /atp apply <name>")
            return
        end

        local preset, id = ATP:FindPresetByName(argument)
        if not preset then
            ATP:Print("No preset named '" .. argument .. "' was found.")
            return
        end

        ATP:SelectPreset(id)
        local ok, errorMessage = ATP:StartApply(id)
        if not ok and errorMessage then
            ATP:Print(errorMessage)
        end
        return
    end

    if command == "bars" then
        if argument == "" then
            ATP:Print("Usage: /atp bars <name>")
            return
        end

        local preset, id = ATP:FindPresetByName(argument)
        if not preset then
            ATP:Print("No preset named '" .. argument .. "' was found.")
            return
        end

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
        return
    end

    if command == "barerrors" then
        if ATP.ActionBars then
            ATP.ActionBars:PrintLastFailures()
        end
        return
    end

    if command == "list" then
        local presets = ATP:GetPresetList()
        if #presets == 0 then
            ATP:Print("No presets have been saved yet.")
            return
        end

        ATP:Print("Saved presets:")
        for _, entry in ipairs(presets) do
            ATP:Print("- |cffffffff" .. entry.preset.name .. "|r (" .. (entry.preset.totalPoints or 0) .. " points)")
        end
        return
    end

    if command == "delete" then
        local preset, id = ATP:FindPresetByName(argument)
        if not preset then
            ATP:Print("No preset named '" .. argument .. "' was found.")
            return
        end

        ATP:DeletePreset(id)
        return
    end

    if command == "cancel" then
        if not ATP:CancelApply() then
            ATP:Print("No preset is currently being applied.")
        end
        return
    end

    if command == "debug" then
        if ATP.CharacterAdvancement and ATP.CharacterAdvancement:IsAvailable() then
            ATP.CharacterAdvancement:PrintDebug()
        else
            local tabCount = type(GetNumTalentTabs) == "function" and GetNumTalentTabs() or 0
            ATP:Print("Backend: legacy Wrath talents; detected tabs: " .. tostring(tabCount or 0) .. ".")
        end
        return
    end

    ShowHelp()
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
eventFrame:RegisterEvent("CHARACTER_POINTS_CHANGED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("SPELLS_CHANGED")

local function RegisterAscensionEvent(event)
    pcall(eventFrame.RegisterEvent, eventFrame, event)
end

RegisterAscensionEvent("CHARACTER_ADVANCEMENT_PENDING_BUILD_UPDATED")
RegisterAscensionEvent("CHARACTER_ADVANCEMENT_UPDATE_ENTRIES_RESULT")
RegisterAscensionEvent("ASCENSION_CA_SPECIALIZATION_ACTIVE_ID_CHANGED")

eventFrame:SetScript("OnEvent", function(_, event, argument)
    if event == "ADDON_LOADED" and argument == ADDON_NAME then
        ATP:InitializeDatabase()
        return
    end

    if event == "PLAYER_LOGIN" then
        if not ATP.db then
            ATP:InitializeDatabase()
        end

        if ATP.InitializeUI then
            ATP:InitializeUI()
        end

        ATP:Print("Loaded. Type |cffffffff/atp|r to open talent presets.")
        return
    end

    if event == "CHARACTER_ADVANCEMENT_UPDATE_ENTRIES_RESULT" then
        ATP:CheckApplyProgress()
        if ATP.ActionBars then
            ATP.ActionBars:TalentCommitFinished(argument)
        end
        return
    end

    if event == "PLAYER_TALENT_UPDATE"
        or event == "CHARACTER_POINTS_CHANGED"
        or event == "CHARACTER_ADVANCEMENT_PENDING_BUILD_UPDATED" then
        ATP:CheckApplyProgress()
        return
    end

    if event == "SPELLS_CHANGED" then
        if ATP.ActionBars then
            ATP.ActionBars:SpellbookChanged()
        end
        return
    end

    if event == "ASCENSION_CA_SPECIALIZATION_ACTIVE_ID_CHANGED" then
        if ATP.applyState then
            ATP:CancelApply("Specialization changed while loading the preset. Select the matching preset and try again.")
        end
        ATP:NotifyPresetChanged()
        return
    end

    if event == "PLAYER_REGEN_ENABLED" then
        if ATP.applyState and ATP.applyState.paused then
            ATP:SetStatus("Combat ended. Click Continue to resume the preset.", "warning")
        end
        if ATP.ActionBars then
            ATP.ActionBars:CombatFinished()
        end
    end
end)

eventFrame:SetScript("OnUpdate", function()
    if ATP.ActionBars then
        ATP.ActionBars:ProcessDeferredRestore()
    end

    local state = ATP.applyState
    if not state then
        return
    end

    if state.awaiting then
        ATP:CheckApplyProgress()
        return
    end

    if state.nextAttemptAt and not state.paused and GetTime() >= state.nextAttemptAt then
        state.nextAttemptAt = nil
        ATP:ContinueApply(false)
    end
end)
