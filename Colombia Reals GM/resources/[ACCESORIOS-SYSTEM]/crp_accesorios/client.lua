local resName = getResourceName(getThisResource())

local function resourceFilePath(rel)
    return ":" .. resName .. "/" .. tostring(rel or "")
end

local lastReplaceKeyByModelId = {}
local modelIdByVariant = {}
local allocatedModelIds = {}
local fixedModelIds = {}
local attachedObjectByPlayer = {}
-- Objetos de mundo (plantas, cigarrillo prop, etc.): no van a variantOrder ni a ataque; solo model ID + createObject.
local plantWeedDefinitions = {
    plant1 = { txd = "assets/txd/1.txd", dff = "assets/dff/1.dff", col = "assets/col/1.col", parentModel = 1337 },
    plant2 = { txd = "assets/txd/2.txd", dff = "assets/dff/2.dff", col = "assets/col/2.col", parentModel = 1337 },
    plant3 = { txd = "assets/txd/3.txd", dff = "assets/dff/3.dff", col = "assets/col/3.col", parentModel = 1337 },
    alfombra = { txd = "assets/txd/alfombra.txd", dff = "assets/dff/alfombra.dff", col = "assets/col/alfombra.col", parentModel = 1337 },
    gabinete = { txd = "assets/txd/gabinete.txd", dff = "assets/dff/gabinete.dff", col = "assets/col/gabinete.col", parentModel = 1337 },
    maceta = { txd = "assets/txd/maceta.txd", dff = "assets/dff/maceta.dff", col = "assets/col/maceta.col", parentModel = 1337 },
    prision_ext = { txd = "assets/txd/prision_ext.txd", dff = "assets/dff/prision_ext.dff", col = "assets/col/prision_ext.col", parentModel = 1337 },
    prision_int = { txd = "assets/txd/prision_int.txd", dff = "assets/dff/prision_int.dff", col = "assets/col/prision_int.col", parentModel = 1337 },
    puertapd = {
        txd = "assets/txd/puertapd.txd",
        dff = "assets/dff/puertapd.dff",
        col = "assets/col/puertapd.col",
        parentModel = 1337,
        dffLoadPreferModelId = true,
        newmodelsOnly = true,
    },
    ["51009"] = { txd = "assets/txd/51009.txd", dff = "assets/dff/51009.dff", col = "assets/col/51009.col", parentModel = 1337 },
    ciggy1 = {
        txd = "assets/txd/Ciggy1.txd",
        dff = "assets/dff/Ciggy1.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
    },
    entrega_arrow = {
        txd = "assets/txd/arrow.txd",
        dff = "assets/dff/arrow.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        dffLoadPreferModelId = true,
    },
    prenssa = {
        txd = "assets/txd/prenssa.txd",
        dff = "assets/dff/prenssa.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
    prenssa1 = {
        txd = "assets/txd/prenssa.txd",
        dff = "assets/dff/prenssa1.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
    ventilador = {
        dff = "assets/dff/ventilador.dff",
        col = "assets/col/maceta.col",
        parentModel = 1337,
        newmodelsOnly = true,
        scale = 0.04,
    },
    aspa = {
        dff = "assets/dff/aspa.dff",
        col = "assets/col/maceta.col",
        parentModel = 1337,
        newmodelsOnly = true,
        scale = 0.04,
    },
    -- Joyería (mapeo con crp_objetos /objetos)
    aretas = {
        txd = "assets/txd/aretas.txd",
        dff = "assets/dff/aretas.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
    aretas_w = {
        txd = "assets/txd/aretas_w.txd",
        dff = "assets/dff/aretas_w.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
    anillo = {
        txd = "assets/txd/anillo.txd",
        dff = "assets/dff/anillo.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
    cubana_manilla = {
        txd = "assets/txd/cubana_manilla.txd",
        dff = "assets/dff/cubana_manilla.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
    patek_1 = {
        txd = "assets/txd/reloj.txd",
        dff = "assets/dff/reloj.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
    ap_1 = {
        txd = "assets/txd/reloj_1.txd",
        dff = "assets/dff/reloj_1.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
    rm_1 = {
        txd = "assets/txd/reloj_2.txd",
        dff = "assets/dff/reloj_2.dff",
        col = "assets/col/3.col",
        parentModel = 1337,
        newmodelsOnly = true,
    },
}
local plantWeedOrder = {
    "plant1", "plant2", "plant3", "alfombra", "gabinete", "maceta",
    "prision_ext", "prision_int", "puertapd", "51009", "ciggy1", "entrega_arrow",
    "prenssa", "prenssa1", "ventilador", "aspa",
    "aretas", "aretas_w", "anillo", "cubana_manilla",
    "patek_1", "ap_1", "rm_1",
}
-- IDs registrados en newmodels_red (mismo mapa que server.lua); el cliente debe usarlos al crear objetos.
local plantWeedNewmodelsIdByKey = {
    plant1 = 51000,
    plant2 = 51001,
    plant3 = 51002,
    alfombra = 51003,
    gabinete = 51004,
    maceta = 51005,
    prision_ext = 51006,
    prision_int = 51010,
    puertapd = 51011,
    ["51009"] = 51009,
    ciggy1 = 51007,
    entrega_arrow = 51008,
    prenssa = 51013,
    prenssa1 = 51014,
    ventilador = 51015,
    aspa = 51016,
    aretas = 51017,
    aretas_w = 51018,
    anillo = 51019,
    cubana_manilla = 51020,
    patek_1 = 51021,
    ap_1 = 51022,
    rm_1 = 51023,
}
local worldMarkerCheckpointModelId = nil
local plantWeedModelIdByKey = {}
local plantWeedAllocatedModelIds = {}

local function getVariantOrder()
    local cfg = ConfigAccesorios or {}
    local order = {}
    if type(cfg.variantOrder) == "table" then
        for _, key in ipairs(cfg.variantOrder) do
            local k = tostring(key or "")
            if k ~= "" and cfg.variants and cfg.variants[k] then
                order[#order + 1] = k
            end
        end
    end
    return order
end

local function getVariantSlot(variantKey)
    local cfg = ConfigAccesorios or {}
    local def = cfg.variants and cfg.variants[variantKey]
    if not def then return nil end
    return def.slot or variantKey
end

local function getAllSlots()
    local cfg = ConfigAccesorios or {}
    local slots, seen = {}, {}

    for _, key in ipairs(getVariantOrder()) do
        local slot = getVariantSlot(key)
        if slot and not seen[slot] then
            seen[slot] = true
            slots[#slots + 1] = slot
        end
    end

    for key in pairs(cfg.variants or {}) do
        local slot = getVariantSlot(key)
        if slot and not seen[slot] then
            seen[slot] = true
            slots[#slots + 1] = slot
        end
    end

    return slots
end

local function getSlotDataKey(slotName)
    return "accesorio:slot:" .. tostring(slotName)
end

local function fileExistsAny(paths)
    for _, p in ipairs(paths) do
        if type(p) == "string" and p ~= "" and fileExists(p) then
            return p
        end
    end
    return nil
end

local function mapBoneUiToCrpAttach(uiBone)
    local id = tonumber(uiBone) or 3
    local map = {
        [1] = 5,   -- cabeza
        [2] = 4,   -- cuello
        [3] = 3,   -- torso superior
        [4] = 2,   -- torso inferior
        [11] = 35, -- mano izquierda
        [12] = 25, -- mano derecha
    }
    return map[id] or id
end

local function mergeAttachOffsets(def)
    local cfg = ConfigAccesorios or {}
    local base = cfg.defaultAttach or {}
    local o = {
        bone = base.bone ~= nil and base.bone or 5,
        x = tonumber(base.x) or 0.0,
        y = tonumber(base.y) or 0.0,
        z = tonumber(base.z) or 0.0,
        rx = tonumber(base.rx) or 0.0,
        ry = tonumber(base.ry) or 0.0,
        rz = tonumber(base.rz) or 0.0,
    }
    local a = def and def.attach
    if type(a) == "table" then
        if type(a.boneName) == "string" and a.boneName ~= "" then
            o.bone = a.boneName
        elseif a.bone ~= nil then
            o.bone = a.bone
        end
        if a.x ~= nil then o.x = tonumber(a.x) or o.x end
        if a.y ~= nil then o.y = tonumber(a.y) or o.y end
        if a.z ~= nil then o.z = tonumber(a.z) or o.z end
        if a.ox ~= nil then o.x = tonumber(a.ox) or o.x end
        if a.oy ~= nil then o.y = tonumber(a.oy) or o.y end
        if a.oz ~= nil then o.z = tonumber(a.oz) or o.z end
        if a.rx ~= nil then o.rx = tonumber(a.rx) or o.rx end
        if a.ry ~= nil then o.ry = tonumber(a.ry) or o.ry end
        if a.rz ~= nil then o.rz = tonumber(a.rz) or o.rz end
        o.raw = a.raw == true or a.pAttach == true
    end
    if type(o.bone) == "number" and o.bone < 21 and not o.raw then
        o.bone = mapBoneUiToCrpAttach(o.bone)
    end
    return o
end

local function crpAttachReady()
    local r = getResourceFromName("crp_attach")
    return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function loadDffOntoModel(mid, def, dffPath)
    local dffHintModel = tonumber(def.parentModel) or mid
    local dffElem = false
    if def.dffLoadPreferModelId == true then
        dffElem = engineLoadDFF(dffPath, dffHintModel)
        if not dffElem then dffElem = engineLoadDFF(dffPath, 0) end
        if not dffElem then dffElem = engineLoadDFF(dffPath) end
        if not dffElem and dffHintModel ~= mid then dffElem = engineLoadDFF(dffPath, mid) end
    else
        dffElem = engineLoadDFF(dffPath)
        if not dffElem then dffElem = engineLoadDFF(dffPath, 0) end
        if not dffElem then dffElem = engineLoadDFF(dffPath, dffHintModel) end
        if not dffElem and dffHintModel ~= mid then dffElem = engineLoadDFF(dffPath, mid) end
    end
    if not dffElem then return false end

    -- Solo restaurar si ese modelId ya tuvo un replace previo (evitar romper IDs recien pedidos).
    if lastReplaceKeyByModelId[mid] then
        pcall(function() engineRestoreModel(mid) end)
    end

    local useAlpha = def.replaceModelAlpha == true
    if engineReplaceModel(dffElem, mid, useAlpha) then
        return true
    end

    -- El DFF solo sirve una vez; recargar para reintento con alpha.
    if not useAlpha then
        dffElem = engineLoadDFF(dffPath)
        if not dffElem then dffElem = engineLoadDFF(dffPath, 0) end
        if not dffElem then dffElem = engineLoadDFF(dffPath, dffHintModel) end
        if dffElem and engineReplaceModel(dffElem, mid, true) then
            return true
        end
    end
    return false
end

local function applyAccessoryTexture(obj, def)
    if not isElement(obj) or type(def) ~= "table" then return end
    if not AccTextureShader then return end

    local png = def.png
    local tint = def.tintColor
    local worldTextureName = def.textureWorldName
    local hasPng = type(png) == "string" and png ~= ""
    local hasTint = type(tint) == "table"

    if not hasPng and not hasTint then
        return
    end

    local function doApply()
        if not isElement(obj) then return end
        if hasPng and AccTextureShader.apply then
            AccTextureShader.apply(obj, png, worldTextureName)
        elseif hasTint and AccTextureShader.applyTint then
            AccTextureShader.applyTint(
                obj,
                tonumber(tint.r) or 255,
                tonumber(tint.g) or 255,
                tonumber(tint.b) or 255,
                worldTextureName
            )
        end
    end

    doApply()
    setTimer(doApply, 80, 1)
end

local function clearAccessoryTexture(obj)
    if not isElement(obj) then return end
    if AccTextureShader and AccTextureShader.remove then
        AccTextureShader.remove(obj)
    end
end

local function isExternalReplace(def)
    return type(def) == "table" and def.externalReplace == true
end

local function loadAndReplaceModel(modelId, def, variantKey)
    if not tonumber(modelId) or type(def) ~= "table" then return false end
    local mid = tonumber(modelId)
    local cfg = ConfigAccesorios or {}

    local txdRel = def.txd
    local dffRel = def.dff
    if not dffRel then return false end

    local dffPath = fileExistsAny({ resourceFilePath(dffRel), dffRel })
    if not dffPath then return false end

    local cacheKey = tostring(variantKey or "")
    if lastReplaceKeyByModelId[mid] == cacheKey then
        return true
    end

    if def.col and def.col ~= "" then
        local colPath = fileExistsAny({ resourceFilePath(def.col), def.col })
        if colPath then
            local colElem = engineLoadCOL(colPath)
            if colElem and type(engineReplaceCOL) == "function" then
                pcall(function() engineReplaceCOL(colElem, mid) end)
            end
        end
    end

    local pngOnly = def.png and def.png ~= "" and (not txdRel or txdRel == "")
    if pngOnly then
        if cfg.requestModelBeforeReplace and type(engineStreamingRequestModel) == "function" then
            pcall(function() engineStreamingRequestModel(mid, true, true) end)
        end
        if not loadDffOntoModel(mid, def, dffPath) then
            outputDebugString("[crp_accesorios] engineReplaceModel (PNG) fallo para '" .. tostring(variantKey) .. "' en modelId " .. tostring(mid), 1)
            return false
        end
        if cfg.restreamWorldAfterReplace and type(engineRestreamWorld) == "function" then
            pcall(engineRestreamWorld)
        end
        lastReplaceKeyByModelId[mid] = cacheKey
        return true
    end

    if not txdRel then return false end

    local txdPath = fileExistsAny({ resourceFilePath(txdRel), txdRel })
    if not txdPath then return false end

    local txdElem = engineLoadTXD(txdPath, true)
    if not txdElem then txdElem = engineLoadTXD(txdPath, false) end
    if not txdElem then return false end

    if not engineImportTXD(txdElem, mid) then return false end

    if cfg.requestModelBeforeReplace and type(engineStreamingRequestModel) == "function" then
        pcall(function() engineStreamingRequestModel(mid, true, true) end)
    end

    if not loadDffOntoModel(mid, def, dffPath) then
        outputDebugString("[crp_accesorios] engineReplaceModel fallo para variante '" .. tostring(variantKey) .. "' en modelId " .. tostring(mid), 1)
        return false
    end

    if cfg.restreamWorldAfterReplace and type(engineRestreamWorld) == "function" then
        pcall(engineRestreamWorld)
    end

    lastReplaceKeyByModelId[mid] = cacheKey
    return true
end

local function allocateAndReplaceAllVariants()
    modelIdByVariant = {}
    allocatedModelIds = {}
    fixedModelIds = {}
    for _, key in ipairs(getVariantOrder()) do
        local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[key]
        local fixedModelId = tonumber(def and def.fixedModelId)
        if fixedModelId then
            modelIdByVariant[key] = fixedModelId
            fixedModelIds[#fixedModelIds + 1] = fixedModelId
            if def and not isExternalReplace(def) then
                if not loadAndReplaceModel(fixedModelId, def, key) then
                    outputDebugString("[crp_accesorios] replace fijo fallo para " .. tostring(key) .. " en model " .. tostring(fixedModelId), 1)
                end
            end
        elseif def and def.shareModelFrom and modelIdByVariant[def.shareModelFrom] then
            modelIdByVariant[key] = modelIdByVariant[def.shareModelFrom]
        else
            local parentModel = tonumber(def and def.parentModel) or 1337
            local modelId = engineRequestModel("object", parentModel)
            if modelId then
                modelIdByVariant[key] = modelId
                allocatedModelIds[#allocatedModelIds + 1] = modelId
            else
                outputDebugString("[crp_accesorios] engineRequestModel fallo para " .. tostring(key) .. " (parent " .. tostring(parentModel) .. ")", 1)
            end
        end
    end
end

local function freeAllVariantModels()
    for _, modelId in ipairs(allocatedModelIds) do
        lastReplaceKeyByModelId[modelId] = nil
        pcall(function()
            engineFreeModel(modelId)
        end)
    end
    for _, key in ipairs(getVariantOrder()) do
        local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[key]
        local fixedModelId = tonumber(def and def.fixedModelId)
        if fixedModelId and not isExternalReplace(def) then
            lastReplaceKeyByModelId[fixedModelId] = nil
            pcall(function()
                engineRestoreModel(fixedModelId)
            end)
        end
    end
    modelIdByVariant = {}
    allocatedModelIds = {}
    fixedModelIds = {}
end

local function isPlantWeedNewmodelsOnly(key, def)
    return def and def.newmodelsOnly == true
end

local function allocatePlantWeedModels()
    plantWeedModelIdByKey = {}
    plantWeedAllocatedModelIds = {}
    for _, key in ipairs(plantWeedOrder) do
        local def = plantWeedDefinitions[key]
        if isPlantWeedNewmodelsOnly(key, def) then
            -- Registrado en newmodels_red (servidor); el cliente crea con createObject(51xxx).
        else
            local parentModel = tonumber(def and def.parentModel) or 1337
            local modelId = engineRequestModel("object", parentModel)
            if modelId then
                plantWeedModelIdByKey[key] = modelId
                plantWeedAllocatedModelIds[#plantWeedAllocatedModelIds + 1] = modelId
                if not loadAndReplaceModel(modelId, def, key) then
                    outputDebugString("[crp_accesorios] No se pudo cargar variante " .. tostring(key), 1)
                end
            else
                outputDebugString("[crp_accesorios] engineRequestModel fallo para " .. tostring(key), 1)
            end
        end
    end
end

local function freePlantWeedModels()
    for _, modelId in ipairs(plantWeedAllocatedModelIds) do
        lastReplaceKeyByModelId[modelId] = nil
        pcall(function()
            engineFreeModel(modelId)
        end)
    end
    plantWeedModelIdByKey = {}
    plantWeedAllocatedModelIds = {}
end

function getPlantWeedVariantKeys()
    local out = {}
    for _, key in ipairs(plantWeedOrder) do
        out[#out + 1] = key
    end
    return out
end

function getPlantWeedModelId(variantKey)
    local key = tostring(variantKey or ""):lower()
    local nmId = plantWeedNewmodelsIdByKey[key]
    if nmId then
        return nmId
    end
    local modelId = plantWeedModelIdByKey[key]
    if modelId then
        return modelId
    end
    return false
end

local function tryCreatePlantWeedViaNewmodels(key, px, py, pz, rx, ry, rz)
    local customId = plantWeedNewmodelsIdByKey[key]
    if not customId then
        return nil
    end
    local nm = getResourceFromName("newmodels_red")
    if not nm or getResourceState(nm) ~= "running" then
        return nil
    end
    local ok, obj = pcall(function()
        return exports.newmodels_red:createObject(
            customId, px, py, pz, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0
        )
    end)
    if ok and isElement(obj) then
        return obj
    end
    return nil
end

local function applyPlantWeedScale(obj, variantKey, scaleOverride)
    if not isElement(obj) then
        return
    end
    local key = tostring(variantKey or ""):lower()
    local scale = tonumber(scaleOverride)
    if not scale or scale == 1 then
        local def = plantWeedDefinitions[key]
        scale = def and tonumber(def.scale) or scale or 1
    end
    if scale > 0 and type(setObjectScale) == "function" then
        pcall(setObjectScale, obj, scale)
    end
end

function createPlantWeedObject(variantKey, x, y, z, rx, ry, rz, interior, dimension, scaleOverride)
    local key = tostring(variantKey or ""):lower()
    local px, py, pz = tonumber(x), tonumber(y), tonumber(z)
    if not px or not py or not pz then
        return false
    end

    local obj = tryCreatePlantWeedViaNewmodels(key, px, py, pz, rx, ry, rz)
    if not isElement(obj) then
        local modelId = plantWeedModelIdByKey[key]
        if not modelId then
            return false
        end
        obj = createObject(modelId, px, py, pz, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0)
        if not isElement(obj) then
            return false
        end
    end

    setElementDoubleSided(obj, true)
    if interior ~= nil then
        setElementInterior(obj, tonumber(interior) or 0)
    end
    if dimension ~= nil then
        setElementDimension(obj, tonumber(dimension) or 0)
    end
    applyPlantWeedScale(obj, key, scaleOverride)
    return obj
end

function destroyPlantWeedObject(obj)
    if not isElement(obj) then
        return false
    end
    destroyElement(obj)
    return true
end

local function ensureWorldMarkerCheckpointModel()
    if worldMarkerCheckpointModelId then
        return worldMarkerCheckpointModelId
    end

    local txdPath = fileExistsAny({ resourceFilePath("assets/txd/checkpoint.txd"), "assets/txd/checkpoint.txd" })
    local dffPath = fileExistsAny({ resourceFilePath("assets/dff/checkpoint.dff"), "assets/dff/checkpoint.dff" })
    if not txdPath or not dffPath then
        outputDebugString("[crp_accesorios] No se encontraron checkpoint.txd / checkpoint.dff", 1)
        return nil
    end

    local parentModel = 1337
    local mid = engineRequestModel("object", parentModel)
    if not mid then
        outputDebugString("[crp_accesorios] engineRequestModel fallo para checkpoint", 1)
        return nil
    end

    local txdElem = engineLoadTXD(txdPath, true)
    if not txdElem then
        txdElem = engineLoadTXD(txdPath, false)
    end
    if not txdElem then
        outputDebugString("[crp_accesorios] engineLoadTXD fallo para checkpoint", 1)
        pcall(function() engineFreeModel(mid) end)
        return nil
    end

    if not engineImportTXD(txdElem, mid) then
        outputDebugString("[crp_accesorios] engineImportTXD fallo para checkpoint", 1)
        pcall(function() engineFreeModel(mid) end)
        return nil
    end

    local dffElem = engineLoadDFF(dffPath, mid)
    if not dffElem then dffElem = engineLoadDFF(dffPath, parentModel) end
    if not dffElem then dffElem = engineLoadDFF(dffPath, 0) end
    if not dffElem then dffElem = engineLoadDFF(dffPath) end
    if not dffElem then
        outputDebugString("[crp_accesorios] engineLoadDFF fallo para checkpoint", 1)
        pcall(function() engineFreeModel(mid) end)
        return nil
    end

    pcall(function() engineRestoreModel(mid) end)
    if not engineReplaceModel(dffElem, mid, true) then
        outputDebugString("[crp_accesorios] engineReplaceModel fallo para checkpoint en modelId " .. tostring(mid), 1)
        pcall(function() engineFreeModel(mid) end)
        return nil
    end

    worldMarkerCheckpointModelId = mid
    return mid
end

function getWorldMarkerCheckpointModelId()
    local mid = ensureWorldMarkerCheckpointModel()
    if mid then
        return mid
    end
    return false
end

function createWorldMarkerCheckpointObject(x, y, z, rx, ry, rz, interior, dimension)
    local mid = ensureWorldMarkerCheckpointModel()
    if not mid then
        return false
    end
    local px, py, pz = tonumber(x), tonumber(y), tonumber(z)
    if not px or not py or not pz then
        return false
    end
    local obj = createObject(mid, px, py, pz, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0)
    if not isElement(obj) then
        return false
    end
    setElementDoubleSided(obj, true)
    if interior ~= nil then
        setElementInterior(obj, tonumber(interior) or 0)
    end
    if dimension ~= nil then
        setElementDimension(obj, tonumber(dimension) or 0)
    end
    return obj
end

function reloadPlantWeedVariant(variantKey)
    local key = tostring(variantKey or ""):lower()
    if key == "world_marker_checkpoint" then
        worldMarkerCheckpointModelId = nil
        return ensureWorldMarkerCheckpointModel() ~= nil
    end
    local def = plantWeedDefinitions[key]
    local nmId = plantWeedNewmodelsIdByKey[key]
    if nmId then
        triggerEvent("newmodels_red:preDownloadNewModels", localPlayer, { nmId })
        return true
    end
    local modelId = plantWeedModelIdByKey[key]
    if not def or not modelId then
        return false
    end
    lastReplaceKeyByModelId[modelId] = nil
    return loadAndReplaceModel(modelId, def, key) == true
end

local function destroyAttachedAccessoryForPlayer(player, slotName)
    local playerObjects = attachedObjectByPlayer[player]
    if type(playerObjects) ~= "table" then return end

    local function destroyOne(slotKey)
        local obj = playerObjects[slotKey]
        if not isElement(obj) then
            playerObjects[slotKey] = nil
            return
        end

        clearAccessoryTexture(obj)
        if crpAttachReady() and exports.crp_attach.isAttached and exports.crp_attach:isAttached(obj) then
            pcall(function()
                exports.crp_attach:detach(obj)
            end)
        end
        destroyElement(obj)
        playerObjects[slotKey] = nil
    end

    if slotName then
        destroyOne(slotName)
    else
        for slotKey in pairs(playerObjects) do
            destroyOne(slotKey)
        end
    end

    if next(playerObjects) == nil then
        attachedObjectByPlayer[player] = nil
    end
end

local RADIO_SLOT = "radio"
local RADIO_VARIANT = "walkie_radio"
-- Legacy: objetos viejos de newmodels/voice con ID fijo o base 1943.
local WALKIE_LEGACY_IDS = { [1943] = true, [51012] = true }

local function isWalkieModelId(mid)
    mid = tonumber(mid)
    if not mid then return false end
    if WALKIE_LEGACY_IDS[mid] then return true end
    local walkieModelId = modelIdByVariant[RADIO_VARIANT]
    return walkieModelId ~= nil and mid == walkieModelId
end

local function tryCreateNewmodelsObject(modelId, px, py, pz, rx, ry, rz)
    -- Accesorios de attach ya no usan newmodels (evita base 1337 = bote si falla el replace).
    return nil
end

local function preloadWalkieModel()
    -- Carga local vía allocateAndReplaceAllVariants / loadAndReplaceModel.
end

local function getPlayerRadioAccessoryObject(player)
    local playerObjects = attachedObjectByPlayer[player]
    if type(playerObjects) ~= "table" then
        return nil
    end
    return playerObjects[RADIO_SLOT]
end

local function applyAttachOffsetsToObject(obj, att)
    if not isElement(obj) or type(att) ~= "table" or not crpAttachReady() then
        return false
    end
    if not exports.crp_attach:isAttached(obj) then
        return false
    end
    exports.crp_attach:setPositionOffset(obj, att.x or 0, att.y or 0, att.z or 0)
    exports.crp_attach:setRotationOffset(obj, att.rx or 0, att.ry or 0, att.rz or 0)
    return true
end

local function purgeForeignRadioObjects(player, keepObj)
    if not isElement(player) or not crpAttachReady() then
        return
    end
    local attached = exports.crp_attach:getAttacheds(player)
    if type(attached) == "table" then
        for _, obj in ipairs(attached) do
            if isElement(obj) and obj ~= keepObj then
                if isWalkieModelId(getElementModel(obj)) then
                    pcall(function() exports.crp_attach:detach(obj) end)
                    destroyElement(obj)
                end
            end
        end
    end
    local playerObjects = attachedObjectByPlayer[player]
    if type(playerObjects) == "table" then
        for slot, obj in pairs(playerObjects) do
            if slot ~= RADIO_SLOT and isElement(obj) then
                if isWalkieModelId(getElementModel(obj)) then
                    destroyAttachedAccessoryForPlayer(player, slot)
                end
            end
        end
    end
end

local function refreshWalkieRadioAttach(player)
    player = player or localPlayer
    if not isElement(player) then return false end
    local obj = getPlayerRadioAccessoryObject(player)
    if not isElement(obj) then return false end
    local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[RADIO_VARIANT]
    if not def then return false end
    return applyAttachOffsetsToObject(obj, mergeAttachOffsets(def))
end

local function shouldHidePlayerCosmetics(player)
    if not isElement(player) then return false end
    return getElementData(player, "freecam.enabled") == true
        or getElementData(player, "staff.invisible") == true
end

local syncSlotCooldown = {}
local SYNC_SLOT_COOLDOWN_MS = 150

local function syncAccessorySlotForPlayer(player, slotName)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if not slotName or slotName == "" then return end
    if shouldHidePlayerCosmetics(player) then
        destroyAttachedAccessoryForPlayer(player, slotName)
        return
    end

    local varKey = getElementData(player, getSlotDataKey(slotName), true)
    if not varKey or varKey == false then
        destroyAttachedAccessoryForPlayer(player, slotName)
        return
    end
    varKey = tostring(varKey)

    local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[varKey]
    local modelId = modelIdByVariant[varKey]
    if not def or not modelId then
        destroyAttachedAccessoryForPlayer(player, slotName)
        return
    end
    if isAccessoryAllowedForPlayer and not isAccessoryAllowedForPlayer(player, def) then
        destroyAttachedAccessoryForPlayer(player, slotName)
        return
    end
    if not crpAttachReady() then
        setTimer(function(p, slot)
            if isElement(p) then
                syncAccessorySlotForPlayer(p, slot)
            end
        end, 800, 3, player, slotName)
        return
    end

    if not isExternalReplace(def) then
        if def.shareModelFrom then
            local parentId = modelIdByVariant[def.shareModelFrom]
            if not parentId or not lastReplaceKeyByModelId[parentId] then
                local parentDef = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[def.shareModelFrom]
                if parentId and parentDef then
                    loadAndReplaceModel(parentId, parentDef, def.shareModelFrom)
                end
            end
        else
            local loaded = loadAndReplaceModel(modelId, def, varKey)
            if not loaded then
                outputDebugString("[crp_accesorios] loadAndReplaceModel fallo: " .. tostring(varKey), 1)
                destroyAttachedAccessoryForPlayer(player, slotName)
                if varKey == RADIO_VARIANT and player == localPlayer then
                    outputChatBox("#FF8080[Radio] #FFFFFFNo se pudo cargar walkie_radio.dff (/stop model-Radio y /restart crp_accesorios)", 255, 255, 255, true)
                end
                return
            end
        end
    end
    local att = mergeAttachOffsets(def)

    local playerObjects = attachedObjectByPlayer[player]
    local existingObj = type(playerObjects) == "table" and playerObjects[slotName]
    if isElement(existingObj) and exports.crp_attach:isAttached(existingObj) then
        local existingMid = getElementModel(existingObj)
        local sameModel = existingMid == modelId
            or (varKey == RADIO_VARIANT and isWalkieModelId(existingMid))
        if sameModel then
            setElementInterior(existingObj, getElementInterior(player))
            setElementDimension(existingObj, getElementDimension(player))
            applyAttachOffsetsToObject(existingObj, att)
            local objScale = tonumber(def.objectScale)
            if objScale and objScale > 0 and type(setObjectScale) == "function" then
                pcall(setObjectScale, existingObj, objScale)
            end
            applyAccessoryTexture(existingObj, def)
            if varKey == RADIO_VARIANT then
                purgeForeignRadioObjects(player, existingObj)
            end
            return
        end
    end

    local cdKey = tostring(player) .. ":" .. slotName .. ":" .. varKey
    local now = getTickCount()
    if syncSlotCooldown[cdKey] and (now - syncSlotCooldown[cdKey]) < SYNC_SLOT_COOLDOWN_MS then
        return
    end
    syncSlotCooldown[cdKey] = now

    if varKey == RADIO_VARIANT then
        purgeForeignRadioObjects(player, nil)
    end

    -- Mismo slot (chapeu / gorra, etc.): recrear objeto solo si hace falta.
    destroyAttachedAccessoryForPlayer(player, slotName)

    playerObjects = attachedObjectByPlayer[player]
    if type(playerObjects) ~= "table" then
        playerObjects = {}
        attachedObjectByPlayer[player] = playerObjects
    end

    local px, py, pz = getElementPosition(player)
    local obj
    if isExternalReplace(def) then
        obj = tryCreateNewmodelsObject(modelId, px, py, pz)
    end
    if not isElement(obj) then
        obj = createObject(modelId, px, py, pz)
    end
    if not isElement(obj) then
        outputDebugString("[crp_accesorios] No se pudo crear objeto local para " .. tostring(varKey) .. " (memoria?)", 1)
        if varKey == RADIO_VARIANT and player == localPlayer then
            outputChatBox("#FF8080[Radio] #FFFFFFModelo walkie no cargado. /stop model-Radio, /restart crp_accesorios y reconecta.", 255, 255, 255, true)
        end
        return
    end
    setElementCollisionsEnabled(obj, false)
    setElementDoubleSided(obj, true)
    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))
    local objScale = tonumber(def.objectScale)
    if objScale and objScale > 0 and type(setObjectScale) == "function" then
        pcall(setObjectScale, obj, objScale)
    end
    local ok = exports.crp_attach:attach(obj, player, att.bone, att.x, att.y, att.z, att.rx, att.ry, att.rz)
    if not ok then
        clearAccessoryTexture(obj)
        destroyElement(obj)
        outputDebugString("[crp_accesorios] crp_attach:attach fallo para " .. tostring(varKey)
            .. " bone=" .. tostring(att.bone)
            .. " pos=" .. tostring(att.x) .. "," .. tostring(att.y) .. "," .. tostring(att.z), 1)
        if varKey == RADIO_VARIANT and player == localPlayer then
            outputChatBox("#FF8080[Radio] #FFFFFFAttach fallo (bone " .. tostring(att.bone) .. ")", 255, 255, 255, true)
        end
        return
    end
    applyAttachOffsetsToObject(obj, att)
    applyAccessoryTexture(obj, def)
    attachedObjectByPlayer[player][slotName] = obj
    if varKey == RADIO_VARIANT then
        purgeForeignRadioObjects(player, obj)
    end
end

local function syncAccessoryForPlayer(player)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    for _, slotName in ipairs(getAllSlots()) do
        syncAccessorySlotForPlayer(player, slotName)
    end
end

local function setAccessoriesHiddenForFreecam(player, hidden)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if hidden then
        destroyAttachedAccessoryForPlayer(player)
    else
        syncAccessoryForPlayer(player)
    end
end

local function forgetModelCache(obj)
    if not isElement(obj) then return end
    local mid = getElementModel(obj)
    lastReplaceKeyByModelId[mid] = nil
end

local function rescanAllSyncedAccessories()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        if isElement(player) then
            syncAccessoryForPlayer(player)
        end
    end
end

function applyAccessoryVariant(key)
    triggerServerEvent("crp_accesorios:serverSetVariant", getResourceRootElement(getThisResource()), key, nil)
    return true
end

function restoreAccessorySlotModel()
    triggerServerEvent("crp_accesorios:serverSetVariant", getResourceRootElement(getThisResource()), "quitar", nil)
    return true
end

function getAccessoryCurrentVariant()
    if not isElement(localPlayer) then return nil end
    local out = {}
    for _, slotName in ipairs(getAllSlots()) do
        local v = getElementData(localPlayer, getSlotDataKey(slotName), true)
        if v ~= false and v ~= nil then
            out[slotName] = tostring(v)
        end
    end
    return next(out) and out or nil
end

function getAccessoryVariantKeys()
    local out = {}
    local variants = (ConfigAccesorios and ConfigAccesorios.variants) or {}
    for name in pairs(variants) do
        out[#out + 1] = tostring(name)
    end
    table.sort(out)
    return out
end

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "player" then return end
    if shouldHidePlayerCosmetics(source) then
        destroyAttachedAccessoryForPlayer(source)
        return
    end
    syncAccessoryForPlayer(source)
end)

addEventHandler("onClientElementModelChange", root, function()
    if getElementType(source) ~= "player" then return end
    local p = source
    setTimer(function()
        if isElement(p) then
            syncAccessoryForPlayer(p)
        end
    end, 100, 1)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if getElementType(source) ~= "player" then return end
    if dataName == "freecam.enabled" or dataName == "staff.invisible" then
        setAccessoriesHiddenForFreecam(source, shouldHidePlayerCosmetics(source))
        return
    end
    local slotName = tostring(dataName or ""):match("^accesorio:slot:(.+)$")
    if not slotName then return end
    syncAccessorySlotForPlayer(source, slotName)
end)

addEvent("crp_accesorios:resyncPlayer", true)
addEventHandler("crp_accesorios:resyncPlayer", root, function(player, slotName)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    -- Limpiar cooldown para permitir recrear el objeto en reintentos.
    local slot = slotName and tostring(slotName) or nil
    for key in pairs(syncSlotCooldown) do
        if tostring(key):find(tostring(player), 1, true) then
            if not slot or tostring(key):find(slot, 1, true) then
                syncSlotCooldown[key] = nil
            end
        end
    end
    local function doSync(p, s)
        if not isElement(p) then
            return
        end
        if s and s ~= "" then
            syncAccessorySlotForPlayer(p, s)
        else
            syncAccessoryForPlayer(p)
        end
    end
    doSync(player, slot)
    setTimer(doSync, 200, 1, player, slot)
    setTimer(doSync, 500, 1, player, slot)
end)

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) ~= "player" then return end
    destroyAttachedAccessoryForPlayer(source)
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) ~= "player" then return end
    destroyAttachedAccessoryForPlayer(source)
end)

addEventHandler("onClientElementDimensionChange", root, function()
    if getElementType(source) ~= "player" then return end
    local playerObjects = attachedObjectByPlayer[source]
    if type(playerObjects) ~= "table" then return end
    for _, obj in pairs(playerObjects) do
        if isElement(obj) then
            setElementDimension(obj, getElementDimension(source))
        end
    end
end)

addEventHandler("onClientElementInteriorChange", root, function()
    if getElementType(source) ~= "player" then return end
    local playerObjects = attachedObjectByPlayer[source]
    if type(playerObjects) ~= "table" then return end
    for _, obj in pairs(playerObjects) do
        if isElement(obj) then
            setElementInterior(obj, getElementInterior(source))
        end
    end
end)

local function variantListText()
    local keys = getAccessoryVariantKeys()
    return #keys > 0 and table.concat(keys, ", ") or "(sin variantes en config)"
end

local function resolveCommandVariant(cmd, arg)
    local cfg = ConfigAccesorios or {}
    local aliases = cfg.commandVariantAliases or {}
    local commandName = tostring(cmd or ""):lower()
    local argName = arg and tostring(arg):lower() or ""

    if aliases[commandName] then
        local variantKey = tostring(aliases[commandName])
        local slotName = getVariantSlot(variantKey)
        if argName == "" or argName == "on" or argName == "poner" then
            return variantKey, nil
        end
        if argName == "off" or argName == "quitar" or argName == "none" or argName == "reset" then
            return "quitar", slotName
        end
    end

    if arg and tostring(arg) ~= "" then
        local lowered = tostring(arg):lower()
        return aliases[lowered] or tostring(arg), nil
    end

    return nil
end

local function onAccesorioCommand(cmd, arg1)
    local a1 = arg1 and tostring(arg1):gsub("^%s+", ""):gsub("%s+$", "") or ""
    if a1 == "" or a1:lower() == "ayuda" or a1:lower() == "help" then
        outputChatBox("=== Accesorios sincronizados por jugador ===", 120, 200, 255)
        outputChatBox("/" .. cmd .. " lista", 200, 200, 200)
        outputChatBox("/" .. cmd .. " <clave>  — ej: /" .. cmd .. " versace", 200, 200, 200)
        outputChatBox("/" .. cmd .. " quitar", 200, 200, 200)
        outputChatBox("Cada cliente crea y pega el accesorio al jugador usando custom IDs.", 180, 180, 255)
        return
    end

    local low = a1:lower()
    if low == "lista" or low == "list" then
        outputChatBox("Claves: " .. variantListText(), 160, 220, 160)
        return
    end

    local wanted, targetSlot = resolveCommandVariant(cmd, a1)
    if not wanted then
        outputChatBox("[Accesorios] Usa /" .. cmd .. " <clave> o /" .. cmd .. " lista", 255, 120, 120)
        return
    end

    local wlow = tostring(wanted):lower()
    if wlow ~= "quitar" and wlow ~= "off" and wlow ~= "none" and wlow ~= "reset" then
        local defShop = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[tostring(wanted)]
        if defShop and defShop.shop == true then
            outputChatBox("[Accesorios] Ese accesorio solo se compra en la tienda.", 255, 160, 60)
            return
        end
        if defShop and defShop.commandOnly and tostring(defShop.commandOnly):lower() ~= tostring(cmd):lower() then
            outputChatBox("[Accesorios] Usa /" .. tostring(defShop.commandOnly) .. " para ese accesorio.", 255, 160, 60)
            return
        end
    end

    triggerServerEvent("crp_accesorios:serverSetVariant", getResourceRootElement(getThisResource()), wanted, targetSlot)
    local wantedLow = tostring(wanted):lower()
    if wantedLow == "quitar" or wantedLow == "off" or wantedLow == "none" or wantedLow == "reset" then
        if targetSlot and targetSlot ~= "" then
            outputChatBox("[Accesorios] Solicitud: quitar slot " .. tostring(targetSlot) .. ".", 160, 220, 160)
        else
            outputChatBox("[Accesorios] Solicitud: quitar todo.", 160, 220, 160)
        end
    else
        local slotLabel = getVariantSlot(tostring(wanted)) or "?"
        outputChatBox("[Accesorios] Solicitud: " .. tostring(wanted) .. " en slot " .. tostring(slotLabel) .. ".", 120, 220, 120)
    end
end

local function registerAccesorioCommands()
    local cfg = ConfigAccesorios or {}
    local names = cfg.chatCommands
    if type(names) ~= "table" or #names == 0 then return end
    for _, name in ipairs(names) do
        local n = tostring(name or ""):gsub("^/", "")
        if n ~= "" then addCommandHandler(n, onAccesorioCommand, false, false) end
    end
end

local function unregisterAccesorioCommands()
    local cfg = ConfigAccesorios or {}
    local names = cfg.chatCommands
    if type(names) ~= "table" then return end
    for _, name in ipairs(names) do
        local n = tostring(name or ""):gsub("^/", "")
        if n ~= "" then removeCommandHandler(n, onAccesorioCommand) end
    end
end

-- =====================================================================
-- 🔥 EXPORTS PARA APLICAR ACCESORIOS A PEDS (selector de personajes)
-- ─ `syncAccessorySlotForPlayer` espera que el elemento tenga
--   `elementData` con la variante seleccionada. Para peds del selector
--   no tiene sentido sincronizar elementData; en lugar de eso aplicamos
--   directamente desde un mapa { slot = variantKey } recibido por
--   parámetro. Funciona porque `crp_attach` acepta peds como target.
-- =====================================================================
function applyAccessoriesToElement(element, slotsTbl)
    if not isElement(element) then return false end
    if not crpAttachReady() then return false end
    --- Limpieza previa para no acumular objetos.
    destroyAttachedAccessoryForPlayer(element)
    if type(slotsTbl) ~= "table" then return true end

    for slotName, variantKey in pairs(slotsTbl) do
        local varKey = tostring(variantKey or "")
        local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[varKey]
        local modelId = modelIdByVariant[varKey]
        if def and modelId and (not isAccessoryAllowedForPlayer or isAccessoryAllowedForPlayer(element, def)) then
            loadAndReplaceModel(modelId, def, varKey)
            local att = mergeAttachOffsets(def)
            local px, py, pz = getElementPosition(element)
            local obj = createObject(modelId, px, py, pz)
            if isElement(obj) then
                setElementCollisionsEnabled(obj, false)
                setElementDoubleSided(obj, true)
                setElementInterior(obj, getElementInterior(element))
                setElementDimension(obj, getElementDimension(element))
                local objScale = tonumber(def.objectScale)
                if objScale and objScale > 0 and type(setObjectScale) == "function" then
                    pcall(setObjectScale, obj, objScale)
                end
                local ok = exports.crp_attach:attach(obj, element, att.bone, att.x, att.y, att.z, att.rx, att.ry, att.rz)
                if not ok then
                    clearAccessoryTexture(obj)
                    destroyElement(obj)
                else
                    applyAccessoryTexture(obj, def)
                    if not attachedObjectByPlayer[element] then
                        attachedObjectByPlayer[element] = {}
                    end
                    attachedObjectByPlayer[element][slotName] = obj
                end
            end
        end
    end
    return true
end

function destroyAccessoriesOnElement(element)
    if not isElement(element) then return false end
    destroyAttachedAccessoryForPlayer(element)
    return true
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    allocateAndReplaceAllVariants()
    allocatePlantWeedModels()
    preloadWalkieModel()
    local modelRadio = getResourceFromName("model-Radio")
    if modelRadio and getResourceState(modelRadio) == "running" then
        outputChatBox("#FF8080[Accesorios] #FFFFFFDetén model-Radio (/stop model-Radio): duplica el modelo de radio.", 255, 255, 255, true)
    end
    setTimer(function()
        ensureWorldMarkerCheckpointModel()
    end, 100, 1)
    registerAccesorioCommands()
    setTimer(function()
        rescanAllSyncedAccessories()
        refreshWalkieRadioAttach(localPlayer)
        for _, player in ipairs(getElementsByType("player", root, true)) do
            if shouldHidePlayerCosmetics(player) then
                destroyAttachedAccessoryForPlayer(player)
            end
        end
    end, 500, 1)
end)

addEventHandler("onClientResourceStart", root, function(startedRes)
    if getResourceName(startedRes) == "crp_attach" then
        setTimer(function()
            rescanAllSyncedAccessories()
            refreshWalkieRadioAttach(localPlayer)
        end, 300, 1)
    elseif getResourceName(startedRes) == "newmodels_red" then
        preloadWalkieModel()
        setTimer(function()
            rescanAllSyncedAccessories()
            refreshWalkieRadioAttach(localPlayer)
        end, 400, 1)
    end
end)

addEvent("crp_accesorios:modelsReady", true)
addEventHandler("crp_accesorios:modelsReady", root, function()
    preloadWalkieModel()
    setTimer(function()
        rescanAllSyncedAccessories()
        refreshWalkieRadioAttach(localPlayer)
    end, 200, 1)
end)

addCommandHandler("tuneradio", function(_, x, y, z, rx, ry, rz)
    local obj = getPlayerRadioAccessoryObject(localPlayer)
    if not isElement(obj) then
        outputChatBox("#FF8080[Radio] #FFFFFFActiva la radio (item 32) primero.", 255, 255, 255, true)
        return
    end
    if not crpAttachReady() or not exports.crp_attach:isAttached(obj) then
        outputChatBox("#FF8080[Radio] #FFFFFFEl objeto no esta attached con crp_attach.", 255, 255, 255, true)
        return
    end
    local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[RADIO_VARIANT]
    local att = mergeAttachOffsets(def)
    if x then att.x = tonumber(x) or att.x end
    if y then att.y = tonumber(y) or att.y end
    if z then att.z = tonumber(z) or att.z end
    if rx then att.rx = tonumber(rx) or att.rx end
    if ry then att.ry = tonumber(ry) or att.ry end
    if rz then att.rz = tonumber(rz) or att.rz end
    applyAttachOffsetsToObject(obj, att)
    outputChatBox(string.format(
        "#80FF80[Radio] #FFFFFFoffset x=%.3f y=%.3f z=%.3f rot=%.1f/%.1f/%.1f",
        att.x, att.y, att.z, att.rx, att.ry, att.rz
    ), 255, 255, 255, true)
end)

addCommandHandler("tunereloj", function(_, x, y, z, rx, ry, rz)
    local playerObjects = attachedObjectByPlayer[localPlayer]
    local obj = playerObjects and playerObjects["wrist"]
    if not isElement(obj) then
        outputChatBox("#FF8080[Reloj] #FFFFFFPon el reloj primero con /reloj.", 255, 255, 255, true)
        return
    end
    if not crpAttachReady() or not exports.crp_attach:isAttached(obj) then
        outputChatBox("#FF8080[Reloj] #FFFFFFEl objeto no esta attached.", 255, 255, 255, true)
        return
    end
    local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants.reloj
    local att = mergeAttachOffsets(def)
    if x then att.x = tonumber(x) or att.x end
    if y then att.y = tonumber(y) or att.y end
    if z then att.z = tonumber(z) or att.z end
    if rx then att.rx = tonumber(rx) or att.rx end
    if ry then att.ry = tonumber(ry) or att.ry end
    if rz then att.rz = tonumber(rz) or att.rz end
    applyAttachOffsetsToObject(obj, att)
    outputChatBox(string.format(
        "#80FF80[Reloj] #FFFFFFoffset x=%.3f y=%.3f z=%.3f rot=%.1f/%.1f/%.1f",
        att.x, att.y, att.z, att.rx, att.ry, att.rz
    ), 255, 255, 255, true)
    outputChatBox("#AAAAAACopia esos valores a config.lua → variants.reloj.attach", 255, 255, 255, true)
end)

addCommandHandler("tunearetas", function(_, x, y, z, rx, ry, rz)
    local playerObjects = attachedObjectByPlayer[localPlayer]
    local obj = playerObjects and playerObjects["ears"]
    if not isElement(obj) then
        outputChatBox("#FF8080[Aretas] #FFFFFFEquipalas primero: /acc aretas", 255, 255, 255, true)
        return
    end
    if not crpAttachReady() or not exports.crp_attach:isAttached(obj) then
        outputChatBox("#FF8080[Aretas] #FFFFFFEl objeto no esta attached.", 255, 255, 255, true)
        return
    end
    local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants.aretas
    local att = mergeAttachOffsets(def)
    if x then att.x = tonumber(x) or att.x end
    if y then att.y = tonumber(y) or att.y end
    if z then att.z = tonumber(z) or att.z end
    if rx then att.rx = tonumber(rx) or att.rx end
    if ry then att.ry = tonumber(ry) or att.ry end
    if rz then att.rz = tonumber(rz) or att.rz end
    applyAttachOffsetsToObject(obj, att)
    outputChatBox(string.format(
        "#80FF80[Aretas] #FFFFFFoffset x=%.3f y=%.3f z=%.3f rot=%.1f/%.1f/%.1f",
        att.x, att.y, att.z, att.rx, att.ry, att.rz
    ), 255, 255, 255, true)
    outputChatBox("#AAAAAACopia esos valores a config.lua → variants.aretas.attach", 255, 255, 255, true)
end)

addCommandHandler("tuneanillo", function(_, x, y, z, rx, ry, rz)
    local playerObjects = attachedObjectByPlayer[localPlayer]
    local obj = playerObjects and playerObjects["ring"]
    if not isElement(obj) then
        outputChatBox("#FF8080[Anillo] #FFFFFFEquipalo primero: /acc anillo", 255, 255, 255, true)
        return
    end
    if not crpAttachReady() or not exports.crp_attach:isAttached(obj) then
        outputChatBox("#FF8080[Anillo] #FFFFFFEl objeto no esta attached.", 255, 255, 255, true)
        return
    end
    local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants.anillo
    local att = mergeAttachOffsets(def)
    if x then att.x = tonumber(x) or att.x end
    if y then att.y = tonumber(y) or att.y end
    if z then att.z = tonumber(z) or att.z end
    if rx then att.rx = tonumber(rx) or att.rx end
    if ry then att.ry = tonumber(ry) or att.ry end
    if rz then att.rz = tonumber(rz) or att.rz end
    applyAttachOffsetsToObject(obj, att)
    outputChatBox(string.format(
        "#80FF80[Anillo] #FFFFFFoffset x=%.3f y=%.3f z=%.3f rot=%.1f/%.1f/%.1f",
        att.x, att.y, att.z, att.rx, att.ry, att.rz
    ), 255, 255, 255, true)
    outputChatBox("#AAAAAACopia esos valores a config.lua → variants.anillo.attach", 255, 255, 255, true)
end)

addCommandHandler("tunemanilla", function(_, x, y, z, rx, ry, rz)
    local playerObjects = attachedObjectByPlayer[localPlayer]
    local obj = playerObjects and playerObjects["wrist_r"]
    if not isElement(obj) then
        outputChatBox("#FF8080[Manilla] #FFFFFFEquipalo primero: /acc manilla", 255, 255, 255, true)
        return
    end
    if not crpAttachReady() or not exports.crp_attach:isAttached(obj) then
        outputChatBox("#FF8080[Manilla] #FFFFFFEl objeto no esta attached.", 255, 255, 255, true)
        return
    end
    local def = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants.cubana_manilla
    local att = mergeAttachOffsets(def)
    if x then att.x = tonumber(x) or att.x end
    if y then att.y = tonumber(y) or att.y end
    if z then att.z = tonumber(z) or att.z end
    if rx then att.rx = tonumber(rx) or att.rx end
    if ry then att.ry = tonumber(ry) or att.ry end
    if rz then att.rz = tonumber(rz) or att.rz end
    applyAttachOffsetsToObject(obj, att)
    outputChatBox(string.format(
        "#80FF80[Manilla] #FFFFFFoffset x=%.3f y=%.3f z=%.3f rot=%.1f/%.1f/%.1f",
        att.x, att.y, att.z, att.rx, att.ry, att.rz
    ), 255, 255, 255, true)
    outputChatBox("#AAAAAACopia esos valores a config.lua → variants.cubana_manilla.attach", 255, 255, 255, true)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unregisterAccesorioCommands()
    if AccTextureShader and AccTextureShader.clearAll then
        AccTextureShader.clearAll()
    end
    for player in pairs(attachedObjectByPlayer) do
        destroyAttachedAccessoryForPlayer(player)
    end
    freePlantWeedModels()
    freeAllVariantModels()
    if worldMarkerCheckpointModelId then
        pcall(function() engineFreeModel(worldMarkerCheckpointModelId) end)
        worldMarkerCheckpointModelId = nil
    end
end)
