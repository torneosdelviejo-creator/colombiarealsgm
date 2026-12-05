--[[
  Kit mansión (51115 mh1 + 51116 mh2) — no va en .map (modelos custom vía newmodels_red).
  Posición exportada de crp_objetos uid 121/122.
]]

local kitObjects = {}
local spawnTimer = nil

local KIT = {
    x = 144.01062,
    y = -1984.8043,
    z = 4.5814271,
    rx = 0,
    ry = 0,
    rz = 359.72992,
    interior = 0,
    dimension = 0,
}

local function destroyKit()
    for i = 1, #kitObjects do
        local obj = kitObjects[i]
        if isElement(obj) then
            destroyElement(obj)
        end
    end
    kitObjects = {}
end

local function spawnKit()
    if not areGuetteModelsReady() then
        return false
    end

    destroyKit()

    local parts = getGuetteKitParts()
    local spawned = 0

    for i = 1, #parts do
        local token = parts[i]
        local obj = createGuetteObject(
            token,
            KIT.x, KIT.y, KIT.z,
            KIT.rx, KIT.ry, KIT.rz,
            KIT.interior, KIT.dimension,
            1
        )
        if isElement(obj) then
            setElementData(obj, "mansion_guette:kitPart", token, false)
            kitObjects[#kitObjects + 1] = obj
            spawned = spawned + 1
        else
            outputDebugString(
                "[mansion_guette] Kit parte " .. tostring(token) .. " falló al crear.",
                1
            )
        end
    end

    if spawned > 0 then
        outputDebugString(
            "[mansion_guette] Kit spawneado (" .. spawned .. " piezas) en "
                .. KIT.x .. ", " .. KIT.y .. ", " .. KIT.z,
            3
        )
    end

    return spawned > 0
end

local function scheduleKitSpawn(delayMs)
    if isTimer(spawnTimer) then
        killTimer(spawnTimer)
    end
    spawnTimer = setTimer(function()
        spawnTimer = nil
        if not spawnKit() then
            scheduleKitSpawn(1500)
        end
    end, tonumber(delayMs) or 800, 1)
end

addEventHandler("mansion_guette:modelsReady", root, function()
    scheduleKitSpawn(200)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    scheduleKitSpawn(1200)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isTimer(spawnTimer) then
        killTimer(spawnTimer)
        spawnTimer = nil
    end
    destroyKit()
end)

addEventHandler("onResourceStart", root, function(startedResource)
    if startedResource == resource then
        return
    end
    if getResourceName(startedResource) == "newmodels_red" then
        scheduleKitSpawn(1500)
    end
end)
