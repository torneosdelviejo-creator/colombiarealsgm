--[[
  Casas custom 51118 (casa_playa) — no van en .map (newmodels_red).
  uids 510 y 514 de crp_objetos.
]]

local kitObjects = {}
local spawnTimer = nil

local HOUSES = {
    {
        uid = 510,
        token = "casa_playa",
        x = 169.888,
        y = -1934.065,
        z = 3.2912159,
        rx = 0,
        ry = 0,
        rz = 0,
        scale = 1,
        interior = 0,
        dimension = 0,
    },
    {
        uid = 514,
        token = "casa_playa",
        x = 139.54611,
        y = -1924.3386,
        z = 3.2995801,
        rx = 0,
        ry = 0,
        rz = 180.0899,
        scale = 1,
        interior = 0,
        dimension = 0,
    },
}

local function destroyHouses()
    for i = 1, #kitObjects do
        local obj = kitObjects[i]
        if isElement(obj) then
            destroyElement(obj)
        end
    end
    kitObjects = {}
end

local function spawnHouses()
    if not areConHouseModelsReady() then
        return false
    end

    destroyHouses()

    local spawned = 0
    for i = 1, #HOUSES do
        local h = HOUSES[i]
        local obj = createConHouseObject(
            h.token,
            h.x, h.y, h.z,
            h.rx, h.ry, h.rz,
            h.interior, h.dimension,
            h.scale
        )
        if isElement(obj) then
            setElementData(obj, "con_house:uid", h.uid, false)
            setElementData(obj, "con_house:part", h.token, false)
            kitObjects[#kitObjects + 1] = obj
            spawned = spawned + 1
        else
            outputDebugString(
                "[con_house] Casa uid " .. tostring(h.uid) .. " falló al crear.",
                1
            )
        end
    end

    if spawned > 0 then
        outputDebugString("[con_house] Casas spawneadas: " .. spawned, 3)
    end
    return spawned > 0
end

local function scheduleSpawn(delayMs)
    if isTimer(spawnTimer) then
        killTimer(spawnTimer)
    end
    spawnTimer = setTimer(function()
        spawnTimer = nil
        if not spawnHouses() then
            scheduleSpawn(1500)
        end
    end, delayMs or 500, 1)
end

addEventHandler("onResourceStart", resourceRoot, function()
    scheduleSpawn(800)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isTimer(spawnTimer) then
        killTimer(spawnTimer)
    end
    spawnTimer = nil
    destroyHouses()
end)

addEventHandler("con_house:modelsReady", root, function()
    scheduleSpawn(200)
end)
