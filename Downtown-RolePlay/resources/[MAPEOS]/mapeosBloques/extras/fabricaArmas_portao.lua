-------------------------------------------------- SR.BRANCO / MapsPack --------------------------------------------------
if not MapsConfig or not MapsConfig.isEnabled("fabricaArmas") then return end

local MAP_INTERIOR = 17
local MAP_DIMENSION = 1837

local TARGET_GATE_X, TARGET_GATE_Y, TARGET_GATE_Z = -204.17578125, -6.84375, 600.97332763672
local OPEN_OFFSET_X, OPEN_OFFSET_Y, OPEN_OFFSET_Z = -0.0999755859, 8.6999511718, 0

local ENTRY_POINTS = {
    {
        name = "Fábrica de Armas",
        outside = { x = 898.2734375, y = -1822, z = 12.162285804749, interior = 0, dimension = 0, rot = 183.13664245605 },
        inside = { x = -237.31323242188, y = -5.4908447265625, z = 600.26983642578, interior = MAP_INTERIOR, dimension = MAP_DIMENSION, rot = 265.47494506836 }
    },
    {
        name = "Fábrica de Armas",
        outside = { x = 848.7138671875, y = -1817.7451171875, z = 12.192957878113, interior = 0, dimension = 0, rot = 318.05630493164 },
        inside = { x = -219.12451171875, y = 39.880859375, z = 619.72869873047, interior = MAP_INTERIOR, dimension = MAP_DIMENSION, rot = 185.51522827148 }
    }
}

local gate = createObject(2933, TARGET_GATE_X, TARGET_GATE_Y, TARGET_GATE_Z, 0, 0, 90)
local gateMarker = createMarker(TARGET_GATE_X, TARGET_GATE_Y, TARGET_GATE_Z - 1, "cylinder", 8, 0, 0, 0, 0)
local teleportCols = {}
local playerTeleports = {}
local pickupSync = {}

setElementInterior(gate, MAP_INTERIOR)
setElementDimension(gate, MAP_DIMENSION)
setElementInterior(gateMarker, MAP_INTERIOR)
setElementDimension(gateMarker, MAP_DIMENSION)

function moveGate(thePlayer)
    if not isElement(thePlayer) or getElementType(thePlayer) ~= "player" then
        return
    end
    local acc = getPlayerAccount(thePlayer)
    if not acc or isGuestAccount(acc) then
        return
    end
    local ganga = aclGetGroup("Ganga6")
    if ganga and isObjectInACLGroup("user." .. getAccountName(acc), ganga) then
        moveObject(gate, 1000, TARGET_GATE_X + OPEN_OFFSET_X, TARGET_GATE_Y + OPEN_OFFSET_Y, TARGET_GATE_Z + OPEN_OFFSET_Z)
    end
end
addEventHandler("onMarkerHit", gateMarker, moveGate)

function move_back_gate()
    moveObject(gate, 1000, TARGET_GATE_X, TARGET_GATE_Y, TARGET_GATE_Z)
end
addEventHandler("onMarkerLeave", gateMarker, move_back_gate)

local function setPlayerPosition(player, point)
    fadeCamera(player, false, 0.5)
    setTimer(function()
        if not isElement(player) then
            return
        end
        setElementInterior(player, point.interior)
        setElementDimension(player, point.dimension)
        setElementPosition(player, point.x, point.y, point.z + 0.1)
        setPedRotation(player, point.rot)
        setCameraInterior(player, point.interior)
        setCameraTarget(player, player)
        fadeCamera(player, true, 0.8)
    end, 500, 1)
end

local function useTeleport(player, key, keyState, colshape)
    local target = teleportCols[colshape]
    if not target or not isElement(player) then
        return
    end
    setPlayerPosition(player, target)
end

local function clearTeleportBind(player, colshape)
    if playerTeleports[player] == colshape then
        unbindKey(player, "p", "down", useTeleport, colshape)
        playerTeleports[player] = nil
    end
end

local function addPickupSync(point, name, hint)
    pickupSync[#pickupSync + 1] = {
        x = point.x,
        y = point.y,
        z = point.z,
        interior = point.interior,
        dimension = point.dimension,
        name = name,
        hint = hint,
    }
end

local function createTeleportPair(entry)
    local outsidePoint = entry.outside
    local insidePoint = entry.inside
    local outsideCol = createColSphere(outsidePoint.x, outsidePoint.y, outsidePoint.z, 1.8)
    local insideCol = createColSphere(insidePoint.x, insidePoint.y, insidePoint.z, 1.8)

    setElementInterior(outsideCol, outsidePoint.interior)
    setElementDimension(outsideCol, outsidePoint.dimension)
    setElementInterior(insideCol, insidePoint.interior)
    setElementDimension(insideCol, insidePoint.dimension)

    teleportCols[outsideCol] = insidePoint
    teleportCols[insideCol] = outsidePoint

    addPickupSync(outsidePoint, entry.name or "Fábrica de Armas", "Pulsa P para entrar")
    addPickupSync(insidePoint, "Salida", "Pulsa P para salir")
end

for i = 1, #ENTRY_POINTS do
    createTeleportPair(ENTRY_POINTS[i])
end

local function syncPickupsTo(player)
    if isElement(player) then
        triggerClientEvent(player, "MapsPack:fabricaPickups", resourceRoot, pickupSync)
    end
end

addEvent("MapsPack:requestFabricaPickups", true)
addEventHandler("MapsPack:requestFabricaPickups", root, function()
    if client then
        syncPickupsTo(client)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    setTimer(function()
        for _, player in ipairs(getElementsByType("player")) do
            syncPickupsTo(player)
        end
    end, 1500, 1)
end)

addEventHandler("onColShapeHit", root, function(element, matchingDimension)
    if not teleportCols[source] then
        return
    end
    if getElementType(element) ~= "player" or not matchingDimension then
        return
    end
    if isPedInVehicle(element) then
        return
    end

    if playerTeleports[element] then
        clearTeleportBind(element, playerTeleports[element])
    end

    playerTeleports[element] = source
    bindKey(element, "p", "down", useTeleport, source)
end)

addEventHandler("onColShapeLeave", root, function(element)
    if not teleportCols[source] then
        return
    end
    if getElementType(element) ~= "player" then
        return
    end
    clearTeleportBind(element, source)
end)

addEventHandler("onPlayerQuit", root, function()
    playerTeleports[source] = nil
end)
-------------------------------------------------- SR.BRANCO --------------------------------------------------
