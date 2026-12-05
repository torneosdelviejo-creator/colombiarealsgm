local cfg = GuetteDoorsCfg or {}
local PROFILE_ID = tostring(cfg.profileId or "puerta_mansion_guette")
local DOOR_MODEL = tonumber(cfg.doorModel) or 1502
local MATCH_R = tonumber(cfg.matchRadius) or 2.0
local MAX_DIST = tonumber(cfg.maxUseDistance) or 5.0

local doorByElement = {}
local doorDefById = {}
local groupElements = {}
local bindTimer = nil
local bindRetries = 0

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

local function getGroupCfg(groupId)
    if not groupId then
        return nil
    end
    return (cfg.groups or {})[groupId]
end

local function getEffectiveLabel(def)
    if not def then
        return "Puerta"
    end
    local groupCfg = getGroupCfg(def.groupId)
    if groupCfg and groupCfg.label then
        return groupCfg.label
    end
    return def.label or def.id or "Puerta"
end

local function getEffectivePassword(def)
    if not def then
        return ""
    end
    local groupCfg = getGroupCfg(def.groupId)
    if groupCfg then
        return tostring(groupCfg.password or "")
    end
    return tostring(def.password or "")
end

local function getDoorDef(element)
    if not isElement(element) then
        return nil
    end
    return doorByElement[element] or doorDefById[getElementData(element, "mansionGuette:doorId")]
end

local function getGroupMembers(element)
    if not isElement(element) then
        return {}
    end
    local def = getDoorDef(element)
    if not def or not def.groupId then
        return { element }
    end
    return groupElements[def.groupId] or { element }
end

local function isLocked(element)
    return getElementData(element, "mansionGuette:locked") == true
end

local function applyDoorPhysics(element)
    if not isElement(element) then
        return
    end
    local locked = isLocked(element)
    setElementFrozen(element, locked)
    setElementCollisionsEnabled(element, true)
end

local function setLockedSingle(element, locked)
    if not isElement(element) then
        return
    end
    setElementData(element, "mansionGuette:locked", locked == true, true)
    applyDoorPhysics(element)
end

local function setGroupLocked(element, locked)
    for _, member in ipairs(getGroupMembers(element)) do
        setLockedSingle(member, locked)
    end
end

local function rebuildGroups()
    groupElements = {}
    for element, def in pairs(doorByElement) do
        if def.groupId then
            groupElements[def.groupId] = groupElements[def.groupId] or {}
            table.insert(groupElements[def.groupId], element)
        end
    end
end

local function bindDoorObject(obj, def)
    if not isElement(obj) or not def then
        return false
    end

    doorByElement[obj] = def
    doorDefById[def.id] = def

    local label = getEffectiveLabel(def)
    setElementData(obj, "crp_target:profile", PROFILE_ID, true)
    setElementData(obj, "mansionGuette:doorId", def.id, true)
    setElementData(obj, "mansionGuette:doorLabel", label, true)
    if def.groupId then
        setElementData(obj, "mansionGuette:groupId", def.groupId, true)
    end

    local needsLock = getEffectivePassword(def) ~= ""
    setLockedSingle(obj, needsLock)

    if exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(obj, PROFILE_ID)
    end

    return true
end

local function findObjectForDef(def)
    local best, bestD = nil, MATCH_R
    for _, obj in ipairs(getElementsByType("object")) do
        if isElement(obj) and getElementModel(obj) == DOOR_MODEL then
            local x, y, z = getElementPosition(obj)
            local d = getDistanceBetweenPoints3D(x, y, z, def.x, def.y, def.z)
            if d <= bestD then
                bestD = d
                best = obj
            end
        end
    end
    return best
end

local function bindAllDoors()
    local bound = 0
    for _, def in ipairs(cfg.doors or {}) do
        if def.id and def.x and def.y and def.z then
            local obj = findObjectForDef(def)
            if bindDoorObject(obj, def) then
                bound = bound + 1
            else
                outputDebugString("[mansion_guette] Puerta no encontrada: " .. def.id, 2)
            end
        end
    end
    rebuildGroups()

    for groupId, members in pairs(groupElements) do
        if #members > 0 then
            local def = getDoorDef(members[1])
            local locked = getEffectivePassword(def) ~= ""
            for _, member in ipairs(members) do
                setLockedSingle(member, locked)
            end
            outputDebugString("[mansion_guette] Grupo puerta '" .. groupId .. "' (" .. #members .. " hojas)", 3)
        end
    end

    if bound > 0 then
        outputDebugString("[mansion_guette] Puertas con target/clave: " .. bound, 3)
    end
    return bound
end

local function scheduleBind()
    if isTimer(bindTimer) then
        killTimer(bindTimer)
    end
    bindTimer = setTimer(function()
        bindTimer = nil
        local bound = bindAllDoors()
        if bound == 0 and bindRetries < 15 then
            bindRetries = bindRetries + 1
            scheduleBind()
        end
    end, 800, 1)
end

local function playerNearDoor(player, element)
    if not isElement(player) or not isElement(element) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    for _, member in ipairs(getGroupMembers(element)) do
        if isElement(member) then
            local ox, oy, oz = getElementPosition(member)
            if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) <= MAX_DIST + 1.5 then
                return true
            end
        end
    end
    return false
end

local function handleLock(player, element)
    local def = getDoorDef(element)
    if not def then
        notify(player, "warning", "Puerta", "Puerta no configurada.")
        return
    end
    if not playerNearDoor(player, element) then
        notify(player, "warning", "Puerta", "Estás demasiado lejos.")
        return
    end
    if isLocked(element) then
        notify(player, "info", "Puerta", "Ya tiene el seguro puesto.")
        return
    end
    setGroupLocked(element, true)
    notify(player, "success", "Puerta", def.groupId and "Seguro puesto en la entrada." or "Seguro puesto.")
    triggerClientEvent(player, "mansion_guette:doorPlaySound", resourceRoot, element, "lock")
end

local function handlePassword(player, element, password)
    local def = getDoorDef(element)
    if not def then
        notify(player, "warning", "Puerta", "Puerta no configurada.")
        return false
    end
    if not playerNearDoor(player, element) then
        notify(player, "warning", "Puerta", "Estás demasiado lejos.")
        return false
    end
    if not isLocked(element) then
        notify(player, "info", "Puerta", "La puerta ya está abierta. Empújala.")
        return true
    end
    if isGuetteGuest and isGuetteGuest(player) then
        notify(player, "warning", "Acceso", "Usa «Abrir con llave» desde el target.")
        return false
    end
    if tostring(password or "") ~= getEffectivePassword(def) then
        notify(player, "warning", "Acceso", "Contraseña incorrecta.")
        triggerClientEvent(player, "mansion_guette:doorPasswordResult", resourceRoot, false, "Contraseña incorrecta")
        return false
    end

    setGroupLocked(element, false)
    notify(player, "success", "Acceso", def.groupId and "Entrada desbloqueada. Empuja las hojas." or "Puerta desbloqueada. Empújala para abrir.")
    triggerClientEvent(player, "mansion_guette:doorPasswordResult", resourceRoot, true, "Acceso concedido")
    triggerClientEvent(player, "mansion_guette:doorPlaySound", resourceRoot, element, "unlock")
    pcall(function()
        if exports.chat and exports.chat.me then
            exports.chat:me(player, "introduce la clave y abre la puerta.")
        end
    end)
    return true
end

local function handleKeyAccess(player, element)
    local def = getDoorDef(element)
    if not def then
        notify(player, "warning", "Puerta", "Puerta no configurada.")
        return false
    end
    if not isGuetteGuest or not isGuetteGuest(player) then
        notify(player, "warning", "Acceso", "No tienes llave de invitado.")
        return false
    end
    if not playerNearDoor(player, element) then
        notify(player, "warning", "Puerta", "Estás demasiado lejos.")
        return false
    end
    if not isLocked(element) then
        notify(player, "info", "Puerta", "La puerta ya está abierta. Empújala.")
        return true
    end

    setGroupLocked(element, false)
    notify(player, "success", "Acceso", def.groupId and "Entrada abierta con tu llave." or "Puerta abierta con tu llave.")
    triggerClientEvent(player, "mansion_guette:doorPlaySound", resourceRoot, element, "unlock")
    pcall(function()
        if exports.chat and exports.chat.me then
            exports.chat:me(player, "usa su llave y abre la puerta.")
        end
    end)
    return true
end

addEvent("mansion_guette:doorAction", true)
addEventHandler("mansion_guette:doorAction", root, function(action, element)
    if client ~= source then
        return
    end
    action = tostring(action or "")
    if action == "bloquear" then
        handleLock(client, element)
    end
end)

addEvent("mansion_guette:doorSubmitPassword", true)
addEventHandler("mansion_guette:doorSubmitPassword", root, function(element, password)
    if client ~= source then
        return
    end
    handlePassword(client, element, password)
end)

addEvent("mansion_guette:doorKeyAccess", true)
addEventHandler("mansion_guette:doorKeyAccess", root, function(element)
    if client ~= source then
        return
    end
    handleKeyAccess(client, element)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    scheduleBind()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isTimer(bindTimer) then
        killTimer(bindTimer)
        bindTimer = nil
    end
    doorByElement = {}
    doorDefById = {}
    groupElements = {}
end)
