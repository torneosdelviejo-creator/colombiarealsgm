--[[
  Spawnea mapas custom (p.ej. garaje_premium) por dimensión = interiorID.
  Detecta plantillas con customModel en interiorPositions (mismo XYZ en todas las dims).
]]

local spawnedObjects = {} -- [interiorID] = object
local pendingSpawns = {}  -- [interiorID] = { x, y, z, interior, template }

local function findCustomTemplate(insideX, insideY, insideZ, insideInterior)
    insideX, insideY, insideZ = tonumber(insideX), tonumber(insideY), tonumber(insideZ)
    insideInterior = tonumber(insideInterior)
    if not insideX or not insideY or not insideZ or not insideInterior then
        return nil
    end

    for name, tpl in pairs(interiorPositions or {}) do
        if tpl.customModel and tonumber(tpl.interior) == insideInterior then
            local ox = tonumber(tpl.objectX) or tpl.x
            local oy = tonumber(tpl.objectY) or tpl.y
            local oz = tonumber(tpl.objectZ) or tpl.z
            local distSpawn = getDistanceBetweenPoints3D(insideX, insideY, insideZ, tpl.x, tpl.y, tpl.z)
            local distModel = getDistanceBetweenPoints3D(insideX, insideY, insideZ, ox, oy, oz)
            if distSpawn < 15 or distModel < 20 then
                return name, tpl
            end
        end
    end
    return nil
end

function snapCustomInteriorInsideCol(insideCol, interiorID, insideX, insideY, insideZ, insideInterior)
    if not isElement(insideCol) then
        return false
    end
    local name, tpl = findCustomTemplate(insideX, insideY, insideZ, insideInterior)
    if not tpl then
        return false
    end

    local sx, sy, sz = tonumber(tpl.x), tonumber(tpl.y), tonumber(tpl.z)
    local sint = tonumber(tpl.interior) or tonumber(insideInterior)
    if not sx or not sy or not sz then
        return false
    end

    setElementPosition(insideCol, sx, sy, sz)
    setElementInterior(insideCol, sint)

    interiorID = tonumber(interiorID)
    if interiorID then
        exports.sql:query_free(
            "UPDATE interiors SET insideX = " .. sx ..
            ", insideY = " .. sy ..
            ", insideZ = " .. sz ..
            ", insideInterior = " .. sint ..
            " WHERE interiorID = " .. interiorID
        )
    end
    return true
end

local function tryCreateFromPending(interiorID)
    interiorID = tonumber(interiorID)
    local pending = pendingSpawns[interiorID]
    if not pending or not pending.template then
        return false
    end

    local tpl = pending.template
    local ox = tonumber(tpl.objectX) or tpl.x
    local oy = tonumber(tpl.objectY) or tpl.y
    local oz = tonumber(tpl.objectZ) or tpl.z
    local orx = tonumber(tpl.objectRX) or 0
    local ory = tonumber(tpl.objectRY) or 0
    local orz = tonumber(tpl.objectRZ) or 0

    if isElement(spawnedObjects[interiorID]) then
        destroyElement(spawnedObjects[interiorID])
        spawnedObjects[interiorID] = nil
    end

    local obj, err = createInteriorCustomObject(
        tpl.customModel, ox, oy, oz, orx, ory, orz,
        tpl.interior, interiorID
    )
    if isElement(obj) then
        spawnedObjects[interiorID] = obj
        setElementData(obj, "interiorCustomModel", tostring(tpl.customModel), true)
            setElementData(obj, "interiorID", interiorID, true)
        return true
    end

    outputDebugString(
        "[interiors] No se pudo spawnear " .. tostring(tpl.customModel) ..
        " en dim " .. tostring(interiorID) .. ": " .. tostring(err), 2
    )
    return false
end

function destroyCustomInteriorModel(interiorID)
    interiorID = tonumber(interiorID)
    if not interiorID then
        return false
    end
    pendingSpawns[interiorID] = nil
    local obj = spawnedObjects[interiorID]
    if isElement(obj) then
        destroyElement(obj)
    end
    spawnedObjects[interiorID] = nil
    return true
end

function spawnCustomInteriorModel(interiorID, insideX, insideY, insideZ, insideInterior)
    interiorID = tonumber(interiorID)
    if not interiorID then
        return false
    end

    local name, tpl = findCustomTemplate(insideX, insideY, insideZ, insideInterior)
    if not tpl then
        return false
    end

    pendingSpawns[interiorID] = {
        x = insideX, y = insideY, z = insideZ,
        interior = insideInterior,
        name = name,
        template = tpl,
    }

    if areInteriorCustomModelsReady and areInteriorCustomModelsReady() then
        return tryCreateFromPending(interiorID)
    end

    setTimer(function()
        if not pendingSpawns[interiorID] then
            return
        end
        if not areInteriorCustomModelsReady or not areInteriorCustomModelsReady() then
            if registerInteriorCustomModels then
                registerInteriorCustomModels()
            end
        end
        tryCreateFromPending(interiorID)
    end, 1500, 1)
    return true
end

addEventHandler("interiors:customModelsReady", root, function()
    for id in pairs(pendingSpawns) do
        if not isElement(spawnedObjects[id]) then
            tryCreateFromPending(id)
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for id in pairs(spawnedObjects) do
        destroyCustomInteriorModel(id)
    end
end)
