local playerHair = {}
--- Snapshot del último cabello no-default del jugador, capturado por
--- `/remover` (o el export `hideHair`) para que `/poner` (o `showHair`) lo
--- pueda restaurar sin depender de la DB. Pensado para flujos temporales
--- como ponerse/quitarse un uniforme.
local playerHairLastSnapshot = {}
local dataKey = "barber:hairData"
local alphaKey = "barber:hairAlpha"
local storageFile = "hair_data.json"
--- Tabla legacy (player_key VARCHAR): invitados, cuentas sin personaje, datos antiguos.
local tableName = "crp_barber_open_hair"
--- Pelo ligado a characters.characterID (mismo criterio que crp_custom / crp_clotheshop).
local characterHairTable = "crp_barber_character_hair"
local customBarberPrice = 150

local MESH_RES = "crp_mesh_character"

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql and exports.sql.query_free and exports.sql.query_assoc_single
end

local function getBarberCharacterId(player)
    if not isElement(player) then
        return nil
    end
    local res = getResourceFromName("players")
    if not res or getResourceState(res) ~= "running" or not exports.players then
        return nil
    end
    if exports.players.isLoggedIn and not exports.players:isLoggedIn(player) then
        return nil
    end
    if not exports.players.getCharacterID then
        return nil
    end
    local cid = tonumber(exports.players:getCharacterID(player))
    if cid and cid > 0 then
        return cid
    end
    return nil
end

--- characterID desde `players` o, en su defecto, el ID de personaje en ElementData (mismo criterio que Config.Account).
local function resolveBarberCharacterId(player)
    local cid = getBarberCharacterId(player)
    if cid then
        return cid
    end
    if Config.Account.Type == "ElementData" then
        local id = tonumber(getElementData(player, Config.Account.ElementID or "ID"))
        if id and id > 0 then
            return id
        end
    end
    return nil
end

--- Igual que crp_clotheshop: descuenta primero `characters.money` y luego `characters.banco`; sincroniza HUD.
local function tryChargeBarber(player, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then
        return true
    end
    if not sqlReady() then
        return false
    end
    if not exports.players or not exports.players.getCharacterID or not exports.players.isLoggedIn then
        return false
    end
    if not exports.players:isLoggedIn(player) then
        return false
    end
    local cid = tonumber(exports.players:getCharacterID(player))
    if not cid or cid <= 0 then
        return false
    end
    local row = exports.sql:query_assoc_single(
        "SELECT money, banco FROM characters WHERE characterID = " .. cid .. " LIMIT 1"
    )
    if not row then
        return false
    end
    local money = tonumber(row.money) or 0
    local banco = tonumber(row.banco) or 0
    if money + banco < amount then
        return false
    end
    local newMoney = money
    local newBanco = banco
    if money >= amount then
        newMoney = money - amount
    else
        newMoney = 0
        newBanco = banco - (amount - money)
    end
    if not exports.sql:query_free(
        "UPDATE characters SET money = " .. newMoney .. ", banco = " .. newBanco .. " WHERE characterID = " .. cid
    ) then
        return false
    end
    if exports.players.setMoney then
        exports.players:setMoney(player, newMoney)
    else
        setPlayerMoney(player, newMoney)
    end
    setElementData(player, "AlveSCR:Bank", newBanco, true)
    setElementData(player, "banco", newBanco, true)
    local hud = getResourceFromName("crp_hud_pro")
    if hud and getResourceState(hud) == "running" then
        triggerClientEvent(player, "hudPro:refreshWallet", player)
    end
    return true
end

local function meshResource()
    local res = getResourceFromName(MESH_RES)
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    return exports[MESH_RES]
end

local function playerUsesMesh(player)
    local exp = meshResource()
    if not exp or not exp.shouldUseMeshForPlayer then
        return false
    end
    local ok, val = pcall(function() return exp:shouldUseMeshForPlayer(player) end)
    return ok and val == true
end

local function getCurrentCustomBarber(player)
    if not playerUsesMesh(player) then
        return { mesh = false }
    end

    local exp = meshResource()
    if not exp or not exp.getMeshAppearance then
        return { mesh = false }
    end

    local ok, app = pcall(function() return exp:getMeshAppearance(player) end)
    if not ok or type(app) ~= "table" then
        local gender = MeshBarber.getGenderByModel(getElementModel(player))
        return MeshBarber.defaultData(gender)
    end

    return MeshBarber.snapshotFromAppearance(app, MeshBarber.getGenderByModel(getElementModel(player)))
end

local function applyCustomBarber(player, data)
    if type(data) ~= "table" or data.mesh ~= true or not playerUsesMesh(player) then
        return
    end

    local exp = meshResource()
    if not exp or not exp.getMeshAppearance or not exp.setMeshAppearance then
        return
    end

    local ok, appearance = pcall(function() return exp:getMeshAppearance(player) end)
    if not ok or type(appearance) ~= "table" then
        return
    end

    MeshBarber.applyToAppearance(appearance, data)
    pcall(function() exp:setMeshAppearance(player, appearance, false) end)
end

local function rowToHairData(row)
    if type(row) ~= "table" then
        return nil
    end
    if row.hair_index == nil then
        return nil
    end
    return {
        index = tonumber(row.hair_index) or 1,
        color = {
            math.max(0, math.min(255, tonumber(row.color_r) or 255)),
            math.max(0, math.min(255, tonumber(row.color_g) or 255)),
            math.max(0, math.min(255, tonumber(row.color_b) or 255))
        }
    }
end

local function setupDatabase()
    if not sqlReady() then
        outputDebugString("[crp_barber_open] Recurso sql no disponible; reintentará al iniciar sql.", 2)
        return false
    end

    local ok1 = exports.sql:query_free([[
CREATE TABLE IF NOT EXISTS `crp_barber_character_hair` (
  `character_id` INT UNSIGNED NOT NULL PRIMARY KEY,
  `hair_index` INT NOT NULL DEFAULT 1,
  `color_r` INT NOT NULL DEFAULT 255,
  `color_g` INT NOT NULL DEFAULT 255,
  `color_b` INT NOT NULL DEFAULT 255,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
]])

    local ok2 = exports.sql:query_free(([[CREATE TABLE IF NOT EXISTS `%s` (
  `player_key` VARCHAR(128) NOT NULL PRIMARY KEY,
  `hair_index` INT NOT NULL DEFAULT 1,
  `color_r` INT NOT NULL DEFAULT 255,
  `color_g` INT NOT NULL DEFAULT 255,
  `color_b` INT NOT NULL DEFAULT 255,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]]):format(tableName))

    if not ok1 or not ok2 then
        outputDebugString("[crp_barber_open] No se pudieron crear/verificar tablas de pelo en MySQL.", 1)
        return false
    end
    return true
end

local function getPlayerAccountKey(player)
    if Config.Account.Type == "ElementData" then
        local id = getElementData(player, Config.Account.ElementID)
        return id and ("id:" .. tostring(id)) or nil
    end

    if Config.Account.Type == "Function" and type(Config.Account.AccountFunction) == "function" then
        local custom = Config.Account.AccountFunction(player)
        return custom and tostring(custom) or nil
    end

    local account = getPlayerAccount(player)
    if not account or isGuestAccount(account) then
        return nil
    end
    return "acc:" .. getAccountName(account)
end

local function getHairStorageKey(player)
    if not isElement(player) then
        return nil
    end
    if Config.Account.Type == "ElementData" then
        local id = getElementData(player, Config.Account.ElementID or "ID")
        if id ~= nil and id ~= false then
            return "id:" .. tostring(id)
        end
    end
    return getPlayerAccountKey(player)
end

local function getCustomSlotsByPlayer(player)
    return MeshBarber.getSchema(Barber.getGenderByPlayer(player))
end

local function loadHairByCharacterId(characterId)
    if not sqlReady() or not characterId then
        return nil
    end
    local row = exports.sql:query_assoc_single(
        "SELECT hair_index, color_r, color_g, color_b FROM `" .. characterHairTable .. "` WHERE character_id = %s LIMIT 1",
        tostring(characterId)
    )
    return rowToHairData(row)
end

--- Export para que recursos externos (p. ej. el selector de personajes)
--- puedan leer el cabello guardado de un personaje sin requerir un
--- `player` element. Devuelve nil si no hay datos o si SQL no está listo.
function getHairForCharacterID(characterID)
    local cid = tonumber(characterID)
    if not cid or cid <= 0 then return nil end
    return loadHairByCharacterId(cid)
end

local function saveHairByCharacterId(characterId, hairData)
    if not sqlReady() or not characterId or type(hairData) ~= "table" then
        return false
    end

    local index = tonumber(hairData.index) or 1
    local color = hairData.color or {255, 255, 255}
    local r = math.max(0, math.min(255, tonumber(color[1]) or 255))
    local g = math.max(0, math.min(255, tonumber(color[2]) or 255))
    local b = math.max(0, math.min(255, tonumber(color[3]) or 255))

    return exports.sql:query_free(
        "INSERT INTO `" .. characterHairTable .. "` (character_id, hair_index, color_r, color_g, color_b) VALUES (%s, %s, %s, %s, %s) ON DUPLICATE KEY UPDATE hair_index = VALUES(hair_index), color_r = VALUES(color_r), color_g = VALUES(color_g), color_b = VALUES(color_b)",
        tostring(characterId),
        tostring(index),
        tostring(r),
        tostring(g),
        tostring(b)
    )
end

local function loadHairByLegacyKey(key)
    if not sqlReady() or not key or type(key) ~= "string" then
        return nil
    end

    local row = exports.sql:query_assoc_single(
        "SELECT hair_index, color_r, color_g, color_b FROM `" .. tableName .. "` WHERE player_key = '%s' LIMIT 1",
        key
    )
    return rowToHairData(row)
end

local function saveHairByLegacyKey(key, hairData)
    if not sqlReady() or not key or type(hairData) ~= "table" then
        return false
    end

    local index = tonumber(hairData.index) or 1
    local color = hairData.color or {255, 255, 255}
    local r = math.max(0, math.min(255, tonumber(color[1]) or 255))
    local g = math.max(0, math.min(255, tonumber(color[2]) or 255))
    local b = math.max(0, math.min(255, tonumber(color[3]) or 255))

    return exports.sql:query_free(
        "INSERT INTO `" .. tableName .. "` (player_key, hair_index, color_r, color_g, color_b) VALUES ('%s', %s, %s, %s, %s) ON DUPLICATE KEY UPDATE hair_index = VALUES(hair_index), color_r = VALUES(color_r), color_g = VALUES(color_g), color_b = VALUES(color_b)",
        key,
        tostring(index),
        tostring(r),
        tostring(g),
        tostring(b)
    )
end

local function migrateJsonToDatabase()
    if not sqlReady() then
        return
    end
    if not fileExists(storageFile) then
        return
    end

    local file = fileOpen(storageFile, true)
    if not file then
        return
    end

    local size = fileGetSize(file)
    local content = size > 0 and fileRead(file, size) or ""
    fileClose(file)

    local decoded = fromJSON(content or "")
    if type(decoded) ~= "table" then
        return
    end

    local migrated = 0
    for key, hairData in pairs(decoded) do
        if type(key) == "string" and type(hairData) == "table" then
            local idNum = key:match("^id:(%d+)$")
            if idNum then
                local cid = tonumber(idNum)
                if cid and not loadHairByCharacterId(cid) then
                    if saveHairByCharacterId(cid, hairData) then
                        migrated = migrated + 1
                    end
                end
            else
                if not loadHairByLegacyKey(key) and saveHairByLegacyKey(key, hairData) then
                    migrated = migrated + 1
                end
            end
        end
    end

    if migrated > 0 then
        outputDebugString(("[crp_barber_open] Migrados %d registros de hair_data.json para MySQL."):format(migrated), 3)
    end
end

local function saveHairForPlayer(player)
    local data = playerHair[player] or {index = 1, color = {255, 255, 255}}
    local cid = resolveBarberCharacterId(player)
    if cid then
        local ok = saveHairByCharacterId(cid, data)
        if not ok then
            outputDebugString(
                ("[crp_barber_open] saveHairByCharacterId falló (character_id=%s). Revisa MySQL y permisos."):format(tostring(cid)),
                1
            )
        end
        return ok
    end
    local key = getHairStorageKey(player)
    if key then
        return saveHairByLegacyKey(key, data)
    end
    return false
end

local function loadHairForPlayer(player)
    local cid = resolveBarberCharacterId(player)
    if cid then
        local data = loadHairByCharacterId(cid)
        if data then
            return data
        end
        --- Migración one-shot: filas viejas guardadas como id:<characterID> en crp_barber_open_hair
        local legacyId = loadHairByLegacyKey("id:" .. tostring(cid))
        if legacyId then
            saveHairByCharacterId(cid, legacyId)
            exports.sql:query_free(
                "DELETE FROM `" .. tableName .. "` WHERE player_key = '%s' LIMIT 1",
                "id:" .. tostring(cid)
            )
            return legacyId
        end
    end

    local primary = getHairStorageKey(player)
    if primary then
        local data = loadHairByLegacyKey(primary)
        if data then
            return data
        end
    end

    if Config.Account.Type == "ElementData" then
        local id = getElementData(player, Config.Account.ElementID or "ID")
        if id ~= nil and id ~= false then
            return nil
        end
        local account = getPlayerAccount(player)
        if account and not isGuestAccount(account) then
            return loadHairByLegacyKey("acc:" .. getAccountName(account))
        end
    end
    return nil
end

local function pushHair(player, hairData)
    playerHair[player] = hairData
    setElementData(player, dataKey, hairData, true)
end

local function triggerApplyHairClient(player, hairData)
    if not isElement(player) or type(hairData) ~= "table" then
        return
    end
    triggerClientEvent(player, "crp_barber_open:clientApplyHair", player, hairData)
end

--- Evita "event is not added clientside" si el servidor dispara antes de que el cliente ejecute los scripts del recurso.
local function triggerApplyHairClientDeferred(player, hairData, delayMs)
    delayMs = tonumber(delayMs) or 200
    setTimer(function(pl, data)
        if isElement(pl) and type(data) == "table" then
            triggerApplyHairClient(pl, data)
        end
    end, delayMs, 1, player, hairData)
end

function getPlayerHair(player)
    return playerHair[player]
end

--- Al elegir un cabello real, los gorros/gorras/cascos/balaclava no deben
--- quedar encima. Los quitamos sin efectos secundarios para que no se
--- restaure otro sombrero sobre el cabello nuevo.
local function clearHatsForHair(player)
    if not isElement(player) then
        return
    end

    local accRes = getResourceFromName("crp_accesorios")
    if accRes and getResourceState(accRes) == "running" then
        pcall(function() exports.crp_accesorios:setPlayerSyncedAccessory(player, "quitar", "head", { skipExclusion = true }) end)
        pcall(function() exports.crp_accesorios:setPlayerSyncedAccessory(player, "quitar", "casco", { skipExclusion = true }) end)
    end

    local itemsRes = getResourceFromName("items")
    if itemsRes and getResourceState(itemsRes) == "running" and getElementData(player, "Cascos") then
        pcall(function() exports.items:quitarCasco(player) end)
    end

    local meshRes2 = getResourceFromName(MESH_RES)
    if meshRes2 and getResourceState(meshRes2) == "running" then
        if getElementData(player, "mascara") == true and exports[MESH_RES].setMeshBalaclava then
            pcall(function() exports[MESH_RES]:setMeshBalaclava(player, false) end)
        end
        -- Descartar el sombrero mesh guardado para que no reaparezca sobre el cabello
        if exports[MESH_RES].clearMeshHatBackup then
            pcall(function() exports[MESH_RES]:clearMeshHatBackup(player) end)
        end
    end
end

function setPlayerHair(player, hairData)
    if not isElement(player) then
        return false
    end
    if type(hairData) ~= "table" then
        return false
    end
    --- Si el jugador eligió un cabello (no-default) desde el barber u otro
    --- flujo legítimo, el snapshot anterior queda obsoleto.
    local newIdx = tonumber(hairData.index) or 1
    if newIdx > 1 then
        playerHairLastSnapshot[player] = nil
        clearHatsForHair(player)
    end
    pushHair(player, hairData)
    triggerApplyHairClient(player, hairData)
    saveHairForPlayer(player)
    return true
end

function setHairDatabase(player, hairData)
    return setPlayerHair(player, hairData)
end

function getPlayerHairAlpha(player)
    if not isElement(player) then
        return 255
    end
    return getElementData(player, alphaKey) or 255
end

function setPlayerHairAlpha(player, alpha)
    if not isElement(player) then
        return false
    end
    alpha = tonumber(alpha) or 255
    alpha = math.max(0, math.min(255, alpha))
    return setElementData(player, alphaKey, alpha, true)
end

addEvent("crp_barber_open:setHair", true)
addEventHandler("crp_barber_open:setHair", root, function(hairData)
    if client ~= source then
        return
    end
    setPlayerHair(source, hairData)
end)

-- =====================================================================
-- Sesión de barbería: al abrir se ocultan gorra/casco/balaclava para poder
-- previsualizar el cabello; al cancelar se restauran, al comprar se confirman.
-- =====================================================================
local barberHeadStash = {}

local function accResource()
    local r = getResourceFromName("crp_accesorios")
    if r and getResourceState(r) == "running" then
        return exports.crp_accesorios
    end
    return nil
end

local function stashHeadForBarber(player)
    if not isElement(player) or barberHeadStash[player] then
        return
    end
    local stash = {
        head = getElementData(player, "accesorio:slot:head", true) or false,
        casco = getElementData(player, "accesorio:slot:casco", true) or false,
        mascara = getElementData(player, "mascara") == true,
        meshHat = false,
    }
    barberHeadStash[player] = stash

    local acc = accResource()
    if acc then
        if stash.head then
            pcall(function() acc:setPlayerSyncedAccessory(player, "quitar", "head", { skipExclusion = true }) end)
        end
        if stash.casco then
            pcall(function() acc:setPlayerSyncedAccessory(player, "quitar", "casco", { skipExclusion = true }) end)
        end
    end
    local mesh = meshResource()
    if mesh then
        if stash.mascara and mesh.setMeshBalaclava then
            pcall(function() mesh:setMeshBalaclava(player, false) end)
        end
        -- Ocultar el sombrero/palha mesh comprado en la tienda de ropa para
        -- que no tape el cabello durante la preview de la barbería.
        if mesh.stashMeshHat then
            local ok, hidden = pcall(function() return mesh:stashMeshHat(player, true) end)
            stash.meshHat = ok and hidden == true
        end
    end
end

local function restoreHeadForBarber(player)
    local stash = barberHeadStash[player]
    barberHeadStash[player] = nil
    if not stash then
        return
    end
    local acc = accResource()
    if acc then
        if stash.head then
            pcall(function() acc:setPlayerSyncedAccessory(player, tostring(stash.head), "head", { skipExclusion = true }) end)
        end
        if stash.casco then
            pcall(function() acc:setPlayerSyncedAccessory(player, tostring(stash.casco), "casco", { skipExclusion = true }) end)
        end
    end
    local mesh = meshResource()
    if mesh then
        if stash.mascara and mesh.setMeshBalaclava then
            pcall(function() mesh:setMeshBalaclava(player, true) end)
        end
        if stash.meshHat and mesh.restoreMeshHat then
            pcall(function() mesh:restoreMeshHat(player) end)
        end
    end
end

local function commitHeadForBarber(player)
    local stash = barberHeadStash[player]
    if not stash then
        return
    end
    barberHeadStash[player] = nil
    -- La gorra/casco ya fue removida; persistir la remoción en la BD de accesorios
    local acc = accResource()
    if acc and acc.persistPlayerAccessories then
        pcall(function() acc:persistPlayerAccessories(player) end)
    end
    -- Sombrero mesh: si el jugador eligió un cabello real, clearHatsForHair ya
    -- descartó el backup y restoreMeshHat no hará nada (queda quitado). Si
    -- confirmó sin cambiar el cabello, devolvemos el sombrero que llevaba.
    if stash.meshHat then
        local mesh = meshResource()
        if mesh and mesh.restoreMeshHat then
            pcall(function() mesh:restoreMeshHat(player) end)
        end
    end
end

addEvent("crp_barber_open:sessionStart", true)
addEventHandler("crp_barber_open:sessionStart", root, function()
    if client ~= source then
        return
    end
    stashHeadForBarber(source)
end)

addEvent("crp_barber_open:sessionEnd", true)
addEventHandler("crp_barber_open:sessionEnd", root, function(committed)
    if client ~= source then
        return
    end
    if committed == true then
        commitHeadForBarber(source)
    else
        restoreHeadForBarber(source)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    barberHeadStash[source] = nil
end)

addEvent("crp_barber_open:requestCustomBarber", true)
addEventHandler("crp_barber_open:requestCustomBarber", root, function()
    if client ~= source then
        return
    end
    triggerClientEvent(source, "crp_barber_open:customBarberData", resourceRoot, getCurrentCustomBarber(source))
end)

-- =====================================================================
-- 🔥 Sync de cabellos al reconectar / iniciar el cliente
-- ─ Cuando un cliente carga el resource, suele entrar al servidor con
--   los elementData "barber:hairData"/"barber:hairAlpha" todavía no
--   propagados desde el server para los demás jugadores. Como
--   `onClientPlayerStreamIn` solo refresca al ver al ped por primera
--   vez (y a veces se dispara antes de que llegue el dato sincronizado),
--   añadimos un evento explícito que el cliente puede solicitar para
--   recibir un dump de todos los cabellos actuales.
-- =====================================================================
addEvent("crp_barber_open:requestAllHairs", true)
addEventHandler("crp_barber_open:requestAllHairs", root, function()
    if client ~= source then return end
    if not isElement(source) then return end
    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p) and p ~= source then
            local hair = playerHair[p] or getElementData(p, dataKey)
            if type(hair) == "table" then
                -- Re-sembramos el elementData (el ack también garantiza que
                -- el cliente tenga el valor sincronizado).
                setElementData(p, dataKey, hair, true)
                triggerClientEvent(source, "crp_barber_open:clientApplyHairFor",
                    resourceRoot, p, hair)
            end
        end
    end
end)

local function playerHasAcl(player, groupName)
    if groupName == "Everyone" then
        return true
    end
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then
        return false
    end
    local group = aclGetGroup(groupName)
    if not group then
        return false
    end
    return isObjectInACLGroup("user." .. getAccountName(acc), group)
end

local function canUseEntry(player, entry)
    local vip = entry.acl_vip
    if type(vip) ~= "table" or #vip == 0 then
        return true
    end
    for _, group in ipairs(vip) do
        if playerHasAcl(player, tostring(group)) then
            return true
        end
    end
    return false
end

addEvent("crp_barber_open:buyHair", true)
addEventHandler("crp_barber_open:buyHair", root, function(hairData)
    if client ~= source or type(hairData) ~= "table" then
        triggerClientEvent(source, "crp_barber_open:buyResult", resourceRoot, false)
        return
    end

    local list = Barber.getModelTypeDetails(source)
    local index = tonumber(hairData.index or 1) or 1
    local entry = list[index]
    if type(entry) ~= "table" then
        if type(InfoboxMessage) == "function" then
            InfoboxMessage(source, Text_Barber.notify.notify_nonexist, "error")
        end
        triggerClientEvent(source, "crp_barber_open:buyResult", resourceRoot, false)
        return
    end

    if not canUseEntry(source, entry) then
        if type(InfoboxMessage) == "function" then
            InfoboxMessage(source, "Sem permissao para este cabelo.", "error")
        end
        triggerClientEvent(source, "crp_barber_open:buyResult", resourceRoot, false)
        return
    end

    local price = tonumber(entry.price) or 0
    local hasCustomChanges = false
    if type(hairData.customBarber) == "table" and hairData.customBarber.mesh == true then
        local before = getCurrentCustomBarber(source)
        hasCustomChanges = toJSON(before) ~= toJSON(hairData.customBarber)
    end
    if hasCustomChanges then
        price = price + customBarberPrice
    end
    if price > 0 and not tryChargeBarber(source, price) then
        if type(InfoboxMessage) == "function" then
            InfoboxMessage(source, Text_Barber.notify.notify_value, "error")
        end
        triggerClientEvent(source, "crp_barber_open:buyResult", resourceRoot, false)
        return
    end

    local r = math.max(0, math.min(255, tonumber(hairData.color and hairData.color[1]) or 255))
    local g = math.max(0, math.min(255, tonumber(hairData.color and hairData.color[2]) or 255))
    local b = math.max(0, math.min(255, tonumber(hairData.color and hairData.color[3]) or 255))
    setPlayerHair(source, {
        index = index,
        color = { r, g, b }
    })
    if hasCustomChanges then
        applyCustomBarber(source, hairData.customBarber)
        local exp = meshResource()
        if exp and exp.saveMeshAppearance and playerUsesMesh(source) then
            pcall(function() exp:saveMeshAppearance(source) end)
        end
    end

    if type(InfoboxMessage) == "function" then
        InfoboxMessage(source, Text_Barber.notify.notify_buy, "success")
    end
    triggerClientEvent(source, "crp_barber_open:buyResult", resourceRoot, true)
end)

local function defaultHairData()
    return { index = 1, color = { 255, 255, 255 } }
end

local function clearHairElementData(player)
    if not isElement(player) then
        return
    end
    playerHair[player] = nil
    removeElementData(player, dataKey)
    removeElementData(player, alphaKey)
end

local function pushHairAndSyncClient(player, hairData)
    if not isElement(player) or type(hairData) ~= "table" then
        return
    end
    pushHair(player, hairData)
    triggerApplyHairClient(player, hairData)
end

function resyncHairAfterCharacterSelect(player)
    if not isElement(player) then
        return
    end
    local saved = loadHairForPlayer(player)
    local hair = saved or defaultHairData()
    pushHair(player, hair)
    triggerApplyHairClientDeferred(player, hair, 150)
end

addEventHandler("onPlayerResourceStart", root, function(startedResource)
    if startedResource ~= getThisResource() then
        return
    end
    if not resolveBarberCharacterId(source) then
        return
    end
    local saved = loadHairForPlayer(source)
    local hair = saved or defaultHairData()
    pushHair(source, hair)
    triggerApplyHairClient(source, hair)
end)

addEventHandler("onPlayerLogin", root, function()
    if not resolveBarberCharacterId(source) then
        return
    end
    local saved = loadHairForPlayer(source)
    local hair = saved or defaultHairData()
    pushHair(source, hair)
    triggerApplyHairClientDeferred(source, hair, 250)
end)

--- Tras elegir personaje en `players` (mismo momento que ropas / otros sistemas).
addEventHandler("onCharacterLogin", root, function()
    if not isElement(source) or getElementType(source) ~= "player" then
        return
    end
    resyncHairAfterCharacterSelect(source)
end)

addEventHandler("onPlayerLogout", root, function()
    saveHairForPlayer(source)
    clearHairElementData(source)
    playerHairLastSnapshot[source] = nil
    triggerClientEvent(source, "crp_barber_open:clientHairHardReset", source)
end)

addEventHandler("onPlayerQuit", root, function()
    saveHairForPlayer(source)
    playerHair[source] = nil
    playerHairLastSnapshot[source] = nil
end)

addEventHandler("onResourceStart", resourceRoot, function()
    local dbOk = setupDatabase()
    if dbOk then
        migrateJsonToDatabase()
    end
    for _, p in ipairs(getElementsByType("player")) do
        if resolveBarberCharacterId(p) then
            local saved = loadHairForPlayer(p)
            local hair = saved or defaultHairData()
            pushHair(p, hair)
            triggerApplyHairClientDeferred(p, hair, 300)
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p) then
            saveHairForPlayer(p)
        end
    end
end)

addEventHandler("onResourceStart", root, function(startedResource)
    if getResourceName(startedResource) == "sql" then
        setupDatabase()
        migrateJsonToDatabase()
    end
end)

-- =====================================================================
-- 🔥 QUITAR / PONER CABELLO
-- ─ `/remover`: quita el cabello (aplica default) y persiste en DB.
--   Antes de aplicar default guarda un snapshot server-side del cabello
--   actual (si no era ya default) en `playerHairLastSnapshot`, para que
--   `/poner` lo pueda restaurar.
-- ─ `/poner`: restaura el cabello del jugador. Prioridad:
--     1. snapshot capturado por `/remover` (sin pasar por DB).
--     2. último cabello válido recargado desde la DB (`loadHairForPlayer`).
--   Si no hay ninguno, mantiene el default y notifica.
-- ─ Estos comandos también se exponen como exports `hideHair`/`showHair`
--   para que otros recursos (uniformes, factions, etc.) puedan ejecutar
--   la misma lógica programáticamente.
-- =====================================================================
local function hairIsDefault(hairData)
    if type(hairData) ~= "table" then return true end
    local idx = tonumber(hairData.index) or 1
    return idx <= 1
end

local function cloneHairData(hairData)
    if type(hairData) ~= "table" then return nil end
    local c = hairData.color or {}
    return {
        index = tonumber(hairData.index) or 1,
        color = {
            tonumber(c[1]) or 255,
            tonumber(c[2]) or 255,
            tonumber(c[3]) or 255,
        },
    }
end

local function doRemoveHair(player)
    if not isElement(player) then return false end
    --- Snapshot del cabello actual antes de aplicar default. NO sobrescribir
    --- si ya hay snapshot pendiente (defensa para llamadas repetidas).
    local current = playerHair[player]
    if type(current) == "table" and not hairIsDefault(current)
        and not playerHairLastSnapshot[player] then
        playerHairLastSnapshot[player] = cloneHairData(current)
    end
    local def = defaultHairData()
    pushHair(player, def)
    triggerApplyHairClient(player, def)
    saveHairForPlayer(player)
    return true
end

local function doRestoreHair(player)
    if not isElement(player) then return false end
    local snap = playerHairLastSnapshot[player]
    local restore = snap
    if type(restore) ~= "table" or hairIsDefault(restore) then
        restore = loadHairForPlayer(player)
    end
    if type(restore) ~= "table" or hairIsDefault(restore) then
        return false
    end
    pushHair(player, restore)
    triggerApplyHairClient(player, restore)
    saveHairForPlayer(player)
    playerHairLastSnapshot[player] = nil
    return true
end

--- Exports server para otros recursos.
function hideHair(player)
    return doRemoveHair(player)
end

function showHair(player)
    return doRestoreHair(player)
end

addCommandHandler("remover", function(player)
    doRemoveHair(player)
    if type(InfoboxMessage) == "function" then
        InfoboxMessage(player, Text_Barber.notify.notify_remove, "success")
    end
end)

addCommandHandler("poner", function(player)
    local ok = doRestoreHair(player)
    if type(InfoboxMessage) == "function" then
        if ok then
            InfoboxMessage(player, "Cabello restaurado.", "success")
        else
            InfoboxMessage(player, "No tienes un cabello para restaurar.", "error")
        end
    end
end)
