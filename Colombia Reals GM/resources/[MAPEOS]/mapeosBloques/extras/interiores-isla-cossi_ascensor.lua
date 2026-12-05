if not MapsConfig or not MapsConfig.isEnabled("interiores-isla-cossi") then return end

local elevatorX = -3431.7587890625  
local elevatorY = -2408.1088867188
local elevatorModel = 14824
local elevatorRotZ = 202
local elevatorObject = nil
local elevatorBusy = false
local currentFloor = "pb"
local travelSpeedMsPerUnit = 220

local floors = {
    ["pb"] = 1.6687500476837,
    ["1"] = 10.059375762939,
    ["2"] = 15.520313262939,
    ["3"] = 20.981250762939,
    ["4"] = 26.434375762939,
    ["5"] = 31.895313262939,
    ["6"] = 37.259376525879,
    ["7"] = 42.720314025879,
    ["8"] = 48.181251525879,
    ["9"] = 53.634376525879,
    ["10"] = 59.095314025879,
    ["11"] = 64.459373474121,
    ["12"] = 69.920310974121,
    ["13"] = 75.381248474121,
    ["14"] = 80.834373474121,
    ["15"] = 86.295310974121,
    ["16"] = 91.659378051758,
    ["17"] = 97.120315551758,
    ["18"] = 102.58125305176,
    ["19"] = 108.03437805176,
}

local floorOrder = {
    "pb", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10",
    "11", "12", "13", "14", "15", "16", "17", "18", "19"
}

local useCooldown = {}

local function normalizeFloorArg(arg)
    if not arg then
        return nil
    end

    local text = tostring(arg):lower()

    if text == "0" or text == "pb" or text == "planta" or text == "baja" then
        return "pb"
    end

    local number = tonumber(text)
    if number then
        local floor = tostring(math.floor(number))
        if floors[floor] then
            return floor
        end
    end

    if floors[text] then
        return text
    end

    return nil
end

local function getCurrentNearestFloorLabel(player)
    local _, _, pz = getElementPosition(player)

    local nearestLabel = nil
    local nearestDist = math.huge

    for _, label in ipairs(floorOrder) do
        local z = floors[label]
        local dist = math.abs(pz - z)
        if dist < nearestDist then
            nearestDist = dist
            nearestLabel = label
        end
    end

    return nearestLabel
end

local function getNearestFloorLabelByZ(zValue)
    local nearestLabel = nil
    local nearestDist = math.huge

    for _, label in ipairs(floorOrder) do
        local z = floors[label]
        local dist = math.abs(zValue - z)
        if dist < nearestDist then
            nearestDist = dist
            nearestLabel = label
        end
    end

    return nearestLabel
end

local function isNearElevator(player)
    local px, py, pz = getElementPosition(player)

    for _, label in ipairs(floorOrder) do
        local z = floors[label]
        local dist = getDistanceBetweenPoints3D(px, py, pz, elevatorX, elevatorY, z)
        if dist <= 4 then
            return true
        end
    end

    return false
end

local function sendUsage(player)
    outputChatBox("Ascensor Isla Cossi: usa /ascensor [pb|1-19]", player, 120, 220, 120)
end

local function getElevatorObjectZ()
    if isElement(elevatorObject) then
        local _, _, z = getElementPosition(elevatorObject)
        return z
    end
    return floors[currentFloor] or floors["pb"]
end

local function useElevatorCommand(player, _, floorArg)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end

    if isPedInVehicle(player) then
        outputChatBox("Debes bajar del vehículo para usar el ascensor.", player, 255, 80, 80)
        return
    end

    if not isNearElevator(player) then
        outputChatBox("Debes estar en el ascensor para usar este comando.", player, 255, 80, 80)
        return
    end

    if not isElement(elevatorObject) then
        outputChatBox("El ascensor no está disponible en este momento.", player, 255, 80, 80)
        return
    end

    if elevatorBusy then
        outputChatBox("El ascensor está en movimiento, espera un momento.", player, 255, 200, 80)
        return
    end

    local now = getTickCount()
    if useCooldown[player] and now - useCooldown[player] < 1200 then
        outputChatBox("Espera un momento para volver a usar el ascensor.", player, 255, 200, 80)
        return
    end

    local destination = normalizeFloorArg(floorArg)
    if not destination then
        sendUsage(player)
        return
    end

    local playerFloor = getCurrentNearestFloorLabel(player)
    local elevatorFloor = getNearestFloorLabelByZ(getElevatorObjectZ())

    if destination == playerFloor then
        outputChatBox("Ya estás en ese piso.", player, 255, 220, 120)
        return
    end

    if elevatorFloor ~= playerFloor then
        outputChatBox("El ascensor está en el piso " .. string.upper(elevatorFloor) .. ". Ve a ese piso para tomarlo.", player, 255, 200, 80)
        return
    end

    useCooldown[player] = now

    local startZ = getElevatorObjectZ()
    local targetZ = floors[destination]
    local distance = math.abs(targetZ - startZ)
    local moveTime = math.max(1000, math.floor(distance * travelSpeedMsPerUnit))

    elevatorBusy = true

    -- Debe estar desbloqueado para que moveObject lo desplace
    setElementFrozen(elevatorObject, false)

    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(elevatorObject)

    setElementInterior(player, 0)
    setElementDimension(player, 0)
    setElementFrozen(player, true)
    attachElements(player, elevatorObject, px - ox, py - oy, pz - oz)

    moveObject(elevatorObject, moveTime, elevatorX, elevatorY, targetZ, 0, 0, 0)

    setTimer(function(p, toFloor, endZ)
        if not isElement(p) then
            setElementFrozen(elevatorObject, true)
            elevatorBusy = false
            return
        end

        if isElementAttached(p) then
            detachElements(p, elevatorObject)
        end

        setElementInterior(p, 0)
        setElementDimension(p, 0)
        setElementVelocity(p, 0, 0, 0)
        setElementFrozen(p, false)

        currentFloor = toFloor
        setElementFrozen(elevatorObject, true)
        elevatorBusy = false

        outputChatBox("Ascensor: llegaste al piso " .. string.upper(toFloor) .. ".", p, 120, 220, 120)
    end, moveTime + 100, 1, player, destination, targetZ)
end

addCommandHandler("ascensor", useElevatorCommand)
addCommandHandler("asensor", useElevatorCommand)

addEventHandler("onResourceStart", resourceRoot, function()
    elevatorObject = createObject(elevatorModel, elevatorX, elevatorY, floors["pb"], 0, 0, elevatorRotZ)
    if isElement(elevatorObject) then
        setElementFrozen(elevatorObject, true)
        setElementInterior(elevatorObject, 0)
        setElementDimension(elevatorObject, 0)
    end

    for _, label in ipairs(floorOrder) do
        local marker = createMarker(elevatorX, elevatorY, floors[label] - 1, "cylinder", 1.2, 0, 0, 0, 0)
        setElementData(marker, "interiores:islaCossiElevator", true)
        setElementData(marker, "interiores:islaCossiFloor", label)
    end

    outputDebugString("[interiores-isla-cossi] Ascensor cargado con objeto 14824 (PB + pisos 1-19).")
end)

addEventHandler("onPlayerQuit", root, function()
    useCooldown[source] = nil
end)
