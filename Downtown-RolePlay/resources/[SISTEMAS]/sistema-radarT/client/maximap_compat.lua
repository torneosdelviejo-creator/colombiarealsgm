--[[
    Puente de compatibilidad con "maximap".
    El nuevo sistema-radarT reemplaza al recurso maximap (mapa grande F11), así que
    aquí se replican sus exports y su render de zonas para que ningún recurso que
    dependiera de maximap (p. ej. crp_conquistas) se rompa al apagarlo.

    Nota: las radararea nativas (createRadarArea, incluidas las de conquistas con
    parpadeo) se dibujan directamente, por lo que las zonas se ven aunque nadie
    llame a setCustomMapZones.
]]

CRPMaximapCompat = {
    customZones = {},
    state = {
        image = nil,
        r = 255, g = 255, b = 255, a = 255,
        zoomRate = 0.1,
        movementSpeed = 5,
        minZoom = 0.5,
        maxZoom = 8,
    },
}

local abs = math.abs

local function clampNumber(value, minValue, maxValue)
    if CRPMath and CRPMath.clamp then
        return CRPMath.clamp(value, minValue, maxValue)
    end
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

-- Rectángulo con semántica de radararea: esquina NO en (wx, wy),
-- sizeX hacia el este y sizeY hacia el sur (Y decrece).
local function drawWorldRect(worldToScreen, wx, wy, sx, sy, r, g, b, a)
    if not sx or not sy then
        return
    end
    local x1, y1 = worldToScreen(wx, wy)
    local x2, y2 = worldToScreen(wx + sx, wy - sy)
    local left = math.min(x1, x2)
    local top = math.min(y1, y2)
    dxDrawRectangle(left, top, abs(x2 - x1), abs(y2 - y1), tocolor(r or 255, g or 255, b or 255, a or 100), false)
end

-- Dibuja radararea nativas + zonas custom en el mapa grande (llamado desde bigmap.lua).
function CRPMaximapCompat.drawOnBigmap(worldToScreen)
    if type(worldToScreen) ~= "function" then
        return
    end

    -- Pulso de parpadeo idéntico al de maximap.
    local aFactor = abs(getTickCount() % 1000 - 500) / 500

    for _, area in ipairs(getElementsByType("radararea")) do
        if isElement(area) then
            local wx, wy = getElementPosition(area)
            local sx, sy = getRadarAreaSize(area)
            local r, g, b, a = getRadarAreaColor(area)
            if isRadarAreaFlashing(area) then
                a = (a or 255) * aFactor
            end
            drawWorldRect(worldToScreen, wx, wy, sx, sy, r, g, b, a)
        end
    end

    for _, zone in ipairs(CRPMaximapCompat.customZones) do
        local a = zone.a or 100
        if zone.flashing then
            a = a * aFactor
        end
        drawWorldRect(
            worldToScreen,
            zone.x, zone.y,
            zone.w or zone.width, zone.d or zone.depth,
            zone.r, zone.g, zone.b, a
        )
    end
end

------------------------------------------------------------
-- Exports compatibles con maximap
------------------------------------------------------------

function setCustomMapZones(zones)
    if type(zones) ~= "table" then
        return false
    end
    CRPMaximapCompat.customZones = zones
    return true
end

function getCustomMapZones()
    return CRPMaximapCompat.customZones
end

function setBlipShowingOnMaximap(blip, toggle)
    if isElement(blip) and getElementType(blip) == "blip" and type(toggle) == "boolean" then
        return setElementData(blip, "DoNotDrawOnMaximap", not toggle, false)
    end
    return false
end

function getBlipShowingOnMaximap(blip)
    if isElement(blip) and getElementType(blip) == "blip" then
        return not getElementData(blip, "DoNotDrawOnMaximap")
    end
    return false
end

function isPlayerMapVisible()
    return (CRPBigmap and CRPBigmap.open) or false
end

function setPlayerMapVisible(newToggle)
    if type(newToggle) ~= "boolean" then
        return false
    end
    if CRPBigmap and CRPBigmap.setOpen then
        CRPBigmap.setOpen(newToggle)
        return true
    end
    return false
end

function getMapFromWorldPosition(worldX, worldY)
    if CRPBigmap and CRPBigmap.worldToScreen then
        return CRPBigmap.worldToScreen(worldX, worldY)
    end
    return 0, 0
end

function getWorldFromMapPosition(mapX, mapY)
    if CRPBigmap and CRPBigmap.screenToWorld then
        return CRPBigmap.screenToWorld(mapX, mapY)
    end
    return 0, 0
end

function getPlayerMapBoundingBox()
    local screenW, screenH = guiGetScreenSize()
    if CRPBigmap and CRPBigmap.screenToWorld then
        local x1, y1 = CRPBigmap.screenToWorld(0, 0)
        local x2, y2 = CRPBigmap.screenToWorld(screenW, screenH)
        return x1, y1, x2, y2
    end
    return 0, 0, 0, 0
end

-- Compat: el nuevo mapa no admite reencuadre externo; se acepta sin romper.
function setPlayerMapBoundingBox(startX, startY, endX, endY)
    return type(startX) == "number" and type(startY) == "number"
        and type(endX) == "number" and type(endY) == "number"
end

function getPlayerMapImage()
    if CRPMaximapCompat.state.image then
        return CRPMaximapCompat.state.image
    end
    local theme = Config and Config.getActiveTheme and Config.getActiveTheme()
    return theme and theme.path or nil
end

-- Compat: el fondo del mapa se controla por temas (Config.map.themes); se guarda
-- la referencia y se acepta la llamada para no romper recursos que la usen.
function setPlayerMapImage(image, tLX, tLY, lRX, lRY)
    if image == nil then
        CRPMaximapCompat.state.image = nil
        return true
    end
    if type(image) == "string" then
        CRPMaximapCompat.state.image = image
        return true
    end
    return false
end

function setPlayerMapColor(r, g, b, a)
    local color = tocolor(r or 255, g or 255, b or 255, a or 255)
    if color then
        local s = CRPMaximapCompat.state
        s.r, s.g, s.b, s.a = r or 255, g or 255, b or 255, a or 255
        return true
    end
    return false
end

function getPlayerMapColor()
    local s = CRPMaximapCompat.state
    return s.r, s.g, s.b, s.a
end

function getPlayerMapMovementSpeed()
    return CRPMaximapCompat.state.movementSpeed
end

function setPlayerMapMovementSpeed(s)
    if type(s) == "number" then
        CRPMaximapCompat.state.movementSpeed = s
        return true
    end
    return false
end

function getPlayerMapZoomFactor()
    return (CRPBigmap and CRPBigmap.zoom) or 1
end

function setPlayerMapZoomFactor(z)
    if type(z) == "number" and CRPBigmap then
        local s = CRPMaximapCompat.state
        CRPBigmap.zoom = clampNumber(z, s.minZoom, s.maxZoom)
        return true
    end
    return false
end

function getPlayerMapZoomRate()
    return CRPMaximapCompat.state.zoomRate
end

function setPlayerMapZoomRate(z)
    if type(z) == "number" then
        CRPMaximapCompat.state.zoomRate = z
        return true
    end
    return false
end

function getPlayerMapMinZoomLimit()
    return CRPMaximapCompat.state.minZoom
end

function setPlayerMapMinZoomLimit(l)
    if type(l) == "number" then
        CRPMaximapCompat.state.minZoom = l
        return true
    end
    return false
end

function getPlayerMapMaxZoomLimit()
    return CRPMaximapCompat.state.maxZoom
end

function setPlayerMapMaxZoomLimit(l)
    if type(l) == "number" then
        CRPMaximapCompat.state.maxZoom = l
        return true
    end
    return false
end
