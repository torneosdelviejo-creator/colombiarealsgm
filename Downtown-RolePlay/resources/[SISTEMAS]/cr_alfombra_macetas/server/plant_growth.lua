MacetaPlantGrowth = MacetaPlantGrowth or {}

local growthTimers = {}
local harvestTimers = {}

local function growthIntervalMs()
    return math.max(1000, tonumber(Config.PlantGrowthIntervalMs) or 20000)
end

local function harvestReadyIntervalMs()
    return math.max(1000, tonumber(Config.HarvestReadyIntervalMs) or 30000)
end

local function maxStage()
    local stages = Config.PlantGrowthStages or {}
    return math.max(1, #stages)
end

local function timerKey(maceta)
    if not isElement(maceta) then
        return nil
    end
    return MacetaPlantStorage.getMacetaKey(maceta) or ("elem:" .. tostring(maceta))
end

local function clearGrowthTimer(maceta)
    local key = timerKey(maceta)
    if not key then
        return
    end
    if growthTimers[key] and isTimer(growthTimers[key]) then
        killTimer(growthTimers[key])
    end
    growthTimers[key] = nil
end

local function findPlayerBySerial(serial)
    serial = tostring(serial or "")
    if serial == "" then
        return nil
    end
    for _, p in ipairs(getElementsByType("player")) do
        if getPlayerSerial(p) == serial then
            return p
        end
    end
    return nil
end

local function notifyPlantOwner(maceta, title, msg, notifyType)
    if not isElement(maceta) then
        return
    end
    local owner = findPlayerBySerial(getElementData(maceta, "cr_maceta:plantedBy"))
    if owner and AlfombraMacetas and AlfombraMacetas.notifyPlayer then
        AlfombraMacetas.notifyPlayer(owner, title, msg, notifyType)
    end
end

function MacetaPlantGrowth.cancel(maceta)
    clearGrowthTimer(maceta)
    MacetaPlantGrowth.cancelHarvest(maceta)
end

local function clearHarvestTimer(maceta)
    local key = timerKey(maceta)
    if not key then
        return
    end
    if harvestTimers[key] and isTimer(harvestTimers[key]) then
        killTimer(harvestTimers[key])
    end
    harvestTimers[key] = nil
end

function MacetaPlantGrowth.cancelHarvest(maceta)
    clearHarvestTimer(maceta)
    if isElement(maceta) then
        setElementData(maceta, "cr_maceta:readyToHarvest", false, true)
        setElementData(maceta, "cr_maceta:harvestDueAt", false, false)
    end
end

function MacetaPlantGrowth.markHarvestReady(maceta)
    if not isElement(maceta) or not MacetaPlant.hasPlantOnMaceta(maceta) then
        return false
    end
    local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
    if stage < maxStage() then
        return false
    end
    clearHarvestTimer(maceta)
    setElementData(maceta, "cr_maceta:readyToHarvest", true, true)
    setElementData(maceta, "cr_maceta:harvestDueAt", false, false)
    return true
end

function MacetaPlantGrowth.scheduleHarvestReady(maceta, delayMs)
    if not isElement(maceta) or not MacetaPlant.hasPlantOnMaceta(maceta) then
        return false
    end

    local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
    if stage < maxStage() then
        return false
    end

    if getElementData(maceta, "cr_maceta:readyToHarvest") == true then
        return true
    end

    local key = timerKey(maceta)
    if not key then
        return false
    end

    if harvestTimers[key] and isTimer(harvestTimers[key]) then
        return true
    end

    delayMs = math.max(500, tonumber(delayMs) or harvestReadyIntervalMs())
    setElementData(maceta, "cr_maceta:readyToHarvest", false, true)
    setElementData(maceta, "cr_maceta:harvestDueAt", getTickCount() + delayMs, false)

    harvestTimers[key] = setTimer(function()
        harvestTimers[key] = nil
        if not isElement(maceta) then
            return
        end
        if MacetaPlantGrowth.markHarvestReady(maceta) then
            notifyPlantOwner(maceta, "Maceta", "La planta está lista para cultivar.", "success")
        end
    end, delayMs, 1)

    return true
end

function MacetaPlantGrowth.resumeHarvestReady(maceta, lastGrowthAt)
    if not isElement(maceta) or not MacetaPlant.hasPlantOnMaceta(maceta) then
        return
    end

    local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
    if stage < maxStage() then
        return
    end

    if getElementData(maceta, "cr_maceta:readyToHarvest") == true then
        return
    end

    local key = timerKey(maceta)
    if key and harvestTimers[key] and isTimer(harvestTimers[key]) then
        return
    end

    local interval = harvestReadyIntervalMs()
    local referenceMs = MacetaPlantStorage.parseTimestamp(lastGrowthAt)
    local remaining = interval
    if referenceMs then
        local nowMs = getRealTime().timestamp * 1000
        remaining = math.max(500, interval - (nowMs - referenceMs))
    end

    MacetaPlantGrowth.scheduleHarvestReady(maceta, remaining)
end

function MacetaPlantGrowth.ensureHarvestScheduled(maceta)
    if not isElement(maceta) or not MacetaPlant.hasPlantOnMaceta(maceta) then
        return
    end

    local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
    if stage < maxStage() then
        return
    end

    if getElementData(maceta, "cr_maceta:readyToHarvest") == true then
        return
    end

    local key = timerKey(maceta)
    if key and harvestTimers[key] and isTimer(harvestTimers[key]) then
        return
    end

    local now = getTickCount()
    local dueAt = tonumber(getElementData(maceta, "cr_maceta:harvestDueAt")) or 0
    if dueAt > 0 and now >= dueAt then
        if MacetaPlantGrowth.markHarvestReady(maceta) then
            notifyPlantOwner(maceta, "Maceta", "La planta está lista para cultivar.", "success")
        end
        return
    end

    local wait = dueAt > now and (dueAt - now) or harvestReadyIntervalMs()
    MacetaPlantGrowth.scheduleHarvestReady(maceta, wait)
end

function MacetaPlantGrowth.ensureAllHarvestReadyScheduled()
    for _, maceta in ipairs(getElementsByType("object")) do
        if MacetaPlant.isMacetaElement(maceta) and MacetaPlant.hasPlantOnMaceta(maceta) then
            MacetaPlantGrowth.ensureHarvestScheduled(maceta)
        end
    end
end

function MacetaPlantGrowth.hasActiveTimer(maceta)
    local key = timerKey(maceta)
    return key and growthTimers[key] and isTimer(growthTimers[key])
end

function MacetaPlantGrowth.ensureScheduled(maceta, delayMs)
    if not isElement(maceta) or not MacetaPlant.hasPlantOnMaceta(maceta) then
        return false
    end

    local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
    if stage >= maxStage() then
        clearGrowthTimer(maceta)
        return false
    end

    if getElementData(maceta, "cr_maceta:needsWater") == true then
        clearGrowthTimer(maceta)
        return false
    end

    if MacetaPlantGrowth.hasActiveTimer(maceta) then
        return true
    end

    local key = timerKey(maceta)
    if not key then
        return false
    end

    delayMs = math.max(500, tonumber(delayMs) or growthIntervalMs())
    setElementData(maceta, "cr_maceta:growthDueAt", getTickCount() + delayMs, false)

    growthTimers[key] = setTimer(function()
        growthTimers[key] = nil
        if isElement(maceta) then
            MacetaPlantGrowth.tryAdvance(maceta)
        end
    end, delayMs, 1)

    return true
end

function MacetaPlantGrowth.onPlantSpawned(maceta, stage)
    MacetaPlantGrowth.ensureScheduled(maceta, growthIntervalMs())
end

function MacetaPlantGrowth.onWatered(maceta)
    if not isElement(maceta) then
        return
    end
    local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
    setElementData(maceta, "cr_maceta:needsWater", false, true)
    MacetaPlantStorage.savePlantState(maceta, stage, false)
    MacetaPlantGrowth.ensureScheduled(maceta, growthIntervalMs())
end

function MacetaPlantGrowth.tryAdvance(maceta)
    if not isElement(maceta) then
        return false
    end

    clearGrowthTimer(maceta)

    if not MacetaPlant.hasPlantOnMaceta(maceta) then
        outputDebugString("[cr_alfombra_macetas] Crecimiento omitido: maceta sin planta.", 2)
        return false
    end

    local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
    if getElementData(maceta, "cr_maceta:needsWater") == true then
        return false
    end

    if stage >= maxStage() then
        return false
    end

    local nextStage = stage + 1
    local needsWaterAfter = nextStage >= 2 and nextStage < maxStage()

    if not MacetaPlant.upgradePlantStage(maceta, nextStage, needsWaterAfter) then
        outputDebugString(
            "[cr_alfombra_macetas] Falló upgrade planta etapa " .. tostring(nextStage) .. " en maceta.",
            1
        )
        MacetaPlantGrowth.ensureScheduled(maceta, 5000)
        return false
    end

    MacetaPlantStorage.savePlantState(maceta, nextStage, needsWaterAfter)

    if needsWaterAfter then
        notifyPlantOwner(maceta, "Maceta", "La planta necesita agua para seguir creciendo.", "warning")
    elseif nextStage >= maxStage() then
        MacetaPlantGrowth.scheduleHarvestReady(maceta, harvestReadyIntervalMs())
    else
        MacetaPlantGrowth.ensureScheduled(maceta, growthIntervalMs())
    end

    outputDebugString(
        "[cr_alfombra_macetas] Planta creció a etapa " .. tostring(nextStage) .. " (agua=" .. tostring(needsWaterAfter) .. ").",
        3
    )
    return true
end

function MacetaPlantGrowth.resumeFromStorage(maceta, stage, needsWater, plantedAt, lastGrowthAt)
    if not isElement(maceta) or not MacetaPlant.hasPlantOnMaceta(maceta) then
        return
    end

    stage = tonumber(stage) or 1
    needsWater = needsWater == true
    setElementData(maceta, "cr_maceta:plantStage", stage, true)
    setElementData(maceta, "cr_maceta:needsWater", needsWater, true)

    if stage >= maxStage() or needsWater then
        MacetaPlantGrowth.resumeHarvestReady(maceta, lastGrowthAt)
        return
    end

    if MacetaPlantGrowth.hasActiveTimer(maceta) then
        return
    end

    local interval = growthIntervalMs()
    local referenceMs = MacetaPlantStorage.parseTimestamp(lastGrowthAt) or MacetaPlantStorage.parseTimestamp(plantedAt)
    local remaining = interval
    if referenceMs then
        local nowMs = getRealTime().timestamp * 1000
        remaining = math.max(500, interval - (nowMs - referenceMs))
    end

    MacetaPlantGrowth.ensureScheduled(maceta, remaining)
end

function MacetaPlantGrowth.ensureAllGrowingPlantsScheduled()
    local now = getTickCount()
    for _, maceta in ipairs(getElementsByType("object")) do
        if MacetaPlant.isMacetaElement(maceta) and MacetaPlant.hasPlantOnMaceta(maceta) then
            local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
            if stage >= maxStage() then
                MacetaPlantGrowth.ensureHarvestScheduled(maceta)
            elseif getElementData(maceta, "cr_maceta:needsWater") == true then
                -- sin timer
            elseif not MacetaPlantGrowth.hasActiveTimer(maceta) then
                local dueAt = tonumber(getElementData(maceta, "cr_maceta:growthDueAt")) or 0
                if dueAt > 0 and now >= dueAt then
                    MacetaPlantGrowth.tryAdvance(maceta)
                else
                    local wait = dueAt > now and (dueAt - now) or growthIntervalMs()
                    MacetaPlantGrowth.ensureScheduled(maceta, wait)
                end
            end
        end
    end
end

setTimer(function()
    MacetaPlantGrowth.ensureAllGrowingPlantsScheduled()
end, 5000, 0)

addEventHandler("onResourceStop", resourceRoot, function()
    for key, timer in pairs(growthTimers) do
        if isTimer(timer) then
            killTimer(timer)
        end
    end
    growthTimers = {}
    for key, timer in pairs(harvestTimers) do
        if isTimer(timer) then
            killTimer(timer)
        end
    end
    harvestTimers = {}
end)
