--[[
    Economía e inventario.
    Registra las ganancias por jugador en una ventana deslizante y avisa cuando superan el
    límite, indicando qué resource/archivo/línea originó la mayor parte. Así se localiza el
    evento o script que se está abusando.

    Fuentes:
    - Dinero GTA: hooks de givePlayerMoney / setPlayerMoney (automático; solo cuentan ganancias).
    - Monedas propias e ítems: exports trackCurrency / trackItem desde el GameMode.
]]

local function gainLimit(bucket)
    local cfg = Guard.cfg
    local custom = GuardTables.gain_limits[bucket]
    if custom then return custom end
    if bucket == "money" then return cfg.eco_money_gain_limit end
    if bucket:sub(1, 5) == "item:" then return cfg.eco_item_gain_limit end
    return cfg.eco_currency_gain_limit
end

function Guard.trackGain(player, bucket, delta, origin)
    local cfg = Guard.cfg
    if not cfg.economy_enabled or not Guard.isPlayer(player) then return false end
    delta = tonumber(delta)
    if not delta or delta <= 0 then return false end

    local s = Guard.getState(player)
    s.eco = s.eco or {}
    local b = s.eco[bucket]
    if not b then
        b = { entries = {}, total = 0 }
        s.eco[bucket] = b
    end

    local now = getTickCount()
    local kept = {}
    local total = 0
    for _, e in ipairs(b.entries) do
        if now - e.t <= cfg.eco_window_ms then
            kept[#kept + 1] = e
            total = total + e.d
        end
    end
    kept[#kept + 1] = { t = now, d = delta, o = origin or "?" }
    b.entries = kept
    b.total = total + delta

    if delta >= cfg.eco_single_alert then
        Guard.flag(player, "economy", "gain_spike", nil, { bucket = bucket, amount = delta, origin = origin })
    end

    local limit = gainLimit(bucket)
    if b.total > limit and (not b.flaggedAt or now - b.flaggedAt > cfg.eco_window_ms) then
        b.flaggedAt = now
        local byOrigin = {}
        for _, e in ipairs(kept) do byOrigin[e.o] = (byOrigin[e.o] or 0) + e.d end
        local topOrigin, topAmount = "?", 0
        for o, amount in pairs(byOrigin) do
            if amount > topAmount then topOrigin, topAmount = o, amount end
        end
        Guard.flag(player, "economy", "gain_rate", nil, {
            bucket = bucket, total = b.total, limit = limit, count = #kept,
            top_origin = topOrigin, top_amount = topAmount,
        })
    end
    return true
end

Guard.addHook("givePlayerMoney", function(origin, player, amount)
    if Guard.isPlayer(player) then Guard.trackGain(player, "money", amount, origin) end
end)

Guard.addHook("setPlayerMoney", function(origin, player, amount)
    if Guard.isPlayer(player) and tonumber(amount) then
        Guard.trackGain(player, "money", tonumber(amount) - getPlayerMoney(player), origin)
    end
end)

Guard.registerModule({ name = "economy", enabledKey = "economy_enabled" })
