local mcfg = ConHouseModelsCfg or {}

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

function registerConHouseModels()
    rebuildMaps()

    local nm = exports.newmodels_red
    if not nm or not nm.addExternalModels then
        outputDebugString("[con_house] newmodels_red no disponible.", 1)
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
                if row.physicalPropsGroup ~= nil then
                    entry.physicalPropsGroup = row.physicalPropsGroup
                end
                if row.applyColAfterDff == true then
                    entry.applyColAfterDff = true
                end
                list[#list + 1] = entry
                ids[#ids + 1] = id
            end
        end
    end

    if #registeredIds > 0 and nm.removeExternalModels then
        nm:removeExternalModels(registeredIds)
    end

    registeredIds = ids
    modelsReady = false

    if #list == 0 then
        outputDebugString("[con_house] Sin modelos en ConHouseModelsCfg.list.", 2)
        return false
    end

    local ok, err = nm:addExternalModels(list, false)
    if not ok then
        outputDebugString("[con_house] addExternalModels falló: " .. tostring(err), 1)
        registeredIds = {}
        modelsReady = false
        return false
    end

    modelsReady = areModelsPresentInNewmodels()
    if modelsReady then
        outputDebugString("[con_house] Modelos registrados: " .. table.concat(ids, ", "), 3)
        triggerEvent("con_house:modelsReady", root)
    else
        outputDebugString("[con_house] addExternalModels OK pero IDs no visibles en newmodels_red.", 1)
    end
    return modelsReady
end

function unregisterConHouseModels()
    local nm = exports.newmodels_red
    if nm and nm.removeExternalModels and #registeredIds > 0 then
        nm:removeExternalModels(registeredIds)
    end
    registeredIds = {}
    modelsReady = false
end

function areConHouseModelsReady()
    if modelsReady then
        return true
    end
    modelsReady = areModelsPresentInNewmodels()
    return modelsReady
end

function getConHouseModelId(token)
    rebuildMaps()
    return modelIdByKey[normalizeKey(token)]
end

function getConHouseKitToken()
    return normalizeKey(mcfg.kitToken or "con_house")
end

function getConHouseKitPrimary()
    return normalizeKey(mcfg.kitPrimary or "casa_playa")
end

function getConHouseKitParts()
    local parts = {}
    for _, key in ipairs(mcfg.kitParts or {}) do
        local k = normalizeKey(key)
        if k ~= "" and getConHouseModelId(k) then
            parts[#parts + 1] = k
        end
    end
    return parts
end

function getConHouseModelKeys()
    rebuildMaps()
    local keys = {}
    for key in pairs(modelIdByKey) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

function isConHouseKitToken(token)
    return normalizeKey(token) == getConHouseKitToken()
end

function isConHousePartToken(token)
    return getConHouseModelId(token) ~= nil
end

function createConHouseObject(token, x, y, z, rx, ry, rz, interior, dimension, scaleOverride)
    if not areConHouseModelsReady() then
        registerConHouseModels()
    end
    if not areConHouseModelsReady() then
        return false, "not_registered"
    end

    local modelId = getConHouseModelId(token)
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
    registerConHouseModels()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    unregisterConHouseModels()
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
        setTimer(registerConHouseModels, 1000, 1)
    end
end)
