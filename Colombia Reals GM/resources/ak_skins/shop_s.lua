--[[
    Taller de skins AK — servidor
    Marker, compra, producción, alerta PD/Ejército (fac 1 y 13).
]]

local shopMarker
local producing = {} -- [player] = { skinKey, endAt, timer, price }
local ownedCache = {} -- [playerKey] = { [skinKey] = true }
local gpsBlips = {}
local buyLock = {} -- [player] = tick

local function notify(player, title, msg, typ)
    if not isElement(player) then return end
    local res = getResourceFromName("crp_notify")
    if not res or getResourceState(res) ~= "running" or not exports.crp_notify then
        outputChatBox(("[%s] %s"):format(title, msg), player, 220, 200, 40)
        return
    end
    pcall(function()
        if typ == "error" and exports.crp_notify.AddError then
            exports.crp_notify:AddError(player, title, msg)
        elseif typ == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(player, title, msg)
        else
            exports.crp_notify:AddInfo(player, title, msg)
        end
    end)
end

local function validPlayer(player)
    return isElement(player) and getElementType(player) == "player" and not isPedDead(player)
end

local function playerHasRifle(player)
    if not validPlayer(player) then
        return false
    end
    local w = getPedWeapon(player)
    local w5 = getPedWeapon(player, 5)
    return w == AKSKIN.WEAPON_ID or w == AKSKIN.WEAPON_M4
        or w5 == AKSKIN.WEAPON_ID or w5 == AKSKIN.WEAPON_M4
end

local function markerPos()
    local m = Config.marker
    return m.x, m.y, m.z + 1, m.interior or 0, m.dimension or 0
end

local function playerAtShop(player, maxDist, allowVehicle)
    if not validPlayer(player) then
        return false
    end
    local mx, my, mz, mi, md = markerPos()
    if getElementInterior(player) ~= mi or getElementDimension(player) ~= md then
        return false
    end
    if not allowVehicle and isPedInVehicle(player) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    return getDistanceBetweenPoints3D(px, py, pz, mx, my, mz) <= (maxDist or ((Config.marker.size or 1.6) + 2.2))
end

local function inShopMarker(player)
    return playerAtShop(player, (Config.marker.size or 1.6) + 2.2, false)
end

local function inProdRange(player)
    local maxDist = (Config.production and tonumber(Config.production.maxDistance)) or 20
    return playerAtShop(player, maxDist, true)
end

local function getMoney(player)
    if exports.players and exports.players.getMoney then
        return tonumber(exports.players:getMoney(player)) or 0
    end
    return 0
end

local function takeMoney(player, amount)
    if exports.players and exports.players.takeMoney then
        return exports.players:takeMoney(player, amount)
    end
    return false
end

local function giveMoney(player, amount)
    if exports.players and exports.players.giveMoney then
        return exports.players:giveMoney(player, amount)
    end
    return false
end

local function loadOwned(key)
    if ownedCache[key] then
        return ownedCache[key]
    end
    local set = {}
    if db and key then
        local qh = dbQuery(db, "SELECT skin_key FROM player_ak_owned WHERE player_key = ?", key)
        local rows = qh and dbPoll(qh, -1)
        if rows then
            for i = 1, #rows do
                if rows[i].skin_key then
                    set[rows[i].skin_key] = true
                end
            end
        end
    end
    ownedCache[key] = set
    return set
end

function AKSkin_playerOwns(player, skinKey)
    if not skinKey or skinKey == "default" then
        return true
    end
    local key = playerKey(player)
    if not key then
        return false
    end
    return loadOwned(key)[skinKey] == true
end

local function addOwned(player, skinKey)
    local key = playerKey(player)
    if not key or not skinKey then
        return
    end
    local set = loadOwned(key)
    set[skinKey] = true
    if db then
        dbExec(db, "INSERT OR IGNORE INTO player_ak_owned (player_key, skin_key) VALUES (?, ?)", key, skinKey)
    end
end

local function ownedList(player)
    local key = playerKey(player)
    local list = { "default" }
    if not key then
        return list
    end
    local set = loadOwned(key)
    for i = 1, #AKSKIN.SKINS do
        if set[AKSKIN.SKINS[i].key] then
            list[#list + 1] = AKSKIN.SKINS[i].key
        end
    end
    return list
end

local function clearGps(player)
    local list = gpsBlips[player]
    if list then
        for i = 1, #list do
            if isElement(list[i]) then
                destroyElement(list[i])
            end
        end
    end
    gpsBlips[player] = nil
end

local function alertPolice(player, skin, useGps)
    local fRes = getResourceFromName("factions")
    if not fRes or getResourceState(fRes) ~= "running" or not exports.factions then
        return
    end
    local name = getPlayerName(player):gsub("_", " ")
    local msg = ("Taller ilegal de armas: %s está produciendo una skin de AK (%s)."):format(
        name, skin.label or skin.key
    )
    local ids = (Config.police and Config.police.factionIds) or { 1, 13 }
    if exports.factions.sendMessageToFaction then
        for i = 1, #ids do
            pcall(function()
                exports.factions:sendMessageToFaction(ids[i], "[ALERTA] " .. msg, 255, 80, 80)
            end)
        end
    end
    clearGps(player)
    if not useGps then
        return
    end
    gpsBlips[player] = {}
    local c = (Config.police and Config.police.gpsColor) or { 255, 40, 40 }
    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p) and p ~= player then
            local en = false
            if exports.factions.isPlayerInFaction then
                for i = 1, #ids do
                    local ok, res = pcall(function()
                        return exports.factions:isPlayerInFaction(p, ids[i])
                    end)
                    if ok and res then
                        en = true
                        break
                    end
                end
            end
            if en then
                notify(p, "Alerta", msg, "error")
                local blip = createBlipAttachedTo(
                    player,
                    (Config.police and Config.police.gpsIcon) or 50,
                    2, c[1], c[2], c[3], 255, 0, 220, p
                )
                if isElement(blip) then
                    gpsBlips[player][#gpsBlips[player] + 1] = blip
                end
            end
        end
    end
    local gpsMs = math.max(
        AKSkin_productionMs(skin),
        (Config.police and tonumber(Config.police.gpsDurationMs)) or 120000
    )
    setTimer(function(pl)
        clearGps(pl)
    end, gpsMs, 1, player)
end

local function finishProduction(player, st, cancelled)
    if not st then
        return
    end
    if isTimer(st.timer) then
        killTimer(st.timer)
    end
    producing[player] = nil
    clearGps(player)
    if cancelled then
        if isElement(player) then
            triggerClientEvent(player, "AKSkin.prodCancel", player)
            local msg = "Producción cancelada. No se cobró nada."
            if cancelled == "distance" then
                msg = "Te alejaste más de 20m del taller. No se cobró nada."
            elseif cancelled == "death" then
                msg = "Moriste. Producción cancelada. No se cobró nada."
            end
            notify(player, "Taller AK", msg, "error")
        end
        return
    end
    if not validPlayer(player) or not inProdRange(player) then
        if isElement(player) then
            triggerClientEvent(player, "AKSkin.prodCancel", player)
            notify(player, "Taller AK", "Te alejaste del taller. No se cobró nada.", "error")
        end
        return
    end
    local skin = AKSkin_byKey(st.skinKey)
    if not skin or skin.id == 0 then
        if isElement(player) then
            triggerClientEvent(player, "AKSkin.prodCancel", player)
            notify(player, "Taller AK", "Skin inválida. No se cobró nada.", "error")
        end
        return
    end
    if AKSkin_playerOwns(player, skin.key) then
        triggerClientEvent(player, "AKSkin.prodCancel", player)
        return
    end
    local price = tonumber(st.price) or tonumber(skin.price) or 0
    if price < 100000000 then
        price = 100000000
    end
    if getMoney(player) < price then
        triggerClientEvent(player, "AKSkin.prodCancel", player)
        notify(player, "Taller AK", "No tienes el dinero. No se entregó la skin.", "error")
        return
    end
    if not takeMoney(player, price) then
        triggerClientEvent(player, "AKSkin.prodCancel", player)
        notify(player, "Taller AK", "No se pudo cobrar. No se entregó la skin.", "error")
        return
    end
    addOwned(player, skin.key)
    local key = playerKey(player)
    local useM4 = st.weap == "m4" or getPedWeapon(player) == AKSKIN.WEAPON_M4
    if useM4 then
        if key then saveM4Skin(key, skin.key) end
        applyToPlayerM4(player, skin.key, true)
    else
        if key then saveSkin(key, skin.key) end
        applyToPlayer(player, skin.key, true)
    end
    triggerClientEvent(player, "AKSkin.prodDone", player, skin.key)
    notify(player, "Taller AK", "Skin lista: " .. (skin.label or skin.key), "success")
end

local function createShopMarker()
    if isElement(shopMarker) then
        destroyElement(shopMarker)
    end
    local m = Config.marker
    shopMarker = createMarker(
        m.x, m.y, m.z,
        "cylinder", m.size or 1.6,
        m.color[1], m.color[2], m.color[3], m.color[4]
    )
    setElementInterior(shopMarker, m.interior or 0)
    setElementDimension(shopMarker, m.dimension or 0)

    addEventHandler("onMarkerHit", shopMarker, function(el, matching)
        if not matching or getElementType(el) ~= "player" or isPedInVehicle(el) then
            return
        end
        if client then
            return
        end
        if producing[el] then
            notify(el, "Taller AK", "Tu skin se está produciendo. Espera a que termine.", "info")
            return
        end
        triggerClientEvent(el, "AKSkin.shopOpen", el, ownedList(el), getMoney(el))
    end)

    addEventHandler("onMarkerLeave", shopMarker, function(el, matching)
        if getElementType(el) == "player" then
            triggerClientEvent(el, "AKSkin.shopClose", el, false)
        end
    end)
end

addEventHandler("onResourceStart", resourceRoot, function()
    if db then
        dbExec(db, [[
            CREATE TABLE IF NOT EXISTS player_ak_owned (
                player_key TEXT NOT NULL,
                skin_key TEXT NOT NULL,
                PRIMARY KEY (player_key, skin_key)
            )
        ]])
    end
    createShopMarker()
end)

addEvent("AKSkin.shopBuy", true)
addEventHandler("AKSkin.shopBuy", root, function(skinArg, weap)
    local player = client
    if not validPlayer(player) or player ~= source then
        return
    end
    local now = getTickCount()
    if buyLock[player] and (now - buyLock[player]) < 800 then
        return
    end
    buyLock[player] = now
    if producing[player] then
        notify(player, "Taller AK", "Ya tienes una producción en curso.", "error")
        return
    end
    if not inShopMarker(player) then
        notify(player, "Taller AK", "Debes estar en el taller.", "error")
        return
    end
    if not playerHasRifle(player) then
        notify(player, "Taller AK", "Necesitas un AK-47 o M4 para pintar la skin.", "error")
        return
    end
    if type(skinArg) ~= "string" and type(skinArg) ~= "number" then
        return
    end
    local skin = AKSkin_resolve(skinArg)
    if not skin or skin.id == 0 then
        notify(player, "Taller AK", "Skin inválida.", "error")
        return
    end
    if AKSkin_playerOwns(player, skin.key) then
        if weap == "m4" then
            local key = playerKey(player)
            if key then saveM4Skin(key, skin.key) end
            applyToPlayerM4(player, skin.key, true)
        else
            local key = playerKey(player)
            if key then saveSkin(key, skin.key) end
            applyToPlayer(player, skin.key, true)
        end
        notify(player, "Taller AK", "Skin equipada: " .. skin.label, "success")
        triggerClientEvent(player, "AKSkin.shopOwnedApply", player, skin.key)
        return
    end
    local price = tonumber(skin.price) or 0
    if price < 100000000 then
        price = 100000000
    end
    if getMoney(player) < price then
        notify(player, "Taller AK", "Necesitas $" .. AKSkin_formatMoney(price) .. ".", "error")
        return
    end

    local ms = AKSkin_productionMs(skin)
    local alert = AKSkin_alertCfg(skin)
    local doAlert = (tonumber(alert.chance) or 0) >= 1
        or ((tonumber(alert.chance) or 0) > 0 and math.random() <= alert.chance)
    if doAlert then
        alertPolice(player, skin, alert.gps == true)
    end

    local st = { skinKey = skin.key, price = price, weap = weap }
    st.timer = setTimer(function(pl)
        local cur = producing[pl]
        if cur then
            finishProduction(pl, cur, false)
        end
    end, ms, 1, player)
    producing[player] = st
    triggerClientEvent(player, "AKSkin.prodStart", player, skin.key, ms, price, skin.label)
    notify(player, "Taller AK", ("Produciendo %s · %ds. No te alejes más de 20m."):format(skin.label, math.ceil(ms / 1000)), "info")
end)

addEvent("AKSkin.shopEquip", true)
addEventHandler("AKSkin.shopEquip", root, function(skinArg, weap)
    local player = client
    if not validPlayer(player) or player ~= source then
        return
    end
    if not inShopMarker(player) then
        notify(player, "Taller AK", "Debes estar en el taller.", "error")
        return
    end
    local skin = AKSkin_resolve(skinArg)
    if not skin then
        notify(player, "Taller AK", "Skin inválida.", "error")
        return
    end
    if skin.id ~= 0 and not AKSkin_playerOwns(player, skin.key) then
        notify(player, "Taller AK", "Esa skin no está en tu casillero.", "error")
        return
    end
    local key = playerKey(player)
    if weap == "m4" then
        if key then saveM4Skin(key, skin.key) end
        applyToPlayerM4(player, skin.key, true)
    else
        if key then saveSkin(key, skin.key) end
        applyToPlayer(player, skin.key, true)
    end
    notify(player, "Taller AK", "Skin equipada: " .. (skin.label or skin.key), "success")
end)

addEventHandler("onPlayerQuit", root, function()
    buyLock[source] = nil
    local st = producing[source]
    if st then
        finishProduction(source, st, true)
    end
    clearGps(source)
end)

addEventHandler("onCharacterLogout", root, function()
    local st = producing[source]
    if st then
        finishProduction(source, st, true)
    end
end)

addEventHandler("onPlayerWasted", root, function()
    local st = producing[source]
    if st then
        finishProduction(source, st, "death")
    end
end)

setTimer(function()
    for player, st in pairs(producing) do
        if not isElement(player) or not inProdRange(player) then
            finishProduction(player, st, "distance")
        end
    end
end, 1000, 0)

local function playerOwnsWeapon(player, weaponId)
    if not validPlayer(player) then
        return false
    end
    if getPedWeapon(player) == weaponId then
        return true
    end
    for slot = 0, 12 do
        if getPedWeapon(player, slot) == weaponId then
            return true
        end
    end
    return false
end

local function catalogRows()
    local function row(key, extra)
        extra = extra or {}
        extra.key = key
        extra.img = AKSkin_previewAbs(key, "ak")
        extra.imgM4 = AKSkin_previewAbs(key, "m4")
        return extra
    end
    local rows = {
        row("default", {
            id = 0,
            label = "Original",
            listName = "ORIGINAL",
            exclusivity = "comun",
            category = "clasico",
            desc = "El acabado original de fábrica.",
            price = 0,
        }),
    }
    local skins = (AKSKIN and AKSKIN.SKINS) or {}
    for i = 1, #skins do
        local s = skins[i]
        rows[#rows + 1] = row(s.key, {
            id = s.id,
            label = s.label,
            listName = s.listName,
            exclusivity = s.exclusivity,
            category = s.category,
            desc = s.desc,
            season = s.season,
            price = tonumber(s.price) or 0,
        })
    end
    return rows
end

local function buildPanelPayload(player)
    return {
        owned = ownedList(player),
        catalog = catalogRows(),
        money = getMoney(player),
        weapons = {
            ak = {
                id = AKSKIN.WEAPON_ID,
                name = "AK-47",
                has = playerOwnsWeapon(player, AKSKIN.WEAPON_ID),
                equipped = getPlayerAkSkin(player),
            },
            m4 = {
                id = AKSKIN.WEAPON_M4,
                name = "M4",
                has = playerOwnsWeapon(player, AKSKIN.WEAPON_M4),
                equipped = getPlayerM4Skin(player),
            },
        },
    }
end

local function sendPanelData(player)
    if not isElement(player) then
        return
    end
    local payload = buildPanelPayload(player)
    triggerClientEvent(player, "AKSkin.panelData", player, payload)
    triggerClientEvent(player, "PanelAyuda:camuflajeData", player, payload)
end

function AKSkin_getPanelData(player)
    if not isElement(player) then
        return false
    end
    local ok, data = pcall(buildPanelPayload, player)
    if ok and type(data) == "table" then
        return data
    end
    return false
end

function AKSkin_equipFromPanel(player, weap, skinArg)
    if not validPlayer(player) then
        return false
    end
    weap = (tostring(weap or "ak") == "m4") and "m4" or "ak"
    local weaponId = (weap == "m4") and AKSKIN.WEAPON_M4 or AKSKIN.WEAPON_ID
    local weaponName = (weap == "m4") and "M4" or "AK-47"
    if not playerOwnsWeapon(player, weaponId) then
        notify(player, "Camuflajes", "No tienes " .. weaponName .. " en tu propiedad.", "error")
        sendPanelData(player)
        return false
    end
    local skin = AKSkin_resolve(skinArg)
    if not skin then
        notify(player, "Camuflajes", "Camuflaje inválido.", "error")
        return false
    end
    if skin.id ~= 0 and not AKSkin_playerOwns(player, skin.key) then
        notify(player, "Camuflajes", "No tienes este camuflaje.", "error")
        sendPanelData(player)
        return false
    end
    local key = playerKey(player)
    if weap == "m4" then
        if key then saveM4Skin(key, skin.key) end
        applyToPlayerM4(player, skin.key, true)
    else
        if key then saveSkin(key, skin.key) end
        applyToPlayer(player, skin.key, true)
    end
    notify(player, "Camuflajes", "Equipado en " .. weaponName .. ": " .. (skin.label or skin.key), "success")
    sendPanelData(player)
    return true
end

function AKSkin_buyFromPanel(player, weap, skinArg)
    if not validPlayer(player) then
        return false
    end
    weap = (tostring(weap or "ak") == "m4") and "m4" or "ak"
    local weaponId = (weap == "m4") and AKSKIN.WEAPON_M4 or AKSKIN.WEAPON_ID
    local weaponName = (weap == "m4") and "M4" or "AK-47"
    if not playerOwnsWeapon(player, weaponId) then
        notify(player, "Tienda", "No tienes " .. weaponName .. " en tu propiedad.", "error")
        sendPanelData(player)
        return false
    end
    local skin = AKSkin_resolve(skinArg)
    if not skin or skin.id == 0 then
        notify(player, "Tienda", "Camuflaje inválido.", "error")
        return false
    end
    if AKSkin_playerOwns(player, skin.key) then
        return AKSkin_equipFromPanel(player, weap, skin.key)
    end
    local price = tonumber(skin.price) or 0
    if price < 100000000 then
        price = 100000000
    end
    if getMoney(player) < price then
        notify(player, "Tienda", "Necesitas $" .. AKSkin_formatMoney(price) .. ".", "error")
        sendPanelData(player)
        return false
    end
    if not takeMoney(player, price) then
        notify(player, "Tienda", "No se pudo cobrar.", "error")
        sendPanelData(player)
        return false
    end
    addOwned(player, skin.key)
    local key = playerKey(player)
    if weap == "m4" then
        if key then saveM4Skin(key, skin.key) end
        applyToPlayerM4(player, skin.key, true)
    else
        if key then saveSkin(key, skin.key) end
        applyToPlayer(player, skin.key, true)
    end
    notify(player, "Tienda", "Compraste y equipaste: " .. (skin.label or skin.key), "success")
    sendPanelData(player)
    return true
end
