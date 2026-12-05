local agarrados = {} -- [kidnapper] = target
local animState = {} -- [kidnapper] = "idle" | "walk" | "back"

local ALLOWED_FACTION_TYPES = { 3, 4, 5 }

local function esFaccionIlegal(player)
    if not isElement(player) then
        return false
    end
    if not exports.factions or not exports.factions.isPlayerInFactionType then
        return false
    end
    for _, factionType in ipairs(ALLOWED_FACTION_TYPES) do
        local ok, inFaction = pcall(function()
            return exports.factions:isPlayerInFactionType(player, factionType)
        end)
        if ok and inFaction then
            return true
        end
    end
    return false
end

local function refreshKidnapPermission(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    setElementData(player, "crp_tomarehen:allowed", esFaccionIlegal(player), true)
end

addEvent("crp_tomarehen:requestPermission", true)
addEventHandler("crp_tomarehen:requestPermission", resourceRoot, function()
    if client ~= source then
        return
    end
    local allowed = esFaccionIlegal(client)
    refreshKidnapPermission(client)
    triggerClientEvent(client, "crp_tomarehen:permissionSync", resourceRoot, allowed)
end)

local HOSTAGE_DATA_KEY = "crp_tomarehen:isHostage"
local KIDNAPPER_DATA_KEY = "crp_tomarehen:isKidnapper"
local BLOCK_CHAR_MSG = "No puedes cambiar de personaje durante un secuestro activo."

local function setHostageState(victim, active)
    if not isElement(victim) or getElementType(victim) ~= "player" then
        return
    end
    setElementData(victim, HOSTAGE_DATA_KEY, active and true or false, true)
end

local function setKidnapperState(kidnapper, active)
    if not isElement(kidnapper) or getElementType(kidnapper) ~= "player" then
        return
    end
    setElementData(kidnapper, KIDNAPPER_DATA_KEY, active and true or false, true)
end

function isPlayerInActiveKidnap(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    return getElementData(player, HOSTAGE_DATA_KEY) == true
        or getElementData(player, KIDNAPPER_DATA_KEY) == true
end

local function hookCharacterChangeEvents()
    -- Nota: cancelEvent no aplica a triggerServerEvent; el bloqueo real está en
    -- selector/toto_s.lua y players/main.lua. Estos hooks son respaldo informativo.
    local function warnBlocked(player)
        if not isPlayerInActiveKidnap(player) then
            return
        end
        outputChatBox(BLOCK_CHAR_MSG, player, 255, 100, 100)
    end

    addEventHandler("players:requestCharacters", root, function()
        if client then
            warnBlocked(client)
        end
    end, true, "high")

    addEventHandler("players:spawn", root, function()
        if client then
            warnBlocked(client)
        end
    end, true, "high")

    addEventHandler("players:logout", root, function()
        if client then
            warnBlocked(client)
        end
    end, true, "high")
end

hookCharacterChangeEvents()

local function broadcastKidnapVisual(kidnapper, victim, animType, inVehicle)
    if not isElement(kidnapper) or not isElement(victim) then
        return
    end
    triggerClientEvent(
        getElementsByType("player"),
        "kidnap:syncVisual",
        resourceRoot,
        kidnapper,
        victim,
        animType,
        inVehicle and true or false
    )
end

-- Comando agarrar (respaldo; la interacción principal es cr_target)
local function startKidnap(player, target)
    if not isElement(player) or not isElement(target) then
        return false
    end

    if agarrados[player] then
        return false
    end

    if not esFaccionIlegal(player) then
        outputChatBox("Solo miembros de facciones ilegales (mafia, cartel o ganga) pueden tomar rehenes.", player, 255, 80, 80)
        return false
    end

    local px, py, pz = getElementPosition(player)
    local tx, ty, tz = getElementPosition(target)
    if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) > 2.5 then
        outputChatBox("Estas demasiado lejos del objetivo.", player, 255, 80, 80)
        return false
    end

    for _, victim in pairs(agarrados) do
        if victim == target then
            return false
        end
    end

    -- Arma en mano (GTA) o arma equipada por crp_weapons / inventario
    local pedWeapon = getPedWeapon(player)
    local armaEquipada = getElementData(player, "Arma-Equipada")
    if pedWeapon == 0 and (not armaEquipada or armaEquipada == false) then
        outputChatBox("Necesitas un arma para agarrar.", player, 255, 80, 80)
        return false
    end

    agarrados[player] = target
    animState[player] = "idle"
    setHostageState(target, true)
    setKidnapperState(player, true)
    triggerClientEvent(getElementsByType("player"), "kidnap:start", resourceRoot, player, target)
    broadcastKidnapVisual(player, target, animState[player], isPedInVehicle(player))
    return true
end

addCommandHandler("agarrar", function(player)
    local target = getNearestPlayer(player, 2)
    if not target then
        return
    end
    startKidnap(player, target)
end)

addEvent("crp_tomarehen:tryKidnap", true)
addEventHandler("crp_tomarehen:tryKidnap", root, function(target)
    if not client or not isElement(target) or getElementType(target) ~= "player" then
        return
    end
    startKidnap(client, target)
end)

addEventHandler("onPlayerCommand", root, function()
    if getElementData(source, HOSTAGE_DATA_KEY) == true then
        cancelEvent()
        outputChatBox("No puedes usar comandos mientras eres rehen.", source, 255, 100, 100)
    end
end)

local function isValidAnimState(animType)
    return animType == "idle" or animType == "walk" or animType == "back"
end

function getNearestPlayer(player, dist)
    local px, py, pz = getElementPosition(player)
    local nearest = nil
    local minDist = dist or 3

    for _, p in ipairs(getElementsByType("player")) do
        if p ~= player then
            local x, y, z = getElementPosition(p)
            local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            if d < minDist then
                nearest = p
                minDist = d
            end
        end
    end

    return nearest
end

-- Soltar
addEvent("kidnap:syncAnimation", true)
addEventHandler("kidnap:syncAnimation", root, function(target, animType)
    local player = client

    if not isValidAnimState(animType) then
        return
    end

    if agarrados[player] == target and isElement(target) then
        animState[player] = animType
        broadcastKidnapVisual(player, target, animType, isPedInVehicle(player))
    end
end)

addEventHandler("onPlayerVehicleEnter", root, function(vehicle, seat, jacked)
    local player = source
    local target = agarrados[player]
    if not target or not isElement(target) then
        return
    end
    broadcastKidnapVisual(player, target, animState[player] or "idle", true)
end)

addEventHandler("onPlayerVehicleExit", root, function(vehicle, reason, jacker)
    local player = source
    local target = agarrados[player]
    if not target or not isElement(target) then
        return
    end
    broadcastKidnapVisual(player, target, animState[player] or "idle", false)
end)

addEvent("kidnap:stop", true)
addEventHandler("kidnap:stop", root, function(target)
    local player = client

    if agarrados[player] ~= target then return end

    agarrados[player] = nil
    animState[player] = nil
    setHostageState(target, false)
    setKidnapperState(player, false)

    -- NOTIFICACIÓN ESPECÍFICA Y FORZADA PARA AMBOS
    if isElement(target) then
        -- Primero invalidar estado en cliente; luego limpieza agresiva de animaciones.
        triggerClientEvent(target, "kidnap:stopClient", resourceRoot, player, target)
        triggerClientEvent(target, "kidnap:forceVictimCleanup", resourceRoot)
        
        -- Notificación directa con delay para asegurar
        setTimer(function(victim, kidnapper)
            if isElement(victim) then
                triggerClientEvent(victim, "kidnap:stopClient", resourceRoot, kidnapper, victim)
                triggerClientEvent(victim, "kidnap:forceVictimCleanup", resourceRoot)
            end
        end, 100, 1, target, player)
        
        setTimer(function(victim, kidnapper)
            if isElement(victim) then
                triggerClientEvent(victim, "kidnap:forceVictimCleanup", resourceRoot)
            end
        end, 500, 1, target, player)
    end
    
    -- Notificar al secuestrador también
    if isElement(player) then
        triggerClientEvent(player, "kidnap:forceKidnapperCleanup", resourceRoot)
        triggerClientEvent(player, "kidnap:stopClient", resourceRoot, player, target)
    end
    
    -- Notificar a todos los jugadores (por si acaso)
    triggerClientEvent(getElementsByType("player"), "kidnap:stopClient", resourceRoot, player, target)

    -- Tras soltar, las animaciones pueden dejar getPedWeapon en 0 aunque siga Arma-Equipada; re-sincronizar con crp_weapons.
    if isElement(player) then
        setTimer(function(p)
            if not isElement(p) then return end
            local res = getResourceFromName("crp_weapons")
            if res and getResourceState(res) == "running" then
                pcall(function()
                    exports.crp_weapons:syncPedWeaponFromEquipped(p)
                end)
            end
        end, 150, 1, player)
    end
end)

-- NUEVO: Evento para limpieza forzada cuando el secuestrador se desconecta
addEventHandler("onPlayerQuit", root, function()
    local player = source
    
    -- Si el que se fue era un secuestrador
    if agarrados[player] then
        local victim = agarrados[player]
        if isElement(victim) then
            setHostageState(victim, false)
            triggerClientEvent(victim, "kidnap:forceVictimCleanup", resourceRoot)
        end
        setKidnapperState(player, false)
        agarrados[player] = nil
        animState[player] = nil
    end
    
    -- Si el que se fue era un rehén
    for kidnapper, victim in pairs(agarrados) do
        if victim == player then
            setHostageState(victim, false)
            if isElement(kidnapper) then
                setKidnapperState(kidnapper, false)
                triggerClientEvent(kidnapper, "kidnap:forceKidnapperCleanup", resourceRoot)
            end
            agarrados[kidnapper] = nil
            animState[kidnapper] = nil
            break
        end
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        refreshKidnapPermission(player)
    end
end)

addEventHandler("onCharacterLogin", root, function()
    refreshKidnapPermission(source)
end)

addEventHandler("onPlayerJoin", root, function()
    refreshKidnapPermission(source)
end)

addEventHandler("faction:join", root, function()
    refreshKidnapPermission(source)
end)

addEventHandler("faction:leave", root, function()
    refreshKidnapPermission(source)
end)