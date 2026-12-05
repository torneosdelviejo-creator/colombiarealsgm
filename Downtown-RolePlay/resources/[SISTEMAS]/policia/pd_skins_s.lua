--[[ Armería PD/Ejército: skins Tavor/M4 + gafas GTA. ]]

local db
local cache = {} -- [playerKey] = { m4 = "", tavor = "" }
local markers = {}

local function notify(player, msg, ok)
    if not isElement(player) then return end
    if ok then
        outputChatBox("[Armería] " .. msg, player, 80, 200, 120)
    else
        outputChatBox("[Armería] " .. msg, player, 255, 90, 90)
    end
end

local function playerKey(player)
    if exports.players and exports.players.getCharacterID then
        local cid = tonumber(exports.players:getCharacterID(player))
        if cid and cid > 0 then
            return "c:" .. cid
        end
    end
    return "s:" .. tostring(getPlayerSerial(player))
end

local function inFaction(player, fac)
    return exports.factions and exports.factions.isPlayerInFaction and exports.factions:isPlayerInFaction(player, fac)
end

local function loadRow(key)
    if cache[key] then
        return cache[key]
    end
    local row = { m4 = "default", tavor = "default" }
    if db then
        local qh = dbQuery(db, "SELECT m4_skin, tavor_skin FROM pd_rifle_skins WHERE player_key = ? LIMIT 1", key)
        local rows = qh and dbPoll(qh, -1)
        if rows and rows[1] then
            row.m4 = rows[1].m4_skin or "default"
            row.tavor = rows[1].tavor_skin or "default"
        end
    end
    cache[key] = row
    return row
end

local function saveRow(key, which, skinKey)
    local row = loadRow(key)
    if which == "tavor" then
        row.tavor = skinKey
    else
        row.m4 = skinKey
    end
    cache[key] = row
    if db then
        dbExec(db, [[INSERT OR REPLACE INTO pd_rifle_skins (player_key, m4_skin, tavor_skin) VALUES (?, ?, ?)]],
            key, row.m4, row.tavor)
    end
end

local function applyToPlayer(player)
    if not isElement(player) then return end
    local row = loadRow(playerKey(player))
    if row.m4 and row.m4 ~= "default" then
        setElementData(player, PD_RIFLE.DATA_M4, row.m4, true)
    else
        removeElementData(player, PD_RIFLE.DATA_M4)
    end
    if row.tavor and row.tavor ~= "default" then
        setElementData(player, PD_RIFLE.DATA_TAVOR, row.tavor, true)
    else
        removeElementData(player, PD_RIFLE.DATA_TAVOR)
    end
    triggerClientEvent(root, "PDRifle.forceRefresh", player)
end

addEventHandler("onResourceStart", resourceRoot, function()
    db = dbConnect("sqlite", "pd_rifle_skins.db")
    if db then
        dbExec(db, [[CREATE TABLE IF NOT EXISTS pd_rifle_skins (
            player_key TEXT PRIMARY KEY,
            m4_skin TEXT NOT NULL DEFAULT 'default',
            tavor_skin TEXT NOT NULL DEFAULT 'default'
        )]])
    end
    for id, cfg in pairs(PD_RIFLE.MARKERS) do
        if cfg.enabled then
            local m = createMarker(cfg.x, cfg.y, cfg.z - 1, "cylinder", cfg.size or 1.5, 40, 90, 200, 120)
            setElementInterior(m, cfg.interior or 0)
            setElementDimension(m, cfg.dimension or 0)
            setElementData(m, "pd_armeria", id)
            markers[m] = cfg
        end
    end
    setTimer(function()
        for _, p in ipairs(getElementsByType("player")) do
            applyToPlayer(p)
        end
    end, 800, 1)
end)

addEventHandler("onMarkerHit", root, function(hit, dim)
    if getElementType(hit) ~= "player" or not dim then return end
    local cfg = markers[source]
    if not cfg then return end
    if getElementInterior(hit) ~= getElementInterior(source) then return end
    if not inFaction(hit, cfg.faction) then
        notify(hit, "Solo personal autorizado.", false)
        return
    end
    triggerClientEvent(hit, "PDRifle.open", hit, cfg.title, cfg.faction)
end)

addEventHandler("onMarkerLeave", root, function(hit, dim)
    if getElementType(hit) ~= "player" then return end
    if not markers[source] then return end
    triggerClientEvent(hit, "PDRifle.close", hit)
end)

addEvent("PDRifle.applySkin", true)
addEventHandler("PDRifle.applySkin", root, function(kind, skinKey)
    local player = client
    if not isElement(player) then return end
    kind = tostring(kind or "")
    local skin = PDRifle_byKey(skinKey)
    if kind ~= "m4" and kind ~= "tavor" then return end
    local allowed = false
    for _, cfg in pairs(PD_RIFLE.MARKERS) do
        if cfg.enabled and inFaction(player, cfg.faction) then
            allowed = true
            break
        end
    end
    if not allowed then
        notify(player, "No perteneces a esta institución.", false)
        return
    end
    saveRow(playerKey(player), kind, skin.key)
    applyToPlayer(player)
    if kind == "tavor" then
        notify(player, "Skin del Tavor: " .. skin.label, true)
    else
        notify(player, "Skin de la M4: " .. skin.label, true)
    end
end)

local GLASS_AMMO = 4

local function allowedArmory(player)
    for _, cfg in pairs(PD_RIFLE.MARKERS) do
        if cfg.enabled and inFaction(player, cfg.faction) then
            return true
        end
    end
    return false
end

local function setupGlassesWeapons()
    for _, id in ipairs({ 44, 45 }) do
        for _, skill in ipairs({ "poor", "std", "pro" }) do
            setWeaponProperty(id, skill, "maximum_clip_ammo", GLASS_AMMO)
        end
    end
end

local function refillGlasses(player, weaponId, setCurrent)
    if not isElement(player) then return end
    weaponId = tonumber(weaponId)
    if weaponId ~= 44 and weaponId ~= 45 then return end
    local slot = getSlotFromWeapon(weaponId) or 9
    if getPedWeapon(player, slot) ~= weaponId then
        giveWeapon(player, weaponId, GLASS_AMMO, setCurrent == true)
    end
    if setWeaponAmmo then
        setWeaponAmmo(player, weaponId, GLASS_AMMO, GLASS_AMMO)
    else
        giveWeapon(player, weaponId, GLASS_AMMO, setCurrent == true)
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    setupGlassesWeapons()
end)

addEventHandler("onPlayerWeaponFire", root, function(weapon)
    if weapon ~= 44 and weapon ~= 45 then return end
    if tonumber(getElementData(source, "pd:gafas")) ~= weapon then return end
    refillGlasses(source, weapon, false)
end)

setTimer(function()
    for _, player in ipairs(getElementsByType("player")) do
        local want = tonumber(getElementData(player, "pd:gafas"))
        if want == 44 or want == 45 then
            local slot = getSlotFromWeapon(want) or 9
            local have = getPedWeapon(player, slot)
            local ammo = getPedTotalAmmo(player, slot) or 0
            if have ~= want or ammo < GLASS_AMMO then
                refillGlasses(player, want, false)
            end
        end
    end
end, 700, 0)

addEvent("PDRifle.claim", true)
addEventHandler("PDRifle.claim", root, function(kind)
    local player = client
    if not isElement(player) then return end
    if not allowedArmory(player) then
        notify(player, "No perteneces a esta institución.", false)
        return
    end
    kind = tostring(kind or "")
    if kind == "tavor" then
        if not exports.items or not exports.items.givePoliceTavor then
            notify(player, "El sistema del Tavor no está disponible.", false)
            return
        end
        local ok, msg = exports.items:givePoliceTavor(player)
        notify(player, msg or (ok and "Listo." or "No se pudo reclamar."), ok and true or false)
    elseif kind == "ammo" then
        if not exports.items or not exports.items.givePoliceTavorAmmo then
            notify(player, "El sistema de munición no está disponible.", false)
            return
        end
        local ok, msg = exports.items:givePoliceTavorAmmo(player, 2)
        notify(player, msg or (ok and "Listo." or "No se pudo reclamar."), ok and true or false)
    end
end)

addEvent("PDRifle.glasses", true)
addEventHandler("PDRifle.glasses", root, function(weaponId)
    local player = client
    if not isElement(player) then return end
    if not allowedArmory(player) then
        notify(player, "No perteneces a esta institución.", false)
        return
    end
    weaponId = tonumber(weaponId)
    if weaponId == 0 then
        takeWeapon(player, 44)
        takeWeapon(player, 45)
        removeElementData(player, "pd:gafas")
        notify(player, "Te quitaste las gafas.", true)
        return
    end
    if weaponId ~= 44 and weaponId ~= 45 then return end
    takeWeapon(player, 44)
    takeWeapon(player, 45)
    setElementData(player, "pd:gafas", weaponId, true)
    refillGlasses(player, weaponId, true)
    setTimer(function()
        refillGlasses(player, weaponId, false)
    end, 120, 1)
    local name = weaponId == 44 and "Gafas nocturnas" or "Gafas infrarrojas"
    notify(player, "Te colocaste las " .. name:lower() .. ". No se gastan ni se guardan al sacar un arma.", true)
end)

local function restore(player)
    if isElement(player) then
        applyToPlayer(player)
    end
end

addEventHandler("onPlayerSpawn", root, function()
    restore(source)
end)

addEvent("onCharacterLogin", true)
addEventHandler("onCharacterLogin", root, function()
    restore(source)
end)
