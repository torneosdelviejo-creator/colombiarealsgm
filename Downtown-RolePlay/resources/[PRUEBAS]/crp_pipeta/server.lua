local DATA_KEY = "crp_pipeta:active"
local OBJ_KEY = "crp_pipeta:obj"
local WORLD_KEY = "crp_pipeta:world"
local OWNER_KEY = "crp_pipeta:owner"
local ARMED_KEY = "crp_pipeta:armed"
local FUSE_KEY = "crp_pipeta:fuseEnds"
local DEFUSING_KEY = "crp_pipeta:defusing"
local ITEM_ID = tonumber((PIPETA_CFG and PIPETA_CFG.ItemId) or 198)

local objsByPlayer = {}
local bombByObj = {}
local pendingPlaceSlot = {} -- [player] = inventory slot al colocar

local function bombCfg()
    return (PIPETA_CFG and PIPETA_CFG.Bomb) or {}
end

local function notify(player, msg, nType)
    nType = tostring(nType or "info"):lower()
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify and exports.crp_notify.AddDefault then
        exports.crp_notify:AddDefault(player, nType, "Pipeta", msg)
        return
    end
    outputChatBox("[Pipeta] " .. msg, player, 200, 220, 255)
end

local function itemsReady()
    local r = getResourceFromName("items")
    return r and getResourceState(r) == "running" and exports.items
end

local function takeItemSlot(player, slot)
    if not itemsReady() or not isElement(player) then
        return false
    end
    slot = tonumber(slot)
    if not slot then
        return false
    end
    local ok = false
    pcall(function()
        ok = exports.items:take(player, slot) and true or false
    end)
    return ok
end

local function playerHasPipetaItem(player)
    if not itemsReady() then
        return false
    end
    local has, slot = exports.items:has(player, ITEM_ID)
    return has == true, slot
end

local function readAttachCfg()
    local cfg = (PIPETA_CFG and PIPETA_CFG.Attach) or {}
    return {
        bone = cfg.bone or "right-hand",
        x = tonumber(cfg.x) or 0,
        y = tonumber(cfg.y) or 0,
        z = tonumber(cfg.z) or 0,
        rx = tonumber(cfg.rx) or 0,
        ry = tonumber(cfg.ry) or 0,
        rz = tonumber(cfg.rz) or 0,
    }
end

local function placeCfg()
    return (PIPETA_CFG and PIPETA_CFG.Place) or {}
end

local function crpAttachReady()
    local r = getResourceFromName("crp_attach")
    return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function allowAcBlast(ms)
    local r = getResourceFromName("acspoof")
    if r and getResourceState(r) == "running" and exports.acspoof and exports.acspoof.claireAllowScriptedBlast then
        pcall(function()
            exports.acspoof:claireAllowScriptedBlast(ms or 3500)
        end)
        return
    end
    -- Fallback global por si el export aún no cargó
    if claireAllowScriptedBlast then
        claireAllowScriptedBlast(ms or 3500)
    end
end

local function serverDetach(obj)
    if not isElement(obj) or not crpAttachReady() then
        return
    end
    pcall(function()
        exports.crp_attach:detach(obj)
    end)
end

local function serverAttach(obj, player)
    if not isElement(obj) or not isElement(player) or not crpAttachReady() then
        return false
    end
    local cfg = readAttachCfg()
    serverDetach(obj)
    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))
    local ok = exports.crp_attach:attach(
        obj,
        player,
        cfg.bone,
        cfg.x, cfg.y, cfg.z,
        cfg.rx, cfg.ry, cfg.rz
    )
    return ok and true or false
end

local function clearBombTimers(state)
    if not state then
        return
    end
    if isTimer(state.fuseTimer) then
        killTimer(state.fuseTimer)
    end
    if isTimer(state.puzzleTimer) then
        killTimer(state.puzzleTimer)
    end
    state.fuseTimer = nil
    state.puzzleTimer = nil
end

local function clearBombState(obj)
    local state = bombByObj[obj]
    if state then
        clearBombTimers(state)
        if isElement(state.defuser) then
            triggerClientEvent(state.defuser, "crp_pipeta:closePuzzle", resourceRoot)
        end
    end
    bombByObj[obj] = nil
    if isElement(obj) then
        setElementData(obj, ARMED_KEY, false, true)
        removeElementData(obj, FUSE_KEY)
        setElementData(obj, DEFUSING_KEY, false, true)
    end
end

local explodePipeta -- forward

local function markHand(obj, player)
    if not isElement(obj) then
        return
    end
    clearBombState(obj)
    setElementData(obj, WORLD_KEY, false, true)
    if isElement(player) then
        setElementData(obj, OWNER_KEY, player, true)
    end
    setElementCollisionsEnabled(obj, false)
    setElementFrozen(obj, true)
    setElementDoubleSided(obj, true)
    setElementAlpha(obj, 255)
end

local function markWorld(obj, player)
    if not isElement(obj) then
        return
    end
    setElementData(obj, WORLD_KEY, true, true)
    if isElement(player) then
        setElementData(obj, OWNER_KEY, player, true)
    end
    setElementCollisionsEnabled(obj, true)
    setElementFrozen(obj, true)
    setElementDoubleSided(obj, true)
    setElementAlpha(obj, 255)
end

local function dist3(ax, ay, az, bx, by, bz)
    local dx, dy, dz = ax - bx, ay - by, az - bz
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function destroyPipeta(player, forceWorld)
    local obj = objsByPlayer[player]
    if isElement(obj) then
        -- No destruir una carga ya armada en el suelo (salvo force)
        if getElementData(obj, ARMED_KEY) == true and getElementData(obj, WORLD_KEY) == true and not forceWorld then
            objsByPlayer[player] = nil
            if isElement(player) then
                removeElementData(player, OBJ_KEY)
                setElementData(player, DATA_KEY, false, true)
            end
            return
        end
        clearBombState(obj)
        serverDetach(obj)
        destroyElement(obj)
    end
    objsByPlayer[player] = nil
    pendingPlaceSlot[player] = nil
    if isElement(player) then
        removeElementData(player, OBJ_KEY)
        setElementData(player, DATA_KEY, false, true)
    end
end

local function isInHand(player)
    return getElementData(player, DATA_KEY) == true and isElement(objsByPlayer[player])
end

local function findNearbyWorldPipeta(player, maxDist)
    maxDist = tonumber(maxDist) or (tonumber(placeCfg().pickupDistance) or 2.2)
    local px, py, pz = getElementPosition(player)
    local best, bestD = nil, maxDist
    for _, obj in pairs(objsByPlayer) do
        if isElement(obj) and getElementData(obj, WORLD_KEY) == true then
            if getElementInterior(obj) == getElementInterior(player)
                and getElementDimension(obj) == getElementDimension(player)
            then
                local ox, oy, oz = getElementPosition(obj)
                local d = dist3(px, py, pz, ox, oy, oz)
                if d <= bestD then
                    best, bestD = obj, d
                end
            end
        end
    end
    return best
end

local function attachToHand(player, obj)
    if not isElement(player) or not isElement(obj) then
        return false
    end
    clearBombState(obj)
    markHand(obj, player)
    objsByPlayer[player] = obj
    setElementData(player, OBJ_KEY, obj, true)
    setElementData(player, DATA_KEY, true, true)

    setTimer(function()
        if isElement(obj) and isElement(player) and objsByPlayer[player] == obj and isInHand(player) then
            if not serverAttach(obj, player) then
                setTimer(function()
                    if isElement(obj) and isElement(player) and objsByPlayer[player] == obj then
                        serverAttach(obj, player)
                    end
                end, 400, 1)
            end
        end
    end, 200, 1)
    return true
end

local function createPipeta(player)
    destroyPipeta(player)

    if type(createPipetaObject) ~= "function" then
        return false, "no_create_fn"
    end

    local x, y, z = getElementPosition(player)
    local obj, err = createPipetaObject(
        x, y, z - 1,
        0, 0, 0,
        getElementInterior(player),
        getElementDimension(player),
        PIPETA_CFG and PIPETA_CFG.Scale
    )
    if not isElement(obj) then
        return false, err or "create_failed"
    end

    if not attachToHand(player, obj) then
        destroyElement(obj)
        return false, "attach_failed"
    end
    return true
end

local function shuffleCopy(list)
    local t = {}
    for i, v in ipairs(list) do
        t[i] = v
    end
    for i = #t, 2, -1 do
        local j = math.random(i)
        t[i], t[j] = t[j], t[i]
    end
    return t
end

local function startFuse(obj, owner)
    if not isElement(obj) then
        return
    end
    clearBombState(obj)

    local cfg = bombCfg()
    local fuseMs = tonumber(cfg.fuseMs) or (10 * 60 * 1000)
    local endsAt = getTickCount() + fuseMs

    local wiresSrc = cfg.wires or { "Rojo", "Azul", "Verde", "Amarillo" }
    local wires = shuffleCopy(wiresSrc)
    local correct = math.random(1, #wires)

    local state = {
        owner = owner,
        correctWire = correct,
        wires = wires,
        defuser = nil,
        fuseTimer = nil,
        puzzleTimer = nil,
        fuseEnds = endsAt,
    }
    bombByObj[obj] = state

    setElementData(obj, ARMED_KEY, true, true)
    setElementData(obj, FUSE_KEY, endsAt, true)
    setElementData(obj, DEFUSING_KEY, false, true)

    state.fuseTimer = setTimer(function()
        if isElement(obj) and bombByObj[obj] == state then
            explodePipeta(obj, "fuse")
        end
    end, fuseMs, 1)
end

local function applyRpDeath(player, killerLabel)
    if not isElement(player) then
        return
    end
    if getElementData(player, "muerto") == true or isPedDead(player) then
        return
    end
    if getElementData(player, "account:gmduty") == true or getElementData(player, "jugando") then
        return
    end

    -- Mismo flujo que tirocabeza / players_auxiliar (NO killPlayer nativo)
    if getElementHealth(player) > 1 then
        setElementHealth(player, 1)
    end
    setElementData(player, "muerto:killer", tostring(killerLabel or "Explosión de pipeta"), true)

    -- onSufrirAtaque sin atacante → rama "else" de respawn.lua (muerto RP + UI médico)
    triggerEvent("onSufrirAtaque", player, nil, 51, 3, true, false)

    if getElementData(player, "muerto") ~= true then
        setElementData(player, "muerto", true, true)
        setElementHealth(player, 1)
        setElementFrozen(player, true)
        setPedAnimation(player, "crack", "crckidle4", -1, true, false, false, true)
        toggleAllControls(player, false)
        toggleControl(player, "chatbox", true)
        triggerClientEvent(player, "onClientMuerto", player)
    elseif not getElementData(player, "muerto:killer") then
        setElementData(player, "muerto:killer", tostring(killerLabel or "Explosión de pipeta"), true)
    end
end

explodePipeta = function(obj, reason)
    if not isElement(obj) then
        return
    end

    local state = bombByObj[obj]
    local x, y, z = getElementPosition(obj)
    local int = getElementInterior(obj)
    local dim = getElementDimension(obj)
    local cfg = bombCfg()
    local killR = tonumber(cfg.killRadius) or 12
    local vehR = tonumber(cfg.vehicleRadius) or 14

    if state and isElement(state.defuser) then
        triggerClientEvent(state.defuser, "crp_pipeta:closePuzzle", resourceRoot, true)
    end

    for owner, o in pairs(objsByPlayer) do
        if o == obj then
            objsByPlayer[owner] = nil
            if isElement(owner) then
                removeElementData(owner, OBJ_KEY)
                setElementData(owner, DATA_KEY, false, true)
            end
        end
    end

    clearBombState(obj)
    if isElement(obj) then
        destroyElement(obj)
    end

    allowAcBlast(4000)

    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p)
            and getElementInterior(p) == int
            and getElementDimension(p) == dim
            and not isPedDead(p)
            and getElementData(p, "muerto") ~= true
        then
            local px, py, pz = getElementPosition(p)
            local d = dist3(x, y, z, px, py, pz)
            if d <= killR then
                applyRpDeath(p, "Explosión de pipeta")
            elseif d <= killR * 1.45 then
                local hp = getElementHealth(p)
                setElementHealth(p, math.max(5, hp - 55))
            end
        end
    end

    for _, v in ipairs(getElementsByType("vehicle")) do
        if isElement(v)
            and getElementInterior(v) == int
            and getElementDimension(v) == dim
        then
            local vx, vy, vz = getElementPosition(v)
            if dist3(x, y, z, vx, vy, vz) <= vehR then
                allowAcBlast(4000)
                pcall(blowVehicle, v)
                setElementHealth(v, 0)
            end
        end
    end

    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p) and getElementInterior(p) == int and getElementDimension(p) == dim then
            local px, py, pz = getElementPosition(p)
            if dist3(x, y, z, px, py, pz) <= 80 then
                triggerClientEvent(p, "crp_pipeta:explosionFX", resourceRoot, x, y, z, int, dim)
            end
        end
    end

    allowAcBlast(4000)
    createExplosion(x, y, z, 7)
    setTimer(function()
        allowAcBlast(2000)
        createExplosion(x + 1.2, y - 0.8, z + 0.3, 2)
    end, 180, 1)
    setTimer(function()
        allowAcBlast(2000)
        createExplosion(x - 1.0, y + 1.1, z + 0.2, 10)
    end, 360, 1)

    outputDebugString(("[crp_pipeta] Explosión (%s) en %.1f %.1f %.1f"):format(tostring(reason), x, y, z), 3)
end

local function armOnGround(obj, player)
    startFuse(obj, player)
    local mins = math.floor((tonumber(bombCfg().fuseMs) or 600000) / 60000)
    notify(player, ("Carga armada: explota en %d min. Click para desactivar."):format(mins), "warning")
end

local function placeOnGround(player, x, y, z, rx, ry, rz)
    if not isElement(player) then
        return false
    end

    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    rx = tonumber(rx) or 0
    ry = tonumber(ry) or 0
    rz = tonumber(rz) or 0
    if not x or not y or not z then
        return false, "bad_coords"
    end

    local px, py, pz = getElementPosition(player)
    if dist3(px, py, pz, x, y, z) > 6.0 then
        return false, "too_far"
    end
    if math.abs(z - pz) > 5.0 then
        return false, "bad_z"
    end

    local obj = objsByPlayer[player]
    if not isElement(obj) then
        if type(createPipetaObject) ~= "function" then
            return false, "no_create_fn"
        end
        local created, err = createPipetaObject(
            x, y, z,
            rx, ry, rz,
            getElementInterior(player),
            getElementDimension(player),
            PIPETA_CFG and PIPETA_CFG.Scale
        )
        if not isElement(created) then
            return false, err or "create_failed"
        end
        obj = created
        objsByPlayer[player] = obj
    else
        serverDetach(obj)
    end

    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))
    setElementPosition(obj, x, y, z)
    setElementRotation(obj, rx, ry, rz)
    markWorld(obj, player)

    setElementData(player, OBJ_KEY, obj, true)
    setElementData(player, DATA_KEY, false, true)

    armOnGround(obj, player)
    return true
end

local function pickupPipeta(player, obj)
    if not isElement(player) or not isElement(obj) then
        return false
    end
    if getElementData(obj, ARMED_KEY) == true then
        return false, "armed"
    end

    for owner, o in pairs(objsByPlayer) do
        if o == obj and owner ~= player then
            objsByPlayer[owner] = nil
            if isElement(owner) then
                removeElementData(owner, OBJ_KEY)
                setElementData(owner, DATA_KEY, false, true)
            end
            break
        end
    end

    local prev = objsByPlayer[player]
    if isElement(prev) and prev ~= obj then
        clearBombState(prev)
        serverDetach(prev)
        destroyElement(prev)
    end

    return attachToHand(player, obj)
end

local function setActive(player, enabled)
    if not isElement(player) then
        return false
    end
    if enabled then
        local ok, err = createPipeta(player)
        if not ok then
            notify(player, "No se pudo crear la pipeta (" .. tostring(err) .. ").", "error")
            return false
        end
        notify(player, "Pipeta en la mano. Doble clic otra vez para colocarla en el suelo.", "success")
        return true
    end
    destroyPipeta(player)
    notify(player, "Pipeta guardada.", "info")
    return true
end

--- Inventario ítem 198: 1er uso = mano, 2º uso = suelo (consume el ítem).
function usePipetaItem(player, slot)
    if not isElement(player) then
        return false
    end
    slot = tonumber(slot)
    if not slot then
        return false
    end

    if not arePipetaModelsReady or not arePipetaModelsReady() then
        if not registerPipetaModels or not registerPipetaModels() then
            notify(player, "Modelo aún no listo (newmodels_red).", "warning")
            return false
        end
    end

    local hasItem = playerHasPipetaItem(player)
    if not hasItem then
        notify(player, "No tienes una pipeta en el inventario.", "error")
        destroyPipeta(player)
        return false
    end

    -- Ya en mano → pedir colocación al cliente
    if isInHand(player) then
        pendingPlaceSlot[player] = slot
        triggerClientEvent(player, "crp_pipeta:requestPlaceFromItem", resourceRoot)
        return true
    end

    -- Si tenía una armada en suelo, liberar el slot de mano sin destruirla
    local existing = objsByPlayer[player]
    if isElement(existing) and getElementData(existing, WORLD_KEY) == true then
        objsByPlayer[player] = nil
    end

    pendingPlaceSlot[player] = slot
    return setActive(player, true)
end

local function beginDefuse(player, obj)
    if not isElement(player) or not isElement(obj) then
        return false
    end
    local state = bombByObj[obj]
    if not state or getElementData(obj, ARMED_KEY) ~= true then
        notify(player, "Esa carga ya no está activa.", "info")
        return false
    end

    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(obj)
    local maxD = tonumber(bombCfg().clickDistance) or 3.0
    if dist3(px, py, pz, ox, oy, oz) > maxD + 0.5 then
        notify(player, "Acércate más a la pipeta.", "warning")
        return false
    end
    if getElementInterior(player) ~= getElementInterior(obj)
        or getElementDimension(player) ~= getElementDimension(obj)
    then
        return false
    end

    if isElement(state.defuser) and state.defuser ~= player then
        notify(player, "Alguien ya está desactivándola.", "warning")
        return false
    end

    state.defuser = player
    setElementData(obj, DEFUSING_KEY, true, true)

    local defuseMs = tonumber(bombCfg().defuseMs) or 30000
    if isTimer(state.puzzleTimer) then
        killTimer(state.puzzleTimer)
    end
    state.puzzleTimer = setTimer(function()
        if isElement(obj) and bombByObj[obj] == state then
            explodePipeta(obj, "puzzle_timeout")
        end
    end, defuseMs, 1)

    triggerClientEvent(player, "crp_pipeta:openPuzzle", resourceRoot, {
        wires = state.wires,
        timeMs = defuseMs,
        fuseLeft = math.max(0, (state.fuseEnds or getTickCount()) - getTickCount()),
    })
    return true
end

local function successDefuse(player, obj)
    local state = bombByObj[obj]
    if not state then
        return
    end
    clearBombTimers(state)
    bombByObj[obj] = nil

    if isElement(obj) then
        setElementData(obj, ARMED_KEY, false, true)
        removeElementData(obj, FUSE_KEY)
        setElementData(obj, DEFUSING_KEY, false, true)
        -- Desarmada: se destruye (neutralizada)
        for owner, o in pairs(objsByPlayer) do
            if o == obj then
                objsByPlayer[owner] = nil
                if isElement(owner) then
                    removeElementData(owner, OBJ_KEY)
                    setElementData(owner, DATA_KEY, false, true)
                end
            end
        end
        destroyElement(obj)
    end

    if isElement(player) then
        triggerClientEvent(player, "crp_pipeta:closePuzzle", resourceRoot, false)
        notify(player, "Carga desactivada. Buen trabajo.", "success")
    end
end

addEvent("crp_pipeta:placeOnGround", true)
addEventHandler("crp_pipeta:placeOnGround", root, function(x, y, z, rx, ry, rz)
    local player = client
    if not isElement(player) or player ~= source then
        return
    end
    if not arePipetaModelsReady or not arePipetaModelsReady() then
        if not registerPipetaModels or not registerPipetaModels() then
            notify(player, "Modelo aún no listo (newmodels_red).", "warning")
            return
        end
    end

    -- Debe venir del flujo de inventario (o tener el ítem)
    local slot = pendingPlaceSlot[player]
    local hasItem, foundSlot = playerHasPipetaItem(player)
    if not hasItem then
        notify(player, "No tienes una pipeta en el inventario.", "error")
        destroyPipeta(player)
        pendingPlaceSlot[player] = nil
        return
    end
    if not slot then
        slot = foundSlot
    end

    if not isInHand(player) then
        -- Crear en mano primero si solo mandaron place (fallback)
        if not setActive(player, true) then
            return
        end
    end

    local ok, err = placeOnGround(player, x, y, z, rx, ry, rz)
    if not ok then
        notify(player, "No se pudo colocar (" .. tostring(err) .. ").", "error")
        return
    end

    -- Consumir ítem al armar en el suelo
    if not takeItemSlot(player, slot) then
        -- Reintentar con slot fresco
        local _, slot2 = playerHasPipetaItem(player)
        if slot2 then
            takeItemSlot(player, slot2)
        end
    end
    pendingPlaceSlot[player] = nil

    -- Tras colocar, liberar referencia de mano: la bomba vive en bombByObj
    -- (objsByPlayer sigue apuntando al world obj para ownership; OK)
end)

addEvent("crp_pipeta:requestDefuse", true)
addEventHandler("crp_pipeta:requestDefuse", root, function(obj)
    local player = client
    if not isElement(player) or player ~= source then
        return
    end
    if not isElement(obj) or getElementType(obj) ~= "object" then
        return
    end
    beginDefuse(player, obj)
end)

addEvent("crp_pipeta:cutWire", true)
addEventHandler("crp_pipeta:cutWire", root, function(wireIndex)
    local player = client
    if not isElement(player) or player ~= source then
        return
    end
    wireIndex = tonumber(wireIndex)
    if not wireIndex then
        return
    end

    local obj = nil
    local state = nil
    for o, st in pairs(bombByObj) do
        if st.defuser == player then
            obj, state = o, st
            break
        end
    end
    if not isElement(obj) or not state then
        return
    end

    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(obj)
    if dist3(px, py, pz, ox, oy, oz) > ((tonumber(bombCfg().clickDistance) or 3) + 1.5) then
        explodePipeta(obj, "defuse_far")
        return
    end

    if wireIndex == state.correctWire then
        successDefuse(player, obj)
    else
        explodePipeta(obj, "wrong_wire")
    end
end)

addEvent("crp_pipeta:cancelDefuse", true)
addEventHandler("crp_pipeta:cancelDefuse", root, function()
    local player = client
    if not isElement(player) then
        return
    end
    for obj, state in pairs(bombByObj) do
        if state.defuser == player then
            state.defuser = nil
            if isElement(obj) then
                setElementData(obj, DEFUSING_KEY, false, true)
            end
            if isTimer(state.puzzleTimer) then
                killTimer(state.puzzleTimer)
            end
            state.puzzleTimer = nil
            -- Cancelar el puzzle NO detiene la mecha principal
            break
        end
    end
end)

addCommandHandler("pipetaattach", function(player)
    if not isElement(player) then
        return
    end
    if not hasObjectPermissionTo(player, "command.modchat", false) then
        return
    end
    local cfg = readAttachCfg()
    local n = 0
    for p, obj in pairs(objsByPlayer) do
        if isElement(p) and isElement(obj) and getElementData(obj, WORLD_KEY) ~= true then
            if serverAttach(obj, p) then
                n = n + 1
            end
        end
    end
    notify(player, ("Attach sync: %d pipeta(s). bone=%s"):format(n, tostring(cfg.bone)), "info")
end, false, false)

addEventHandler("onPlayerQuit", root, function()
    pendingPlaceSlot[source] = nil
    for obj, state in pairs(bombByObj) do
        if state.defuser == source then
            state.defuser = nil
            if isElement(obj) then
                setElementData(obj, DEFUSING_KEY, false, true)
            end
            if isTimer(state.puzzleTimer) then
                killTimer(state.puzzleTimer)
            end
            state.puzzleTimer = nil
        end
    end
    if isInHand(source) then
        destroyPipeta(source)
    else
        local obj = objsByPlayer[source]
        if isElement(obj) and getElementData(obj, ARMED_KEY) == true then
            objsByPlayer[source] = nil
            removeElementData(source, OBJ_KEY)
            setElementData(source, DATA_KEY, false, true)
        else
            destroyPipeta(source)
        end
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if not isInHand(source) then
        return
    end
    local hasItem, slot = playerHasPipetaItem(source)
    pendingPlaceSlot[source] = slot
    local px, py, pz = getElementPosition(source)
    local gz = pz - 1.0
    local ok = placeOnGround(source, px, py, gz, 0, 0, select(3, getElementRotation(source)))
    if ok and hasItem and slot then
        takeItemSlot(source, slot)
    end
    pendingPlaceSlot[source] = nil
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for obj in pairs(bombByObj) do
        clearBombState(obj)
        if isElement(obj) then
            destroyElement(obj)
        end
    end
    bombByObj = {}
    for player in pairs(objsByPlayer) do
        destroyPipeta(player)
    end
end)

addEventHandler("onResourceStart", root, function(startedResource)
    if getResourceName(startedResource) ~= "crp_attach" then
        return
    end
    setTimer(function()
        for p, obj in pairs(objsByPlayer) do
            if isElement(p) and isElement(obj) and getElementData(obj, WORLD_KEY) ~= true then
                serverAttach(obj, p)
            end
        end
    end, 500, 1)
end)

function setPipetaActive(player, enabled)
    return setActive(player, enabled == true)
end

function isPipetaActive(player)
    return isInHand(player)
end

function reattachAllPipetas()
    for p, obj in pairs(objsByPlayer) do
        if isElement(p) and isElement(obj) and getElementData(obj, WORLD_KEY) ~= true then
            serverAttach(obj, p)
        end
    end
end
