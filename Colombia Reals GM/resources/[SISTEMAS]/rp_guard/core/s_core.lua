Guard = Guard or {}
Guard.players = {}
Guard.vehicles = {}
Guard.admins = {}
Guard.modules = {}
Guard.flagListeners = {}

local samplers = {}
local sampleTimer

addEvent("onGuardDetection", false)

---------------------------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------------------------

function Guard.getState(player)
    local s = Guard.players[player]
    if not s then
        local now = getTickCount()
        s = { score = 0, scoreTick = now, joinTick = now, recent = {}, lastFlag = {}, notifyAt = {} }
        Guard.players[player] = s
    end
    return s
end

function Guard.vehicleState(vehicle)
    local v = Guard.vehicles[vehicle]
    if not v then
        v = {}
        Guard.vehicles[vehicle] = v
    end
    return v
end

function Guard.isPlayer(element)
    return isElement(element) and getElementType(element) == "player"
end

addEventHandler("onPlayerJoin", root, function() Guard.getState(source) end)
addEventHandler("onPlayerQuit", root, function()
    Guard.players[source] = nil
    Guard.admins[source] = nil
end)
addEventHandler("onPlayerSpawn", root, function()
    local s = Guard.getState(source)
    s.ready = true
    Guard.grantGrace(source, "move")
    Guard.grantGrace(source, "health")
    Guard.grantGrace(source, "armor")
end)
addEventHandler("onElementDestroy", root, function()
    if getElementType(source) == "vehicle" then Guard.vehicles[source] = nil end
end)

---------------------------------------------------------------------------------------------
-- Ventanas de gracia y contadores de infracciones
---------------------------------------------------------------------------------------------

-- kind: "move", "health", "armor", "ammo", "vhealth", "nodamage"
function Guard.grantGrace(element, kind, ms)
    if not isElement(element) then return false end
    local etype = getElementType(element)
    local store
    if etype == "player" then
        store = Guard.getState(element)
    elseif etype == "vehicle" then
        store = Guard.vehicleState(element)
    else
        return false
    end
    store.grace = store.grace or {}
    local untilTick = getTickCount() + (ms or Guard.cfg.default_grace_ms)
    if (store.grace[kind] or 0) < untilTick then store.grace[kind] = untilTick end
    return true
end

function Guard.inGrace(store, kind, now)
    local g = store.grace
    return g ~= nil and g[kind] ~= nil and g[kind] > (now or getTickCount())
end

-- Devuelve true cuando se alcanzan `needed` infracciones dentro de `windowMs`.
function Guard.strike(store, key, windowMs, needed, now)
    store.strikes = store.strikes or {}
    local fresh = {}
    for _, t in ipairs(store.strikes[key] or {}) do
        if now - t <= windowMs then fresh[#fresh + 1] = t end
    end
    fresh[#fresh + 1] = now
    if #fresh >= needed then
        store.strikes[key] = nil
        return true, #fresh
    end
    store.strikes[key] = fresh
    return false, #fresh
end

---------------------------------------------------------------------------------------------
-- Puntuación y detecciones
---------------------------------------------------------------------------------------------

local function decayedScore(s, now)
    local minutes = (now - s.scoreTick) / 60000
    if minutes > 0 then
        s.score = math.max(0, s.score - minutes * Guard.cfg.score_decay_per_minute)
        s.scoreTick = now
    end
    return s.score
end

function Guard.getScore(player)
    local s = Guard.players[player]
    if not s then return 0 end
    return decayedScore(s, getTickCount())
end

function Guard.resetScore(player)
    local s = Guard.players[player]
    if s then
        s.score = 0
        s.scoreTick = getTickCount()
        s.kicked = nil
        s.strikes = nil
        s.eco = nil
        s.lastFlag = {}
        s.notifyAt = {}
    end
end

function Guard.playerIdentity(player)
    local account = getPlayerAccount(player)
    local accountName = (account and not isGuestAccount(account)) and getAccountName(account) or "guest"
    return {
        name = (getPlayerName(player) or "?"):gsub("#%x%x%x%x%x%x", ""),
        account = accountName,
        serial = getPlayerSerial(player) or "",
        ip = getPlayerIP(player) or "",
    }
end

function Guard.describe(details)
    if type(details) ~= "table" then return details ~= nil and tostring(details) or "" end
    local pairsList = {}
    for k, v in pairs(details) do
        if type(v) == "number" then
            v = (math.floor(v) == v) and tostring(v) or ("%.2f"):format(v)
        elseif type(v) == "table" then
            v = toJSON(v, true) or "{}"
        elseif isElement(v) then
            v = getElementType(v) == "player" and getPlayerName(v) or getElementType(v)
        else
            v = tostring(v)
        end
        pairsList[#pairsList + 1] = tostring(k) .. "=" .. v
    end
    table.sort(pairsList)
    return table.concat(pairsList, " ")
end

local function notifyAdmins(entry)
    Guard.notifyAdmins(("[rp_guard] %s (%s) %s/%s +%d -> %d %s"):format(
        entry.name, entry.account, entry.module, entry.code, entry.weight, entry.score, entry.text))
end

--[[
    Punto único de registro de anomalías.
    weight = nil usa GuardWeights[code]; opts.deterministic se ignora si el código no está
    en GuardDeterministic.
]]
function Guard.flag(player, module, code, weight, details, opts)
    if not Guard.isPlayer(player) then return false end
    local cfg = Guard.cfg
    local now = getTickCount()
    local s = Guard.getState(player)

    weight = tonumber(weight) or Guard.weights[code] or 5
    local score = decayedScore(s, now) + weight
    s.score = score

    local last = s.lastFlag[code]
    if last and now - last.t < cfg.flag_dedupe_ms then
        last.suppressed = last.suppressed + 1
        last.t = now
        return true
    end
    local suppressed = last and last.suppressed or 0
    s.lastFlag[code] = { t = now, suppressed = 0 }

    if suppressed > 0 then
        details = type(details) == "table" and details or { info = details }
        details.repeated = suppressed
    end
    if s.menuKey and weight > 0 and now - s.menuKey.t <= cfg.client_key_context_ms then
        details = type(details) == "table" and details or { info = details }
        details.menu_key = ("%s hace %ds"):format(s.menuKey.key, math.floor((now - s.menuKey.t) / 1000))
    end

    local id = Guard.playerIdentity(player)
    local entry = {
        tick = now,
        time = Guard.timestamp(),
        name = id.name, account = id.account, serial = id.serial, ip = id.ip,
        module = tostring(module), code = tostring(code),
        weight = math.floor(weight), score = math.floor(score),
        text = Guard.describe(details),
    }

    table.insert(s.recent, entry)
    if #s.recent > 10 then table.remove(s.recent, 1) end
    Guard.log(entry)

    if weight > 0 and score >= cfg.notify_score then
        local lastNotify = s.notifyAt[code]
        if not lastNotify or now - lastNotify >= cfg.notify_cooldown_ms then
            s.notifyAt[code] = now
            notifyAdmins(entry)
        end
    end

    triggerEvent("onGuardDetection", player, entry.module, entry.code, entry.weight, entry.score, entry.text)
    for i = 1, #Guard.flagListeners do Guard.flagListeners[i](player, entry, s) end

    if cfg.enforcement == "kick" and GuardDeterministic[code] and score >= cfg.kick_score and not s.kicked then
        s.kicked = true
        Guard.log({
            tick = now, time = Guard.timestamp(), name = id.name, account = id.account, serial = id.serial, ip = id.ip,
            module = "core", code = "kick", weight = 0, score = entry.score, text = "motivo=" .. entry.code,
        })
        setTimer(function()
            if isElement(player) then kickPlayer(player, "rp_guard", "Comportamiento anómalo (" .. entry.code .. ")") end
        end, 100, 1)
    end
    return true
end

---------------------------------------------------------------------------------------------
-- Administradores
---------------------------------------------------------------------------------------------

-- fn(player, entry, state) se llama tras registrar cada detección.
function Guard.onFlag(fn)
    Guard.flagListeners[#Guard.flagListeners + 1] = fn
end

function Guard.notifyAdmins(msg)
    for admin in pairs(Guard.admins) do
        if isElement(admin) then
            local st = Guard.players[admin]
            if not (st and st.watchOff) then outputChatBox(msg, admin, 255, 140, 0) end
        end
    end
end

function Guard.isAdmin(player)
    if not isElement(player) then return false end
    if getElementType(player) == "console" then return true end
    return hasObjectPermissionTo(player, "resource." .. getResourceName(resource) .. ".admin", false)
end

function Guard.refreshAdmin(player)
    Guard.admins[player] = Guard.isAdmin(player) or nil
end

local function refreshAllAdmins()
    for _, p in ipairs(getElementsByType("player")) do Guard.refreshAdmin(p) end
end

addEventHandler("onPlayerLogin", root, function() Guard.refreshAdmin(source) end)
addEventHandler("onPlayerLogout", root, function() Guard.refreshAdmin(source) end)

---------------------------------------------------------------------------------------------
-- Módulos y muestreo
---------------------------------------------------------------------------------------------

--[[
    Guard.registerModule{ name, enabledKey, init = fn(), sample = fn(player, state, now) }
    `sample` solo se llama para jugadores ya spawneados y si cfg[enabledKey] es true.
]]
function Guard.registerModule(def)
    Guard.modules[#Guard.modules + 1] = def
    if def.sample then samplers[#samplers + 1] = def end
end

local function runSamplers()
    local now = getTickCount()
    local cfg = Guard.cfg
    local players = getElementsByType("player")
    for i = 1, #players do
        local p = players[i]
        local s = Guard.players[p]
        if s and s.ready then
            for j = 1, #samplers do
                local mod = samplers[j]
                if cfg[mod.enabledKey] then
                    local ok, err = pcall(mod.sample, p, s, now)
                    if not ok then outputDebugString("[rp_guard] " .. mod.name .. ": " .. tostring(err), 1) end
                end
            end
        end
    end
end

local function startSampler()
    if isTimer(sampleTimer) then killTimer(sampleTimer) end
    sampleTimer = setTimer(runSamplers, math.max(250, Guard.cfg.sample_interval_ms), 0)
end

addEventHandler("onResourceStart", resourceRoot, function()
    Guard.loadConfig()
    Guard.initLogger()

    for _, p in ipairs(getElementsByType("player")) do
        local s = Guard.getState(p)
        s.ready = not isPedDead(p)
    end
    refreshAllAdmins()
    setTimer(refreshAllAdmins, 60000, 0)

    for _, mod in ipairs(Guard.modules) do
        if mod.init then
            local ok, err = pcall(mod.init)
            if not ok then outputDebugString("[rp_guard] init " .. mod.name .. ": " .. tostring(err), 1) end
        end
    end
    Guard.installHooks()
    startSampler()

    outputServerLog(("[rp_guard] iniciado (enforcement=%s, hooks=%s)"):format(
        Guard.cfg.enforcement, tostring(Guard.hooksInstalled)))
end)

Guard.onConfigChanged(function()
    startSampler()
    if Guard.cfg.debug_hooks then Guard.installHooks() else Guard.removeHooks() end
end)
