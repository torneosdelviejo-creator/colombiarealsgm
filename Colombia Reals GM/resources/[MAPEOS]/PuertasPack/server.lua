--[[
  PuertasPack — server
  Toggle con E (evento desde client). Valida facción / character / password.
]]

local doors = {} -- [id] = { def, objects = {el,...}, objDefs, open, busyUntil, usesAccesorios }

local function isResourceRunning(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

local function createDoorObject(objDef, interior, dimension)
    local c = objDef.closed
    local x, y, z = c[1], c[2], c[3]
    local rx, ry, rz = c[4] or 0, c[5] or 0, c[6] or 0
    interior = tonumber(interior) or 0
    dimension = tonumber(dimension) or 0

    -- Modelo custom (puertapd / cárcel / mansión): mismo flujo que puerta-carcel-la-modelo
    if objDef.modelToken and isResourceRunning("crp_accesorios") and exports.crp_accesorios and exports.crp_accesorios.createPlantWeedObject then
        local ok, obj = pcall(function()
            return exports.crp_accesorios:createPlantWeedObject(
                tostring(objDef.modelToken), x, y, z, rx, ry, rz, interior, dimension
            )
        end)
        if ok and isElement(obj) then
            setElementFrozen(obj, true)
            return obj, true
        end
    end

    if objDef.modelToken and isResourceRunning("newmodels_red") and exports.newmodels_red and exports.newmodels_red.createObject then
        local modelId = tonumber(objDef.model) or 51011
        local ok, obj = pcall(function()
            return exports.newmodels_red:createObject(modelId, x, y, z, rx, ry, rz)
        end)
        if ok and isElement(obj) then
            setElementInterior(obj, interior)
            setElementDimension(obj, dimension)
            setElementFrozen(obj, true)
            return obj, false
        end
    end

    -- Modelos vanilla / replaces normales
    if objDef.modelToken then
        return nil, false -- custom sin deps: no crear basura 980
    end

    local model = tonumber(objDef.model) or 980
    local obj = createObject(model, x, y, z, rx, ry, rz)
    if obj then
        setElementInterior(obj, interior)
        setElementDimension(obj, dimension)
        return obj, false
    end
    return nil, false
end

local function destroyDoorObject(obj, usedAccesorios)
    if not isElement(obj) then
        return
    end
    if usedAccesorios and isResourceRunning("crp_accesorios") and exports.crp_accesorios and exports.crp_accesorios.destroyPlantWeedObject then
        pcall(function()
            exports.crp_accesorios:destroyPlantWeedObject(obj)
        end)
    end
    if isElement(obj) then
        destroyElement(obj)
    end
end

local function playerHasAccess(player, access)
    if not access or not access.type then
        return true
    end
    if access.type == "faction" then
        if not exports.factions or not exports.factions.isPlayerInFaction then
            return false
        end
        for i = 1, #(access.ids or {}) do
            if exports.factions:isPlayerInFaction(player, access.ids[i]) then
                return true
            end
        end
        return false
    elseif access.type == "character" then
        if not exports.players or not exports.players.getCharacterID then
            return false
        end
        local cid = exports.players:getCharacterID(player)
        for i = 1, #(access.ids or {}) do
            if cid == access.ids[i] then
                return true
            end
        end
        return false
    elseif access.type == "password" then
        return true -- se valida al enviar password
    elseif access.type == "none" then
        return true
    end
    return false
end

local function distToDoor(player, door)
    local px, py, pz = getElementPosition(player)
    local best = 99999
    for i = 1, #door.objects do
        local ox, oy, oz = getElementPosition(door.objects[i])
        local d = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
        if d < best then
            best = d
        end
    end
    return best
end

local function moveDoorObjects(door, opening)
    local t = door.def.moveTime or 1500
    for i = 1, #door.objects do
        local obj = door.objects[i]
        local target = opening and door.objDefs[i].open or door.objDefs[i].closed
        local cx, cy, cz = getElementPosition(obj)
        local crx, cry, crz = getElementRotation(obj)
        local tx, ty, tz = target[1], target[2], target[3]
        local trx, try, trz = target[4] or 0, target[5] or 0, target[6] or 0
        -- moveObject rotación es relativa
        moveObject(obj, t, tx, ty, tz, trx - crx, try - cry, trz - crz)
    end
    door.busyUntil = getTickCount() + t + 50
    door.open = opening
end

local function buildClientSync()
    local list = {}
    for id, door in pairs(doors) do
        local points = {}
        for i = 1, #door.objects do
            local x, y, z = getElementPosition(door.objects[i])
            points[#points + 1] = { x = x, y = y, z = z }
        end
        list[#list + 1] = {
            id = id,
            name = door.def.name or id,
            radius = door.def.radius or 10,
            open = door.open,
            access = door.def.access,
            points = points,
            needsPassword = door.def.access and door.def.access.type == "password",
        }
    end
    return list
end

local function syncTo(player)
    triggerClientEvent(player, "PuertasPack:sync", resourceRoot, buildClientSync())
end

local function syncAll()
    local payload = buildClientSync()
    for _, p in ipairs(getElementsByType("player")) do
        triggerClientEvent(p, "PuertasPack:sync", resourceRoot, payload)
    end
end

local function clearDoors()
    for id, door in pairs(doors) do
        for i = 1, #door.objects do
            destroyDoorObject(door.objects[i], door.usesAccesorios and door.usesAccesorios[i])
        end
    end
    doors = {}
end

local function spawnDoors()
    clearDoors()
    local pendingCustom = false

    for _, def in ipairs(DoorsConfig or {}) do
        if def.enabled ~= false and def.id and def.objects then
            local objs = {}
            local objDefs = {}
            local usesAcc = {}
            local failed = false

            for i = 1, #def.objects do
                local od = def.objects[i]
                local obj, usedAcc = createDoorObject(od, def.interior, def.dimension)
                if obj then
                    objs[#objs + 1] = obj
                    objDefs[#objDefs + 1] = od
                    usesAcc[#usesAcc + 1] = usedAcc and true or false
                else
                    if od.modelToken then
                        pendingCustom = true
                        failed = true
                        outputDebugString("[PuertasPack] Esperando crp_accesorios/newmodels para: " .. tostring(def.id), 2)
                    end
                end
            end

            if not failed and #objs > 0 then
                doors[def.id] = {
                    def = def,
                    objects = objs,
                    objDefs = objDefs,
                    usesAccesorios = usesAcc,
                    open = false,
                    busyUntil = 0,
                }
            elseif failed then
                for i = 1, #objs do
                    destroyDoorObject(objs[i], usesAcc[i])
                end
            end
        end
    end

    local n = 0
    for _ in pairs(doors) do
        n = n + 1
    end
    outputDebugString("[PuertasPack] Puertas activas: " .. n, 3)
    return pendingCustom
end

local function tryToggle(player, doorId, password)
    local door = doors[doorId]
    if not door or not isElement(player) then
        return
    end
    if getTickCount() < (door.busyUntil or 0) then
        return
    end
    if not playerHasAccess(player, door.def.access) then
        return
    end
    if door.def.access and door.def.access.type == "password" then
        if tostring(password or "") ~= tostring(door.def.access.value or "") then
            outputChatBox("Contraseña incorrecta.", player, 255, 80, 80)
            return
        end
    end
    local radius = door.def.radius or 10
    if distToDoor(player, door) > radius then
        outputChatBox("Estás muy lejos de la puerta.", player, 255, 100, 100)
        return
    end

    local opening = not door.open
    moveDoorObjects(door, opening)
    if opening then
        outputChatBox("Has abierto la puerta.", player, 100, 255, 100)
    else
        outputChatBox("Has cerrado la puerta.", player, 255, 180, 100)
    end
    syncAll()
end

addEvent("PuertasPack:requestSync", true)
addEventHandler("PuertasPack:requestSync", root, function()
    if client then
        syncTo(client)
    end
end)

addEvent("PuertasPack:toggle", true)
addEventHandler("PuertasPack:toggle", root, function(doorId, password)
    if not client or type(doorId) ~= "string" then
        return
    end
    tryToggle(client, doorId, password)
end)

-- Client pregunta si tiene acceso (para hint) — responde solo booleans por id cercanos
addEvent("PuertasPack:checkAccess", true)
addEventHandler("PuertasPack:checkAccess", root, function(ids)
    if not client or type(ids) ~= "table" then
        return
    end
    local result = {}
    for i = 1, #ids do
        local id = ids[i]
        local door = doors[id]
        result[id] = door and playerHasAccess(client, door.def.access) or false
    end
    triggerClientEvent(client, "PuertasPack:accessResult", resourceRoot, result)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    local pending = spawnDoors()
    setTimer(function()
        for _, p in ipairs(getElementsByType("player")) do
            syncTo(p)
        end
    end, 1000, 1)

    if pending then
        local retries = 0
        setTimer(function()
            retries = retries + 1
            if not doors["carcel_modelo"] or not doors["mansion_cossi_lateral"] or not doors["entrega_fabrica"] then
                spawnDoors()
                syncAll()
            end
            if retries >= 20 then
                return
            end
        end, 500, 20)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    clearDoors()
end)

addEventHandler("onResourceStart", root, function(res)
    local name = getResourceName(res)
    if name == "crp_accesorios" or name == "newmodels_red" or name == "fabrica_modelo" then
        if not doors["carcel_modelo"] or not doors["mansion_cossi_lateral"] or not doors["entrega_fabrica"] then
            setTimer(function()
                if not doors["carcel_modelo"] or not doors["mansion_cossi_lateral"] or not doors["entrega_fabrica"] then
                    spawnDoors()
                    syncAll()
                end
            end, 400, 1)
        end
    end
end)

addEventHandler("onPlayerJoin", root, function()
    setTimer(syncTo, 2000, 1, source)
end)
