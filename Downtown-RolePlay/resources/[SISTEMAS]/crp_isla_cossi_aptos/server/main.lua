local pendingSales = {} -- buyerPlayer -> { floor, price, sellerCharID }
local playerActionLock = {} -- [player] = tickUntil

local function tryPlayerAction(player, cooldownMs)
    if not isElement(player) then
        return false
    end
    local now = getTickCount()
    local untilTick = playerActionLock[player] or 0
    if now < untilTick then
        return false
    end
    playerActionLock[player] = now + (cooldownMs or 1200)
    return true
end

local elevExportCache = { tick = 0, map = nil }

local function elevRes()
    local res = getResourceFromName("crp_isla_cossi_ascensor")
    if res and getResourceState(res) == "running" then
        return res
    end
    return nil
end

local function elevHasExport(fnName)
    local res = elevRes()
    if not res then
        return false
    end
    local now = getTickCount()
    if not elevExportCache.map or (now - elevExportCache.tick) > 5000 then
        elevExportCache.map = {}
        elevExportCache.tick = now
        local list = getResourceExportedFunctions(res)
        if type(list) == "table" then
            for _, name in ipairs(list) do
                elevExportCache.map[tostring(name)] = true
            end
        end
    end
    return elevExportCache.map[fnName] == true
end

local function elevCall(fnName, ...)
    local res = elevRes()
    if not res then
        return false, "Ascensor no disponible."
    end
    if not elevHasExport(fnName) then
        return false, "Export no disponible: " .. tostring(fnName)
    end
    return call(res, fnName, ...)
end

-- Sin exports: MTA loguea ERROR aunque uses pcall si el export no existe.
local function isPlayerOnCabSafe(player)
    if not isElement(player) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    for _, obj in ipairs(getElementsByType("object")) do
        if getElementModel(obj) == 14824 then
            local ex, ey, ez = getElementPosition(obj)
            if getDistanceBetweenPoints2D(px, py, ex, ey) <= 2.8 and math.abs(pz - ez) <= 2.2 then
                return true
            end
        end
    end
    return false
end

local function getPlayerFloorSafe(player)
    if not isElement(player) then
        return nil
    end
    local px, py, pz = getElementPosition(player)
    local bestLabel, bestDist
    local zTol = tonumber(AptosCfg.floorZTolerance) or 4.0
    local radius = (tonumber(AptosCfg.shaftRadius) or 4.5) + 2.0
    for label, pos in pairs(AptosCfg.floors or {}) do
        local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
        if x and math.abs(pz - z) <= zTol then
            local d = getDistanceBetweenPoints2D(px, py, x, y)
            if d <= radius and (not bestDist or d < bestDist) then
                bestDist = d
                bestLabel = tostring(label)
            end
        end
    end
    return bestLabel
end

local function getCharID(player)
    if not isElement(player) then
        return 0
    end
    return tonumber(exports.players:getCharacterID(player)) or 0
end

local function getCharName(characterID)
    characterID = tonumber(characterID) or 0
    if characterID <= 0 then
        return "Libre"
    end
    local name = exports.players:getCharacterName(characterID)
    return name or ("ID " .. characterID)
end

local function findPlayerByQuery(query)
    query = tostring(query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if query == "" then
        return nil
    end
    local asId = tonumber(query)
    if asId then
        for _, p in ipairs(getElementsByType("player")) do
            if tonumber(getElementData(p, "playerid")) == asId
                or tonumber(getElementData(p, "id")) == asId
                or tonumber(getElementData(p, "playerID")) == asId then
                return p
            end
        end
    end
    for _, p in ipairs(getElementsByType("player")) do
        local name = getPlayerName(p):gsub("_", " "):lower()
        if name == query or name:find(query, 1, true) then
            return p
        end
    end
    return nil
end

local function isBuildingOwner(player)
    local id = getCharID(player)
    if id <= 0 then
        return false
    end
    local b = AptosDB_getBuilding()
    if b.ownerCharacterID > 0 and b.ownerCharacterID == id then
        return true
    end
    return AptosDB_isBuildingManager(id)
end

local function isPrimaryBuildingOwner(player)
    local id = getCharID(player)
    if id <= 0 then
        return false
    end
    local b = AptosDB_getBuilding()
    return b.ownerCharacterID > 0 and b.ownerCharacterID == id
end

local function isApartmentOwner(player, floor)
    local apt = AptosDB_getApartment(floor)
    if not apt then
        return false
    end
    local id = getCharID(player)
    return id > 0 and apt.owner_characterID == id
end

local function canBypassLock(player, floor)
    if isBuildingOwner(player) then
        return true
    end
    if isApartmentOwner(player, floor) then
        return true
    end
    return false
end

local function floorNeedsPassword(floor)
    if AptosShared.isPublicFloor(floor) then
        return false
    end
    if not AptosShared.isApartmentFloor(floor) then
        return false
    end
    local apt = AptosDB_getApartment(floor)
    if not apt then
        return true
    end
    -- Apartamento con dueño y clave configurada
    if apt.owner_characterID > 0 and apt.password_hash ~= "" then
        return true
    end
    -- Con dueño sin clave: solo dueño/edificio
    if apt.owner_characterID > 0 then
        return true
    end
    -- Libre: solo dueño del edificio abre puertas
    return true
end

local function canOpenDoors(player, floor, password)
    floor = AptosShared.parseFloor(floor) or tostring(floor or "")
    if AptosShared.isPublicFloor(floor) then
        return true, "public"
    end
    if canBypassLock(player, floor) then
        return true, "owner"
    end
    local apt = AptosDB_getApartment(floor)
    if not apt then
        return false, "Piso no disponible."
    end
    if apt.owner_characterID <= 0 then
        return false, "Apartamento sin asignar. Solo el dueño del edificio puede abrir."
    end
    if apt.password_hash == "" then
        return false, "El inquilino aún no configuró la contraseña."
    end
    if password and AptosDB_checkPassword(floor, password) then
        return true, "password"
    end
    return false, "Contraseña incorrecta."
end

local function buildClientSnapshot(player)
    local b = AptosDB_getBuilding()
    local list = {}
    for _, floor in ipairs(AptosCfg.apartmentFloors or {}) do
        local apt = AptosDB_getApartment(floor)
        if apt then
            list[#list + 1] = {
                floor = floor,
                label = AptosShared.displayFloor(floor),
                ownerID = apt.owner_characterID,
                ownerName = getCharName(apt.owner_characterID),
                price = apt.price,
                forSale = apt.for_sale == 1,
                hasPassword = apt.password_hash ~= "",
                isMine = isApartmentOwner(player, floor),
            }
        end
    end
    local managers = {}
    for _, mid in ipairs(AptosDB_getBuildingManagers()) do
        managers[#managers + 1] = {
            id = mid,
            name = getCharName(mid),
        }
    end
    return {
        buildingName = AptosCfg.buildingName,
        buildingOwnerID = b.ownerCharacterID,
        buildingOwnerName = getCharName(b.ownerCharacterID),
        buildingManagers = managers,
        isBuildingOwner = isBuildingOwner(player),
        isPrimaryBuildingOwner = isPrimaryBuildingOwner(player),
        myCharID = getCharID(player),
        apartments = list,
        floors = AptosShared.getFloorOrder(),
    }
end

local function notify(player, msg, r, g, b)
    if isElement(player) then
        outputChatBox(msg, player, r or 120, g or 220, b or 120)
    end
end

function Aptos_canOpenDoors(player, floor, password)
    return canOpenDoors(player, floor, password)
end

local function requestTripWithAccess(player, destLabel, password)
    destLabel = AptosShared.parseFloor(destLabel)
    if not destLabel then
        return false, "Piso inválido."
    end

    if not elevRes() then
        return false, "Ascensor no disponible."
    end

    local allowOpen, reason = canOpenDoors(player, destLabel, password)
    local openDoors = allowOpen == true

    local ok, err = elevCall("requestElevatorTrip", player, destLabel, {
        openDoors = openDoors,
    })
    if not ok then
        return false, err or "No se pudo llamar al ascensor."
    end

    if openDoors then
        if err == "queued" or err == "queued_pickup" then
            return true, "En cola: te recogerá en " .. AptosShared.displayFloor(destLabel) .. "."
        end
        if err == "already_here" then
            return true, "Ascensor en " .. AptosShared.displayFloor(destLabel) .. "."
        end
        return true, "Ascensor en camino. Puertas se abrirán en " .. AptosShared.displayFloor(destLabel) .. "."
    end
    if reason == "Contraseña incorrecta." or reason == "El inquilino aún no configuró la contraseña." then
        return true, "Viaje/llamada aceptada, pero las puertas NO se abrirán sin la clave correcta."
    end
    if err == "queued" or err == "queued_pickup" then
        return true, "En cola hacia " .. AptosShared.displayFloor(destLabel) .. " (puertas bloqueadas sin clave)."
    end
    return true, "Viaje aceptado. Puertas bloqueadas en destino (" .. tostring(reason) .. ")."
end

addEvent("crp_isla_cossi_aptos:requestPanel", true)
addEventHandler("crp_isla_cossi_aptos:requestPanel", root, function(mode, floorHint)
    local player = client
    if not isElement(player) then
        return
    end
    mode = tostring(mode or "elevator")
    local snap = buildClientSnapshot(player)
    snap.currentFloor = AptosShared.parseFloor(floorHint) or getPlayerFloorSafe(player)
    local onCab = isPlayerOnCabSafe(player)
    snap.onCab = onCab
    if mode ~= "owner" then
        mode = onCab and "elevator" or "call"
    end
    triggerClientEvent(player, "crp_isla_cossi_aptos:openPanel", player, mode, snap)
end)

addEvent("crp_isla_cossi_aptos:requestTrip", true)
addEventHandler("crp_isla_cossi_aptos:requestTrip", root, function(floor, password)
    local player = client
    if not isElement(player) then
        return
    end
    if not tryPlayerAction(player, 1500) then
        return
    end
    local ok, msg = requestTripWithAccess(player, floor, password)
    notify(player, msg, ok and 120 or 255, ok and 220 or 80, ok and 120 or 80)
    triggerClientEvent(player, "crp_isla_cossi_aptos:tripResult", player, ok, msg, AptosShared.parseFloor(floor))
end)

addEvent("crp_isla_cossi_aptos:openDoorsHere", true)
addEventHandler("crp_isla_cossi_aptos:openDoorsHere", root, function(floor, password)
    local player = client
    if not isElement(player) then
        return
    end
    if not tryPlayerAction(player, 1500) then
        return
    end
    floor = AptosShared.parseFloor(floor)
    if not floor then
        notify(player, "Piso inválido.", 255, 80, 80)
        return
    end

    local pos = (AptosCfg.floors or {})[floor]
    if type(pos) == "table" then
        local px, py, pz = getElementPosition(player)
        local radius = tonumber(AptosCfg.shaftRadius) or 3.2
        local zTol = tonumber(AptosCfg.floorZTolerance) or 3.5
        if getDistanceBetweenPoints2D(px, py, pos.x, pos.y) > (radius + 2.5)
            or math.abs(pz - pos.z) > zTol then
            notify(player, "Debes estar frente al ascensor de ese piso.", 255, 80, 80)
            return
        end
    end

    local allow, reason = canOpenDoors(player, floor, password)
    if not allow then
        notify(player, reason or "Acceso denegado.", 255, 80, 80)
        triggerClientEvent(player, "crp_isla_cossi_aptos:doorResult", player, false, reason)
        return
    end

    local ok, code = elevCall("openElevatorDoors", floor)
    if ok then
        notify(player, "Puertas abiertas en " .. AptosShared.displayFloor(floor) .. ".", 120, 220, 120)
        triggerClientEvent(player, "crp_isla_cossi_aptos:doorResult", player, true, "ok")
        return
    end

    if code == "cabina_ausente" then
        notify(player, "El ascensor no está en este piso. Usa «Llamar ascensor».", 255, 200, 80)
    else
        notify(player, "No se pudieron abrir las puertas.", 255, 80, 80)
    end
    triggerClientEvent(player, "crp_isla_cossi_aptos:doorResult", player, false, tostring(code or "fail"))
end)

addEvent("crp_isla_cossi_aptos:claimBuilding", true)
addEventHandler("crp_isla_cossi_aptos:claimBuilding", root, function()
    local player = client
    if not isElement(player) then
        return
    end
    local charID = getCharID(player)
    if charID <= 0 then
        notify(player, "Personaje inválido.", 255, 80, 80)
        return
    end
    local b = AptosDB_getBuilding()
    if b.ownerCharacterID > 0 then
        notify(player, "El edificio ya tiene dueño: " .. getCharName(b.ownerCharacterID), 255, 200, 80)
        return
    end
    if AptosDB_setBuildingOwner(charID) then
        notify(player, "Ahora eres dueño de " .. AptosCfg.buildingName .. ".", 120, 220, 120)
        triggerClientEvent(player, "crp_isla_cossi_aptos:openPanel", player, "owner", buildClientSnapshot(player))
    else
        notify(player, "No se pudo reclamar el edificio.", 255, 80, 80)
    end
end)

local function addBuildingManagerForPlayer(player, targetQuery)
    if not isElement(player) or not isPrimaryBuildingOwner(player) then
        notify(player, "Solo el dueño principal puede agregar co-dueños.", 255, 80, 80)
        return
    end
    local targetPlayer = findPlayerByQuery(targetQuery)
    if not isElement(targetPlayer) then
        notify(player, "Jugador inválido (ID o nombre en línea).", 255, 80, 80)
        return
    end
    if targetPlayer == player then
        notify(player, "Ya eres el dueño principal.", 255, 200, 80)
        return
    end
    local targetID = getCharID(targetPlayer)
    if targetID <= 0 then
        notify(player, "Personaje destino inválido.", 255, 80, 80)
        return
    end
    local ok, err = AptosDB_addBuildingManager(targetID)
    if not ok then
        if err == "primary" then
            notify(player, "Esa persona ya es la dueña principal.", 255, 200, 80)
        elseif err == "exists" then
            notify(player, "Esa persona ya es co-dueña.", 255, 200, 80)
        elseif err == "limit" then
            notify(player, "Límite de co-dueños alcanzado.", 255, 200, 80)
        else
            notify(player, "No se pudo agregar co-dueño.", 255, 80, 80)
        end
        return
    end
    notify(player, getPlayerName(targetPlayer):gsub("_", " ") .. " ahora es co-dueña del edificio.", 120, 220, 120)
    notify(targetPlayer, "Ahora eres co-dueña de " .. AptosCfg.buildingName .. ". Usa /" .. AptosCfg.ownerCommand .. ".", 120, 220, 120)
    triggerClientEvent(player, "crp_isla_cossi_aptos:openPanel", player, "owner", buildClientSnapshot(player))
end

addEvent("crp_isla_cossi_aptos:addBuildingManager", true)
addEventHandler("crp_isla_cossi_aptos:addBuildingManager", root, function(targetQuery)
    addBuildingManagerForPlayer(client, targetQuery)
end)

addEvent("crp_isla_cossi_aptos:removeBuildingManager", true)
addEventHandler("crp_isla_cossi_aptos:removeBuildingManager", root, function(managerID)
    local player = client
    if not isElement(player) or not isPrimaryBuildingOwner(player) then
        return
    end
    managerID = tonumber(managerID) or 0
    if managerID <= 0 then
        return
    end
    if AptosDB_removeBuildingManager(managerID) then
        notify(player, "Co-dueño removido.", 120, 220, 120)
        triggerClientEvent(player, "crp_isla_cossi_aptos:openPanel", player, "owner", buildClientSnapshot(player))
    end
end)

addEvent("crp_isla_cossi_aptos:sellApartment", true)
addEventHandler("crp_isla_cossi_aptos:sellApartment", root, function(floor, targetQuery, price)
    local player = client
    if not isElement(player) then
        return
    end
    if not isBuildingOwner(player) then
        notify(player, "Solo el dueño del edificio puede vender.", 255, 80, 80)
        return
    end
    floor = AptosShared.parseFloor(floor)
    if not AptosShared.isApartmentFloor(floor) then
        notify(player, "Piso no vendible.", 255, 80, 80)
        return
    end

    local targetPlayer = nil
    if isElement(targetQuery) and getElementType(targetQuery) == "player" then
        targetPlayer = targetQuery
    else
        targetPlayer = findPlayerByQuery(targetQuery)
    end
    if not isElement(targetPlayer) then
        notify(player, "Jugador destino inválido (ID o nombre).", 255, 80, 80)
        return
    end
    if targetPlayer == player then
        notify(player, "No puedes vendértelo a ti mismo.", 255, 200, 80)
        return
    end

    price = math.floor(tonumber(price) or 0)
    if price < 0 then
        notify(player, "Precio inválido.", 255, 80, 80)
        return
    end
    local apt = AptosDB_getApartment(floor)
    if not apt then
        notify(player, "Apartamento no encontrado.", 255, 80, 80)
        return
    end
    if apt.owner_characterID > 0 then
        notify(player, "Ese piso ya tiene inquilino. Primero recupéralo.", 255, 200, 80)
        return
    end

    pendingSales[targetPlayer] = {
        floor = floor,
        price = price,
        seller = player,
        sellerCharID = getCharID(player),
        expires = getTickCount() + 60000,
    }
    notify(player, "Oferta enviada a " .. getPlayerName(targetPlayer):gsub("_", " ") .. ".", 120, 220, 120)
    triggerClientEvent(targetPlayer, "crp_isla_cossi_aptos:buyOffer", targetPlayer, {
        floor = floor,
        label = AptosShared.displayFloor(floor),
        price = price,
        sellerName = getPlayerName(player):gsub("_", " "),
        buildingName = AptosCfg.buildingName,
    })
end)

addEvent("crp_isla_cossi_aptos:acceptBuy", true)
addEventHandler("crp_isla_cossi_aptos:acceptBuy", root, function(accepted)
    local player = client
    if not isElement(player) then
        return
    end
    local offer = pendingSales[player]
    pendingSales[player] = nil
    if not offer then
        notify(player, "No hay oferta pendiente.", 255, 200, 80)
        return
    end
    if getTickCount() > (offer.expires or 0) then
        notify(player, "La oferta expiró.", 255, 200, 80)
        return
    end
    if not accepted then
        if isElement(offer.seller) then
            notify(offer.seller, getPlayerName(player):gsub("_", " ") .. " rechazó la oferta.", 255, 200, 80)
        end
        notify(player, "Oferta rechazada.", 255, 200, 80)
        return
    end

    local buyerID = getCharID(player)
    if buyerID <= 0 then
        notify(player, "Personaje inválido.", 255, 80, 80)
        return
    end
    if offer.price > 0 then
        local money = exports.players:getMoney(player)
        if (tonumber(money) or 0) < offer.price then
            notify(player, "No tienes dinero suficiente ($" .. offer.price .. ").", 255, 80, 80)
            if isElement(offer.seller) then
                notify(offer.seller, "La compra falló: sin fondos.", 255, 80, 80)
            end
            return
        end
        if not exports.players:takeMoney(player, offer.price) then
            notify(player, "No se pudo cobrar el dinero.", 255, 80, 80)
            return
        end
        if isElement(offer.seller) then
            exports.players:giveMoney(offer.seller, offer.price)
        end
    end

    if not AptosDB_setApartmentOwner(offer.floor, buyerID, offer.price, 0) then
        if offer.price > 0 then
            exports.players:giveMoney(player, offer.price)
            if isElement(offer.seller) then
                exports.players:takeMoney(offer.seller, offer.price)
            end
        end
        notify(player, "Error al asignar el apartamento.", 255, 80, 80)
        return
    end

    notify(player, "Compraste " .. AptosShared.displayFloor(offer.floor) .. ". Usa /" .. AptosCfg.passwordCommand .. " para poner tu clave.", 120, 220, 120)
    if isElement(offer.seller) then
        notify(offer.seller, "Venta OK: " .. AptosShared.displayFloor(offer.floor) .. " → " .. getPlayerName(player):gsub("_", " "), 120, 220, 120)
        triggerClientEvent(offer.seller, "crp_isla_cossi_aptos:openPanel", offer.seller, "owner", buildClientSnapshot(offer.seller))
    end
end)

addEvent("crp_isla_cossi_aptos:reclaimApartment", true)
addEventHandler("crp_isla_cossi_aptos:reclaimApartment", root, function(floor)
    local player = client
    if not isElement(player) or not isBuildingOwner(player) then
        return
    end
    floor = AptosShared.parseFloor(floor)
    if not AptosShared.isApartmentFloor(floor) then
        return
    end
    local price = tonumber(AptosCfg.defaultSalePrice) or 250000
    if AptosDB_setApartmentOwner(floor, 0, price, 1) then
        AptosDB_setPassword(floor, "")
        notify(player, AptosShared.displayFloor(floor) .. " recuperado y libre.", 120, 220, 120)
        triggerClientEvent(player, "crp_isla_cossi_aptos:openPanel", player, "owner", buildClientSnapshot(player))
    end
end)

addEvent("crp_isla_cossi_aptos:setPassword", true)
addEventHandler("crp_isla_cossi_aptos:setPassword", root, function(floor, password)
    local player = client
    if not isElement(player) then
        return
    end
    floor = AptosShared.parseFloor(floor)
    if not isApartmentOwner(player, floor) and not isBuildingOwner(player) then
        notify(player, "No eres dueño de ese apartamento.", 255, 80, 80)
        return
    end
    password = tostring(password or "")
    local minL = tonumber(AptosCfg.minPasswordLen) or 4
    local maxL = tonumber(AptosCfg.maxPasswordLen) or 24
    if #password < minL or #password > maxL then
        notify(player, "La clave debe tener entre " .. minL .. " y " .. maxL .. " caracteres.", 255, 200, 80)
        return
    end
    if AptosDB_setPassword(floor, password) then
        notify(player, "Contraseña actualizada para " .. AptosShared.displayFloor(floor) .. ".", 120, 220, 120)
    else
        notify(player, "No se pudo guardar la contraseña.", 255, 80, 80)
    end
end)

addCommandHandler(AptosCfg.ownerCommand or "edificio", function(player, _, sub, targetQuery)
    if not isElement(player) then
        return
    end
    sub = tostring(sub or ""):lower()
    if sub == "codueño" or sub == "codueno" or sub == "coowner" then
        if not isPrimaryBuildingOwner(player) then
            notify(player, "Solo el dueño principal puede agregar co-dueños.", 255, 80, 80)
            return
        end
        if not targetQuery or targetQuery == "" then
            notify(player, "Uso: /" .. (AptosCfg.ownerCommand or "edificio") .. " codueño [ID o nombre]", 255, 200, 80)
            return
        end
        addBuildingManagerForPlayer(player, targetQuery)
        return
    end
    triggerClientEvent(player, "crp_isla_cossi_aptos:openPanel", player, "owner", buildClientSnapshot(player))
end)

addCommandHandler(AptosCfg.passwordCommand or "aptoclave", function(player, _, floor, ...)
    if not isElement(player) then
        return
    end
    floor = AptosShared.parseFloor(floor)
    local password = table.concat({ ... }, " ")
    if not floor or password == "" then
        notify(player, "Uso: /" .. AptosCfg.passwordCommand .. " [piso] [nueva_clave]", 255, 200, 80)
        return
    end
    if not isApartmentOwner(player, floor) and not isBuildingOwner(player) then
        notify(player, "No eres dueño de ese apartamento.", 255, 80, 80)
        return
    end
    local minL = tonumber(AptosCfg.minPasswordLen) or 4
    local maxL = tonumber(AptosCfg.maxPasswordLen) or 24
    if #password < minL or #password > maxL then
        notify(player, "La clave debe tener entre " .. minL .. " y " .. maxL .. " caracteres.", 255, 200, 80)
        return
    end
    if AptosDB_setPassword(floor, password) then
        notify(player, "Contraseña actualizada para " .. AptosShared.displayFloor(floor) .. ".", 120, 220, 120)
    else
        notify(player, "No se pudo guardar la contraseña.", 255, 80, 80)
    end
end)

-- /ascensor piso [clave]
addCommandHandler("ascensor", function(player, _, floorArg, ...)
    if not isElement(player) then
        return
    end
    local password = table.concat({ ... }, " ")
    if not floorArg then
        notify(player, "Uso: /ascensor [pb|1-19|oficinas] [clave]", 255, 200, 80)
        notify(player, "En PB también puedes usar E frente al ascensor.", 180, 200, 220)
        return
    end
    local ok, msg = requestTripWithAccess(player, floorArg, password)
    notify(player, msg, ok and 120 or 255, ok and 220 or 80, ok and 120 or 80)
end)

addCommandHandler("asensor", function(player, _, floorArg, ...)
    local password = table.concat({ ... }, " ")
    local ok, msg = requestTripWithAccess(player, floorArg, password)
    if not floorArg then
        notify(player, "Uso: /ascensor [pb|1-19|oficinas] [clave]", 255, 200, 80)
        return
    end
    notify(player, msg, ok and 120 or 255, ok and 220 or 80, ok and 120 or 80)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    AptosDB_load()
    outputDebugString("[crp_isla_cossi_aptos] Sistema de apartamentos cargado.", 3)
end)

-- Campana al llegar el ascensor
addEvent("crp_isla_cossi_ascensor:arrived")
addEventHandler("crp_isla_cossi_ascensor:arrived", root, function(player, destLabel, ok)
    if ok and isElement(player) then
        triggerClientEvent(player, "crp_isla_cossi_aptos:playBell", player, destLabel)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    pendingSales[source] = nil
    playerActionLock[source] = nil
end)

-- Export para el resource del ascensor (legacy hook)
function handleElevatorCommand(player, floorArg, password)
    return requestTripWithAccess(player, floorArg, password)
end
