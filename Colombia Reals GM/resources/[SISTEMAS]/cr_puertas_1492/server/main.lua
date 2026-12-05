--[[
  Seguro = puerta congelada (no se empuja).
  Sin seguro = descongelada, colisión normal; el jugador la abre empujándola.
]]

local cfg = ConfigPuertas1492 or {}
local MODEL_IDS = {}
do
    if type(cfg.modelIds) == "table" then
        for _, mid in ipairs(cfg.modelIds) do
            local n = tonumber(mid)
            if n then MODEL_IDS[n] = true end
        end
    end
    MODEL_IDS[tonumber(cfg.modelId) or 1492] = true
end
local PROFILE_ID = tostring(cfg.profileId or "puerta_1492"):lower()
local doors = {}
local ALLOWED_FACTIONS = {}
local RESTRICTED_ZONES = {}
local FACTION_ONLY_IN_ZONES = cfg.applyFactionOnlyInZones ~= false

local function buildFactionSet(list)
    local set = {}
    if type(list) ~= "table" then
        return set
    end
    for _, fac in ipairs(list) do
        local id = tonumber(fac)
        if id then set[id] = true end
    end
    if not next(set) then
        for fac, enabled in pairs(list) do
            local id = tonumber(fac)
            if id and (enabled == true or enabled == 1) then
                set[id] = true
            end
        end
    end
    return set
end

ALLOWED_FACTIONS = buildFactionSet(cfg.allowedFactions)

local function addRestrictedZone(zone)
    if type(zone) ~= "table" then
        return
    end
    zone._factions = buildFactionSet(zone.allowedFactions)
    if not next(zone._factions) then
        zone._factions = ALLOWED_FACTIONS
    end
    RESTRICTED_ZONES[#RESTRICTED_ZONES + 1] = zone
end

local function loadRestrictedZones()
    RESTRICTED_ZONES = {}
    if type(cfg.restrictedZones) == "table" then
        for _, zone in ipairs(cfg.restrictedZones) do
            addRestrictedZone(zone)
        end
    end
    local mapRes = getResourceFromName("carcel-celdas-la-modelo")
    if mapRes and getResourceState(mapRes) == "running" then
        local ok, zone = pcall(function()
            return exports["carcel-celdas-la-modelo"]:getDoorRestrictionZone()
        end)
        if ok and type(zone) == "table" then
            addRestrictedZone(zone)
        end
    end
end

loadRestrictedZones()

local function angleDeltaDeg(a, b)
    local d = (tonumber(a) or 0) - (tonumber(b) or 0)
    while d > 180 do d = d - 360 end
    while d < -180 do d = d + 360 end
    return math.abs(d)
end

local function getDoorZone(element)
    if not isElement(element) then
        return nil
    end
    local x, y, z = getElementPosition(element)
    local interior = getElementInterior(element)
    local dimension = getElementDimension(element)
    for _, zone in ipairs(RESTRICTED_ZONES) do
        if interior == (tonumber(zone.interior) or 0)
            and dimension == (tonumber(zone.dimension) or 0)
            and x >= (tonumber(zone.minX) or -math.huge)
            and x <= (tonumber(zone.maxX) or math.huge)
            and y >= (tonumber(zone.minY) or -math.huge)
            and y <= (tonumber(zone.maxY) or math.huge)
            and z >= (tonumber(zone.minZ) or -math.huge)
            and z <= (tonumber(zone.maxZ) or math.huge) then
            return zone
        end
    end
    return nil
end

local function doorRequiresFaction(element)
    if not FACTION_ONLY_IN_ZONES then
        return next(ALLOWED_FACTIONS) ~= nil
    end
    return getDoorZone(element) ~= nil
end

local function isDoorModel(model)
    return MODEL_IDS[tonumber(model) or -1] == true
end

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
        end
        return
    end
    outputChatBox(msg, player, 255, 220, 120)
end

local function hasAllowedFaction(player, zone)
    local facSet = zone and zone._factions or ALLOWED_FACTIONS
    if not next(facSet) then
        return true
    end
    if not (exports.factions and exports.factions.isPlayerInFaction) then
        return false
    end
    for facID in pairs(facSet) do
        if exports.factions:isPlayerInFaction(player, facID) then
            return true
        end
    end
    return false
end

local function playerHasCeldasAccess(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    local groups = cfg.allowedAclGroups
    if type(groups) == "table" and #groups > 0 then
        local account = getPlayerAccount(player)
        if account and not isGuestAccount(account) then
            local accName = getAccountName(account)
            for _, groupName in ipairs(groups) do
                local group = aclGetGroup(groupName)
                if group and isObjectInACLGroup("user." .. accName, group) then
                    return true
                end
            end
        end
    end
    return hasAllowedFaction(player, nil)
end

local function syncPlayerCeldasAccess(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local allowed = playerHasCeldasAccess(player)
    if getElementData(player, "puerta1492:celdasAccess") ~= allowed then
        setElementData(player, "puerta1492:celdasAccess", allowed, true)
    end
end

local function syncAllPlayersCeldasAccess()
    for _, player in ipairs(getElementsByType("player")) do
        syncPlayerCeldasAccess(player)
    end
end

local function playerOwnsCellDoor(player, element)
    if not isElement(player) or not isElement(element) then
        return false
    end
    local playerCell = getElementData(player, "arrestos:celdaId")
    local doorCell = getElementData(element, "puerta1492:cellId")
    return playerCell and doorCell and playerCell == doorCell
end

local function canUseDoor(player, element)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if element and doorRequiresFaction(element) then
        if playerHasCeldasAccess(player) then
            return true
        end
        return playerOwnsCellDoor(player, element)
    end
    if element and not doorRequiresFaction(element) then
        return true
    end
    return playerHasCeldasAccess(player)
end

local function inmateNearOwnDoor(element, radius)
    if not isElement(element) then
        return false
    end
    local doorCell = getElementData(element, "puerta1492:cellId")
    if not doorCell then
        return false
    end
    local ox, oy, oz = getElementPosition(element)
    for _, p in ipairs(getElementsWithinRange(ox, oy, oz, radius or 8, "player", getElementInterior(element), getElementDimension(element))) do
        if getElementData(p, "arrestos:celdaId") == doorCell then
            return true
        end
    end
    return false
end

local function factionNearDoor(element, radius)
    if not isElement(element) then
        return false
    end
    local zone = getDoorZone(element)
    local ox, oy, oz = getElementPosition(element)
    for _, p in ipairs(getElementsWithinRange(ox, oy, oz, radius or 8, "player", getElementInterior(element), getElementDimension(element))) do
        if hasAllowedFaction(p, zone) then
            return true
        end
    end
    return false
end

local function isDoorElement(element)
    return isElement(element)
        and getElementType(element) == "object"
        and isDoorModel(getElementModel(element))
end

local function getDoorState(element)
    return getElementData(element, "puerta1492:locked") == true
end

local function setLockedState(element, locked)
    setElementData(element, "puerta1492:locked", locked == true, true)
end

local function stopDoorMove(element)
    if isElement(element) then
        pcall(function()
            stopObject(element)
        end)
    end
end

local function applyDoorPhysics(element)
    if not isDoorElement(element) then
        return
    end

    local meta = doors[element]
    local locked = getDoorState(element)

    setElementCollisionsEnabled(element, true)
    setObjectBreakable(element, false)

    if locked then
        stopDoorMove(element)
        if meta and cfg.resetRotationOnLock ~= false then
            setElementRotation(element, meta.rx, meta.ry, meta.rz)
        end
        setElementFrozen(element, true)
    else
        setElementFrozen(element, false)
    end
end

function isDoorLocked(element)
    if not isDoorElement(element) then
        return nil
    end
    return getDoorState(element)
end

function setDoorLocked(element, locked)
    if not isDoorElement(element) then
        return false
    end
    setLockedState(element, locked == true)
    applyDoorPhysics(element)
    return true
end

local function getTargetOptions()
    return {
        { id = "bloquear", label = "Poner seguro", description = "Bloquea la puerta en su sitio", icon = "icon_close_action" },
        { id = "desbloquear", label = "Quitar seguro", description = "Permite empujar la puerta", icon = "icon_chevron" },
        { id = "cerrar", label = "Cerrar menú", description = "Cerrar este menú", icon = "icon_close_action", danger = true },
    }
end

local function registerTargetProfile()
    local targetRes = getResourceFromName("cr_target")
    if not targetRes or getResourceState(targetRes) ~= "running" then
        return false
    end
    if exports.cr_target and exports.cr_target.registerTargetProfile then
        exports.cr_target:registerTargetProfile(PROFILE_ID, {
            label = "Puerta",
            subtitle = "Seguro / sin seguro",
            headerIcon = "icon_info",
            parentModelId = tonumber(cfg.modelId) or 1492,
            maxDistance = cfg.maxDistance or 4.0,
            options = getTargetOptions(),
        })
        return true
    end
    return false
end

local function bindDoor(element)
    if not isDoorElement(element) or doors[element] then
        return
    end

    local rx, ry, rz = getElementRotation(element)
    local x, y, z = getElementPosition(element)
    local zone = getDoorZone(element)
    local cellId = nil
    if zone then
        local mapRes = getResourceFromName("carcel-celdas-la-modelo")
        if mapRes and getResourceState(mapRes) == "running" then
            local ok, cid = pcall(function()
                return exports["carcel-celdas-la-modelo"]:getCellIdAtPosition(
                    x, y, z, getElementInterior(element), getElementDimension(element)
                )
            end)
            if ok then
                cellId = cid
            end
        end
        setElementData(element, "puerta1492:cellId", cellId or false, true)
    end

    doors[element] = {
        rx = rx,
        ry = ry,
        rz = rz,
        restricted = zone ~= nil,
        zoneId = zone and zone.id or nil,
        cellId = cellId,
    }

    if getElementData(element, "puerta1492:locked") == nil then
        local lockedDefault = cfg.defaultLocked == true
        if zone and zone.defaultLocked == true then
            lockedDefault = true
        end
        setLockedState(element, lockedDefault)
    end

    setElementData(element, "puerta1492:restricted", zone ~= nil, true)
    applyDoorPhysics(element)

    setElementData(element, "crp_target:profile", PROFILE_ID, true)
    if exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(element, PROFILE_ID)
    end
end

local function unbindDoor(element)
    doors[element] = nil
end

local function scanAllDoors()
    for _, obj in ipairs(getElementsByType("object", root)) do
        bindDoor(obj)
    end
end

local function playDoorSoundAt(element, soundType)
    if not isElement(element) then
        return
    end
    local x, y, z = getElementPosition(element)
    triggerClientEvent(
        root, "cr_puertas_1492:playSound", resourceRoot,
        x, y, z, getElementInterior(element), getElementDimension(element), soundType
    )
end

local function handleDoorAction(player, element, optionId)
    if not canUseDoor(player, element) then
        notify(player, "warning", "Puerta", "Solo personal de Policía o Cárcel puede usar el seguro.")
        return
    end
    if not isDoorElement(element) then
        notify(player, "warning", "Puerta", "Objeto inválido.")
        return
    end

    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(element)
    if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > (tonumber(cfg.maxDistance) or 4) + 1.5 then
        notify(player, "warning", "Puerta", "Estás demasiado lejos.")
        return
    end

    if not doors[element] then
        bindDoor(element)
    end

    local locked = getDoorState(element)

    if optionId == "bloquear" then
        if locked then
            notify(player, "info", "Puerta", "La puerta ya tiene el seguro.")
            return
        end
        setLockedState(element, true)
        applyDoorPhysics(element)
        playDoorSoundAt(element, "lock")
        notify(player, "success", "Puerta", "Seguro puesto.")
        pcall(function()
            if exports.chat and exports.chat.me then
                exports.chat:me(player, "pone el seguro en la puerta.")
            end
        end)
        return
    end

    if optionId == "desbloquear" then
        if not locked then
            notify(player, "info", "Puerta", "La puerta ya está sin seguro.")
            return
        end
        setLockedState(element, false)
        applyDoorPhysics(element)
        playDoorSoundAt(element, "unlock")
        notify(player, "success", "Puerta", "Seguro quitado. Empuja la puerta para abrirla.")
        pcall(function()
            if exports.chat and exports.chat.me then
                exports.chat:me(player, "quita el seguro de la puerta.")
            end
        end)
    end
end

addEvent("cr_puertas_1492:action", true)
addEventHandler("cr_puertas_1492:action", root, function(optionId, element)
    handleDoorAction(client, element, tostring(optionId or ""))
end)

addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    if tostring(profileId or ""):lower() ~= PROFILE_ID then
        return
    end
    if optionId == "cerrar" then
        return
    end
    handleDoorAction(client, element, tostring(optionId or ""))
end)

local function startPushGuard()
    if cfg.restrictPushInZones == false or #RESTRICTED_ZONES == 0 then
        return
    end
    local interval = tonumber(cfg.pushGuardIntervalMs) or 350
    local radius = tonumber(cfg.pushGuardRadius) or 8
    local tol = tonumber(cfg.pushRotationToleranceDeg) or 1.5

    setTimer(function()
        for element, meta in pairs(doors) do
            if isElement(element) and meta.restricted and not getDoorState(element) then
                local _, _, rz = getElementRotation(element)
                if angleDeltaDeg(rz, meta.rz) > tol
                    and not factionNearDoor(element, radius)
                    and not inmateNearOwnDoor(element, radius) then
                    stopDoorMove(element)
                    setLockedState(element, true)
                    applyDoorPhysics(element)
                end
            end
        end
    end, interval, 0)
end

local function scheduleSyncCeldasAccess(player)
    if not isElement(player) then
        return
    end
    setTimer(function()
        if isElement(player) then
            syncPlayerCeldasAccess(player)
        end
    end, 400, 1)
end

addEventHandler("onCharacterLogin", root, function()
    scheduleSyncCeldasAccess(source)
end)

addEventHandler("faction:join", root, function()
    scheduleSyncCeldasAccess(source)
end)

addEventHandler("faction:leave", root, function()
    scheduleSyncCeldasAccess(source)
end)

addEventHandler("onCharacterLogout", root, function()
    if isElement(source) then
        setElementData(source, "puerta1492:celdasAccess", false, true)
    end
end)

addEventHandler("onResourceStart", root, function(res)
    if res == getResourceFromName("factions") then
        setTimer(syncAllPlayersCeldasAccess, 500, 1)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    loadRestrictedZones()
    registerTargetProfile()
    scanAllDoors()
    startPushGuard()
    syncAllPlayersCeldasAccess()
    local count, restricted = 0, 0
    for _, meta in pairs(doors) do
        count = count + 1
        if meta.restricted then
            restricted = restricted + 1
        end
    end
    outputDebugString(
        "[cr_puertas_1492] " .. count .. " puertas (" .. restricted .. " restringidas, zonas=" .. #RESTRICTED_ZONES .. ").",
        3
    )
end)

addEventHandler("onResourceStart", root, function(res)
    if res ~= getResourceFromName("carcel-celdas-la-modelo") then
        return
    end
    loadRestrictedZones()
    for _, obj in ipairs(getElementsByType("object", root)) do
        if isDoorElement(obj) then
            unbindDoor(obj)
            bindDoor(obj)
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    doors = {}
end)

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) == "object" then
        unbindDoor(source)
    end
end)

addEventHandler("onElementStreamIn", root, function()
    if getElementType(source) == "object" and isDoorModel(getElementModel(source)) then
        bindDoor(source)
    end
end)

addEventHandler("onElementStreamOut", root, function()
    if getElementType(source) == "object" then
        unbindDoor(source)
    end
end)
