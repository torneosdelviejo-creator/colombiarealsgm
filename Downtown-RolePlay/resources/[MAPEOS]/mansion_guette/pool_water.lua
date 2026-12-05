--[[
  Piscina mansión Guette — agua real (nadar, bucear).
  Valores calibrados in-game con el editor de crp_water_zones.
]]

local POOL = {
    center = { 122.4750, -2006.3800 },
    width = 6.320,
    length = 6.730,
    rotation = 0.00,
    z = 6.500,
}

local poolWater = nil

local function snapEvenDown(n)
    return math.floor(n / 2) * 2
end

local function snapEvenUp(n)
    return math.ceil(n / 2) * 2
end

local function rectToCorners(center, width, length, rotationDeg)
    local cx, cy = center[1], center[2]
    local rad = math.rad(rotationDeg or 0)
    local cosA, sinA = math.cos(rad), math.sin(rad)
    local hw, hl = width * 0.5, length * 0.5
    local localPts = {
        { -hw, -hl },
        { hw, -hl },
        { hw, hl },
        { -hw, hl },
    }
    local corners = {}
    for i = 1, 4 do
        local lx, ly = localPts[i][1], localPts[i][2]
        corners[i] = {
            cx + lx * cosA - ly * sinA,
            cy + lx * sinA + ly * cosA,
        }
    end
    return corners
end

local function waterBounds(corners)
    local minX, maxX = corners[1][1], corners[1][1]
    local minY, maxY = corners[1][2], corners[1][2]
    for i = 2, 4 do
        minX = math.min(minX, corners[i][1])
        maxX = math.max(maxX, corners[i][1])
        minY = math.min(minY, corners[i][2])
        maxY = math.max(maxY, corners[i][2])
    end
    return {
        minX = snapEvenDown(minX),
        maxX = snapEvenUp(maxX),
        minY = snapEvenDown(minY),
        maxY = snapEvenUp(maxY),
    }
end

local function destroyPool()
    if isElement(poolWater) then
        destroyElement(poolWater)
    end
    poolWater = nil
end

local function createPool()
    destroyPool()

    local corners = rectToCorners(POOL.center, POOL.width, POOL.length, POOL.rotation)
    local b = waterBounds(corners)
    local z = POOL.z

    poolWater = createWater(
        b.minX, b.minY, z,
        b.maxX, b.minY, z,
        b.minX, b.maxY, z,
        b.maxX, b.maxY, z,
        false
    )

    if not isElement(poolWater) then
        outputDebugString(
            "[mansion_guette] createWater piscina falló (" ..
            b.minX .. "," .. b.minY .. " → " .. b.maxX .. "," .. b.maxY .. " z=" .. z .. ")",
            1
        )
        return false
    end

    setWaterLevel(poolWater, z)
    outputDebugString("[mansion_guette] Piscina creada z=" .. z, 3)
    return true
end

addEventHandler("onResourceStart", resourceRoot, function()
    setTimer(createPool, 400, 1)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    destroyPool()
end)
