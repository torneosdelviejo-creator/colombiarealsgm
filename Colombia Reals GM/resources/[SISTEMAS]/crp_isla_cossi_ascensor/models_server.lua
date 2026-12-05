local mcfg = AscensorModelsCfg or {}

local registeredIds = {}
local modelsReady = false
local modelIdByKey = {}
local doorOffsetByKey = {}

local function normalizeKey(raw)
    return tostring(raw or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
end

local function resourcePath(rel)
    rel = tostring(rel or ""):gsub("^/+", "")
    if rel == "" then
        return nil
    end
    if rel:sub(1, 1) == ":" then
        return rel
    end
    return ":" .. getResourceName(getThisResource()) .. "/" .. rel
end

local function rebuildMaps()
    modelIdByKey = {}
    doorOffsetByKey = {}
    for _, row in ipairs(mcfg.list or {}) do
        local key = normalizeKey(row.key)
        local id = tonumber(row.id)
        if key ~= "" and id then
            modelIdByKey[key] = id
            doorOffsetByKey[key] = row.openOffset or { x = 0, y = 0, z = 0 }
        end
    end
end

local function areModelsPresentInNewmodels()
    local nm = exports.newmodels_red
    if not nm or not nm.getCustomModels then
        return false
    end
    local ok, customModels = pcall(function()
        return nm:getCustomModels()
    end)
    if not ok or type(customModels) ~= "table" then
        return false
    end
    for _, id in ipairs(registeredIds) do
        if not customModels[id] then
            return false
        end
    end
    return #registeredIds > 0
end

local function sameIdList(a, b)
    if #a ~= #b then
        return false
    end
    for i = 1, #a do
        if a[i] ~= b[i] then
            return false
        end
    end
    return true
end

function registerAscensorModels()
    rebuildMaps()

    local nm = exports.newmodels_red
    if not nm or not nm.addExternalModels then
        outputDebugString("[crp_isla_cossi_ascensor] newmodels_red no disponible.", 1)
        modelsReady = false
        return false
    end

    local list = {}
    local ids = {}
    local baseId = tonumber(mcfg.baseModelId) or 1337

    for _, row in ipairs(mcfg.list or {}) do
        local id = tonumber(row.id)
        local key = normalizeKey(row.key)
        local dff = resourcePath(row.dff)
        local txd = resourcePath(row.txd)
        local col = resourcePath(row.col)
        if id and key ~= "" and dff and txd then
            local paths = { dff = dff, txd = txd }
            if col then
                paths.col = col
            end
            list[#list + 1] = {
                type = "object",
                id = id,
                base_id = baseId,
                path = paths,
                name = row.name or key,
                disableAutoFree = true,
            }
            ids[#ids + 1] = id
        end
    end

    -- Ya registrados y visibles en newmodels_red: no volver a remove/add (evita bucle infinito).
    if sameIdList(registeredIds, ids) and areModelsPresentInNewmodels() then
        modelsReady = true
        return true
    end

    if #registeredIds > 0 and nm.removeExternalModels then
        nm:removeExternalModels(registeredIds)
    end

    registeredIds = ids
    modelsReady = false

    if #list == 0 then
        outputDebugString("[crp_isla_cossi_ascensor] Sin modelos en AscensorModelsCfg.list.", 2)
        return false
    end

    local ok, err = nm:addExternalModels(list, false)
    if not ok then
        outputDebugString("[crp_isla_cossi_ascensor] addExternalModels falló: " .. tostring(err), 1)
        registeredIds = {}
        modelsReady = false
        return false
    end

    local wasReady = areModelsPresentInNewmodels()
    modelsReady = areModelsPresentInNewmodels()
    if modelsReady then
        outputDebugString("[crp_isla_cossi_ascensor] Modelos registrados: " .. table.concat(ids, ", "), 3)
        if not wasReady then
            triggerEvent("crp_isla_cossi_ascensor:modelsReady", root)
        end
    else
        outputDebugString("[crp_isla_cossi_ascensor] addExternalModels OK pero IDs no visibles en newmodels_red.", 1)
    end
    return modelsReady
end

function unregisterAscensorModels()
    local nm = exports.newmodels_red
    if nm and nm.removeExternalModels and #registeredIds > 0 then
        nm:removeExternalModels(registeredIds)
    end
    registeredIds = {}
    modelsReady = false
end

function areAscensorModelsReady()
    modelsReady = areModelsPresentInNewmodels()
    return modelsReady
end

function getAscensorModelId(token)
    rebuildMaps()
    local key = normalizeKey(token)
    return modelIdByKey[key]
end

function getAscensorDoorOffset(token)
    rebuildMaps()
    local key = normalizeKey(token)
    return doorOffsetByKey[key]
end

function getAscensorModelKeys()
    rebuildMaps()
    local keys = {}
    for key in pairs(modelIdByKey) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

function createAscensorObject(token, x, y, z, rx, ry, rz, interior, dimension, scaleOverride)
    if not areAscensorModelsReady() then
        registerAscensorModels()
    end
    if not areAscensorModelsReady() then
        return false, "not_registered"
    end

    local modelId = getAscensorModelId(token)
    if not modelId then
        return false, "invalid_token"
    end

    local px, py, pz = tonumber(x), tonumber(y), tonumber(z)
    if not px or not py or not pz then
        return false, "invalid_position"
    end

    local obj
    if exports.newmodels_red and exports.newmodels_red.createObject then
        obj = exports.newmodels_red:createObject(
            modelId, px, py, pz,
            tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0
        )
    else
        obj = createObject(modelId, px, py, pz, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0)
    end

    if not isElement(obj) then
        return false, "create_failed"
    end

    setElementInterior(obj, tonumber(interior) or 0)
    setElementDimension(obj, tonumber(dimension) or 0)
    setElementFrozen(obj, true)

    local scale = tonumber(scaleOverride)
    if scale and scale > 0 and type(setObjectScale) == "function" then
        pcall(setObjectScale, obj, scale)
    end

    return obj
end

addEventHandler("onResourceStart", resourceRoot, function()
    registerAscensorModels()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    unregisterAscensorModels()
end)

addEventHandler("onPlayerResourceStart", root, function(startedResource)
    if startedResource ~= resource then
        return
    end
    local nm = exports.newmodels_red
    if nm and nm.resyncCustomModelsForPlayer then
        nm:resyncCustomModelsForPlayer(source)
    end
end)

local newmodelsRestartTimer = nil

addEventHandler("onResourceStart", root, function(startedResource)
    if startedResource == resource then
        return
    end
    if getResourceName(startedResource) == "newmodels_red" then
        if isTimer(newmodelsRestartTimer) then
            killTimer(newmodelsRestartTimer)
        end
        newmodelsRestartTimer = setTimer(function()
            newmodelsRestartTimer = nil
            registerAscensorModels()
        end, 1000, 1)
    end
end)
