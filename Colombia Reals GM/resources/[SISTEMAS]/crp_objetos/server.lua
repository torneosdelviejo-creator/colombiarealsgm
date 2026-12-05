--[[ ============================================================
     SISTEMA DE OBJETOS - SERVER.LUA
     Autor: YANIOR-97  |  Versión 2.0
     ============================================================ ]]

local objetos = {
    { model = 1337, modelToken = "51009", x = 2798.798828125, y = -1436.0361328125, z = -56.108070373535, rx = 0, ry = 0, rz = 0 },
}

-- Tabla de objetos guardados dinámicamente (cargados desde archivo)
local savedObjects = {}
local managedByUid = {}
local uidByElement = {}
local DB_TABLE = "crp_objetos_saved"
local saveSavedObjects
local deleteSavedObject

local function canUseEditor(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    local account = getPlayerAccount(player)
    if not account or isGuestAccount(account) then
        return false
    end
    local accName = getAccountName(account)
    for _, groupName in ipairs((Config and Config.Acls) or { "Administrador", "Desarrollador" }) do
        local group = aclGetGroup(groupName)
        if group and isObjectInACLGroup("user." .. accName, group) then
            return true
        end
    end
    return false
end

local function mapAccesoriosInputAlias(alias)
    local token = tostring(alias or ""):lower()
    if token == "" then return token end
    local map = Config and Config.AccesoriosObjectAliases
    if type(map) == "table" and map[token] then
        return tostring(map[token]):lower()
    end
    return token
end

local function resolveAccesoriosWorldModelId(alias)
    local token = mapAccesoriosInputAlias(alias)
    if token == "" then return nil end
    local ok, serverModel = pcall(function()
        if exports and exports.crp_accesorios and exports.crp_accesorios.getPlantWeedModelId then
            return exports.crp_accesorios:getPlantWeedModelId(token)
        end
        return false
    end)
    if ok and tonumber(serverModel) then
        return tonumber(serverModel)
    end
    return nil
end

local function resolveModelForPlacement(model, modelToken)
    local token = tostring(modelToken or ""):lower()
    if token ~= "" then
        local fromToken = resolveAccesoriosWorldModelId(token)
        if fromToken then
            return fromToken
        end
        return nil
    end

    local numericModel = tonumber(model)
    if numericModel then
        return math.floor(numericModel)
    end

    return nil
end

local function isKnownAccesorioToken(token)
    token = tostring(token or ""):lower()
    if token == "" then return false end
    local known = Config and Config.KnownAccesorioTokens
    return type(known) == "table" and known[token] == true
end

local function sanitizeModelToken(modelToken)
    local token = mapAccesoriosInputAlias(modelToken)
    if token == "" then return nil end
    if isKnownAccesorioToken(token) then
        return token
    end
    if resolveAccesoriosWorldModelId(token) then
        return token
    end
    local raw = tostring(modelToken or ""):lower()
    if raw ~= token and (isKnownAccesorioToken(raw) or resolveAccesoriosWorldModelId(raw)) then
        return raw
    end
    return nil
end

local function inferTokenFromModel(model, modelToken)
    local token = sanitizeModelToken(modelToken)
    if token then return token end
    local map = Config and Config.ModelIdToAccesorioToken
    if type(map) == "table" then
        return map[tonumber(model)]
    end
    return nil
end

local function normalizeModelToken(modelToken, model)
    return inferTokenFromModel(model, modelToken)
end

local function normalizeScale(scale)
    local v = tonumber(scale) or 1
    if v < 0.01 then v = 0.01 end
    if v > 50 then v = 50 end
    return v
end

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

local function sqlTokenSql(modelToken, model)
    local token = normalizeModelToken(modelToken, model)
    if not token then
        return "NULL"
    end
    return "'" .. exports.sql:escape_string(token) .. "'"
end

local function destroyManagedElement(element)
    if not isElement(element) then
        return
    end
    local token = getElementData(element, "crp_objetos:modelToken")
    if token and token ~= "" then
        local accRes = getResourceFromName("crp_accesorios")
        if accRes and getResourceState(accRes) == "running"
            and exports.crp_accesorios and exports.crp_accesorios.destroyPlantWeedObject then
            local ok = pcall(function()
                exports.crp_accesorios:destroyPlantWeedObject(element)
            end)
            if ok and not isElement(element) then
                return
            end
        end
    end
    if isElement(element) then
        destroyElement(element)
    end
end

local function syncDestroyObjectOnClients(uid)
    if not uid or uid == "" then return end
    triggerClientEvent(root, "crp_objetos:syncDestroyByUid", resourceRoot, tostring(uid))
end

local function registerManagedObject(element, uid, sourceType, sourceIndex, modelToken)
    if not isElement(element) then return end
    uidByElement[element] = uid
    managedByUid[uid] = {
        element = element,
        sourceType = sourceType,
        sourceIndex = sourceIndex,
    }
    setElementData(element, "crp_objetos:editable", true, true)
    setElementData(element, "crp_objetos:uid", uid, true)
    if modelToken and modelToken ~= "" then
        setElementData(element, "crp_objetos:modelToken", modelToken, true)
    end
    local mid = tonumber(getElementModel(element))
    if mid == 1437 or mid == 1440 or mid == 3661 then
        setElementData(element, "crp_ladder", true, true)
    end
    triggerEvent("crp_objetos:objectSpawned", element, tostring(uid), tostring(modelToken or ""))
end

local function isAccesoriosModelsReady()
    local res = getResourceFromName("crp_accesorios")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    if exports.crp_accesorios and exports.crp_accesorios.arePlantWeedModelsReady then
        local ok, ready = pcall(function()
            return exports.crp_accesorios:arePlantWeedModelsReady()
        end)
        if ok and ready == true then
            return true
        end
    end
    local ok, modelId = pcall(function()
        return exports.crp_accesorios:getPlantWeedModelId("alfombra")
    end)
    return ok and tonumber(modelId) and tonumber(modelId) > 0
end

local spawnRetryTimer = nil

local function scheduleSpawnRetry()
    if isTimer(spawnRetryTimer) then
        return
    end
    spawnRetryTimer = setTimer(function()
        spawnRetryTimer = nil
        spawnAllSavedObjects()
    end, 2500, 1)
end

local function spawnManagedObject(data, sourceType, sourceIndex)
    local token = normalizeModelToken(data.modelToken, data.model)
    local obj = nil
    local resolvedModel = nil

    if token then
        if not isAccesoriosModelsReady() then
            return nil
        end
        -- Para modelos dinámicos (plantweed), crear desde crp_accesorios para evitar desincronía de modelId.
        local ok, created, reason = pcall(function()
            if exports and exports.crp_accesorios and exports.crp_accesorios.createPlantWeedObject then
                return exports.crp_accesorios:createPlantWeedObject(
                    token,
                    tonumber(data.x), tonumber(data.y), tonumber(data.z),
                    tonumber(data.rx), tonumber(data.ry), tonumber(data.rz),
                    0, 0
                )
            end
            return false
        end)
        if ok and isElement(created) then
            obj = created
            local mid = getElementModel(obj)
            if tonumber(mid) then
                resolvedModel = tonumber(mid)
            end
        else
            outputDebugString("[crp_objetos] No se pudo crear token '" .. tostring(token) .. "' desde crp_accesorios. reason=" .. tostring(reason), 1)
            -- Si es token explícito, no intentar fallback numérico para evitar Invalid model id.
            return nil
        end
    end

    if not isElement(obj) then
        resolvedModel = resolveModelForPlacement(data.model, token)
        if not resolvedModel then
            outputDebugString("[crp_objetos] Modelo no resoluble uid=" .. tostring(data.uid) .. " model=" .. tostring(data.model) .. " token=" .. tostring(data.modelToken), 2)
            return nil
        end
        if resolvedModel > 19999 and exports and exports.newmodels_red and exports.newmodels_red.createObject then
            obj = exports.newmodels_red:createObject(resolvedModel, data.x, data.y, data.z, data.rx, data.ry, data.rz)
        else
            obj = createObject(resolvedModel, data.x, data.y, data.z, data.rx, data.ry, data.rz)
        end
    end

    if not obj then
        outputDebugString("[crp_objetos] Error al crear objeto uid=" .. tostring(data.uid) .. " model=" .. tostring(resolvedModel or data.model), 1)
        return nil
    end
    if resolvedModel then
        data.model = resolvedModel
    end
    local uid
    if sourceType == "base" then
        uid = "base:" .. tostring(sourceIndex)
    else
        uid = tostring(data.uid or "")
        if uid == "" then
            outputDebugString("[crp_objetos] Objeto guardado sin UID, se omite registro local.", 1)
            destroyElement(obj)
            return nil
        end
    end
    data.uid = uid
    if token then
        data.modelToken = token
    end
    registerManagedObject(obj, uid, sourceType, sourceIndex, token)
    local sc = normalizeScale(data.scale)
    if sc ~= 1 then
        setObjectScale(obj, sc)
    end
    data.scale = sc
    return obj
end

local function reindexManagedObjects(sourceType, startIndex)
    for _, managed in pairs(managedByUid) do
        if managed.sourceType == sourceType and managed.sourceIndex >= startIndex then
            managed.sourceIndex = managed.sourceIndex - 1
        end
    end
end

local function findUidForElement(element)
    if not isElement(element) then return nil end
    local uid = uidByElement[element] or getElementData(element, "crp_objetos:uid", true)
    if uid then return tostring(uid) end
    for knownUid, managed in pairs(managedByUid) do
        if managed.element == element then
            return tostring(knownUid)
        end
    end
    return nil
end

--- Recupera registro de edición aunque managedByUid se haya desincronizado tras restart/stream.
local function resolveManagedForEdit(uid)
    uid = tostring(uid or "")
    if uid == "" then
        return nil, nil
    end

    local managed = managedByUid[uid]
    if managed and managed.sourceType and managed.sourceIndex then
        return managed, uid
    end

    for index, obj in ipairs(savedObjects) do
        if tostring(obj.uid) == uid then
            return { element = managed and managed.element or nil, sourceType = "saved", sourceIndex = index }, uid
        end
    end

    for index, _ in ipairs(objetos) do
        if uid == ("base:" .. tostring(index)) then
            return { element = managed and managed.element or nil, sourceType = "base", sourceIndex = index }, uid
        end
    end

    for _, element in ipairs(getElementsByType("object")) do
        if findUidForElement(element) == uid then
            managedByUid[uid] = managedByUid[uid] or { element = element }
            managedByUid[uid].element = element
            uidByElement[element] = uid
            for index, obj in ipairs(savedObjects) do
                if tostring(obj.uid) == uid then
                    managedByUid[uid].sourceType = "saved"
                    managedByUid[uid].sourceIndex = index
                    return managedByUid[uid], uid
                end
            end
            for index, _ in ipairs(objetos) do
                if uid == ("base:" .. tostring(index)) then
                    managedByUid[uid].sourceType = "base"
                    managedByUid[uid].sourceIndex = index
                    return managedByUid[uid], uid
                end
            end
        end
    end

    return nil, nil
end

local function readTargetObjectData(targetElement)
    local x, y, z = getElementPosition(targetElement)
    local rx, ry, rz = getElementRotation(targetElement)
    local model = getElementModel(targetElement)
    if exports and exports.newmodels_red and exports.newmodels_red.getElementModel then
        local ok, mid = pcall(function()
            return exports.newmodels_red:getElementModel(targetElement)
        end)
        if ok and tonumber(mid) then
            model = tonumber(mid)
        end
    end
    return {
        model = model,
        modelToken = getElementData(targetElement, "crp_objetos:modelToken", true),
        x = x, y = y, z = z,
        rx = rx, ry = ry, rz = rz,
        scale = normalizeScale(getObjectScale(targetElement)),
    }
end

local function removeManagedObjectByUid(uid)
    uid = tostring(uid or "")
    if uid == "" then return false, false end

    local managed = managedByUid[uid]
    if not managed then return false, false end

    local wasSaved = (managed.sourceType == "saved")

    if isElement(managed.element) then
        uidByElement[managed.element] = nil
        destroyManagedElement(managed.element)
    end

    if managed.sourceType == "saved" and savedObjects[managed.sourceIndex] then
        local removed = savedObjects[managed.sourceIndex]
        table.remove(savedObjects, managed.sourceIndex)
        reindexManagedObjects("saved", managed.sourceIndex + 1)
        if removed and removed.uid then
            deleteSavedObject(removed.uid)
        else
            saveSavedObjects()
        end
    elseif managed.sourceType == "base" and objetos[managed.sourceIndex] then
        table.remove(objetos, managed.sourceIndex)
        reindexManagedObjects("base", managed.sourceIndex + 1)
    end

    managedByUid[uid] = nil
    syncDestroyObjectOnClients(uid)
    return true, wasSaved
end

-- ============================================================
-- CARGAR / GUARDAR ARCHIVOS
-- ============================================================
local function ensureDatabase()
    if not sqlReady() then
        outputDebugString("[crp_objetos] Recurso sql no disponible. No se cargaran objetos guardados.", 1)
        return false
    end

    local ok = exports.sql:query_free(
        "CREATE TABLE IF NOT EXISTS " .. DB_TABLE ..
        " (uid INT NOT NULL AUTO_INCREMENT PRIMARY KEY, model INT, model_token VARCHAR(32) NULL, " ..
        "x DOUBLE, y DOUBLE, z DOUBLE, rx DOUBLE, ry DOUBLE, rz DOUBLE)"
    )
    if not ok then
        outputDebugString("[crp_objetos] No se pudo crear/validar tabla MySQL.", 1)
        return false
    end

    local columnInfo = exports.sql:query_assoc("SHOW COLUMNS FROM " .. DB_TABLE .. " LIKE 'uid'") or {}
    local mustMigrate = false
    if columnInfo[1] then
        local colType = string.lower(tostring(columnInfo[1].Type or ""))
        local extra = string.lower(tostring(columnInfo[1].Extra or ""))
        mustMigrate = (not string.find(colType, "int", 1, true)) or (not string.find(extra, "auto_increment", 1, true))
    end

    if mustMigrate then
        outputDebugString("[crp_objetos] Migrando schema UID a AUTO_INCREMENT...", 3)
        exports.sql:query_free("DROP TABLE IF EXISTS " .. DB_TABLE .. "_new")
        exports.sql:query_free(
            "CREATE TABLE " .. DB_TABLE .. "_new (uid INT NOT NULL AUTO_INCREMENT PRIMARY KEY, model INT, model_token VARCHAR(32) NULL, " ..
            "x DOUBLE, y DOUBLE, z DOUBLE, rx DOUBLE, ry DOUBLE, rz DOUBLE)"
        )
        exports.sql:query_free(
            "INSERT INTO " .. DB_TABLE .. "_new (uid, model, model_token, x, y, z, rx, ry, rz) " ..
            "SELECT CASE WHEN uid REGEXP '^[0-9]+$' THEN CAST(uid AS UNSIGNED) ELSE NULL END, model, NULL, x, y, z, rx, ry, rz FROM " .. DB_TABLE
        )
        exports.sql:query_free("DROP TABLE " .. DB_TABLE)
        exports.sql:query_free("RENAME TABLE " .. DB_TABLE .. "_new TO " .. DB_TABLE)
    end

    local tokenColumn = exports.sql:query_assoc("SHOW COLUMNS FROM " .. DB_TABLE .. " LIKE 'model_token'") or {}
    if not tokenColumn[1] then
        exports.sql:query_free("ALTER TABLE " .. DB_TABLE .. " ADD COLUMN model_token VARCHAR(32) NULL")
    end

    local scaleColumn = exports.sql:query_assoc("SHOW COLUMNS FROM " .. DB_TABLE .. " LIKE 'scale'") or {}
    if not scaleColumn[1] then
        exports.sql:query_free("ALTER TABLE " .. DB_TABLE .. " ADD COLUMN scale DOUBLE NOT NULL DEFAULT 1")
    end

    return true
end

local function persistSavedObject(obj)
    if not sqlReady() then return end
    exports.sql:query_free(
        "UPDATE " .. DB_TABLE .. " SET model=" .. (tonumber(obj.model) or 0) ..
        ", model_token=" .. sqlTokenSql(obj.modelToken, obj.model) ..
        ", x=" .. (tonumber(obj.x) or 0) ..
        ", y=" .. (tonumber(obj.y) or 0) ..
        ", z=" .. (tonumber(obj.z) or 0) ..
        ", rx=" .. (tonumber(obj.rx) or 0) ..
        ", ry=" .. (tonumber(obj.ry) or 0) ..
        ", rz=" .. (tonumber(obj.rz) or 0) ..
        ", scale=" .. normalizeScale(obj.scale) ..
        " WHERE uid=" .. (tonumber(obj.uid) or 0)
    )
end

local function insertSavedObject(model, x, y, z, rx, ry, rz, modelToken, scale)
    if not sqlReady() then return nil end
    local newId = exports.sql:query_insertid(
        "INSERT INTO " .. DB_TABLE .. " (model, model_token, x, y, z, rx, ry, rz, scale) VALUES (" ..
        (tonumber(model) or 0) .. ", " .. sqlTokenSql(modelToken, model) .. ", " ..
        (tonumber(x) or 0) .. ", " .. (tonumber(y) or 0) .. ", " .. (tonumber(z) or 0) .. ", " ..
        (tonumber(rx) or 0) .. ", " .. (tonumber(ry) or 0) .. ", " .. (tonumber(rz) or 0) .. ", " ..
        normalizeScale(scale) .. ")"
    )
    if not newId then return nil end
    return tostring(newId)
end

deleteSavedObject = function(uid)
    if not sqlReady() then return end
    exports.sql:query_free("DELETE FROM " .. DB_TABLE .. " WHERE uid=" .. (tonumber(uid) or 0))
end

local function loadSavedObjectsFromDB()
    local list = {}
    if not sqlReady() then
        return list
    end

    local rows = exports.sql:query_assoc("SELECT uid, model, model_token, x, y, z, rx, ry, rz, scale FROM " .. DB_TABLE) or {}
    for _, row in ipairs(rows) do
        list[#list + 1] = {
            uid = tostring(row.uid),
            model = tonumber(row.model) or 0,
            modelToken = inferTokenFromModel(row.model, row.model_token),
            x = tonumber(row.x) or 0,
            y = tonumber(row.y) or 0,
            z = tonumber(row.z) or 0,
            rx = tonumber(row.rx) or 0,
            ry = tonumber(row.ry) or 0,
            rz = tonumber(row.rz) or 0,
            scale = normalizeScale(row.scale),
        }
    end
    return list
end

local function loadSavedObjects()
    if not sqlReady() then
        savedObjects = {}
        return
    end
    savedObjects = loadSavedObjectsFromDB()
end

saveSavedObjects = function()
    if not sqlReady() then return end
    for _, obj in ipairs(savedObjects) do
        persistSavedObject(obj)
    end
end

-- Compatibilidad con versiones viejas que invocaban el nombre mal escrito.
saveSavedObjets = saveSavedObjects

-- ============================================================
-- SPAWN OBJETOS AL INICIAR
-- ============================================================
function spawnAllSavedObjects()
    if not isAccesoriosModelsReady() then
        scheduleSpawnRetry()
        return 0
    end

    local spawnedCount = 0
    local pendingCount = 0

    for index, obj in ipairs(savedObjects) do
        local uid = tostring(obj.uid or "")
        local managed = uid ~= "" and managedByUid[uid]
        if managed and isElement(managed.element) then
            spawnedCount = spawnedCount + 1
        else
            local element = spawnManagedObject(obj, "saved", index)
            if element then
                spawnedCount = spawnedCount + 1
            else
                pendingCount = pendingCount + 1
                outputDebugString(
                    "[crp_objetos] Spawn pendiente uid=" .. uid ..
                    " model=" .. tostring(obj.model) ..
                    " token=" .. tostring(obj.modelToken),
                    2
                )
            end
        end
    end

    if pendingCount > 0 then
        scheduleSpawnRetry()
    else
        triggerEvent("crp_objetos:savedObjectsSpawned", resourceRoot, spawnedCount)
    end

    return spawnedCount
end

local function beginSavedObjectsSpawn()
    loadSavedObjects()
    outputDebugString("[crp_objetos] Cargados " .. #savedObjects .. " registros desde SQL.", 3)
    spawnAllSavedObjects()
end

addEvent("crp_objetos:objectSpawned")
addEvent("crp_objetos:savedObjectsSpawned")
addEvent("crp_accesorios:modelsReady", false)

addEventHandler("crp_accesorios:modelsReady", root, function()
    spawnAllSavedObjects()
end)

addEventHandler("onResourceStart", getResourceRootElement(getThisResource()), function()
    ensureDatabase()

    for index, obj in ipairs(objetos) do
        local object = spawnManagedObject(obj, "base", index)
        if object then
            outputDebugString("Objeto creado: " .. obj.model)
        else
            outputDebugString("Error al crear objeto: " .. obj.model)
        end
    end

    setTimer(beginSavedObjectsSpawn, 800, 1)
end)

-- ============================================================
-- COMANDO /OBJETOS  (solo admins)
-- ============================================================
addCommandHandler("objetos", function(player)
    if not canUseEditor(player) then
        Notify.error(player, "No tienes permiso para usar este comando.")
        return
    end
    triggerClientEvent(player, "openObjectEditor", player)
end)

addCommandHandler("editarobj", function(player)
    if not canUseEditor(player) then
        Notify.error(player, "No tienes permiso para usar este comando.")
        return
    end
    triggerClientEvent(player, "toggleObjectPickMode", player)
end)

addCommandHandler("targetobj", function(player)
    if not canUseEditor(player) then
        Notify.error(player, "No tienes permiso para usar este comando.")
        return
    end
    triggerClientEvent(player, "toggleObjectPickMode", player)
end)

-- ============================================================
-- GUARDAR OBJETO (evento desde cliente)
-- ============================================================
addEvent("saveObjectPosition", true)
addEventHandler("saveObjectPosition", root, function(model, x, y, z, rx, ry, rz, editUid, modelToken, scale)
    local player = client
    if not canUseEditor(player) then
        return
    end

    local normalizedToken = normalizeModelToken(modelToken, model)
    local numericModel = resolveModelForPlacement(model, normalizedToken)
    local nx, ny, nz = tonumber(x), tonumber(y), tonumber(z)
    local nrx, nry, nrz = tonumber(rx), tonumber(ry), tonumber(rz)
    if normalizedToken and not numericModel then
        -- Permitimos continuar por token; el spawn usará export directo.
        numericModel = tonumber(model) or 1337
    end

    if not numericModel or not nx or not ny or not nz or not nrx or not nry or not nrz then
        Notify.error(player, "Modelo inválido o no disponible en servidor.")
        return
    end

    local nscale = normalizeScale(scale)

    if editUid and editUid ~= "" then
        local managed, resolvedUid = resolveManagedForEdit(editUid)
        if managed and managed.sourceType and managed.sourceIndex then
            local oldElement = managed.element

            syncDestroyObjectOnClients(resolvedUid)

            if isElement(oldElement) then
                uidByElement[oldElement] = nil
                destroyManagedElement(oldElement)
            end

            local targetTable = (managed.sourceType == "saved") and savedObjects or objetos
            local sourceData = targetTable[managed.sourceIndex]
            if sourceData then
                sourceData.model = numericModel
                sourceData.modelToken = normalizedToken
                sourceData.x = nx
                sourceData.y = ny
                sourceData.z = nz
                sourceData.rx = nrx
                sourceData.ry = nry
                sourceData.rz = nrz
                sourceData.scale = nscale
                sourceData.uid = resolvedUid

                local newElement = spawnManagedObject(sourceData, managed.sourceType, managed.sourceIndex)
                managedByUid[resolvedUid] = {
                    element = newElement,
                    sourceType = managed.sourceType,
                    sourceIndex = managed.sourceIndex,
                }

                if managed.sourceType == "saved" then
                    persistSavedObject(sourceData)
                end

                Notify.success(player, "Objeto #" .. numericModel .. " editado correctamente.")
            else
                Notify.error(player, "No se encontró el registro del objeto a editar.")
            end
            return
        end
    end

    local newUid = insertSavedObject(numericModel, nx, ny, nz, nrx, nry, nrz, normalizedToken, nscale)
    if not newUid then
        Notify.error(player, "Error al guardar objeto en la base de datos.")
        return
    end

    local newObj = {
        uid = newUid,
        modelToken = normalizedToken,
        model = numericModel, x = nx, y = ny, z = nz,
        rx = nrx, ry = nry, rz = nrz,
        scale = nscale,
    }
    table.insert(savedObjects, newObj)
    local savedIndex = #savedObjects

    local obj = spawnManagedObject(newObj, "saved", savedIndex)
    if obj then
        Notify.success(player, "Objeto #" .. numericModel .. " guardado en X:" .. math.floor(nx) .. " Y:" .. math.floor(ny) .. " Z:" .. math.floor(nz))
        outputDebugString("Objeto guardado: model=" .. numericModel .. " x=" .. nx .. " y=" .. ny .. " z=" .. nz)
    end
end)

addEvent("requestObjectEdit", true)
addEventHandler("requestObjectEdit", root, function(targetElement)
    local player = client
    if not canUseEditor(player) then return end
    if not isElement(targetElement) or getElementType(targetElement) ~= "object" then return end
    if not getElementData(targetElement, "crp_objetos:editable") then return end

    local uid = findUidForElement(targetElement)
    if not uid then return end

    local data = readTargetObjectData(targetElement)
    triggerClientEvent(player, "startObjectEdit", player, uid, data.model, data.x, data.y, data.z, data.rx, data.ry, data.rz, data.modelToken, data.scale)
end)

addEvent("crp_objetos:targetEdit", true)
addEventHandler("crp_objetos:targetEdit", root, function(targetElement)
    local player = client
    if not canUseEditor(player) then return end
    if not isElement(targetElement) or getElementType(targetElement) ~= "object" then return end
    if not getElementData(targetElement, "crp_objetos:editable", true) then return end

    local uid = findUidForElement(targetElement)
    if not uid then
        Notify.error(player, "Este objeto no tiene UID registrado. Usa eliminar y vuelve a colocarlo.")
        return
    end

    local data = readTargetObjectData(targetElement)
    triggerClientEvent(player, "startObjectEdit", player, uid, data.model, data.x, data.y, data.z, data.rx, data.ry, data.rz, data.modelToken, data.scale)
end)

addEvent("crp_objetos:targetSetScale", true)
addEventHandler("crp_objetos:targetSetScale", root, function(targetElement, multiplier)
    local player = client
    if not canUseEditor(player) then return end
    if not isElement(targetElement) or getElementType(targetElement) ~= "object" then return end
    if not getElementData(targetElement, "crp_objetos:editable", true) then return end

    local uid = findUidForElement(targetElement)
    if not uid then
        Notify.error(player, "Este objeto no tiene UID registrado.")
        return
    end

    local mult = tonumber(multiplier) or 1
    if mult <= 0 then return end

    local newScale = normalizeScale((getObjectScale(targetElement) or 1) * mult)
    setObjectScale(targetElement, newScale)

    local managed = managedByUid[uid]
    if managed and managed.sourceType and managed.sourceIndex then
        local targetTable = (managed.sourceType == "saved") and savedObjects or objetos
        local sourceData = targetTable[managed.sourceIndex]
        if sourceData then
            sourceData.scale = newScale
            if managed.sourceType == "saved" then
                persistSavedObject(sourceData)
            end
        end
    end

    Notify.success(player, "Escala del objeto: " .. string.format("%.2f", newScale))
end)

addEvent("crp_objetos:targetDuplicate", true)
addEventHandler("crp_objetos:targetDuplicate", root, function(targetElement)
    local player = client
    if not canUseEditor(player) then return end
    if not isElement(targetElement) or getElementType(targetElement) ~= "object" then return end
    if not getElementData(targetElement, "crp_objetos:editable") then return end

    local data = readTargetObjectData(targetElement)
    data.offsetX, data.offsetY, data.offsetZ = 0.6, 0.0, 0.0
    triggerClientEvent(player, "crp_objetos:startObjectDuplicate", player, data)
end)

addEvent("crp_objetos:targetCopy", true)
addEventHandler("crp_objetos:targetCopy", root, function(targetElement)
    local player = client
    if not canUseEditor(player) then return end
    if not isElement(targetElement) or getElementType(targetElement) ~= "object" then return end
    if not getElementData(targetElement, "crp_objetos:editable") then return end

    local data = readTargetObjectData(targetElement)
    triggerClientEvent(player, "crp_objetos:copyToClipboard", player, data, "Objeto copiado al portapapeles.")
end)

addEvent("crp_objetos:targetDelete", true)
addEventHandler("crp_objetos:targetDelete", root, function(targetElement)
    local player = client
    if not canUseEditor(player) then return end
    if not isElement(targetElement) or getElementType(targetElement) ~= "object" then return end
    if not getElementData(targetElement, "crp_objetos:editable") then return end

    local uid = findUidForElement(targetElement)
    if not uid then
        Notify.error(player, "No se encontró el registro de este objeto.")
        return
    end

    local removed, wasSaved = removeManagedObjectByUid(uid)
    if not removed then
        -- Respaldo: destruir el elemento apuntado y limpiar BD por UID
        destroyManagedElement(targetElement)
        deleteSavedObject(uid)
        for i = #savedObjects, 1, -1 do
            if tostring(savedObjects[i].uid) == uid then
                table.remove(savedObjects, i)
                reindexManagedObjects("saved", i)
                break
            end
        end
        managedByUid[uid] = nil
        syncDestroyObjectOnClients(uid)
        removed = true
        wasSaved = true
    end

    if wasSaved then
        Notify.success(player, "Objeto eliminado y removido del guardado.")
    else
        Notify.warning(player, "Objeto base eliminado para esta sesión.")
    end
end)

-- ============================================================
-- COMANDO /SETOBJ  - alias para guardar desde cliente
-- ============================================================
addCommandHandler("setobj", function(player)
    if not canUseEditor(player) then
        Notify.error(player, "No tienes permiso.")
        return
    end
    triggerClientEvent(player, "forceSetObj", player)
end)
