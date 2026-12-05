--[[
    Sistema-SkinVeh — servidor
    Persistencia SQLite (skins.db) + createcustom + sync elementData.
]]

local db
local pendingByVehId = {} -- [vehicleId] = skinId (si el veh aun no existe)
local repairTimers = {}   -- [vehicle] = timer
local baseHandlingByVehicle = {}

local DAMAGE_PROTECTED_MODELS = {
    [579] = true,
}

local STABLE_HANDLING_MODELS = {
    [579] = true,
}

local function dbExecSafe(query, ...)
    if not db then return false end
    return dbExec(db, query, ...)
end

local function dbQueryPoll(query, ...)
    if not db then return nil end
    local qh = dbQuery(db, query, ...)
    if not qh then return nil end
    local result = dbPoll(qh, -1)
    return result
end

local function openDatabase()
    db = dbConnect("sqlite", "skins.db")
    if not db then
        outputDebugString("[SkinVeh] No se pudo abrir skins.db", 1)
        return false
    end
    dbExecSafe([[
        CREATE TABLE IF NOT EXISTS vehicle_skins (
            vehicle_id INTEGER PRIMARY KEY,
            model INTEGER NOT NULL,
            skin_id INTEGER NOT NULL
        )
    ]])
    return true
end

local function saveSkin(vehicleId, model, skinId)
    vehicleId = tonumber(vehicleId)
    model = tonumber(model)
    skinId = tonumber(skinId) or 0
    if not vehicleId or vehicleId <= 0 then return false end

    if skinId <= 0 then
        dbExecSafe("DELETE FROM vehicle_skins WHERE vehicle_id = ?", vehicleId)
        pendingByVehId[vehicleId] = nil
        return true
    end

    dbExecSafe(
        "INSERT OR REPLACE INTO vehicle_skins (vehicle_id, model, skin_id) VALUES (?, ?, ?)",
        vehicleId, model, skinId
    )
    pendingByVehId[vehicleId] = skinId
    return true
end

local function loadSkinFromDb(vehicleId)
    vehicleId = tonumber(vehicleId)
    if not vehicleId then return 0 end
    if pendingByVehId[vehicleId] ~= nil then
        return pendingByVehId[vehicleId]
    end
    local rows = dbQueryPoll("SELECT skin_id FROM vehicle_skins WHERE vehicle_id = ? LIMIT 1", vehicleId)
    if rows and rows[1] then
        local sid = tonumber(rows[1].skin_id) or 0
        pendingByVehId[vehicleId] = sid
        return sid
    end
    return 0
end

local function setVehicleSkinData(vehicle, skinId, sync)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return false
    end
    skinId = tonumber(skinId) or 0
    local model = SkinVeh_getVehicleModel(vehicle)
    if skinId > 0 and not SkinVeh_getSkinFile(model, skinId) then
        return false, "skin_id invalido para este modelo"
    end

    setElementData(vehicle, SKINVEH.DATA_KEY, skinId, sync ~= false)

    local vehId = SkinVeh_getPersistentId(vehicle)
    if vehId then
        saveSkin(vehId, model, skinId)
    end
    return true
end

--- Aplica skin por ID consecutivo (1,2,3...). skinId 0 = default.
function createCustom(vehicle, skinId)
    return setVehicleSkinData(vehicle, skinId, true)
end

function getVehicleCustomSkin(vehicle)
    if not isElement(vehicle) then return 0 end
    return tonumber(getElementData(vehicle, SKINVEH.DATA_KEY)) or 0
end

local function applyStoredSkin(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then return end
    local model = SkinVeh_getVehicleModel(vehicle)
    if not SkinVeh_hasModel(model) then return end

    local vehId = SkinVeh_getPersistentId(vehicle)
    local skinId = 0
    if vehId then
        skinId = loadSkinFromDb(vehId)
    else
        skinId = tonumber(getElementData(vehicle, SKINVEH.DATA_KEY)) or 0
    end

    if skinId > 0 and not SkinVeh_getSkinFile(model, skinId) then
        skinId = 0
    end
    setElementData(vehicle, SKINVEH.DATA_KEY, skinId, true)
end

local function cloneVector3(v)
    if type(v) ~= "table" then return nil end
    return { v[1] or v.x or 0, v[2] or v.y or 0, v[3] or v.z or 0 }
end

local function captureBaseHandling(vehicle)
    if baseHandlingByVehicle[vehicle] then
        return baseHandlingByVehicle[vehicle]
    end

    local h = getVehicleHandling(vehicle)
    if not h then return nil end

    baseHandlingByVehicle[vehicle] = {
        mass = h.mass,
        turnMass = h.turnMass,
        dragCoeff = h.dragCoeff,
        brakeDeceleration = h.brakeDeceleration,
        brakeBias = h.brakeBias,
        tractionMultiplier = h.tractionMultiplier,
        tractionLoss = h.tractionLoss,
        tractionBias = h.tractionBias,
        steeringLock = h.steeringLock,
        suspensionForceLevel = h.suspensionForceLevel,
        suspensionDamping = h.suspensionDamping,
        suspensionHighSpeedDamping = h.suspensionHighSpeedDamping,
        suspensionUpperLimit = h.suspensionUpperLimit,
        suspensionLowerLimit = h.suspensionLowerLimit,
        suspensionFrontRearBias = h.suspensionFrontRearBias,
        suspensionAntiDiveMultiplier = h.suspensionAntiDiveMultiplier,
        centerOfMass = cloneVector3(h.centerOfMass),
    }

    return baseHandlingByVehicle[vehicle]
end

local function applyStableHandling(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then return end
    if not STABLE_HANDLING_MODELS[getElementModel(vehicle)] then return end

    local base = captureBaseHandling(vehicle)
    if not base then return end

    if base.mass then
        setVehicleHandling(vehicle, "mass", base.mass * 0.99)
    end
    if base.turnMass then
        setVehicleHandling(vehicle, "turnMass", base.turnMass * 1.02)
    end
    if base.dragCoeff then
        setVehicleHandling(vehicle, "dragCoeff", base.dragCoeff * 0.98)
    end
    if base.brakeDeceleration then
        setVehicleHandling(vehicle, "brakeDeceleration", base.brakeDeceleration * 1.24)
    end
    if base.brakeBias then
        setVehicleHandling(vehicle, "brakeBias", math.max(0.50, math.min(0.56, base.brakeBias + 0.02)))
    end
    if base.tractionMultiplier then
        setVehicleHandling(vehicle, "tractionMultiplier", base.tractionMultiplier * 1.22)
    end
    if base.tractionLoss then
        setVehicleHandling(vehicle, "tractionLoss", base.tractionLoss * 1.08)
    end
    if base.tractionBias then
        setVehicleHandling(vehicle, "tractionBias", math.max(0.48, math.min(0.52, base.tractionBias)))
    end
    if base.steeringLock then
        setVehicleHandling(vehicle, "steeringLock", base.steeringLock * 0.96)
    end
    if base.suspensionForceLevel then
        setVehicleHandling(vehicle, "suspensionForceLevel", base.suspensionForceLevel * 0.97)
    end
    if base.suspensionDamping then
        setVehicleHandling(vehicle, "suspensionDamping", base.suspensionDamping * 1.12)
    end
    if base.suspensionHighSpeedDamping then
        setVehicleHandling(vehicle, "suspensionHighSpeedDamping", base.suspensionHighSpeedDamping * 1.10)
    end
    if base.suspensionFrontRearBias then
        setVehicleHandling(vehicle, "suspensionFrontRearBias", base.suspensionFrontRearBias)
    end
    if base.suspensionAntiDiveMultiplier then
        setVehicleHandling(vehicle, "suspensionAntiDiveMultiplier", base.suspensionAntiDiveMultiplier * 1.10)
    end
    if base.suspensionUpperLimit then
        setVehicleHandling(vehicle, "suspensionUpperLimit", base.suspensionUpperLimit * 0.92)
    end
    if base.suspensionLowerLimit then
        setVehicleHandling(vehicle, "suspensionLowerLimit", base.suspensionLowerLimit * 0.92)
    end
    if base.centerOfMass then
        setVehicleHandling(vehicle, "centerOfMass", {
            base.centerOfMass[1],
            base.centerOfMass[2],
            base.centerOfMass[3] - 0.08,
        })
    end
end

local function cancelRepairTimer(vehicle)
    local timer = repairTimers[vehicle]
    if timer and isTimer(timer) then
        killTimer(timer)
    end
    repairTimers[vehicle] = nil
end

local function restoreVehicleVisualDamage(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then return end
    if not DAMAGE_PROTECTED_MODELS[getElementModel(vehicle)] then return end

    local health = getElementHealth(vehicle) or 1000
    if health <= 250 then
        return
    end

    for panel = 0, 6 do
        if getVehiclePanelState(vehicle, panel) ~= 0 then
            setVehiclePanelState(vehicle, panel, 0)
        end
    end

    for door = 0, 5 do
        if getVehicleDoorState(vehicle, door) ~= 0 then
            setVehicleDoorState(vehicle, door, 0)
        end
    end

    setVehicleWheelStates(vehicle, 0, 0, 0, 0)
    fixVehicle(vehicle)
    setElementHealth(vehicle, health)
    applyStoredSkin(vehicle)
    triggerClientEvent(root, "SkinVeh.forceRefresh", vehicle)
end

local function scheduleVehicleRepair(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then return end
    if not DAMAGE_PROTECTED_MODELS[getElementModel(vehicle)] then return end

    cancelRepairTimer(vehicle)
    repairTimers[vehicle] = setTimer(function(veh)
        repairTimers[veh] = nil
        restoreVehicleVisualDamage(veh)
    end, 150, 1, vehicle)
end

local function refreshAllVehicles()
    for _, veh in ipairs(getElementsByType("vehicle")) do
        applyStableHandling(veh)
        applyStoredSkin(veh)
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    if not openDatabase() then return end

    -- Precarga cache de DB
    local rows = dbQueryPoll("SELECT vehicle_id, skin_id FROM vehicle_skins")
    if rows then
        for i = 1, #rows do
            local vid = tonumber(rows[i].vehicle_id)
            local sid = tonumber(rows[i].skin_id) or 0
            if vid then
                pendingByVehId[vid] = sid
            end
        end
    end

    setTimer(refreshAllVehicles, 500, 1)
    outputDebugString("[SkinVeh] Resource iniciado (DB skins.db lista)", 3)
end)

-- Cuando el sistema de vehiculos asigna vehicleID/idveh
addEventHandler("onElementDataChange", root, function(dataName, oldValue)
    if getElementType(source) ~= "vehicle" then return end
    if dataName ~= "vehicleID" and dataName ~= "idveh" and dataName ~= "dbid" then return end
    if not SkinVeh_hasModel(SkinVeh_getVehicleModel(source)) then return end

    local vehId = tonumber(getElementData(source, dataName))
    if not vehId or vehId <= 0 then return end

    local current = tonumber(getElementData(source, SKINVEH.DATA_KEY)) or 0
    local stored = loadSkinFromDb(vehId)

    if stored > 0 and stored ~= current then
        setElementData(source, SKINVEH.DATA_KEY, stored, true)
    elseif current > 0 and stored == 0 then
        -- Skin aplicada antes de tener ID: persistir
        saveSkin(vehId, SkinVeh_getVehicleModel(source), current)
    end
end)

addEventHandler("onVehicleRespawn", root, function()
    cancelRepairTimer(source)
    applyStableHandling(source)
    applyStoredSkin(source)
end)

addEventHandler("onVehicleDamage", root, function()
    scheduleVehicleRepair(source)
end)

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) ~= "vehicle" then return end
    cancelRepairTimer(source)
    baseHandlingByVehicle[source] = nil
    -- No borramos DB: el vehiculo puede volver a spawnear con el mismo ID
end)

-- /createcustom [id]  — aplica skin al vehiculo ocupado (conductor)
addCommandHandler("createcustom", function(player, _, skinArg)
    if not isElement(player) then return end
    local veh = getPedOccupiedVehicle(player)
    if not veh or getPedOccupiedVehicleSeat(player) ~= 0 then
        outputChatBox("#FF5555[SkinVeh] Debes ser conductor de un vehiculo.", player, 255, 255, 255, true)
        return
    end

    local model = SkinVeh_getVehicleModel(veh)
    if not SkinVeh_hasModel(model) then
        outputChatBox("#FF5555[SkinVeh] Este modelo no tiene skins custom.", player, 255, 255, 255, true)
        return
    end

    local skinId = tonumber(skinArg)
    if not skinId then
        local maxId = SkinVeh_getMaxSkin(model)
        outputChatBox("#66CCFF[SkinVeh] Uso: /createcustom [0-" .. maxId .. "]", player, 255, 255, 255, true)
        local current = getVehicleCustomSkin(veh)
        outputChatBox("#AAAAAA Skin actual: " .. current .. " | Modelo: " .. model, player, 255, 255, 255, true)
        for i = 1, maxId do
            outputChatBox("#888888  " .. i .. " = " .. SkinVeh_skinLabel(model, i), player, 255, 255, 255, true)
        end
        return
    end

    skinId = math.floor(skinId)
    if skinId < 0 then skinId = 0 end

    local ok, err = createCustom(veh, skinId)
    if not ok then
        outputChatBox("#FF5555[SkinVeh] " .. tostring(err or "No se pudo aplicar"), player, 255, 255, 255, true)
        return
    end

    if skinId == 0 then
        outputChatBox("#55FF55[SkinVeh] Skin removida (default).", player, 255, 255, 255, true)
    else
        outputChatBox(
            "#55FF55[SkinVeh] Skin #" .. skinId .. " (" .. SkinVeh_skinLabel(model, skinId) .. ") aplicada.",
            player, 255, 255, 255, true
        )
        if not SkinVeh_getPersistentId(veh) then
            outputChatBox("#FFAA00[SkinVeh] Aviso: el vehiculo no tiene vehicleID; se guardara al asignarlo.", player, 255, 255, 255, true)
        end
    end
end, false, false)

-- /listskins — lista IDs del modelo actual
addCommandHandler("listskins", function(player)
    local veh = getPedOccupiedVehicle(player)
    local model = veh and SkinVeh_getVehicleModel(veh) or nil
    if not model or not SkinVeh_hasModel(model) then
        outputChatBox("#FF5555[SkinVeh] Sube a un vehiculo con skins (470,497,523,579,597,80024).", player, 255, 255, 255, true)
        return
    end
    local maxId = SkinVeh_getMaxSkin(model)
    outputChatBox("#66CCFF[SkinVeh] Skins modelo " .. model .. ":", player, 255, 255, 255, true)
    for i = 1, maxId do
        outputChatBox("  #" .. i .. " → " .. SkinVeh_skinLabel(model, i), player, 200, 200, 200, true)
    end
end, false, false)

-- Exports para otros resources
function setCustomSkin(vehicle, skinId)
    return createCustom(vehicle, skinId)
end

function getCustomSkin(vehicle)
    return getVehicleCustomSkin(vehicle)
end

function refreshVehicleSkin(vehicle)
    applyStoredSkin(vehicle)
    return true
end
