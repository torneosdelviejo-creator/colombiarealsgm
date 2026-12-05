local MESH_RES = "crp_mesh_character"
local SNAPSHOT_DATA = "crp_mesh_shop:snapshot"

local FACE_LAYERS = { "eyes", "beard", "eyebrow", "lipstick", "blush", "makeup" }
local APPEARANCE_SLOTS = {
    "torso", "torso2", "torso3", "legs", "legs2", "feet", "head", "terno",
    "extra1", "extra2", "extra3", "extra5", "extra6", "extra7", "extra8", "extra9", "extra10",
}

local function meshExports()
    local res = getResourceFromName(MESH_RES)
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    return exports[MESH_RES]
end

local function playerGender(player)
    local model = isElement(player) and getElementModel(player) or 7
    return (model == 9 or model == 2) and "female" or "male"
end

local function playerHasVip1(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if getElementData(player, "vip_tier1") == true or getElementData(player, "vip_colocado") == true then
        return true
    end
    local r = getResourceFromName("colocar-vip")
    if not r or getResourceState(r) ~= "running" then
        return false
    end
    local vip = exports["colocar-vip"]
    local ok, has = pcall(function()
        return vip:playerHasVipTier(player, 1)
    end)
    if ok and has == true then
        return true
    end
    ok, has = pcall(function()
        return vip:isPlayerVipColocado(player)
    end)
    return ok and has == true
end

local function clothingNeedsVip1(_player, model, tex)
    return MeshShopCatalog.requiresVip1(model, tex) == true
end

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

local function getCharacterId(player)
    return tonumber(getElementData(player, "ID")) or 0
end

function getShopPricePerSlot()
    return MeshShopConfig.getPricePerSlot()
end

local function decodeAppearance(raw)
    if type(raw) == "table" then return raw end
    if type(raw) ~= "string" or raw == "" then return nil end
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" then return data end
    return nil
end

local function encodeAppearance(data)
    if type(data) ~= "table" then return nil end
    return toJSON(data)
end

local function getAppearance(player)
    local exp = meshExports()
    if not exp or not exp.getMeshAppearance then return {} end
    return exp:getMeshAppearance(player) or {}
end

local function setAppearance(player, data)
    local exp = meshExports()
    if not exp or not exp.setMeshAppearance then return false end
    return exp:setMeshAppearance(player, data, false)
end

local function mergeAppearance(player, patch)
    local data = getAppearance(player)
    for k, v in pairs(patch) do
        if k == "face" and type(v) == "table" then
            data.face = data.face or {}
            for fk, fv in pairs(v) do data.face[fk] = fv end
        else
            data[k] = v
        end
    end
    return setAppearance(player, data)
end

local function clearExtras(player)
    local data = getAppearance(player)
    local slots = { "extra1", "extra2", "extra3", "extra5", "extra6", "extra7", "extra8", "extra9", "extra10", "torso2", "torso3", "legs2" }
    for _, slot in ipairs(slots) do
        data[slot] = { model = "0", tex = 0 }
    end
    return setAppearance(player, data)
end

local function countAppearanceChanges(before, after)
    before, after = before or {}, after or {}
    local changed = 0

    if tonumber(before.skintone or 1) ~= tonumber(after.skintone or 1) then
        changed = changed + 1
    end

    local bf = type(before.face) == "table" and before.face or {}
    local af = type(after.face) == "table" and after.face or {}
    for _, layer in ipairs(FACE_LAYERS) do
        if tonumber(bf[layer] or 0) ~= tonumber(af[layer] or 0) then
            changed = changed + 1
            break
        end
    end

    for _, slotName in ipairs(APPEARANCE_SLOTS) do
        local b, a = before[slotName], after[slotName]
        local bm = type(b) == "table" and tostring(b.model or "0") or "0"
        local am = type(a) == "table" and tostring(a.model or "0") or "0"
        local bt = type(b) == "table" and tonumber(b.tex) or 0
        local at = type(a) == "table" and tonumber(a.tex) or 0
        if bm ~= am or bt ~= at then
            changed = changed + 1
        end
    end
    return changed
end

local function tryChargeShop(player, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return true end
    if not sqlReady() then return false end
    if not exports.players or not exports.players.getCharacterID then return false end
    if exports.players.isLoggedIn and not exports.players:isLoggedIn(player) then return false end

    local cid = tonumber(exports.players:getCharacterID(player))
    if not cid or cid <= 0 then return false end

    local row = exports.sql:query_assoc_single(
        "SELECT money, banco FROM characters WHERE characterID = " .. cid .. " LIMIT 1"
    )
    if not row then return false end

    local money, banco = tonumber(row.money) or 0, tonumber(row.banco) or 0
    if money + banco < amount then return false end

    local newMoney, newBanco = money, banco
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
    if exports.players and exports.players.setMoney then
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

local WARDROBE_TABLE = "crp_mesh_wardrobe"

local function ensureWardrobeTable()
    if not sqlReady() then return false end
    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS crp_mesh_wardrobe (
            player_id INTEGER NOT NULL,
            items TEXT NOT NULL,
            PRIMARY KEY (player_id)
        )
    ]])
    return true
end

local function wardrobeSetFromList(list)
    local set = {}
    if type(list) == "table" then
        for _, key in ipairs(list) do
            set[tostring(key)] = true
        end
    end
    return set
end

local function wardrobeListFromSet(set)
    local list = {}
    if type(set) == "table" then
        for key, owned in pairs(set) do
            if owned then
                list[#list + 1] = tostring(key)
            end
        end
    end
    table.sort(list)
    return list
end

local function loadWardrobe(characterId)
    characterId = tonumber(characterId) or 0
    if characterId <= 0 or not sqlReady() then
        return {}
    end
    local row = exports.sql:query_assoc_single(
        "SELECT items FROM " .. WARDROBE_TABLE .. " WHERE player_id = %s LIMIT 1",
        tostring(characterId)
    )
    if not row or not row.items or tostring(row.items) == "" then
        return {}
    end
    local data = decodeAppearance(tostring(row.items))
    if type(data) ~= "table" then
        return {}
    end
    if data[1] then
        return wardrobeSetFromList(data)
    end
    return data
end

local function saveWardrobe(characterId, set)
    characterId = tonumber(characterId) or 0
    if characterId <= 0 or not sqlReady() then
        return false
    end
    local json = toJSON(wardrobeListFromSet(set))
    if not json then
        return false
    end
    json = json:gsub("'", "''")
    return exports.sql:query_free(
        "INSERT INTO " .. WARDROBE_TABLE .. " (player_id, items) VALUES (%s, '%s') ON DUPLICATE KEY UPDATE items = VALUES(items)",
        tostring(characterId),
        json
    ) == true
end

local function seedWardrobeFromAppearance(set, appearance)
    set = set or {}
    appearance = appearance or {}
    for _, slotName in ipairs(APPEARANCE_SLOTS) do
        local slot = appearance[slotName]
        if type(slot) == "table" then
            local model = tostring(slot.model or "0")
            local tex = tonumber(slot.tex) or 0
            if model ~= "0" and tex > 0 then
                set[MeshShopCatalog.itemKey(model, tex)] = true
            end
        end
    end
    return set
end

local function computePurchase(player, before, after, owned, isFirstSetup)
    local gender = "male"
    if isElement(player) then
        local model = getElementModel(player)
        gender = (model == 9 or model == 2) and "female" or "male"
    end
    local price = 0
    local newly = {}
    after = after or {}
    before = before or {}
    owned = owned or {}
    if isFirstSetup then
        seedWardrobeFromAppearance(owned, after)
        return 0, newly, owned
    end
    for _, slotName in ipairs(APPEARANCE_SLOTS) do
        local a = after[slotName]
        local b = before[slotName]
        local am = type(a) == "table" and tostring(a.model or "0") or "0"
        local at = type(a) == "table" and tonumber(a.tex) or 0
        local bm = type(b) == "table" and tostring(b.model or "0") or "0"
        local bt = type(b) == "table" and tonumber(b.tex) or 0
        if am ~= "0" and at > 0 and (am ~= bm or at ~= bt) then
            local key = MeshShopCatalog.itemKey(am, at)
            if not owned[key] then
                newly[key] = true
                price = price + MeshShopCatalog.getPrice(gender, am, at)
            end
        end
    end
    return price, newly, owned
end

local function hasSavedAppearance(characterId)
    if not sqlReady() or characterId <= 0 then return false end
    local row = exports.sql:query_assoc_single(
        "SELECT appearance FROM crp_mesh_appearance WHERE player_id = %s LIMIT 1",
        tostring(characterId)
    )
    if not row or not row.appearance or tostring(row.appearance) == "" or tostring(row.appearance) == "[]" then
        return false
    end
    local data = decodeAppearance(tostring(row.appearance))
    return type(data) == "table" and data.setupComplete == true
end

local function canOpenShop(player)
    local exp = meshExports()
    if not exp or not exp.shouldUseMeshForPlayer then return false end
    local ok, val = pcall(function() return exp:shouldUseMeshForPlayer(player) end)
    return ok and val == true
end

local function beginSession(player, mode)
    if not isElement(player) or getElementType(player) ~= "player" then return false end
    if not canOpenShop(player) then
        outputChatBox("[Tienda] Tu personaje no usa el sistema mesh civil (skins 7/9).", player, 255, 120, 80)
        return false
    end

    local exp = meshExports()
    -- Snapshot del estado ACTUAL (lo que lleva puesto al abrir) para poder
    -- revertir exactamente al cancelar. Solo caemos a la BD si no hay estado vivo.
    local snap = getAppearance(player)
    if (type(snap) ~= "table" or next(snap) == nil) and exp and exp.getAppearanceForCharacterID then
        local cid = getCharacterId(player)
        if cid > 0 then
            local row = exp:getAppearanceForCharacterID(cid)
            if type(row) == "table" and type(row.appearance) == "table" then
                snap = row.appearance
            end
        end
    end

    setElementData(player, SNAPSHOT_DATA, encodeAppearance(snap), false)

    local cid = getCharacterId(player)
    local owned = loadWardrobe(cid)
    if not next(owned) then
        seedWardrobeFromAppearance(owned, snap)
    end
    triggerClientEvent(player, "crp_mesh_shop:open", player, {
        mode = mode or "shop",
        pricePerSlot = getShopPricePerSlot(),
        firstSetup = not hasSavedAppearance(cid),
        owned = wardrobeListFromSet(owned),
    })
    return true
end

function openShopForPlayer(player)
    return beginSession(player, "shop")
end

function openCreateForPlayer(player)
    return beginSession(player, "create")
end

local function loadMarkers()
    for _, v in ipairs(MeshShopConfig.markers or {}) do
        local m = createMarker(v[1], v[2], v[3], "cylinder", 3.0, 0, 0, 0, 0)
        setElementData(m, "Shop-Type", v[4] or "Tienda de ropa")
        setElementData(m, "crp_mesh_shop", true)
    end
end

addEvent("crp_mesh_shop:requestOpen", true)
addEventHandler("crp_mesh_shop:requestOpen", root, function(mode)
    if client ~= source then return end
    beginSession(client, mode == "create" and "create" or "shop")
end)

addEvent("crp_mesh_shop:apply", true)
addEventHandler("crp_mesh_shop:apply", root, function(payload)
    if client ~= source or type(payload) ~= "table" then return end
    local exp = meshExports()
    if not exp then
        outputChatBox("[Tienda] crp_mesh_character no está activo.", client, 255, 100, 100)
        return
    end

    local t = payload.type
    if t == "skintone" then
        return
    elseif t == "face" then
        local key = tostring(payload.key or "")
        local okLayer = false
        for _, layer in ipairs(FACE_LAYERS) do
            if layer == key then
                okLayer = true
                break
            end
        end
        if not okLayer then return end
        local value = math.floor(tonumber(payload.value) or 0)
        if value < 0 then value = 0 end
        if key == "makeup" and value > (MeshShopCatalog.faceMakeupMax or 45) then
            value = MeshShopCatalog.faceMakeupMax or 45
        end
        local data = getAppearance(client)
        data.face = data.face or {}
        data.face[key] = value
        setAppearance(client, data)
    elseif t == "slot" then
        local model = tostring(payload.model or "0")
        local tex = tonumber(payload.tex) or 0
        if clothingNeedsVip1(client, model, tex) and not playerHasVip1(client) then
            return
        end
        if exp.setMeshSlot then
            exp:setMeshSlot(client, payload.slot, model, tex)
        end
    elseif t == "clearExtras" then
        clearExtras(client)
    end
end)

addEvent("crp_mesh_shop:pose", true)
addEventHandler("crp_mesh_shop:pose", root, function(block, anim)
    if client ~= source then return end
    if not isElement(client) then return end
    if block == false or block == nil or block == "" then
        setPedAnimation(client, false)
        return
    end
    setPedAnimation(client, tostring(block), tostring(anim or "CLO_Pose_Torso"), -1, true, false, false, false)
end)

addEvent("crp_mesh_shop:cancel", true)
addEventHandler("crp_mesh_shop:cancel", root, function()
    if client ~= source then return end
    local snap = decodeAppearance(getElementData(client, SNAPSHOT_DATA))
    setElementData(client, SNAPSHOT_DATA, false, false)
    if snap then setAppearance(client, snap) end
    if isElement(client) then
        setPedAnimation(client, false)
    end
end)

addEvent("crp_mesh_shop:save", true)
addEventHandler("crp_mesh_shop:save", root, function()
    if client ~= source then return end
    if not canOpenShop(client) then return end

    local exp = meshExports()
    if not exp or not exp.saveMeshAppearance then
        triggerClientEvent(client, "crp_mesh_shop:saveResult", client, false)
        return
    end

    local snap = decodeAppearance(getElementData(client, SNAPSHOT_DATA))
    local current = getAppearance(client)
    if not current then
        outputChatBox("[Tienda] No hay apariencia para guardar.", client, 255, 120, 80)
        triggerClientEvent(client, "crp_mesh_shop:saveResult", client, false)
        return
    end

    local cid = getCharacterId(client)
    local isFirstSetup = not hasSavedAppearance(cid)
    local owned = loadWardrobe(cid)
    if not next(owned) then
        seedWardrobeFromAppearance(owned, snap or current)
    end
    local nChanged = countAppearanceChanges(snap, current)
    local price, newly = computePurchase(client, snap, current, owned, isFirstSetup)

    if not playerHasVip1(client) then
        for key in pairs(newly) do
            local model, tex = MeshShopCatalog.parseItemKey(key)
            if clothingNeedsVip1(client, model, tex) then
                outputChatBox("[Tienda] Esa prenda es exclusiva VIP 1.", client, 255, 120, 80)
                triggerClientEvent(client, "crp_mesh_shop:saveResult", client, false, wardrobeListFromSet(owned))
                return
            end
        end
    end

    if not isFirstSetup and nChanged == 0 then
        outputChatBox("[Tienda] No hay cambios nuevos que guardar.", client, 200, 200, 120)
        triggerClientEvent(client, "crp_mesh_shop:saveResult", client, false, wardrobeListFromSet(owned))
        return
    end

    if not tryChargeShop(client, price) then
        outputChatBox("[Tienda] No tienes suficiente dinero ($" .. tostring(price) .. ").", client, 255, 100, 100)
        triggerClientEvent(client, "crp_mesh_shop:saveResult", client, false, wardrobeListFromSet(owned))
        return
    end

    for key in pairs(newly) do
        owned[key] = true
    end
    seedWardrobeFromAppearance(owned, current)

    if exp:saveMeshAppearance(client) then
        saveWardrobe(cid, owned)
        setElementData(client, SNAPSHOT_DATA, encodeAppearance(current), false)
        if isFirstSetup then
            outputChatBox("[Personaje] Apariencia guardada. ¡Bienvenido!", client, 120, 200, 120)
        elseif price > 0 then
            outputChatBox("[Tienda] Compra guardada en Armario · $" .. price .. ".", client, 120, 200, 120)
        else
            outputChatBox("[Tienda] Outfit actualizado (prendas del Armario).", client, 120, 200, 120)
        end
        triggerClientEvent(client, "crp_mesh_shop:saveResult", client, true, wardrobeListFromSet(owned), price)
    else
        triggerClientEvent(client, "crp_mesh_shop:saveResult", client, false, wardrobeListFromSet(owned), 0)
    end
end)

local function handleMarkerHit(hitElement, matchingDimension)
    if matchingDimension == false then return end
    if not isElement(hitElement) or getElementType(hitElement) ~= "player" then return end
    if not getElementData(source, "crp_mesh_shop") then return end
    local label = getElementData(source, "Shop-Type") or "Tienda de ropa"
    triggerClientEvent(hitElement, "crp_mesh_shop:bindE", hitElement, label)
end

local function handleMarkerLeave(hitElement, matchingDimension)
    if matchingDimension == false then return end
    if not isElement(hitElement) or getElementType(hitElement) ~= "player" then return end
    if not getElementData(source, "crp_mesh_shop") then return end
    triggerClientEvent(hitElement, "crp_mesh_shop:unbindE", hitElement)
end

addEventHandler("onResourceStart", resourceRoot, function()
    loadMarkers()
    ensureWardrobeTable()
    if not meshExports() then
        outputDebugString("[crp_mesh_shop] Requiere crp_mesh_character.", 2)
    end
end)

addEventHandler("onMarkerHit", root, handleMarkerHit)
addEventHandler("onMarkerLeave", root, handleMarkerLeave)
