local resRoot = getResourceRootElement(getThisResource())

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql and exports.sql.query_free and exports.sql.query_assoc_single
end

-- =====================================================================
-- 🔥 PERSISTENCIA POR PERSONAJE
-- ─ Cada `characters.characterID` guarda su propio set de accesorios.
--   Antes solo vivían en elementData → se perdían al reconectar y se
--   "heredaban" entre personajes (porque el `player` element es el mismo).
--
-- ─ Hooks:
--     onCharacterLogin   → cargar los accesorios del personaje.
--     onCharacterLogout  → guardar + limpiar elementData (cambio de pj).
--     onPlayerQuit       → guardar (último snapshot antes de salir).
--     serverShopBuy      → guardar tras una compra exitosa.
-- =====================================================================
local ACCESS_TABLE = "crp_accesorios_player"
local WALKIE_RADIO_KEY = "walkie_radio"
local WALKIE_ITEM_ID = 32

local function getPlayerCharacterID(player)
    if not isElement(player) then return nil end
    if exports.players and exports.players.getCharacterID then
        local cid = tonumber(exports.players:getCharacterID(player))
        if cid and cid > 0 then return cid end
    end
    return nil
end

local function setupAccessoriesDatabase()
    if not sqlReady() then return false end
    local ok = exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS ]] .. ACCESS_TABLE .. [[ (
            character_id INT NOT NULL PRIMARY KEY,
            slots TEXT NOT NULL,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
    ]])
    return ok and true or false
end

--- Igual que crp_barber / crp_clotheshop: `characters.money` + `characters.banco`; HUD.
local function tryChargeAccShop(player, amount)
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
local plantWeedOrder = {
    "plant1", "plant2", "plant3", "alfombra", "gabinete", "maceta",
    "prision_ext", "prision_int", "puertapd", "51009", "ciggy1", "entrega_arrow",
    "prenssa", "prenssa1", "ventilador", "aspa",
    "aretas", "aretas_w", "anillo", "cubana_manilla",
    "patek_1", "ap_1", "rm_1",
}
local plantWeedModelIdByKey = {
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
local externalModelIds = {
    51000, 51001, 51002, 51003, 51004, 51005, 51006, 51010, 51011, 51009, 51007, 51008,
    51013, 51014, 51015, 51016,
    51017, 51018, 51019, 51020,
    51021, 51022, 51023,
}
local plantWeedScaleByKey = {
    ventilador = 0.04,
    aspa = 0.04,
}

local function isNewmodelsRunning()
    local res = getResourceFromName("newmodels_red")
    return res and getResourceState(res) == "running"
end

local function ensureNewmodelsRunning()
    local res = getResourceFromName("newmodels_red")
    if not res then
        outputDebugString("[crp_accesorios] Recurso newmodels_red no existe en el servidor.", 1)
        return false
    end
    if getResourceState(res) == "running" then
        return true
    end
    if startResource(res) then
        return true
    end
    outputDebugString("[crp_accesorios] No se pudo iniciar newmodels_red.", 1)
    return false
end

addEvent("crp_accesorios:serverSetVariant", true)
addEvent("crp_accesorios:serverShopBuy", true)
addEvent("crp_accesorios:serverShopRemove", true)
addEvent("crp_accesorios:serverShopRestore", true)

local function getShopMoney(player)
    local cfg = ConfigAccesorios or {}
    local pm = cfg.Shop and cfg.Shop.PlayerMoney
    if type(pm) == "table" and type(pm.getMoney) == "function" then
        return tonumber(pm.getMoney(player)) or 0
    end
    return tonumber(getPlayerMoney(player)) or 0
end

local function takeShopMoney(player, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then
        return true
    end
    local cfg = ConfigAccesorios or {}
    local pm = cfg.Shop and cfg.Shop.PlayerMoney
    if type(pm) == "table" and type(pm.takeMoney) == "function" then
        return not not pm.takeMoney(player, amount)
    end
    return not not takePlayerMoney(player, amount)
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
    local order = cfg.variantOrder or {}

    for _, key in ipairs(order) do
        local slot = getVariantSlot(key)
        if slot and not seen[slot] then
            seen[slot] = true
            table.insert(slots, slot)
        end
    end

    for key in pairs(cfg.variants or {}) do
        local slot = getVariantSlot(key)
        if slot and not seen[slot] then
            seen[slot] = true
            table.insert(slots, slot)
        end
    end

    return slots
end

local function getSlotDataKey(slotName)
    return "accesorio:slot:" .. tostring(slotName)
end

local function clearPlayerAccessorySlot(player, slotName)
    if not slotName or slotName == "" then return false end
    pcall(function() removeElementData(player, getSlotDataKey(slotName)) end)
    return true
end

local function getEquippedVariantOnSlot(player, slotName)
    if not isElement(player) or not slotName then
        return nil
    end
    local k = getElementData(player, getSlotDataKey(slotName), true)
    if k ~= nil and k ~= false and tostring(k) ~= "" then
        return tostring(k)
    end
    return nil
end

local function applyMaskHatExclusion(player, variantKey, def)
    local cfg = ConfigAccesorios or {}
    local rules = cfg.AccessoryRules or {}
    local mask = tostring(rules.maskVariant or "javivi_mascara")
    local maskSlot = tostring(rules.maskSlot or "face")
    local headWear = rules.headWearClearsMask or { "gorramerch", "chapeu", "chapeu1" }
    local headSet = {}
    for _, hk in ipairs(headWear) do
        headSet[tostring(hk)] = true
    end

    local helmetSlot = tostring(rules.helmetSlot or "casco")
    local slotName = def and tostring(def.slot or "") or ""

    if slotName == helmetSlot then
        for _, clearSlot in ipairs(rules.helmetClearsSlots or { "head" }) do
            clearPlayerAccessorySlot(player, tostring(clearSlot))
        end
        clearPlayerAccessorySlot(player, maskSlot)
    end

    if rules.headSlotClearsHelmet ~= false and slotName == "head" then
        clearPlayerAccessorySlot(player, helmetSlot)
    end

    if (rules.headSlotClearsFace ~= false) and (slotName == "head" or slotName == helmetSlot) then
        clearPlayerAccessorySlot(player, maskSlot)
        return
    end

    if (rules.faceSlotClearsHead ~= false) and slotName == maskSlot then
        clearPlayerAccessorySlot(player, "head")
        clearPlayerAccessorySlot(player, helmetSlot)
        return
    end

    if variantKey == mask then
        clearPlayerAccessorySlot(player, "head")
        return
    end

    if headSet[variantKey] and slotName == "head" then
        local faceKey = getEquippedVariantOnSlot(player, maskSlot)
        if faceKey == mask then
            clearPlayerAccessorySlot(player, maskSlot)
        end
    end
end

local function clearAllPlayerAccessorySlots(player)
    for _, slotName in ipairs(getAllSlots()) do
        clearPlayerAccessorySlot(player, slotName)
    end
    return true
end

-- === Exclusión cruzada con crp_mesh_character / cascos de items ===
local function runningExport(resName)
    local res = getResourceFromName(resName)
    if res and getResourceState(res) == "running" then
        return exports[resName]
    end
    return nil
end

-- Guarda y oculta el sombrero/palha del sistema mesh (tienda de ropa).
-- Se puede restaurar luego con restoreMeshHat (p. ej. al salir de la tienda
-- de accesorios sin comprar nada de cabeza).
local function stashMeshHat(player, includeHair)
    local mesh = runningExport("crp_mesh_character")
    if mesh and mesh.stashMeshHat then
        pcall(function() mesh:stashMeshHat(player, includeHair == true) end)
    end
end

-- Restaura el sombrero/palha mesh guardado (si la cabeza quedó libre)
local function restoreMeshHat(player)
    local mesh = runningExport("crp_mesh_character")
    if mesh and mesh.restoreMeshHat then
        pcall(function() mesh:restoreMeshHat(player) end)
    end
end

-- Descarta el backup del sombrero mesh (el jugador se quedó con accesorio de cabeza)
local function clearMeshHatBackupViaMesh(player)
    local mesh = runningExport("crp_mesh_character")
    if mesh and mesh.clearMeshHatBackup then
        pcall(function() mesh:clearMeshHatBackup(player) end)
    end
end

-- Quita las gafas del sistema mesh si están puestas
local function clearMeshGlasses(player)
    local mesh = runningExport("crp_mesh_character")
    if not mesh then return end
    pcall(function()
        local app = mesh:getMeshAppearance(player)
        if type(app) == "table" and type(app.extra1) == "table" then
            local m = tostring(app.extra1.model or "0")
            if m == "oculos.stars" or m == "juju.stars" or m == "jujuf.stars" then
                mesh:setMeshSlot(player, "extra1", "0", 0)
            end
        end
    end)
end

-- Quita el casco de moto (sistema de items) si está puesto
local function clearItemsHelmet(player)
    local it = runningExport("items")
    if it then
        pcall(function() it:quitarCasco(player) end)
    end
end

local function hideBarberHair(player)
    local barber = runningExport("crp_barber")
    if barber then
        pcall(function() barber:hideHair(player) end)
    end
end

local function showBarberHair(player)
    local barber = runningExport("crp_barber")
    if barber then
        pcall(function() barber:showHair(player) end)
    end
end

-- Quita la balaclava (bandana) del jugador mesh si la tuviera puesta
local function clearBalaclava(player)
    if getElementData(player, "mascara") ~= true then
        return
    end
    local mesh = runningExport("crp_mesh_character")
    if mesh and mesh.setMeshBalaclava then
        pcall(function() mesh:setMeshBalaclava(player, false) end)
    end
end

-- ¿Hay una gorra/casco de accesorios que tape la cabeza y que deba impedir
-- devolver el cabello/sombrero mesh? (las máscaras no tapan la cabeza)
local function accessoryHeadAreaOccupied(player)
    if getEquippedVariantOnSlot(player, "head") ~= nil then return true end
    if getEquippedVariantOnSlot(player, "casco") ~= nil then return true end
    return false
end

-- Devuelve el sombrero/palha mesh solo si ya no hay accesorios que lo tapen
local function maybeRestoreMeshHat(player)
    if accessoryHeadAreaOccupied(player) then
        clearMeshHatBackupViaMesh(player)
    else
        restoreMeshHat(player)
    end
end

-- Al equipar un accesorio, guarda/oculta el equivalente de mesh / cascos.
-- Las gorras, cascos y máscaras de accesorios NO se combinan con el
-- sombrero/palha de la tienda de ropa (mesh). Las gorras/cascos además
-- ocultan el cabello (mesh y barber) y quitan la balaclava.
local function applyMeshCrossExclusion(player, def)
    local slotName = def and tostring(def.slot or "") or ""
    if slotName == "head" then
        clearBalaclava(player)
        stashMeshHat(player, true)
        hideBarberHair(player)
    elseif slotName == "casco" then
        clearBalaclava(player)
        stashMeshHat(player, true)
        clearItemsHelmet(player)
        hideBarberHair(player)
    elseif slotName == "face" then
        stashMeshHat(player, false)
    elseif slotName == "misc_versace" then
        clearMeshGlasses(player)
    end
end

local BANDANA_GORRA_BACKUP = "crp_bandana_gorra_backup"

local function isGorraPlanaVariant(variantKey)
    local cfg = ConfigAccesorios or {}
    local list = cfg.AccessoryRules and cfg.AccessoryRules.bandanaGorraVariants
    if type(list) ~= "table" then
        list = { "GorraPlana", "GorraPlana2", "GorraPlana3" }
    end
    local key = tostring(variantKey or "")
    for _, v in ipairs(list) do
        if tostring(v) == key then
            return true
        end
    end
    return false
end

-- Guarda GorraPlana/2/3 al poner bandana y la quita visualmente
function stashGorraPlanaForBandana(player)
    if not isElement(player) then
        return false
    end
    local key = getEquippedVariantOnSlot(player, "head")
    if not isGorraPlanaVariant(key) then
        removeElementData(player, BANDANA_GORRA_BACKUP)
        return false
    end
    setElementData(player, BANDANA_GORRA_BACKUP, key, false)
    clearPlayerAccessorySlot(player, "head")
    return true
end

-- Restaura la GorraPlana guardada al quitarse la bandana
function restoreGorraPlanaFromBandana(player)
    if not isElement(player) then
        return false
    end
    local key = getElementData(player, BANDANA_GORRA_BACKUP)
    removeElementData(player, BANDANA_GORRA_BACKUP)
    if not isGorraPlanaVariant(key) then
        return false
    end
    setPlayerSyncedAccessory(player, tostring(key), "head", { skipExclusion = true })
    return true
end

function clearBandanaGorraBackup(player)
    if isElement(player) then
        removeElementData(player, BANDANA_GORRA_BACKUP)
    end
end

function setPlayerSyncedAccessory(player, variantKey, targetSlot, opts)
    if not isElement(player) or getElementType(player) ~= "player" then return false, "jugador" end
    opts = type(opts) == "table" and opts or {}

    local key = variantKey and tostring(variantKey) or ""
    local low = key:lower()
    local slotName = targetSlot and tostring(targetSlot) or nil

    if key == "" or low == "quitar" or low == "off" or low == "none" or low == "reset" then
        local clearingAll = not slotName or slotName == ""
        -- Gorras y cascos ocultan el cabello; al quitarlos hay que devolverlo
        local clearingHat = clearingAll or slotName == "head" or slotName == "casco"
        -- Quitar cualquier accesorio de la zona de cabeza puede liberar el mesh
        local clearingHeadArea = clearingHat or slotName == "face"
        if slotName and slotName ~= "" then
            clearPlayerAccessorySlot(player, slotName)
        else
            clearAllPlayerAccessorySlots(player)
        end
        if not opts.skipExclusion and clearingHeadArea then
            -- Si la zona de cabeza quedó libre, devuelve cabello y sombrero mesh
            if clearingHat and not accessoryHeadAreaOccupied(player) then
                showBarberHair(player)
            end
            maybeRestoreMeshHat(player)
        end
        triggerClientEvent(root, "crp_accesorios:resyncPlayer", resourceRoot, player, slotName)
        return true, "quitado"
    end

    local cfg = ConfigAccesorios or {}
    local def = cfg.variants and cfg.variants[key]
    if not def then return false, "variante" end

    if def.commandOnly and not opts.allowCommandOnly then
        return false, "command"
    end

    if not isAccessoryAllowedForPlayer(player, def) then
        local msg = getAccessorySkinRestrictedMessage and getAccessorySkinRestrictedMessage(def)
            or (cfg.Text_Shop and cfg.Text_Shop.notify_skin_restricted)
            or "Este accesorio no esta disponible para tu skin actual."
        if InfoboxMessage then
            InfoboxMessage(player, msg, "error")
        end
        return false, "skin"
    end

    slotName = slotName or def.slot or key
    if key == WALKIE_RADIO_KEY then
        for _, otherSlot in ipairs(getAllSlots()) do
            if getEquippedVariantOnSlot(player, otherSlot) == WALKIE_RADIO_KEY then
                clearPlayerAccessorySlot(player, otherSlot)
            end
        end
    end
    if not opts.skipExclusion then
        applyMaskHatExclusion(player, key, def)
        applyMeshCrossExclusion(player, def)
    end
    setElementData(player, getSlotDataKey(slotName), key, true)
    -- Forzar resync visual en todos los clientes (elementData a veces no basta al instante).
    triggerClientEvent(root, "crp_accesorios:resyncPlayer", resourceRoot, player, slotName)
    return true, "actualizado"
end

addEventHandler("crp_accesorios:serverSetVariant", resRoot, function(variantKey, targetSlot)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then return end
    setPlayerSyncedAccessory(player, variantKey, targetSlot)
end)

local function takeAccessorySnapshot(player)
    local snap = {}
    local cfg = ConfigAccesorios or {}
    for _, slotName in ipairs(getAllSlots()) do
        if slotName ~= "radio" then
            local v = getElementData(player, getSlotDataKey(slotName), true)
            if v ~= nil and v ~= false and tostring(v) ~= "" then
                local key = tostring(v)
                local def = cfg.variants and cfg.variants[key]
                -- Instrumental médico u otros con persist=false no se guardan
                if not (def and def.persist == false) then
                    snap[slotName] = key
                end
            end
        end
    end
    return snap
end

local function saveAccessoriesForCharacter(player, forcedCharacterID)
    if not isElement(player) then return false end
    if not sqlReady() then return false end
    local cid = tonumber(forcedCharacterID) or getPlayerCharacterID(player)
    if not cid or cid <= 0 then return false end
    local snap = takeAccessorySnapshot(player)
    local jsonStr = toJSON(snap) or "[[]]"
    --- Usamos parametrización por `%s` de `query_free` (escape automático).
    local ok = exports.sql:query_free(
        "INSERT INTO " .. ACCESS_TABLE .. " (character_id, slots) VALUES (" .. cid .. ", '%s') " ..
        "ON DUPLICATE KEY UPDATE slots = '%s'",
        jsonStr, jsonStr
    )
    return ok and true or false
end

--- Devuelve la tabla {slot = variantKey} guardada en BD para un
--- characterID dado, o {} si no hay nada. Usado por el selector para
--- mostrar a los personajes con sus accesorios.
function getAccessoriesForCharacterID(characterID)
    local cid = tonumber(characterID)
    if not cid or cid <= 0 then return {} end
    if not sqlReady() then return {} end
    local row = exports.sql:query_assoc_single(
        "SELECT slots FROM " .. ACCESS_TABLE .. " WHERE character_id = " .. cid .. " LIMIT 1"
    )
    if not row or not row.slots then return {} end
    local snap = fromJSON(tostring(row.slots))
    if type(snap) ~= "table" then return {} end
    return snap
end

local function loadAccessoriesForCharacter(player)
    if not isElement(player) then return false end
    if not sqlReady() then return false end
    local cfg = ConfigAccesorios or {}
    local cid = getPlayerCharacterID(player)
    if not cid or cid <= 0 then return false end
    --- Limpieza obligatoria antes de cargar: si esto es un cambio de
    -- personaje, evitamos arrastrar accesorios del anterior.
    clearAllPlayerAccessorySlots(player)
    local row = exports.sql:query_assoc_single(
        "SELECT slots FROM " .. ACCESS_TABLE .. " WHERE character_id = " .. cid .. " LIMIT 1"
    )
    if not row or not row.slots then return false end
    local snap = fromJSON(tostring(row.slots))
    if type(snap) ~= "table" then return false end
    if snap.top_1 and tostring(snap.top_1) ~= "" then
        if not snap.top or tostring(snap.top) == "" then
            snap.top = snap.top_1
        end
        snap.top_1 = nil
    end
    for slotName, key in pairs(snap) do
        if slotName ~= "radio" and key and tostring(key) ~= "" then
            local variantKey = tostring(key)
            local variantDef = cfg.variants and cfg.variants[variantKey]
            if variantDef and isAccessoryAllowedForPlayer(player, variantDef) then
                --- `skipExclusion = true`: no aplicar reglas head↔face al cargar;
                -- el estado guardado YA es coherente.
                setPlayerSyncedAccessory(player, variantKey, tostring(slotName), { skipExclusion = true })
            else
                clearPlayerAccessorySlot(player, tostring(slotName))
            end
        end
    end
    clearPlayerAccessorySlot(player, "radio")
    return true
end

local function giveWalkieRadioItem(player)
    local itemsRes = getResourceFromName("items")
    if not itemsRes or getResourceState(itemsRes) ~= "running" then
        return false
    end
    if exports.items and exports.items.has and exports.items:has(player, WALKIE_ITEM_ID) then
        return true
    end
    if exports.items and exports.items.give then
        local ok = pcall(function()
            exports.items:give(player, WALKIE_ITEM_ID, 1, "Walkie")
        end)
        return ok
    end
    return false
end

addEventHandler("crp_accesorios:serverShopBuy", resRoot, function(variantKey)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local key = variantKey and tostring(variantKey) or ""
    local cfg = ConfigAccesorios or {}
    local def = cfg.variants and cfg.variants[key]
    if not def or def.shop ~= true then
        triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, false, "invalid")
        return
    end
    if not isAccessoryAllowedForPlayer(player, def) then
        triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, false, "skin", key)
        return
    end
    if key == WALKIE_RADIO_KEY and exports.items and exports.items.has and exports.items:has(player, WALKIE_ITEM_ID) then
        triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, false, "owned")
        return
    end
    local price = tonumber(def.price)
    if not price then
        price = tonumber(cfg.Shop and cfg.Shop.DefaultPrice) or 0
    end
    if price > 0 then
        if sqlReady() then
            if not tryChargeAccShop(player, price) then
                triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, false, "money")
                return
            end
        else
            local money = getShopMoney(player)
            if money < price then
                triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, false, "money")
                return
            end
            if not takeShopMoney(player, price) then
                triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, false, "money")
                return
            end
        end
    end
    if key == WALKIE_RADIO_KEY then
        if not giveWalkieRadioItem(player) then
            triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, false, "invalid")
            return
        end
        triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, true, "ok")
        return
    end
    setPlayerSyncedAccessory(player, key, nil)
    --- Persistir inmediatamente para que la compra sobreviva a reconexiones.
    saveAccessoriesForCharacter(player)
    triggerClientEvent(player, "crp_accesorios:shopBuyResult", player, true, "ok")
end)

--- Quitar de forma permanente un accesorio ya comprado (del slot indicado)
--- y persistir la remoción para que sobreviva a reconexiones.
addEventHandler("crp_accesorios:serverShopRemove", resRoot, function(slot)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    slot = slot and tostring(slot) or ""
    if slot == "" then
        triggerClientEvent(player, "crp_accesorios:shopRemoveResult", player, false, slot)
        return
    end
    setPlayerSyncedAccessory(player, "quitar", slot)
    saveAccessoriesForCharacter(player)
    triggerClientEvent(player, "crp_accesorios:shopRemoveResult", player, true, slot)
end)

addEventHandler("crp_accesorios:serverShopRestore", resRoot, function(jsonStr)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local root = fromJSON(jsonStr or "")
    if type(root) ~= "table" then
        return
    end
    local saved = root.s
    if type(saved) ~= "table" or tonumber(root.v) ~= 2 then
        return
    end
    local cfg = ConfigAccesorios or {}
    for _, slotName in ipairs(getAllSlots()) do
        if slotName == "radio" then
            clearPlayerAccessorySlot(player, slotName)
        else
            local v = saved[slotName]
            if v == nil or v == false or tostring(v) == "" then
                clearPlayerAccessorySlot(player, slotName)
            else
                local variantKey = tostring(v)
                local variantDef = cfg.variants and cfg.variants[variantKey]
                if variantDef and isAccessoryAllowedForPlayer(player, variantDef) then
                    setPlayerSyncedAccessory(player, variantKey, slotName, { skipExclusion = true })
                else
                    clearPlayerAccessorySlot(player, slotName)
                end
            end
        end
    end
    -- Si tras restaurar el estado previo la zona de cabeza quedó libre,
    -- devuelve el cabello y el sombrero/palha mesh ocultados durante el preview.
    if not accessoryHeadAreaOccupied(player) then
        showBarberHair(player)
    end
    maybeRestoreMeshHat(player)
end)

local function clearIncompatibleAccessorySlots(player, skinId)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local cfg = ConfigAccesorios or {}
    for _, slotName in ipairs(getAllSlots()) do
        local variantKey = getEquippedVariantOnSlot(player, slotName)
        if variantKey then
            local variantDef = cfg.variants and cfg.variants[variantKey]
            if variantDef and not isAccessoryAllowedForSkin(skinId, variantDef) then
                clearPlayerAccessorySlot(player, slotName)
            end
        end
    end
end

addEventHandler("onElementModelChange", root, function(_, newModel)
    if getElementType(source) ~= "player" then
        return
    end
    clearIncompatibleAccessorySlots(source, tonumber(newModel))
end)

-- =====================================================================
-- HOOKS DE LOGIN/LOGOUT POR PERSONAJE
-- =====================================================================

--- Cuando un personaje inicia sesión, esperamos un tick para que el
--- recurso `players` haya terminado de asignar `characterID`, y cargamos
--- los accesorios guardados en BD.
addEventHandler("onCharacterLogin", root, function()
    local player = source
    if not isElement(player) or getElementType(player) ~= "player" then return end
    setTimer(function(p)
        if isElement(p) then
            loadAccessoriesForCharacter(p)
        end
    end, 600, 1, player)
end)

--- Cambio de personaje desde el selector / logout normal:
--- guardamos el snapshot bajo el characterID actual y dejamos al
--- jugador con TODOS los slots vacíos para que el siguiente personaje
--- empiece limpio.
addEventHandler("onCharacterLogout", root, function()
    local player = source
    if not isElement(player) or getElementType(player) ~= "player" then return end
    saveAccessoriesForCharacter(player)
    clearAllPlayerAccessorySlots(player)
end)

addEventHandler("onPlayerQuit", root, function()
    local player = source
    if not isElement(player) or getElementType(player) ~= "player" then return end
    saveAccessoriesForCharacter(player)
end)

function getPlantWeedModelId(variantKey)
    local key = tostring(variantKey or ""):lower()
    if not plantWeedRegistered then
        return false
    end
    local modelId = plantWeedModelIdByKey[key]
    if modelId then
        return modelId
    end
    return false
end

local function arePlantWeedModelsPresent()
    if not isNewmodelsRunning() then
        return false
    end
    local ok, customModels = pcall(function()
        return exports.newmodels_red:getCustomModels()
    end)
    if not ok or type(customModels) ~= "table" then
        return false
    end
    if type(customModels) ~= "table" then
        return false
    end
    for _, id in ipairs(externalModelIds) do
        if type(customModels[id]) ~= "table" then
            return false
        end
    end
    return true
end

function arePlantWeedModelsReady()
    return plantWeedRegistered == true and arePlantWeedModelsPresent()
end

local function registerPlantWeedModels()
    if not ensureNewmodelsRunning() then
        outputDebugString("[crp_accesorios] newmodels_red no disponible: no se registraron plantweed.", 1)
        return false
    end

    local thisRes = getResourceName(getThisResource())
    local basePath = ":" .. thisRes .. "/assets"
    local list = {
        { type = "object", id = 51000, base_id = 1337, path = { dff = basePath .. "/dff/1.dff", txd = basePath .. "/txd/1.txd", col = basePath .. "/col/1.col" }, name = "plant1" },
        { type = "object", id = 51001, base_id = 1337, path = { dff = basePath .. "/dff/2.dff", txd = basePath .. "/txd/2.txd", col = basePath .. "/col/2.col" }, name = "plant2" },
        { type = "object", id = 51002, base_id = 1337, path = { dff = basePath .. "/dff/3.dff", txd = basePath .. "/txd/3.txd", col = basePath .. "/col/3.col" }, name = "plant3" },
        { type = "object", id = 51003, base_id = 1337, path = { dff = basePath .. "/dff/alfombra.dff", txd = basePath .. "/txd/alfombra.txd", col = basePath .. "/col/alfombra.col" }, name = "alfombra" },
        { type = "object", id = 51004, base_id = 1337, path = { dff = basePath .. "/dff/gabinete.dff", txd = basePath .. "/txd/gabinete.txd", col = basePath .. "/col/gabinete.col" }, name = "gabinete" },
        { type = "object", id = 51005, base_id = 1337, path = { dff = basePath .. "/dff/maceta.dff", txd = basePath .. "/txd/maceta.txd", col = basePath .. "/col/maceta.col" }, name = "maceta" },
        { type = "object", id = 51006, base_id = 1337, path = { dff = basePath .. "/dff/prision_ext.dff", txd = basePath .. "/txd/prision_ext.txd", col = basePath .. "/col/prision_ext.col" }, name = "prision_ext" },
        { type = "object", id = 51010, base_id = 1337, path = { dff = basePath .. "/dff/prision_int.dff", txd = basePath .. "/txd/prision_int.txd", col = basePath .. "/col/prision_int.col" }, name = "prision_int" },
        {
            type = "object",
            id = 51011,
            base_id = 1337,
            loadFilesWithBaseModel = true,
            applyColAfterDff = true,
            path = {
                dff = basePath .. "/dff/puertapd.dff",
                txd = basePath .. "/txd/puertapd.txd",
                col = basePath .. "/col/puertapd.col",
            },
            name = "puertapd",
        },
        { type = "object", id = 51009, base_id = 1337, path = { dff = basePath .. "/dff/51009.dff", txd = basePath .. "/txd/51009.txd", col = basePath .. "/col/51009.col" }, name = "51009" },
        { type = "object", id = 51007, base_id = 1337, path = { dff = basePath .. "/dff/Ciggy1.dff", txd = basePath .. "/txd/Ciggy1.txd", col = basePath .. "/col/3.col" }, name = "ciggy1" },
        { type = "object", id = 51008, base_id = 1337, path = { dff = basePath .. "/dff/arrow.dff", txd = basePath .. "/txd/arrow.txd", col = basePath .. "/col/3.col" }, name = "entrega_arrow" },
        {
            type = "object",
            id = 51013,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/prenssa.dff",
                txd = basePath .. "/txd/prenssa.txd",
                col = basePath .. "/col/3.col",
            },
            name = "prenssa",
        },
        {
            type = "object",
            id = 51014,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/prenssa1.dff",
                txd = basePath .. "/txd/prenssa.txd",
                col = basePath .. "/col/3.col",
            },
            name = "prenssa1",
        },
        {
            type = "object",
            id = 51015,
            base_id = 1337,
            ignoreTXD = true,
            path = {
                dff = basePath .. "/dff/ventilador.dff",
                col = basePath .. "/col/maceta.col",
            },
            name = "ventilador",
        },
        {
            type = "object",
            id = 51016,
            base_id = 1337,
            ignoreTXD = true,
            path = {
                dff = basePath .. "/dff/aspa.dff",
                col = basePath .. "/col/maceta.col",
            },
            name = "aspa",
        },
        {
            type = "object",
            id = 51017,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/aretas.dff",
                txd = basePath .. "/txd/aretas.txd",
                col = basePath .. "/col/3.col",
            },
            name = "aretas",
        },
        {
            type = "object",
            id = 51018,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/aretas_w.dff",
                txd = basePath .. "/txd/aretas_w.txd",
                col = basePath .. "/col/3.col",
            },
            name = "aretas_w",
        },
        {
            type = "object",
            id = 51019,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/anillo.dff",
                txd = basePath .. "/txd/anillo.txd",
                col = basePath .. "/col/3.col",
            },
            name = "anillo",
        },
        {
            type = "object",
            id = 51020,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/cubana_manilla.dff",
                txd = basePath .. "/txd/cubana_manilla.txd",
                col = basePath .. "/col/3.col",
            },
            name = "cubana_manilla",
        },
        {
            type = "object",
            id = 51021,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/reloj.dff",
                txd = basePath .. "/txd/reloj.txd",
                col = basePath .. "/col/3.col",
            },
            name = "patek_1",
        },
        {
            type = "object",
            id = 51022,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/reloj_1.dff",
                txd = basePath .. "/txd/reloj_1.txd",
                col = basePath .. "/col/3.col",
            },
            name = "ap_1",
        },
        {
            type = "object",
            id = 51023,
            base_id = 1337,
            path = {
                dff = basePath .. "/dff/reloj_2.dff",
                txd = basePath .. "/txd/reloj_2.txd",
                col = basePath .. "/col/3.col",
            },
            name = "rm_1",
        },
    }
    -- Limpieza previa para evitar estado parcial/duplicado.
    pcall(function()
        exports.newmodels_red:removeExternalModels(externalModelIds)
    end)

    local pcallOk, regOk, regReason = pcall(function()
        return exports.newmodels_red:addExternalModels(list, false)
    end)
    if not pcallOk then
        outputDebugString("[crp_accesorios] addExternalModels error (" .. tostring(thisRes) .. "): " .. tostring(regOk), 1)
    elseif not regOk then
        outputDebugString("[crp_accesorios] addExternalModels fallo (" .. tostring(thisRes) .. "): " .. tostring(regReason), 1)
    end

    plantWeedRegistered = arePlantWeedModelsPresent()
    if not plantWeedRegistered then
        outputDebugString("[crp_accesorios] Plantweed no quedó registrado completamente en newmodels_red.", 1)
        return false
    end
    triggerEvent("crp_accesorios:modelsReady", root)
    return true
end

local function unregisterPlantWeedModels()
    if exports and exports.newmodels_red and exports.newmodels_red.removeExternalModels then
        exports.newmodels_red:removeExternalModels(externalModelIds)
    end
    plantWeedRegistered = false
end

function createPlantWeedObject(variantKey, x, y, z, rx, ry, rz, interior, dimension, scaleOverride)
    local key = tostring(variantKey or ""):lower()
    if not plantWeedRegistered or not arePlantWeedModelsPresent() then
        registerPlantWeedModels()
    end
    if not plantWeedRegistered then
        return false, "not_registered"
    end
    local modelId = plantWeedModelIdByKey[key]
    if not modelId then
        return false, "invalid_variant"
    end
    local px, py, pz = tonumber(x), tonumber(y), tonumber(z)
    if not px or not py or not pz then
        return false, "invalid_position"
    end
    local obj = nil
    if exports and exports.newmodels_red and exports.newmodels_red.createObject then
        obj = exports.newmodels_red:createObject(modelId, px, py, pz, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0)
    else
        obj = createObject(modelId, px, py, pz, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0)
    end
    if not isElement(obj) then
        return false, "create_failed"
    end
    setElementDoubleSided(obj, true)
    if interior ~= nil then
        setElementInterior(obj, tonumber(interior) or 0)
    end
    if dimension ~= nil then
        setElementDimension(obj, tonumber(dimension) or 0)
    end
    local scale = tonumber(scaleOverride)
    if not scale or scale == 1 then
        scale = tonumber(plantWeedScaleByKey[key]) or scale or 1
    end
    if scale > 0 and type(setObjectScale) == "function" then
        pcall(setObjectScale, obj, scale)
    end
    return obj
end

function destroyPlantWeedObject(obj)
    if not isElement(obj) then
        return false
    end
    destroyElement(obj)
    return true
end

addEventHandler("onResourceStart", root, function(startedRes)
    if getResourceName(startedRes) == "newmodels_red" then
        setTimer(registerPlantWeedModels, 300, 1)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    setTimer(registerPlantWeedModels, 500, 1)
    setupAccessoriesDatabase()
    --- Si reiniciamos el recurso en caliente, recargamos los accesorios
    --- de cada jugador YA logueado en su personaje actual.
    for _, p in ipairs(getElementsByType("player")) do
        if getPlayerCharacterID(p) then
            setTimer(function(pp)
                if isElement(pp) then loadAccessoriesForCharacter(pp) end
            end, 800, 1, p)
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    --- Guardamos el estado final de TODOS los jugadores logueados.
    for _, p in ipairs(getElementsByType("player")) do
        if getPlayerCharacterID(p) then
            saveAccessoriesForCharacter(p)
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    unregisterPlantWeedModels()
end)

function takePlayerAccessorySnapshot(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return {}
    end
    return takeAccessorySnapshot(player)
end

-- Persiste en BD el estado actual de accesorios (p. ej. tras confirmar en barber)
function persistPlayerAccessories(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    return saveAccessoriesForCharacter(player)
end

function restorePlayerAccessorySnapshot(player, snap)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if type(snap) ~= "table" then
        return false
    end
    for _, slotName in ipairs(getAllSlots()) do
        if slotName == "radio" then
            clearPlayerAccessorySlot(player, slotName)
        else
            local v = snap[slotName]
            if v == nil or v == false or tostring(v) == "" then
                clearPlayerAccessorySlot(player, slotName)
            else
                setPlayerSyncedAccessory(player, tostring(v), slotName, { skipExclusion = true, allowCommandOnly = true })
            end
        end
    end
    return true
end

function clearPlayerAccessories(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    return clearAllPlayerAccessorySlots(player)
end

local function onCadenaLilWaveCommand(player, _, arg1)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    local arg = arg1 and tostring(arg1):gsub("^%s+", ""):gsub("%s+$", ""):lower() or ""
    if arg == "off" or arg == "quitar" or arg == "none" or arg == "reset" then
        setPlayerSyncedAccessory(player, "quitar", "neck")
        outputChatBox("[Accesorios] Cadena Lil quitada.", player, 160, 220, 160)
        return
    end
    local ok = setPlayerSyncedAccessory(player, "cadena_lil", nil, { allowCommandOnly = true })
    if ok then
        outputChatBox("[Accesorios] Cadena Lil Wave equipada.", player, 120, 220, 120)
    else
        outputChatBox("[Accesorios] No se pudo equipar la cadena.", player, 255, 120, 120)
    end
end

addCommandHandler("cadena_lil_wave", onCadenaLilWaveCommand, false, false)

--- Instrumental médico: toggle por comando (no tienda).
local MEDICAL_PROP_COMMANDS = {
    { cmds = { "desfibrilador", "desfibilador", "desfi" }, key = "desfibrilador", slot = "med_chest", label = "Desfibrilador" },
    { cmds = { "tensiometro", "tension" }, key = "tensiometro", slot = "med_arm", label = "Tensiometro" },
    { cmds = { "termometro" }, key = "termometro", slot = "med_mouth", label = "Termometro" },
}

local function toggleMedicalProp(player, key, slot, label)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local current = getEquippedVariantOnSlot(player, slot)
    if current and tostring(current) == tostring(key) then
        setPlayerSyncedAccessory(player, "quitar", slot)
        outputChatBox("[Médico] " .. label .. " quitado.", player, 160, 220, 160)
        return
    end
    local ok = setPlayerSyncedAccessory(player, key, slot)
    if ok then
        outputChatBox("[Médico] " .. label .. " colocado.", player, 120, 220, 120)
    else
        outputChatBox("[Médico] No se pudo colocar " .. label .. ".", player, 255, 120, 120)
    end
end

for _, def in ipairs(MEDICAL_PROP_COMMANDS) do
    local key, slot, label = def.key, def.slot, def.label
    local handler = function(player)
        toggleMedicalProp(player, key, slot, label)
    end
    for _, cmd in ipairs(def.cmds) do
        addCommandHandler(cmd, handler, false, false)
    end
end

--- Reloj de pulsera: toggle por comando.
local function toggleReloj(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local key, slot, label = "reloj", "wrist", "Reloj"
    local current = getEquippedVariantOnSlot(player, slot)
    if current and tostring(current) == tostring(key) then
        setPlayerSyncedAccessory(player, "quitar", slot)
        outputChatBox("[Accesorios] " .. label .. " quitado.", player, 160, 220, 160)
        return
    end
    local ok = setPlayerSyncedAccessory(player, key, slot)
    if ok then
        outputChatBox("[Accesorios] " .. label .. " colocado en la muneca.", player, 120, 220, 120)
    else
        outputChatBox("[Accesorios] No se pudo colocar el " .. label .. ".", player, 255, 120, 120)
    end
end

addCommandHandler("reloj", toggleReloj, false, false)
addCommandHandler("watch", toggleReloj, false, false)
