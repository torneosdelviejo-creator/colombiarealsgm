function getDoorRestrictionZone()
    return ConfigCeldasDoorZone
end

local cellMarker = nil
local cellMarkerAttached = false

local CELDA_MARKER_OPTS = {
    subLabel = "▼",
    labelScale = 1.0,
    subLabelScale = 1.25,
    labelColor = { 255, 255, 255, 255 },
    subLabelColor = { 120, 200, 255, 255 },
    subLabelGap = 8,
    subLabelBounce = 0.18,
    auraRGB = { 80, 180, 255 },
    maxDrawDist = 40,
    floorAuraDist = 28,
    showFloorAura = true,
    zOffset = 0.28,
    bounce = 0.12,
    floorRadius = 0.95,
    floorRadiusPulse = 0.22,
    rotationSpeed = 0.85,
}

local function destroyCellMarker()
    if isElement(cellMarker) then
        if exports.dx_world_markers and exports.dx_world_markers.detachWorldIcon then
            exports.dx_world_markers:detachWorldIcon(cellMarker)
        end
        destroyElement(cellMarker)
    end
    cellMarker = nil
    cellMarkerAttached = false
end

local function attachCellWorldMarker(marker, label, retriesLeft)
    if not isElement(marker) or cellMarkerAttached then
        return
    end

    local dxRes = getResourceFromName("dx_world_markers")
    if not dxRes or getResourceState(dxRes) ~= "running" then
        retriesLeft = retriesLeft or 8
        if retriesLeft > 0 then
            setTimer(attachCellWorldMarker, 400, 1, marker, label, retriesLeft - 1)
        end
        return
    end

    local dxw = exports.dx_world_markers
    if not dxw or not dxw.attachWorldIcon then
        retriesLeft = retriesLeft or 8
        if retriesLeft > 0 then
            setTimer(attachCellWorldMarker, 400, 1, marker, label, retriesLeft - 1)
        end
        return
    end

    local opts = {}
    for k, v in pairs(CELDA_MARKER_OPTS) do
        opts[k] = v
    end
    opts.label = tostring(label or "Tu celda")

    if dxw:attachWorldIcon(marker, opts) then
        cellMarkerAttached = true
    end
end

addEvent("celdas:showMarker", true)
addEventHandler("celdas:showMarker", root, function(label, cx, cy, cz, interior, dimension)
    destroyCellMarker()

    local x, y, z = tonumber(cx), tonumber(cy), tonumber(cz)
    if not x or not y or not z then
        return
    end

    local int = tonumber(interior) or 0
    local dim = tonumber(dimension) or 0

    cellMarker = createMarker(x, y, z, "cylinder", 1.1, 0, 0, 0, 0)
    if not cellMarker then
        return
    end
    setElementInterior(cellMarker, int)
    setElementDimension(cellMarker, dim)
    setElementData(cellMarker, "celdas:worldMarker", true, false)

    attachCellWorldMarker(cellMarker, label)
    outputChatBox("[Cárcel] Tu celda asignada: " .. tostring(label or "—"), 120, 200, 255)
end)

addEvent("celdas:clearMarker", true)
addEventHandler("celdas:clearMarker", root, function()
    destroyCellMarker()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    destroyCellMarker()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName == "arrestos:celdaId" and not getElementData(localPlayer, "arrestos:celdaId") then
        destroyCellMarker()
    end
end)

addEventHandler("onClientResourceStart", root, function(res)
    if res == getResourceFromName("dx_world_markers") and isElement(cellMarker) then
        cellMarkerAttached = false
        attachCellWorldMarker(cellMarker, getElementData(localPlayer, "arrestos:celdaLabel") or "Tu celda")
    end
end)
