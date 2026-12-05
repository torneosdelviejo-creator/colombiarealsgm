local cfg = GuetteGarageCfg or {}
local PROFILE_ID = tostring(cfg.profileId or "garaje_mansion_guette")
local MOVE_TIME = tonumber(cfg.moveTime) or 2200
local MAX_DIST = tonumber(cfg.maxUseDistance) or 3.5

-- [id] = { def, doorObj, interactObj, isOpen, isLocked, busyUntil }
local garages = {}
local spawnTimer = nil

local function notify(player, kind, title, msg)
    if exports.crp_notify then
        if kind == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(title, msg, player)
            return
        end
        if kind == "warning" and exports.crp_notify.AddWarning then
            exports.crp_notify:AddWarning(title, msg, player)
            return
        end
        if exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(title, msg, player)
            return
        end
    end
    outputChatBox("[" .. title .. "] " .. msg, player, 255, 200, 120)
end

local function getGarageList()
    if type(cfg.list) == "table" and #cfg.list > 0 then
        return cfg.list
    end
    -- Compat: config antigua de una sola puerta
    if cfg.door then
        return {
            {
                id = cfg.id or "garaje_mansion",
                modelKey = cfg.modelKey or "puerta_mansion",
                model = cfg.model,
                modelToken = cfg.modelToken,
                password = cfg.password,
                door = cfg.door,
                openRotation = cfg.openRotation,
                interact = cfg.interact,
            },
        }
    end
    return {}
end

local function getClosedRotation(def)
    local d = (def and def.door) or {}
    return tonumber(d.rx) or 0, tonumber(d.ry) or 0, tonumber(d.rz) or 0
end

local function getOpenRotation(def)
    local crx, cry, crz = getClosedRotation(def)
    local o = (def and def.openRotation) or {}
    return crx + (tonumber(o.drx) or 0), cry + (tonumber(o.dry) or 0), crz + (tonumber(o.drz) or -90)
end

local function findGarageByElement(el)
    if not isElement(el) then
        return nil
    end
    local gid = getElementData(el, "mansionGuette:garageId")
    if gid and garages[gid] then
        return garages[gid], gid
    end
    for id, g in pairs(garages) do
        if g.interactObj == el or g.doorObj == el then
            return g, id
        end
    end
    return nil
end

local function playerNearInteract(player, g)
    if not isElement(player) or not g or not g.def then
        return false
    end
    local spot = g.def.interact or {}
    local px, py, pz = getElementPosition(player)
    return getDistanceBetweenPoints3D(px, py, pz, spot.x, spot.y, spot.z) <= MAX_DIST + 0.5
end

local function syncInteractState(g)
    if not g or not isElement(g.interactObj) then
        return
    end
    setElementData(g.interactObj, "mansionGuette:locked", g.isLocked, true)
    setElementData(g.interactObj, "mansionGuette:garageOpen", g.isOpen, true)
    local subtitle = g.isLocked and "Seguro activo · requiere clave"
        or (g.isOpen and "Garaje abierto" or "Desbloqueado · listo para abrir")
    setElementData(g.interactObj, "mansionGuette:garageSubtitle", subtitle, true)
end

local function animateGarage(g, opening)
    if not g or not isElement(g.doorObj) then
        return false
    end
    if getTickCount() < (g.busyUntil or 0) then
        return false
    end

    local cx, cy, cz = getElementPosition(g.doorObj)
    local crx, cry, crz = getElementRotation(g.doorObj)
    local trx, try, trz
    if opening then
        trx, try, trz = getOpenRotation(g.def)
    else
        trx, try, trz = getClosedRotation(g.def)
    end

    setElementFrozen(g.doorObj, true)
    moveObject(g.doorObj, MOVE_TIME, cx, cy, cz, trx - crx, try - cry, trz - crz)

    g.isOpen = opening == true
    g.busyUntil = getTickCount() + MOVE_TIME + 120
    syncInteractState(g)
    return true
end

local function bindInteractObject(g, obj)
    if not g or not isElement(obj) then
        return
    end
    local def = g.def or {}
    local spot = def.interact or {}
    setElementData(obj, "crp_target:profile", PROFILE_ID, true)
    setElementData(obj, "mansionGuette:garageId", def.id or "garaje_mansion", true)
    setElementData(obj, "mansionGuette:doorLabel", spot.label or "Garaje · Acceso", true)
    setElementData(obj, "mansionGuette:garageInteract", true, true)
    syncInteractState(g)

    if exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(obj, PROFILE_ID)
    end
end

local function isResourceRunning(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

local function createDoorObject(def)
    local d = def.door or {}
    local x, y, z = d.x, d.y, d.z
    local rx, ry, rz = d.rx or 0, d.ry or 0, d.rz or 0
    local interior = d.interior or 0
    local dimension = d.dimension or 0

    if def.modelKey and type(createGuetteObject) == "function" then
        local obj = createGuetteObject(def.modelKey, x, y, z, rx, ry, rz, interior, dimension, 1)
        if isElement(obj) then
            return obj, false
        end
    end

    if def.modelToken and isResourceRunning("crp_accesorios")
        and exports.crp_accesorios and exports.crp_accesorios.createPlantWeedObject then
        local ok, obj = pcall(function()
            return exports.crp_accesorios:createPlantWeedObject(
                tostring(def.modelToken), x, y, z, rx, ry, rz, interior, dimension
            )
        end)
        if ok and isElement(obj) then
            setElementFrozen(obj, true)
            return obj, true
        end
    end

    local modelId = tonumber(def.model)
    if modelId and isResourceRunning("newmodels_red")
        and exports.newmodels_red and exports.newmodels_red.createObject then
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

    if modelId then
        local obj = createObject(modelId, x, y, z, rx, ry, rz)
        if isElement(obj) then
            setElementInterior(obj, interior)
            setElementDimension(obj, dimension)
            setElementFrozen(obj, true)
            return obj, false
        end
    end

    return nil, false
end

local function destroyDoorObject(obj, usedAccesorios)
    if not isElement(obj) then
        return
    end
    if usedAccesorios and isResourceRunning("crp_accesorios")
        and exports.crp_accesorios and exports.crp_accesorios.destroyPlantWeedObject then
        pcall(function()
            exports.crp_accesorios:destroyPlantWeedObject(obj)
        end)
    end
    if isElement(obj) then
        destroyElement(obj)
    end
end

local function destroyGarage(g)
    if not g then
        return
    end
    destroyDoorObject(g.doorObj, g.usedAccesorios)
    if isElement(g.interactObj) then
        destroyElement(g.interactObj)
    end
    g.doorObj = nil
    g.interactObj = nil
    g.isOpen = false
    g.isLocked = true
    g.busyUntil = 0
    g.usedAccesorios = false
end

local function destroyAllGarages()
    for id, g in pairs(garages) do
        destroyGarage(g)
        garages[id] = nil
    end
end

local function spawnOneGarage(def)
    if type(def) ~= "table" then
        return false
    end
    local id = tostring(def.id or "garaje_mansion")
    local prev = garages[id]
    if prev then
        destroyGarage(prev)
    end

    local doorObj, usedAccesorios = createDoorObject(def)
    if not isElement(doorObj) then
        outputDebugString("[mansion_guette] No se pudo crear puerta garaje: " .. id, 1)
        return false
    end

    setElementData(doorObj, "mansionGuette:garageDoor", true, true)
    setElementData(doorObj, "mansionGuette:garageId", id, true)
    setElementFrozen(doorObj, true)

    local spot = def.interact or {}
    local interactObj = createObject(1271, spot.x, spot.y, spot.z, 0, 0, 0)
    local g = {
        def = def,
        doorObj = doorObj,
        interactObj = nil,
        isOpen = false,
        isLocked = tostring(def.password or "") ~= "",
        busyUntil = 0,
        usedAccesorios = usedAccesorios == true,
    }

    if isElement(interactObj) then
        setElementInterior(interactObj, spot.interior or 0)
        setElementDimension(interactObj, spot.dimension or 0)
        setElementAlpha(interactObj, 0)
        setElementFrozen(interactObj, true)
        setElementCollisionsEnabled(interactObj, false)
        if type(setObjectScale) == "function" then
            pcall(setObjectScale, interactObj, 0.35)
        end
        g.interactObj = interactObj
        bindInteractObject(g, interactObj)
    else
        outputDebugString("[mansion_guette] No se pudo crear punto de interacción: " .. id, 1)
    end

    garages[id] = g
    syncInteractState(g)
    return true
end

local function spawnAllGarages()
    if type(areGuetteModelsReady) == "function" and not areGuetteModelsReady() then
        -- Solo bloquear si alguna entrada usa modelKey propio
        local needsGuette = false
        for _, def in ipairs(getGarageList()) do
            if def.modelKey then
                needsGuette = true
                break
            end
        end
        if needsGuette then
            return false
        end
    end

    destroyAllGarages()

    local okCount = 0
    for _, def in ipairs(getGarageList()) do
        if spawnOneGarage(def) then
            okCount = okCount + 1
        end
    end

    if okCount > 0 then
        outputDebugString("[mansion_guette] Garajes spawneados: " .. okCount, 3)
    end
    return okCount > 0
end

local function scheduleSpawn(delayMs)
    if isTimer(spawnTimer) then
        killTimer(spawnTimer)
    end
    spawnTimer = setTimer(function()
        spawnTimer = nil
        if not spawnAllGarages() then
            scheduleSpawn(1500)
        end
    end, tonumber(delayMs) or 800, 1)
end

local function resolveGarageFromEvent(element)
    local g = select(1, findGarageByElement(element))
    if g then
        return g
    end
    -- Fallback: primer garaje si solo hay uno
    local only = nil
    local count = 0
    for _, entry in pairs(garages) do
        count = count + 1
        only = entry
    end
    if count == 1 then
        return only
    end
    return nil
end

local function handleGaragePassword(player, element, password)
    local g = resolveGarageFromEvent(element)
    if not g or not isElement(g.interactObj) then
        notify(player, "warning", "Garaje", "Garaje no disponible.")
        return false
    end
    if not playerNearInteract(player, g) then
        notify(player, "warning", "Garaje", "Acércate al panel de acceso.")
        return false
    end
    if getTickCount() < (g.busyUntil or 0) then
        notify(player, "info", "Garaje", "Espera a que termine el movimiento.")
        return false
    end
    if not g.isLocked then
        if g.isOpen then
            notify(player, "info", "Garaje", "El garaje ya está abierto.")
        else
            animateGarage(g, true)
            notify(player, "success", "Garaje", "Abriendo garaje.")
        end
        return true
    end
    if isGuetteGuest and isGuetteGuest(player) then
        notify(player, "warning", "Acceso", "Usa «Abrir con llave» desde el target.")
        return false
    end
    if tostring(password or "") ~= tostring(g.def.password or "") then
        notify(player, "warning", "Acceso", "Contraseña incorrecta.")
        triggerClientEvent(player, "mansion_guette:doorPasswordResult", resourceRoot, false, "Contraseña incorrecta")
        return false
    end

    g.isLocked = false
    syncInteractState(g)
    animateGarage(g, true)
    notify(player, "success", "Acceso", "Garaje desbloqueado. Abriendo...")
    triggerClientEvent(player, "mansion_guette:doorPasswordResult", resourceRoot, true, "Acceso concedido")
    triggerClientEvent(player, "mansion_guette:doorPlaySound", resourceRoot, g.doorObj, "unlock")
    pcall(function()
        if exports.chat and exports.chat.me then
            exports.chat:me(player, "introduce la clave y abre el garaje.")
        end
    end)
    return true
end

local function handleGarageKeyAccess(player, element)
    local g = resolveGarageFromEvent(element)
    if not g or not isElement(g.interactObj) then
        notify(player, "warning", "Garaje", "Garaje no disponible.")
        return false
    end
    if not isGuetteGuest or not isGuetteGuest(player) then
        notify(player, "warning", "Acceso", "No tienes llave de invitado.")
        return false
    end
    if not playerNearInteract(player, g) then
        notify(player, "warning", "Garaje", "Acércate al panel de acceso.")
        return false
    end
    if getTickCount() < (g.busyUntil or 0) then
        notify(player, "info", "Garaje", "Espera a que termine el movimiento.")
        return false
    end
    if not g.isLocked then
        if not g.isOpen then
            animateGarage(g, true)
        end
        notify(player, "info", "Garaje", "El garaje ya está disponible.")
        return true
    end

    g.isLocked = false
    syncInteractState(g)
    animateGarage(g, true)
    notify(player, "success", "Acceso", "Garaje abierto con tu llave.")
    triggerClientEvent(player, "mansion_guette:doorPlaySound", resourceRoot, g.doorObj, "unlock")
    pcall(function()
        if exports.chat and exports.chat.me then
            exports.chat:me(player, "usa su llave y abre el garaje.")
        end
    end)
    return true
end

local function handleGarageLock(player, element)
    local g = resolveGarageFromEvent(element)
    if not g or not isElement(g.interactObj) then
        return
    end
    if not playerNearInteract(player, g) then
        notify(player, "warning", "Garaje", "Acércate al panel de acceso.")
        return
    end
    if getTickCount() < (g.busyUntil or 0) then
        notify(player, "info", "Garaje", "Espera a que termine el movimiento.")
        return
    end
    if g.isLocked and not g.isOpen then
        notify(player, "info", "Garaje", "Ya tiene el seguro puesto.")
        return
    end

    if g.isOpen then
        animateGarage(g, false)
    end

    g.isLocked = true
    syncInteractState(g)
    notify(player, "success", "Garaje", "Seguro puesto. Garaje cerrado.")
    triggerClientEvent(player, "mansion_guette:doorPlaySound", resourceRoot, g.doorObj, "lock")
end

addEvent("mansion_guette:garageSubmitPassword", true)
addEventHandler("mansion_guette:garageSubmitPassword", root, function(element, password)
    if client ~= source then
        return
    end
    handleGaragePassword(client, element, password)
end)

addEvent("mansion_guette:garageAction", true)
addEventHandler("mansion_guette:garageAction", root, function(action, element)
    if client ~= source then
        return
    end
    if tostring(action or "") == "bloquear" then
        handleGarageLock(client, element)
    end
end)

addEvent("mansion_guette:garageKeyAccess", true)
addEventHandler("mansion_guette:garageKeyAccess", root, function(element)
    if client ~= source then
        return
    end
    handleGarageKeyAccess(client, element)
end)

addEventHandler("mansion_guette:modelsReady", root, function()
    scheduleSpawn(300)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    scheduleSpawn(1200)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isTimer(spawnTimer) then
        killTimer(spawnTimer)
        spawnTimer = nil
    end
    destroyAllGarages()
end)
