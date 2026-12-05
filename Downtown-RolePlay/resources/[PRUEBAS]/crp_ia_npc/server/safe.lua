--[[ crp_ia_npc — cajas fuertes por NPC ]]

local safes = {}       -- [npcId] = state
local doorToSafe = {}  -- [door] = state
local moneyToSafe = {} -- [moneyObj] = { safe = state, index = i }
local busyPlayer = {}  -- [player] = true

local function notify(player, kind, title, msg)
    if not isElement(player) then
        return
    end
    if exports.crp_notify and exports.crp_notify.AddDefault then
        exports.crp_notify:AddDefault(player, kind or "info", title or "Caja fuerte", msg)
    else
        outputChatBox("[" .. tostring(title or "Caja") .. "] " .. tostring(msg), player, 255, 220, 100)
    end
end

local function cfgSafe()
    return Config.SafeTarget or {}
end

local function facingRotation(fromX, fromY, toX, toY)
    local dx, dy = toX - fromX, toY - fromY
    if dx == 0 and dy == 0 then
        return 0
    end
    return -math.deg(math.atan2(dx, dy))
end

local function makeObject(def, interior, dimension)
    local obj = createObject(
        def.model,
        def.x, def.y, def.z,
        def.rx or 0, def.ry or 0, def.rz or 0
    )
    if not isElement(obj) then
        return nil
    end
    setElementInterior(obj, interior or 0)
    setElementDimension(obj, dimension or 0)
    if def.scale and setObjectScale then
        setObjectScale(obj, def.scale)
    end
    setElementFrozen(obj, true)
    return obj
end

local function setMoneyVisible(state, visible)
    for i, money in ipairs(state.moneyObjs or {}) do
        if isElement(money) then
            local taken = state.moneyTaken[i] == true
            local show = visible and not taken
            setElementAlpha(money, show and 255 or 0)
            setElementCollisionsEnabled(money, show)
            if show then
                setElementData(money, "crp_target:profile", cfgSafe().moneyProfile or "crp_ia_npc_safe_money", true)
            else
                removeElementData(money, "crp_target:profile")
            end
        end
    end
    if isElement(state.door) then
        setElementData(state.door, "crp_ia_npc:safeOpen", visible == true, true)
    end
end

local function setDoorPose(state, open)
    local door = state.door
    if not isElement(door) then
        return
    end
    local pose = open and state.cfg.doorOpen or state.cfg.doorClosed
    setElementPosition(door, pose.x, pose.y, pose.z)
    setElementRotation(door, pose.rx or 0, pose.ry or 0, pose.rz or 0)
end

local function animateDoor(state, open, durationMs, onDone)
    local door = state.door
    if not isElement(door) then
        if onDone then onDone() end
        return
    end

    local from = open and state.cfg.doorClosed or state.cfg.doorOpen
    local to = open and state.cfg.doorOpen or state.cfg.doorClosed
    local ms = math.max(200, tonumber(durationMs) or 1400)
    local steps = math.max(1, math.floor(ms / 50))

    setElementPosition(door, from.x, from.y, from.z)
    setElementRotation(door, from.rx or 0, from.ry or 0, from.rz or 0)

    local step = 0
    setTimer(function()
        if not isElement(door) then
            return
        end
        step = step + 1
        local t = math.min(1, step / steps)
        local e = 1 - (1 - t) * (1 - t)
        local x = from.x + (to.x - from.x) * e
        local y = from.y + (to.y - from.y) * e
        local z = from.z + (to.z - from.z) * e
        local rz = (from.rz or 0) + ((to.rz or 0) - (from.rz or 0)) * e
        setElementPosition(door, x, y, z)
        setElementRotation(door, to.rx or 0, to.ry or 0, rz)
        if step >= steps then
            setDoorPose(state, open)
            if onDone then onDone() end
        end
    end, 50, steps)
end

local function faceSafe(player, state)
    if not isElement(player) or not state then
        return
    end
    local tx, ty = state.cfg.body.x, state.cfg.body.y
    local px, py = getElementPosition(player)
    setElementRotation(player, 0, 0, facingRotation(px, py, tx, ty))
end

local function hasMatchingKey(player, keyValue)
    local itemId = tonumber((Config.Reaction and Config.Reaction.collab and Config.Reaction.collab.itemId) or 157)
    if not exports.items or not exports.items.has then
        return false
    end
    -- Probar number y string (items a veces guarda como string)
    local ok, slot = exports.items:has(player, itemId, keyValue)
    if ok then
        return true, slot, itemId
    end
    ok, slot = exports.items:has(player, itemId, tostring(keyValue))
    if ok then
        return true, slot, itemId
    end
    ok, slot = exports.items:has(player, itemId, tonumber(keyValue))
    if ok then
        return true, slot, itemId
    end
    return false
end

local function consumeKey(player, keyValue)
    local ok, slot = hasMatchingKey(player, keyValue)
    if not ok then
        return false
    end
    if exports.items.take then
        return exports.items:take(player, slot) and true or false
    end
    return false
end

local function cooldownLeft(state)
    local left = (state.cooldownUntil or 0) - getTickCount()
    return left > 0 and left or 0
end

local function closeAndLock(state)
    state.open = false
    state.busy = false
    animateDoor(state, false, cfgSafe().doorAnimMs or 1400, function()
        setDoorPose(state, false)
    end)
    -- regenerar fajos (quedan ocultos hasta próxima apertura)
    for i = 1, #(state.moneyObjs or {}) do
        state.moneyTaken[i] = false
    end
    setMoneyVisible(state, false)
    state.cooldownUntil = getTickCount() + (tonumber(cfgSafe().cooldownMs) or 1800000)
end

local function allMoneyTaken(state)
    for i = 1, #(state.moneyObjs or {}) do
        if state.moneyTaken[i] ~= true then
            return false
        end
    end
    return #(state.moneyObjs or {}) > 0
end

local function destroySafe(npcId)
    local state = safes[npcId]
    if not state then
        return
    end
    if isElement(state.body) then destroyElement(state.body) end
    if isElement(state.door) then
        doorToSafe[state.door] = nil
        destroyElement(state.door)
    end
    for _, m in ipairs(state.moneyObjs or {}) do
        if isElement(m) then
            moneyToSafe[m] = nil
            destroyElement(m)
        end
    end
    safes[npcId] = nil
end

local function spawnSafe(npcCfg)
    local safeCfg = npcCfg and npcCfg.safe
    if type(safeCfg) ~= "table" or not safeCfg.body or not safeCfg.doorClosed or not safeCfg.doorOpen then
        return false
    end

    local id = npcCfg.id
    destroySafe(id)

    local interior = tonumber(safeCfg.interior) or tonumber(npcCfg.interior) or 0
    local dimension = tonumber(safeCfg.dimension) or tonumber(npcCfg.dimension) or 0

    local body = makeObject(safeCfg.body, interior, dimension)
    local door = makeObject(safeCfg.doorClosed, interior, dimension)
    if not isElement(body) or not isElement(door) then
        if isElement(body) then destroyElement(body) end
        if isElement(door) then destroyElement(door) end
        outputDebugString("[crp_ia_npc] No se pudo crear caja de " .. tostring(id), 1)
        return false
    end

    local state = {
        id = id,
        cfg = safeCfg,
        keyValue = tonumber(safeCfg.keyValue) or safeCfg.keyValue,
        body = body,
        door = door,
        moneyObjs = {},
        moneyTaken = {},
        open = false,
        busy = false,
        cooldownUntil = 0,
    }

    setElementData(door, "crp_ia_npc:safe", id, true)
    setElementData(door, "crp_ia_npc:safeDoor", true, true)
    setElementData(door, "crp_target:profile", cfgSafe().doorProfile or "crp_ia_npc_safe_door", true)

    for i, mdef in ipairs(safeCfg.money or {}) do
        local m = makeObject(mdef, interior, dimension)
        if isElement(m) then
            state.moneyObjs[i] = m
            state.moneyTaken[i] = false
            setElementData(m, "crp_ia_npc:safe", id, true)
            setElementData(m, "crp_ia_npc:safeMoney", i, true)
            moneyToSafe[m] = { safe = state, index = i }
            setElementAlpha(m, 0)
            setElementCollisionsEnabled(m, false)
        end
    end

    safes[id] = state
    doorToSafe[door] = state
    setDoorPose(state, false)
    setMoneyVisible(state, false)
    return true
end

function SafeSystem_spawnAll()
    for id in pairs(safes) do
        destroySafe(id)
    end
    for _, npcCfg in ipairs(Config.NPCs or {}) do
        if npcCfg.safe then
            spawnSafe(npcCfg)
        end
    end
end

function SafeSystem_destroyAll()
    for id in pairs(safes) do
        destroySafe(id)
    end
end

function SafeSystem_getKeyValue(npcId)
    local state = safes[npcId]
    if state then
        return state.keyValue
    end
    for _, npcCfg in ipairs(Config.NPCs or {}) do
        if npcCfg.id == npcId and npcCfg.safe then
            return npcCfg.safe.keyValue
        end
    end
    return nil
end

function SafeSystem_getKeyName(npcId)
    for _, npcCfg in ipairs(Config.NPCs or {}) do
        if npcCfg.id == npcId and npcCfg.safe then
            return npcCfg.safe.keyName or "Llave Universal"
        end
    end
    return "Llave Universal"
end

------------------------------------------------------------
-- Acciones
------------------------------------------------------------

local function tryOpen(player, door)
    local state = doorToSafe[door]
    if not state or not isElement(player) then
        return
    end
    if busyPlayer[player] or state.busy then
        return
    end
    if state.open then
        notify(player, "info", "Caja fuerte", "La caja ya está abierta.")
        return
    end

    local left = cooldownLeft(state)
    if left > 0 then
        local min = math.max(1, math.ceil(left / 60000))
        notify(player, "error", "Caja fuerte", "Esta caja fue forzada hace poco. Espera ~" .. min .. " min.")
        return
    end

    if getElementInterior(player) ~= getElementInterior(door)
        or getElementDimension(player) ~= getElementDimension(door) then
        return
    end

    local px, py, pz = getElementPosition(player)
    local dx, dy, dz = getElementPosition(door)
    if getDistanceBetweenPoints3D(px, py, pz, dx, dy, dz) > ((cfgSafe().maxDistance or 3.2) + 1.5) then
        notify(player, "error", "Caja fuerte", "Acércate más a la caja.")
        return
    end

    if not hasMatchingKey(player, state.keyValue) then
        notify(player, "error", "Caja fuerte", "Necesitas la llave universal de este negocio.")
        return
    end

    if not consumeKey(player, state.keyValue) then
        notify(player, "error", "Caja fuerte", "No se pudo usar la llave.")
        return
    end

    busyPlayer[player] = true
    state.busy = true
    faceSafe(player, state)
    triggerClientEvent(player, "crp_ia_npc:safeAnim", resourceRoot, "open", cfgSafe().openMs or 1800)

    local openMs = tonumber(cfgSafe().openMs) or 1800
    setTimer(function()
        if not isElement(player) then
            busyPlayer[player] = nil
            state.busy = false
            return
        end

        animateDoor(state, true, cfgSafe().doorAnimMs or 1400, function()
            state.open = true
            state.busy = false
            busyPlayer[player] = nil
            setMoneyVisible(state, true)
            notify(player, "success", "Caja fuerte", "Abriste la caja. Toma los fajos de dinero.")
        end)
    end, openMs, 1)
end

local function tryTakeMoney(player, moneyObj)
    local info = moneyToSafe[moneyObj]
    if not info or not isElement(player) then
        return
    end
    local state = info.safe
    local idx = info.index
    if not state or busyPlayer[player] or state.busy then
        return
    end
    if not state.open then
        notify(player, "error", "Caja fuerte", "La caja está cerrada. Ábrela primero.")
        return
    end
    if state.moneyTaken[idx] then
        notify(player, "info", "Caja fuerte", "Ese fajo ya fue tomado.")
        return
    end

    if getElementInterior(player) ~= getElementInterior(moneyObj)
        or getElementDimension(player) ~= getElementDimension(moneyObj) then
        return
    end

    local px, py, pz = getElementPosition(player)
    local mx, my, mz = getElementPosition(state.door or moneyObj)
    if getDistanceBetweenPoints3D(px, py, pz, mx, my, mz) > ((cfgSafe().maxDistance or 3.2) + 2.0) then
        notify(player, "error", "Caja fuerte", "Acércate más a la caja.")
        return
    end

    busyPlayer[player] = true
    state.busy = true
    faceSafe(player, state)
    local takeMs = tonumber(cfgSafe().takeMs) or 2800
    triggerClientEvent(player, "crp_ia_npc:safeAnim", resourceRoot, "take", takeMs)

    setTimer(function()
        busyPlayer[player] = nil
        state.busy = false
        if not isElement(player) then
            return
        end
        if not state.open or state.moneyTaken[idx] then
            return
        end

        local amount = tonumber(cfgSafe().perStackAmount) or 10000000
        local itemId = tonumber(cfgSafe().dirtyItemId) or 36
        local ok = false
        if exports.items and exports.items.give then
            ok = exports.items:give(player, itemId, amount) and true or false
        end

        if not ok then
            notify(player, "error", "Caja fuerte", "No te cabe el dinero en el inventario.")
            return
        end

        state.moneyTaken[idx] = true
        local moneyObj2 = state.moneyObjs[idx]
        if isElement(moneyObj2) then
            setElementAlpha(moneyObj2, 0)
            setElementCollisionsEnabled(moneyObj2, false)
            removeElementData(moneyObj2, "crp_target:profile")
        end

        notify(player, "success", "Caja fuerte", "Tomaste un fajo de $" .. tostring(amount) .. " en dinero sucio.")

        local left = 0
        for i = 1, #(state.moneyObjs or {}) do
            if state.moneyTaken[i] ~= true then
                left = left + 1
            end
        end
        if left > 0 then
            notify(player, "info", "Caja fuerte", "Quedan " .. left .. " fajo(s). Vuelve a usar Tomar fajo.")
        else
            notify(player, "info", "Caja fuerte", "Vaciaste la caja. Se cierra y queda bloqueada 30 min.")
            closeAndLock(state)
        end
    end, takeMs, 1)
end

--- Tomar el siguiente fajo disponible (desde la puerta, más fácil de apuntar)
local function tryTakeNextMoney(player, door)
    local state = doorToSafe[door]
    if not state or not isElement(player) then
        return
    end
    if not state.open then
        notify(player, "error", "Caja fuerte", "La caja está cerrada. Usa Abrir caja con la llave.")
        return
    end
    for i, money in ipairs(state.moneyObjs or {}) do
        if state.moneyTaken[i] ~= true and isElement(money) then
            tryTakeMoney(player, money)
            return
        end
    end
    notify(player, "info", "Caja fuerte", "Ya no queda dinero en la caja.")
end

addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    local player = client
    if not isElement(player) then
        return
    end
    profileId = tostring(profileId or "")
    optionId = tostring(optionId or "")

    local doorProfile = cfgSafe().doorProfile or "crp_ia_npc_safe_door"
    local moneyProfile = cfgSafe().moneyProfile or "crp_ia_npc_safe_money"

    if profileId == doorProfile and optionId == "abrir_caja" then
        tryOpen(player, element)
        return
    end
    if profileId == doorProfile and optionId == "tomar_fajo" then
        tryTakeNextMoney(player, element)
        return
    end
    if profileId == moneyProfile and optionId == "tomar_fajo" then
        tryTakeMoney(player, element)
        return
    end
end)

addEventHandler("onPlayerQuit", root, function()
    busyPlayer[source] = nil
end)

addEventHandler("crp_ia_npc:licenseOk", resourceRoot, function()
    setTimer(SafeSystem_spawnAll, 600, 1)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    SafeSystem_destroyAll()
end)
