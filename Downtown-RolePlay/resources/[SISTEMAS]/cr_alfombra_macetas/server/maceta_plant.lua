--[[ Plantar semilla (ítem 82) en macetas vía cr_target ]]

MacetaPlant = MacetaPlant or {}

local plantByMaceta = {}
local macetaBusy = {}
local restorePlantsTimer = nil
local restorePlantsRetryCount = 0

local function notifyPlayer(player, title, msg, notifyType)
    if AlfombraMacetas and AlfombraMacetas.notifyPlayer then
        AlfombraMacetas.notifyPlayer(player, title, msg, notifyType)
    end
end

local function createPlantObject(variantKey, x, y, z, rx, ry, rz, interior, dimension)
    if not exports.crp_accesorios or not exports.crp_accesorios.createPlantWeedObject then
        return false
    end
    local obj = exports.crp_accesorios:createPlantWeedObject(variantKey, x, y, z, rx, ry, rz, interior, dimension)
    return isElement(obj) and obj or false
end

local function destroyPlantObject(obj)
    if not isElement(obj) then
        return
    end
    if isElementAttached(obj) then
        detachElements(obj)
    end
    removeElementData(obj, "cr_maceta:parentPot")
    setElementAlpha(obj, 0)
    setElementCollisionsEnabled(obj, false)
    if exports.crp_accesorios and exports.crp_accesorios.destroyPlantWeedObject then
        exports.crp_accesorios:destroyPlantWeedObject(obj)
    else
        destroyElement(obj)
    end
end

function MacetaPlant.isMacetaElement(element)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    if getElementData(element, "cr_maceta:isPlant") then
        return false
    end
    if getElementData(element, "cr_alfombra:slot") then
        return true
    end
    local token = getElementData(element, "crp_objetos:modelToken")
    if token and tostring(token):lower() == tostring(Config.MacetaVariant or "maceta"):lower() then
        return true
    end
    if getElementData(element, "crp_target:profile") == (Config.MacetaTargetProfile or "maceta") then
        return true
    end
    local res = getResourceFromName("newmodels_red")
    if res and getResourceState(res) == "running" then
        local custom = exports.newmodels_red:getElementCustomModel(element)
        if custom == tonumber(Config.MacetaCustomModelId) then
            return true
        end
    end
    return false
end

function MacetaPlant.registerMacetaElement(maceta)
    if not MacetaPlant.isMacetaElement(maceta) then
        return false
    end
    setElementData(maceta, "crp_target:profile", Config.MacetaTargetProfile or "maceta", true)
    local key = MacetaPlantStorage.getMacetaKey(maceta)
    if key then
        setElementData(maceta, "cr_maceta:key", key, false)
    end
    return true
end

local function getStageConfig(stage)
    stage = tonumber(stage) or 1
    local stages = Config.PlantGrowthStages or {}
    if stages[stage] then
        return stages[stage]
    end
    return {
        variant = Config.PlantVariant or "plant1",
        modelId = tonumber(Config.PlantCustomModelId) or 51000,
        offset = Config.PlantAttachOffset or { x = 0, y = 0, z = 0 },
    }
end

local function getPlantAttachOffsetForStage(stage)
    local cfg = getStageConfig(stage)
    local off = cfg.offset or Config.PlantAttachOffset or {}
    return tonumber(off.x) or 0, tonumber(off.y) or 0, tonumber(off.z) or 0
end

local function getPlantAttachRot()
    local rot = Config.PlantAttachRot or {}
    return tonumber(rot.rx) or 0, tonumber(rot.ry) or 0, tonumber(rot.rz) or 0
end

local function notifyPlantClients(plant, maceta, stage)
    if not isElement(plant) or not isElement(maceta) then
        return
    end
    local interior = getElementInterior(maceta)
    local dimension = getElementDimension(maceta)
    local receivers = {}
    for _, p in ipairs(getElementsByType("player")) do
        if getElementInterior(p) == interior and getElementDimension(p) == dimension then
            receivers[#receivers + 1] = p
        end
    end
    if #receivers > 0 then
        triggerClientEvent(receivers, "cr_alfombra_macetas:plantStageChanged", resourceRoot, plant, maceta, stage)
        triggerClientEvent(receivers, "cr_alfombra_macetas:plantSpawned", resourceRoot, plant, maceta)
    end
end

local function attachPlantToMaceta(plant, maceta, stage)
    local ox, oy, oz = getPlantAttachOffsetForStage(stage)
    local orx, ory, orz = getPlantAttachRot()
    return attachElements(plant, maceta, ox, oy, oz, orx, ory, orz)
end

local function applyPlantMetadata(plant, maceta, stage, needsWater)
    stage = tonumber(stage) or 1
    setElementData(plant, "cr_maceta:isPlant", true, true)
    setElementData(plant, "cr_maceta:plantStage", stage, true)
    setElementData(plant, "cr_maceta:parentPot", maceta, true)
    setElementData(maceta, "cr_maceta:hasPlant", true, true)
    setElementData(maceta, "cr_maceta:plantStage", stage, true)
    setElementData(maceta, "cr_maceta:needsWater", needsWater == true, true)
end

function MacetaPlant.upgradePlantStage(maceta, stage, needsWater)
    if not isElement(maceta) then
        return false
    end
    stage = tonumber(stage) or 1

    local plant = MacetaPlant.getPlantOnMaceta(maceta)
    if not isElement(plant) then
        return false
    end

    local cfg = getStageConfig(stage)
    local modelId = tonumber(cfg.modelId)
    if not modelId then
        return false
    end

    local waterFlag = needsWater
    if waterFlag == nil then
        waterFlag = getElementData(maceta, "cr_maceta:needsWater") == true
    end

    if exports.newmodels_red and exports.newmodels_red.setElementModel then
        exports.newmodels_red:setElementModel(plant, modelId)
    else
        setElementModel(plant, modelId)
    end

    if isElementAttached(plant) then
        detachElements(plant)
    end

    if not attachPlantToMaceta(plant, maceta, stage) then
        outputDebugString("[cr_alfombra_macetas] No se pudo re-attach planta etapa " .. stage, 1)
        return false
    end

    applyPlantMetadata(plant, maceta, stage, waterFlag)
    plantByMaceta[maceta] = plant
    setElementCollisionsEnabled(plant, true)
    setElementAlpha(plant, 0)
    notifyPlantClients(plant, maceta, stage)
    return true
end

function MacetaPlant.getPlantOnMaceta(maceta)
    if not isElement(maceta) then
        return nil
    end
    local cached = plantByMaceta[maceta]
    if isElement(cached) then
        return cached
    end
    plantByMaceta[maceta] = nil

    local attached = getAttachedElements(maceta)
    if type(attached) == "table" then
        for _, obj in ipairs(attached) do
            if isElement(obj) and getElementData(obj, "cr_maceta:isPlant") then
                plantByMaceta[maceta] = obj
                return obj
            end
        end
    end
    return nil
end

function MacetaPlant.hasPlantOnMaceta(maceta)
    return isElement(MacetaPlant.getPlantOnMaceta(maceta))
end

local function destroyPlantOnMaceta(maceta)
    if MacetaPlantGrowth and MacetaPlantGrowth.cancel then
        MacetaPlantGrowth.cancel(maceta)
    end
    local plant = MacetaPlant.getPlantOnMaceta(maceta)
    if isElement(plant) then
        destroyPlantObject(plant)
    end
    plantByMaceta[maceta] = nil
    setElementData(maceta, "cr_maceta:hasPlant", false, true)
    removeElementData(maceta, "cr_maceta:plantedBy")
    MacetaPlantStorage.removePlant(maceta)
end

function MacetaPlant.spawnPlantOnMaceta(maceta, stage, skipGrowthTimer)
    if not isElement(maceta) or MacetaPlant.hasPlantOnMaceta(maceta) then
        return false
    end

    stage = tonumber(stage) or 1
    MacetaPlant.registerMacetaElement(maceta)

    local cfg = getStageConfig(stage)
    local mx, my, mz = getElementPosition(maceta)
    local mrx, mry, mrz = getElementRotation(maceta)
    local interior = getElementInterior(maceta)
    local dimension = getElementDimension(maceta)

    local plant = createPlantObject(
        cfg.variant,
        mx, my, mz,
        mrx, mry, mrz,
        interior, dimension
    )
    if not isElement(plant) then
        return false
    end

    if not attachPlantToMaceta(plant, maceta, stage) then
        destroyPlantObject(plant)
        return false
    end

    applyPlantMetadata(plant, maceta, stage, false)
    plantByMaceta[maceta] = plant
    MacetaPlantStorage.savePlantState(maceta, stage, false)
    setElementCollisionsEnabled(plant, true)
    setElementAlpha(plant, 0)
    notifyPlantClients(plant, maceta, stage)

    if not skipGrowthTimer and MacetaPlantGrowth and MacetaPlantGrowth.onPlantSpawned then
        setElementData(maceta, "cr_maceta:growthDueAt", getTickCount() + (tonumber(Config.PlantGrowthIntervalMs) or 20000), false)
        MacetaPlantGrowth.onPlantSpawned(maceta, stage)
    end

    return plant
end

function MacetaPlant.getMacetaStandPosition(maceta, player)
    if not isElement(maceta) then
        return nil
    end
    local cx, cy, cz = getElementPosition(maceta)
    local standDist = tonumber(Config.ActionStandDistance) or 0.85

    if isElement(player) and getElementType(player) == "player" then
        local px, py = getElementPosition(player)
        local toPlayerX, toPlayerY = px - cx, py - cy
        local lenToPlayer = math.sqrt(toPlayerX * toPlayerX + toPlayerY * toPlayerY)
        if lenToPlayer > 0.15 then
            local dirX, dirY = toPlayerX / lenToPlayer, toPlayerY / lenToPlayer
            local sx = cx + dirX * standDist
            local sy = cy + dirY * standDist
            local rot = -math.deg(math.atan2(cx - sx, cy - sy))
            return sx, sy, cz, rot
        end
    end

    local rz = math.rad(getElementRotation(maceta))
    local dx, dy = math.sin(rz), -math.cos(rz)
    local sx = cx + dx * standDist
    local sy = cy + dy * standDist
    local rot = -math.deg(math.atan2(cx - sx, cy - sy))
    return sx, sy, cz, rot
end

function MacetaPlant.isMacetaBusy(maceta)
    return isElement(maceta) and macetaBusy[maceta] ~= nil
end

function MacetaPlant.reserveMaceta(maceta, player)
    if not isElement(maceta) or not isElement(player) then
        return false
    end
    local holder = macetaBusy[maceta]
    if isElement(holder) and holder ~= player then
        return false
    end
    macetaBusy[maceta] = player
    return true
end

function MacetaPlant.releaseMaceta(maceta, player)
    if not isElement(maceta) then
        return
    end
    if macetaBusy[maceta] == player then
        macetaBusy[maceta] = nil
    end
end

function MacetaPlant.releaseAllForPlayer(player)
    if not isElement(player) then
        return
    end
    for maceta, holder in pairs(macetaBusy) do
        if holder == player then
            macetaBusy[maceta] = nil
        end
    end
end

function MacetaPlant.validatePlantAction(player, maceta)
    if not isElement(player) or not MacetaPlant.isMacetaElement(maceta) then
        return false, "invalid"
    end
    MacetaPlant.registerMacetaElement(maceta)

    if MacetaPlant.hasPlantOnMaceta(maceta) then
        notifyPlayer(player, "Maceta", "Esta maceta ya tiene una planta.", "warning")
        return false, "already_planted"
    end

    if MacetaPlant.isMacetaBusy(maceta) then
        notifyPlayer(player, "Maceta", "Alguien ya está usando esta maceta.", "warning")
        return false, "busy"
    end

    if not AlfombraInventory.isReady() then
        notifyPlayer(player, "Maceta", "El inventario no está disponible.", "error")
        return false, "no_inventory"
    end

    local seedName = AlfombraInventory.getSeedName()
    if AlfombraInventory.countSeed(player) < 1 then
        notifyPlayer(
            player,
            "Maceta",
            "Necesitas una " .. seedName:lower() .. " en el inventario.",
            "warning"
        )
        return false, "no_item"
    end

    return true, "ok", Config.PlantActionLabel or "Plantando semilla..."
end

function MacetaPlant.executePlantAction(player, maceta)
    if not isElement(player) or not MacetaPlant.isMacetaElement(maceta) then
        return false, "invalid"
    end

    if MacetaPlant.hasPlantOnMaceta(maceta) then
        notifyPlayer(player, "Maceta", "Esta maceta ya tiene una planta.", "warning")
        return false, "already_planted"
    end

    if not AlfombraInventory.takeOneSeed(player) then
        notifyPlayer(player, "Maceta", "No se pudo usar la semilla del inventario.", "error")
        return false, "take_failed"
    end

    if not MacetaPlant.spawnPlantOnMaceta(maceta) then
        AlfombraInventory.giveSeed(player)
        notifyPlayer(player, "Maceta", "No se pudo colocar la planta en la maceta.", "error")
        return false, "spawn_failed"
    end

    local ownerSerial = getPlayerSerial(player)
    setElementData(maceta, "cr_maceta:plantedBy", ownerSerial, false)
    MacetaPlantStorage.savePlantState(maceta, 1, false, ownerSerial)

    notifyPlayer(player, "Maceta", "Semilla plantada correctamente.", "success")
    return true
end

function MacetaPlant.validateWaterAction(player, maceta)
    if not isElement(player) or not MacetaPlant.isMacetaElement(maceta) then
        return false, "invalid"
    end
    MacetaPlant.registerMacetaElement(maceta)

    if not MacetaPlant.hasPlantOnMaceta(maceta) then
        notifyPlayer(player, "Maceta", "No hay ninguna planta en esta maceta.", "warning")
        return false, "no_plant"
    end

    if getElementData(maceta, "cr_maceta:needsWater") ~= true then
        notifyPlayer(player, "Maceta", "La planta no necesita agua ahora.", "warning")
        return false, "no_water_needed"
    end

    if MacetaPlant.isMacetaBusy(maceta) then
        notifyPlayer(player, "Maceta", "Alguien ya está usando esta maceta.", "warning")
        return false, "busy"
    end

    if not AlfombraInventory.isReady() then
        notifyPlayer(player, "Maceta", "El inventario no está disponible.", "error")
        return false, "no_inventory"
    end

    if AlfombraInventory.countWater(player) < 1 then
        notifyPlayer(
            player,
            "Maceta",
            "Necesitas una regadera con agua en el inventario.",
            "warning"
        )
        return false, "no_item"
    end

    return true, "ok", Config.WaterActionLabel or "Regando planta..."
end

function MacetaPlant.executeWaterAction(player, maceta)
    if not isElement(player) or not MacetaPlant.isMacetaElement(maceta) then
        return false, "invalid"
    end

    if getElementData(maceta, "cr_maceta:needsWater") ~= true then
        notifyPlayer(player, "Maceta", "La planta no necesita agua ahora.", "warning")
        return false, "no_water_needed"
    end

    local took, remainingUses, becameEmpty = AlfombraInventory.takeOneWater(player)
    if not took then
        notifyPlayer(player, "Maceta", "No se pudo usar la regadera del inventario.", "error")
        return false, "take_failed"
    end

    if MacetaPlantGrowth and MacetaPlantGrowth.onWatered then
        MacetaPlantGrowth.onWatered(maceta)
    else
        setElementData(maceta, "cr_maceta:needsWater", false, true)
        MacetaPlantStorage.savePlantState(
            maceta,
            tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1,
            false
        )
    end

    if becameEmpty then
        notifyPlayer(player, "Maceta", "Planta regada. La regadera quedó vacía.", "success")
    elseif tonumber(remainingUses) and remainingUses > 0 then
        notifyPlayer(
            player,
            "Maceta",
            "Planta regada. Te quedan " .. tostring(remainingUses) .. " usos en la regadera.",
            "success"
        )
    else
        notifyPlayer(player, "Maceta", "Planta regada correctamente.", "success")
    end
    return true
end

local function maxPlantStage()
    local stages = Config.PlantGrowthStages or {}
    return math.max(1, #stages)
end

function MacetaPlant.validateHarvestAction(player, maceta)
    if not isElement(player) or not MacetaPlant.isMacetaElement(maceta) then
        return false, "invalid"
    end
    MacetaPlant.registerMacetaElement(maceta)

    if not MacetaPlant.hasPlantOnMaceta(maceta) then
        notifyPlayer(player, "Maceta", "No hay ninguna planta en esta maceta.", "warning")
        return false, "no_plant"
    end

    local stage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
    if stage < maxPlantStage() then
        notifyPlayer(player, "Maceta", "La planta aún no está lista para cultivar.", "warning")
        return false, "not_ready"
    end

    if getElementData(maceta, "cr_maceta:readyToHarvest") ~= true then
        notifyPlayer(player, "Maceta", "La planta aún está madurando. Espera un poco más.", "warning")
        return false, "harvest_not_ready"
    end

    if MacetaPlant.isMacetaBusy(maceta) then
        notifyPlayer(player, "Maceta", "Alguien ya está usando esta maceta.", "warning")
        return false, "busy"
    end

    if not AlfombraInventory.isReady() then
        notifyPlayer(player, "Maceta", "El inventario no está disponible.", "error")
        return false, "no_inventory"
    end

    if AlfombraInventory.countScissors(player) < 1 then
        notifyPlayer(
            player,
            "Maceta",
            "Necesitas una tijera con usos disponibles en el inventario.",
            "warning"
        )
        return false, "no_item"
    end

    return true, "ok", Config.HarvestActionLabel or "Cultivando planta..."
end

function MacetaPlant.executeHarvestAction(player, maceta)
    if not isElement(player) or not MacetaPlant.isMacetaElement(maceta) then
        return false, "invalid"
    end

    if getElementData(maceta, "cr_maceta:readyToHarvest") ~= true then
        notifyPlayer(player, "Maceta", "La planta aún no está lista para cultivar.", "warning")
        return false, "harvest_not_ready"
    end

    if not AlfombraInventory.giveHarvestReward(player) then
        notifyPlayer(player, "Maceta", "No se pudo entregar la cosecha al inventario.", "error")
        return false, "reward_failed"
    end

    local took, remainingUses, depleted = AlfombraInventory.takeOneScissorsUse(player)
    if not took then
        notifyPlayer(player, "Maceta", "No se pudo usar la tijera del inventario.", "error")
        return false, "take_failed"
    end

    destroyPlantOnMaceta(maceta)

    local amount = tonumber(Config.HarvestRewardAmount) or 2
    local rewardName = AlfombraInventory.getHarvestRewardName()
    if depleted then
        notifyPlayer(
            player,
            "Maceta",
            "Cosecha lista. Recibiste " .. tostring(amount) .. " " .. rewardName:lower() .. ". Tu tijera se desgastó.",
            "success"
        )
    elseif tonumber(remainingUses) and remainingUses > 0 then
        notifyPlayer(
            player,
            "Maceta",
            "Cosecha lista. Recibiste " .. tostring(amount) .. " " .. rewardName:lower()
                .. ". Te quedan " .. tostring(remainingUses) .. " usos en la tijera.",
            "success"
        )
    else
        notifyPlayer(
            player,
            "Maceta",
            "Cosecha lista. Recibiste " .. tostring(amount) .. " " .. rewardName:lower() .. ".",
            "success"
        )
    end
    return true
end

local function findMacetaByKey(key)
    key = tostring(key or "")
    if key == "" then
        return nil
    end

    if key:sub(1, 4) == "uid:" then
        local uid = key:sub(5)
        for _, obj in ipairs(getElementsByType("object")) do
            if tostring(getElementData(obj, "crp_objetos:uid") or "") == uid and MacetaPlant.isMacetaElement(obj) then
                return obj
            end
        end
        return nil
    end

    local parentKey, slot = key:match("^(.+):pot:(%d+)$")
    if parentKey and slot then
        slot = tonumber(slot)
        for _, obj in ipairs(getElementsByType("object")) do
            if MacetaPlant.isMacetaElement(obj)
                and tonumber(getElementData(obj, "cr_alfombra:slot")) == slot then
                local parent = getElementData(obj, "cr_alfombra:parent")
                if isElement(parent) and AlfombraStorage.getAlfombraKey(parent) == parentKey then
                    return obj
                end
            end
        end
        return nil
    end

    if key:sub(1, 4) == "pos:" then
        local interior, dimension, x, y, z = key:match("^pos:(%d+):(%d+):([%-%.%d]+):([%-%.%d]+):([%-%.%d]+)$")
        interior = tonumber(interior)
        dimension = tonumber(dimension)
        x, y, z = tonumber(x), tonumber(y), tonumber(z)
        if not x then
            return nil
        end
        local best, bestDist = nil, 0.75
        for _, obj in ipairs(getElementsByType("object")) do
            if MacetaPlant.isMacetaElement(obj)
                and getElementInterior(obj) == interior
                and getElementDimension(obj) == dimension then
                local ox, oy, oz = getElementPosition(obj)
                local d = getDistanceBetweenPoints3D(x, y, z, ox, oy, oz)
                if d < bestDist then
                    best, bestDist = obj, d
                end
            end
        end
        return best
    end

    return nil
end

local function restoreAllPlantsFromDatabase()
    if not MacetaPlantStorage.ensureDatabase() then
        return 0, 0
    end
    local plants = MacetaPlantStorage.loadAllPlants()
    local restored, missing = 0, 0
    for _, row in ipairs(plants) do
        local maceta = findMacetaByKey(row.key)
        if isElement(maceta) then
            MacetaPlant.registerMacetaElement(maceta)
            if not MacetaPlant.hasPlantOnMaceta(maceta) then
                MacetaPlant.spawnPlantOnMaceta(maceta, row.stage, true)
            else
                local currentStage = tonumber(getElementData(maceta, "cr_maceta:plantStage")) or 1
                if currentStage ~= row.stage then
                    MacetaPlant.upgradePlantStage(maceta, row.stage)
                end
                setElementData(maceta, "cr_maceta:needsWater", row.needsWater, true)
                setElementData(maceta, "cr_maceta:plantStage", row.stage, true)
            end
            if row.plantedBySerial and tostring(row.plantedBySerial) ~= "" then
                setElementData(maceta, "cr_maceta:plantedBy", tostring(row.plantedBySerial), false)
            end
            if MacetaPlantGrowth and MacetaPlantGrowth.resumeFromStorage then
                if not MacetaPlantGrowth.hasActiveTimer(maceta) then
                    MacetaPlantGrowth.resumeFromStorage(
                        maceta,
                        row.stage,
                        row.needsWater,
                        row.plantedAt,
                        row.lastGrowthAt
                    )
                end
            end
            restored = restored + 1
        else
            missing = missing + 1
        end
    end
    outputDebugString(
        "[cr_alfombra_macetas] Plantas restauradas en " .. restored .. "/" .. (restored + missing) .. " macetas (" .. missing .. " pendientes).",
        3
    )
    return missing, restored + missing
end

function MacetaPlant.scheduleRestoreFromDatabase(customDelay)
    if isTimer(restorePlantsTimer) then
        killTimer(restorePlantsTimer)
        restorePlantsTimer = nil
    end

    local delay = tonumber(customDelay)
    if not delay then
        delay = math.max(500, tonumber(Config.RestoreDelayMs) or 2500) + 500
    end

    restorePlantsTimer = setTimer(function()
        restorePlantsTimer = nil
        local missing, total = restoreAllPlantsFromDatabase()
        local maxRetries = tonumber(Config.RestoreMaxRetries) or 12
        local retryDelay = math.max(1000, tonumber(Config.RestoreRetryIntervalMs) or 2000)

        if total > 0 and missing > 0 and restorePlantsRetryCount < maxRetries then
            restorePlantsRetryCount = restorePlantsRetryCount + 1
            MacetaPlant.scheduleRestoreFromDatabase(retryDelay)
            return
        end

        restorePlantsRetryCount = 0
    end, delay, 1)
end

function MacetaPlant.handleTargetAction(player, profileId, optionId, element)
    profileId = tostring(profileId or ""):lower()
    optionId = tostring(optionId or ""):lower()
    if profileId ~= (Config.MacetaTargetProfile or "maceta") then
        return false, "wrong_action"
    end
    if optionId == "plantar" then
        return AlfombraInteraction.requestMacetaPlant(player, element)
    end
    if optionId == "regar" then
        return AlfombraInteraction.requestMacetaWater(player, element)
    end
    if optionId == "cultivar" then
        return AlfombraInteraction.requestMacetaHarvest(player, element)
    end
    return false, "wrong_action"
end

function MacetaPlant.cleanupMaceta(maceta)
    plantByMaceta[maceta] = nil
    macetaBusy[maceta] = nil
end

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) ~= "object" then
        return
    end
    if getElementData(source, "cr_maceta:isPlant") then
        local pot = getElementData(source, "cr_maceta:parentPot")
        if not isElement(pot) then
            pot = getElementAttachedTo(source)
        end
        if isElement(pot) then
            plantByMaceta[pot] = nil
            if MacetaPlantGrowth and MacetaPlantGrowth.cancel then
                MacetaPlantGrowth.cancel(pot)
            end
            setElementData(pot, "cr_maceta:hasPlant", false, true)
            MacetaPlantStorage.removePlant(pot)
        end
        return
    end
    if MacetaPlant.isMacetaElement(source) then
        if MacetaPlantGrowth and MacetaPlantGrowth.cancel then
            MacetaPlantGrowth.cancel(source)
        end
        destroyPlantOnMaceta(source)
        MacetaPlant.cleanupMaceta(source)
    end
end)

local function resyncVisiblePlants()
    for _, obj in ipairs(getElementsByType("object")) do
        if getElementData(obj, "cr_maceta:isPlant") then
            setElementData(obj, "cr_maceta:isPlant", true, true)
            local pot = getElementData(obj, "cr_maceta:parentPot")
            if not isElement(pot) then
                pot = getElementAttachedTo(obj)
            end
            if isElement(pot) then
                setElementData(pot, "cr_maceta:hasPlant", true, true)
                local stage = tonumber(getElementData(obj, "cr_maceta:plantStage")) or 1
                setElementData(pot, "cr_maceta:plantStage", stage, true)
                setElementData(pot, "cr_maceta:needsWater", getElementData(pot, "cr_maceta:needsWater") == true, true)
                plantByMaceta[pot] = obj
                MacetaPlant.upgradePlantStage(pot, stage, getElementData(pot, "cr_maceta:needsWater") == true)
            end
            local interior = getElementInterior(obj)
            local dimension = getElementDimension(obj)
            local receivers = {}
            for _, p in ipairs(getElementsByType("player")) do
                if getElementInterior(p) == interior and getElementDimension(p) == dimension then
                    receivers[#receivers + 1] = p
                end
            end
            if #receivers > 0 then
                local stage = tonumber(getElementData(obj, "cr_maceta:plantStage")) or 1
                triggerClientEvent(receivers, "cr_alfombra_macetas:plantStageChanged", resourceRoot, obj, pot, stage)
                triggerClientEvent(receivers, "cr_alfombra_macetas:plantSpawned", resourceRoot, obj, pot)
            end
        end
    end
    if MacetaPlantGrowth and MacetaPlantGrowth.ensureAllGrowingPlantsScheduled then
        MacetaPlantGrowth.ensureAllGrowingPlantsScheduled()
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    MacetaPlantStorage.ensureDatabase()
    MacetaPlant.scheduleRestoreFromDatabase()
    setTimer(resyncVisiblePlants, 1500, 1)
end)

addEventHandler("onResourceStart", root, function(startedRes)
    local name = getResourceName(startedRes)
    if name == "crp_objetos" or name == "crp_accesorios" then
        MacetaPlant.scheduleRestoreFromDatabase()
    end
end)

addEventHandler("crp_accesorios:modelsReady", root, function()
    MacetaPlant.scheduleRestoreFromDatabase()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isTimer(restorePlantsTimer) then
        killTimer(restorePlantsTimer)
        restorePlantsTimer = nil
    end
    plantByMaceta = {}
    macetaBusy = {}
end)
