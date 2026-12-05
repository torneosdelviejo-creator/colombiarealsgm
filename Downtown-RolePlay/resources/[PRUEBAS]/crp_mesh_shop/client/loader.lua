addEvent("crp_mesh_character:apply", true)

local loaded = false
local loadAttempts = 0
local MAX_ATTEMPTS = 30

local function resolvePath(relative)
    relative = relative:gsub("^/+", "")
    if fileExists(relative) then
        return relative
    end
    local prefixed = ":" .. getResourceName(getThisResource()) .. "/" .. relative
    if fileExists(prefixed) then
        return prefixed
    end
    return relative
end

local function assetExists(relative)
    local path = resolvePath(relative)
    return path ~= "" and fileExists(path)
end

local function loadGenderModel(gender, info)
    local modelId = tonumber(info.id)
    if not modelId then
        outputDebugString("[crp_mesh_character] ID de modelo inválido: " .. tostring(gender), 1)
        return false
    end

    local txdPath = resolvePath(info.txd)
    local dffPath = resolvePath(info.dff)

    if not fileExists(txdPath) then
        outputDebugString("[crp_mesh_character] TXD no encontrado: " .. txdPath, 1)
        return false
    end
    if not fileExists(dffPath) then
        outputDebugString("[crp_mesh_character] DFF no encontrado: " .. dffPath, 1)
        return false
    end

    local txd = engineLoadTXD(txdPath, true)
    if not txd then
        txd = engineLoadTXD(txdPath, false)
    end
    if not txd then
        outputDebugString("[crp_mesh_character] engineLoadTXD falló: " .. txdPath, 1)
        return false
    end
    if not engineImportTXD(txd, modelId) then
        outputDebugString("[crp_mesh_character] engineImportTXD falló para modelo " .. modelId, 1)
        return false
    end

    local dff = engineLoadDFF(dffPath, modelId)
    if not dff then
        dff = engineLoadDFF(dffPath)
    end
    if not dff then
        outputDebugString("[crp_mesh_character] engineLoadDFF falló: " .. dffPath, 1)
        return false
    end
    if not engineReplaceModel(dff, modelId, true) then
        if not engineReplaceModel(dff, modelId) then
            outputDebugString("[crp_mesh_character] engineReplaceModel falló para modelo " .. modelId, 1)
            return false
        end
    end

    outputDebugString("[crp_mesh_character] Modelo " .. gender .. " cargado en ID " .. modelId)
    return true
end

function isMeshCharacterModel(modelId)
    return config.getGenderByModel(modelId) ~= nil
end

function loadMeshModels()
    if loaded then
        return true
    end

    loadAttempts = loadAttempts + 1

    local maleReady = assetExists(config.models.male.dff) and assetExists(config.models.male.txd)
    local femaleReady = assetExists(config.models.female.dff) and assetExists(config.models.female.txd)

    if not maleReady or not femaleReady then
        if loadAttempts <= MAX_ATTEMPTS then
            outputDebugString("[crp_mesh_character] Esperando descarga de modelos (" .. loadAttempts .. "/" .. MAX_ATTEMPTS .. ")...", 2)
        end
        return false
    end

    local okMale = loadGenderModel("male", config.models.male)
    local okFemale = loadGenderModel("female", config.models.female)
    loaded = okMale and okFemale

    if loaded and type(onMeshModelsLoaded) == "function" then
        onMeshModelsLoaded()
    end

    return loaded
end

function isMeshModelsLoaded()
    return loaded
end

local function scheduleLoad()
    if loaded then
        return
    end
    if loadAttempts >= MAX_ATTEMPTS then
        outputDebugString("[crp_mesh_character] No se pudieron cargar los modelos tras " .. MAX_ATTEMPTS .. " intentos. Verifica que models/*.dff existan en el servidor.", 1)
        return
    end
    setTimer(loadMeshModels, 2000, 1)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadMeshModels()
    scheduleLoad()
end)

addEventHandler("onClientFileDownloadComplete", root, function(fileName, success, resource)
    if resource ~= getThisResource() or not success then
        return
    end
    -- No recargar Male/Female si ya están listos: cada DFF/TXD extra
    -- (ropas nuevas) disparaba replaceModel y dejaba al ped sin texturas + lag.
    if loaded then
        return
    end
    if fileName:find("models/", 1, true) and (fileName:find("%.dff") or fileName:find("%.txd")) then
        loadMeshModels()
    end
end)
