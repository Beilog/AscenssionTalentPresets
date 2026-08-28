local ATP = AscenssionTalentPresets

ATP.CharacterAdvancement = ATP.CharacterAdvancement or {}
local CA = ATP.CharacterAdvancement

local PURCHASE_TIMEOUT = 1.25
local NEXT_PURCHASE_DELAY = 0.05

local function SafeNumber(value, fallback)
    value = tonumber(value)
    if value == nil then
        return fallback or 0
    end
    return value
end

local function Lower(value)
    return string.lower(value or "")
end

local function CallFunction(func, ...)
    if type(func) ~= "function" then
        return false
    end

    return pcall(func, ...)
end

local function EntryName(entry, rank)
    local name = entry and (entry.Name or entry.name)
    if name and name ~= "" then
        return name
    end

    local spells = entry and (entry.Spells or entry.spells)
    local spellID = type(spells) == "table" and (spells[math.max(1, rank or 1)] or spells[1]) or nil
    if spellID and type(GetSpellInfo) == "function" then
        name = GetSpellInfo(spellID)
    end

    return name or ("Entry " .. tostring(entry and (entry.ID or entry.id) or "?"))
end

local function EntryIcon(entry)
    local icon = entry and (entry.Icon or entry.icon or entry.Texture or entry.texture)
    if type(icon) == "string" and icon ~= "" and not string.find(icon, "\\", 1, true) then
        return "Interface\\Icons\\" .. icon
    end
    return icon
end

function CA:IsAvailable()
    local api = C_CharacterAdvancement
    return type(api) == "table"
        and type(api.GetActiveChrSpec) == "function"
        and type(api.GetEntriesByClass) == "function"
        and type(api.GetTalentRankByID) == "function"
end

function CA:GetContext()
    if not self:IsAvailable() then
        return nil, "The Conquest of Azeroth Character Advancement API is not available."
    end

    if type(CharacterAdvancementUtil) ~= "table"
        or type(CharacterAdvancementUtil.GetClassDBCByFile) ~= "function"
        or type(CharacterAdvancementUtil.GetSpecDBCByFile) ~= "function" then
        return nil, "Open Character Advancement once so Ascension can load its CoA talent UI, then try again."
    end

    if type(C_ClassInfo) ~= "table" or type(C_ClassInfo.GetSpecInfoByID) ~= "function" then
        return nil, "Ascension's specialization information API is unavailable."
    end

    local ok, specID = CallFunction(C_CharacterAdvancement.GetActiveChrSpec)
    if not ok or specID == nil then
        return nil, "No active Conquest of Azeroth specialization was found."
    end

    local specOK, specInfo = CallFunction(C_ClassInfo.GetSpecInfoByID, specID)
    if not specOK or type(specInfo) ~= "table" then
        return nil, "Could not read the active CoA specialization."
    end

    local classFile = select(2, UnitClass("player"))
    local classDBC = CharacterAdvancementUtil.GetClassDBCByFile(classFile)
    local specFile = specInfo.Spec
    local specDBC = specFile and CharacterAdvancementUtil.GetSpecDBCByFile(specFile)

    if classDBC == nil or specDBC == nil then
        return nil, "Could not map the current CoA class and specialization to their talent trees."
    end

    local className = classFile
    if type(LOCALIZED_CLASS_NAMES_MALE) == "table" then
        className = LOCALIZED_CLASS_NAMES_MALE[classFile] or className
    end

    return {
        specID = specID,
        specName = specInfo.Name or specInfo.Spec or tostring(specID),
        specFile = specFile,
        specDBC = specDBC,
        classFile = classFile,
        className = className,
        classDBC = classDBC,
    }
end

function CA:GetRank(entryID, fallbackMaxRank)
    local rankGetter = C_CharacterAdvancement.GetTalentRankByID

    if type(C_CharacterAdvancement.IsPending) == "function"
        and type(C_CharacterAdvancement.GetPendingRankByEntryID) == "function" then
        local pendingOK, isPending = CallFunction(C_CharacterAdvancement.IsPending)
        if pendingOK and isPending then
            rankGetter = C_CharacterAdvancement.GetPendingRankByEntryID
        end
    end

    local ok, rank, maxRank = CallFunction(rankGetter, entryID)
    if not ok then
        return nil, nil, rank
    end

    return SafeNumber(rank, 0), SafeNumber(maxRank, fallbackMaxRank or 0)
end

function CA:GetTreeEntries(context)
    local trees = {
        { index = 1, name = context.className, tab = "Class" },
        { index = 2, name = context.specName, tab = context.specDBC },
    }
    local seen = {}
    local result = {}

    for _, tree in ipairs(trees) do
        local ok, entries = CallFunction(C_CharacterAdvancement.GetEntriesByClass, context.classDBC, tree.tab, false)
        if not ok or type(entries) ~= "table" then
            return nil, "Ascension did not return entries for the " .. tree.name .. " tree."
        end

        for entryIndex, entry in ipairs(entries) do
            local entryID = entry and (entry.ID or entry.id)
            if entryID and not seen[tostring(entryID)] then
                seen[tostring(entryID)] = true
                table.insert(result, {
                    definition = entry,
                    entryID = entryID,
                    entryIndex = entryIndex,
                    treeIndex = tree.index,
                    treeName = tree.name,
                })
            end
        end
    end

    return result, nil, trees
end


function CA:ReadSnapshot(includeUnspent)
    local context, contextError = self:GetContext()
    if not context then
        return nil, contextError
    end

    local entries, entriesError, treeDefinitions = self:GetTreeEntries(context)
    if not entries then
        return nil, entriesError
    end

    local snapshot = {
        system = "characterAdvancement",
        talents = {},
        trees = {},
        totalPoints = 0,
        level = UnitLevel("player"),
        class = context.classFile,
        classDBC = context.classDBC,
        specId = context.specID,
        specName = context.specName,
        specFile = context.specFile,
        specDBC = context.specDBC,
    }

    for _, tree in ipairs(treeDefinitions) do
        snapshot.trees[tree.index] = {
            index = tree.index,
            name = tree.name,
            pointsSpent = 0,
        }
    end

    for _, entryInfo in ipairs(entries) do
        local entry = entryInfo.definition
        local spells = entry.Spells or entry.spells
        local fallbackMaxRank = SafeNumber(entry.MaxRank or entry.MaxRanks, 0)
        if fallbackMaxRank < 1 and type(spells) == "table" then
            fallbackMaxRank = #spells
        end
        if fallbackMaxRank < 1 then
            fallbackMaxRank = 1
        end

        local rank, maxRank, rankError = self:GetRank(entryInfo.entryID, fallbackMaxRank)
        if rank == nil then
            return nil, "Could not read CoA talent rank for entry " .. tostring(entryInfo.entryID) .. ": " .. tostring(rankError)
        end

        if includeUnspent or rank > 0 then
            local talent = {
                entryId = entryInfo.entryID,
                tab = entryInfo.treeIndex,
                index = entryInfo.entryIndex,
                treeName = entryInfo.treeName,
                name = EntryName(entry, rank),
                icon = EntryIcon(entry),
                tier = SafeNumber(entry.PositionY or entry.Row, 0),
                column = SafeNumber(entry.PositionX or entry.Column, 0),
                rank = rank,
                maxRank = maxRank > 0 and maxRank or fallbackMaxRank,
                nodeType = entry.NodeType or entry.Type,
            }

            table.insert(snapshot.talents, talent)
            snapshot.totalPoints = snapshot.totalPoints + rank
            snapshot.trees[entryInfo.treeIndex].pointsSpent = snapshot.trees[entryInfo.treeIndex].pointsSpent + rank
        end
    end

    local aeOK, remainingAE = CallFunction(C_CharacterAdvancement.GetPendingRemainingAE)
    local teOK, remainingTE = CallFunction(C_CharacterAdvancement.GetPendingRemainingTE)
    snapshot.remainingAE = aeOK and SafeNumber(remainingAE, 0) or nil
    snapshot.remainingTE = teOK and SafeNumber(remainingTE, 0) or nil
    snapshot.unspentPoints = (snapshot.remainingAE or 0) + (snapshot.remainingTE or 0)

    return snapshot
end

function CA:ResolveSavedTalent(savedTalent, catalog)
    local entryID = savedTalent.entryId and tostring(savedTalent.entryId)
    if entryID and catalog.byEntryID[entryID] then
        return catalog.byEntryID[entryID]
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

function CA:PrepareApply(preset)
    local catalog, errorMessage = self:ReadSnapshot(true)
    if not catalog then
        return nil, errorMessage
    end

    if preset.specId ~= nil and tostring(preset.specId) ~= tostring(catalog.specId) then
        return nil, "This preset belongs to '" .. tostring(preset.specName or preset.specId)
            .. "', but the active specialization is '" .. tostring(catalog.specName or catalog.specId) .. "'."
    end

    catalog.byEntryID = {}
    catalog.byTreeAndName = {}
    catalog.byName = {}

    for _, current in ipairs(catalog.talents) do
        catalog.byEntryID[tostring(current.entryId)] = current

        local treeNameKey = Lower(current.treeName) .. "\031" .. Lower(current.name)
        catalog.byTreeAndName[treeNameKey] = catalog.byTreeAndName[treeNameKey] or {}
        table.insert(catalog.byTreeAndName[treeNameKey], current)

        local nameKey = Lower(current.name)
        catalog.byName[nameKey] = catalog.byName[nameKey] or {}
        table.insert(catalog.byName[nameKey], current)
    end

    local targets = {}
    local targetByEntryID = {}
    local requiredPoints = 0
    local alreadyAppliedRanks = 0
    local retainedRanks = 0

    for _, savedTalent in ipairs(preset.talents or {}) do
        local current = self:ResolveSavedTalent(savedTalent, catalog)
        if not current then
            return nil, "Could not find saved CoA node '" .. tostring(savedTalent.name) .. "'. The tree may have changed."
        end

        local targetRank = SafeNumber(savedTalent.rank, 0)
        if current.maxRank > 0 and targetRank > current.maxRank then
            return nil, "Saved rank for '" .. current.name .. "' is higher than its current maximum rank."
        end

        local target = {
            key = tostring(current.entryId),
            entryId = current.entryId,
            name = current.name,
            treeName = current.treeName,
            tab = current.tab,
            tier = current.tier,
            column = current.column,
            rank = targetRank,
        }
        targetByEntryID[target.key] = target
        if current.rank < targetRank then
            table.insert(targets, target)
        end
    end

    for _, current in ipairs(catalog.talents) do
        local key = tostring(current.entryId)
        local target = targetByEntryID[key]
        local targetRank = target and target.rank or 0

        alreadyAppliedRanks = alreadyAppliedRanks + math.min(current.rank, targetRank)
        retainedRanks = retainedRanks + math.max(0, current.rank - targetRank)
        requiredPoints = requiredPoints + math.max(0, targetRank - current.rank)
    end

    table.sort(targets, function(left, right)
        if left.tab ~= right.tab then
            return left.tab < right.tab
        end
        if left.tier ~= right.tier then
            return left.tier < right.tier
        end
        if left.column ~= right.column then
            return left.column < right.column
        end
        return tostring(left.entryId) < tostring(right.entryId)
    end)

    return {
        mode = "characterAdvancement",
        targets = targets,
        requiredPoints = requiredPoints,
        alreadyAppliedRanks = alreadyAppliedRanks,
        retainedRanks = retainedRanks,
    }
end

function CA:GetLiveTalent(target)
    local rank, maxRank, errorMessage = self:GetRank(target.entryId, target.rank)
    return {
        name = target.name,
        rank = rank,
        maxRank = maxRank,
        errorMessage = errorMessage,
    }
end

function CA:FindNextTarget()
    local firstBlocked = nil

    for _, target in ipairs(ATP.applyState.targets) do
        local live = self:GetLiveTalent(target)
        if live.rank == nil then
            return nil, nil, target, live.errorMessage
        end

        if live.rank < target.rank then
            local canAdd = true
            if type(C_CharacterAdvancement.CanAddByEntryID) == "function" then
                local ok, result = CallFunction(C_CharacterAdvancement.CanAddByEntryID, target.entryId, 1)
                canAdd = ok and result and true or false
            end

            if canAdd then
                return target, live
            end
            firstBlocked = firstBlocked or target
        end
    end

    return nil, nil, firstBlocked
end

function CA:FinishApply()
    local state = ATP.applyState
    local presetName = state.presetName
    local mergeText = ATP:BuildTalentMergeText(state.alreadyAppliedRanks, state.retainedRanks)

    local pending = false
    if type(C_CharacterAdvancement.IsPending) == "function" then
        local ok, result = CallFunction(C_CharacterAdvancement.IsPending)
        pending = ok and result and true or false
    end

    local barsQueued = false
    if ATP.ActionBars then
        barsQueued = ATP.ActionBars:DeferPresetBars(state.presetId, pending)
    end
    local barText = ""
    if barsQueued then
        if pending then
            barText = " Action bars will restore after the talents are saved."
        else
            barText = " Action bars will restore shortly."
        end
    end

    ATP.applyState = nil

    if pending then
        ATP:SetStatus("Loaded '" .. presetName .. "' into the CoA tree. Click Save Changes in Character Advancement."
            .. barText .. mergeText, "success")
        ATP:Print("Loaded preset |cffffffff" .. presetName .. "|r. Click |cffffffffSave Changes|r in Character Advancement."
            .. barText .. mergeText)
    else
        ATP:SetStatus("'" .. presetName .. "' has no missing talent ranks." .. barText .. mergeText, "success")
    end

    ATP:NotifyPresetChanged()
    return true
end

function CA:ReportReady(presetName, alreadyAppliedRanks, retainedRanks, presetID)
    local pending = false
    if type(C_CharacterAdvancement.IsPending) == "function" then
        local ok, result = CallFunction(C_CharacterAdvancement.IsPending)
        pending = ok and result and true or false
    end


    local barsQueued = false
    if ATP.ActionBars then
        barsQueued = ATP.ActionBars:DeferPresetBars(presetID, pending)
    end
    local barText = ""
    if barsQueued then
        barText = pending and " Action bars will restore after the talents are saved."
            or " Action bars will restore shortly."
    end

    if pending then
        ATP:SetStatus("'" .. presetName .. "' has no missing talent ranks. Click Save Changes in Character Advancement."
            .. barText .. ATP:BuildTalentMergeText(alreadyAppliedRanks, retainedRanks), "success")
    else
        ATP:SetStatus("'" .. presetName .. "' has no missing talent ranks." .. barText
            .. ATP:BuildTalentMergeText(alreadyAppliedRanks, retainedRanks), "success")
    end
    return true
end

function CA:PrintDebug()
    local context, contextError = self:GetContext()
    if not context then
        ATP:Print("CoA backend detected, but context failed: " .. tostring(contextError))
        return
    end

    local snapshot, snapshotError = self:ReadSnapshot(true)
    if not snapshot then
        ATP:Print("CoA backend detected, but tree scan failed: " .. tostring(snapshotError))
        return
    end

    local selected = 0
    for _, talent in ipairs(snapshot.talents) do
        if talent.rank > 0 then
            selected = selected + 1
        end
    end

    ATP:Print("Backend: CoA Character Advancement.")
    ATP:Print("Active specialization: " .. tostring(context.specName) .. " (ID " .. tostring(context.specID) .. ").")
    ATP:Print("Tree entries: " .. tostring(#snapshot.talents) .. "; selected nodes: " .. tostring(selected)
        .. "; invested ranks: " .. tostring(snapshot.totalPoints) .. ".")
    ATP:Print("Remaining AE/TE: " .. tostring(snapshot.remainingAE) .. "/" .. tostring(snapshot.remainingTE) .. ".")
end

function CA:ContinueApply(userInitiated)
    local state = ATP.applyState
    if not state then
        return false, "No CoA preset is currently being loaded."
    end

    if state.awaiting then
        local live = self:GetLiveTalent(state.awaiting.target)
        if live.rank and live.rank > state.awaiting.beforeRank then
            state.purchased = state.purchased + (live.rank - state.awaiting.beforeRank)
        end
        state.awaiting = nil
    end

    state.paused = false
    state.nextAttemptAt = nil

    local target, live, blockedTarget, apiError = self:FindNextTarget()
    if not target then
        if blockedTarget then
            state.paused = true
            local message
            if apiError then
                message = "Could not read '" .. blockedTarget.name .. "': " .. tostring(apiError)
            else
                message = "Cannot add '" .. blockedTarget.name
                    .. "'. Check available points and prerequisites, or reset the tree and retry."
            end
            ATP:SetStatus(message, "error")
            return false, message
        end

        return self:FinishApply()
    end

    local ok, addResult = CallFunction(C_CharacterAdvancement.AddByEntryID, target.entryId, 1)
    if not ok then
        state.paused = true
        local message = "Ascension rejected '" .. target.name .. "'. Click Continue to retry."
        ATP:SetStatus(message, "warning")
        return false, addResult or message
    end

    state.awaiting = {
        target = target,
        beforeRank = live.rank,
        startedAt = GetTime(),
        userInitiated = userInitiated and true or false,
    }

    ATP:SetStatus("Loading '" .. state.presetName .. "' into CoA: " .. state.purchased .. "/" .. state.total .. " points.", "progress")
    ATP:NotifyPresetChanged()
    return true
end

function CA:CheckApplyProgress()
    local state = ATP.applyState
    if not state or state.mode ~= "characterAdvancement" or not state.awaiting then
        return
    end

    local live = self:GetLiveTalent(state.awaiting.target)
    if live.rank and live.rank > state.awaiting.beforeRank then
        state.purchased = state.purchased + (live.rank - state.awaiting.beforeRank)
        state.awaiting = nil
        state.nextAttemptAt = GetTime() + NEXT_PURCHASE_DELAY
        ATP:SetStatus("Loading '" .. state.presetName .. "' into CoA: " .. state.purchased .. "/" .. state.total .. " points.", "progress")
        return
    end

    if GetTime() - state.awaiting.startedAt >= PURCHASE_TIMEOUT then
        state.paused = true
        state.awaiting = nil
        state.nextAttemptAt = nil
        ATP:SetStatus("The CoA tree did not confirm the next node. Click Continue to retry.", "warning")
    end
end
