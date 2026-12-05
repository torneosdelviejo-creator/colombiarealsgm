local MESH_RES = "crp_mesh_character"
local SNAPSHOT_DATA = "crp_mesh_tattoo_shop:snapshot"

local function meshExports()
    local res = getResourceFromName(MESH_RES)
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    return exports[MESH_RES]
end

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

local function getCharacterId(player)
    return tonumber(getElementData(player, "ID")) or 0
end

function getTattooShopPrice()
    if type(MeshTattooShopConfig) == "table" and MeshTattooShopConfig.getPrice then
        return MeshTattooShopConfig.getPrice()
    end
    return 800
end

local function decodeAppearance(raw)
    if type(raw) == "table" then
        return raw
    end
    if type(raw) ~= "string" or raw == "" then
        return nil
    end
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" then
        return data
    end
    return nil
end

local function encodeAppearance(data)
    if type(data) ~= "table" then
        return nil
    end
    return toJSON(data)
end

local function getAppearance(player)
    local exp = meshExports()
    if not exp or not exp.getMeshAppearance then
        return {}
    end
    return exp:getMeshAppearance(player) or {}
end

local function setAppearance(player, data)
    local exp = meshExports()
    if not exp or not exp.setMeshAppearance then
        return false
    end
    return exp:setMeshAppearance(player, data, false)
end

local function variantOf(slot)
    if type(slot) == "table" then
        return tonumber(slot.tex or slot[2]) or 0
    end
    return tonumber(slot) or 0
end

local function countTattooChanges(before, after)
    before, after = before or {}, after or {}
    local bt = type(before.tattoos) == "table" and before.tattoos or {}
    local at = type(after.tattoos) == "table" and after.tattoos or {}
    local changed, seen = 0, {}
    for designName in pairs(bt) do
        seen[designName] = true
    end
    for designName in pairs(at) do
        seen[designName] = true
    end
    for designName in pairs(seen) do
        if variantOf(bt[designName]) ~= variantOf(at[designName]) then
            changed = changed + 1
        end
    end
    return changed
end

local function tryCharge(player, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then
        return true
    end
    if not sqlReady() then
        return false
    end
    if not exports.players or not exports.players.getCharacterID then
        return false
    end
    if exports.players.isLoggedIn and not exports.players:isLoggedIn(player) then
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

    local money, banco = tonumber(row.money) or 0, tonumber(row.banco) or 0
    if money + banco < amount then
        return false
    end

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

local function canOpen(player)
    local exp = meshExports()
    if not exp or not exp.shouldUseMeshForPlayer then
        return false
    end
    local ok, val = pcall(function()
        return exp:shouldUseMeshForPlayer(player)
    end)
    return ok and val == true
end

local function beginSession(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if not canOpen(player) then
        outputChatBox("[Tatuajes] Tu personaje no usa el sistema mesh civil (skins 7/9).", player, 255, 120, 80)
        return false
    end

    local snap = getAppearance(player)
    setElementData(player, SNAPSHOT_DATA, encodeAppearance(snap), false)

    local tattoos = type(snap.tattoos) == "table" and snap.tattoos or {}
    triggerClientEvent(player, "crp_mesh_tattoo_shop:open", player, {
        pricePerCategory = getTattooShopPrice(),
        tattoos = tattoos,
    })
    return true
end

function openTattooShopForPlayer(player)
    return beginSession(player)
end

local function loadMarkers()
    if type(MeshTattooShopConfig) ~= "table" then
        outputDebugString("[crp_mesh_tattoo_shop] MeshTattooShopConfig no cargó en servidor.", 1)
        return
    end
    for _, v in ipairs(MeshTattooShopConfig.markers or {}) do
        local m = createMarker(v[1], v[2], v[3], "cylinder", 2.5, 0, 0, 0, 0)
        setElementData(m, "Shop-Type", v[4] or "Estudio de tatuajes")
        setElementData(m, "crp_mesh_tattoo_shop", true)
        if v.interior ~= nil then
            setElementInterior(m, tonumber(v.interior) or 0)
        end
        if v.dimension ~= nil then
            setElementDimension(m, tonumber(v.dimension) or 0)
        end
    end
end

addEvent("crp_mesh_tattoo_shop:requestOpen", true)
addEventHandler("crp_mesh_tattoo_shop:requestOpen", root, function()
    if client ~= source then
        return
    end
    beginSession(client)
end)

addEvent("crp_mesh_tattoo_shop:apply", true)
addEventHandler("crp_mesh_tattoo_shop:apply", root, function(payload)
    if client ~= source or type(payload) ~= "table" then
        return
    end
    local exp = meshExports()
    if not exp or not exp.setMeshTattoo then
        outputChatBox("[Tatuajes] crp_mesh_character no está activo.", client, 255, 100, 100)
        return
    end
    exp:setMeshTattoo(client, payload.design, tonumber(payload.variant) or 0)
end)

addEvent("crp_mesh_tattoo_shop:cancel", true)
addEventHandler("crp_mesh_tattoo_shop:cancel", root, function()
    if client ~= source then
        return
    end
    local snap = decodeAppearance(getElementData(client, SNAPSHOT_DATA))
    setElementData(client, SNAPSHOT_DATA, false, false)
    if snap then
        setAppearance(client, snap)
    end
end)

addEvent("crp_mesh_tattoo_shop:save", true)
addEventHandler("crp_mesh_tattoo_shop:save", root, function()
    if client ~= source then
        return
    end
    if not canOpen(client) then
        return
    end

    local exp = meshExports()
    if not exp or not exp.saveMeshAppearance then
        triggerClientEvent(client, "crp_mesh_tattoo_shop:saveResult", client, false)
        return
    end

    local snap = decodeAppearance(getElementData(client, SNAPSHOT_DATA))
    local current = getAppearance(client)
    if not current then
        outputChatBox("[Tatuajes] No hay apariencia para guardar.", client, 255, 120, 80)
        triggerClientEvent(client, "crp_mesh_tattoo_shop:saveResult", client, false)
        return
    end

    local nChanged = countTattooChanges(snap, current)
    local price = getTattooShopPrice() * nChanged

    if nChanged == 0 then
        outputChatBox("[Tatuajes] No hay cambios nuevos que guardar.", client, 200, 200, 120)
        triggerClientEvent(client, "crp_mesh_tattoo_shop:saveResult", client, false)
        return
    end

    if not tryCharge(client, price) then
        outputChatBox("[Tatuajes] No tienes suficiente dinero ($" .. tostring(price) .. ").", client, 255, 100, 100)
        triggerClientEvent(client, "crp_mesh_tattoo_shop:saveResult", client, false)
        return
    end

    if exp:saveMeshAppearance(client) then
        setElementData(client, SNAPSHOT_DATA, encodeAppearance(current), false)
        outputChatBox(
            "[Tatuajes] Cambios guardados · $" .. price .. " (" .. nChanged .. " zona(s)).",
            client, 120, 200, 120
        )
        triggerClientEvent(client, "crp_mesh_tattoo_shop:saveResult", client, true)
    else
        triggerClientEvent(client, "crp_mesh_tattoo_shop:saveResult", client, false)
    end
end)

local function handleMarkerHit(hitElement, matchingDimension)
    if matchingDimension == false then
        return
    end
    if not isElement(hitElement) or getElementType(hitElement) ~= "player" then
        return
    end
    if not getElementData(source, "crp_mesh_tattoo_shop") then
        return
    end
    local label = getElementData(source, "Shop-Type") or "Estudio de tatuajes"
    triggerClientEvent(hitElement, "crp_mesh_tattoo_shop:bindE", hitElement, label)
end

local function handleMarkerLeave(hitElement, matchingDimension)
    if matchingDimension == false then
        return
    end
    if not isElement(hitElement) or getElementType(hitElement) ~= "player" then
        return
    end
    if not getElementData(source, "crp_mesh_tattoo_shop") then
        return
    end
    triggerClientEvent(hitElement, "crp_mesh_tattoo_shop:unbindE", hitElement)
end

addEventHandler("onResourceStart", resourceRoot, function()
    loadMarkers()
    if not meshExports() then
        outputDebugString("[crp_mesh_tattoo_shop] Requiere crp_mesh_character.", 2)
    end
end)

addEventHandler("onMarkerHit", root, handleMarkerHit)
addEventHandler("onMarkerLeave", root, handleMarkerLeave)
