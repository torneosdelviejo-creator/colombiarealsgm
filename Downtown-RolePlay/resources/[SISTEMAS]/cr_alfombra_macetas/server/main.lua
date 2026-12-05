--[[ cr_alfombra_macetas — macetas attach a alfombra + persistencia MySQL ]]

local alfombraState = {}
local restoreTimer = nil
local restoreRetryCount = 0
local persistenceLocked = false
local suppressDbWrites = false

local function notifyPlayer(player, title, msg, notifyType)
    if not isElement(player) then
        return
    end
    title = title or "Alfombra"
    msg = tostring(msg or "")
    notifyType = tostring(notifyType or "info"):lower()

    if exports.crp_notify then
        if notifyType == "error" and exports.crp_notify.AddError then
            exports.crp_notify:AddError(player, title, msg)
            return
        end
        if notifyType == "warning" and exports.crp_notify.AddWarning then
            exports.crp_notify:AddWarning(player, title, msg)
            return
        end
        if notifyType == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(player, title, msg)
            return
        end
        if exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(player, title, msg)
            return
        end
    end
    outputChatBox(msg, player, 255, 220, 120)
end

AlfombraMacetas = AlfombraMacetas or {}
AlfombraMacetas.notifyPlayer = notifyPlayer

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
    removeElementData(obj, "cr_alfombra:slot")
    removeElementData(obj, "cr_alfombra:parent")
    setElementAlpha(obj, 0)
    setElementCollisionsEnabled(obj, false)
    if exports.crp_accesorios and exports.crp_accesorios.destroyPlantWeedObject then
        exports.crp_accesorios:destroyPlantWeedObject(obj)
    else
        destroyElement(obj)
    end
end

local function isAlfombraElement(element)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    if getElementData(element, "crp_target:profile") == Config.TargetProfile then
        return true
    end
    local token = getElementData(element, "crp_objetos:modelToken")
    if token and tostring(token):lower() == "alfombra" then
        return true
    end
    return getElementData(element, "cr_alfombra:registered") == true
end

local function getState(alfombra)
    local st = alfombraState[alfombra]
    if not st then
        st = { slots = {}, reserved = {} }
        alfombraState[alfombra] = st
    end
    if not st.reserved then
        st.reserved = {}
    end
    return st
end

local function isSlotReservedByOther(alfombra, st, slotIndex, player)
    slotIndex = tonumber(slotIndex)
    if not slotIndex or not st or not st.reserved then
        return false
    end
    local holder = st.reserved[slotIndex]
    return isElement(holder) and holder ~= player
end

local function isMacetaOfAlfombra(obj, alfombra)
    if not isElement(obj) or getElementType(obj) ~= "object" or not isElement(alfombra) then
        return false
    end
    if not getElementData(obj, "cr_alfombra:slot") then
        return false
    end
    if getElementData(obj, "cr_alfombra:parent") == alfombra then
        return true
    end
    return getElementAttachedTo(obj) == alfombra
end

local function notifyClientsSlotCleared(alfombra, slotIndex)
    triggerClientEvent(root, "cr_alfombra_macetas:slotCleared", resourceRoot, alfombra, slotIndex)
end

local function destroyAllMacetasInSlot(alfombra, st, slotIndex)
    slotIndex = tonumber(slotIndex)
    if not isElement(alfombra) or not slotIndex or not st then
        return
    end

    if isElement(st.slots[slotIndex]) then
        destroyPlantObject(st.slots[slotIndex])
    end
    st.slots[slotIndex] = nil

    local attached = getAttachedElements(alfombra)
    if type(attached) == "table" then
        for _, obj in ipairs(attached) do
            if isMacetaOfAlfombra(obj, alfombra) and tonumber(getElementData(obj, "cr_alfombra:slot")) == slotIndex then
                destroyPlantObject(obj)
            end
        end
    end

    for _, obj in ipairs(getElementsByType("object")) do
        if isMacetaOfAlfombra(obj, alfombra) and tonumber(getElementData(obj, "cr_alfombra:slot")) == slotIndex then
            destroyPlantObject(obj)
        end
    end

    notifyClientsSlotCleared(alfombra, slotIndex)
end

local function slotHasMaceta(alfombra, st, slotIndex)
    slotIndex = tonumber(slotIndex)
    if not isElement(alfombra) or not slotIndex or not st then
        return false
    end
    if isElement(st.slots[slotIndex]) then
        return true
    end
    local attached = getAttachedElements(alfombra)
    if type(attached) == "table" then
        for _, obj in ipairs(attached) do
            if isMacetaOfAlfombra(obj, alfombra) and tonumber(getElementData(obj, "cr_alfombra:slot")) == slotIndex then
                return true
            end
        end
    end
    return false
end

local function countPlacedSlots(alfombra, st)
    local n = 0
    local maxSlots = #(Config.MacetaOffsets or {})
    for i = 1, maxSlots do
        if slotHasMaceta(alfombra, st, i) then
            n = n + 1
        end
    end
    return n
end

local function syncAlfombraFlag(alfombra, st)
    local count = countPlacedSlots(alfombra, st)
    setElementData(alfombra, "cr_alfombra:potsPlaced", count > 0, true)
    setElementData(alfombra, "cr_alfombra:macetaCount", count, true)
end

local function reconcileAlfombraMacetas(alfombra)
    if not isElement(alfombra) then
        return
    end
    local st = getState(alfombra)
    local maxSlots = #(Config.MacetaOffsets or {})
    local bySlot = {}

    local attached = getAttachedElements(alfombra)
    if type(attached) == "table" then
        for _, obj in ipairs(attached) do
            if isMacetaOfAlfombra(obj, alfombra) then
                local slot = tonumber(getElementData(obj, "cr_alfombra:slot"))
                if slot and slot >= 1 and slot <= maxSlots then
                    bySlot[slot] = bySlot[slot] or {}
                    bySlot[slot][#bySlot[slot] + 1] = obj
                else
                    destroyPlantObject(obj)
                end
            end
        end
    end

    for slot = 1, maxSlots do
        local list = bySlot[slot]
        if list and #list > 0 then
            st.slots[slot] = list[1]
            for i = 2, #list do
                destroyPlantObject(list[i])
            end
        elseif isElement(st.slots[slot]) then
            if not isMacetaOfAlfombra(st.slots[slot], alfombra) then
                st.slots[slot] = nil
            end
        else
            st.slots[slot] = nil
        end
    end

    syncAlfombraFlag(alfombra, st)
end

local function canPlaceMoreMacetas(alfombra, player)
    local st = getState(alfombra)
    local maxSlots = #(Config.MacetaOffsets or {})
    for i = 1, maxSlots do
        if not slotHasMaceta(alfombra, st, i) and not isSlotReservedByOther(alfombra, st, i, player) then
            return true, i, maxSlots
        end
    end
    return false, nil, maxSlots
end

function getMacetaSlotWorldCenter(alfombra, slotIndex)
    slotIndex = tonumber(slotIndex)
    if not isElement(alfombra) or not slotIndex then
        return nil
    end
    local offsets = Config.MacetaOffsets or {}
    local off = offsets[slotIndex]
    if not off then
        return nil
    end
    local ox, oy, oz = AlfombraTransform.applyAttachOffset(off.x, off.y, off.z)
    return AlfombraTransform.localAttachToWorld(alfombra, ox, oy, oz)
end

function getMacetaSlotStandPosition(alfombra, slotIndex, player)
    local cx, cy, cz = getMacetaSlotWorldCenter(alfombra, slotIndex)
    if not cx then
        return nil
    end

    local standDist = tonumber(Config.ActionStandDistance) or 0.85

    -- Colocar el punto de pie del lado por donde viene el jugador (slots 2/4 quedaban
    -- al otro lado de la alfombra y el ped chocaba sin llegar nunca al destino).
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

    local ax, ay = getElementPosition(alfombra)
    local dx, dy = cx - ax, cy - ay
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.05 then
        local rz = math.rad(getElementRotation(alfombra))
        dx, dy = math.sin(rz), -math.cos(rz)
    else
        dx, dy = dx / len, dy / len
    end
    local sx = cx + dx * standDist
    local sy = cy + dy * standDist
    local rot = -math.deg(math.atan2(cx - sx, cy - sy))
    return sx, sy, cz, rot
end

function getNextMacetaSlotIndex(alfombra, player)
    local canPlace, slotIndex = canPlaceMoreMacetas(alfombra, player)
    if canPlace then
        return slotIndex
    end
    return nil
end

function getLastMacetaSlotIndex(alfombra, player)
    if not isElement(alfombra) then
        return nil
    end
    local st = getState(alfombra)
    local maxSlots = #(Config.MacetaOffsets or {})
    for i = maxSlots, 1, -1 do
        if slotHasMaceta(alfombra, st, i) and not isSlotReservedByOther(alfombra, st, i, player) then
            return i
        end
    end
    return nil
end

function AlfombraMacetas.reserveSlot(alfombra, slotIndex, player, optionId)
    if not isElement(alfombra) or not isElement(player) then
        return false, "invalid"
    end
    slotIndex = tonumber(slotIndex)
    if not slotIndex then
        return false, "bad_slot"
    end
    optionId = tostring(optionId or ""):lower()
    registerAlfombraElement(alfombra)
    reconcileAlfombraMacetas(alfombra)
    local st = getState(alfombra)
    if isSlotReservedByOther(alfombra, st, slotIndex, player) then
        return false, "reserved"
    end
    if optionId == "retirar_maceta" then
        if not slotHasMaceta(alfombra, st, slotIndex) then
            return false, "empty"
        end
    else
        if slotHasMaceta(alfombra, st, slotIndex) then
            return false, "occupied"
        end
    end
    st.reserved[slotIndex] = player
    return true
end

function AlfombraMacetas.releaseSlot(alfombra, slotIndex, player)
    if not isElement(alfombra) then
        return
    end
    slotIndex = tonumber(slotIndex)
    local st = alfombraState[alfombra]
    if not st or not st.reserved or not slotIndex then
        return
    end
    if st.reserved[slotIndex] == player then
        st.reserved[slotIndex] = nil
    end
end

function AlfombraMacetas.releaseAllSlotsForPlayer(player)
    if not isElement(player) then
        return
    end
    for alfombra, st in pairs(alfombraState) do
        if st.reserved then
            for slot, holder in pairs(st.reserved) do
                if holder == player then
                    st.reserved[slot] = nil
                end
            end
        end
    end
end

local function cleanupState(alfombra, destroyPots)
    local st = alfombraState[alfombra]
    if not st then
        return
    end
    if destroyPots then
        suppressDbWrites = true
        for i = 1, #(Config.MacetaOffsets or {}) do
            destroyAllMacetasInSlot(alfombra, st, i)
        end
        suppressDbWrites = false
    end
    alfombraState[alfombra] = nil
end

local function looksLikeAlfombra(element)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    if isAlfombraElement(element) then
        return true
    end
    local token = tostring(getElementData(element, "crp_objetos:modelToken") or ""):lower()
    if token == "alfombra" or token == tostring(Config.AlfombraVariant or "alfombra"):lower() then
        return true
    end
    local model = tonumber(getElementModel(element))
    return model == 51003
end

local function findObjectByObjetosUid(uid)
    uid = tostring(uid or "")
    if uid == "" then
        return nil
    end
    for _, obj in ipairs(getElementsByType("object")) do
        local objUid = getElementData(obj, "crp_objetos:uid")
        if objUid ~= nil and tostring(objUid) == uid then
            return obj
        end
    end
    return nil
end

local function findAlfombraByPosition(x, y, z, interior, dimension, maxDist)
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not x then
        return nil
    end
    interior = tonumber(interior) or 0
    dimension = tonumber(dimension) or 0
    maxDist = tonumber(maxDist) or tonumber(Config.RestorePosMatchDistance) or 1.75
    local best, bestDist = nil, maxDist
    for _, obj in ipairs(getElementsByType("object")) do
        if looksLikeAlfombra(obj)
            and (tonumber(getElementInterior(obj)) or 0) == interior
            and (tonumber(getElementDimension(obj)) or 0) == dimension then
            local ox, oy, oz = getElementPosition(obj)
            local d = getDistanceBetweenPoints3D(x, y, z, ox, oy, oz)
            if d < bestDist then
                best, bestDist = obj, d
            end
        end
    end
    return best
end

local function findAlfombraByKey(key, posHint)
    key = tostring(key or "")
    if key == "" then
        return nil
    end

    if key:sub(1, 4) == "uid:" then
        local uid = key:sub(5)
        local obj = findObjectByObjetosUid(uid)
        if isElement(obj) then
            return obj
        end
        if type(posHint) == "table" then
            return findAlfombraByPosition(posHint.x, posHint.y, posHint.z, posHint.interior, posHint.dimension)
        end
        return nil
    end

    if key:sub(1, 4) == "pos:" then
        local interior, dimension, x, y, z = key:match("^pos:(%d+):(%d+):([%-%.%d]+):([%-%.%d]+):([%-%.%d]+)$")
        return findAlfombraByPosition(x, y, z, interior, dimension)
    end

    if type(posHint) == "table" then
        return findAlfombraByPosition(posHint.x, posHint.y, posHint.z, posHint.interior, posHint.dimension)
    end

    return nil
end

function registerAlfombraElement(element)
    if not isElement(element) then
        return false
    end
    local key = AlfombraStorage.getAlfombraKey(element)
    setElementData(element, "cr_alfombra:registered", true, true)
    setElementData(element, "cr_alfombra:key", key, false)
    setElementData(element, "crp_target:profile", Config.TargetProfile, true)
    syncAlfombraFlag(element, getState(element))
    return true
end

local function spawnMacetaAttached(alfombra, slotIndex)
    local offsets = Config.MacetaOffsets or {}
    local off = offsets[slotIndex]
    if not off then
        return false
    end

    local ax, ay, az = getElementPosition(alfombra)
    local arx, ary, arz = getElementRotation(alfombra)
    local interior = getElementInterior(alfombra)
    local dimension = getElementDimension(alfombra)

    local pot = createPlantObject(Config.MacetaVariant, ax, ay, az, arx, ary, arz, interior, dimension)
    if not isElement(pot) then
        return false
    end

    local ox, oy, oz = AlfombraTransform.applyAttachOffset(off.x, off.y, off.z)
    local orx, ory, orz = 0, 0, 0
    local rotOff = Config.MacetaRotOffsets
    if type(rotOff) == "table" and rotOff[slotIndex] then
        orx = tonumber(rotOff[slotIndex].rx) or 0
        ory = tonumber(rotOff[slotIndex].ry) or 0
        orz = tonumber(rotOff[slotIndex].rz) or 0
    end

    if not attachElements(pot, alfombra, ox, oy, oz, orx, ory, orz) then
        destroyPlantObject(pot)
        return false
    end

    setElementData(pot, "cr_alfombra:parent", alfombra)
    setElementData(pot, "cr_alfombra:slot", slotIndex, false)
    setElementAlpha(pot, 0)
    if MacetaPlant and MacetaPlant.registerMacetaElement then
        MacetaPlant.registerMacetaElement(pot)
    end
    return pot
end

local function groupedSlots(entry)
    if type(entry) ~= "table" then
        return {}
    end
    if type(entry.slots) == "table" then
        return entry.slots
    end
    return entry
end

local function restoreMacetasForAlfombra(alfombra, slotMap)
    if not isElement(alfombra) or type(slotMap) ~= "table" then
        return
    end
    registerAlfombraElement(alfombra)
    reconcileAlfombraMacetas(alfombra)
    local st = getState(alfombra)
    for slot, _ in pairs(groupedSlots(slotMap)) do
        slot = tonumber(slot)
        if slot and not slotHasMaceta(alfombra, st, slot) then
            destroyAllMacetasInSlot(alfombra, st, slot)
            local pot = spawnMacetaAttached(alfombra, slot)
            if isElement(pot) then
                st.slots[slot] = pot
            end
        end
    end
    syncAlfombraFlag(alfombra, st)
    if MacetaPlant and MacetaPlant.scheduleRestoreFromDatabase then
        MacetaPlant.scheduleRestoreFromDatabase()
    end
end

local function restoreAllMacetasFromDatabase()
    if not AlfombraStorage.ensureDatabase() then
        return 0, 0
    end
    local grouped = AlfombraStorage.loadAllGrouped()
    local restored, missing = 0, 0
    local missingKeys = {}
    for key, entry in pairs(grouped) do
        local posHint = type(entry) == "table" and entry.pos or nil
        local alfombra = findAlfombraByKey(key, posHint)
        if isElement(alfombra) then
            local liveKey = AlfombraStorage.getAlfombraKey(alfombra)
            if liveKey and liveKey ~= key and AlfombraStorage.relinkKey then
                AlfombraStorage.relinkKey(key, liveKey)
                setElementData(alfombra, "cr_alfombra:key", liveKey, false)
            end
            restoreMacetasForAlfombra(alfombra, entry)
            restored = restored + 1
        else
            missing = missing + 1
            missingKeys[#missingKeys + 1] = key
        end
    end
    local total = restored + missing
    outputDebugString(
        "[cr_alfombra_macetas] Macetas restauradas en " .. restored .. "/" .. total .. " alfombras (" .. missing .. " pendientes de objeto en mapa).",
        3
    )
    if missing > 0 and missing <= 8 then
        outputDebugString("[cr_alfombra_macetas] Claves pendientes: " .. table.concat(missingKeys, ", "), 2)
    end
    if MacetaPlant and MacetaPlant.scheduleRestoreFromDatabase then
        MacetaPlant.scheduleRestoreFromDatabase()
    end
    return missing, total
end

local function scheduleRestoreFromDatabase(customDelay)
    if isTimer(restoreTimer) then
        killTimer(restoreTimer)
        restoreTimer = nil
    end

    local delay = tonumber(customDelay)
    if not delay then
        delay = math.max(500, tonumber(Config.RestoreDelayMs) or 2500)
    end

    restoreTimer = setTimer(function()
        restoreTimer = nil
        local missing, total = restoreAllMacetasFromDatabase()
        local maxRetries = tonumber(Config.RestoreMaxRetries) or 12
        local retryDelay = math.max(1000, tonumber(Config.RestoreRetryIntervalMs) or 2000)

        if total > 0 and missing > 0 and restoreRetryCount < maxRetries then
            restoreRetryCount = restoreRetryCount + 1
            outputDebugString(
                "[cr_alfombra_macetas] Reintento restauración macetas "
                    .. tostring(restoreRetryCount) .. "/" .. tostring(maxRetries)
                    .. " (" .. tostring(missing) .. " alfombras aún no cargadas).",
                3
            )
            scheduleRestoreFromDatabase(retryDelay)
            return
        end

        restoreRetryCount = 0
    end, delay, 1)
end

local function placeMacetaInSlot(alfombra, slotIndex)
    if not isElement(alfombra) then
        return false, "invalid_element"
    end
    slotIndex = tonumber(slotIndex)
    if not slotIndex then
        return false, "bad_slot"
    end
    registerAlfombraElement(alfombra)
    reconcileAlfombraMacetas(alfombra)

    local st = getState(alfombra)
    if slotHasMaceta(alfombra, st, slotIndex) then
        return false, "slot_occupied"
    end

    destroyAllMacetasInSlot(alfombra, st, slotIndex)
    local pot = spawnMacetaAttached(alfombra, slotIndex)
    if not isElement(pot) then
        return false, "spawn_failed"
    end
    st.slots[slotIndex] = pot
    AlfombraStorage.saveSlot(alfombra, slotIndex)
    syncAlfombraFlag(alfombra, st)
    return true, "ok", slotIndex, countPlacedSlots(alfombra, st)
end

local function removeMacetaFromSlot(alfombra, slotIndex)
    if not isElement(alfombra) then
        return false, "invalid_element"
    end
    slotIndex = tonumber(slotIndex)
    if not slotIndex then
        return false, "bad_slot"
    end
    registerAlfombraElement(alfombra)
    reconcileAlfombraMacetas(alfombra)

    local st = getState(alfombra)
    if not slotHasMaceta(alfombra, st, slotIndex) then
        return false, "none_placed"
    end

    AlfombraStorage.removeSlot(alfombra, slotIndex)
    destroyAllMacetasInSlot(alfombra, st, slotIndex)
    syncAlfombraFlag(alfombra, st)
    return true, "ok", slotIndex, countPlacedSlots(alfombra, st)
end

function placeNextMacetaOnAlfombra(alfombra)
    local canPlace, slotIndex = canPlaceMoreMacetas(alfombra, nil)
    if not canPlace then
        return false, "all_placed"
    end
    return placeMacetaInSlot(alfombra, slotIndex)
end

function removeLastMacetaFromAlfombra(alfombra)
    local slotIndex = getLastMacetaSlotIndex(alfombra, nil)
    if not slotIndex then
        return false, "none_placed"
    end
    return removeMacetaFromSlot(alfombra, slotIndex)
end

function placeMacetasOnAlfombra(alfombra)
    return placeNextMacetaOnAlfombra(alfombra)
end

function removeMacetasFromAlfombra(alfombra)
    return removeLastMacetaFromAlfombra(alfombra)
end

function hasMacetasOnAlfombra(alfombra)
    if not isElement(alfombra) then
        return false
    end
    local st = getState(alfombra)
    return countPlacedSlots(alfombra, st) > 0
end

function createAlfombraAt(x, y, z, rz, interior, dimension, placePots)
    rz = tonumber(rz) or 0
    local alfombra = createPlantObject(Config.AlfombraVariant, x, y, z, 0, 0, rz, interior, dimension)
    if not isElement(alfombra) then
        return false, "create_failed"
    end
    registerAlfombraElement(alfombra)
    if placePots then
        local st = getState(alfombra)
        for i = 1, #(Config.MacetaOffsets or {}) do
            local pot = spawnMacetaAttached(alfombra, i)
            if isElement(pot) then
                st.slots[i] = pot
                AlfombraStorage.saveSlot(alfombra, i)
            end
        end
        syncAlfombraFlag(alfombra, st)
    end
    return alfombra
end

function AlfombraMacetas.validateMacetaAction(player, optionId, element)
    optionId = tostring(optionId or ""):lower()
    if not isElement(player) or not isElement(element) then
        return false, "invalid"
    end

    if AlfombraPermissions and AlfombraPermissions.isMacetaManageAction(optionId) then
        if not AlfombraPermissions.canManageMacetas(player) then
            return AlfombraPermissions.denyManageMacetas(player)
        end
    end

    if optionId == "colocar_maceta" then
        local maxSlots = #(Config.MacetaOffsets or {})
        local slotIndex = getNextMacetaSlotIndex(element, player)
        if not slotIndex then
            notifyPlayer(
                player,
                "Alfombra",
                ("Esta alfombra ya está llena (%d/%d macetas) o alguien está colocando una maceta."):format(maxSlots, maxSlots),
                "warning"
            )
            return false, "all_placed"
        end

        if not AlfombraInventory.isReady() then
            notifyPlayer(player, "Alfombra", "El inventario no está disponible.", "error")
            return false, "no_inventory"
        end

        local macetaName = AlfombraInventory.getMacetaName()
        if AlfombraInventory.countMaceta(player) < 1 then
            notifyPlayer(
                player,
                "Alfombra",
                "No tienes más " .. macetaName:lower() .. "s en el inventario.",
                "warning"
            )
            return false, "no_item"
        end

        return true, "ok", slotIndex, Config.ActionPlaceLabel or "Colocando maceta..."
    end

    if optionId == "retirar_maceta" then
        local slotIndex = getLastMacetaSlotIndex(element, player)
        if not slotIndex then
            notifyPlayer(player, "Alfombra", "No hay macetas que retirar en esta alfombra.", "warning")
            return false, "none_placed"
        end
        return true, "ok", slotIndex, Config.ActionRemoveLabel or "Retirando maceta..."
    end

    return false, "unknown_action"
end

function AlfombraMacetas.executeMacetaAction(player, optionId, element, slotIndex)
    optionId = tostring(optionId or ""):lower()
    slotIndex = tonumber(slotIndex)
    if not isElement(player) or not isElement(element) then
        return false, "invalid"
    end

    if AlfombraPermissions and AlfombraPermissions.isMacetaManageAction(optionId) then
        if not AlfombraPermissions.canManageMacetas(player) then
            return AlfombraPermissions.denyManageMacetas(player)
        end
    end

    registerAlfombraElement(element)

    if optionId == "colocar_maceta" then
        local maxSlots = #(Config.MacetaOffsets or {})
        if not slotIndex then
            slotIndex = getNextMacetaSlotIndex(element, player)
        end
        if not slotIndex then
            notifyPlayer(
                player,
                "Alfombra",
                ("Esta alfombra ya está llena (%d/%d macetas)."):format(maxSlots, maxSlots),
                "warning"
            )
            return false, "all_placed"
        end

        if not AlfombraInventory.isReady() then
            notifyPlayer(player, "Alfombra", "El inventario no está disponible.", "error")
            return false, "no_inventory"
        end

        local macetaName = AlfombraInventory.getMacetaName()
        if AlfombraInventory.countMaceta(player) < 1 then
            notifyPlayer(
                player,
                "Alfombra",
                "No tienes más " .. macetaName:lower() .. "s en el inventario.",
                "warning"
            )
            return false, "no_item"
        end

        if not AlfombraInventory.takeOneMaceta(player) then
            notifyPlayer(
                player,
                "Alfombra",
                "No se pudo usar la " .. macetaName:lower() .. " del inventario.",
                "error"
            )
            return false, "take_failed"
        end

        local ok, reason, slot, total = placeMacetaInSlot(element, slotIndex)
        AlfombraMacetas.releaseSlot(element, slotIndex, player)
        if ok then
            notifyPlayer(
                player,
                "Alfombra",
                ("Maceta %d/%d colocada."):format(total or slot, maxSlots),
                "success"
            )
            return true
        end

        AlfombraInventory.giveMaceta(player)
        if reason == "all_placed" then
            notifyPlayer(
                player,
                "Alfombra",
                ("Esta alfombra ya está llena (%d/%d macetas)."):format(maxSlots, maxSlots),
                "warning"
            )
        else
            notifyPlayer(player, "Alfombra", "No se pudo colocar la maceta.", "error")
        end
        return false, reason
    end

    if optionId == "retirar_maceta" then
        local maxSlots = #(Config.MacetaOffsets or {})
        if not slotIndex then
            slotIndex = getLastMacetaSlotIndex(element, player)
        end
        if not slotIndex then
            AlfombraMacetas.releaseAllSlotsForPlayer(player)
            notifyPlayer(player, "Alfombra", "No hay macetas que retirar en esta alfombra.", "warning")
            return false, "none_placed"
        end
        local ok, reason, slot, total = removeMacetaFromSlot(element, slotIndex)
        AlfombraMacetas.releaseSlot(element, slotIndex, player)
        if ok then
            if Config.ReturnMacetaItemOnRemove ~= false then
                if not AlfombraInventory.giveMaceta(player) then
                    notifyPlayer(
                        player,
                        "Alfombra",
                        "Maceta retirada, pero no cupo en tu inventario.",
                        "warning"
                    )
                else
                    notifyPlayer(
                        player,
                        "Alfombra",
                        ("Maceta retirada (%d/%d)."):format(total or 0, maxSlots),
                        "success"
                    )
                end
            else
                notifyPlayer(
                    player,
                    "Alfombra",
                    ("Maceta retirada (%d/%d)."):format(total or 0, maxSlots),
                    "success"
                )
            end
            return true
        end
        notifyPlayer(player, "Alfombra", "No hay macetas que retirar en esta alfombra.", "warning")
        return false, reason
    end

    return false, "unknown_action"
end

function handleTargetAction(player, profileId, optionId, element)
    profileId = tostring(profileId or ""):lower()
    optionId = tostring(optionId or ""):lower()

    if profileId == Config.TargetProfile then
        return AlfombraInteraction.requestAction(player, optionId, element)
    end

    if MacetaPlant and MacetaPlant.handleTargetAction then
        return MacetaPlant.handleTargetAction(player, profileId, optionId, element)
    end

    return false, "wrong_profile"
end

addEventHandler("onElementDestroy", root, function()
    if persistenceLocked or suppressDbWrites then
        return
    end
    if getElementType(source) ~= "object" then
        return
    end

    if alfombraState[source] then
        -- No borrar SQL: al reiniciar/recargar crp_objetos el elemento se destruye
        -- y las macetas deben volver a spawnearse desde la tabla.
        cleanupState(source, true)
        return
    end

    local parent = getElementData(source, "cr_alfombra:parent")
    if isElement(parent) and alfombraState[parent] then
        local st = alfombraState[parent]
        local slot = tonumber(getElementData(source, "cr_alfombra:slot"))
        if slot then
            st.slots[slot] = nil
        else
            for i = 1, Config.MaxMacetas or 8 do
                if st.slots[i] == source then
                    st.slots[i] = nil
                    break
                end
            end
        end
        syncAlfombraFlag(parent, st)
    end
end)

addEvent("crp_objetos:objectSpawned")
addEvent("crp_objetos:savedObjectsSpawned")
addEvent("crp_accesorios:modelsReady", false)

addEventHandler("onResourceStart", resourceRoot, function()
    persistenceLocked = false
    AlfombraStorage.ensureDatabase()
    scheduleRestoreFromDatabase()
end)

addEventHandler("onResourceStart", root, function(startedRes)
    local name = getResourceName(startedRes)
    if name == "crp_objetos" or name == "crp_accesorios" then
        persistenceLocked = false
        scheduleRestoreFromDatabase()
    end
end)

addEventHandler("onResourceStop", root, function(stoppedRes)
    local name = getResourceName(stoppedRes)
    if name == "crp_objetos" then
        persistenceLocked = true
    end
end)

addEventHandler("crp_accesorios:modelsReady", root, function()
    scheduleRestoreFromDatabase()
end)

addEventHandler("crp_objetos:savedObjectsSpawned", root, function()
    restoreRetryCount = 0
    scheduleRestoreFromDatabase(400)
end)

addEventHandler("crp_objetos:objectSpawned", root, function(uid, token)
    local element = source
    if not isElement(element) then
        return
    end
    token = tostring(token or getElementData(element, "crp_objetos:modelToken") or ""):lower()
    if token ~= "alfombra" and not looksLikeAlfombra(element) then
        return
    end
    registerAlfombraElement(element)
    local grouped = AlfombraStorage.loadAllGrouped()
    local key = "uid:" .. tostring(uid or getElementData(element, "crp_objetos:uid") or "")
    local entry = grouped[key]
    if not entry then
        local x, y, z = getElementPosition(element)
        local interior = getElementInterior(element)
        local dimension = getElementDimension(element)
        for storedKey, stored in pairs(grouped) do
            local pos = stored.pos
            if pos then
                if (tonumber(pos.interior) or 0) == interior
                    and (tonumber(pos.dimension) or 0) == dimension then
                    local d = getDistanceBetweenPoints3D(pos.x, pos.y, pos.z, x, y, z)
                    if d <= (tonumber(Config.RestorePosMatchDistance) or 1.75) then
                        entry = stored
                        if AlfombraStorage.relinkKey then
                            AlfombraStorage.relinkKey(storedKey, key)
                        end
                        break
                    end
                end
            end
        end
    end
    if entry then
        restoreMacetasForAlfombra(element, entry)
    end
end)

addEventHandler("onShutdown", root, function()
    persistenceLocked = true
end)

addEventHandler("onResourceStop", resourceRoot, function()
    persistenceLocked = true
    if isTimer(restoreTimer) then
        killTimer(restoreTimer)
        restoreTimer = nil
    end
    alfombraState = {}
end)
