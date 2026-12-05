local mcfg = PipetaModelsCfg or {}

local registeredIds = {}
local modelsReady = false
local modelIdByKey = {}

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
    for _, row in ipairs(mcfg.list or {}) do
        local key = normalizeKey(row.key)
        local id = tonumber(row.id)
        if key ~= "" and id then
            modelIdByKey[key] = id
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

function getPipetaModelId(token)
    rebuildMaps()
    local key = normalizeKey(token or (PIPETA_CFG and PIPETA_CFG.ModelKey) or "pipeta")
    return modelIdByKey[key] or tonumber(PIPETA_CFG and PIPETA_CFG.ModelId)
end

function arePipetaModelsReady()
    return modelsReady == true and areModelsPresentInNewmodels()
end

function registerPipetaModels()
    rebuildMaps()

    local nm = exports.newmodels_red
    if not nm or not nm.addExternalModels then
        outputDebugString("[crp_pipeta] newmodels_red no disponible.", 1)
        modelsReady = false
        return false
    end

    if modelsReady and areModelsPresentInNewmodels() then
        return true
    end

    local list = {}
    local ids = {}
    local baseId = tonumber(mcfg.baseModelId) or 1337

    for _, row in ipairs(mcfg.list or {}) do
        if row.enabled ~= false then
            local id = tonumber(row.id)
            local key = normalizeKey(row.key)
            local dff = resourcePath(row.dff)
            local txd = resourcePath(row.txd)
            local col = row.col and resourcePath(row.col) or nil
            if id and key ~= "" and dff and txd then
                local paths = { dff = dff, txd = txd }
                if col then
                    paths.col = col
                end
                local entry = {
                    type = "object",
                    id = id,
                    base_id = baseId,
                    path = paths,
                    name = row.name or key,
                    disableAutoFree = row.disableAutoFree ~= false,
                }
                if row.alphaTransparency == true then
                    entry.alphaTransparency = true
                end
                if type(row.lodDistance) == "number" then
                    entry.lodDistance = row.lodDistance
                end
                list[#list + 1] = entry
                ids[#ids + 1] = id
            end
        end
    end

    if #list == 0 then
        outputDebugString("[crp_pipeta] No hay modelos para registrar.", 1)
        return false
    end

    local ok, err = pcall(function()
        nm:addExternalModels(list, false)
    end)
    if not ok then
        outputDebugString("[crp_pipeta] addExternalModels falló: " .. tostring(err), 1)
        modelsReady = false
        return false
    end

    registeredIds = ids
    modelsReady = true
    outputDebugString("[crp_pipeta] Modelos registrados en newmodels_red (" .. #ids .. ").", 3)

    -- Asegurar que todos los clientes tengan la lista (por si el join fue antes)
    if nm.resyncCustomModelsForPlayer then
        for _, player in ipairs(getElementsByType("player")) do
            pcall(function()
                nm:resyncCustomModelsForPlayer(player)
            end)
        end
    end
    return true
end

function unregisterPipetaModels()
    local nm = exports.newmodels_red
    if nm and nm.removeExternalModels and #registeredIds > 0 then
        pcall(function()
            nm:removeExternalModels(registeredIds)
        end)
    end
    registeredIds = {}
    modelsReady = false
end

function createPipetaObject(x, y, z, rx, ry, rz, interior, dimension, scaleOverride)
    if not arePipetaModelsReady() then
        if not registerPipetaModels() then
            return false, "not_registered"
        end
    end

    local modelId = getPipetaModelId()
    if not modelId then
        return false, "no_model_id"
    end

    local px, py, pz = tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0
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

    local scale = tonumber(scaleOverride) or tonumber(PIPETA_CFG and PIPETA_CFG.Scale)
    if scale and scale > 0 and type(setObjectScale) == "function" then
        pcall(setObjectScale, obj, scale)
    end

    return obj
end

addEventHandler("onResourceStart", resourceRoot, function()
    setTimer(registerPipetaModels, 500, 1)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    unregisterPipetaModels()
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

addEventHandler("onResourceStart", root, function(startedResource)
    if startedResource == resource then
        return
    end
    if getResourceName(startedResource) == "newmodels_red" then
        setTimer(registerPipetaModels, 1000, 1)
    end
end)
