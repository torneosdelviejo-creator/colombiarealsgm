CRPMath = {}

local rad = math.rad
local cos = math.cos
local sin = math.sin
local sqrt = math.sqrt

function CRPMath.clamp(value, minValue, maxValue)
    if value < minValue then
        return minValue
    end
    if value > maxValue then
        return maxValue
    end
    return value
end

function CRPMath.floorPositive(value)
    return math.max(1, math.floor((value or 0) + 0.5))
end

function CRPMath.distance2D(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return sqrt(dx * dx + dy * dy)
end

function CRPMath.worldToMap(worldX, worldY, textureSize, worldSize)
    local half = worldSize * 0.5
    local mapX = ((worldX + half) / worldSize) * textureSize
    local mapY = textureSize - (((worldY + half) / worldSize) * textureSize)
    return mapX, mapY
end

function CRPMath.mapToWorld(mapX, mapY, textureSize, worldSize)
    local half = worldSize * 0.5
    local worldX = (mapX / textureSize) * worldSize - half
    local worldY = ((textureSize - mapY) / textureSize) * worldSize - half
    return worldX, worldY
end

function CRPMath.normalizeAngle(angle)
    angle = angle % 360
    if angle < 0 then
        angle = angle + 360
    end
    return angle
end

function CRPMath.rotate2D(offsetX, offsetY, angleDeg)
    local a = rad(angleDeg)
    local c, s = cos(a), sin(a)
    return offsetX * c - offsetY * s, offsetX * s + offsetY * c
end

function CRPMath.getElementRotation2D(element)
    local _, _, rot = getElementRotation(element)
    return rot
end

function CRPMath.getMapViewSize(zoomFactor, textureSize, worldSize)
    local worldSpan = (worldSize * 0.5) / zoomFactor
    return worldSpan * (textureSize / worldSize)
end

function CRPMath.getUnitsPerPixel(screenSize, zoomFactor, textureSize, worldSize)
    local viewSize = CRPMath.getMapViewSize(zoomFactor, textureSize, worldSize)
    return viewSize / screenSize
end
