--[[
  Registro de celdas, camas (1812) y puertas (1492) para arrestos y cr_puertas_1492.
]]

local cfg = ConfigCeldas or {}
local zone = ConfigCeldasDoorZone or {}
local prisonZone = ConfigCeldasPrisonZone or {}
local arrestCfg = ConfigCeldasArrest or {}

local CELL_REGISTRY = {}
local CELL_ORDER = {}
local playerCell = {}

local BLOCK_NAME = { [0] = "A", [1] = "B" }

local function cellCenterY(rowCfg, cellIndex)
    local startY = rowCfg.cellYStart
    local endY = rowCfg.cellYEnd
    local n = math.max(1, (cfg.cellCount or 8) - 1)
    return startY + (cellIndex - 1) * ((endY - startY) / n)
end

local function buildCellRegistry()
    CELL_REGISTRY = {}
    CELL_ORDER = {}

    local rows = {
        { row = 0, rowCfg = cfg.row1 },
        { row = 1, rowCfg = cfg.row2 },
    }

    for _, rowData in ipairs(rows) do
        local rowCfg = rowData.rowCfg
        if rowCfg then
            for cell = 0, (cfg.cellCount or 8) - 1 do
                for floor = 0, 1 do
                    local cy = cellCenterY(rowCfg, cell + 1)
                    local cz = cfg.floor1MarkerZ or cfg.floor1CellZ or 11.115891456604
                    if floor == 1 then
                        cz = cfg.floor2MarkerZ or cfg.floor2Z or 16.322895050049
                    end
                    local id = string.format("r%d_c%d_f%d", rowData.row, cell, floor)
                    local label = string.format(
                        "Celda %s-%d · Piso %d",
                        BLOCK_NAME[rowData.row] or "?",
                        cell + 1,
                        floor + 1
                    )
                    CELL_REGISTRY[id] = {
                        id = id,
                        row = rowData.row,
                        cell = cell,
                        floor = floor,
                        label = label,
                        centerX = rowCfg.centerX,
                        centerY = cy,
                        centerZ = cz,
                        occupied = nil,
                        bed = nil,
                        door = nil,
                    }
                    CELL_ORDER[#CELL_ORDER + 1] = id
                end
            end
        end
    end
end

local function isInBounds(bounds, x, y, z, interior, dimension)
    if type(bounds) ~= "table" then
        return true
    end
    return interior == (tonumber(bounds.interior) or 0)
        and dimension == (tonumber(bounds.dimension) or 0)
        and x >= (tonumber(bounds.minX) or -math.huge)
        and x <= (tonumber(bounds.maxX) or math.huge)
        and y >= (tonumber(bounds.minY) or -math.huge)
        and y <= (tonumber(bounds.maxY) or math.huge)
        and z >= (tonumber(bounds.minZ) or -math.huge)
        and z <= (tonumber(bounds.maxZ) or math.huge)
end

local function isInDoorZone(x, y, z, interior, dimension)
    return isInBounds(zone, x, y, z, interior, dimension)
end

function isInPrisonZone(x, y, z, interior, dimension)
    return isInBounds(prisonZone, x, y, z, interior, dimension)
end

local function getSentenceMinutes(player, key)
    if not isElement(player) then
        return 0
    end
    local raw = getElementData(player, key)
    if raw == nil or raw == false then
        return 0
    end
    local n = tonumber(raw)
    if not n or n <= 0 then
        return 0
    end
    return n
end

function isServingPrisonSentence(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if getSentenceMinutes(player, "ajail") > 0 then
        return true
    end
    -- El jail OOC (web y /jail) se cumple recogiendo bolsas, no en celda.
    if getElementData(player, "comunitaria") == 1 then
        return false
    end
    return getSentenceMinutes(player, "tjail") > 0
end

local function cleanupOrphanCellAssignment(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if isServingPrisonSentence(player) then
        return
    end
    if getPlayerCellId(player) then
        releasePlayerCell(player)
    end
end

local function playerMustStayInPrison(player)
    return isServingPrisonSentence(player)
end

local function ejectPlayerFromVehicle(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if not isPedInVehicle(player) then
        return false
    end
    removePedFromVehicle(player)
    setElementVelocity(player, 0, 0, 0)
    toggleAllControls(player, true, true, true)
    return true
end

function enforcePlayerPrisonBounds(player, punish)
    if not isServingPrisonSentence(player) then
        cleanupOrphanCellAssignment(player)
        return false
    end

    local px, py, pz = getElementPosition(player)
    local pint = getElementInterior(player)
    local pdim = getElementDimension(player)
    if isPedInVehicle(player) then
        local veh = getPedOccupiedVehicle(player)
        if veh and isElement(veh) then
            px, py, pz = getElementPosition(veh)
            pint = getElementInterior(veh)
            pdim = getElementDimension(veh)
        end
    end

    if isInPrisonZone(px, py, pz, pint, pdim) then
        return false
    end

    local wasInVehicle = isPedInVehicle(player)
    ejectPlayerFromVehicle(player)

    local cellId = getPlayerCellId(player)
    local moved = false
    if cellId and CELL_REGISTRY[cellId] then
        moved = sendPlayerToAssignedCell(player) == true
    else
        moved = select(1, assignPlayerToCell(player, tonumber(arrestCfg.preferFloor) or 0)) == true
    end

    if not moved then
        return false
    end

    if wasInVehicle then
        outputChatBox(
            "[Cárcel] Evadiste en vehículo: fuiste bajado y regresado a tu celda.",
            player, 255, 120, 80
        )
    else
        outputChatBox(
            "[Cárcel] Saliste de la zona permitida. Has sido regresado a tu celda.",
            player, 255, 120, 80
        )
    end

    if punish then
        local extra = tonumber(prisonZone.evasionPenaltyMinutes) or 20
        local tjail = getSentenceMinutes(player, "tjail")
        local ajail = getSentenceMinutes(player, "ajail")
        if tjail > 0 then
            local newT = tjail + extra
            setElementData(player, "tjail", newT)
            local userID = exports.players and exports.players.getUserID and exports.players:getUserID(player)
            if userID and exports.sql and exports.sql.query_free then
                exports.sql:query_free(
                    "UPDATE wcf1_user SET tjail = " .. tonumber(newT) .. " WHERE userID = " .. tonumber(userID)
                )
            end
            outputChatBox(
                "[Cárcel] Evadiste el jail: +" .. extra .. " minutos de sanción.",
                player, 255, 80, 80
            )
        elseif ajail > 0 then
            local newT = ajail + extra
            setElementData(player, "ajail", newT)
            local charID = exports.players and exports.players.getCharacterID and exports.players:getCharacterID(player)
            if charID and exports.sql and exports.sql.query_free then
                exports.sql:query_free(
                    "UPDATE characters SET ajail = " .. tonumber(newT) .. " WHERE characterID = " .. tonumber(charID)
                )
            end
            outputChatBox(
                "[Cárcel] Evadiste el arresto: +" .. extra .. " minutos de condena.",
                player, 255, 80, 80
            )
        end
    end

    return true
end

local function matchCellForObject(x, y, z, model)
    local bestId, bestScore = nil, math.huge
    for id, cell in pairs(CELL_REGISTRY) do
        if math.abs(z - cell.centerZ) < 2.8 then
            local dy = math.abs(y - cell.centerY)
            if dy < 4.5 then
                local score = dy * dy + math.abs(z - cell.centerZ) * 4
                if model == 1492 or model == 1491 then
                    if cell.row == 0 and x > cell.centerX + 2 then
                        score = score + 80
                    elseif cell.row == 1 and x < cell.centerX - 2 then
                        score = score + 80
                    else
                        score = score + math.abs(x - cell.centerX) * 0.25
                    end
                else
                    score = score + math.abs(x - cell.centerX) * 0.3
                end
                if score < bestScore then
                    bestScore = score
                    bestId = id
                end
            end
        end
    end
    return bestId
end

local function scanMapObjects()
    for _, obj in ipairs(getElementsByType("object", root)) do
        local model = getElementModel(obj)
        if model == 1812 or model == 1492 or model == 1491 then
            local x, y, z = getElementPosition(obj)
            if isInDoorZone(x, y, z, getElementInterior(obj), getElementDimension(obj)) then
                local cellId = matchCellForObject(x, y, z, model)
                local cell = cellId and CELL_REGISTRY[cellId]
                if cell then
                    if model == 1812 and not cell.bed then
                        local rx, ry, rz = getElementRotation(obj)
                        cell.bed = { x = x, y = y, z = z, rx = rx, ry = ry, rz = rz, element = obj }
                    elseif (model == 1492 or model == 1491) and not cell.door then
                        cell.door = obj
                        setElementData(obj, "puerta1492:cellId", cellId, true)
                    end
                end
            end
        end
    end
end

function getCellIdAtPosition(x, y, z, interior, dimension)
    if not isInDoorZone(x, y, z, interior or 0, dimension or 0) then
        return nil
    end
    return matchCellForObject(x, y, z, 1492)
end

function getPlayerCellId(player)
    if not isElement(player) then
        return nil
    end
    return playerCell[player] or getElementData(player, "arrestos:celdaId")
end

local function getMarkerPosition(cell)
    local moff = arrestCfg.markerOffset or { x = -0.72, y = 0, z = -0.22 }
    return cell.centerX + (moff.x or 0),
        cell.centerY + (moff.y or 0),
        cell.centerZ + (moff.z or 0)
end

local function applyBedPose(player, cell)
    if not isElement(player) or not cell or not cell.bed then
        return false
    end
    ejectPlayerFromVehicle(player)
    local bed = cell.bed
    local off = arrestCfg.bedOffset or { x = 0.05, y = 0, z = 0.28 }
    setElementInterior(player, tonumber(arrestCfg.interior) or 0)
    setElementDimension(player, tonumber(arrestCfg.dimension) or 0)
    setElementPosition(player, bed.x + (off.x or 0), bed.y + (off.y or 0), bed.z + (off.z or 0.28))
    setElementRotation(player, 0, 0, (bed.rz or 0) + (tonumber(arrestCfg.bedRotOffset) or 90))

    local enter = arrestCfg.lieAnimationEnter or { block = "INT_HOUSE", anim = "BED_In_L", duration = 2800 }
    local idle = arrestCfg.lieAnimationIdle or { block = "INT_HOUSE", anim = "BED_Loop_L" }
    local enterMs = tonumber(enter.duration) or 2800

    setPedAnimation(
        player,
        enter.block or "INT_HOUSE",
        enter.anim or "BED_In_L",
        enterMs, false, false, false, false
    )

    local cellId = cell.id
    setTimer(function()
        if not isElement(player) then
            return
        end
        if getPlayerCellId(player) ~= cellId then
            return
        end
        setPedAnimation(
            player,
            idle.block or "INT_HOUSE",
            idle.anim or "BED_Loop_L",
            -1, true, false, false, false
        )
    end, enterMs + 120, 1)

    return true
end

function releasePlayerCell(player)
    if not isElement(player) then
        return false
    end
    local cellId = playerCell[player] or getElementData(player, "arrestos:celdaId")
    if cellId and CELL_REGISTRY[cellId] and CELL_REGISTRY[cellId].occupied == player then
        CELL_REGISTRY[cellId].occupied = nil
    end
    playerCell[player] = nil
    removeElementData(player, "arrestos:celdaId")
    removeElementData(player, "arrestos:celdaLabel")
    removeElementData(player, "arrestos:celdaX")
    removeElementData(player, "arrestos:celdaY")
    removeElementData(player, "arrestos:celdaZ")
    setPedAnimation(player, false)
    triggerClientEvent(player, "celdas:clearMarker", player)
    return true
end

function assignPlayerToCell(player, preferFloor)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "invalid_player"
    end

    if not isServingPrisonSentence(player) then
        cleanupOrphanCellAssignment(player)
        return false, "not_sentenced"
    end

    releasePlayerCell(player)

    local floors = { tonumber(preferFloor) or 0, 1 }
    for _, floor in ipairs(floors) do
        for _, cellId in ipairs(CELL_ORDER) do
            local cell = CELL_REGISTRY[cellId]
            if cell and cell.floor == floor and not cell.occupied and cell.bed then
                cell.occupied = player
                playerCell[player] = cellId

                setElementData(player, "arrestos:celdaId", cellId, true)
                setElementData(player, "arrestos:celdaLabel", cell.label, true)
                local mx, my, mz = getMarkerPosition(cell)
                setElementData(player, "arrestos:celdaX", mx, true)
                setElementData(player, "arrestos:celdaY", my, true)
                setElementData(player, "arrestos:celdaZ", mz, true)

                applyBedPose(player, cell)

                if isElement(cell.door) and exports.cr_puertas_1492 and exports.cr_puertas_1492.setDoorLocked then
                    exports.cr_puertas_1492:setDoorLocked(cell.door, true)
                end

                triggerClientEvent(
                    player, "celdas:showMarker", player,
                    cell.label, mx, my, mz,
                    tonumber(arrestCfg.interior) or 0,
                    tonumber(arrestCfg.dimension) or 0
                )

                return true, cellId, cell.label
            end
        end
    end
    return false, "no_free_cell"
end

function sendPlayerToAssignedCell(player)
    local cellId = getPlayerCellId(player)
    if not cellId then
        return false
    end
    local cell = CELL_REGISTRY[cellId]
    if not cell or not cell.bed then
        return false
    end
    applyBedPose(player, cell)
    local mx, my, mz = getMarkerPosition(cell)
    triggerClientEvent(
        player, "celdas:showMarker", player,
        cell.label, mx, my, mz,
        tonumber(arrestCfg.interior) or 0,
        tonumber(arrestCfg.dimension) or 0
    )
    return true
end

function getDoorRestrictionZone()
    return ConfigCeldasDoorZone
end

addEventHandler("onPlayerQuit", root, function()
    releasePlayerCell(source)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    buildCellRegistry()
    setTimer(function()
        for _, player in ipairs(getElementsByType("player")) do
            if isServingPrisonSentence(player) then
                enforcePlayerPrisonBounds(player, false)
            else
                cleanupOrphanCellAssignment(player)
            end
        end
    end, 30000, 0)
    -- Revisión más frecuente si evaden en vehículo (posición del vehículo cuenta fuera de zona)
    setTimer(function()
        for _, player in ipairs(getElementsByType("player")) do
            if isServingPrisonSentence(player) and isPedInVehicle(player) then
                enforcePlayerPrisonBounds(player, false)
            end
        end
    end, 8000, 0)
    setTimer(function()
        buildCellRegistry()
        scanMapObjects()
        local beds, doors = 0, 0
        for _, cell in pairs(CELL_REGISTRY) do
            if cell.bed then beds = beds + 1 end
            if cell.door then doors = doors + 1 end
        end
        outputDebugString(
            "[carcel-celdas-la-modelo] Celdas: " .. #CELL_ORDER .. " | camas=" .. beds .. " | puertas=" .. doors,
            3
        )
    end, 1200, 1)
end)

addEventHandler("onPlayerSpawn", root, function()
    local player = source
    setTimer(function()
        if not isElement(player) then
            return
        end
        if isServingPrisonSentence(player) then
            enforcePlayerPrisonBounds(player, false)
        else
            cleanupOrphanCellAssignment(player)
        end
    end, 500, 1)
end)

addEventHandler("onCharacterLogin", root, function()
    local player = source
    setTimer(function()
        if not isElement(player) then
            return
        end
        if not isServingPrisonSentence(player) then
            cleanupOrphanCellAssignment(player)
            return
        end
        local cellId = getPlayerCellId(player)
        local cell = cellId and CELL_REGISTRY[cellId]
        if cell and cell.bed then
            sendPlayerToAssignedCell(player)
        else
            assignPlayerToCell(player, tonumber(arrestCfg.preferFloor) or 0)
        end
    end, 1500, 1)
end)
