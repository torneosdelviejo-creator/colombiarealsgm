--[[
    Logros semanales F3 — servidor.
    Eventos registrados arriba (anti-cheat: no triggerServerEvent sin addEvent).
]]

addEvent("f3logros:progress", false)
addEvent("f3logros:request", true)
addEvent("f3logros:claim", true)
addEvent("f3logros:claimAll", true)

local FACTION_POOL = 0 -- characterID 0 = progreso compartido de la faccion

local function forEachFactionOnline(factionId, fn)
    factionId = tonumber(factionId)
    if not factionId then return end
    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p) and exports.factions and exports.factions.isPlayerInFaction then
            local ok, inFac = pcall(function()
                return exports.factions:isPlayerInFaction(p, factionId)
            end)
            if ok and inFac then
                fn(p)
            end
        end
    end
end

local function notify(player, kind, title, msg)
    if not isElement(player) then return end
    if exports.crp_notify then
        if kind == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(player, title, msg)
            return
        end
        if exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(player, title, msg)
            return
        end
    end
    outputChatBox("[" .. tostring(title) .. "] " .. tostring(msg), player, 80, 220, 120)
end

local function rebuildActIndex()
    actIndex = {}
    if not F3LogrosSettings or not F3LogrosSettings.acts then return end
    for i = 1, #F3LogrosSettings.acts do
        local a = F3LogrosSettings.acts[i]
        actIndex[a.id] = a
    end
end

-- Semana lunes 00:00 Colombia (UTC-5)
local function getWeekIdAndReset()
    local rt = getRealTime()
    local ts = tonumber(rt.timestamp) or 0
    local col = ts - (5 * 3600)
    local t = getRealTime(col)
    local wday = tonumber(t.weekday) or 0 -- 0 = domingo
    local daysFromMon = (wday + 6) % 7
    local mondayTs = col - (daysFromMon * 86400)
    local midnight = mondayTs - ((t.hour or 0) * 3600) - ((t.minute or 0) * 60) - (t.second or 0)
    local weekEnd = midnight + (7 * 86400)
    local resetIn = math.max(0, weekEnd - col)
    local m = getRealTime(midnight)
    local y = (m.year or 0) + 1900
    local weekNum = math.floor(((m.yearday or 0) ) / 7) + 1
    local weekId = string.format("%d-W%02d", y, weekNum)
    return weekId, resetIn, weekNum
end

local function openDB()
    if logrosDB then return logrosDB end
    logrosDB = dbConnect("sqlite", "f3_logros.db")
    if not logrosDB then
        outputDebugString("[interfaz-f3] No se pudo abrir f3_logros.db", 1)
        return nil
    end
    dbExec(logrosDB, [[
        CREATE TABLE IF NOT EXISTS f3_logros_week (
            characterID INTEGER NOT NULL,
            factionID INTEGER NOT NULL,
            weekId TEXT NOT NULL,
            actId TEXT NOT NULL,
            progress INTEGER DEFAULT 0,
            claimed INTEGER DEFAULT 0,
            PRIMARY KEY (characterID, factionID, weekId, actId)
        )
    ]])
    dbExec(logrosDB, [[
        CREATE TABLE IF NOT EXISTS f3_logros_rank (
            characterID INTEGER PRIMARY KEY,
            xp INTEGER DEFAULT 0,
            level INTEGER DEFAULT 1
        )
    ]])
    return logrosDB
end

local function getCharId(player)
    if not exports.players or not exports.players.getCharacterID then return nil end
    return tonumber(exports.players:getCharacterID(player))
end

local function getFactionType(fid)
    fid = tonumber(fid)
    if not fid or not exports.factions or not exports.factions.getFactionTipe then
        return false
    end
    return tonumber(exports.factions:getFactionTipe(fid))
end

local function isFactionAllowed(fid)
    return F3LogrosSettings and F3LogrosSettings.isTypeAllowed(getFactionType(fid))
end

local function resolveIlegalFaction(player, preferredId)
    preferredId = tonumber(preferredId)
    if preferredId and isFactionAllowed(preferredId) then
        if exports.factions and exports.factions.isPlayerInFaction then
            if exports.factions:isPlayerInFaction(player, preferredId) then
                return preferredId
            end
        end
    end
    if not exports.factions or not exports.factions.getPlayerFactions then
        return nil
    end
    local facs = exports.factions:getPlayerFactions(player) or {}
    for i = 1, #facs do
        local fid = tonumber(facs[i])
        if fid and isFactionAllowed(fid) then
            return fid
        end
    end
    return nil
end

local function getRankRow(charId)
    local db = openDB()
    if not db then return { xp = 0, level = 1 } end
    local qh = dbQuery(db, "SELECT xp, level FROM f3_logros_rank WHERE characterID = ?", charId)
    local rows = dbPoll(qh, -1)
    if rows and rows[1] then
        return {
            xp = tonumber(rows[1].xp) or 0,
            level = math.max(1, tonumber(rows[1].level) or 1),
        }
    end
    return { xp = 0, level = 1 }
end

local function xpNeedFor(level)
    if F3LogrosSettings and F3LogrosSettings.xpForLevel then
        return math.max(1, tonumber(F3LogrosSettings.xpForLevel(level)) or 160)
    end
    return 80 + (level * 20)
end

local function giveItemReward(player, itemDef)
    if not itemDef or not exports.items or not exports.items.give then return end
    local item = tonumber(itemDef.item)
    if not item then return end
    local qty = math.max(1, tonumber(itemDef.qty) or 1)
    local val = itemDef.val
    if val == nil then val = 1 end
    local name = itemDef.name
    local value2 = itemDef.value2
    if item == 36 or item == 133 then
        exports.items:give(player, item, val)
        return
    end
    for _ = 1, qty do
        exports.items:give(player, item, val, name, value2)
    end
end

local function giveRewardBundle(player, bundle)
    if not bundle then return end
    local money = tonumber(bundle.money) or 0
    if money > 0 and exports.players and exports.players.giveMoney then
        exports.players:giveMoney(player, money)
    end
    if type(bundle.items) == "table" then
        for i = 1, #bundle.items do
            giveItemReward(player, bundle.items[i])
        end
    end
end

local function addXP(player, charId, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return getRankRow(charId) end
    local db = openDB()
    local row = getRankRow(charId)
    local xp = row.xp + amount
    local level = row.level
    local leveled = {}
    local guard = 0
    while guard < 40 do
        local need = xpNeedFor(level)
        if xp < need then break end
        xp = xp - need
        level = level + 1
        leveled[#leveled + 1] = level
        guard = guard + 1
    end
    if db then
        dbExec(db, "INSERT OR REPLACE INTO f3_logros_rank (characterID, xp, level) VALUES (?, ?, ?)", charId, xp, level)
    end
    for i = 1, #leveled do
        local newLv = leveled[i]
        local title = F3LogrosSettings.getRankTitle(newLv)
        notify(player, "success", "Logros", "Subiste a nivel " .. newLv .. " · " .. title)
        local lr = F3LogrosSettings.levelRewards and F3LogrosSettings.levelRewards[newLv]
        if lr then
            giveRewardBundle(player, lr)
            notify(player, "success", "Logros", "Recompensa de nivel " .. newLv .. " entregada.")
        end
    end
    return { xp = xp, level = level }
end

local function getWeekProgress(charId, factionId, weekId)
    local map = {}
    local db = openDB()
    if not db then return map end
    local qh = dbQuery(db, "SELECT actId, progress FROM f3_logros_week WHERE characterID = ? AND factionID = ? AND weekId = ?", FACTION_POOL, factionId, weekId)
    local rows = dbPoll(qh, -1) or {}
    for i = 1, #rows do
        local r = rows[i]
        map[tostring(r.actId)] = {
            progress = tonumber(r.progress) or 0,
            claimed = false,
        }
    end
    local qh2 = dbQuery(db, "SELECT actId, claimed FROM f3_logros_week WHERE characterID = ? AND factionID = ? AND weekId = ?", charId, factionId, weekId)
    local claims = dbPoll(qh2, -1) or {}
    for i = 1, #claims do
        local r = claims[i]
        local id = tostring(r.actId)
        map[id] = map[id] or { progress = 0, claimed = false }
        map[id].claimed = (tonumber(r.claimed) or 0) > 0
    end
    return map
end

local function formatMoney(n)
    n = math.floor(tonumber(n) or 0)
    local s = tostring(n)
    local k
    while true do
        s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then break end
    end
    return s
end

local function buildPayload(player, factionId)
    factionId = resolveIlegalFaction(player, factionId)
    if not factionId then
        return { enabled = false }
    end
    local charId = getCharId(player)
    if not charId then
        return { enabled = false }
    end
    local weekId, resetIn, weekNum = getWeekIdAndReset()
    local progressMap = getWeekProgress(charId, factionId, weekId)
    local rank = getRankRow(charId)
    local need = xpNeedFor(rank.level)
    local actsOut = {}
    local completed = 0
    local pending = 0
    local weeklyPoints = 0
    local acts = F3LogrosSettings.acts or {}
    for i = 1, #acts do
        local def = acts[i]
        local st = progressMap[def.id] or { progress = 0, claimed = false }
        local prog = math.min(tonumber(st.progress) or 0, tonumber(def.goal) or 1)
        local goal = tonumber(def.goal) or 1
        local done = prog >= goal
        if done then completed = completed + 1 end
        if done and not st.claimed then pending = pending + 1 end
        weeklyPoints = weeklyPoints + prog
        local itemLabels = {}
        if type(def.items) == "table" then
            for j = 1, #def.items do
                local it = def.items[j]
                local qty = tonumber(it.qty) or 1
                local label = it.name or ("Item " .. tostring(it.item))
                if it.item == 36 or it.item == 133 then
                    itemLabels[#itemLabels + 1] = "$" .. formatMoney(it.val or 0) .. " sucio"
                elseif qty > 1 then
                    itemLabels[#itemLabels + 1] = qty .. "x " .. label
                else
                    itemLabels[#itemLabels + 1] = label
                end
            end
        end
        actsOut[#actsOut + 1] = {
            id = def.id,
            name = def.name,
            desc = def.desc,
            goal = goal,
            progress = prog,
            claimed = st.claimed and true or false,
            money = tonumber(def.money) or 0,
            items = itemLabels,
            xp = tonumber(def.xp) or 0,
        }
    end

    local members = {}
    local online = 0
    if exports.sql then
        local result = exports.sql:query_assoc("SELECT c.characterName FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. factionId)
        if result then
            for _, row in ipairs(result) do
                if row.characterName then
                    members[#members + 1] = row.characterName
                    local ply = getPlayerFromName(tostring(row.characterName):gsub(" ", "_"))
                    if ply and exports.players and exports.players.isLoggedIn and exports.players:isLoggedIn(ply) then
                        online = online + 1
                    end
                end
            end
        end
    end

    local name = "Organizacion"
    local tag = ""
    if exports.factions then
        if exports.factions.getFactionName then
            local n = exports.factions:getFactionName(factionId)
            if type(n) == "string" and n ~= "" then name = n end
        end
        if exports.factions.getFactionTag then
            local t = exports.factions:getFactionTag(factionId)
            if type(t) == "string" then tag = t end
        end
    end

    local reputation = (rank.level - 1) * 40 + math.floor((rank.xp / math.max(1, need)) * 40)
    local boost = math.max(1, math.floor(rank.level / 2))

    return {
        enabled = true,
        factionId = factionId,
        factionName = name,
        factionTag = tag,
        factionType = getFactionType(factionId),
        weekId = weekId,
        weekNum = weekNum,
        resetIn = resetIn,
        membersOnline = online,
        membersTotal = #members,
        level = rank.level,
        xp = rank.xp,
        xpNeed = need,
        rankTitle = F3LogrosSettings.getRankTitle(rank.level),
        reputation = reputation,
        boost = boost,
        completed = completed,
        total = #acts,
        pendingClaims = pending,
        weeklyPoints = weeklyPoints,
        lore = F3LogrosSettings.lore,
        acts = actsOut,
    }
end

local function pushToPlayer(player, factionId)
    if not isElement(player) then return end
    triggerClientEvent(player, "f3logros:sync", player, buildPayload(player, factionId))
end

function F3Logros_isEnabledForFaction(factionId)
    return isFactionAllowed(factionId)
end

function addIllegalProgress(player, actId, amount)
    if not isElement(player) or getElementType(player) ~= "player" then return false end
    actId = tostring(actId or "")
    amount = math.max(1, tonumber(amount) or 1)
    rebuildActIndex()
    local def = actIndex[actId]
    if not def then return false end
    local factionId = resolveIlegalFaction(player)
    if not factionId then return false end
    local charId = getCharId(player)
    if not charId then return false end
    local db = openDB()
    if not db then return false end
    local weekId = getWeekIdAndReset()
    local qh = dbQuery(db, "SELECT progress FROM f3_logros_week WHERE characterID = ? AND factionID = ? AND weekId = ? AND actId = ?", FACTION_POOL, factionId, weekId, actId)
    local rows = dbPoll(qh, -1)
    local prev = 0
    if rows and rows[1] then
        prev = tonumber(rows[1].progress) or 0
    end
    local goal = tonumber(def.goal) or 1
    local nxt = prev + amount
    if nxt > goal then nxt = goal end
    dbExec(db, "INSERT OR REPLACE INTO f3_logros_week (characterID, factionID, weekId, actId, progress, claimed) VALUES (?, ?, ?, ?, ?, 0)",
        FACTION_POOL, factionId, weekId, actId, nxt)

    local xpGain = (F3LogrosSettings.xpPerAct or 0) * amount
    if prev < goal and nxt >= goal then
        xpGain = xpGain + (tonumber(def.xp) or 0)
        notify(player, "success", "Logros", "La organizacion completo: " .. tostring(def.name) .. ". Todos los miembros pueden reclamar en F3.")
        forEachFactionOnline(factionId, function(p)
            if p ~= player then
                notify(p, "success", "Logros", "La faccion completo: " .. tostring(def.name) .. ". Reclama en F3 > Logros.")
            end
            pushToPlayer(p, factionId)
        end)
    else
        forEachFactionOnline(factionId, function(p)
            pushToPlayer(p, factionId)
        end)
    end
    if xpGain > 0 then
        addXP(player, charId, xpGain)
    end
    return true
end

addEventHandler("f3logros:progress", root, function(actId, amount)
    local player = source
    if not isElement(player) or getElementType(player) ~= "player" then return end
    addIllegalProgress(player, actId, amount)
end)

addEventHandler("f3logros:request", root, function(factionId)
    if client ~= source then return end
    pushToPlayer(client, factionId)
end)

local function claimAct(player, actId)
    actId = tostring(actId or "")
    rebuildActIndex()
    local def = actIndex[actId]
    if not def then return false, "Logro invalido." end
    local factionId = resolveIlegalFaction(player)
    if not factionId then return false, "Solo facciones ilegales." end
    local charId = getCharId(player)
    if not charId then return false, "Personaje invalido." end
    local db = openDB()
    if not db then return false, "Error interno." end
    local weekId = getWeekIdAndReset()
    local qhFac = dbQuery(db, "SELECT progress FROM f3_logros_week WHERE characterID = ? AND factionID = ? AND weekId = ? AND actId = ?", FACTION_POOL, factionId, weekId, actId)
    local facRows = dbPoll(qhFac, -1)
    local prog = 0
    if facRows and facRows[1] then
        prog = tonumber(facRows[1].progress) or 0
    end
    local goal = tonumber(def.goal) or 1
    if prog < goal then
        return false, "La faccion todavia no completa la meta (" .. prog .. "/" .. goal .. ")."
    end

    local qhMe = dbQuery(db, "SELECT claimed FROM f3_logros_week WHERE characterID = ? AND factionID = ? AND weekId = ? AND actId = ?", charId, factionId, weekId, actId)
    local meRows = dbPoll(qhMe, -1)
    local claimed = 0
    if meRows and meRows[1] then
        claimed = tonumber(meRows[1].claimed) or 0
    end
    if claimed > 0 then
        return false, "Ya reclamaste este logro esta semana. Vuelve la proxima."
    end
    dbExec(db, "INSERT OR REPLACE INTO f3_logros_week (characterID, factionID, weekId, actId, progress, claimed) VALUES (?, ?, ?, ?, 0, 1)",
        charId, factionId, weekId, actId)
    giveRewardBundle(player, def)
    notify(player, "success", "Logros", "Reclamaste " .. def.name .. ": $" .. formatMoney(def.money or 0))
    return true
end

addEventHandler("f3logros:claim", root, function(actId)
    if client ~= source then return end
    local ok, err = claimAct(client, actId)
    if not ok then
        notify(client, "info", "Logros", err or "No se pudo reclamar.")
    end
    pushToPlayer(client)
end)

addEventHandler("f3logros:claimAll", root, function()
    if client ~= source then return end
    rebuildActIndex()
    local n = 0
    for i = 1, #(F3LogrosSettings.acts or {}) do
        local ok = claimAct(client, F3LogrosSettings.acts[i].id)
        if ok then n = n + 1 end
    end
    if n <= 0 then
        notify(client, "info", "Logros", "No tienes recompensas pendientes.")
    else
        notify(client, "success", "Logros", "Reclamaste " .. n .. " recompensa(s).")
    end
    pushToPlayer(client)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    rebuildActIndex()
    openDB()
end)

-- Preview al abrir F3
function F3Logros_sendIfAllowed(player, factionId)
    if not isElement(player) then return end
    if isFactionAllowed(factionId) then
        pushToPlayer(player, factionId)
    else
        triggerClientEvent(player, "f3logros:sync", player, { enabled = false })
    end
end
