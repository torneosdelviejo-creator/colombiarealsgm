-- ============================================================================
--  casinoHN - Cliente 100% DX nativo (sin CEF / sin HTML / sin CSS / sin JS)
--  Render con dxDraw + texturas PNG. Bajo consumo, sin Chromium por jugador.
-- ============================================================================

local screenW, screenH = guiGetScreenSize()

-- Escala responsiva (misma base que [GM]/shops)
local uiScale = math.min(screenW / 1600, screenH / 900)
uiScale = math.max(0.70, math.min(uiScale, 1.65))

local function S(v) return v * uiScale end
local function s(v) return v * uiScale end
local function sv(v) return v * uiScale end
local SY = 1 -- escala de texto: fuentes SF Pro ya van en px()

CasinoUI.init({ scale = uiScale, screenW = screenW, screenH = screenH })

-- ----------------------------------------------------------------------------
--  Tema / colores (desde ui_core)
-- ----------------------------------------------------------------------------
local THEME = CasinoUI.THEME
local COL = CasinoUI.COL
local function c(t, a) return CasinoUI.c(t, a) end

local FONT_TITLE = "default-bold"
local FONT_BOLD  = "default-bold"
local FONT_TEXT  = "default"
local FONT_HEAVY = "default-bold"
local FONT_SMALL = "default"

local function playClick()
    CasinoSFX.play("click")
end

local function spawnWinFx(cx, cy, confettiCount)
    if confettiCount and confettiCount > 0 then
        CasinoFX.spawnConfetti(cx, cy, confettiCount, uiScale, uiScale)
    end

    local spark = CasinoUI.getTexture("spark")
    if spark then
        CasinoFX.spawnWinBurst(cx, cy, spark, uiScale, uiScale)
        if confettiCount and confettiCount > 0 then
            CasinoFX.spawnSparks(cx, cy, 10, spark, uiScale, uiScale)
        end
    end
end

local function playWin(amount, fxCx, fxCy, fxCount)
    CasinoSFX.playWin(amount)
    CasinoFX.flash(THEME.goldSoft, 380)

    if fxCx and fxCy then
        spawnWinFx(fxCx, fxCy, fxCount or 50)
    end
end

local function playLose()
    CasinoSFX.play("lose")
    CasinoFX.shake(280, 5)
end

local function formatMoney(value)
    local amount = math.floor((tonumber(value) or 0) + 0.5)
    local sign = amount < 0 and "-" or ""
    local num = tostring(math.abs(amount))
    while true do
        local n
        num, n = num:gsub("^(%d+)(%d%d%d)", "%1.%2")
        if n == 0 then break end
    end
    return sign .. "$" .. num
end

-- ----------------------------------------------------------------------------
--  Estado del panel
-- ----------------------------------------------------------------------------
local panel = {
    visible        = false,
    game           = nil,            -- "slots" | "blackjack" | "roulette" | "mines" | "scratch"
    configId       = nil,
    moneySource    = "cash",
    bet            = 1000,
    frameClick     = nil,            -- {x,y} click a procesar este frame
    pendingClick   = nil,
    proximityTimer = nil,
    lastObject     = nil,
    lastGame       = nil,
    cursorX        = 0,
    cursorY        = 0,
    openTick       = 0,
    openGraceUntil = 0,
    dual2325       = false,
}

local SHARED_MODEL_2325 = 2325
local OBJECT_ACTIVATION = (CasinoConfig.interaction and CasinoConfig.interaction.objectActivation) or {}
local USE_TARGET = (CasinoConfig.interaction and CasinoConfig.interaction.useTarget) == true
local INTERACT_PROMPTS = (CasinoConfig.interaction and CasinoConfig.interaction.prompts) or {}
local PERF = (CasinoConfig.interaction and CasinoConfig.interaction.performance) or {}
local INTERACT_SCAN_MS = tonumber(PERF.interactScanMs) or 400
local PANEL_PROXIMITY_MS = tonumber(PERF.panelProximityCheckMs) or 2000
local ROULETTE_LITE_SPIN = PERF.rouletteLiteSpin ~= false
local ROULETTE_SIMPLE_CELLS = PERF.rouletteSimpleCells ~= false

local function getRuleModels(rule)
    if type(rule) ~= "table" then
        return {}
    end

    local models = {}
    local seen = {}

    local function add(modelId)
        modelId = tonumber(modelId)
        if modelId and not seen[modelId] then
            seen[modelId] = true
            models[#models + 1] = modelId
        end
    end

    if type(rule.models) == "table" then
        for _, modelId in ipairs(rule.models) do
            add(modelId)
        end
    end

    add(rule.model)
    return models
end

local CLIENT_CASINO_MODELS = {}
for _, rule in pairs(OBJECT_ACTIVATION) do
    for _, modelId in ipairs(getRuleModels(rule)) do
        CLIENT_CASINO_MODELS[modelId] = true
    end
end

local function getElementObjectModels(obj)
    local base = tonumber(getElementModel(obj)) or 0
    local custom = nil
    if exports.newmodels_red then
        local ok, value = pcall(function()
            return exports.newmodels_red:getElementCustomModel(obj)
        end)
        if ok then
            custom = tonumber(value)
        end
    end
    return base, custom
end

local function objectMayBeCasinoModel(obj)
    if not isElement(obj) then
        return false
    end
    if getElementData(obj, "casino:gameType") then
        return true
    end
    local base, custom = getElementObjectModels(obj)
    return CLIENT_CASINO_MODELS[base] == true or CLIENT_CASINO_MODELS[custom] == true
end

local function objectMatchesRule(obj, rule)
    if not isElement(obj) or type(rule) ~= "table" then
        return false
    end

    local base, custom = getElementObjectModels(obj)
    for _, modelId in ipairs(getRuleModels(rule)) do
        if base == modelId or custom == modelId then
            return true
        end
    end
    return false
end

local function resolveClientGameType(obj)
    if not isElement(obj) then
        return nil
    end

    local tagged = getElementData(obj, "casino:gameType")
    if tagged == "slots" or tagged == "blackjack" or tagged == "roulette"
        or tagged == "crazytime" or tagged == "mines" or tagged == "scratch" then
        return tagged
    end

    local priority = { "slots", "blackjack", "roulette", "crazytime", "mines", "scratch" }
    for _, gameType in ipairs(priority) do
        local rule = OBJECT_ACTIVATION[gameType]
        if rule and objectMatchesRule(obj, rule) then
            if gameType == "mines" or gameType == "scratch" then
                return tagged == "scratch" and "scratch" or "mines"
            end
            return gameType
        end
    end

    return nil
end

local casino = {
    publicState = { blackjack = {}, roulette = {}, crazytime = {}, serverTime = 0 },
    playerState = { cash = 0, bank = 0 },
    localName   = ""
}

local serverClock = { base = 0, tick = 0 }

local function getServerTime()
    if serverClock.base <= 0 then
        return 0
    end
    return serverClock.base + math.floor((getTickCount() - serverClock.tick) / 1000)
end

local function syncServerClock(serverTime)
    local incoming = tonumber(serverTime) or 0
    if incoming <= 0 then
        return
    end

    local nowTick = getTickCount()
    if serverClock.base <= 0 then
        serverClock.base = incoming
        serverClock.tick = nowTick
        return
    end

    local drift = incoming - getServerTime()
    if math.abs(drift) >= 5 then
        serverClock.base = incoming
        serverClock.tick = nowTick
    end
end

local rouletteRoundClock = { spinAt = 0, leftAtSync = 0, tickAtSync = 0, deferredSpinAt = nil }

local function syncRouletteRoundClock(spinAt)
    spinAt = tonumber(spinAt) or 0
    if spinAt <= 0 then
        rouletteRoundClock.spinAt = 0
        rouletteRoundClock.leftAtSync = 0
        rouletteRoundClock.tickAtSync = 0
        return
    end

    if spinAt ~= rouletteRoundClock.spinAt then
        local serverTime = getServerTime()
        rouletteRoundClock.spinAt = spinAt
        rouletteRoundClock.leftAtSync = math.max(0, spinAt - serverTime)
        rouletteRoundClock.tickAtSync = getTickCount()
    end
end

local function flushDeferredRouletteRoundClock(fallbackSpinAt)
    local target = tonumber(rouletteRoundClock.deferredSpinAt) or tonumber(fallbackSpinAt) or 0
    rouletteRoundClock.deferredSpinAt = nil
    if target > 0 then
        syncRouletteRoundClock(target)
    end
end

local function getRouletteSecondsLeftFromClock()
    if rouletteRoundClock.spinAt <= 0 then
        return 0
    end
    local elapsed = math.floor((getTickCount() - rouletteRoundClock.tickAtSync) / 1000)
    return math.max(0, rouletteRoundClock.leftAtSync - elapsed)
end

local function getRouletteSecondsLeft(spinAt)
    spinAt = tonumber(spinAt) or 0
    if spinAt <= 0 then
        return 0
    end

    syncRouletteRoundClock(spinAt)
    return getRouletteSecondsLeftFromClock()
end

local minesUI = {
    mineCount = (CasinoConfig.mines and CasinoConfig.mines.defaultMines) or 3,
    pendingCashout = false,
    pendingStart = false,
    pendingStartSince = 0,
    startNonce = 0,
    sessionId = 0,
    showResultUntil = 0,
}

-- animaciones por juego
local anim = {
    slots   = { spinning = false, startTick = 0, offsets = {0,0,0,0,0}, result = nil, settleTick = {0,0,0,0,0}, finished = true },
    roulette= { lastResultAt = 0, lastAnimatedAt = 0, knownSpinAt = 0, spinTick = 0, wheelAngle = 0, spinFrom = 0, spinTo = 0, spinning = false, resultNumber = nil, displayNumber = nil },
    crazytime = { lastAnimatedAt = 0, knownSpinAt = 0, spinTick = 0, wheelAngle = 0, spinFrom = 0, spinTo = 0, spinning = false, resultIndex = nil, displaySegment = nil, bonusSpinTick = 0, bonusWheelAngle = 0, bonusSpinFrom = 0, bonusSpinTo = 0, bonusSpinning = false, bonusResultIndex = nil, bonusDisplaySegment = nil, lastBonusAnimatedAt = 0 },
    mines   = { data = nil, popTick = 0, lastIndex = nil },
    scratch = { result = nil, revealed = {}, celebrated = false, claimSent = false, buying = false, finishedAt = 0, autoWinTriggered = false },
}

local bjUI = {
    banner = nil,
    wasBusted = false,
    lastDealerCards = 0,
}

local rouletteUI = {
    banner = nil,
    newRoundUntil = 0,
    pendingResult = nil,
    layoutKey = nil,
    layout = nil,
    betMapCacheRef = nil,
    betMapCacheMap = nil,
}

local function getRouletteSpinMs()
    return tonumber(CasinoConfig.roulette and CasinoConfig.roulette.spinDurationMs) or 7000
end

local function resetRouletteClientState()
    CasinoSFX.stopRuletaSpin()
    anim.roulette.spinning = false
    anim.roulette.displayNumber = nil
    rouletteUI.pendingResult = nil
    rouletteUI.banner = nil
    rouletteUI.layoutKey = nil
    rouletteUI.layout = nil
    rouletteUI.betMapCacheRef = nil
    rouletteUI.betMapCacheMap = nil
    rouletteRoundClock.spinAt = 0
    rouletteRoundClock.leftAtSync = 0
    rouletteRoundClock.tickAtSync = 0
    rouletteRoundClock.deferredSpinAt = nil
end

local function isRoulettePanelActive()
    return panel.visible and panel.game == "roulette"
end

-- Registrar eventos de red al inicio (antes de cualquier otro código que pueda fallar).
addEvent("casino:bootstrap", true)
addEventHandler("casino:bootstrap", resourceRoot, function(data)
    if data and data.localPlayerName then
        casino.localName = tostring(data.localPlayerName):gsub("_", " ")
    end
    if data and data.publicState then
        casino.publicState = data.publicState
        syncServerClock(data.publicState.serverTime)
    end
    if data and data.playerState then casino.playerState = data.playerState end
end)

addEvent("casino:state", true)
addEventHandler("casino:state", resourceRoot, function(publicState, playerState)
    if publicState then
        casino.publicState = publicState
        syncServerClock(publicState.serverTime)
    end
    if playerState then casino.playerState = playerState end
end)

addEvent("casino:notify", true)

addEvent("casino:blackjackResult", true)
addEventHandler("casino:blackjackResult", resourceRoot, function(data)
    if not data then return end
    local outcome = data.outcome
    if outcome == "win" then
        playWin(data.payout)
        local isNatural = (tonumber(data.payout) or 0) >= (tonumber(panel.bet) or 0) * 2.4
        bjUI.banner = {
            text = isNatural and "BLACKJACK!" or "GANASTE",
            sub = formatMoney(data.payout) .. "  |  " .. tostring(data.playerTotal) .. " vs " .. tostring(data.dealerTotal),
            kind = "win",
            untilTick = getTickCount() + 3800,
        }
    elseif outcome == "push" then
        bjUI.banner = {
            text = "EMPATE",
            sub = tostring(data.playerTotal) .. " vs " .. tostring(data.dealerTotal),
            kind = "push",
            untilTick = getTickCount() + 3000,
        }
    else
        if outcome ~= "bust" then
            playLose()
            CasinoFX.shake(420, 8)
        end
        bjUI.banner = {
            text = outcome == "bust" and "TE PASASTE" or "PERDISTE",
            sub = tostring(data.playerTotal) .. " vs " .. tostring(data.dealerTotal),
            kind = "lose",
            untilTick = getTickCount() + 3200,
        }
    end
end)

addEvent("casino:slotsResult", true)
addEventHandler("casino:slotsResult", resourceRoot, function(result)
    anim.slots.result = result
end)

addEvent("casino:minesUpdate", true)
addEventHandler("casino:minesUpdate", resourceRoot, function(data)
    if not data then return end

    local incomingSession = tonumber(data.sessionId) or 0
    local knownSession = tonumber(minesUI.sessionId) or 0

    if incomingSession > 0 and knownSession > 0 and incomingSession < knownSession then
        return
    end

    if minesUI.pendingStart and not data.active and not data.startAck then
        if incomingSession > 0 and incomingSession <= knownSession then
            return
        end
    end

    if data.active or data.startAck then
        minesUI.pendingStart = false
        minesUI.pendingStartSince = 0
        if incomingSession > 0 then
            minesUI.sessionId = incomingSession
        end
    end

    local prev = anim.mines.data
    local revealedLocal = (prev and prev.revealedLocal) or {}
    if data.pickIndex then
        revealedLocal[data.pickIndex] = true
        anim.mines.lastIndex = data.pickIndex
        anim.mines.popTick = getTickCount()
    end
    if data.hitIndex then
        revealedLocal[data.hitIndex] = true
    end
    if data.lost then
        playLose()
        CasinoFX.shake(420, 8)
        minesUI.showResultUntil = getTickCount() + 3200
        minesUI.pendingCashout = false
    elseif data.won then
        playWin(data.cashout)
        minesUI.showResultUntil = getTickCount() + 3200
        minesUI.pendingCashout = false
    elseif data.pickIndex then
        CasinoSFX.play("mine_safe")
    end
    data.revealedLocal = revealedLocal
    if not data.active and data.board then
        for i = 1, (data.gridSize or 25) do revealedLocal[i] = true end
    end
    anim.mines.data = data
end)

addEvent("casino:scratchResult", true)
addEventHandler("casino:scratchResult", resourceRoot, function(result)
    anim.scratch.result = result
    anim.scratch.revealed = {}
    anim.scratch.celebrated = false
    anim.scratch.claimSent = false
    anim.scratch.buying = false
    anim.scratch.finishedAt = 0
    anim.scratch.autoWinTriggered = false
end)

-- texturas
local TEX = {}
local SYMBOLS = { "cherry", "lemon", "bell", "bar", "seven", "diamond" }

-- forward declaration: usada por renderPanel pero definida en la seccion de proximidad
local renderInteractPrompt
local isSameCasinoWorldContext
local syncRenderLoop
local startPanelProximityTimer
local stopPanelProximityTimer
local checkPanelDistance

-- ----------------------------------------------------------------------------
--  Utilidades
-- ----------------------------------------------------------------------------
local function lerp(a, b, t) return a + (b - a) * t end
local function clamp(v, mn, mx) return math.max(mn, math.min(mx, v)) end

local function withAlpha(color, alpha)
    return tocolor(
        bitExtract(color, 16, 8),
        bitExtract(color, 8, 8),
        bitExtract(color, 0, 8),
        alpha
    )
end

local function pointIn(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

local drawRoundRect = CasinoUI.drawRoundRect
local drawBorder = CasinoUI.drawBorder

local function uiButton(x, y, w, h, label, opt)
    return CasinoUI.uiButton(panel, x, y, w, h, label, opt)
end

local function uiZone(x, y, w, h)
    return CasinoUI.uiZone(panel, x, y, w, h)
end

-- ----------------------------------------------------------------------------
--  Layout (panel centrado responsive)
-- ----------------------------------------------------------------------------
local L = {}
local BASE_W, BASE_H = 1020, 700

local function computeLayout(panelY)
    L.w = math.floor(BASE_W * uiScale)
    L.h = math.floor(BASE_H * uiScale)
    L.x = math.floor((screenW - L.w) / 2)
    L.y = panelY or math.floor((screenH - L.h) / 2)
    L.headerH = S(96)
    L.tabH = S(36)
    L.footerH = S(98)
    L.contentY = L.y + L.headerH + L.tabH
    L.contentH = L.h - L.headerH - L.tabH - L.footerH
end

addEventHandler("casino:notify", resourceRoot, function(message, kind)
    if kind == "success" then
        -- El SFX de victoria lo reproducen los juegos con win.wav al ganar.
    elseif kind == "error" then CasinoSFX.play("error") end
    if kind == "error" then
        if anim.scratch.buying then anim.scratch.buying = false end
        if minesUI.pendingCashout then minesUI.pendingCashout = false end
        if minesUI.pendingStart then
            minesUI.pendingStart = false
            minesUI.pendingStartSince = 0
        end
    end
end)

local function spawnConfetti(cx, cy, count)
    spawnWinFx(cx, cy, count)
end

-- ----------------------------------------------------------------------------
--  Helpers de config
-- ----------------------------------------------------------------------------
local function getGameDefaults(game)
    local section = CasinoConfig[game]
    return (section and section.defaults) or CasinoConfig.economy or {}
end

local function findCfg(game, id)
    local defs = getGameDefaults(game)
    return {
        id = id or "default",
        name = defs.name or game,
        minBet = tonumber(defs.minBet) or tonumber(CasinoConfig.economy.minBet) or 1000,
        maxBet = tonumber(defs.maxBet) or tonumber(CasinoConfig.economy.maxBet) or 10000000000,
        maxSeats = defs.maxSeats,
        joinCountdownSec = defs.joinCountdownSec
    }
end

local function currentBalance()
    if panel.moneySource == "bank" then return casino.playerState.bank or 0 end
    return casino.playerState.cash or 0
end

local function normalizeConfigId(configId)
    if configId == nil then
        return nil
    end
    local value = tostring(configId)
    if value == "" then
        return nil
    end
    return value:gsub("_dim_%d+$", "")
end

local function findPublicTable(tables, tableId)
    if not tables or tableId == nil or tableId == "" then
        return nil, nil
    end

    if tables[tableId] then
        return tables[tableId], tableId
    end

    local baseId = normalizeConfigId(tableId)
    if baseId and tables[baseId] then
        return tables[baseId], baseId
    end

    for id, data in pairs(tables) do
        if normalizeConfigId(id) == baseId then
            return data, id
        end
    end

    return nil, nil
end

local function getActiveConfigId(game, autoId)
    local id = nil
    if panel.visible and panel.game == game and panel.configId and panel.configId ~= "" then
        id = panel.configId
    elseif panel.nearby and panel.nearby.gameType == game and panel.nearby.configId then
        id = panel.nearby.configId
    elseif autoId and autoId ~= "" then
        id = autoId
    else
        id = panel.configId
    end

    if id and id ~= "" then
        return normalizeConfigId(id) or id
    end
    return nil
end

local function clampBetToMachine()
    local cfg = findCfg(panel.game, getActiveConfigId(panel.game, nil))
    local mn = (cfg and tonumber(cfg.minBet)) or 1000
    local mx = (cfg and tonumber(cfg.maxBet)) or 10000000000
    panel.bet = clamp(panel.bet, mn, mx)
end

-- ----------------------------------------------------------------------------
--  Cartas (blackjack) — estilo casino real
-- ----------------------------------------------------------------------------
local CARD_SUIT = { S = "♠", H = "♥", D = "♦", C = "♣" }
local CARD_RED = { H = true, D = true }

local function drawCard(x, y, w, h, card, faceDown)
    local r = S(8)
    casinoDxDrawRoundedRectangle(x + S(3), y + S(4), w, h, r, tocolor(0, 0, 0, 80))
    casinoDxDrawRoundedRectangle(x, y, w, h, r, tocolor(252, 250, 246, 255), false, tocolor(30, 30, 38, 90))

    if faceDown or not card then
        casinoDxDrawRoundedRectangle(x + S(5), y + S(5), w - S(10), h - S(10), S(6), c({ 96, 18, 28 }, 255))
        casinoDxDrawRoundedRectangle(x + S(9), y + S(9), w - S(18), h - S(18), S(4), c({ 72, 12, 20 }, 255))
        for row = 0, 3 do
            for col = 0, 2 do
                local dx = x + S(14) + col * S(16)
                local dy = y + S(14) + row * S(16)
                drawCasinoIcon("chip", dx, dy, S(10), S(10), c(COL.accent, 160))
            end
        end
        return
    end

    local rank = tostring(card):sub(1, -2)
    local suit = tostring(card):sub(-1)
    local glyph = CARD_SUIT[suit] or "?"
    local col = CARD_RED[suit] and tocolor(196, 32, 48, 255) or tocolor(22, 22, 30, 255)

    dxDrawText(rank, x + S(7), y + S(5), x + w - S(6), y + S(24), col, 1, FONT_BOLD, "left", "top")
    dxDrawText(glyph, x + S(7), y + S(22), x + w - S(6), y + S(40), col, 1, FONT_TEXT, "left", "top")
    dxDrawText(glyph, x, y + S(8), x + w, y + h - S(8), col, 1.25, FONT_TITLE, "center", "center")
    dxDrawText(glyph, x + S(6), y + h - S(38), x + w - S(6), y + h - S(20), col, 1, FONT_TEXT, "right", "bottom")
    dxDrawText(rank, x + S(6), y + h - S(24), x + w - S(6), y + h - S(5), col, 1, FONT_BOLD, "right", "bottom")
end

local function handTotal(hand)
    local total, aces = 0, 0
    for _, c in ipairs(hand or {}) do
        local r = tostring(c):sub(1, -2)
        if r == "A" then total = total + 11; aces = aces + 1
        elseif r == "K" or r == "Q" or r == "J" then total = total + 10
        else total = total + (tonumber(r) or 0) end
    end
    while total > 21 and aces > 0 do total = total - 10; aces = aces - 1 end
    return total
end

-- ----------------------------------------------------------------------------
--  Cabecera + barra de pestañas + pie (controles comunes)
-- ----------------------------------------------------------------------------
local GAME_LABELS = {
    slots     = "Slots",
    blackjack = "Blackjack",
    roulette  = "Ruleta",
    crazytime = "Crazy Time",
    mines     = "Mines",
    scratch   = "Rasca y Gana"
}

local SHARED2325_GAMES = { "mines", "scratch" }
local SHARED2325_ICONS = { mines = "mine", scratch = "scratch" }

local function isShared2325Element(element)
    if not isElement(element) then
        return false
    end

    if getElementData(element, "casino:shared2325") == true then
        return true
    end

    if USE_TARGET then
        local profile = tostring(getElementData(element, "crp_target:profile") or ""):lower()
        if profile == "casino_duo_2325" then
            return true
        end
    end

    return getElementModel(element) == SHARED_MODEL_2325
end

local function getInteractPromptLabel(obj, gameType)
    if isShared2325Element(obj) then
        return INTERACT_PROMPTS.duo2325 or "Minijuegos"
    end
    return INTERACT_PROMPTS[gameType] or GAME_LABELS[gameType] or "Casino"
end

local function abandonMinesSessionIfActive()
    if anim.mines.data and anim.mines.data.active then
        triggerServerEvent("casino:minesAbandon", resourceRoot)
    end
end

local function resetVolatileGameState()
    anim.mines.data = nil
    anim.scratch.result = nil
    anim.scratch.revealed = {}
    anim.scratch.claimSent = false
    anim.scratch.buying = false
    anim.scratch.finishedAt = 0
    anim.scratch.autoWinTriggered = false
    minesUI.pendingCashout = false
    minesUI.pendingStart = false
    minesUI.pendingStartSince = 0
    minesUI.sessionId = 0
    minesUI.showResultUntil = 0
end

local function switchPanelGame(gameType)
    if panel.game == gameType then
        return
    end

    if panel.game == "roulette" then
        resetRouletteClientState()
    end

    if panel.game == "crazytime" then
        CasinoCrazyTime.reset()
    end

    if panel.game == "mines" then
        abandonMinesSessionIfActive()
    end

    panel.game = gameType
    resetVolatileGameState()
    clampBetToMachine()
    CasinoSFX.play("click")
end

local function renderGameTitle()
    local barY = L.y + L.headerH

    if panel.dual2325 then
        local gap = S(12)
        local tabW = (L.w - S(60) - gap) / #SHARED2325_GAMES
        local startX = L.x + S(30)

        for i, game in ipairs(SHARED2325_GAMES) do
            local x = startX + (i - 1) * (tabW + gap)
            if CasinoUI.drawTab(panel, x, barY, tabW, L.tabH, GAME_LABELS[game], SHARED2325_ICONS[game], panel.game == game, 1) then
                switchPanelGame(game)
            end
        end
        return
    end

    dxDrawText(
        GAME_LABELS[panel.game] or "Casino",
        L.x, barY, L.x + L.w, barY + L.tabH,
        c(COL.accent), 1, FONT_TITLE, "center", "center"
    )
end

local function drawChipIcon(x, y, size, fallbackColor)
    if CasinoUI.drawChipIcon(x, y, size, 255) then
        return
    end
    drawCasinoIcon("chip", x, y, size, size, fallbackColor or c(COL.accent))
end

local function renderHeader()
    local logoS = L.headerH - S(28)
    if TEX.logo then
        dxDrawImage(L.x + S(22), L.y + S(14), logoS, logoS, TEX.logo)
    else
        drawChipIcon(L.x + S(22), L.y + S(14), logoS, c(COL.accent))
    end

    dxDrawText("CASINO ROYALE", L.x + S(22) + logoS + S(14), L.y + S(18), L.x + L.w * 0.45, L.y + S(52), c(COL.accent), 1, FONT_TITLE, "left", "top")
    dxDrawText(casino.localName ~= "" and casino.localName or "Jugador", L.x + S(22) + logoS + S(14), L.y + S(50), L.x + L.w * 0.45, L.y + S(78), c(COL.textDim), 1, FONT_TEXT, "left", "top")

    local pillW = S(210)
    local pillH = S(54)
    local pillY = L.y + S(22)
    local bankX = L.x + L.w - pillW - S(118)
    local cashX = bankX - pillW - S(14)

    local cashActive = panel.moneySource == "cash"
    casinoDxDrawRoundedRectangle(cashX, pillY, pillW, pillH, S(12), cashActive and c({ 18, 110, 68 }, 240) or c(COL.card, 235), false, cashActive and c(COL.accent, 200) or c(COL.glassEdge, 90))
    if uiZone(cashX, pillY, pillW, pillH) then panel.moneySource = "cash"; clampBetToMachine() end
    drawCasinoIcon("money", cashX + S(12), pillY + S(14), S(22), S(22), c(COL.text))
    dxDrawText("EFECTIVO", cashX + S(40), pillY + S(8), cashX + pillW, pillY + S(26), c(COL.textDim), 1, FONT_TEXT, "left", "top")
    dxDrawText(formatMoney(casino.playerState.cash), cashX + S(40), pillY + S(26), cashX + pillW - S(8), pillY + pillH, c(COL.text), 1, FONT_BOLD, "left", "center")

    local bankActive = panel.moneySource == "bank"
    casinoDxDrawRoundedRectangle(bankX, pillY, pillW, pillH, S(12), bankActive and c({ 18, 110, 68 }, 240) or c(COL.card, 235), false, bankActive and c(COL.accent, 200) or c(COL.glassEdge, 90))
    if uiZone(bankX, pillY, pillW, pillH) then panel.moneySource = "bank"; clampBetToMachine() end
    drawChipIcon(bankX + S(10), pillY + S(12), S(26), c(COL.text))
    dxDrawText("BANCO", bankX + S(40), pillY + S(8), bankX + pillW, pillY + S(26), c(COL.textDim), 1, FONT_TEXT, "left", "top")
    dxDrawText(formatMoney(casino.playerState.bank), bankX + S(40), pillY + S(26), bankX + pillW - S(8), pillY + pillH, c(COL.text), 1, FONT_BOLD, "left", "center")

    local cs = S(50)
    local cx = L.x + L.w - cs - S(22)
    if uiButton(cx, L.y + S(22), cs, cs, "", { color = c({ 120, 24, 32 }), hoverColor = c(COL.red), icon = "close" }) then
        setPanelVisible(false)
    end
end

-- pie con control de apuesta (para slots, mines, scratch). Devuelve nada.
local function roundBetPreset(value, minBet)
    value = math.floor((tonumber(value) or 0) + 0.5)
    if value <= minBet then
        return minBet
    end

    local magnitude = 10 ^ math.floor(math.log10(math.max(value, 1)))
    local normalized = value / magnitude
    local nice

    if normalized <= 1.5 then
        nice = 1
    elseif normalized <= 3 then
        nice = 2
    elseif normalized <= 7.5 then
        nice = 5
    else
        nice = 10
    end

    return math.max(minBet, math.floor(nice * magnitude + 0.5))
end

local function buildBetPresets(minBet, maxBet, maxButtons)
    maxButtons = maxButtons or 5
    minBet = math.floor(minBet)
    maxBet = math.floor(maxBet)

    if minBet >= maxBet then
        return { minBet }
    end

    local presets = {}
    local seen = {}

    local function push(v)
        v = clamp(math.floor(v + 0.5), minBet, maxBet)
        if not seen[v] then
            seen[v] = true
            presets[#presets + 1] = v
        end
    end

    push(minBet)

    local slots = maxButtons - 1
    for i = 1, slots do
        local t = i / slots
        push(roundBetPreset(minBet + (maxBet - minBet) * t, minBet))
    end

    table.sort(presets)

    while #presets > maxButtons do
        table.remove(presets, math.ceil(#presets / 2))
    end

    if presets[#presets] ~= maxBet then
        push(maxBet)
        while #presets > maxButtons do
            table.remove(presets, #presets - 1)
        end
    end

    table.sort(presets)
    return presets
end

local function formatBetChipLabel(amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount >= 1000000 then
        local millions = amount / 1000000
        if millions == math.floor(millions) then
            return math.floor(millions) .. "M"
        end
        return string.format("%.1fM", millions)
    end
    if amount >= 1000 then
        local thousands = amount / 1000
        if thousands == math.floor(thousands) then
            return math.floor(thousands) .. "k"
        end
        return string.format("%.1fk", thousands)
    end
    return tostring(amount)
end

local function renderBetBar(label)
    local y = L.y + L.h - L.footerH
    local pad = S(10)
    local barH = L.footerH - pad * 2
    local rowY = y + pad
    local btnH = barH - S(18)

    casinoDxDrawRoundedRectangle(L.x + S(8), y + S(4), L.w - S(16), L.footerH - S(8), S(16), c(COL.glass, 235), false, c(COL.glassEdge, 80))
    dxDrawRectangle(L.x + S(24), rowY + S(4), S(4), barH - S(8), c(COL.accent, 220))

    local cfg = findCfg(panel.game, getActiveConfigId(panel.game, nil))
    local mn = (cfg and tonumber(cfg.minBet)) or 1000
    local mx = (cfg and tonumber(cfg.maxBet)) or 10000000000
    local presets = buildBetPresets(mn, mx, 5)

    local labelW = S(128)
    dxDrawText(label or "APUESTA", L.x + S(34), rowY, L.x + S(34) + labelW, rowY + S(22), c(COL.textDim), 0.58 * SY, FONT_BOLD, "left", "top")
    dxDrawText("Min " .. formatBetChipLabel(mn) .. "  ·  Max " .. formatBetChipLabel(mx), L.x + S(34), rowY + S(24), L.x + S(34) + labelW, rowY + barH, c(COL.textDim), 0.48 * SY, FONT_TEXT, "left", "top", true)

    local stepBtnW = S(44)
    local amountW = S(168)
    local ctrlGap = S(8)
    local ctrlX = L.x + S(34) + labelW + S(8)
    local ctrlTotalW = stepBtnW * 2 + amountW + ctrlGap * 2
    local ctrlY = rowY + S(10)

    if uiButton(ctrlX, ctrlY, stepBtnW, btnH, "", { color = c(COL.card), hoverColor = c(COL.cardHov), icon = "remove" }) then
        panel.bet = clamp(panel.bet - mn, mn, mx)
    end

    local amountX = ctrlX + stepBtnW + ctrlGap
    casinoDxDrawRoundedRectangle(amountX, ctrlY, amountW, btnH, S(12), c(COL.card, 240), false, c(COL.accent, 100))
    drawChipIcon(amountX + S(8), ctrlY + btnH / 2 - S(13), S(26), c(COL.accent))
    local betText = formatMoney(panel.bet)
    local betScale = #betText > 13 and (0.72 * SY) or (0.88 * SY)
    dxDrawText(betText, amountX + S(34), ctrlY, amountX + amountW - S(6), ctrlY + btnH, c(COL.accent), betScale, FONT_BOLD, "center", "center", true)

    if uiButton(amountX + amountW + ctrlGap, ctrlY, stepBtnW, btnH, "", { color = c(COL.card), hoverColor = c(COL.cardHov), icon = "add" }) then
        panel.bet = clamp(panel.bet + mn, mn, mx)
    end

    local presetsX = ctrlX + ctrlTotalW + S(16)
    local presetsRight = L.x + L.w - S(18)
    local presetsW = presetsRight - presetsX
    local presetCount = #presets
    local presetGap = S(6)
    local presetBtnW = math.floor((presetsW - presetGap * (presetCount - 1)) / presetCount)
    presetBtnW = clamp(presetBtnW, S(52), S(88))

    local usedW = presetBtnW * presetCount + presetGap * (presetCount - 1)
    local presetStartX = presetsX + math.max(0, math.floor((presetsW - usedW) / 2))

    for i, chipVal in ipairs(presets) do
        local chipX = presetStartX + (i - 1) * (presetBtnW + presetGap)
        local isActive = panel.bet == chipVal
        local chipLabel = formatBetChipLabel(chipVal)
        local chipScale = #chipLabel > 4 and (0.62 * SY) or (0.72 * SY)
        if uiButton(chipX, ctrlY, presetBtnW, btnH, chipLabel, {
            color = isActive and c({ 212, 175, 55 }) or c({ 18, 110, 68 }),
            hoverColor = isActive and c(COL.accentSoft) or c(COL.greenHov),
            hoverTextColor = isActive and tocolor(18, 14, 10, 255) or THEME.white,
            scale = chipScale,
            font = FONT_BOLD,
            clip = true,
        }) then
            panel.bet = chipVal
        end
    end
end

-- ----------------------------------------------------------------------------
--  JUEGO: SLOTS
-- ----------------------------------------------------------------------------
local function renderSlotsResultPanel(resultY, resultH, result, spinning, now)
    local bannerW = math.min(L.w - sv(80), sv(460))
    local bannerX = L.x + L.w / 2 - bannerW / 2

    if spinning then
        casinoDxDrawRoundedRectangle(bannerX, resultY, bannerW, resultH, S(14), c(COL.card, 220), false, c(COL.glassEdge, 90))
        dxDrawText("Girando...", bannerX, resultY, bannerX + bannerW, resultY + resultH, c(COL.accent), 0.82 * SY, FONT_BOLD, "center", "center")
        return
    end

    if not result then
        casinoDxDrawRoundedRectangle(bannerX, resultY, bannerW, resultH, S(14), c(COL.card, 200), false, c(COL.glassEdge, 70))
        dxDrawText("Pulsa GIRAR para jugar", bannerX, resultY, bannerX + bannerW, resultY + resultH, THEME.textDim, 0.62 * SY, FONT_TEXT, "center", "center")
        return
    end

    local payout = tonumber(result.payout) or 0
    if payout > 0 then
        local pulse = 0.5 + 0.5 * math.sin(now / 180)
        casinoDxDrawRoundedRectangle(bannerX, resultY, bannerW, resultH, S(14), c({ 18, 110, 68 }, 235), false, c(COL.accent, math.floor(140 + pulse * 80)))
        dxDrawText("GANASTE", bannerX, resultY + sv(8), bannerX + bannerW, resultY + sv(30), THEME.white, 0.64 * SY, FONT_BOLD, "center", "top")

        local payoutText = formatMoney(payout)
        local payoutScale = #payoutText > 14 and (0.88 * SY) or (1.08 * SY)
        dxDrawText(payoutText, bannerX + sv(12), resultY + sv(28), bannerX + bannerW - sv(12), resultY + sv(62), c(COL.accent), payoutScale, FONT_TITLE, "center", "center", true)

        local mult = tonumber(result.multiplier) or 0
        local multLine = mult > 0 and ("Multiplicador x" .. string.format("%.2f", mult)) or ""
        if multLine ~= "" then
            dxDrawText(multLine, bannerX, resultY + sv(58), bannerX + bannerW, resultY + resultH - sv(6), THEME.text, 0.56 * SY, FONT_TEXT, "center", "top")
        end
    else
        casinoDxDrawRoundedRectangle(bannerX, resultY, bannerW, resultH, S(14), c({ 52, 28, 34 }, 220), false, c(COL.red, 120))
        dxDrawText("SIN PREMIO", bannerX, resultY + sv(12), bannerX + bannerW, resultY + sv(36), THEME.white, 0.72 * SY, FONT_BOLD, "center", "top")
        dxDrawText("Intenta de nuevo", bannerX, resultY + sv(38), bannerX + bannerW, resultY + resultH - sv(8), THEME.textDim, 0.58 * SY, FONT_TEXT, "center", "top")
    end
end

local function renderSlots()
    local a = anim.slots
    local now = getTickCount()

    local footerTop = L.y + L.h - L.footerH
    local spinBtnH = sv(56)
    local spinBtnGap = sv(12)
    local spinBtnY = footerTop - spinBtnH - spinBtnGap
    local spinBtnW = math.min(sv(320), L.w - sv(80))

    local resultH = sv(78)
    local resultGap = sv(10)
    local resultY = spinBtnY - resultH - resultGap

    local titleY = L.contentY + sv(8)
    local reelsTop = titleY + sv(44)
    local reelsBottom = resultY - sv(12)
    local reelsAreaH = math.max(reelsBottom - reelsTop, sv(180))

    local reelH = math.min(sv(340), reelsAreaH)
    local reelW = math.min(sv(138), math.floor(reelH * 0.39))
    local gap = sv(14)
    local totalW = reelW * 5 + gap * 4
    local startX = L.x + L.w / 2 - totalW / 2
    local reelY = reelsTop + math.max(0, math.floor((reelsAreaH - reelH) / 2))
    local cx = L.x + L.w / 2

    dxDrawText("SLOTS VIP", L.x, titleY, L.x + L.w, titleY + sv(36), c(COL.accent), 0.92 * SY, FONT_TITLE, "center", "top")

    CasinoUI.drawReelFrame(startX - sv(16), reelY - sv(16), totalW + sv(32), reelH + sv(32), now)

    for i = 1, 5 do
        local rx = startX + (i - 1) * (reelW + gap)
        drawRoundRect(rx, reelY, reelW, reelH, THEME.card, sv(10))

        local sym
        if a.spinning then
            local settleAt = a.settleTick[i]
            if now < settleAt then
                sym = SYMBOLS[((math.floor(now / 70) + i) % #SYMBOLS) + 1]
                CasinoUI.drawSlotBlurStreak(rx, reelY, reelW, reelH, now, i)
            else
                sym = a.result and a.result.symbols[i] or SYMBOLS[1]
            end
        else
            sym = (a.result and a.result.symbols[i]) or "seven"
        end

        local sz = reelW - sv(30)
        local sIcon = TEX["sym_" .. sym]
        local isWin = false
        if a.result and a.result.winIndices and not a.spinning then
            for _, wi in ipairs(a.result.winIndices) do
                if wi == i then
                    isWin = true
                    break
                end
            end
        end

        if isWin then
            local pulse = 0.5 + 0.5 * math.sin(now / 160)
            local spark = CasinoUI.getTexture("spark")
            if spark then
                local sparkSz = reelW * (0.95 + pulse * 0.25)
                dxDrawImage(
                    rx + (reelW - sparkSz) * 0.5,
                    reelY + (reelH - sparkSz) * 0.5,
                    sparkSz, sparkSz,
                    spark,
                    now * 0.04,
                    0, 0,
                    tocolor(255, 255, 255, math.floor(90 + pulse * 110))
                )
            end
            drawRoundRect(rx + sv(6), reelY + sv(6), reelW - sv(12), reelH - sv(12), tocolor(212, 175, 55, math.floor(40 + pulse * 60)), sv(8))
        end

        if sIcon then
            local extra = a.spinning and (math.sin(now / 50 + i) * sv(6)) or 0
            dxDrawImage(rx + (reelW - sz) / 2, reelY + (reelH - sz) / 2 + extra, sz, sz, sIcon)
        else
            dxDrawText(sym, rx, reelY, rx + reelW, reelY + reelH, THEME.text, 0.8 * SY, FONT_TITLE, "center", "center")
        end
    end

    if a.spinning and now >= a.settleTick[5] + 120 then
        a.spinning = false
        a.finished = true
        if a.result and (a.result.payout or 0) > 0 then
            playWin(a.result.payout, cx, reelY + reelH * 0.5, 70)
        elseif a.result then
            playLose()
        end
    end

    renderSlotsResultPanel(resultY, resultH, a.result, a.spinning, now)

    local canSpin = (not a.spinning) and currentBalance() >= panel.bet
    if uiButton(L.x + L.w / 2 - spinBtnW / 2, spinBtnY, spinBtnW, spinBtnH, a.spinning and "GIRANDO..." or "GIRAR", {
        color = c({ 18, 110, 68 }), hoverColor = c(COL.accent), disabled = not canSpin, scale = 0.95, font = FONT_BOLD
    }) then
        local machineId = getActiveConfigId("slots", nil)
        anim.slots.spinning = true
        anim.slots.finished = false
        anim.slots.result = nil
        local base = getTickCount()
        for i = 1, 5 do anim.slots.settleTick[i] = base + 900 + i * 280 end
        CasinoSFX.play("spin")
        triggerServerEvent("casino:slotsSpin", resourceRoot, machineId, panel.bet, panel.moneySource)
    end

    renderBetBar("APUESTA SLOTS")
end

-- ----------------------------------------------------------------------------
--  JUEGO: BLACKJACK
-- ----------------------------------------------------------------------------
local function getBJTable()
    local t = casino.publicState.blackjack or {}
    local id = getActiveConfigId("blackjack", casino.playerState.autoBlackjackTableId)
    return select(1, findPublicTable(t, id))
end

local function localSeatIndex(tbl)
    if not tbl then return nil end
    for i, seat in ipairs(tbl.seats or {}) do
        if seat.player == casino.localName then return i end
    end
    return nil
end

local function renderBlackjack()
    local tbl = getBJTable()
    local cx = L.x + L.w / 2

    if not tbl then
        dxDrawText("Acercate a una mesa de Blackjack.", L.x, L.contentY, L.x + L.w, L.contentY + L.contentH, THEME.text, 0.8 * SY, FONT_TEXT, "center", "center")
        renderBetBar("APUESTA")
        return
    end

    if tbl.stage == "waiting" then
        bjUI.wasBusted = false
    end

    dxDrawText(tbl.name or "Blackjack", L.x, L.contentY + sv(20), L.x + L.w, L.contentY + sv(54), THEME.gold, 0.8 * SY, FONT_TITLE, "center", "top")

    local stageText = "Esperando jugadores"
    if tbl.stage == "countdown" and tbl.joinCountdownEnd then
        local left = math.max(0, (tbl.joinCountdownEnd or 0) - (casino.publicState.serverTime or 0))
        stageText = "La ronda empieza en " .. left .. "s"
    elseif tbl.stage == "playing" then
        local turnName = tbl.currentSeat and tbl.seats[tbl.currentSeat] and tbl.seats[tbl.currentSeat].player
        stageText = turnName and ("Turno de " .. turnName) or "Ronda en curso"
    elseif tbl.stage == "dealer" then
        local dealerTotal = handTotal(tbl.dealerCards or {})
        if dealerTotal >= 17 then
            stageText = "Crupier se planta con " .. dealerTotal
        else
            stageText = "Crupier pide carta... (" .. dealerTotal .. ")"
        end
    end
    dxDrawText(stageText, L.x, L.contentY + sv(54), L.x + L.w, L.contentY + sv(84), THEME.textDim, 0.6 * SY, FONT_TEXT, "center", "top")

    local cardW, cardH = sv(78), sv(110)
    local dealer = tbl.dealerCards or {}
    local dx0 = cx - (#dealer * (cardW + sv(8))) / 2
    local dy0 = L.contentY + sv(100)
    for i, c in ipairs(dealer) do
        local faceDown = (tbl.stage == "playing" and i == 2)
        drawCard(dx0 + (i - 1) * (cardW + sv(8)), dy0, cardW, cardH, c, faceDown)
    end
    if #dealer > 0 then
        local dt = (tbl.stage == "playing") and "?" or tostring(handTotal(dealer))
        dxDrawText("Crupier: " .. dt, L.x, dy0 + cardH + sv(4), L.x + L.w, dy0 + cardH + sv(30), THEME.text, 0.6 * SY, FONT_TEXT, "center", "top")
    end
    if tbl.stage == "dealer" and #dealer > bjUI.lastDealerCards then
        CasinoSFX.play("card")
    end
    bjUI.lastDealerCards = #dealer

    local seats = tbl.seats or {}
    local n = tbl.maxSeats or #seats
    local seatW = (L.w - sv(120)) / n
    local seatY = L.contentY + L.contentH - sv(220)
    local mySeat = localSeatIndex(tbl)

    for i = 1, n do
        local seat = seats[i] or {}
        local sx = L.x + sv(60) + (i - 1) * seatW
        local occupied = seat.player ~= nil
        local isMine = (seat.player == casino.localName)

        if isMine and seat.busted and not bjUI.wasBusted and tbl.stage == "playing" then
            playLose()
            CasinoFX.shake(400, 8)
            bjUI.banner = {
                text = "TE PASASTE",
                sub = "(" .. handTotal(seat.cards or {}) .. ")",
                kind = "lose",
                untilTick = getTickCount() + 2800,
            }
        end
        if isMine then
            bjUI.wasBusted = seat.busted and tbl.stage ~= "waiting"
        end

        local cardsT = seat.cards or {}
        local startCard = sx + seatW / 2 - (#cardsT * (sv(56) + sv(6))) / 2
        for ci, c in ipairs(cardsT) do
            drawCard(startCard + (ci - 1) * (sv(56) + sv(6)), seatY - sv(96), sv(56), sv(80), c, false)
        end
        if #cardsT > 0 then
            local tot = handTotal(cardsT)
            local tc = seat.busted and THEME.red or THEME.text
            dxDrawText("(" .. tot .. ")", sx, seatY - sv(120), sx + seatW, seatY - sv(96), tc, 0.6 * SY, FONT_TEXT, "center", "top")
        end

        local plateCol = occupied and (isMine and THEME.greenDark or THEME.card) or THEME.cardSoft
        if tbl.stage == "playing" and tbl.currentSeat == i then
            plateCol = THEME.gold
            drawBorder(sx + sv(2), seatY - sv(2), seatW - sv(8), sv(68), THEME.gold, 3)
        end
        drawRoundRect(sx + sv(6), seatY, seatW - sv(12), sv(64), plateCol, sv(8))
        local nameTxt = occupied and seat.player or "Libre"
        local nameCol = (tbl.stage == "playing" and tbl.currentSeat == i) and tocolor(20, 20, 16, 255) or THEME.text
        dxDrawText(nameTxt, sx + sv(6), seatY + sv(6), sx + seatW - sv(6), seatY + sv(34), nameCol, 0.55 * SY, FONT_TEXT, "center", "center")
        if occupied and (seat.bet or 0) > 0 then
            dxDrawText(formatMoney(seat.bet), sx + sv(6), seatY + sv(34), sx + seatW - sv(6), seatY + sv(62), nameCol, 0.55 * SY, FONT_TEXT, "center", "center")
        end

        if not occupied and (tbl.stage == "waiting" or tbl.stage == "countdown") and not mySeat then
            if uiZone(sx + sv(6), seatY, seatW - sv(12), sv(64)) then
                triggerServerEvent("casino:blackjackJoin", resourceRoot, tbl.id, i)
            end
        end
    end

    if bjUI.banner and getTickCount() < (bjUI.banner.untilTick or 0) then
        local b = bjUI.banner
        local by = L.contentY + L.contentH * 0.40
        local bg = b.kind == "win" and c({ 18, 110, 68 }, 230) or (b.kind == "lose" and c({ 120, 24, 32 }, 230) or c(COL.card, 230))
        casinoDxDrawRoundedRectangle(L.x + L.w * 0.18, by, L.w * 0.64, sv(76), S(14), bg, false, c(COL.accent, 200))
        dxDrawText(b.text, L.x, by + sv(10), L.x + L.w, by + sv(44), THEME.white, 1, FONT_HEAVY, "center", "top")
        if b.sub and b.sub ~= "" then
            dxDrawText(b.sub, L.x, by + sv(42), L.x + L.w, by + sv(72), THEME.text, 0.75, FONT_TEXT, "center", "top")
        end
    elseif bjUI.banner then
        bjUI.banner = nil
    end

    renderBetBar("APUESTA")
    local gH = sv(54)
    local gy = L.y + L.h - L.footerH - gH - sv(12)
    local bw = sv(150)
    local startBtn = cx - (bw * 4 + sv(36)) / 2

    if mySeat then
        if tbl.stage == "waiting" or tbl.stage == "countdown" then
            if uiButton(startBtn, gy, bw, gH, "FIJAR APUESTA", { color = THEME.greenDark, hoverColor = THEME.green, disabled = currentBalance() < panel.bet }) then
                triggerServerEvent("casino:blackjackSetBet", resourceRoot, tbl.id, panel.bet, panel.moneySource)
            end
            if uiButton(startBtn + bw + sv(12), gy, bw, gH, "EMPEZAR YA", { color = THEME.gold, hoverColor = THEME.white }) then
                triggerServerEvent("casino:blackjackStartNow", resourceRoot, tbl.id)
            end
            if uiButton(startBtn + (bw + sv(12)) * 2, gy, bw, gH, "SALIR", { color = THEME.redDark, hoverColor = THEME.red, hoverTextColor = THEME.white }) then
                triggerServerEvent("casino:blackjackLeave", resourceRoot, tbl.id)
            end
        elseif tbl.stage == "playing" then
            local myTurn = (tbl.currentSeat == mySeat)
            if uiButton(startBtn, gy, bw, gH, "PEDIR", { color = THEME.greenDark, hoverColor = THEME.green, disabled = not myTurn }) then
                triggerServerEvent("casino:blackjackHit", resourceRoot, tbl.id)
            end
            if uiButton(startBtn + bw + sv(12), gy, bw, gH, "PLANTARSE", { color = THEME.chip, hoverColor = THEME.gold, disabled = not myTurn }) then
                triggerServerEvent("casino:blackjackStand", resourceRoot, tbl.id)
            end
            if uiButton(startBtn + (bw + sv(12)) * 2, gy, bw, gH, "DOBLAR", { color = THEME.greenDark, hoverColor = THEME.green, disabled = not myTurn }) then
                triggerServerEvent("casino:blackjackDouble", resourceRoot, tbl.id)
            end
        end
    else
        dxDrawText("Haz clic en un asiento libre para unirte.", L.x, gy, L.x + L.w, gy + gH, THEME.textDim, 0.65 * SY, FONT_TEXT, "center", "center")
    end
end

-- ----------------------------------------------------------------------------
--  JUEGO: RULETA
-- ----------------------------------------------------------------------------
local RED_NUMBERS = { [1]=true,[3]=true,[5]=true,[7]=true,[9]=true,[12]=true,[14]=true,[16]=true,[18]=true,[19]=true,[21]=true,[23]=true,[25]=true,[27]=true,[30]=true,[32]=true,[34]=true,[36]=true }
local ROULETTE_WHEEL = { 0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26 }
local ROULETTE_POCKETS = #ROULETTE_WHEEL
local ROULETTE_SEG_DEG = 360 / ROULETTE_POCKETS
-- Ajuste fino (grados) si la textura no tiene el 0 exactamente arriba.
local ROULETTE_TEXTURE_OFFSET = 0

-- Mapa numero -> angulo de giro (horario) para que caiga bajo el puntero fijo arriba.
-- Orden europeo horario en la textura; indice i empieza en 0 arriba cuando angulo = 0.
local ROULETTE_ANGLE_BY_NUMBER = {}
for i, num in ipairs(ROULETTE_WHEEL) do
    ROULETTE_ANGLE_BY_NUMBER[num] = (i - 0.5) * ROULETTE_SEG_DEG
end

local function numColor(num)
    if num == 0 then return THEME.green end
    return RED_NUMBERS[num] and THEME.red or THEME.black
end

local function findRoulettePocketIndex(num)
    for i, n in ipairs(ROULETTE_WHEEL) do
        if n == num then return i end
    end
    return 1
end

local function norm360(deg)
    deg = deg % 360
    if deg < 0 then deg = deg + 360 end
    return deg
end

local function rouletteTargetAngle(num)
    local base = ROULETTE_ANGLE_BY_NUMBER[num]
    if base == nil then return norm360(ROULETTE_TEXTURE_OFFSET) end
    return norm360(base + ROULETTE_TEXTURE_OFFSET)
end

-- MTA: rotOffset es relativo al CENTRO de la imagen (0,0 = eje central).
local function drawImageRotatedCenter(cx, cy, w, h, material, rotationDeg, color, postGUI)
    if not material or not isElement(material) then return false end
    local halfW, halfH = w * 0.5, h * 0.5
    dxDrawImage(
        cx - halfW, cy - halfH, w, h,
        material,
        norm360(-rotationDeg),
        0, 0,
        color or tocolor(255, 255, 255, 255),
        postGUI == true
    )
    return true
end

local function drawRoulettePointer(cx, cy, rimR, spinning)
    local tipY = cy - rimR - S(20)
    casinoDxDrawRoundedRectangle(cx - S(11), tipY - S(1), S(22), S(24), S(6), tocolor(0, 0, 0, 70))
    casinoDxDrawRoundedRectangle(cx - S(9), tipY, S(18), S(20), S(5), c(COL.accent, 255))
    dxDrawLine(cx, cy - rimR + S(4), cx, tipY + S(16), c(COL.accent, 230), S(3))
    local ballA = spinning and 185 or 255
    casinoDxDrawRoundedRectangle(cx - S(8), cy - rimR + S(2), S(16), S(16), S(8), tocolor(250, 250, 255, ballA))
end

local function drawRouletteWheel(cx, cy, radius, wheelAngle, spinning)
    local outerR = radius
    local size = outerR * 2
    local imgX, imgY = cx - outerR, cy - outerR

    casinoDxDrawRoundedRectangle(imgX + S(5), imgY + S(8), size, size, outerR, tocolor(0, 0, 0, 85))

    if TEX.roulette_wheel and isElement(TEX.roulette_wheel) then
        local alpha = spinning and 240 or 255
        drawImageRotatedCenter(cx, cy, size, size, TEX.roulette_wheel, wheelAngle, tocolor(255, 255, 255, alpha), false)
    else
        casinoDxDrawRoundedRectangle(imgX, imgY, size, size, outerR, c({ 36, 28, 20 }, 255), false, c(COL.accent, 160))
        dxDrawText("Ruleta", imgX, imgY + outerR - S(12), imgX + size, imgY + outerR + S(12), c(COL.accent), 1, FONT_BOLD, "center", "center")
    end

    drawRoulettePointer(cx, cy, outerR - S(6), spinning)
end

local function rouletteBetKey(betType, betValue)
    local t = tostring(betType or "")
    local v = 0
    if t == "number" or t == "dozen" then
        v = tonumber(betValue) or 0
    end
    return t .. ":" .. tostring(v)
end

local function buildMyRouletteBetMap(tbl)
    local map = {}
    for _, cell in ipairs(tbl.cellBets or {}) do
        local key = cell.key or rouletteBetKey(cell.betType, cell.betValue)
        for _, p in ipairs(cell.players or {}) do
            if p.name == casino.localName then
                map[key] = (map[key] or 0) + (tonumber(p.amount) or 0)
            end
        end
    end
    return map
end

local function myRouletteBetOn(map, betType, betValue)
    return map[rouletteBetKey(betType, betValue)] or 0
end

local function drawRouletteBetMarker(x, y, w, h, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then
        return
    end

    drawBorder(x + sv(2), y + sv(2), w - sv(4), h - sv(4), THEME.gold, 3)
    local label = amount >= 1000000 and (formatMoney(amount)) or (amount >= 1000 and (math.floor(amount / 1000) .. "k") or tostring(math.floor(amount)))
    dxDrawText(label, x + sv(4), y + h - sv(20), x + w - sv(4), y + h - sv(4), THEME.white, 0.48 * SY, FONT_BOLD, "center", "bottom", true)
end

local function showRouletteOutcome(data)
    if not data then
        return
    end

    local payout = tonumber(data.payout) or 0
    local number = tonumber(data.number)

    if data.won and payout > 0 then
        playWin(payout)
        if L and L.w then
            spawnWinFx(L.x + L.w / 2, L.contentY + L.contentH * 0.52, 45)
        end
        rouletteUI.banner = {
            text = "GANASTE " .. formatMoney(payout),
            sub = number and ("Numero " .. tostring(number)) or "",
            kind = "win",
            untilTick = getTickCount() + 3800,
        }
    else
        playLose()
        rouletteUI.banner = {
            text = "SIN PREMIO",
            sub = number and ("Salio " .. tostring(number)) or "",
            kind = "lose",
            untilTick = getTickCount() + 3200,
        }
    end
end

local function flushRoulettePendingResult()
    if rouletteUI.pendingResult then
        local data = rouletteUI.pendingResult
        rouletteUI.pendingResult = nil
        showRouletteOutcome(data)
    end
end

local function finishRouletteSpinDisplay(resultNumber, atTs)
    local ra = anim.roulette
    atTs = tonumber(atTs) or 0
    ra.lastAnimatedAt = atTs
    ra.lastResultAt = atTs
    ra.spinning = false
    ra.resultNumber = tonumber(resultNumber) or 0
    ra.displayNumber = ra.resultNumber
    ra.wheelAngle = norm360(rouletteTargetAngle(ra.resultNumber))
    CasinoSFX.stopRuletaSpin()
end

local function startRouletteSpinAnimation(resultNumber, atTs, elapsedSec)
    atTs = tonumber(atTs) or 0
    local ra = anim.roulette
    if atTs > 0 and ra.lastAnimatedAt == atTs then
        return
    end

    local spinMs = getRouletteSpinMs()
    local spinSec = spinMs / 1000
    elapsedSec = math.max(0, tonumber(elapsedSec) or 0)
    if atTs > 0 then
        local serverElapsed = getServerTime() - atTs
        if serverElapsed > elapsedSec then
            elapsedSec = serverElapsed
        end
    end

    if elapsedSec >= spinSec then
        finishRouletteSpinDisplay(resultNumber, atTs)
        rouletteUI.newRoundUntil = getTickCount() + 2800
        flushDeferredRouletteRoundClock()
        flushRoulettePendingResult()
        return
    end

    ra.lastAnimatedAt = atTs
    ra.lastResultAt = atTs
    ra.spinning = true
    ra.spinTick = getTickCount() - math.floor(elapsedSec * 1000)
    ra.resultNumber = tonumber(resultNumber) or 0
    ra.displayNumber = nil

    local targetMod = rouletteTargetAngle(ra.resultNumber)
    local from = norm360(ra.wheelAngle or 0)
    local delta = (targetMod - from + 360) % 360
    ra.spinFrom = from
    ra.spinTo = from + 360 * (5 + math.random(0, 2)) + delta
    if elapsedSec <= 0 then
        CasinoSFX.playRuletaSpin()
    end
end

local function tryStartRouletteSpinFromState(tbl)
    if not tbl or not tbl.lastResult then
        return
    end

    local atTs = tonumber(tbl.lastResult.at)
    local number = tonumber(tbl.lastResult.number)
    if not atTs or number == nil then
        return
    end

    if atTs ~= tonumber(anim.roulette.lastAnimatedAt) then
        local elapsed = math.max(0, getServerTime() - atTs)
        startRouletteSpinAnimation(number, atTs, elapsed)
    end
end

local function getRouletteTable()
    local t = casino.publicState.roulette or {}
    local id = getActiveConfigId("roulette", casino.playerState.autoRouletteTableId)
    local tbl, resolvedId = findPublicTable(t, id)
    if tbl and panel.visible and panel.game == "roulette" and resolvedId then
        panel.configId = resolvedId
    end
    return tbl
end

local function isRouletteEventForMyTable(data)
    if not data or not data.tableId then
        return true
    end
    local tbl = getRouletteTable()
    if not tbl then
        return false
    end
    return tostring(data.tableId) == tostring(tbl.id)
end

addEvent("casino:rouletteSpin", true)
addEventHandler("casino:rouletteSpin", resourceRoot, function(data)
    if not data or not isRoulettePanelActive() or not isRouletteEventForMyTable(data) then
        return
    end

    if data.spinAt then
        rouletteRoundClock.deferredSpinAt = tonumber(data.spinAt)
    end

    local atTs = tonumber(data.at) or 0
    local elapsed = atTs > 0 and math.max(0, getServerTime() - atTs) or 0
    startRouletteSpinAnimation(data.number, data.at, elapsed)
end)

addEvent("casino:rouletteResult", true)
addEventHandler("casino:rouletteResult", resourceRoot, function(data)
    if not data or not isRoulettePanelActive() or not isRouletteEventForMyTable(data) then
        return
    end

    rouletteUI.pendingResult = data

    local atTs = tonumber(data.at) or 0
    if anim.roulette.spinning then
        return
    end

    if data.number ~= nil then
        if atTs > 0 and anim.roulette.lastAnimatedAt == atTs then
            rouletteUI.newRoundUntil = getTickCount() + 2800
            flushRoulettePendingResult()
        else
            local elapsed = atTs > 0 and math.max(0, getServerTime() - atTs) or 0
            startRouletteSpinAnimation(data.number, data.at, elapsed)
        end
    end
end)

local function placeRouletteBet(betType, betValue)
    local tbl = getRouletteTable()
    if not tbl then
        return
    end

    if anim.roulette.spinning then
        return
    end

    local spinAt = tonumber(tbl.spinAt) or 0
    local lockAt = tonumber(tbl.lockAt) or 0
    local left = getRouletteSecondsLeft(spinAt)
    local serverTime = getServerTime()
    if spinAt > 0 and serverTime >= lockAt and left > 0 and not anim.roulette.spinning then
        return
    end

    triggerServerEvent("casino:roulettePlaceBet", resourceRoot, tbl.id, betType, betValue, panel.bet, panel.moneySource)
end

local function getCachedRouletteBetMap(tbl)
    if not tbl then
        return {}
    end
    local ref = tbl.cellBets
    if rouletteUI.betMapCacheRef == ref then
        return rouletteUI.betMapCacheMap or {}
    end
    local map = buildMyRouletteBetMap(tbl)
    rouletteUI.betMapCacheRef = ref
    rouletteUI.betMapCacheMap = map
    return map
end

local function getRouletteLayoutKey()
    return table.concat({ L.x, L.y, L.w, L.h, L.contentY, L.contentH }, ":")
end

local function ensureRouletteLayoutCache()
    local key = getRouletteLayoutKey()
    if rouletteUI.layoutKey == key and rouletteUI.layout then
        return rouletteUI.layout
    end

    local pad = sv(14)
    local wheelColW = math.floor(L.w * 0.36)
    local wheelColX = L.x + pad
    local boardX = wheelColX + wheelColW + sv(14)
    local boardW = L.x + L.w - boardX - pad
    local wheelR = math.min(
        math.floor(wheelColW * 0.44),
        math.floor((L.contentH - sv(88)) * 0.40),
        sv(122)
    )
    wheelR = math.max(wheelR, sv(86))
    local wcx = wheelColX + wheelColW * 0.5
    local wcy = L.contentY + pad + wheelR + sv(6)
    local feltH = math.min(wheelR * 2 + sv(92), L.contentH - pad * 2)
    local feltY = wcy - wheelR - sv(10)
    local boardY = L.contentY + pad
    local cellH = math.min(sv(40), math.max(sv(28), math.floor((L.contentH - sv(150)) / 4.5)))
    local cols = 12
    local cellW = boardW / (cols + 1)

    local numberCells = {}
    numberCells[#numberCells + 1] = {
        id = "n0",
        x = boardX, y = boardY,
        w = cellW - sv(3), h = cellH * 3 + sv(6),
        betType = "number", betValue = 0, num = 0,
    }
    for col = 0, 11 do
        for row = 0, 2 do
            local num = col * 3 + (3 - row)
            numberCells[#numberCells + 1] = {
                id = "n" .. tostring(num),
                x = boardX + cellW + col * cellW,
                y = boardY + row * cellH,
                w = cellW - sv(3),
                h = cellH - sv(3),
                betType = "number",
                betValue = num,
                num = num,
            }
        end
    end

    local outY = boardY + cellH * 3 + sv(10)
    local outH = math.min(sv(44), cellH + sv(4))
    local thirds = (boardW - cellW) / 3
    local outsideBets = {
        { label = "1ra DOC", betType = "dozen", betValue = 1, x = boardX + cellW, y = outY, w = thirds - sv(4), h = outH, color = THEME.chip },
        { label = "2da DOC", betType = "dozen", betValue = 2, x = boardX + cellW + thirds, y = outY, w = thirds - sv(4), h = outH, color = THEME.chip },
        { label = "3ra DOC", betType = "dozen", betValue = 3, x = boardX + cellW + thirds * 2, y = outY, w = thirds - sv(4), h = outH, color = THEME.chip },
    }
    local outY2 = outY + outH + sv(6)
    local sixth = (boardW - cellW) / 6
    local outsideLabels = {
        {"ROJO", "red", 0, THEME.redDark}, {"NEGRO", "black", 0, THEME.black},
        {"PAR", "even", 0, THEME.chip}, {"IMPAR", "odd", 0, THEME.chip},
        {"1-18", "low", 0, THEME.chip}, {"19-36", "high", 0, THEME.chip},
    }
    for i, lb in ipairs(outsideLabels) do
        outsideBets[#outsideBets + 1] = {
            label = lb[1], betType = lb[2], betValue = lb[3],
            x = boardX + cellW + (i - 1) * sixth,
            y = outY2,
            w = sixth - sv(4),
            h = outH,
            color = lb[4],
        }
    end

    rouletteUI.layout = {
        pad = pad,
        wheelColW = wheelColW,
        wheelColX = wheelColX,
        boardX = boardX,
        boardW = boardW,
        wheelR = wheelR,
        wcx = wcx,
        wcy = wcy,
        feltH = feltH,
        feltY = feltY,
        boardY = boardY,
        cellH = cellH,
        numberCells = numberCells,
        outsideBets = outsideBets,
        outY2 = outY2,
        outH = outH,
        infoY = outY2 + outH + sv(10),
        listMaxY = L.y + L.h - L.footerH - sv(8),
    }
    rouletteUI.layoutKey = key
    return rouletteUI.layout
end

local function findRouletteHoverId(layout)
    local hx, hy = panel.cursorX, panel.cursorY
    for _, cell in ipairs(layout.numberCells) do
        if pointIn(hx, hy, cell.x, cell.y, cell.w, cell.h) then
            return cell.id
        end
    end
    return nil
end

local function processRouletteBoardClick(layout, locked)
    if locked or not panel.frameClick then
        return
    end
    local fx, fy = panel.frameClick.x, panel.frameClick.y
    for _, cell in ipairs(layout.numberCells) do
        if pointIn(fx, fy, cell.x, cell.y, cell.w, cell.h) then
            panel.frameClick = nil
            placeRouletteBet(cell.betType, cell.betValue)
            if CasinoSFX then CasinoSFX.play("click") end
            return
        end
    end
end

local function drawRouletteNumberCell(cell, betAmount, hovered)
    local col = numColor(cell.num)
    if ROULETTE_SIMPLE_CELLS then
        dxDrawRectangle(cell.x, cell.y, cell.w, cell.h, col)
    else
        drawRoundRect(cell.x, cell.y, cell.w, cell.h, col, sv(5))
    end
    if hovered then
        drawBorder(cell.x, cell.y, cell.w, cell.h, THEME.gold, 2)
    end
    drawRouletteBetMarker(cell.x, cell.y, cell.w, cell.h, betAmount)
    dxDrawText(
        tostring(cell.num),
        cell.x, cell.y, cell.x + cell.w, cell.y + cell.h,
        THEME.white, 0.52 * SY, FONT_TEXT, "center", "center"
    )
end

local function drawRouletteOutsideBets(layout, betMap, locked)
    for _, btn in ipairs(layout.outsideBets) do
        local amount = myRouletteBetOn(betMap, btn.betType, btn.betValue)
        if locked then
            dxDrawRectangle(btn.x, btn.y, btn.w, btn.h, btn.color)
            dxDrawText(btn.label, btn.x, btn.y, btn.x + btn.w, btn.y + btn.h, THEME.white, 0.52 * SY, FONT_TEXT, "center", "center")
        elseif uiButton(btn.x, btn.y, btn.w, btn.h, btn.label, {
            color = btn.color, hoverColor = THEME.gold, scale = 0.52 * SY, disabled = false,
        }) then
            placeRouletteBet(btn.betType, btn.betValue)
        end
        drawRouletteBetMarker(btn.x, btn.y, btn.w, btn.h, amount)
    end
end

local function drawRouletteOutcomeBanner()
    if rouletteUI.banner and getTickCount() < (rouletteUI.banner.untilTick or 0) then
        local b = rouletteUI.banner
        local by = L.contentY + sv(8)
        local bg = b.kind == "win" and c({ 18, 110, 68 }, 230) or c({ 120, 24, 32 }, 230)
        casinoDxDrawRoundedRectangle(L.x + L.w * 0.22, by, L.w * 0.56, sv(58), S(12), bg, false, c(COL.accent, 180))
        dxDrawText(b.text, L.x, by + sv(8), L.x + L.w, by + sv(34), THEME.white, 1, FONT_HEAVY, "center", "top")
        if b.sub and b.sub ~= "" then
            dxDrawText(b.sub, L.x, by + sv(32), L.x + L.w, by + sv(54), THEME.text, 0.75, FONT_TEXT, "center", "top")
        end
    elseif rouletteUI.banner then
        rouletteUI.banner = nil
    end
end

local function renderRoulette()
    local tbl = getRouletteTable()
    if not tbl then
        dxDrawText("Acercate a una ruleta.", L.x, L.contentY, L.x + L.w, L.contentY + L.contentH, THEME.text, 0.8 * SY, FONT_TEXT, "center", "center")
        renderBetBar("FICHA")
        return
    end

    local layout = ensureRouletteLayoutCache()
    local now = getTickCount()
    local ra = anim.roulette
    local spinMs = getRouletteSpinMs()

    if not ra.spinning then
        local atTs = tbl.lastResult and tonumber(tbl.lastResult.at)
        if atTs and atTs ~= tonumber(ra.lastAnimatedAt) then
            tryStartRouletteSpinFromState(tbl)
        end
    end

    if ra.spinning then
        local p = clamp((now - ra.spinTick) / spinMs, 0, 1)
        local eased = 1 - (1 - p) ^ 4
        ra.wheelAngle = ra.spinFrom + (ra.spinTo - ra.spinFrom) * eased
        if p >= 1 then
            ra.spinning = false
            ra.wheelAngle = norm360(ra.spinTo)
            ra.displayNumber = ra.resultNumber
            CasinoSFX.stopRuletaSpin()
            CasinoSFX.play("roulette")
            rouletteUI.newRoundUntil = getTickCount() + 2800
            flushDeferredRouletteRoundClock(tbl.spinAt)
            flushRoulettePendingResult()
        end
    else
        ra.wheelAngle = norm360(ra.wheelAngle or 0)
        if tbl.lastResult and tbl.lastResult.number ~= nil then
            ra.displayNumber = tbl.lastResult.number
        end
    end

    CasinoUI.drawFeltTable(layout.wheelColX, layout.feltY, layout.wheelColW, layout.feltH, 1)
    drawRouletteWheel(layout.wcx, layout.wcy, layout.wheelR, ra.wheelAngle, ra.spinning)

    local spinAt = tonumber(tbl.spinAt) or 0
    local lockAt = tonumber(tbl.lockAt) or 0

    if spinAt > 0 and spinAt ~= ra.knownSpinAt then
        if ra.spinning then
            rouletteRoundClock.deferredSpinAt = spinAt
        elseif ra.knownSpinAt and ra.knownSpinAt > 0 then
            rouletteUI.newRoundUntil = now + 2800
            syncRouletteRoundClock(spinAt)
        else
            syncRouletteRoundClock(spinAt)
        end
        ra.knownSpinAt = spinAt
    elseif not ra.spinning and not rouletteRoundClock.deferredSpinAt and spinAt > 0 then
        syncRouletteRoundClock(spinAt)
    end

    local left = ra.spinning and 0 or getRouletteSecondsLeftFromClock()
    if not ra.spinning and rouletteRoundClock.spinAt <= 0 and spinAt > 0 then
        left = getRouletteSecondsLeft(spinAt)
    end

    local serverTime = getServerTime()
    local locked = ra.spinning or (serverTime >= lockAt and spinAt > 0 and left > 0)

    local statusY = layout.wcy + layout.wheelR + sv(12)
    if ra.spinning then
        dxDrawText("Girando la ruleta...", layout.wheelColX, statusY, layout.wheelColX + layout.wheelColW, statusY + sv(28), c(COL.accent), 1, FONT_BOLD, "center", "top")
        statusY = statusY + sv(30)
    elseif ra.displayNumber ~= nil then
        local rc = numColor(ra.displayNumber)
        if ROULETTE_SIMPLE_CELLS then
            dxDrawRectangle(layout.wcx - S(48), statusY, S(96), S(36), rc)
        else
            casinoDxDrawRoundedRectangle(layout.wcx - S(48), statusY, S(96), S(36), S(10), rc, false, c(COL.accent, 120))
        end
        dxDrawText("CAE: " .. tostring(ra.displayNumber), layout.wheelColX, statusY, layout.wheelColX + layout.wheelColW, statusY + sv(36), THEME.white, 1, FONT_BOLD, "center", "center")
        statusY = statusY + sv(40)
    end

    local statusLine
    if spinAt <= 0 then
        statusLine = "Sincronizando mesa..."
    elseif ra.spinning then
        statusLine = "Espera el resultado..."
    elseif left <= 0 and spinAt > 0 then
        local pendingAt = tbl.lastResult and tonumber(tbl.lastResult.at)
        if pendingAt and pendingAt ~= tonumber(ra.lastAnimatedAt) then
            statusLine = "Girando..."
        else
            statusLine = "Sacando numero..."
        end
    elseif locked then
        statusLine = "APUESTAS CERRADAS · Giro en " .. left .. "s"
    elseif getTickCount() < (rouletteUI.newRoundUntil or 0) then
        statusLine = "Nueva ronda · Gira en " .. left .. "s"
    else
        statusLine = "Apostar · Gira en " .. left .. "s"
    end

    dxDrawText(
        statusLine,
        layout.wheelColX, statusY, layout.wheelColX + layout.wheelColW, statusY + sv(24),
        locked and c(COL.red) or c(COL.accent), 1, FONT_TEXT, "center", "top"
    )

    if locked then
        dxDrawRectangle(layout.wheelColX + sv(8), statusY + sv(28), layout.wheelColW - sv(16), sv(36), THEME.redDark)
        dxDrawText("RETIRAR FICHAS", layout.wheelColX + sv(8), statusY + sv(28), layout.wheelColX + layout.wheelColW - sv(8), statusY + sv(64), THEME.textDim, 0.58 * SY, FONT_TEXT, "center", "center")
    elseif uiButton(layout.wheelColX + sv(8), statusY + sv(28), layout.wheelColW - sv(16), sv(36), "RETIRAR FICHAS", {
        color = THEME.redDark, hoverColor = THEME.red, hoverTextColor = THEME.white, scale = 0.58 * SY, disabled = false,
    }) then
        triggerServerEvent("casino:rouletteClearBets", resourceRoot, tbl.id)
    end

    renderBetBar("FICHA")

    if not (ROULETTE_LITE_SPIN and ra.spinning) then
        local betMap = getCachedRouletteBetMap(tbl)
        local hoverId = locked and nil or findRouletteHoverId(layout)

        for _, cell in ipairs(layout.numberCells) do
            drawRouletteNumberCell(cell, myRouletteBetOn(betMap, cell.betType, cell.betValue), hoverId == cell.id)
        end
        processRouletteBoardClick(layout, locked)
        drawRouletteOutsideBets(layout, betMap, locked)

        dxDrawText("Tus apuestas en mesa:", layout.boardX, layout.infoY, layout.boardX + layout.boardW, layout.infoY + sv(20), THEME.gold, 0.58 * SY, FONT_TEXT, "left", "top")
        local listY = layout.infoY + sv(22)
        local listedMine = false
        for _, cell in ipairs(tbl.cellBets or {}) do
            for _, p in ipairs(cell.players or {}) do
                if p.name == casino.localName then
                    listedMine = true
                    if listY + sv(20) > layout.listMaxY then break end
                    local cellLabel = cell.betType
                    if cell.betType == "number" or cell.betType == "dozen" then
                        cellLabel = cell.betType .. " " .. tostring(cell.betValue)
                    end
                    dxDrawText(cellLabel .. ": " .. formatMoney(p.amount), layout.boardX, listY, layout.boardX + layout.boardW, listY + sv(20), THEME.text, 0.48 * SY, FONT_TEXT, "left", "top")
                    listY = listY + sv(20)
                end
            end
        end
        if not listedMine then
            dxDrawText("Sin fichas colocadas.", layout.boardX, listY, layout.boardX + layout.boardW, listY + sv(20), THEME.textDim, 0.48 * SY, FONT_TEXT, "left", "top")
            listY = listY + sv(20)
        end

        dxDrawText("Otros jugadores:", layout.boardX, listY + sv(4), layout.boardX + layout.boardW, listY + sv(24), THEME.textDim, 0.52 * SY, FONT_TEXT, "left", "top")
        listY = listY + sv(24)
        for _, pb in ipairs(tbl.players or {}) do
            if pb.name ~= casino.localName then
                if listY + sv(20) > layout.listMaxY then break end
                dxDrawText(pb.name .. ": " .. formatMoney(pb.total), layout.boardX, listY, layout.boardX + layout.boardW, listY + sv(20), THEME.textDim, 0.48 * SY, FONT_TEXT, "left", "top")
                listY = listY + sv(20)
            end
        end
    end

    drawRouletteOutcomeBanner()
end

-- ----------------------------------------------------------------------------
--  JUEGO: MINES
-- ----------------------------------------------------------------------------
local function renderMines()
    local now = getTickCount()
    if minesUI.pendingStart and minesUI.pendingStartSince > 0 and now - minesUI.pendingStartSince > 8000 then
        minesUI.pendingStart = false
        minesUI.pendingStartSince = 0
    end
    if minesUI.showResultUntil > 0 and now > minesUI.showResultUntil then
        anim.mines.data = nil
        minesUI.showResultUntil = 0
    end

    local d = anim.mines.data
    local gridSize = (CasinoConfig.mines and CasinoConfig.mines.gridSize) or 25
    local side = math.floor(math.sqrt(gridSize) + 0.5)
    local now = getTickCount()

    dxDrawText("MINES", L.x, L.contentY + sv(8), L.x + L.w, L.contentY + sv(48), THEME.gold, 0.85 * SY, FONT_TITLE, "center", "top")

    -- tablero (centro-izquierda)
    local boardSize = math.min(L.contentH - sv(80), sv(560))
    local bx = L.x + sv(60)
    local by = L.contentY + sv(60)
    local cell = boardSize / side
    casinoDxDrawRoundedRectangle(bx - S(14), by - S(14), boardSize + S(28), boardSize + S(28), S(14), c(COL.felt, 250), false, c(COL.feltEdge, 200))

    local active = d and d.active
    local board = d and d.board
    local revealedSet = {}
    if d and d.revealedLocal then revealedSet = d.revealedLocal end

    for i = 1, gridSize do
        local r = math.floor((i - 1) / side)
        local c = (i - 1) % side
        local x = bx + c * cell
        local y = by + r * cell
        local pad = sv(6)
        local cw = cell - pad * 2

        local isRevealed = revealedSet[i]
        local content = board and board[i]   -- "gem"/"mine" cuando termina
        local cellCol = THEME.card

        local hover = pointIn(panel.cursorX, panel.cursorY, x + pad, y + pad, cw, cw)
        if active and not isRevealed and hover then cellCol = THEME.cardSoft end
        if isRevealed and not content then cellCol = THEME.greenDark end

        drawRoundRect(x + pad, y + pad, cw, cw, cellCol, sv(8))

        -- contenido al terminar
        if content == "mine" then
            if TEX.bomb then dxDrawImage(x + pad + cw * 0.15, y + pad + cw * 0.15, cw * 0.7, cw * 0.7, TEX.bomb) end
        elseif content == "gem" or (isRevealed and not content) then
            local pop = 1
            if anim.mines.lastIndex == i then
                pop = clamp((now - anim.mines.popTick) / 220, 0.4, 1)
            end
            if TEX.gem then dxDrawImage(x + pad + cw * (1 - 0.7 * pop) / 2, y + pad + cw * (1 - 0.7 * pop) / 2, cw * 0.7 * pop, cw * 0.7 * pop, TEX.gem) end
        end

        -- click
        if active and not isRevealed and not (board) then
            if uiZone(x + pad, y + pad, cw, cw) then
                d.revealedLocal = d.revealedLocal or {}
                triggerServerEvent("casino:minesPick", resourceRoot, i)
            end
        end
    end

    -- panel lateral derecho
    local px = bx + boardSize + sv(50)
    local pw = L.x + L.w - px - sv(40)
    local py = L.contentY + sv(60)
    drawRoundRect(px, py, pw, boardSize + sv(28), THEME.card, sv(12))

    dxDrawText("MULTIPLICADOR", px, py + sv(18), px + pw, py + sv(44), THEME.textDim, 0.55 * SY, FONT_TEXT, "center", "top")
    local curMult = (d and d.currentMultiplier) or 1.0
    dxDrawText("x" .. string.format("%.2f", curMult), px, py + sv(44), px + pw, py + sv(96), THEME.gold, 1.2 * SY, FONT_TITLE, "center", "top")

    if d and d.active then
        dxDrawText("Retiro disponible:", px, py + sv(120), px + pw, py + sv(146), THEME.textDim, 0.55 * SY, FONT_TEXT, "center", "top")
        dxDrawText(formatMoney(d.cashout or 0), px, py + sv(146), px + pw, py + sv(186), THEME.green, 0.9 * SY, FONT_TITLE, "center", "top")
        dxDrawText("Siguiente: x" .. string.format("%.2f", d.nextMultiplier or curMult), px, py + sv(196), px + pw, py + sv(224), THEME.text, 0.55 * SY, FONT_TEXT, "center", "top")

        if uiButton(px + sv(20), py + boardSize - sv(60), pw - sv(40), sv(64), minesUI.pendingCashout and "COBRANDO..." or ("RETIRAR " .. formatMoney(d.cashout or 0)), {
            color = THEME.green, hoverColor = THEME.gold, scale = 0.62 * SY, disabled = minesUI.pendingCashout or (d.safePicked or 0) <= 0
        }) then
            minesUI.pendingCashout = true
            triggerServerEvent("casino:minesCashout", resourceRoot)
        end
    else
        -- selección de minas
        dxDrawText("Nº de bombas: " .. minesUI.mineCount, px, py + sv(130), px + pw, py + sv(158), THEME.text, 0.6 * SY, FONT_TEXT, "center", "top")
        local bw = sv(60)
        if uiButton(px + pw / 2 - bw - sv(40), py + sv(160), bw, sv(48), "-", { color = THEME.chip }) then
            minesUI.mineCount = clamp(minesUI.mineCount - 1, (CasinoConfig.mines and CasinoConfig.mines.minMines) or 1, (CasinoConfig.mines and CasinoConfig.mines.maxMines) or 24)
        end
        if uiButton(px + pw / 2 + sv(40), py + sv(160), bw, sv(48), "+", { color = THEME.chip }) then
            minesUI.mineCount = clamp(minesUI.mineCount + 1, (CasinoConfig.mines and CasinoConfig.mines.minMines) or 1, (CasinoConfig.mines and CasinoConfig.mines.maxMines) or 24)
        end

        if uiButton(px + sv(20), py + boardSize - sv(60), pw - sv(40), sv(64), minesUI.pendingStart and "INICIANDO..." or "INICIAR PARTIDA", {
            color = THEME.green, hoverColor = THEME.gold, scale = 0.62 * SY,
            disabled = minesUI.pendingStart or currentBalance() < panel.bet
        }) then
            minesUI.startNonce = (minesUI.startNonce or 0) + 1
            minesUI.pendingStart = true
            minesUI.pendingStartSince = getTickCount()
            local cfg = findCfg("mines", getActiveConfigId("mines", nil))
            triggerServerEvent("casino:minesStart", resourceRoot, cfg and cfg.id, panel.bet, minesUI.mineCount, panel.moneySource, minesUI.startNonce)
        end
    end

    renderBetBar("APUESTA MINES")
end

-- ----------------------------------------------------------------------------
--  JUEGO: RASCA Y GANA
-- ----------------------------------------------------------------------------
local function scratchGetEarlyWin(sa)
    if not sa.result or not sa.result.cells then
        return nil
    end
    local counts = {}
    for i = 1, 9 do
        if sa.revealed[i] then
            local sym = sa.result.cells[i]
            if sym then
                counts[sym] = (counts[sym] or 0) + 1
                if counts[sym] >= 3 then
                    return sym
                end
            end
        end
    end
    return nil
end

local function scratchRevealAll(sa)
    for i = 1, 9 do
        sa.revealed[i] = true
    end
end

local function scratchTryAutoFinish(sa, now)
    if not sa.result or sa.claimSent then
        return false
    end

    local earlyWin = scratchGetEarlyWin(sa)
    if earlyWin and (sa.result.payout or 0) > 0 then
        if not sa.autoWinTriggered then
            sa.autoWinTriggered = true
            scratchRevealAll(sa)
        end
        return true
    end

    local allOpen = true
    for i = 1, 9 do
        if not sa.revealed[i] then
            allOpen = false
            break
        end
    end
    return allOpen
end

local function renderScratch()
    local now = getTickCount()
    local sa = anim.scratch

    if sa.finishedAt > 0 and now - sa.finishedAt > 3500 then
        anim.scratch.result = nil
        anim.scratch.revealed = {}
        anim.scratch.celebrated = false
        anim.scratch.claimSent = false
        anim.scratch.finishedAt = 0
        anim.scratch.autoWinTriggered = false
        sa = anim.scratch
    end

    dxDrawText("RASCA Y GANA", L.x, L.contentY + sv(8), L.x + L.w, L.contentY + sv(48), THEME.gold, 0.85 * SY, FONT_TITLE, "center", "top")
    dxDrawText("Rasca las casillas. Tres iguales = premio al instante.", L.x, L.contentY + sv(46), L.x + L.w, L.contentY + sv(72), THEME.textDim, 0.62 * SY, FONT_TEXT, "center", "top")

    local gW, gH = sv(300), sv(56)
    local gy = L.y + L.h - L.footerH - gH - sv(12)
    local statusY = gy - sv(46)

    local cardTop = L.contentY + sv(78)
    local cardMaxH = statusY - cardTop - sv(10)
    local cardSize = math.min(cardMaxH, L.w - sv(100), sv(400))
    cardSize = math.max(cardSize, sv(180))
    local bx = L.x + L.w / 2 - cardSize / 2
    local by = cardTop
    CasinoUI.drawFeltTable(bx - S(18), by - S(18), cardSize + S(36), cardSize + S(36), 1)

    local side = 3
    local cell = cardSize / side
    local cells = sa.result and sa.result.cells or {}

    -- Fase 1: clicks de raspar
    if sa.result and not sa.claimSent then
        for i = 1, 9 do
            if not sa.revealed[i] then
                local r = math.floor((i - 1) / side)
                local c = (i - 1) % side
                local x = bx + c * cell
                local y = by + r * cell
                local pad = sv(8)
                local cw = cell - pad * 2
                if uiZone(x + pad, y + pad, cw, cw) then
                    sa.revealed[i] = true
                    CasinoSFX.play("scratch")
                end
            end
        end
    end

    scratchTryAutoFinish(sa, now)

    local earlyWin = scratchGetEarlyWin(sa)
    local allRevealed = sa.result ~= nil
    if allRevealed then
        for i = 1, 9 do
            if not sa.revealed[i] then
                allRevealed = false
                break
            end
        end
    end

    local winHighlight = sa.result and sa.result.winSymbol

    -- Fase 2: dibujar casillas
    for i = 1, 9 do
        local r = math.floor((i - 1) / side)
        local c = (i - 1) % side
        local x = bx + c * cell
        local y = by + r * cell
        local pad = sv(8)
        local cw = cell - pad * 2

        drawRoundRect(x + pad, y + pad, cw, cw, THEME.card, sv(8))

        local revealed = sa.revealed[i]
        local sym = cells[i]
        if revealed and sym then
            local isWinCell = winHighlight and sym == winHighlight and (sa.result.payout or 0) > 0 and (earlyWin or allRevealed)
            if isWinCell then
                local pulse = 0.5 + 0.5 * math.sin(now / 150)
                local spark = CasinoUI.getTexture("spark")
                if spark then
                    local sparkSz = cw * (1.05 + pulse * 0.2)
                    dxDrawImage(
                        x + pad + (cw - sparkSz) * 0.5,
                        y + pad + (cw - sparkSz) * 0.5,
                        sparkSz, sparkSz,
                        spark,
                        now * 0.035,
                        0, 0,
                        tocolor(255, 255, 255, math.floor(80 + pulse * 100))
                    )
                end
                drawRoundRect(x + pad, y + pad, cw, cw, tocolor(212, 175, 55, math.floor(40 + pulse * 70)), sv(8))
            end
            local icon = TEX["sym_" .. sym]
            if icon then dxDrawImage(x + pad + cw * 0.12, y + pad + cw * 0.12, cw * 0.76, cw * 0.76, icon) end
        else
            drawRoundRect(x + pad, y + pad, cw, cw, tocolor(120, 124, 120, 255), sv(8))
            if TEX.scratch_star then dxDrawImage(x + pad + cw * 0.28, y + pad + cw * 0.28, cw * 0.44, cw * 0.44, TEX.scratch_star) end
        end
    end

    if sa.result and allRevealed and not sa.claimSent then
        sa.claimSent = true
        sa.celebrated = true
        sa.finishedAt = now
        triggerServerEvent("casino:scratchClaim", resourceRoot)
        if (sa.result.payout or 0) > 0 then
            playWin(sa.result.payout, L.x + L.w / 2, by, 80)
        end
    end

    if sa.result then
        if earlyWin and (sa.result.payout or 0) > 0 then
            dxDrawText("TRIO! GANASTE " .. formatMoney(sa.result.payout) .. "!", L.x, statusY, L.x + L.w, statusY + sv(36), THEME.green, 0.9 * SY, FONT_BOLD, "center", "center")
        elseif allRevealed then
            if (sa.result.payout or 0) > 0 then
                dxDrawText("GANASTE " .. formatMoney(sa.result.payout) .. "!", L.x, statusY, L.x + L.w, statusY + sv(36), THEME.green, 0.9 * SY, FONT_BOLD, "center", "center")
            else
                dxDrawText("Sin suerte esta vez.", L.x, statusY, L.x + L.w, statusY + sv(36), THEME.textDim, 0.68 * SY, FONT_TEXT, "center", "center")
            end
        end
    end

    renderBetBar("PRECIO CARTON")
    local stillScratching = sa.result and not sa.claimSent and not allRevealed
    local cardBusy = stillScratching or sa.buying
    local btnText = sa.buying and "COMPRANDO..." or (stillScratching and "RASCA EL CARTON..." or (sa.result and not sa.buying and "NUEVO CARTON" or "COMPRAR CARTON"))
    if uiButton(L.x + L.w / 2 - gW / 2, gy, gW, gH, btnText, {
        color = THEME.green, hoverColor = THEME.gold, disabled = cardBusy or currentBalance() < panel.bet, scale = 0.8 * SY
    }) then
        if sa.claimSent or sa.finishedAt > 0 then
            anim.scratch.result = nil
            anim.scratch.revealed = {}
            anim.scratch.claimSent = false
            anim.scratch.celebrated = false
            anim.scratch.finishedAt = 0
            anim.scratch.autoWinTriggered = false
            sa = anim.scratch
        end
        sa.buying = true
        local cfg = findCfg("scratch", getActiveConfigId("scratch", nil))
        triggerServerEvent("casino:scratchBuy", resourceRoot, cfg and cfg.id, panel.bet, panel.moneySource)
    end
end

-- ----------------------------------------------------------------------------
--  Render principal
-- ----------------------------------------------------------------------------
local lastFrameTick = getTickCount()
local function renderPanel()
    -- aviso "Pulsa E" cuando el panel esta cerrado pero hay un objeto cerca
    if not panel.visible then
        if not USE_TARGET then
            renderInteractPrompt()
        end
        return
    end

    local now = getTickCount()
    local dt = now - lastFrameTick
    lastFrameTick = now

    -- cursor
    if isCursorShowing() then
        local cx, cy = getCursorPosition()
        panel.cursorX = (cx or 0) * screenW
        panel.cursorY = (cy or 0) * screenH
    end

    -- preparar click del frame
    panel.frameClick = panel.pendingClick
    panel.pendingClick = nil

    computeLayout()
    local appear = clamp((now - panel.openTick) / 220, 0, 1)
    if appear >= 1 then
        appear = 1
    end
    local targetY = math.floor((screenH - L.h) / 2)
    local shakeX, shakeY = CasinoFX.getShakeOffset()
    local animY = targetY
    if appear < 1 then
        local eased = getEasingValue(appear, "OutQuad")
        animY = interpolateBetween(targetY + S(24), 0, 0, targetY, 0, 0, eased, "Linear")
    end
    computeLayout(animY + shakeY)
    L.x = L.x + shakeX

    CasinoFX.drawFlashes()
    CasinoUI.drawPanelFrame(L.x, L.y, L.w, L.h, appear, L.headerH)
    L.contentY = L.y + L.headerH + L.tabH
    L.contentH = L.h - L.headerH - L.tabH - L.footerH

    renderHeader()
    renderGameTitle()

    CasinoUI.drawPanelContentArea(L.x + S(12), L.contentY + S(4), L.w - S(24), L.contentH - S(8), appear)

    if panel.game == "slots" then renderSlots()
    elseif panel.game == "blackjack" then renderBlackjack()
    elseif panel.game == "roulette" then renderRoulette()
    elseif panel.game == "crazytime" then CasinoCrazyTime.render()
    elseif panel.game == "mines" then renderMines()
    elseif panel.game == "scratch" then renderScratch()
    else
        dxDrawText("Selecciona un juego.", L.x, L.contentY, L.x + L.w, L.contentY + L.contentH, THEME.text, 0.8 * SY, FONT_TEXT, "center", "center")
    end

    CasinoFX.update(dt, uiScale, uiScale)

    -- si quedó un click sin consumir, se descarta
    panel.frameClick = nil
end

-- ----------------------------------------------------------------------------
--  Mostrar / ocultar
-- ----------------------------------------------------------------------------
function openCasinoFromElement(element, forceGameType)
    if not isElement(element) then
        return false
    end

    panel.dual2325 = isShared2325Element(element)

    local gameType = forceGameType
    if not gameType then
        gameType = getElementData(element, "casino:gameType")
    end
    if not gameType then
        local profile = tostring(getElementData(element, "crp_target:profile") or ""):lower()
        if profile:sub(1, 12) == "casino_slots" then
            gameType = "slots"
        else
            local profileMap = {
                casino_blackjack = "blackjack",
                casino_roulette = "roulette",
                casino_crazytime = "crazytime",
                casino_duo_2325 = "mines",
                casino_mines = "mines",
                casino_scratch = "scratch",
            }
            gameType = profileMap[profile]
        end
    end

    if panel.dual2325 then
        if gameType ~= "mines" and gameType ~= "scratch" then
            gameType = (CasinoConfig.interaction
                and CasinoConfig.interaction.sharedModel2325
                and CasinoConfig.interaction.sharedModel2325.defaultGameType) or "mines"
        end
    end

    if not gameType then
        return false
    end

    panel.game = gameType
    local rawConfigId = getElementData(element, "casino:configId")
    if not rawConfigId or rawConfigId == "" then
        rawConfigId = "obj_" .. tostring(getElementID(element))
    end
    panel.configId = normalizeConfigId(rawConfigId) or rawConfigId
    panel.nearby = {
        gameType = gameType,
        object = element,
        configId = panel.configId,
    }
    clampBetToMachine()
    setPanelVisible(true)
    return true
end

addEvent("crp_casino:targetOpen", true)
addEventHandler("crp_casino:targetOpen", root, function(element, optionId)
    if not USE_TARGET or panel.visible then
        return
    end

    local forcedGame = nil
    if optionId == "jugar_mines" then
        forcedGame = "mines"
    elseif optionId == "jugar_scratch" then
        forcedGame = "scratch"
    elseif optionId ~= "jugar" then
        return
    end

    openCasinoFromElement(element, forcedGame)
end)

function setPanelVisible(state)
    if state and panel.visible then
        return
    end
    if not state and not panel.visible then
        return
    end
    panel.visible = state
    showCursor(state)

    if state then
        panel.openTick = getTickCount()
        panel.openGraceUntil = getTickCount() + 2500
        CasinoUI.spawnPanelParticles()
        CasinoSFX.play("open")
        CasinoFX.clear()
        triggerServerEvent("casino:requestState", resourceRoot)
        startPanelProximityTimer()
    else
        triggerServerEvent("casino:releaseSync", resourceRoot)
        stopPanelProximityTimer()
        if panel.game == "mines" then
            abandonMinesSessionIfActive()
        end
        CasinoSFX.play("close")
        resetRouletteClientState()
        CasinoCrazyTime.reset()
        panel.dual2325 = false
        -- limpiar estados volátiles
        anim.slots.spinning = false
        resetVolatileGameState()
        rouletteUI.newRoundUntil = 0
        anim.roulette.displayNumber = nil
        if panel.game == "blackjack" then
            triggerServerEvent("casino:blackjackAutoLeave", resourceRoot)
        end
    end

    syncRenderLoop()
end

-- ----------------------------------------------------------------------------
--  Input
-- ----------------------------------------------------------------------------
local function onClick(button, pstate)
    if not panel.visible then return end
    if button ~= "left" then return end
    if pstate == "down" then
        panel.pendingClick = { x = panel.cursorX, y = panel.cursorY }
    end
end

local function onWheel(_, _, delta)
    -- delta no se pasa así en MTA; usamos binds dedicados abajo
end

local function wheelUp()
    if not panel.visible then return end
    local cfg = findCfg(panel.game, getActiveConfigId(panel.game, nil))
    local mn = (cfg and tonumber(cfg.minBet)) or 1000
    local mx = (cfg and tonumber(cfg.maxBet)) or 10000000000
    panel.bet = clamp(panel.bet + mn, mn, mx)
end

local function wheelDown()
    if not panel.visible then return end
    local cfg = findCfg(panel.game, getActiveConfigId(panel.game, nil))
    local mn = (cfg and tonumber(cfg.minBet)) or 1000
    local mx = (cfg and tonumber(cfg.maxBet)) or 10000000000
    panel.bet = clamp(panel.bet - mn, mn, mx)
end

-- ----------------------------------------------------------------------------
--  Proximidad: prompt "Pulsa E" (sin cr_target)
-- ----------------------------------------------------------------------------
local function isSharedInteriorMapObject(obj)
    if not isElement(obj) then
        return false
    end

    local playerInterior = getElementInterior(localPlayer)
    local playerDimension = getElementDimension(localPlayer)
    if playerInterior <= 0 or playerDimension <= 0 then
        return false
    end

    return getElementInterior(obj) == playerInterior
        and (tonumber(getElementDimension(obj)) or 0) <= 0
end

local function isCasinoDimMirror(obj)
    return isElement(obj) and getElementData(obj, "casino:dimMirror") == true
end

isSameCasinoWorldContext = function(obj)
    if not isElement(obj) then
        return false
    end

    local playerInterior = getElementInterior(localPlayer)
    if getElementInterior(obj) ~= playerInterior then
        return false
    end

    local playerDimension = getElementDimension(localPlayer)
    local objectDimension = getElementDimension(obj)

    if isCasinoDimMirror(obj) then
        return playerDimension == objectDimension
    end

    if playerDimension == objectDimension then
        return true
    end

    if not isSharedInteriorMapObject(obj) then
        return false
    end

    return getElementData(obj, "casino:interactive") == true
        or getElementData(obj, "casino:sharedInteriorMap") == true
        or getElementData(obj, "crp_target:sharedInteriorMap") == true
        or resolveClientGameType(obj) ~= nil
end

local interactCache = {
    object = nil,
    gameType = nil,
    label = nil,
}
local interactScanTimer = nil
local refreshInteractCache
local onPlayerWorldChange
local renderLoopActive = false
local lastInteractScan = { x = 0, y = 0, z = 0, interior = -1, dimension = -1, tick = 0 }

syncRenderLoop = function()
    local needed = panel.visible
        or (not USE_TARGET and isElement(interactCache.object))

    if needed and not renderLoopActive then
        addEventHandler("onClientRender", root, renderPanel)
        renderLoopActive = true
    elseif not needed and renderLoopActive then
        removeEventHandler("onClientRender", root, renderPanel)
        renderLoopActive = false
    end
end

startPanelProximityTimer = function()
    if panel.proximityTimer and isTimer(panel.proximityTimer) then
        killTimer(panel.proximityTimer)
    end
    panel.proximityTimer = setTimer(checkPanelDistance, PANEL_PROXIMITY_MS, 0)
end

stopPanelProximityTimer = function()
    if panel.proximityTimer and isTimer(panel.proximityTimer) then
        killTimer(panel.proximityTimer)
        panel.proximityTimer = nil
    end
end

local function getInteractProximityDistance(obj)
    local px, py, pz = getElementPosition(localPlayer)
    local ox, oy, oz = getElementPosition(obj)
    local playerInterior = getElementInterior(localPlayer)
    local playerDimension = getElementDimension(localPlayer)
    if playerInterior > 0 and playerDimension > 0 then
        return getDistanceBetweenPoints2D(px, py, ox, oy)
    end
    return getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
end

local function findNearestInteractObject()
    if not isElement(localPlayer) then
        return nil, nil
    end

    local px, py, pz = getElementPosition(localPlayer)
    local playerInterior = getElementInterior(localPlayer)
    local playerDimension = getElementDimension(localPlayer)
    local scanRange = 12

    local bestObj, bestGame, bestScore = nil, nil, nil

    local function considerObject(obj)
        if not isElement(obj) then
            return
        end
        if not objectMayBeCasinoModel(obj) then
            return
        end
        if not isSameCasinoWorldContext(obj) then
            return
        end

        local gameType = resolveClientGameType(obj)
        if not gameType then
            return
        end

        local rule = OBJECT_ACTIVATION[gameType]
        if not rule or not objectMatchesRule(obj, rule) then
            return
        end

        local maxRange = tonumber(rule.range) or 2.5
        if isSharedInteriorMapObject(obj) or isCasinoDimMirror(obj) then
            maxRange = maxRange + 2.5
        end

        local dist = getInteractProximityDistance(obj)
        if dist > maxRange then
            return
        end

        local score = dist
        if getElementDimension(obj) == playerDimension then
            score = score - 1000
        end
        if isCasinoDimMirror(obj) then
            score = score - 500
        end

        if not bestObj or score < bestScore then
            bestObj = obj
            bestGame = gameType
            bestScore = score
        end
    end

    local function scan(interior, dimension)
        for _, obj in ipairs(getElementsWithinRange(px, py, pz, scanRange, "object", interior, dimension)) do
            considerObject(obj)
        end
    end

    scan(playerInterior, playerDimension)
    if playerInterior > 0 and playerDimension > 0 then
        scan(playerInterior, 0)
    end

    return bestObj, bestGame
end

function refreshInteractCache()
    if USE_TARGET or panel.visible then
        interactCache.object = nil
        interactCache.gameType = nil
        interactCache.label = nil
        syncRenderLoop()
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local playerInterior = getElementInterior(localPlayer)
    local playerDimension = getElementDimension(localPlayer)
    local nowTick = getTickCount()
    local moved = getDistanceBetweenPoints3D(px, py, pz, lastInteractScan.x, lastInteractScan.y, lastInteractScan.z) > 0.75
    local worldChanged = playerInterior ~= lastInteractScan.interior
        or playerDimension ~= lastInteractScan.dimension

    if not moved and not worldChanged and (nowTick - lastInteractScan.tick) < (INTERACT_SCAN_MS * 2) then
        return
    end

    lastInteractScan.x = px
    lastInteractScan.y = py
    lastInteractScan.z = pz
    lastInteractScan.interior = playerInterior
    lastInteractScan.dimension = playerDimension
    lastInteractScan.tick = nowTick

    local obj, gameType = findNearestInteractObject()
    interactCache.object = obj
    interactCache.gameType = gameType
    interactCache.label = (obj and gameType) and getInteractPromptLabel(obj, gameType) or nil
    syncRenderLoop()
end

onPlayerWorldChange = function()
    lastInteractScan.interior = -1
    lastInteractScan.dimension = -1
    lastInteractScan.tick = 0
    refreshInteractCache()
    setTimer(refreshInteractCache, 150, 1)
end

local function onCasinoInteractKey()
    if USE_TARGET or panel.visible then
        return
    end

    refreshInteractCache()
    local obj = interactCache.object
    local gameType = interactCache.gameType
    if not isElement(obj) or not gameType then
        return
    end

    openCasinoFromElement(obj)
end

renderInteractPrompt = function()
    local obj = interactCache.object
    local label = interactCache.label
    if not isElement(obj) or not label then
        return
    end

    if not isSameCasinoWorldContext(obj) then
        return
    end

    local wx, wy, wz = getElementPosition(obj)
    wz = wz + 1.05
    local sx, sy = getScreenFromWorldPosition(wx, wy, wz)
    if not sx or not sy then
        return
    end

    CasinoUI.drawInteractPrompt(sx, sy, label, { text = FONT_TEXT, title = FONT_HEAVY })
end

checkPanelDistance = function()
    if not panel.visible then
        return
    end

    if getTickCount() < (panel.openGraceUntil or 0) then
        return
    end

    local obj = panel.nearby and panel.nearby.object
    if not isElement(obj) then
        return
    end

    if not isSameCasinoWorldContext(obj) then
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local ox, oy, oz = getElementPosition(obj)
    local rule = OBJECT_ACTIVATION[panel.game]
    local maxRange = (tonumber(rule and rule.range) or 2.5) + 4.0
    if getDistanceBetweenPoints2D(px, py, ox, oy) > maxRange then
        setPanelVisible(false)
    end
end

-- ----------------------------------------------------------------------------
--  Fuentes
-- ----------------------------------------------------------------------------
local function loadFonts()
    CasinoUI.loadFonts()
    FONT_TITLE, FONT_BOLD, FONT_TEXT, FONT_HEAVY = CasinoUI.getFonts()
    FONT_SMALL = FONT_TEXT
end

local function destroyFonts()
    CasinoUI.destroyFonts()
    FONT_TITLE, FONT_BOLD, FONT_TEXT, FONT_HEAVY = "default-bold", "default-bold", "default", "default-bold"
    FONT_SMALL = "default"
end

-- ----------------------------------------------------------------------------
--  Ciclo de vida
-- ----------------------------------------------------------------------------
local function loadTextures()
    TEX.logo = dxCreateTexture("assets/logo.png")
    TEX.gem = dxCreateTexture("assets/gem.png")
    TEX.bomb = dxCreateTexture("assets/bomb.png")
    TEX.coin = dxCreateTexture("assets/coin.png")
    TEX.scratch_star = dxCreateTexture("assets/scratch_star.png")
    TEX.roulette_wheel = dxCreateTexture("assets/roulette_wheel.png", "dxt5", false, "clamp")
    TEX.crazytime_wheel = dxCreateTexture("assets/crazytime_wheel.png", "dxt5", false, "clamp")
    TEX.crazytime_mult = dxCreateTexture("assets/crazytime_mult.png", "dxt5", false, "clamp")
    for _, sym in ipairs(SYMBOLS) do
        TEX["sym_" .. sym] = dxCreateTexture("assets/sym_" .. sym .. ".png")
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    computeLayout()
    if type(loadCasinoIcons) == "function" then loadCasinoIcons() end
    loadFonts()
    CasinoUI.loadTextures()
    loadTextures()
    if CasinoCrazyTime and CasinoCrazyTime.bind then
        CasinoCrazyTime.bind({
            panel = panel,
            casino = casino,
            anim = anim,
            L = L,
            TEX = TEX,
            THEME = THEME,
            COL = COL,
            SY = SY,
            FONT_TEXT = FONT_TEXT,
            FONT_BOLD = FONT_BOLD,
            FONT_HEAVY = FONT_HEAVY,
            FONT_TITLE = FONT_TITLE,
            S = S,
            sv = sv,
            c = c,
            getServerTime = getServerTime,
            findPublicTable = findPublicTable,
            getActiveConfigId = getActiveConfigId,
            norm360 = norm360,
            clamp = clamp,
            formatMoney = formatMoney,
            uiButton = uiButton,
            renderBetBar = renderBetBar,
            drawRoundRect = drawRoundRect,
            drawBorder = drawBorder,
            drawCasinoIcon = drawCasinoIcon,
            casinoDxDrawRoundedRectangle = casinoDxDrawRoundedRectangle,
            drawImageRotatedCenter = drawImageRotatedCenter,
            drawRouletteBetMarker = drawRouletteBetMarker,
            playWin = playWin,
            playLose = playLose,
            CasinoUI = CasinoUI,
            CasinoSFX = CasinoSFX,
        })
    end
    triggerServerEvent("casino:requestBootstrap", resourceRoot)
    addEventHandler("onClientClick", root, onClick)
    bindKey("mouse_wheel_up", "down", wheelUp)
    bindKey("mouse_wheel_down", "down", wheelDown)
    if not USE_TARGET then
        bindKey("e", "down", onCasinoInteractKey)
        if interactScanTimer and isTimer(interactScanTimer) then killTimer(interactScanTimer) end
        interactScanTimer = setTimer(refreshInteractCache, INTERACT_SCAN_MS, 0)
        addEventHandler("onClientElementDimensionChange", localPlayer, onPlayerWorldChange)
        addEventHandler("onClientElementInteriorChange", localPlayer, onPlayerWorldChange)
        refreshInteractCache()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if panel.visible then
        triggerServerEvent("casino:releaseSync", resourceRoot)
    end
    if panel.visible then showCursor(false) end
    if renderLoopActive then
        removeEventHandler("onClientRender", root, renderPanel)
        renderLoopActive = false
    end
    removeEventHandler("onClientClick", root, onClick)
    unbindKey("mouse_wheel_up", "down", wheelUp)
    unbindKey("mouse_wheel_down", "down", wheelDown)
    if not USE_TARGET then
        unbindKey("e", "down", onCasinoInteractKey)
        if interactScanTimer and isTimer(interactScanTimer) then killTimer(interactScanTimer) end
        interactScanTimer = nil
        removeEventHandler("onClientElementDimensionChange", localPlayer, onPlayerWorldChange)
        removeEventHandler("onClientElementInteriorChange", localPlayer, onPlayerWorldChange)
    end
    stopPanelProximityTimer()
    for _, tex in pairs(TEX) do if isElement(tex) then destroyElement(tex) end end
    CasinoUI.destroyTextures()
    destroyFonts()
    CasinoFX.clear()
end)

-- comando de prueba / acceso manual (abre menú de juegos)
addCommandHandler("casino", function()
    outputChatBox("[Casino] Mantén ALT, apunta a la máquina y elige Jugar.", 255, 210, 80)
end)

addEventHandler("onClientResolutionChange", root, function(w, h)
    screenW, screenH = w, h
    uiScale = math.min(screenW / 1600, screenH / 900)
    uiScale = math.max(0.70, math.min(uiScale, 1.65))
    CasinoUI.init({ scale = uiScale, screenW = screenW, screenH = screenH })
    CasinoUI.reloadGpu()
    loadFonts()
    computeLayout()
end)
