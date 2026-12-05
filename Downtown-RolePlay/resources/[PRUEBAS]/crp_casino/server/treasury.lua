--[[ crp_casino — Tesorería autosostenible (bankroll, apuestas, pagos, stats diarias) ]]

CasinoTreasury = CasinoTreasury or {}

local state = {
    bankroll = 0,
    totalWagered = 0,
    totalPaid = 0,
    totalBets = 0,
    totalWins = 0,
    seeded = 0,
    updatedAt = 0,
    loaded = false,
}

local dayStats = {
    date = "",
    wagered = 0,
    paid = 0,
    bets = 0,
    wins = 0,
}

local dirty = false
local saveTimer = nil
local mysqlReady = false
local moneyBridge = nil

local function getCfg()
    return (CasinoConfig.economy and CasinoConfig.economy.treasury) or {}
end

local function todayKey()
    local rt = getRealTime()
    return string.format("%04d-%02d-%02d", rt.year + 1900, rt.month + 1, rt.monthday)
end

local function sqlReady()
    local res = getResourceFromName("sql")
    return res
        and getResourceState(res) == "running"
        and exports.sql
        and exports.sql.query_free
        and exports.sql.query_assoc_single
end

local function num(v)
    return tonumber(v) or 0
end

local function markDirty()
    dirty = true
    state.updatedAt = getRealTime().timestamp
end

local function bumpDaily(field, amount)
    local key = todayKey()
    if dayStats.date ~= key then
        dayStats.date = key
        dayStats.wagered = 0
        dayStats.paid = 0
        dayStats.bets = 0
        dayStats.wins = 0
    end

    if field == "wagered" then
        dayStats.wagered = dayStats.wagered + num(amount)
        dayStats.bets = dayStats.bets + 1
    elseif field == "paid" then
        dayStats.paid = dayStats.paid + num(amount)
        dayStats.wins = dayStats.wins + 1
    end
end

local function loadTodayStats()
    if not mysqlReady then
        dayStats.date = todayKey()
        return
    end

    local key = todayKey()
    local row = exports.sql:query_assoc_single(
        "SELECT * FROM crp_casino_daily_stats WHERE stat_date = '" .. key .. "' LIMIT 1"
    )

    dayStats.date = key
    if row then
        dayStats.wagered = num(row.wagered)
        dayStats.paid = num(row.paid)
        dayStats.bets = num(row.bets)
        dayStats.wins = num(row.wins)
    else
        dayStats.wagered = 0
        dayStats.paid = 0
        dayStats.bets = 0
        dayStats.wins = 0
    end
end

local function saveTodayStats()
    if not mysqlReady then
        return
    end

    local key = todayKey()
    local profit = dayStats.wagered - dayStats.paid

    exports.sql:query_free(string.format(
        "INSERT INTO crp_casino_daily_stats (stat_date, wagered, paid, bets, wins, profit) "
            .. "VALUES ('%s', %f, %f, %d, %d, %f) "
            .. "ON DUPLICATE KEY UPDATE wagered = %f, paid = %f, bets = %d, wins = %d, profit = %f",
        key,
        dayStats.wagered, dayStats.paid, dayStats.bets, dayStats.wins, profit,
        dayStats.wagered, dayStats.paid, dayStats.bets, dayStats.wins, profit
    ))
end

local function saveTreasuryRow()
    if not mysqlReady then
        return
    end

    exports.sql:query_free(string.format(
        "UPDATE crp_casino_treasury SET bankroll = %f, total_wagered = %f, total_paid = %f, "
            .. "total_bets = %d, total_wins = %d, seeded = %f, updated_at = %d WHERE id = 1",
        state.bankroll,
        state.totalWagered,
        state.totalPaid,
        state.totalBets,
        state.totalWins,
        state.seeded,
        state.updatedAt
    ))
end

function CasinoTreasury.saveNow()
    if not dirty then
        return
    end

    saveTreasuryRow()
    saveTodayStats()
    dirty = false
end

local function scheduleSave()
    markDirty()
    if saveTimer and isTimer(saveTimer) then
        return
    end

    local interval = num(getCfg().saveIntervalSec) 
    if interval <= 0 then
        interval = 60
    end

    saveTimer = setTimer(function()
        CasinoTreasury.saveNow()
    end, interval * 1000, 1)
end

local function initDatabase()
    if not sqlReady() then
        outputDebugString("[crp_casino] Treasury: recurso sql no disponible; datos solo en memoria.", 2)
        mysqlReady = false
        return false
    end

    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS crp_casino_treasury (
            id INT NOT NULL PRIMARY KEY DEFAULT 1,
            bankroll DOUBLE NOT NULL DEFAULT 0,
            total_wagered DOUBLE NOT NULL DEFAULT 0,
            total_paid DOUBLE NOT NULL DEFAULT 0,
            total_bets INT NOT NULL DEFAULT 0,
            total_wins INT NOT NULL DEFAULT 0,
            seeded DOUBLE NOT NULL DEFAULT 0,
            updated_at INT NOT NULL DEFAULT 0
        )
    ]])

    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS crp_casino_daily_stats (
            stat_date DATE NOT NULL PRIMARY KEY,
            wagered DOUBLE NOT NULL DEFAULT 0,
            paid DOUBLE NOT NULL DEFAULT 0,
            bets INT NOT NULL DEFAULT 0,
            wins INT NOT NULL DEFAULT 0,
            profit DOUBLE NOT NULL DEFAULT 0
        )
    ]])

    mysqlReady = true
    return true
end

function CasinoTreasury.init()
    if state.loaded then
        return
    end

    initDatabase()

    local cfg = getCfg()
    local startBankroll = num(cfg.startBankroll)
    if startBankroll <= 0 then
        startBankroll = 50000000
    end

    if mysqlReady then
        local row = exports.sql:query_assoc_single("SELECT * FROM crp_casino_treasury WHERE id = 1 LIMIT 1")
        if row then
            state.bankroll = num(row.bankroll)
            state.totalWagered = num(row.total_wagered)
            state.totalPaid = num(row.total_paid)
            state.totalBets = num(row.total_bets)
            state.totalWins = num(row.total_wins)
            state.seeded = num(row.seeded)
            state.updatedAt = num(row.updated_at)
        else
            state.bankroll = startBankroll
            state.seeded = startBankroll
            state.updatedAt = getRealTime().timestamp
            exports.sql:query_free(string.format(
                "INSERT INTO crp_casino_treasury (id, bankroll, seeded, updated_at) VALUES (1, %f, %f, %d)",
                startBankroll, startBankroll, state.updatedAt
            ))
        end
        loadTodayStats()
    else
        state.bankroll = startBankroll
        state.seeded = startBankroll
        state.updatedAt = getRealTime().timestamp
        dayStats.date = todayKey()
    end

    state.loaded = true
    outputDebugString(string.format(
        "[crp_casino] Treasury cargada: bankroll=$%s | apostado=$%s | pagado=$%s",
        tostring(math.floor(state.bankroll)),
        tostring(math.floor(state.totalWagered)),
        tostring(math.floor(state.totalPaid))
    ), 3)
end

function CasinoTreasury.setMoneyBridge(bridge)
    moneyBridge = bridge
end

function CasinoTreasury.isAdmin(player)
    if not player or not isElement(player) or getElementType(player) ~= "player" then
        return false
    end

    local adminCfg = CasinoConfig.economy and CasinoConfig.economy.admin
    local account = getPlayerAccount(player)
    if account and not isGuestAccount(account) then
        local accName = getAccountName(account)
        local groups = adminCfg and adminCfg.aclGroups
        if type(groups) == "table" then
            for _, groupName in ipairs(groups) do
                local group = aclGetGroup(groupName)
                if group and isObjectInACLGroup("user." .. accName, group) then
                    return true
                end
            end
        end
    end

    if adminCfg == nil or adminCfg.useKickPermission ~= false then
        if hasObjectPermissionTo(player, "command.kick", false) then
            return true
        end
    end

    return false
end

function CasinoTreasury.getEffectiveMaxBet(configuredMax)
    local cfg = getCfg()
    local globalMax = num(CasinoConfig.economy and CasinoConfig.economy.maxBet)
    if globalMax <= 0 then
        globalMax = 500000
    end

    local maxBet = math.min(num(configuredMax), globalMax)
    local minBet = num(CasinoConfig.economy and CasinoConfig.economy.minBet)
    if minBet <= 0 then
        minBet = 1000
    end

    if state.bankroll > 0 then
        maxBet = math.min(maxBet, math.floor(state.bankroll * num(cfg.maxBetPercent or 0.02)))
    end

    if state.bankroll < num(cfg.minBankroll or 5000000) then
        maxBet = math.min(maxBet, math.floor(state.bankroll * num(cfg.stressBetPercent or 0.01)))
    end

    return math.max(minBet, maxBet)
end

function CasinoTreasury.recordWager(player, amount, game, source)
    local value = num(amount)
    if value <= 0 then
        return
    end

    state.bankroll = state.bankroll + value
    state.totalWagered = state.totalWagered + value
    state.totalBets = state.totalBets + 1
    bumpDaily("wagered", value)
    scheduleSave()

    outputDebugString(string.format(
        "[crp_casino] Apuesta %s $%s (%s) | bankroll=$%s",
        tostring(game or "?"),
        tostring(math.floor(value)),
        tostring(source or "cash"),
        tostring(math.floor(state.bankroll))
    ), 3)
end

function CasinoTreasury.payWin(player, requested, game, source)
    requested = num(requested)
    if requested <= 0 then
        return true, 0, false
    end

    if not moneyBridge or not moneyBridge.give then
        outputDebugString("[crp_casino] Treasury: moneyBridge no configurado.", 1)
        return false, 0, false
    end

    local cfg = getCfg()
    local maxPct = num(cfg.maxPayoutPercent or 0.08)
    local cap = state.bankroll * maxPct

    if state.bankroll < num(cfg.minBankroll or 5000000) then
        cap = math.min(cap, state.bankroll * num(cfg.stressPayoutPercent or 0.04))
    end

    local paid = math.min(requested, cap, state.bankroll)
    paid = math.floor(paid * 100 + 0.5) / 100

    if paid <= 0 then
        outputDebugString(string.format(
            "[crp_casino] Pago bloqueado (%s): solicitado=$%s bankroll=$%s",
            tostring(game or "?"),
            tostring(math.floor(requested)),
            tostring(math.floor(state.bankroll))
        ), 2)
        return false, 0, false
    end

    local partial = paid + 0.001 < requested

    if not moneyBridge.give(player, paid, source) then
        return false, 0, false
    end

    state.bankroll = state.bankroll - paid
    state.totalPaid = state.totalPaid + paid
    state.totalWins = state.totalWins + 1
    bumpDaily("paid", paid)
    scheduleSave()

    return true, paid, partial
end

function CasinoTreasury.refundWager(player, amount, game, source)
    local value = num(amount)
    if value <= 0 then
        return true, 0
    end

    if not moneyBridge or not moneyBridge.give then
        return false, 0
    end

    if state.bankroll < value then
        value = state.bankroll
        value = math.floor(value * 100 + 0.5) / 100
    end

    if value <= 0 then
        return false, 0
    end

    if not moneyBridge.give(player, value, source) then
        return false, 0
    end

    state.bankroll = state.bankroll - value
    state.totalWagered = math.max(0, state.totalWagered - value)
    state.totalBets = math.max(0, state.totalBets - 1)
    if dayStats.wagered > 0 then
        dayStats.wagered = math.max(0, dayStats.wagered - value)
    end
    if dayStats.bets > 0 then
        dayStats.bets = dayStats.bets - 1
    end
    scheduleSave()

    return true, value
end

function CasinoTreasury.getPublicStats()
    local cfg = getCfg()
    local houseProfit = state.totalWagered - state.totalPaid
    local rtp = state.totalWagered > 0 and (state.totalPaid / state.totalWagered) * 100 or 0
    local todayProfit = dayStats.wagered - dayStats.paid

    return {
        bankroll = state.bankroll,
        totalWagered = state.totalWagered,
        totalPaid = state.totalPaid,
        houseProfit = houseProfit,
        totalBets = state.totalBets,
        totalWins = state.totalWins,
        rtp = rtp,
        seeded = state.seeded,
        minBankroll = num(cfg.minBankroll or 5000000),
        lowReserve = state.bankroll < num(cfg.minBankroll or 5000000),
        effectiveMaxBet = CasinoTreasury.getEffectiveMaxBet(CasinoConfig.economy and CasinoConfig.economy.maxBet or 500000),
        updatedAt = state.updatedAt,
        today = {
            date = dayStats.date ~= "" and dayStats.date or todayKey(),
            wagered = dayStats.wagered,
            paid = dayStats.paid,
            bets = dayStats.bets,
            wins = dayStats.wins,
            profit = todayProfit,
            rtp = dayStats.wagered > 0 and (dayStats.paid / dayStats.wagered) * 100 or 0,
        },
        persisted = mysqlReady,
    }
end

addEventHandler("onResourceStart", resourceRoot, function()
    CasinoTreasury.init()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    CasinoTreasury.saveNow()
end)

addEvent("casino:adminRefresh", true)
addEventHandler("casino:adminRefresh", resourceRoot, function()
    if not client or not isElement(client) then
        return
    end
    if not CasinoTreasury.isAdmin(client) then
        return
    end
    triggerClientEvent(client, "casino:adminData", resourceRoot, CasinoTreasury.getPublicStats())
end)

local adminCmd = (CasinoConfig.economy and CasinoConfig.economy.admin and CasinoConfig.economy.admin.command) or "casinoadmin"
addCommandHandler(adminCmd, function(player)
    if not player or not isElement(player) then
        return
    end
    if not CasinoTreasury.isAdmin(player) then
        outputChatBox("[Casino] No tienes permiso para ver la tesorería.", player, 255, 80, 80)
        return
    end
    triggerClientEvent(player, "casino:adminOpen", resourceRoot, CasinoTreasury.getPublicStats())
end)
