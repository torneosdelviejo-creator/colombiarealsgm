--[[
    Deshuesadero — Cliente.
    Engancha un icono visual (dx_world_markers) al marker invisible del deshuesadero:
    aura giratoria en el suelo + texto flotante "DESHUESADERO" arriba.
]]

local attached = {}

local WORLD_MARKER_OPTS = {
    label            = "DESHUESADERO",
    labelScale       = 1.4,
    labelColor       = { 255, 90, 90, 255 },
    auraRGB          = { 255, 60, 60 },
    maxDrawDist      = 70,
    floorAuraDist    = 40,
    showFloorAura    = true,
    zOffset          = 1.4,
    bounce           = 0.30,
    floorRadius      = 1.8,
    floorRadiusPulse = 0.35,
    rotationSpeed    = 1.0,
}

local function attachVisuals(marker, retriesLeft)
    if not isElement(marker) or getElementType(marker) ~= "marker" then return end
    if attached[marker] then return end

    -- Forzar que el cilindro rojo no se vea: lo controla totalmente dx_world_markers.
    setMarkerColor(marker, 0, 255, 0, 0)

    local dxRes = getResourceFromName("dx_world_markers")
    if not dxRes or getResourceState(dxRes) ~= "running" then
        retriesLeft = retriesLeft or 5
        if retriesLeft > 0 then
            setTimer(attachVisuals, 800, 1, marker, retriesLeft - 1)
        else
            outputDebugString("[deshuasadero] dx_world_markers no está running.", 1)
        end
        return
    end

    local dxw = exports.dx_world_markers
    if not dxw or not dxw.attachWorldIcon then
        retriesLeft = retriesLeft or 5
        if retriesLeft > 0 then
            setTimer(attachVisuals, 500, 1, marker, retriesLeft - 1)
        end
        return
    end

    local ok = dxw:attachWorldIcon(marker, WORLD_MARKER_OPTS)
    if not ok then
        outputDebugString("[deshuasadero] attachWorldIcon devolvió false.", 2)
        return
    end
    attached[marker] = true
end

local function detachVisuals(marker)
    if not marker then return end
    local dxw = exports.dx_world_markers
    if dxw and dxw.detachWorldIcon then
        dxw:detachWorldIcon(marker)
    end
    attached[marker] = nil
end

local function scanAndAttach()
    for _, m in ipairs(getElementsByType("marker", root, true)) do
        if getElementData(m, "isDeshuesadero") and not attached[m] then
            attachVisuals(m)
        end
    end
end

-- Cuando el marker entra al stream del cliente.
addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "marker" and getElementData(source, "isDeshuesadero") then
        attachVisuals(source)
    end
end)

-- Cuando el marker recibe la data (race de sincronización al arrancar el server).
addEventHandler("onClientElementDataChange", root, function(key, _, newVal)
    if key == "isDeshuesadero" and newVal and getElementType(source) == "marker" then
        attachVisuals(source)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    scanAndAttach()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for m in pairs(attached) do
        detachVisuals(m)
    end
end)
