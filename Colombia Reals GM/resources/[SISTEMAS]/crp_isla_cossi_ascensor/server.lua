local cfg = AscensorConfig or {}
local mcfg = AscensorModelsCfg or {}
local dcfg = AscensorDoorsCfg or {}

local elevatorObject = nil
local floorOrder = { "pb", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15", "16", "17", "18", "19", "oficinas" }
local elevatorBusy = false
local lastUse = {}

local doorClosedPose = {}
local doorIsOpen = {}
local spawnedDoorsByFloor = {}

local cabRotX = tonumber(cfg.rotX) or 0
local cabRotY = tonumber(cfg.rotY) or 0
local cabRotZ = tonumber(cfg.rotZ) or 199.62097

local function parseFloorLabel(raw)
    local label = tostring(raw or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if label == "" then
        return nil
    end
    if label == "pb" or label == "planta" or label == "baja" or label == "0" then
        return "pb"
    end
    if label == "oficinas" or label == "oficina" or label == "offices" or label == "21" then
        return "oficinas"
    end
    local n = tonumber(label)
    if n and n >= 1 and n <= 19 then
        return tostring(n)
    end
    return nil
end

local function getFloorPos(label)
    local row = (cfg.floors or {})[tostring(label)]
    if type(row) ~= "table" then
        return nil
    end
    local x, y, z = tonumber(row.x), tonumber(row.y), tonumber(row.z)
    if not x or not y or not z then
        return nil
    end
    return x, y, z
end

local function getFloorLabelByZ(z)
    z = tonumber(z)
    if not z then
        return nil
    end
    local bestLabel, bestDist
    local tol = tonumber(cfg.floorZTolerance) or 4.5
    for _, label in ipairs(floorOrder) do
        local _, _, floorZ = getFloorPos(label)
        if floorZ then
            local dist = math.abs(z - floorZ)
            if not bestDist or dist < bestDist then
                bestDist = dist
                bestLabel = label
            end
        end
    end
    if not bestDist or bestDist > tol then
        return nil
    end
    return bestLabel
end

local function getDisplayFloor(label)
    if label == "pb" then
        return "PLANTA BAJA"
    end
    if label == "oficinas" then
        return "OFICINAS"
    end
    return "PISO " .. string.upper(tostring(label))
end

local function calcMoveTime(fromZ, toZ)
    fromZ, toZ = tonumber(fromZ), tonumber(toZ)
    if not fromZ or not toZ then
        return 2000
    end
    return math.max(1200, math.min(14000, math.floor(math.abs(toZ - fromZ) * 130)))
end

local function isNearShaft(player, floorLabel)
    if not isElement(player) then
        return false
    end
    local fx, fy, fz = getFloorPos(floorLabel)
    if not fx then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local radius = tonumber(cfg.shaftRadius) or 4.0
    if getDistanceBetweenPoints2D(px, py, fx, fy) > radius then
        return false
    end
    return math.abs(pz - fz) <= (tonumber(cfg.floorZTolerance) or 4.5)
end

local function isOnCab(player)
    if not isElement(player) or not isElement(elevatorObject) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local ex, ey, ez = getElementPosition(elevatorObject)
    local radius = tonumber(cfg.cabRadius) or 2.8
    return getDistanceBetweenPoints2D(px, py, ex, ey) <= radius and math.abs(pz - ez) <= 2.2
end

local function getPlayerFloor(player)
    if isOnCab(player) and isElement(elevatorObject) then
        local _, _, ez = getElementPosition(elevatorObject)
        return getFloorLabelByZ(ez)
    end
    local _, _, pz = getElementPosition(player)
    local label = getFloorLabelByZ(pz)
    if label and isNearShaft(player, label) then
        return label
    end
    return nil
end

local function getElevatorFloor()
    if not isElement(elevatorObject) then
        return nil
    end
    local _, _, z = getElementPosition(elevatorObject)
    return getFloorLabelByZ(z)
end

local function snapCabToFloor(label)
    if not isElement(elevatorObject) then
        return
    end
    local x, y, z = getFloorPos(label)
    if not x then
        return
    end
    setElementPosition(elevatorObject, x, y, z)
    setElementRotation(elevatorObject, cabRotX, cabRotY, cabRotZ)
end

local function normalizeDoorToken(raw)
    return tostring(raw or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
end

local function isAscensorDoorToken(token)
    token = normalizeDoorToken(token)
    if token == "" then
        return false
    end
    if getAscensorModelId and getAscensorModelId(token) then
        return true
    end
    return false
end

local function rotateOffset2D(offsetX, offsetY, rz)
    local rad = math.rad(tonumber(rz) or 0)
    local cosA = math.cos(rad)
    local sinA = math.sin(rad)
    return offsetX * cosA - offsetY * sinA, offsetX * sinA + offsetY * cosA
end

local function rememberDoorClosedPose(obj)
    if not isElement(obj) or doorClosedPose[obj] then
        return
    end
    local x, y, z = getElementPosition(obj)
    local rx, ry, rz = getElementRotation(obj)
    doorClosedPose[obj] = { x = x, y = y, z = z, rx = rx, ry = ry, rz = rz }
end

local function setDoorOpenState(obj, opening)
    if not isElement(obj) then
        return
    end
    rememberDoorClosedPose(obj)
    local closed = doorClosedPose[obj]
    if not closed then
        return
    end

    local token = normalizeDoorToken(getElementData(obj, "ascensor:doorToken"))
    if token == "" then
        token = normalizeDoorToken(getElementData(obj, "crp_objetos:modelToken"))
    end
    local offset = (getAscensorDoorOffset and getAscensorDoorOffset(token)) or { x = 0, y = 0, z = 0 }
    local moveMs = tonumber(mcfg.doorMoveMs) or 900

    local tx, ty, tz = closed.x, closed.y, closed.z
    if opening then
        local ox, oy = rotateOffset2D(tonumber(offset.x) or 0, tonumber(offset.y) or 0, closed.rz)
        tx = closed.x + ox
        ty = closed.y + oy
        tz = closed.z + (tonumber(offset.z) or 0)
    end

    setElementFrozen(obj, false)
    moveObject(obj, moveMs, tx, ty, tz)
    setTimer(function()
        if isElement(obj) then
            setElementPosition(obj, tx, ty, tz)
            setElementRotation(obj, closed.rx, closed.ry, closed.rz)
            setElementFrozen(obj, true)
        end
    end, moveMs + 80, 1)

    doorIsOpen[obj] = opening and true or false
end

local function findDoorsAtFloor(floorLabel)
    floorLabel = tostring(floorLabel or "")
    local managed = spawnedDoorsByFloor[floorLabel]
    if type(managed) == "table" and #managed > 0 then
        local found = {}
        for i = 1, #managed do
            if isElement(managed[i]) then
                found[#found + 1] = managed[i]
            end
        end
        if #found > 0 then
            return found
        end
    end

    local fx, fy, fz = getFloorPos(floorLabel)
    if not fx then
        return {}
    end

    local radius = tonumber(mcfg.doorSearchRadius) or 8.0
    local zTol = tonumber(cfg.floorZTolerance) or 4.5
    local found = {}

    for _, obj in ipairs(getElementsByType("object")) do
        if obj ~= elevatorObject and isElement(obj) then
            local token = normalizeDoorToken(getElementData(obj, "ascensor:doorToken"))
            if token == "" then
                token = normalizeDoorToken(getElementData(obj, "crp_objetos:modelToken"))
            end
            if isAscensorDoorToken(token) then
                local ox, oy, oz = getElementPosition(obj)
                if getDistanceBetweenPoints2D(ox, oy, fx, fy) <= radius and math.abs(oz - fz) <= zTol then
                    found[#found + 1] = obj
                end
            end
        end
    end

    return found
end

local function hideDuplicateCrpObjetosDoor(x, y, z)
    for _, obj in ipairs(getElementsByType("object")) do
        if obj ~= elevatorObject and isElement(obj) then
            local token = normalizeDoorToken(getElementData(obj, "crp_objetos:modelToken"))
            if token == "asc_puerta1" or token == "asc_puerta2" then
                local ox, oy, oz = getElementPosition(obj)
                if getDistanceBetweenPoints3D(ox, oy, oz, x, y, z) < 1.5 then
                    setElementAlpha(obj, 0)
                    setElementCollisionsEnabled(obj, false)
                end
            end
        end
    end
end

local function destroyAllSpawnedDoors()
    for _, list in pairs(spawnedDoorsByFloor) do
        for i = 1, #list do
            local obj = list[i]
            if isElement(obj) then
                destroyElement(obj)
            end
            doorClosedPose[obj] = nil
            doorIsOpen[obj] = nil
        end
    end
    spawnedDoorsByFloor = {}
end

local doorSpawnTimer = nil
local doorTokenOrder = { "asc_puerta1", "asc_puerta2" }

local function ensureAscensorModelsReady()
    if type(areAscensorModelsReady) == "function" and areAscensorModelsReady() then
        return true
    end
    if type(registerAscensorModels) == "function" then
        registerAscensorModels()
    end
    return type(areAscensorModelsReady) == "function" and areAscensorModelsReady()
end

local function spawnAllDoors()
    if not ensureAscensorModelsReady() then
        outputDebugString("[crp_isla_cossi_ascensor] Modelos no listos, puertas en espera.", 2)
        return false
    end

    destroyAllSpawnedDoors()

    local templates = dcfg.templates or {}
    local offsets = dcfg.doorOffsetFromShaft or {}
    local interior = tonumber(cfg.interior) or 0
    local dimension = tonumber(cfg.dimension) or 0
    local spawned = 0
    local failed = 0

    for _, floorLabel in ipairs(floorOrder) do
        local fx, fy, fz = getFloorPos(floorLabel)
        if fx and fy and fz then
            local floorDoors = {}
            for _, token in ipairs(doorTokenOrder) do
                local rot = templates[token] or {}
                local off = offsets[token]
                if type(off) == "table" then
                    local x = fx + (tonumber(off.x) or 0)
                    local y = fy + (tonumber(off.y) or 0)
                    local z = fz + (tonumber(off.z) or 0)
                    local obj, reason = createAscensorObject(
                        token,
                        x, y, z,
                        rot.rx or 0, rot.ry or 0, rot.rz or 0,
                        interior, dimension, 1
                    )
                    if isElement(obj) then
                        setElementData(obj, "ascensor:doorToken", token, false)
                        setElementData(obj, "ascensor:doorFloor", floorLabel, false)
                        doorClosedPose[obj] = {
                            x = x,
                            y = y,
                            z = z,
                            rx = rot.rx or 0,
                            ry = rot.ry or 0,
                            rz = rot.rz or 0,
                        }
                        hideDuplicateCrpObjetosDoor(x, y, z)
                        floorDoors[#floorDoors + 1] = obj
                        spawned = spawned + 1
                    else
                        failed = failed + 1
                        outputDebugString(
                            "[crp_isla_cossi_ascensor] Puerta " .. token .. " piso " .. floorLabel ..
                            " falló: " .. tostring(reason),
                            1
                        )
                    end
                end
            end
            if #floorDoors > 0 then
                spawnedDoorsByFloor[floorLabel] = floorDoors
            end
        end
    end

    outputDebugString(
        "[crp_isla_cossi_ascensor] Puertas spawneadas: " .. spawned ..
        (failed > 0 and (" (fallidas: " .. failed .. ")") or ""),
        spawned > 0 and 3 or 1
    )
    return spawned > 0
end

local function scheduleDoorSpawnRetry()
    if isTimer(doorSpawnTimer) then
        return
    end
    doorSpawnTimer = setTimer(function()
        doorSpawnTimer = nil
        if spawnAllDoors() then
            local current = getElevatorFloor()
            if current then
                openDoorsAtFloor(current)
            end
            return
        end
        scheduleDoorSpawnRetry()
    end, 2500, 1)
end

local function setDoorsAtFloor(floorLabel, opening)
    floorLabel = tostring(floorLabel or "")
    if floorLabel == "" then
        return
    end
    for _, obj in ipairs(findDoorsAtFloor(floorLabel)) do
        setDoorOpenState(obj, opening)
    end
end

local function closeDoorsAtFloor(floorLabel)
    setDoorsAtFloor(floorLabel, false)
end

local function isCabAtFloor(floorLabel)
    floorLabel = tostring(floorLabel or "")
    if floorLabel == "" or not isElement(elevatorObject) then
        return false
    end
    local _, _, cabZ = getElementPosition(elevatorObject)
    local _, _, floorZ = getFloorPos(floorLabel)
    if not cabZ or not floorZ then
        return false
    end
    -- Margen chico: la cabina debe estar físicamente en ese piso
    return math.abs(cabZ - floorZ) <= 1.15
end

local function openDoorsAtFloor(floorLabel)
    floorLabel = tostring(floorLabel or "")
    if not isCabAtFloor(floorLabel) then
        return false
    end
    setDoorsAtFloor(floorLabel, true)
    return true
end

local function getDoorAnimWaitMs()
    return (tonumber(mcfg.doorMoveMs) or 900) + 120
end

local function isAnyDoorOpenAtFloor(floorLabel)
    for _, obj in ipairs(findDoorsAtFloor(floorLabel)) do
        if doorIsOpen[obj] then
            return true
        end
    end
    return false
end

local function closeDoorsAtFloorThen(floorLabel, onDone)
    floorLabel = tostring(floorLabel or "")
    if floorLabel == "" then
        if onDone then
            onDone()
        end
        return
    end
    if not isAnyDoorOpenAtFloor(floorLabel) then
        if onDone then
            onDone()
        end
        return
    end
    closeDoorsAtFloor(floorLabel)
    setTimer(function()
        if onDone then
            onDone()
        end
    end, getDoorAnimWaitMs(), 1)
end

local function hideStaticDuplicateCabs()
    local model = tonumber(cfg.model) or 14824
    for _, obj in ipairs(getElementsByType("object")) do
        if obj ~= elevatorObject and getElementModel(obj) == model then
            local ox, oy, oz = getElementPosition(obj)
            for _, label in ipairs(floorOrder) do
                local fx, fy, fz = getFloorPos(label)
                if fx and getDistanceBetweenPoints3D(ox, oy, oz, fx, fy, fz) < 2.5 then
                    setElementAlpha(obj, 0)
                    setElementCollisionsEnabled(obj, false)
                    break
                end
            end
        end
    end
end

-- Cola tipo ascensor real: paradas pendientes + recogida en ruta
local pendingStops = {} -- [floor] = { openDoors=bool, callers={player,...} }
local travelDir = 0 -- -1 abajo, 0 idle, 1 arriba
local activeTarget = nil
local arriveTimer = nil
local queueProcessTimer = nil

local function floorIndex(label)
    label = tostring(label or "")
    for i, f in ipairs(floorOrder) do
        if f == label then
            return i
        end
    end
    return nil
end

local function getCabZ()
    if not isElement(elevatorObject) then
        return nil
    end
    local _, _, z = getElementPosition(elevatorObject)
    return z
end

local function notifyCallers(floor, msg)
    local stop = pendingStops[floor]
    if not stop then
        return
    end
    for _, p in ipairs(stop.callers or {}) do
        if isElement(p) then
            outputChatBox(msg, p, 120, 220, 120)
        end
    end
end

local function enqueueStop(floor, opts, player)
    floor = tostring(floor or "")
    if floor == "" or not getFloorPos(floor) then
        return false
    end
    opts = type(opts) == "table" and opts or {}
    if not pendingStops[floor] then
        pendingStops[floor] = { openDoors = opts.openDoors ~= false, callers = {} }
    else
        if opts.openDoors ~= false then
            pendingStops[floor].openDoors = true
        end
    end
    if isElement(player) then
        local callers = pendingStops[floor].callers
        local found = false
        for _, p in ipairs(callers) do
            if p == player then
                found = true
                break
            end
        end
        if not found then
            callers[#callers + 1] = player
        end
    end
    return true
end

local function clearStop(floor)
    pendingStops[tostring(floor or "")] = nil
end

local function countPending()
    local n = 0
    for _ in pairs(pendingStops) do
        n = n + 1
    end
    return n
end

local function pickNextStop(fromLabel)
    local fromIdx = floorIndex(fromLabel) or 1
    local bestUp, bestUpDist, bestDown, bestDownDist

    for floor in pairs(pendingStops) do
        local idx = floorIndex(floor)
        if idx then
            if idx > fromIdx then
                local d = idx - fromIdx
                if not bestUpDist or d < bestUpDist then
                    bestUpDist = d
                    bestUp = floor
                end
            elseif idx < fromIdx then
                local d = fromIdx - idx
                if not bestDownDist or d < bestDownDist then
                    bestDownDist = d
                    bestDown = floor
                end
            end
        end
    end

    if travelDir >= 0 and bestUp then
        return bestUp, 1
    end
    if travelDir <= 0 and bestDown then
        return bestDown, -1
    end
    if bestUp then
        return bestUp, 1
    end
    if bestDown then
        return bestDown, -1
    end
    return nil, 0
end

local function isFloorOnTheWay(fromZ, toZ, candidateZ)
    fromZ, toZ, candidateZ = tonumber(fromZ), tonumber(toZ), tonumber(candidateZ)
    if not fromZ or not toZ or not candidateZ then
        return false
    end
    local lo, hi = math.min(fromZ, toZ), math.max(fromZ, toZ)
    return candidateZ > lo + 0.4 and candidateZ < hi - 0.4
end

local processQueue

local function cancelActiveMove()
    if isTimer(arriveTimer) then
        killTimer(arriveTimer)
        arriveTimer = nil
    end
    if isElement(elevatorObject) then
        stopObject(elevatorObject)
        setElementFrozen(elevatorObject, true)
    end
    activeTarget = nil
    elevatorBusy = false
end

local function beginMoveTo(targetLabel, opts)
    opts = type(opts) == "table" and opts or {}
    local shouldOpenDoors = opts.openDoors ~= false
    targetLabel = tostring(targetLabel or "")
    local tx, ty, tz = getFloorPos(targetLabel)
    if not tx or not isElement(elevatorObject) then
        return false
    end

    local fromLabel = getElevatorFloor()
    activeTarget = targetLabel
    elevatorBusy = true

    local function finishArrival()
        arriveTimer = nil
        snapCabToFloor(targetLabel)
        setElementFrozen(elevatorObject, true)
        if shouldOpenDoors then
            openDoorsAtFloor(targetLabel)
        else
            closeDoorsAtFloor(targetLabel)
        end

        local callers = (pendingStops[targetLabel] and pendingStops[targetLabel].callers) or {}
        for _, p in ipairs(callers) do
            if isElement(p) then
                triggerEvent("crp_isla_cossi_ascensor:arrived", root, p, targetLabel, true)
            end
        end
        clearStop(targetLabel)
        activeTarget = nil
        elevatorBusy = false

        -- Espera breve con puertas abiertas y sigue la cola
        if isTimer(queueProcessTimer) then
            killTimer(queueProcessTimer)
        end
        queueProcessTimer = setTimer(function()
            queueProcessTimer = nil
            -- Cierra puertas del piso actual antes de seguir (si hay más paradas)
            if countPending() > 0 then
                closeDoorsAtFloorThen(targetLabel, function()
                    processQueue()
                end)
            else
                travelDir = 0
            end
        end, math.max(1200, getDoorAnimWaitMs()), 1)
    end

    local function startCabMove()
        local ox, oy, oz = getElementPosition(elevatorObject)
        if getDistanceBetweenPoints3D(ox, oy, oz, tx, ty, tz) < 0.25 then
            finishArrival()
            return
        end
        setElementFrozen(elevatorObject, false)
        local moveTime = calcMoveTime(oz, tz)
        moveObject(elevatorObject, moveTime, tx, ty, tz)
        if isTimer(arriveTimer) then
            killTimer(arriveTimer)
        end
        arriveTimer = setTimer(finishArrival, moveTime + 120, 1)
    end

    if fromLabel and fromLabel ~= targetLabel and isAnyDoorOpenAtFloor(fromLabel) then
        closeDoorsAtFloorThen(fromLabel, startCabMove)
    else
        startCabMove()
    end
    return true
end

processQueue = function()
    if elevatorBusy or activeTarget then
        return
    end
    if countPending() == 0 then
        travelDir = 0
        return
    end

    local current = getElevatorFloor() or "pb"
    -- Si hay petición en el piso actual, ábrelo ya
    if pendingStops[current] then
        local stop = pendingStops[current]
        if stop.openDoors ~= false then
            openDoorsAtFloor(current)
        end
        for _, p in ipairs(stop.callers or {}) do
            if isElement(p) then
                triggerEvent("crp_isla_cossi_ascensor:arrived", root, p, current, true)
            end
        end
        clearStop(current)
        if countPending() > 0 then
            if isTimer(queueProcessTimer) then
                killTimer(queueProcessTimer)
            end
            queueProcessTimer = setTimer(function()
                queueProcessTimer = nil
                closeDoorsAtFloorThen(current, processQueue)
            end, 900, 1)
        else
            travelDir = 0
        end
        return
    end

    local nextFloor, dir = pickNextStop(current)
    if not nextFloor then
        travelDir = 0
        return
    end
    travelDir = dir
    local stop = pendingStops[nextFloor]
    beginMoveTo(nextFloor, { openDoors = stop and stop.openDoors ~= false })
end

local function tryInsertOnTheWay(newFloor)
    if not activeTarget or not elevatorBusy then
        return false
    end
    local _, _, curZ = getElementPosition(elevatorObject)
    local _, _, targetZ = getFloorPos(activeTarget)
    local _, _, newZ = getFloorPos(newFloor)
    if not isFloorOnTheWay(curZ, targetZ, newZ) then
        return false
    end
    -- Interrumpe viaje actual y recoge primero (el destino original sigue en cola)
    local previous = activeTarget
    if previous and previous ~= newFloor and not pendingStops[previous] then
        enqueueStop(previous, { openDoors = true }, nil)
    end
    cancelActiveMove()
    travelDir = (newZ > curZ) and 1 or -1
    processQueue()
    return true
end

-- Compat: movimiento directo (usado por lógica legacy interna si hiciera falta)
local function moveElevatorToFloor(targetLabel, onDone, opts)
    enqueueStop(targetLabel, opts, nil)
    if not elevatorBusy then
        processQueue()
    end
    -- onDone se dispara vía arrived; si se necesita callback inmediato al encolar:
    if onDone then
        setTimer(function()
            onDone(true)
        end, 50, 1)
    end
end

function requestElevatorTrip(player, destLabel, opts)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "Jugador inválido."
    end
    if isPedInVehicle(player) then
        return false, "Debes bajar del vehículo para usar el ascensor."
    end
    if not isElement(elevatorObject) then
        return false, "El ascensor no está disponible."
    end

    local now = getTickCount()
    if lastUse[player] and now - lastUse[player] < (tonumber(cfg.useCooldownMs) or 3500) then
        return false, "Espera un momento para volver a usar el ascensor."
    end

    destLabel = parseFloorLabel(destLabel)
    if not destLabel or not getFloorPos(destLabel) then
        return false, "Piso inválido. Usa: pb, 1-19 u oficinas."
    end

    local playerFloor = getPlayerFloor(player)
    if not playerFloor then
        return false, "Debes estar junto al ascensor en tu piso."
    end

    opts = type(opts) == "table" and opts or {}
    local onCab = isOnCab(player)

    if destLabel ~= playerFloor and not onCab then
        return false, "Desde fuera solo puedes llamar el ascensor a tu piso. Entra a la cabina para ir a otro."
    end

    lastUse[player] = now

    local current = getElevatorFloor()
    if current == destLabel and not elevatorBusy then
        if opts.openDoors ~= false then
            openDoorsAtFloor(destLabel)
        end
        triggerEvent("crp_isla_cossi_ascensor:arrived", root, player, destLabel, true)
        return true, "already_here"
    end

    enqueueStop(destLabel, opts, player)

    if elevatorBusy and activeTarget then
        if tryInsertOnTheWay(destLabel) then
            return true, "queued_pickup"
        end
        return true, "queued"
    end

    processQueue()
    if activeTarget == destLabel then
        return true, onCab and "moving" or "calling"
    end
    return true, "queued"
end

function openElevatorDoors(floorLabel)
    floorLabel = parseFloorLabel(floorLabel) or tostring(floorLabel or "")
    if floorLabel == "" then
        return false, "piso_invalido"
    end
    if not isCabAtFloor(floorLabel) then
        return false, "cabina_ausente"
    end
    openDoorsAtFloor(floorLabel)
    return true, "ok"
end

function closeElevatorDoors(floorLabel)
    floorLabel = parseFloorLabel(floorLabel) or tostring(floorLabel or "")
    if floorLabel == "" then
        return false
    end
    closeDoorsAtFloor(floorLabel)
    return true
end

function isElevatorBusy()
    return elevatorBusy and true or false
end

function getElevatorCurrentFloor()
    return getElevatorFloor()
end

function isPlayerOnElevatorCab(player)
    return isOnCab(player) and true or false
end

function getPlayerElevatorFloor(player)
    return getPlayerFloor(player)
end

function isPlayerNearElevatorShaft(player, floorLabel)
    floorLabel = parseFloorLabel(floorLabel) or tostring(floorLabel or "")
    if floorLabel == "" then
        return false
    end
    return isNearShaft(player, floorLabel) and true or false
end

function getElevatorQueueCount()
    return countPending()
end

local function runElevatorTrip(player, destLabel)
    local ok, code = requestElevatorTrip(player, destLabel, { openDoors = true })
    if not ok then
        outputChatBox(tostring(code), player, 255, 80, 80)
        return
    end
    if code == "already_here" then
        outputChatBox("El ascensor ya está en " .. getDisplayFloor(destLabel) .. ".", player, 255, 200, 80)
    elseif code == "queued" or code == "queued_pickup" then
        outputChatBox("Petición en cola → " .. getDisplayFloor(destLabel) .. ".", player, 120, 220, 120)
    else
        outputChatBox("Ascensor en camino a " .. getDisplayFloor(destLabel) .. "...", player, 120, 220, 120)
    end
end

local function aptosRunning()
    local res = getResourceFromName("crp_isla_cossi_aptos")
    return res and getResourceState(res) == "running"
end

local function useElevatorCommand(player, _, floorArg, ...)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end

    -- Si el sistema de apartamentos está activo, él gestiona /ascensor + claves.
    if aptosRunning() then
        return
    end

    if isPedInVehicle(player) then
        outputChatBox("Debes bajar del vehículo para usar el ascensor.", player, 255, 80, 80)
        return
    end

    if not isElement(elevatorObject) then
        outputChatBox("El ascensor no está disponible.", player, 255, 80, 80)
        return
    end

    if elevatorBusy then
        outputChatBox("El ascensor está en movimiento, espera un momento.", player, 255, 200, 80)
        return
    end

    local now = getTickCount()
    if lastUse[player] and now - lastUse[player] < (tonumber(cfg.useCooldownMs) or 3500) then
        outputChatBox("Espera un momento para volver a usar el ascensor.", player, 255, 200, 80)
        return
    end
    lastUse[player] = now

    if not floorArg or floorArg == "" then
        outputChatBox("Ascensor Isla Filipinas: /ascensor [pb|1-19|oficinas]", player, 120, 220, 120)
        return
    end

    local destLabel = parseFloorLabel(floorArg)
    if not destLabel then
        outputChatBox("Piso inválido. Usa: pb, 1-19 u oficinas.", player, 255, 200, 80)
        return
    end

    runElevatorTrip(player, destLabel)
end

local function createElevatorCab()
    if isElement(elevatorObject) then
        destroyElement(elevatorObject)
        elevatorObject = nil
    end

    local sx, sy, sz = getFloorPos("pb")
    if not sx then
        outputDebugString("[crp_isla_cossi_ascensor] Falta posición pb en config.", 1)
        return false
    end

    elevatorObject = createObject(
        tonumber(cfg.model) or 14824,
        sx, sy, sz,
        cabRotX, cabRotY, cabRotZ
    )

    if not isElement(elevatorObject) then
        outputDebugString("[crp_isla_cossi_ascensor] No se pudo crear la cabina.", 1)
        return false
    end

    setElementInterior(elevatorObject, tonumber(cfg.interior) or 0)
    setElementDimension(elevatorObject, tonumber(cfg.dimension) or 0)
    setElementFrozen(elevatorObject, true)

    hideStaticDuplicateCabs()

    outputDebugString("[crp_isla_cossi_ascensor] Cabina en PB (" .. sx .. ", " .. sy .. ", " .. sz .. ").", 3)
    return true
end

local function bootstrapAscensorWorld()
    createElevatorCab()
    if not spawnAllDoors() then
        scheduleDoorSpawnRetry()
    else
        local current = getElevatorFloor()
        if current then
            openDoorsAtFloor(current)
        end
    end
    hideStaticDuplicateCabs()
end

local bootstrapTimer = nil

local function scheduleBootstrap()
    if isTimer(bootstrapTimer) then
        killTimer(bootstrapTimer)
    end
    bootstrapTimer = setTimer(function()
        bootstrapTimer = nil
        bootstrapAscensorWorld()
    end, 300, 1)
end

addCommandHandler("ascensor", useElevatorCommand)
addCommandHandler("asensor", useElevatorCommand)

addEventHandler("onResourceStart", resourceRoot, function()
    scheduleBootstrap()
end)

addEventHandler("crp_isla_cossi_ascensor:modelsReady", root, function()
    scheduleBootstrap()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isTimer(doorSpawnTimer) then
        killTimer(doorSpawnTimer)
        doorSpawnTimer = nil
    end
    destroyAllSpawnedDoors()
    if isElement(elevatorObject) then
        destroyElement(elevatorObject)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    lastUse[source] = nil
end)
