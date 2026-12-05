local mcfg = GuetteModelsCfg or {}

local registeredIds = {}
local modelsReady = false
local modelIdByKey = {}
local GUETTE_MODEL_IDS = { 51115, 51116, 51117 }

local function getCfg()
    return GuetteModelsCfg or mcfg or {}
end

local function normalizeKey(raw)
    return tostring(raw or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
end

local function resourcePath(rel)
    rel = tostring(rel or ""):gsub("^/+", "")
    -- Nunca registrar .nandocrypt (sistema viejo que crasheaba)
    rel = rel:gsub("%.nandocrypt$", "")
    if rel == "" then
        return nil
    end
    if rel:sub(1, 1) == ":" then
        return rel
    end
    return ":" .. getResourceName(getThisResource()) .. "/" .. rel
end

local function rebuildMaps()
    local cfg = getCfg()
    modelIdByKey = {}
    for _, row in ipairs(cfg.list or {}) do
        local key = normalizeKey(row.key)
        local id = tonumber(row.id)
        if key ~= "" and id then
            modelIdByKey[key] = id
        end
    end
end

local function forceRemoveGuetteModels()
    local nm = exports.newmodels_red
    if not nm or not nm.removeExternalModels then
        return
    end
    local ids = {}
    for i = 1, #GUETTE_MODEL_IDS do
        ids[i] = GUETTE_MODEL_IDS[i]
    end
    if #registeredIds > 0 then
        for i = 1, #registeredIds do
            ids[#ids + 1] = registeredIds[i]
        end
    end
    nm:removeExternalModels(ids)
    registeredIds = {}
    modelsReady = false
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

function registerGuetteModels()
    if not GuetteLicenseAuthorized then
        outputDebugString("[mansion_guette] Registro de modelos bloqueado: licencia no validada.", 2)
        return false
    end

    local cfg = getCfg()
    rebuildMaps()

    local nm = exports.newmodels_red
    if not nm or not nm.addExternalModels then
        outputDebugString("[mansion_guette] newmodels_red no disponible.", 1)
        modelsReady = false
        return false
    end

    -- Ya registrados y visibles: no hacer remove/add (causaba bucle y modelos invisibles)
    if modelsReady and areModelsPresentInNewmodels() then
        return true
    end

    -- Solo limpiar si hay basura previa; una sola vez antes del add
    forceRemoveGuetteModels()

    local list = {}
    local ids = {}
    local baseId = tonumber(cfg.baseModelId) or 1337

    for _, row in ipairs(cfg.list or {}) do
        if row.enabled ~= false then
            local id = tonumber(row.id)
            local key = normalizeKey(row.key)
            if id and key ~= "" then
                local entry
                if cfg.usePcrypt == true then
                    -- Sin archivos en meta: newmodels solo reserva ID; cliente aplica pcrypt en memoria
                    entry = {
                        type = "object",
                        id = id,
                        base_id = baseId,
                        path = {},
                        name = row.name or key,
                        disableAutoFree = true,
                        ignoreDFF = true,
                        ignoreTXD = true,
                        ignoreCOL = true,
                    }
                    outputDebugString("[mansion_guette] Register " .. id .. " (pcrypt memoria)", 3)
                else
                    local dff = resourcePath(row.dff)
                    local txd = resourcePath(row.txd)
                    local col = row.col and resourcePath(row.col) or nil
                    if not dff or not txd then
                        outputDebugString("[mansion_guette] Rutas inválidas para " .. key, 1)
                    elseif tostring(dff):find("%.nandocrypt", 1, true) or tostring(txd):find("%.nandocrypt", 1, true) then
                        outputDebugString("[mansion_guette] Ruta nandocrypt rechazada para " .. key, 1)
                    else
                        local paths = { dff = dff, txd = txd }
                        if col then
                            paths.col = col
                        end
                        entry = {
                            type = "object",
                            id = id,
                            base_id = baseId,
                            path = paths,
                            name = row.name or key,
                            disableAutoFree = true,
                        }
                        outputDebugString("[mansion_guette] Register " .. id .. " dff=" .. dff, 3)
                    end
                end

                if entry then
                    if row.alphaTransparency == true then
                        entry.alphaTransparency = true
                    end
                    if row.applyColAfterDff == true then
                        entry.applyColAfterDff = true
                    end
                    if row.loadRawData == true then
                        entry.loadRawData = true
                    end
                    if row.loadFilesWithBaseModel == true then
                        entry.loadFilesWithBaseModel = true
                    end
                    if row.ignoreCOL == true and cfg.usePcrypt ~= true then
                        entry.ignoreCOL = true
                    end
                    if type(row.lodDistance) == "number" then
                        entry.lodDistance = row.lodDistance
                    end
                    if type(row.physicalPropsGroup) == "number" then
                        entry.physicalPropsGroup = row.physicalPropsGroup
                    end
                    if row.disableTXDTextureFiltering == true then
                        entry.disableTXDTextureFiltering = true
                    end
                    list[#list + 1] = entry
                    ids[#ids + 1] = id
                end
            end
        end
    end

    registeredIds = ids
    modelsReady = false

    if #list == 0 then
        outputDebugString("[mansion_guette] Sin modelos en GuetteModelsCfg.list.", 2)
        return false
    end

    local ok, err = nm:addExternalModels(list, false)
    if not ok then
        outputDebugString("[mansion_guette] addExternalModels falló: " .. tostring(err), 1)
        registeredIds = {}
        modelsReady = false
        return false
    end

    modelsReady = areModelsPresentInNewmodels()
    if modelsReady then
        outputDebugString("[mansion_guette] Modelos registrados: " .. table.concat(ids, ", "), 3)
        triggerEvent("mansion_guette:modelsReady", root)
    else
        outputDebugString("[mansion_guette] addExternalModels OK pero IDs no visibles en newmodels_red.", 1)
    end
    return modelsReady
end

function unregisterGuetteModels()
    forceRemoveGuetteModels()
end

function areGuetteModelsReady()
    if modelsReady then
        return true
    end
    modelsReady = areModelsPresentInNewmodels()
    return modelsReady
end

function getGuetteModelId(token)
    rebuildMaps()
    local key = normalizeKey(token)
    if modelIdByKey[key] then
        return modelIdByKey[key]
    end
    local numeric = tonumber(token)
    if numeric then
        for _, row in ipairs(getCfg().list or {}) do
            if tonumber(row.id) == numeric then
                return numeric
            end
        end
    end
    return nil
end

function getGuetteKitToken()
    return normalizeKey(getCfg().kitToken or "modernhouse1")
end

function getGuetteKitPrimary()
    return normalizeKey(getCfg().kitPrimary or "modernhouse1")
end

function getGuetteKitParts()
    local parts = {}
    for _, key in ipairs(getCfg().kitParts or {}) do
        local k = normalizeKey(key)
        if k ~= "" and getGuetteModelId(k) then
            parts[#parts + 1] = k
        end
    end
    return parts
end

function isGuetteKitToken(token)
    local key = normalizeKey(token)
    if key == "" then
        return false
    end
    if key == getGuetteKitToken() then
        return true
    end
    if key == "mansion_guette" or key == "guette" or key == "mansion" then
        return true
    end
    local primaryId = getGuetteModelId(getGuetteKitPrimary()) or 51115
    if tonumber(key) == tonumber(primaryId) then
        return true
    end
    return false
end

function getGuetteModelKeys()
    rebuildMaps()
    local keys = {}
    for key in pairs(modelIdByKey) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

function isGuettePartToken(token)
    return getGuetteModelId(token) ~= nil
end

function createGuetteObject(token, x, y, z, rx, ry, rz, interior, dimension, scaleOverride)
    if not areGuetteModelsReady() then
        registerGuetteModels()
    end
    if not areGuetteModelsReady() then
        return false, "not_registered"
    end

    local modelId = getGuetteModelId(token)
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
    -- Registro tras licencia (license_server). No forzar remove aquí.
end)

addEventHandler("onResourceStop", resourceRoot, function()
    unregisterGuetteModels()
end)

addEventHandler("onPlayerResourceStart", root, function(startedResource)
    if startedResource ~= resource then
        return
    end
    if not GuetteLicenseAuthorized then
        return
    end
    local player = source
    setTimer(function()
        if not isElement(player) then
            return
        end
        local nm = exports.newmodels_red
        if nm and nm.resyncCustomModelsForPlayer then
            nm:resyncCustomModelsForPlayer(player)
        end
    end, 700, 1)
end)

addEventHandler("onResourceStart", root, function(startedResource)
    if startedResource == resource then
        return
    end
    if getResourceName(startedResource) == "newmodels_red" and GuetteLicenseAuthorized then
        setTimer(registerGuetteModels, 1000, 1)
    end
end)
