--[[
  Registra vehículos definidos en cfg.lua dentro de newmodels_red (addExternalModels),
  igual que crp_accesorios hace con objetos plantweed.
]]

local registeredIds = {}

local function resourcePath(rel)
    rel = tostring(rel or ""):gsub("^/+", "")
    if rel == "" then
        return nil
    end
    -- Ruta ya absoluta a otro resource (ej. ":canam/landstal.dff") — fileExists/newmodels la resuelven igual que crp_accesorios.
    if rel:sub(1, 1) == ":" then
        return rel
    end
    return ":" .. getResourceName(getThisResource()) .. "/" .. rel
end

local function buildExternalList()
    local cfg = VehicleModelsCfg or {}
    local list = {}
    local ids = {}

    for _, v in ipairs(cfg.vehicles or {}) do
        if type(v) == "table" then
            local cid = tonumber(v.id)
            local base = tonumber(v.base_id)
            local dffRel = v.dff
            local txdRel = v.txd
            if cid and base and dffRel and txdRel then
                local dffPath = resourcePath(dffRel)
                local txdPath = resourcePath(txdRel)
                local entry = {
                    type = "vehicle",
                    id = cid,
                    base_id = base,
                    path = { dff = dffPath, txd = txdPath },
                    name = v.name or ("vehicle_" .. tostring(cid)),
                }
                if v.metaDownloadFalse == true then
                    entry.metaDownloadFalse = true
                    entry.requireActivate = true
                end
                if v.disableAutoFree == true then
                    entry.disableAutoFree = true
                end
                if type(v.lodDistance) == "number" then
                    entry.lodDistance = v.lodDistance
                end
                if v.alphaTransparency == true then
                    entry.alphaTransparency = true
                end
                if type(v.physicalPropsGroup) == "number" then
                    entry.physicalPropsGroup = v.physicalPropsGroup
                end
                if v.loadFilesWithBaseModel == true then
                    entry.loadFilesWithBaseModel = true
                end
                list[#list + 1] = entry
                ids[#ids + 1] = cid
            else
                outputDebugString(
                    "[crp_vehicle_models] Entrada ignorada (falta id, base_id, dff o txd): " .. tostring(v.name),
                    2
                )
            end
        end
    end

    return list, ids
end

function registerVehicleModelsFromCfg()
    local nm = exports.newmodels_red
    if not nm or not nm.addExternalModels then
        outputDebugString("[crp_vehicle_models] newmodels_red no está disponible (¿include en meta.xml?).", 1)
        return false
    end

    local list, ids = buildExternalList()

    -- Evita remove+add doble (include + vehicles onStart, o restart parcial)
    if #registeredIds > 0 and #registeredIds == #ids then
        local same = true
        for i, id in ipairs(ids) do
            if registeredIds[i] ~= id then
                same = false
                break
            end
        end
        if same then
            return true
        end
    end

    if #registeredIds > 0 and nm.removeExternalModels then
        nm:removeExternalModels(registeredIds)
    end

    registeredIds = ids

    if #list == 0 then
        outputDebugString("[crp_vehicle_models] Sin entradas en VehicleModelsCfg.vehicles (añade cfg y archivos).", 2)
        return true
    end

    local ok, err = nm:addExternalModels(list, false)
    if not ok then
        outputDebugString("[crp_vehicle_models] addExternalModels falló: " .. tostring(err), 1)
        registeredIds = {}
        return false
    end

    outputDebugString("[crp_vehicle_models] Registrados " .. #list .. " vehículo(s) custom en newmodels_red.", 3)
    return true
end

function unregisterVehicleModelsFromCfg()
    local nm = exports.newmodels_red
    if not nm or not nm.removeExternalModels or #registeredIds == 0 then
        registeredIds = {}
        return
    end
    nm:removeExternalModels(registeredIds)
    registeredIds = {}
end

function getRegisteredVehicleModelIds()
    local t = {}
    for i, id in ipairs(registeredIds) do
        t[i] = id
    end
    return t
end

--- Nombre legible para UI/logs en servidor (getVehicleNameFromModel falla en IDs custom).
function getDisplayNameForModelId(modelId)
    modelId = tonumber(modelId)
    if not modelId then
        return nil
    end
    local cfg = VehicleModelsCfg and VehicleModelsCfg.vehicles
    if type(cfg) ~= "table" then
        return nil
    end
    for _, v in ipairs(cfg) do
        if type(v) == "table" and tonumber(v.id) == modelId then
            return tostring(v.name or ("vehicle_" .. modelId))
        end
    end
    return nil
end

addEventHandler("onResourceStart", resourceRoot, function()
    registerVehicleModelsFromCfg()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    unregisterVehicleModelsFromCfg()
end)

-- Cuando el cliente termina de descargar los DFF/TXD de este resource, re-sincroniza
-- newmodels para que vuelva a intentar cargar modelos externos (evita race al conectar).
addEventHandler("onPlayerResourceStart", root, function(startedResource)
    if startedResource ~= resource then
        return
    end
    local nm = exports.newmodels_red
    if nm and nm.resyncCustomModelsForPlayer then
        nm:resyncCustomModelsForPlayer(source)
    end
end)
