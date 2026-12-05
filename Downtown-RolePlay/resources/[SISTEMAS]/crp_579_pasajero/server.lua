local CFG = PASAJERO579_CFG or {}
local DATA_KEY = "crp_579_pasajero:vehicle"
local OFFSET_KEY = "crp_579_pasajero:offset"
local SEAT_KEY = "crp_579_pasajero:seat"

local attached = {}
local vehicleSeats = {}

local function getPassengerSeats()
    if type(CFG.passengerSeats) == "table" and #CFG.passengerSeats > 0 then
        return CFG.passengerSeats
    end

    local seats = {}
    if type(CFG.manualOffset) == "table" then
        seats[#seats + 1] = CFG.manualOffset
    end
    if type(CFG.manualOffset2) == "table" then
        seats[#seats + 1] = CFG.manualOffset2
    end
    if #seats == 0 then
        seats[1] = { x = 0, y = 0, z = 0 }
    end
    return seats
end

local function getMaxPassengers()
    local max = tonumber(CFG.maxPassengers)
    if max and max > 0 then
        return math.min(max, #getPassengerSeats())
    end
    return #getPassengerSeats()
end

local function sanitizeVehicleSeats(vehicle)
    if not isElement(vehicle) then
        return
    end
    local map = vehicleSeats[vehicle]
    if not map then
        return
    end
    for seatIndex, occupant in pairs(map) do
        if not isElement(occupant) or attached[occupant] ~= vehicle then
            map[seatIndex] = nil
        end
    end
end

local function findFreeSeat(vehicle)
    if not isElement(vehicle) then
        return nil, nil
    end

    sanitizeVehicleSeats(vehicle)
    vehicleSeats[vehicle] = vehicleSeats[vehicle] or {}

    local seats = getPassengerSeats()
    local limit = getMaxPassengers()
    for seatIndex = 1, math.min(limit, #seats) do
        if not vehicleSeats[vehicle][seatIndex] then
            return seatIndex, seats[seatIndex]
        end
    end
    return nil, nil
end

local function occupySeat(vehicle, seatIndex, player)
    if not isElement(vehicle) or not seatIndex or not isElement(player) then
        return
    end
    vehicleSeats[vehicle] = vehicleSeats[vehicle] or {}
    vehicleSeats[vehicle][seatIndex] = player
end

local function releaseSeat(player)
    for vehicle, map in pairs(vehicleSeats) do
        for seatIndex, occupant in pairs(map) do
            if occupant == player then
                map[seatIndex] = nil
            end
        end
        if not isElement(vehicle) then
            vehicleSeats[vehicle] = nil
        end
    end
end

local function notify(player, msg, nType)
    nType = tostring(nType or "info"):lower()
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify and exports.crp_notify.AddDefault then
        exports.crp_notify:AddDefault(player, nType, "Pasajero", msg)
        return
    end
    outputChatBox(msg, player, 200, 220, 255)
end

local function getNearestVehicle(player, maxDist)
    local px, py, pz = getElementPosition(player)
    local pint = getElementInterior(player)
    local pdim = getElementDimension(player)

    local nearest, best = nil, maxDist
    for _, veh in ipairs(getElementsByType("vehicle")) do
        if pasajero579IsAllowedModel(getElementModel(veh))
            and getElementInterior(veh) == pint
            and getElementDimension(veh) == pdim then
            local vx, vy, vz = getElementPosition(veh)
            local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
            if dist <= best then
                best = dist
                nearest = veh
            end
        end
    end
    return nearest, best
end

local function isNearVehicleRear(player, vehicle)
    if CFG.requireRearSide == false then
        return true
    end

    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    local _, _, rz = getElementRotation(vehicle)
    local rad = math.rad(rz)
    local fx, fy = -math.sin(rad), math.cos(rad)

    local frontX, frontY, frontZ = vx + fx * 2.0, vy + fy * 2.0, vz + 0.35
    local rearX, rearY, rearZ = vx - fx * 3.2, vy - fy * 3.2, vz + 0.45

    local rearDist = getDistanceBetweenPoints3D(px, py, pz, rearX, rearY, rearZ)
    local frontDist = getDistanceBetweenPoints3D(px, py, pz, frontX, frontY, frontZ)
    local limit = tonumber(CFG.rearDistance) or 6
    return rearDist <= limit and rearDist <= frontDist
end

local function getDetachPosition(player, veh)
    local mountOff = getElementData(player, OFFSET_KEY)
    if type(mountOff) ~= "table" then
        mountOff = CFG.manualOffset or {}
    end

    local ox = tonumber(mountOff.x) or 0
    local oy = tonumber(mountOff.y) or 0
    local oz = tonumber(mountOff.z) or 0

    local d = CFG.detachOffsetFromMount or { x = 0, y = 0, z = 0 }
    local wx = tonumber(d.x) or 0
    local wy = tonumber(d.y) or 0
    local wz = tonumber(d.z) or 0

    local lx, ly, lz = pasajero579WorldDeltaToLocal(veh, wx, wy, wz)
    return pasajero579GetOffsetPosition(veh, ox + lx, oy + ly, oz + lz)
end

local function detachPlayer(player)
    local veh = attached[player]
    if not veh and isElement(player) then
        veh = getElementData(player, DATA_KEY)
    end

    local tx, ty, tz
    if isElement(player) and isElement(veh) then
        tx, ty, tz = getDetachPosition(player, veh)
    end

    if isElement(player) then
        if isElement(getElementAttachedTo(player)) then
            detachElements(player)
        end
        setPedAnimation(player)
        setElementFrozen(player, false)
        setElementCollisionsEnabled(player, true)
        removeElementData(player, OFFSET_KEY)
        removeElementData(player, SEAT_KEY)
        setElementData(player, DATA_KEY, false, true)

        if tx then
            setElementPosition(player, tx, ty, tz)
        end
    end

    attached[player] = nil
    releaseSeat(player)
end

-- El seguimiento visual a chassis_hi ocurre en cliente (client_follow.lua).
-- Aqui solo marcamos estado y desactivamos colisiones.
local function attachPlayer(player, vehicle, off, seatIndex)
    off = off or CFG.manualOffset or {}

    if not seatIndex then
        seatIndex, off = findFreeSeat(vehicle)
    end
    if not seatIndex then
        notify(player, "No hay espacio (" .. tostring(getMaxPassengers()) .. " personas max.).", "warning")
        return false
    end

    sanitizeVehicleSeats(vehicle)
    if vehicleSeats[vehicle] and vehicleSeats[vehicle][seatIndex] then
        seatIndex, off = findFreeSeat(vehicle)
        if not seatIndex then
            notify(player, "No hay espacio (" .. tostring(getMaxPassengers()) .. " personas max.).", "warning")
            return false
        end
    end

    detachPlayer(player)

    local ox = tonumber(off.x) or 0
    local oy = tonumber(off.y) or 0
    local oz = tonumber(off.z) or 0

    setElementCollisionsEnabled(player, false)
    setPedAnimation(player)

    attached[player] = vehicle
    occupySeat(vehicle, seatIndex, player)
    setElementData(player, OFFSET_KEY, {
        x = ox,
        y = oy,
        z = oz,
        seat = seatIndex,
        rotationOffset = off.rotationOffset,
        component = tostring(CFG.component or "chassis_hi"),
    }, true)
    setElementData(player, SEAT_KEY, seatIndex, true)
    setElementData(player, DATA_KEY, vehicle, true)

    return true
end

function forceAttachPasajero579(player, vehicle)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return false
    end
    if not pasajero579IsAllowedModel(getElementModel(vehicle)) then
        return false
    end
    local seatIndex, off = findFreeSeat(vehicle)
    if not seatIndex then
        return false
    end
    return attachPlayer(player, vehicle, off, seatIndex) == true
end

function forceDetachPasajero579(player)
    if not isElement(player) then
        return false
    end
    detachPlayer(player)
    return true
end

addEvent("crp_579_pasajero:toggle", true)
addEventHandler("crp_579_pasajero:toggle", root, function()
    local player = client or source
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end

    if attached[player] or isElement(getElementData(player, DATA_KEY)) then
        detachPlayer(player)
        return
    end

    if isPedInVehicle(player) then
        notify(player, "Baja del vehiculo primero.", "warning")
        return
    end

    if isPedDead(player) then
        notify(player, "No puedes subir muerto.", "error")
        return
    end

    local maxDist = tonumber(CFG.maxDistance) or 8
    local vehicle = getNearestVehicle(player, maxDist)
    if not isElement(vehicle) then
        notify(player, "No hay un vehiculo 579/597 cerca.", "warning")
        return
    end

    if not isNearVehicleRear(player, vehicle) then
        notify(player, "Acercate a la parte trasera del vehiculo.", "warning")
        return
    end

    local seatIndex, off = findFreeSeat(vehicle)
    if not seatIndex then
        notify(player, "No hay espacio (" .. tostring(getMaxPassengers()) .. " personas max.).", "warning")
        return
    end

    attachPlayer(player, vehicle, off, seatIndex)
end)

addEventHandler("onPlayerQuit", root, function()
    attached[source] = nil
    releaseSeat(source)
end)

addEventHandler("onPlayerWasted", root, function()
    detachPlayer(source)
end)

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) ~= "vehicle" then
        return
    end
    for player, veh in pairs(attached) do
        if veh == source then
            detachPlayer(player)
        end
    end
    vehicleSeats[source] = nil
end)

addEventHandler("onPlayerVehicleEnter", root, function()
    detachPlayer(source)
end)
