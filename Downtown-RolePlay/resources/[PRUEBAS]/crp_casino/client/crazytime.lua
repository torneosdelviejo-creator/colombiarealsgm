-- Crazy Time (modulo cliente)
local C

local function sv(v) return C.sv(v) end
local function S(v) return C.S(v) end
local function c(t, a) return C.c(t, a) end

CasinoCrazyTime = {}

function CasinoCrazyTime.bind(ctx)
    C = ctx
end

local resetCrazyClientState
local renderCrazyTime

function CasinoCrazyTime.reset()
    resetCrazyClientState()
end

function CasinoCrazyTime.render()
    renderCrazyTime()
end

local CRAZY_CT_CFG = CasinoConfig.crazytime or {}
local CRAZY_CT_WHEEL = CRAZY_CT_CFG.wheel or {}
local CRAZY_CT_WHEEL_N = #CRAZY_CT_WHEEL
local CRAZY_CT_BONUS_MULTS = {}
local CRAZY_CT_BONUS_HUES = {}
do
    local legacyHues = CRAZY_CT_CFG.bonusWheelHues or CRAZY_CT_CFG.bonusWheelColors or {}
    for i, entry in ipairs(CRAZY_CT_CFG.bonusWheel or {}) do
        if type(entry) == "table" then
            CRAZY_CT_BONUS_MULTS[i] = tostring(entry.mult or entry[1] or "2x")
            CRAZY_CT_BONUS_HUES[i] = tostring(entry.hue or entry.color or entry[2] or "blue"):lower()
        else
            CRAZY_CT_BONUS_MULTS[i] = tostring(entry)
            CRAZY_CT_BONUS_HUES[i] = tostring(legacyHues[i] or "blue"):lower()
        end
    end
end
local CRAZY_CT_BONUS_N = #CRAZY_CT_BONUS_MULTS
local CRAZY_CT_SPOTS = CRAZY_CT_CFG.betSpots or { "1", "2", "5", "10", "20", "crazytime" }
local CRAZY_CT_COLORS = CRAZY_CT_CFG.colors or { "blue", "green", "yellow" }
local CRAZY_MAX_SPOTS = math.max(1, tonumber(CRAZY_CT_CFG.maxBetSpots) or 3)

local crazyRoundClock = { spinAt = 0, leftAtSync = 0, tickAtSync = 0, deferredSpinAt = nil }

local crazyUI = {
    banner = nil,
    newRoundUntil = 0,
    pendingResult = nil,
    layoutKey = nil,
    layout = nil,
    betMapCacheRef = nil,
    betMapCacheMap = nil,
    myColorPick = nil,
    lastBonusPhase = nil,
}
local function getCrazySpinMs()
    return tonumber(CRAZY_CT_CFG.spinDurationMs) or 7000
end

local function getCrazyBonusSpinMs()
    return tonumber(CRAZY_CT_CFG.bonusSpinDurationMs) or 5000
end

local function syncCrazyRoundClock(spinAt)
    spinAt = tonumber(spinAt) or 0
    if spinAt <= 0 then
        crazyRoundClock.spinAt = 0
        crazyRoundClock.leftAtSync = 0
        crazyRoundClock.tickAtSync = 0
        return
    end
    if spinAt ~= crazyRoundClock.spinAt then
        local serverTime = C.getServerTime()
        crazyRoundClock.spinAt = spinAt
        crazyRoundClock.leftAtSync = math.max(0, spinAt - serverTime)
        crazyRoundClock.tickAtSync = getTickCount()
    end
end

local function flushDeferredCrazyRoundClock(fallbackSpinAt)
    local target = tonumber(crazyRoundClock.deferredSpinAt) or tonumber(fallbackSpinAt) or 0
    crazyRoundClock.deferredSpinAt = nil
    if target > 0 then
        syncCrazyRoundClock(target)
    end
end

local function getCrazySecondsLeftFromClock()
    if crazyRoundClock.spinAt <= 0 then
        return 0
    end
    local elapsed = math.floor((getTickCount() - crazyRoundClock.tickAtSync) / 1000)
    return math.max(0, crazyRoundClock.leftAtSync - elapsed)
end

local function getCrazySecondsLeft(spinAt)
    spinAt = tonumber(spinAt) or 0
    if spinAt <= 0 then
        return 0
    end
    syncCrazyRoundClock(spinAt)
    return getCrazySecondsLeftFromClock()
end

resetCrazyClientState = function()
    C.anim.crazytime.spinning = false
    C.anim.crazytime.bonusSpinning = false
    C.anim.crazytime.displaySegment = nil
    C.anim.crazytime.bonusDisplaySegment = nil
    crazyUI.pendingResult = nil
    crazyUI.banner = nil
    crazyUI.layoutKey = nil
    crazyUI.layout = nil
    crazyUI.betMapCacheRef = nil
    crazyUI.betMapCacheMap = nil
    crazyUI.myColorPick = nil
    crazyUI.lastBonusPhase = nil
    crazyRoundClock.spinAt = 0
    crazyRoundClock.leftAtSync = 0
    crazyRoundClock.tickAtSync = 0
    crazyRoundClock.deferredSpinAt = nil
end

local function isCrazyPanelActive()
    return C.panel.visible and C.panel.game == "crazytime"
end
local function crazyLabel(seg)
    local labels = CRAZY_CT_CFG.labels or {}
    return labels[seg] or tostring(seg or "")
end

local function crazySpotRgb(seg)
    local ui = CRAZY_CT_CFG.uiColors or {}
    return ui[seg] or { 80, 80, 100 }
end

local function crazySpotColor(seg)
    return c(crazySpotRgb(seg), 255)
end

local function crazyBonusMultAt(index)
    return CRAZY_CT_BONUS_MULTS[tonumber(index) or 1] or "2x"
end

local function getCrazyFlapperSpinIndex(tbl, data)
    local pick = crazyUI.myColorPick or "blue"
    local fr = nil
    if data and data.flapperResults then
        fr = data.flapperResults[pick]
    elseif tbl and tbl.flapperResults then
        fr = tbl.flapperResults[pick]
    elseif tbl and tbl.lastResult and tbl.lastResult.flapperResults then
        fr = tbl.lastResult.flapperResults[pick]
    end
    if fr and fr.index then
        return tonumber(fr.index) or 1
    end
    if data and data.bonusIndex then
        return tonumber(data.bonusIndex) or 1
    end
    if tbl and tbl.lastResult and tbl.lastResult.bonusIndex then
        return tonumber(tbl.lastResult.bonusIndex) or 1
    end
    return 1
end

local function drawCrazyFlapperResults(tbl, x, y, w, highlight)
    local results = tbl and (tbl.flapperResults or (tbl.lastResult and tbl.lastResult.flapperResults))
    if not results then
        return y
    end
    for _, flapper in ipairs(CRAZY_CT_COLORS) do
        local fr = results[flapper]
        if fr then
            local line = crazyLabel(flapper) .. ": " .. crazyLabel(fr.segment or "")
            local col = C.THEME.text
            if highlight and highlight == flapper then
                col = C.THEME.gold
            end
            dxDrawText(line, x, y, x + w, y + sv(18), col, 0.52 * C.SY, C.FONT_TEXT, "left", "top")
            y = y + sv(18)
        end
    end
    return y
end

local function syncCrazyBonusPhase(tbl, ca)
    local phase = tbl and tbl.bonusPhase or nil
    if crazyUI.lastBonusPhase ~= phase then
        if phase == "pick_color" then
            ca.bonusDisplaySegment = nil
            ca.bonusSpinning = false
            ca.bonusWheelAngle = 0
        elseif not phase then
            ca.bonusDisplaySegment = nil
            ca.bonusSpinning = false
            ca.bonusResultIndex = nil
            ca.bonusWheelAngle = 0
            crazyUI.myColorPick = nil
        end
        crazyUI.lastBonusPhase = phase
    end
end

local function crazyWheelTargetAngle(index, total, offsetDeg)
    total = tonumber(total) or 1
    if total <= 0 then
        return 0
    end
    offsetDeg = tonumber(offsetDeg) or 0
    return C.norm360((tonumber(index) - 0.5) * (360 / total) + offsetDeg)
end

local function countCrazyDistinctSpotsFromMap(map)
    local total = 0
    for _, spot in ipairs(CRAZY_CT_SPOTS) do
        if (map[tostring(spot)] or 0) > 0 then
            total = total + 1
        end
    end
    return total
end

local function drawCrazyWheelRimLights(cx, cy, radius, spinning)
    local bulbs = 32
    local tick = getTickCount()
    for i = 1, bulbs do
        local a = math.rad((i - 1) * (360 / bulbs) - 90)
        local dist = radius + S(10)
        local ox = cx + math.cos(a) * dist
        local oy = cy + math.sin(a) * dist
        local pulse = spinning and (160 + math.sin(tick / 70 + i * 0.55) * 95) or 150
        local sz = S(5)
        C.casinoDxDrawRoundedRectangle(ox - sz, oy - sz, sz * 2, sz * 2, sz, c(C.COL.accent, pulse))
        C.casinoDxDrawRoundedRectangle(ox - sz + S(1), oy - sz + S(1), sz * 2 - S(2), sz * 2 - S(2), sz - S(1), tocolor(255, 248, 220, math.floor(pulse * 0.55)))
    end
end

local function drawCrazyWheelPointer(cx, wheelTopY, spinning)
    local tick = getTickCount()
    local pulse = spinning and (0.88 + math.sin(tick / 75) * 0.12) or 1
    local tipY = wheelTopY + S(3)
    local baseY = tipY - S(36)
    local halfW = S(16)
    local mountW = S(42)
    local mountH = S(18)
    local mountY = baseY - mountH - S(6)

    C.casinoDxDrawRoundedRectangle(cx - mountW / 2 - S(3), mountY - S(3), mountW + S(6), mountH + S(6), S(6), tocolor(0, 0, 0, 150))
    C.casinoDxDrawRoundedRectangle(cx - mountW / 2, mountY, mountW, mountH, S(5), c({ 28, 22, 16 }, 255))
    C.drawBorder(cx - mountW / 2, mountY, mountW, mountH, c(C.COL.accent, 220), S(2))
    dxDrawLine(cx - mountW / 2 + S(4), mountY + S(4), cx + mountW / 2 - S(4), mountY + S(4), c({ 255, 230, 150 }, 90), S(1))

    C.casinoDxDrawRoundedRectangle(cx - halfW - S(4), baseY - S(3), halfW * 2 + S(8), S(8), S(3), tocolor(0, 0, 0, 120))
    C.casinoDxDrawRoundedRectangle(cx - halfW - S(2), baseY - S(1), halfW * 2 + S(4), S(5), S(2), c({ 48, 38, 24 }, 255))

    for row = 0, 18 do
        local t = row / 18
        local y = baseY + (tipY - baseY) * t
        local w = (halfW * 2) * (1 - t * 0.92)
        local gold = 210 + (1 - t) * 35
        dxDrawRectangle(cx - w / 2, y - S(1), w, S(2), tocolor(255, gold, 60, math.floor(255 * pulse * (1 - t * 0.25))))
    end

    dxDrawLine(cx, tipY, cx - halfW, baseY, tocolor(255, 245, 200, 255), S(2))
    dxDrawLine(cx, tipY, cx + halfW, baseY, tocolor(170, 110, 25, 255), S(2))
    dxDrawLine(cx - halfW, baseY, cx + halfW, baseY, tocolor(55, 38, 18, 255), S(2))

    C.casinoDxDrawRoundedRectangle(cx - S(4), tipY - S(5), S(8), S(8), S(4), tocolor(255, 252, 245, math.floor(255 * pulse)))
    C.drawBorder(cx - S(4), tipY - S(5), S(8), S(8), c(C.COL.accent, 240), S(1))
end

local function drawCrazyWheelPremium(cx, cy, radius, texture, wheelAngle, spinning, showHub)
    local outerR = radius
    local size = outerR * 2
    local imgX, imgY = cx - outerR, cy - outerR
    local hasTexture = texture and isElement(texture)

    C.casinoDxDrawRoundedRectangle(imgX + S(12), imgY + S(16), size, size, outerR, tocolor(0, 0, 0, 150))
    C.casinoDxDrawRoundedRectangle(imgX + S(5), imgY + S(7), size, size, outerR, tocolor(0, 0, 0, 85))

    if spinning then
        local glowA = 24 + math.sin(getTickCount() / 85) * 14
        C.casinoDxDrawRoundedRectangle(imgX - S(8), imgY - S(8), size + S(16), size + S(16), outerR + S(6), c(C.COL.accent, glowA))
    end

    C.drawBorder(imgX - S(6), imgY - S(6), size + S(12), size + S(12), c({ 20, 16, 12 }, 240), S(3))
    C.drawBorder(imgX - S(2), imgY - S(2), size + S(4), size + S(4), c(C.COL.accent, spinning and 255 or 215), S(4))

    if hasTexture then
        local alpha = spinning and 252 or 255
        C.drawImageRotatedCenter(cx, cy, size, size, texture, wheelAngle, tocolor(255, 255, 255, alpha), false)
        drawCrazyWheelRimLights(cx, cy, outerR - S(4), spinning)
    else
        C.casinoDxDrawRoundedRectangle(imgX, imgY, size, size, outerR, c({ 36, 28, 20 }, 255), false, c(C.COL.accent, 160))
        dxDrawText("CRAZY TIME", imgX, imgY + outerR - S(14), imgX + size, imgY + outerR + S(14), c(C.COL.accent), 1, C.FONT_BOLD, "center", "center")
    end

    if showHub and not hasTexture then
        C.casinoDxDrawRoundedRectangle(cx - S(18), cy - S(18), S(36), S(36), S(18), tocolor(0, 0, 0, 200))
        C.drawBorder(cx - S(18), cy - S(18), S(36), S(36), c(C.COL.accent, 200), 2)
    end
end

local function drawCrazySegmentWheel(cx, cy, radius, segments, wheelAngle, spinning, texture, angleOffset)
    angleOffset = tonumber(angleOffset) or 0
    drawCrazyWheelPremium(cx, cy, radius, texture, wheelAngle + angleOffset, spinning, not texture)

    if not texture or not isElement(texture) then
        local n = #segments
        if n <= 0 then
            return
        end

        local step = 360 / n
        for i, seg in ipairs(segments) do
            local midA = math.rad((i - 0.5) * step + wheelAngle + angleOffset - 90)
            local dist = radius * 0.70
            local ox = cx + math.cos(midA) * dist
            local oy = cy + math.sin(midA) * dist
            local w, h = sv(38), sv(26)
            C.drawRoundRect(ox - w / 2, oy - h / 2, w, h, crazySpotColor(seg), sv(4))
            dxDrawText(
                crazyLabel(seg),
                ox - w / 2, oy - h / 2, ox + w / 2, oy + h / 2,
                C.THEME.white, 0.40 * C.SY, C.FONT_BOLD, "center", "center", true
            )
        end
    end
end

local function drawCrazyTimerBar(x, y, w, left, total, locked)
    total = math.max(1, tonumber(total) or 25)
    left = math.max(0, tonumber(left) or 0)
    local p = C.clamp(left / total, 0, 1)
    local h = sv(8)
    C.casinoDxDrawRoundedRectangle(x, y, w, h, S(4), c({ 18, 14, 10 }, 220))
    local fillW = math.max(S(4), w * p)
    local fillCol = locked and c({ 170, 45, 45 }, 230) or c({ 40, 150, 90 }, 230)
    C.casinoDxDrawRoundedRectangle(x, y, fillW, h, S(4), fillCol)
    C.drawBorder(x, y, w, h, c(C.COL.accent, 90), 1)
end

local function buildMyCrazyBetMap(tbl)
    local map = {}
    for _, cell in ipairs(tbl.cellBets or {}) do
        local key = tostring(cell.betType or cell.key or "")
        for _, p in ipairs(cell.players or {}) do
            if p.name == C.casino.localName then
                map[key] = (map[key] or 0) + (tonumber(p.amount) or 0)
            end
        end
    end
    return map
end

local function getCachedCrazyBetMap(tbl)
    if not tbl then
        return {}
    end
    local ref = tbl.cellBets
    if crazyUI.betMapCacheRef == ref then
        return crazyUI.betMapCacheMap or {}
    end
    local map = buildMyCrazyBetMap(tbl)
    crazyUI.betMapCacheRef = ref
    crazyUI.betMapCacheMap = map
    return map
end

local function crazyHasBetOn(map, spot)
    return (map[tostring(spot)] or 0) > 0
end

local function getCrazyTimeTable()
    local t = C.casino.publicState.crazytime or {}
    local id = C.getActiveConfigId("crazytime", C.casino.playerState.autoCrazyTimeTableId)
    local tbl, resolvedId = C.findPublicTable(t, id)
    if tbl and C.panel.visible and C.panel.game == "crazytime" and resolvedId then
        C.panel.configId = resolvedId
    end
    return tbl
end

local function isCrazyEventForMyTable(data)
    if not data or not data.tableId then
        return true
    end
    local tbl = getCrazyTimeTable()
    if not tbl then
        return false
    end
    return tostring(data.tableId) == tostring(tbl.id)
end

local function showCrazyOutcome(data)
    if not data then
        return
    end
    local payout = tonumber(data.payout) or 0
    if data.won and payout > 0 then
        C.playWin(payout)
        local sub = C.formatMoney(payout)
        if data.bonusColor then
            sub = "Tu flapper " .. crazyLabel(data.bonusColor) .. " · " .. sub
        end
        if tonumber(data.bonusMult) and tonumber(data.bonusMult) > 0 then
            sub = crazyLabel(data.segment or "") .. " x" .. tostring(data.bonusMult) .. " · " .. sub
        end
        crazyUI.banner = {
            text = "GANASTE",
            sub = sub,
            kind = "win",
            untilTick = getTickCount() + 3800,
        }
    elseif not data.won then
        C.playLose()
        local sub = crazyLabel(data.segment or "")
        if data.bonusColor then
            local pick = crazyUI.myColorPick or data.bonusColor
            local fr = data.flapperResults and data.flapperResults[pick]
            local multLine = fr and ("Tu flapper: " .. crazyLabel(fr.segment or "")) or ("Flapper: " .. crazyLabel(data.bonusColor))
            sub = multLine .. (sub ~= "" and (" · " .. sub) or "")
        end
        crazyUI.banner = {
            text = "SIN PREMIO",
            sub = sub,
            kind = "lose",
            untilTick = getTickCount() + 2800,
        }
    end
end

local function flushCrazyPendingResult()
    if crazyUI.pendingResult then
        showCrazyOutcome(crazyUI.pendingResult)
        crazyUI.pendingResult = nil
    end
end

local function startCrazyMainSpinAnimation(resultIndex, atTs, elapsedSec)
    local ca = C.anim.crazytime
    local spinMs = getCrazySpinMs()
    local spinSec = spinMs / 1000
    elapsedSec = tonumber(elapsedSec) or 0

    if elapsedSec >= spinSec then
        ca.spinning = false
        ca.wheelAngle = crazyWheelTargetAngle(resultIndex, CRAZY_CT_WHEEL_N)
        ca.displaySegment = CRAZY_CT_WHEEL[resultIndex]
        ca.lastAnimatedAt = atTs
        crazyUI.newRoundUntil = getTickCount() + 2800
        flushDeferredCrazyRoundClock()
        flushCrazyPendingResult()
        return
    end

    ca.lastAnimatedAt = atTs
    ca.spinning = true
    ca.displaySegment = nil
    ca.spinTick = getTickCount() - math.floor(elapsedSec * 1000)
    ca.resultIndex = tonumber(resultIndex) or 1

    local targetMod = crazyWheelTargetAngle(ca.resultIndex, CRAZY_CT_WHEEL_N)
    local from = C.norm360(ca.wheelAngle or 0)
    local delta = (targetMod - from + 360) % 360
    ca.spinFrom = from
    ca.spinTo = from + 360 * (5 + math.random(0, 2)) + delta

    if elapsedSec <= 0 then
        C.CasinoSFX.playRuletaSpin()
    end
end

local function startCrazyBonusSpinAnimation(bonusIndex, atTs, elapsedSec)
    local ca = C.anim.crazytime
    local spinMs = getCrazyBonusSpinMs()
    local spinSec = spinMs / 1000
    elapsedSec = tonumber(elapsedSec) or 0

    if elapsedSec >= spinSec then
        ca.bonusSpinning = false
        ca.bonusWheelAngle = crazyWheelTargetAngle(bonusIndex, CRAZY_CT_BONUS_N)
        ca.bonusDisplaySegment = crazyBonusMultAt(bonusIndex)
        ca.lastBonusAnimatedAt = atTs
        flushCrazyPendingResult()
        return
    end

    ca.lastBonusAnimatedAt = atTs
    ca.bonusSpinning = true
    ca.bonusDisplaySegment = nil
    ca.bonusSpinTick = getTickCount() - math.floor(elapsedSec * 1000)
    ca.bonusResultIndex = tonumber(bonusIndex) or 1

    local targetMod = crazyWheelTargetAngle(ca.bonusResultIndex, CRAZY_CT_BONUS_N)
    local from = C.norm360(ca.bonusWheelAngle or 0)
    local delta = (targetMod - from + 360) % 360
    ca.bonusSpinFrom = from
    ca.bonusSpinTo = from + 360 * (4 + math.random(0, 1)) + delta

    if elapsedSec <= 0 then
        C.CasinoSFX.playRuletaSpin()
    end
end

addEvent("casino:crazyTimeSpin", true)
addEventHandler("casino:crazyTimeSpin", resourceRoot, function(data)
    if not data or not isCrazyPanelActive() or not isCrazyEventForMyTable(data) then
        return
    end

    if data.spinAt then
        crazyRoundClock.deferredSpinAt = tonumber(data.spinAt)
    end

    local atTs = tonumber(data.at) or 0
    local elapsed = atTs > 0 and math.max(0, C.getServerTime() - atTs) or 0
    startCrazyMainSpinAnimation(data.index, data.at, elapsed)
end)

addEvent("casino:crazyTimeBonusSpin", true)
addEventHandler("casino:crazyTimeBonusSpin", resourceRoot, function(data)
    if not data or not isCrazyPanelActive() or not isCrazyEventForMyTable(data) then
        return
    end

    local atTs = tonumber(data.at) or 0
    local elapsed = atTs > 0 and math.max(0, C.getServerTime() - atTs) or 0
    local tbl = getCrazyTimeTable()
    startCrazyBonusSpinAnimation(getCrazyFlapperSpinIndex(tbl, data), data.at, elapsed)
end)

addEvent("casino:crazyTimeResult", true)
addEventHandler("casino:crazyTimeResult", resourceRoot, function(data)
    if not data or not isCrazyPanelActive() or not isCrazyEventForMyTable(data) then
        return
    end

    crazyUI.pendingResult = data
    local ca = C.anim.crazytime
    if ca.spinning or ca.bonusSpinning then
        return
    end
    flushCrazyPendingResult()
end)

local function placeCrazyBet(spot)
    local tbl = getCrazyTimeTable()
    if not tbl or C.anim.crazytime.spinning or C.anim.crazytime.bonusSpinning then
        return
    end
    if tbl.bonusPhase then
        return
    end

    local spinAt = tonumber(tbl.spinAt) or 0
    local lockAt = tonumber(tbl.lockAt) or 0
    local left = getCrazySecondsLeft(spinAt)
    local serverTime = C.getServerTime()
    if spinAt > 0 and serverTime >= lockAt and left > 0 then
        return
    end

    local betMap = getCachedCrazyBetMap(tbl)
    if not crazyHasBetOn(betMap, spot) and countCrazyDistinctSpotsFromMap(betMap) >= CRAZY_MAX_SPOTS then
        if CasinoSFX then C.CasinoSFX.play("error") end
        return
    end

    triggerServerEvent("casino:crazyTimePlaceBet", resourceRoot, tbl.id, spot, C.panel.bet, C.panel.moneySource)
end

local function pickCrazyColor(color)
    local tbl = getCrazyTimeTable()
    if not tbl or tbl.bonusPhase ~= "pick_color" then
        return
    end
    crazyUI.myColorPick = color
    triggerServerEvent("casino:crazyTimePickColor", resourceRoot, tbl.id, color)
end

local function drawCrazyBetSpot(x, y, w, h, spot, amount, locked, disabled, selected)
    local rgb = crazySpotRgb(spot)
    local col = c(rgb, 255)
    local label = crazyLabel(spot)
    local dim = disabled and 0.42 or 1

    C.casinoDxDrawRoundedRectangle(x + S(3), y + S(4), w, h, sv(10), tocolor(0, 0, 0, math.floor(90 * dim)))
    if locked or disabled then
        C.drawRoundRect(x, y, w, h, c({
            math.floor(rgb[1] * dim),
            math.floor(rgb[2] * dim),
            math.floor(rgb[3] * dim),
        }, 255), sv(10))
        if disabled then
            dxDrawRectangle(x, y, w, h, tocolor(0, 0, 0, 110))
        end
        C.drawBorder(x, y, w, h, c({ 0, 0, 0 }, math.floor(100 * dim)), 2)
        dxDrawText(label, x, y, x + w, y + h, tocolor(255, 255, 255, math.floor(180 * dim)), 0.58 * C.SY, C.FONT_HEAVY, "center", "center", true)
    elseif C.uiButton(x, y, w, h, label, {
        color = col, hoverColor = C.THEME.gold, hoverTextColor = C.THEME.white, scale = 0.58 * C.SY, disabled = false,
    }) then
        placeCrazyBet(spot)
        if CasinoSFX then C.CasinoSFX.play("click") end
    end

    if not locked and not disabled then
        dxDrawRectangle(x + S(6), y + S(5), w - S(12), math.max(S(3), h * 0.22), tocolor(255, 255, 255, 28))
    end

    if selected then
        C.drawBorder(x - S(2), y - S(2), w + S(4), h + S(4), C.THEME.gold, 3)
        C.casinoDxDrawRoundedRectangle(x + w - S(22), y + S(6), S(16), S(16), S(8), c(C.COL.accent, 230))
        C.drawCasinoIcon("chip", x + w - S(20), y + S(8), S(12), S(12), C.THEME.white)
    end

    C.drawRouletteBetMarker(x, y, w, h, amount)
end

local function drawCrazyOutcomeBanner()
    if crazyUI.banner and getTickCount() < (crazyUI.banner.untilTick or 0) then
        local b = crazyUI.banner
        local by = C.L.contentY + sv(8)
        local bg = b.kind == "win" and c({ 18, 110, 68 }, 230) or c({ 120, 24, 32 }, 230)
        C.casinoDxDrawRoundedRectangle(C.L.x + C.L.w * 0.22, by, C.L.w * 0.56, sv(58), S(12), bg, false, c(C.COL.accent, 180))
        dxDrawText(b.text, C.L.x, by + sv(8), C.L.x + C.L.w, by + sv(34), C.THEME.white, 1, C.FONT_HEAVY, "center", "top")
        if b.sub and b.sub ~= "" then
            dxDrawText(b.sub, C.L.x, by + sv(32), C.L.x + C.L.w, by + sv(54), C.THEME.text, 0.75, C.FONT_TEXT, "center", "top")
        end
    elseif crazyUI.banner then
        crazyUI.banner = nil
    end
end

local function ensureCrazyLayoutCache()
    local key = table.concat({ C.L.x, C.L.y, C.L.w, C.L.h, C.L.contentY, C.L.contentH, "crazy" }, ":")
    if crazyUI.layoutKey == key and crazyUI.layout then
        return crazyUI.layout
    end

    local pad = sv(14)
    local wheelColW = math.floor(C.L.w * 0.42)
    local wheelColX = C.L.x + pad
    local boardX = wheelColX + wheelColW + sv(14)
    local boardW = C.L.x + C.L.w - boardX - pad
    local wheelR = math.min(math.floor(wheelColW * 0.46), math.floor((C.L.contentH - sv(90)) * 0.42), sv(136))
    wheelR = math.max(wheelR, sv(96))
    local wcx = wheelColX + wheelColW * 0.5
    local wcy = C.L.contentY + pad + wheelR + sv(8)
    local feltH = math.min(wheelR * 2 + sv(100), C.L.contentH - pad * 2)
    local feltY = wcy - wheelR - sv(10)

    local spotCount = #CRAZY_CT_SPOTS
    local cols = spotCount <= 6 and 2 or 3
    local rows = math.ceil(spotCount / cols)
    local spotW = (boardW - sv(10) * (cols - 1)) / cols
    local spotH = math.min(sv(58), math.max(sv(44), math.floor((C.L.contentH - sv(220)) / rows)))
    local boardHeaderH = sv(42)

    local spots = {}
    for i, spot in ipairs(CRAZY_CT_SPOTS) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        spots[#spots + 1] = {
            spot = spot,
            x = boardX + col * (spotW + sv(10)),
            y = C.L.contentY + pad + boardHeaderH + row * (spotH + sv(10)),
            w = spotW,
            h = spotH,
        }
    end

    local colorY = wcy + wheelR + sv(22)
    local colorW = math.min(sv(118), (wheelColW - sv(20)) / 3)

    crazyUI.layout = {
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
        spots = spots,
        colorY = colorY,
        colorW = colorW,
        infoY = C.L.contentY + pad + boardHeaderH + rows * (spotH + sv(10)) + sv(14),
        listMaxY = C.L.y + C.L.h - C.L.footerH - sv(8),
    }
    crazyUI.layoutKey = key
    return crazyUI.layout
end

renderCrazyTime = function()
    local tbl = getCrazyTimeTable()
    if not tbl then
        dxDrawText("Acercate a Crazy Time.", C.L.x, C.L.contentY, C.L.x + C.L.w, C.L.contentY + C.L.contentH, C.THEME.text, 0.8 * C.SY, C.FONT_TEXT, "center", "center")
        C.renderBetBar("FICHA")
        return
    end

    local layout = ensureCrazyLayoutCache()
    local now = getTickCount()
    local ca = C.anim.crazytime
    syncCrazyBonusPhase(tbl, ca)
    local spinMs = getCrazySpinMs()
    local bonusMs = getCrazyBonusSpinMs()

    if not ca.spinning and not tbl.bonusPhase then
        local atTs = tbl.lastResult and tonumber(tbl.lastResult.at)
        local idx = tbl.lastResult and tonumber(tbl.lastResult.index)
        if atTs and idx and atTs ~= tonumber(ca.lastAnimatedAt) then
            local elapsed = math.max(0, C.getServerTime() - atTs)
            startCrazyMainSpinAnimation(idx, atTs, elapsed)
        end
    end

    if ca.spinning then
        local p = C.clamp((now - ca.spinTick) / spinMs, 0, 1)
        local eased = 1 - (1 - p) ^ 4
        ca.wheelAngle = ca.spinFrom + (ca.spinTo - ca.spinFrom) * eased
        if p >= 1 then
            ca.spinning = false
            ca.wheelAngle = C.norm360(ca.spinTo)
            ca.displaySegment = CRAZY_CT_WHEEL[ca.resultIndex or 1]
            C.CasinoSFX.stopRuletaSpin()
            C.CasinoSFX.play("roulette")
            crazyUI.newRoundUntil = getTickCount() + 2800
            flushDeferredCrazyRoundClock(tbl.spinAt)
            flushCrazyPendingResult()
        end
    elseif not tbl.bonusPhase and tbl.lastResult and tbl.lastResult.segment then
        local idx = tonumber(tbl.lastResult.index)
        if idx and CRAZY_CT_WHEEL[idx] then
            ca.displaySegment = CRAZY_CT_WHEEL[idx]
        else
            ca.displaySegment = tbl.lastResult.segment
        end
    end

    if tbl.bonusPhase == "bonus_spin" and (tbl.flapperResults or (tbl.lastResult and tbl.lastResult.flapperResults)) then
        local bonusAt = tonumber(tbl.bonusResolveAt) and (tbl.bonusResolveAt - math.ceil(bonusMs / 1000)) or tonumber(tbl.lastResult and tbl.lastResult.at)
        if not ca.bonusSpinning and bonusAt and bonusAt ~= tonumber(ca.lastBonusAnimatedAt) then
            local elapsed = math.max(0, C.getServerTime() - bonusAt)
            startCrazyBonusSpinAnimation(getCrazyFlapperSpinIndex(tbl, nil), bonusAt, elapsed)
        end
    end

    if ca.bonusSpinning then
        local p = C.clamp((now - ca.bonusSpinTick) / bonusMs, 0, 1)
        local eased = 1 - (1 - p) ^ 4
        ca.bonusWheelAngle = ca.bonusSpinFrom + (ca.bonusSpinTo - ca.bonusSpinFrom) * eased
        if p >= 1 then
            ca.bonusSpinning = false
            ca.bonusWheelAngle = C.norm360(ca.bonusSpinTo)
            ca.bonusDisplaySegment = crazyBonusMultAt(ca.bonusResultIndex or 1)
            C.CasinoSFX.stopRuletaSpin()
            C.CasinoSFX.play("roulette")
            flushCrazyPendingResult()
        end
    elseif tbl.bonusPhase == "bonus_spin" and tbl.bonusSegment and not ca.bonusSpinning then
        ca.bonusDisplaySegment = tbl.bonusSegment
    end

    C.CasinoUI.drawFeltTable(layout.wheelColX, layout.feltY, layout.wheelColW, layout.feltH, 1)

    local showBonusWheel = tbl.bonusPhase == "bonus_spin" or ca.bonusSpinning
    if showBonusWheel then
        drawCrazySegmentWheel(
            layout.wcx, layout.wcy, layout.wheelR,
            CRAZY_CT_BONUS_MULTS, ca.bonusWheelAngle or 0, ca.bonusSpinning,
            C.TEX.crazytime_mult,
            tonumber(CRAZY_CT_CFG.bonusWheelAngleOffsetDeg) or 0
        )
    else
        drawCrazySegmentWheel(
            layout.wcx, layout.wcy, layout.wheelR,
            CRAZY_CT_WHEEL, ca.wheelAngle or 0, ca.spinning,
            C.TEX.crazytime_wheel,
            tonumber(CRAZY_CT_CFG.wheelAngleOffsetDeg) or 0
        )
    end

    drawCrazyWheelPointer(layout.wcx, layout.wcy - layout.wheelR, ca.spinning or ca.bonusSpinning)

    local spinInterval = tonumber(CRAZY_CT_CFG.spinIntervalSec) or 25
    local spinAt = tonumber(tbl.spinAt) or 0
    local lockAt = tonumber(tbl.lockAt) or 0
    if spinAt > 0 and spinAt ~= ca.knownSpinAt then
        if ca.spinning then
            crazyRoundClock.deferredSpinAt = spinAt
        else
            syncCrazyRoundClock(spinAt)
        end
        ca.knownSpinAt = spinAt
    elseif not ca.spinning and spinAt > 0 then
        syncCrazyRoundClock(spinAt)
    end

    local left = ca.spinning and 0 or getCrazySecondsLeftFromClock()
    if not ca.spinning and crazyRoundClock.spinAt <= 0 and spinAt > 0 then
        left = getCrazySecondsLeft(spinAt)
    end

    local serverTime = C.getServerTime()
    local inBonus = tbl.bonusPhase ~= nil
    local locked = not inBonus and (ca.spinning or (serverTime >= lockAt and spinAt > 0 and left > 0))

    local statusY = layout.wcy + layout.wheelR + sv(10)
    if inBonus and tbl.bonusPhase == "pick_color" then
        local pickLeft = math.max(0, (tonumber(tbl.bonusPickEndsAt) or 0) - serverTime)
        dxDrawText("CRAZY TIME · Elige color (" .. pickLeft .. "s)", layout.wheelColX, statusY, layout.wheelColX + layout.wheelColW, statusY + sv(24), c(C.COL.accent), 0.9 * C.SY, C.FONT_BOLD, "center", "top")
        statusY = statusY + sv(28)
    elseif inBonus and tbl.bonusPhase == "bonus_spin" then
        if ca.bonusSpinning then
            dxDrawText("Girando rueda bonus...", layout.wheelColX, statusY, layout.wheelColX + layout.wheelColW, statusY + sv(24), c(C.COL.accent), 0.9 * C.SY, C.FONT_BOLD, "center", "top")
            statusY = statusY + sv(28)
        else
            dxDrawText("RESULTADOS FLAPPER", layout.wheelColX, statusY, layout.wheelColX + layout.wheelColW, statusY + sv(22), C.THEME.gold, 0.62 * C.SY, C.FONT_HEAVY, "center", "top")
            statusY = statusY + sv(24)
            statusY = drawCrazyFlapperResults(tbl, layout.wheelColX + sv(8), statusY, layout.wheelColW - sv(16), crazyUI.myColorPick)
            if ca.bonusDisplaySegment then
                dxDrawText("Tu giro: " .. crazyLabel(ca.bonusDisplaySegment), layout.wheelColX, statusY + sv(4), layout.wheelColX + layout.wheelColW, statusY + sv(24), C.THEME.gold, 0.78 * C.SY, C.FONT_BOLD, "center", "top")
                statusY = statusY + sv(28)
            end
        end
        if crazyUI.myColorPick then
            dxDrawText("Elegiste: " .. crazyLabel(crazyUI.myColorPick), layout.wheelColX, statusY, layout.wheelColX + layout.wheelColW, statusY + sv(20), C.THEME.text, 0.55 * C.SY, C.FONT_TEXT, "center", "top")
            statusY = statusY + sv(22)
        end
    elseif not ca.spinning and not inBonus and ca.displaySegment then
        local seg = ca.displaySegment
        local mult = tbl.lastResult and tonumber(tbl.lastResult.bonusMult)
        local segRgb = crazySpotRgb(seg)
        local resultText = "CAE: " .. crazyLabel(seg)
        if mult and mult > 0 then
            resultText = resultText .. "  x" .. tostring(mult)
        end
        local pillW = layout.wheelColW * 0.82
        local pillX = layout.wheelColX + (layout.wheelColW - pillW) * 0.5
        C.casinoDxDrawRoundedRectangle(pillX, statusY - sv(4), pillW, sv(40), S(12), c({ 14, 12, 10 }, 235), false, c(C.COL.accent, 180))
        dxDrawRectangle(pillX + S(8), statusY + sv(2), S(6), sv(28), c(segRgb, 255))
        dxDrawText(resultText, pillX + S(18), statusY, pillX + pillW - S(8), statusY + sv(32), C.THEME.gold, 0.95 * C.SY, C.FONT_HEAVY, "center", "center")
        statusY = statusY + sv(42)
    end

    local statusLine
    if inBonus then
        if tbl.bonusPhase == "pick_color" then
            statusLine = "Elige tu flapper (cada color cae en un x distinto)."
        elseif ca.bonusSpinning then
            statusLine = "Girando rueda bonus..."
        else
            statusLine = "Resultado del bonus"
        end
    elseif spinAt <= 0 then
        statusLine = "Sincronizando mesa..."
    elseif ca.spinning then
        statusLine = "Girando..."
    elseif locked then
        statusLine = "APUESTAS CERRADAS · Giro en " .. left .. "s"
    elseif getTickCount() < (crazyUI.newRoundUntil or 0) then
        statusLine = "Nueva ronda · Gira en " .. left .. "s"
    else
        statusLine = "Apostar · Gira en " .. left .. "s"
    end

    local pillW2 = layout.wheelColW - sv(16)
    local pillX2 = layout.wheelColX + sv(8)
    C.casinoDxDrawRoundedRectangle(pillX2, statusY, pillW2, sv(26), S(8), c({ 16, 14, 12 }, 210), false, locked and c({ 140, 40, 40 }, 120) or c(C.COL.accent, 90))
    dxDrawText(statusLine, pillX2, statusY, pillX2 + pillW2, statusY + sv(26), locked and c(C.COL.red) or c(C.COL.accent), 0.88 * C.SY, C.FONT_TEXT, "center", "center")
    statusY = statusY + sv(30)

    if not inBonus and spinAt > 0 then
        drawCrazyTimerBar(pillX2, statusY, pillW2, left, spinInterval, locked)
        statusY = statusY + sv(14)
    end

    if tbl.bonusPhase == "pick_color" then
        local betMap = getCachedCrazyBetMap(tbl)
        local canPick = crazyHasBetOn(betMap, "crazytime")
        local pickPanelY = C.L.contentY + sv(24)
        local pickPanelH = sv(188)
        local colorH = sv(58)
        local gap = sv(12)
        local colorW = (layout.boardW - gap * 2) / 3
        local colorIcons = { blue = "AZUL", green = "VERDE", yellow = "AMARILLO" }

        C.casinoDxDrawRoundedRectangle(
            layout.boardX - sv(10), pickPanelY, layout.boardW + sv(20), pickPanelH,
            S(14), c({ 12, 18, 28 }, 230), false, c(C.COL.accent, 120)
        )
        dxDrawText(
            "ELIGE TU FLAPPER",
            layout.boardX, pickPanelY + sv(12), layout.boardX + layout.boardW, pickPanelY + sv(36),
            C.THEME.gold, 0.78 * C.SY, C.FONT_HEAVY, "center", "top"
        )
        dxDrawText(
            "Azul, verde y amarillo caen en segmentos distintos de la rueda.",
            layout.boardX, pickPanelY + sv(34), layout.boardX + layout.boardW, pickPanelY + sv(52),
            C.THEME.textDim, 0.46 * C.SY, C.FONT_TEXT, "center", "top", true
        )
        if crazyUI.myColorPick then
            dxDrawText(
                "Seleccionado: " .. crazyLabel(crazyUI.myColorPick),
                layout.boardX, pickPanelY + sv(52), layout.boardX + layout.boardW, pickPanelY + sv(68),
                C.THEME.text, 0.52 * C.SY, C.FONT_TEXT, "center", "top"
            )
        end

        local colorRowY = pickPanelY + sv(78)

        for i, colName in ipairs(CRAZY_CT_COLORS) do
            local bx = layout.boardX + (i - 1) * (colorW + gap)
            local rgb = crazySpotRgb(colName)
            local col = c(rgb, 255)
            local picked = crazyUI.myColorPick == colName
            local label = colorIcons[colName] or crazyLabel(colName)

            C.casinoDxDrawRoundedRectangle(bx + S(2), colorRowY + S(3), colorW, colorH, sv(12), tocolor(0, 0, 0, 90))
            if canPick and C.uiButton(bx, colorRowY, colorW, colorH, "", {
                color = col, hoverColor = C.THEME.gold, hoverTextColor = C.THEME.white, scale = 0.56 * C.SY, disabled = false,
            }) then
                pickCrazyColor(colName)
            elseif not canPick then
                C.drawRoundRect(bx, colorRowY, colorW, colorH, c({ 40, 40, 48 }, 200), sv(12))
            end
            C.casinoDxDrawRoundedRectangle(bx + S(12), colorRowY + colorH * 0.5 - S(11), S(22), S(22), S(11), col)
            C.drawBorder(bx + S(12), colorRowY + colorH * 0.5 - S(11), S(22), S(22), C.THEME.white, 2)
            dxDrawText(label, bx + S(40), colorRowY, bx + colorW - S(8), colorRowY + colorH, C.THEME.white, 0.58 * C.SY, C.FONT_BOLD, "left", "center")
            if picked then
                C.drawBorder(bx - S(2), colorRowY - S(2), colorW + S(4), colorH + S(4), C.THEME.gold, 3)
            end
        end

        if not canPick then
            dxDrawText(
                "Apuesta a CRAZY para participar en el bonus.",
                layout.boardX, colorRowY + colorH + sv(10), layout.boardX + layout.boardW, colorRowY + colorH + sv(30),
                C.THEME.textDim, 0.5 * C.SY, C.FONT_TEXT, "center", "top"
            )
        end
    elseif not inBonus then
        if locked then
            C.casinoDxDrawRoundedRectangle(layout.wheelColX + sv(8), statusY + sv(8), layout.wheelColW - sv(16), sv(38), S(8), C.THEME.redDark)
            dxDrawText("RETIRAR FICHAS", layout.wheelColX + sv(8), statusY + sv(8), layout.wheelColX + layout.wheelColW - sv(8), statusY + sv(46), C.THEME.textDim, 0.58 * C.SY, C.FONT_TEXT, "center", "center")
        elseif C.uiButton(layout.wheelColX + sv(8), statusY + sv(8), layout.wheelColW - sv(16), sv(38), "RETIRAR FICHAS", {
            color = C.THEME.redDark, hoverColor = C.THEME.red, hoverTextColor = C.THEME.white, scale = 0.58 * C.SY, disabled = false,
        }) then
            triggerServerEvent("casino:crazyTimeClearBets", resourceRoot, tbl.id)
        end
    end

    C.renderBetBar("FICHA")

    if not (ca.spinning or ca.bonusSpinning or inBonus) then
        local betMap = getCachedCrazyBetMap(tbl)
        local distinctSpots = countCrazyDistinctSpotsFromMap(betMap)
        local atMaxSpots = distinctSpots >= CRAZY_MAX_SPOTS

        local boardTop = C.L.contentY + sv(6)
        local boardH = layout.infoY - boardTop + sv(8)
        C.casinoDxDrawRoundedRectangle(layout.boardX - sv(10), boardTop, layout.boardW + sv(20), boardH, S(14), c({ 10, 16, 12 }, 215), false, c(C.COL.accent, 100))
        dxDrawText("APUESTAS", layout.boardX, boardTop + sv(8), layout.boardX + layout.boardW, boardTop + sv(28), C.THEME.gold, 0.72 * C.SY, C.FONT_HEAVY, "left", "top")
        local slotLabel = distinctSpots .. " / " .. CRAZY_MAX_SPOTS
        local slotCol = atMaxSpots and c(C.COL.red) or c(C.COL.accent)
        dxDrawText(slotLabel, layout.boardX, boardTop + sv(8), layout.boardX + layout.boardW, boardTop + sv(28), slotCol, 0.72 * C.SY, C.FONT_BOLD, "right", "top")
        if atMaxSpots and not locked then
            dxDrawText("Maximo alcanzado", layout.boardX, boardTop + sv(28), layout.boardX + layout.boardW, boardTop + sv(44), C.THEME.textDim, 0.46 * C.SY, C.FONT_TEXT, "right", "top")
        end

        for _, spotBtn in ipairs(layout.spots) do
            local amount = betMap[spotBtn.spot] or 0
            local selected = amount > 0
            local disabled = not locked and not selected and atMaxSpots
            drawCrazyBetSpot(spotBtn.x, spotBtn.y, spotBtn.w, spotBtn.h, spotBtn.spot, amount, locked, disabled, selected)
        end

        dxDrawText("Tus apuestas:", layout.boardX, layout.infoY, layout.boardX + layout.boardW, layout.infoY + sv(20), C.THEME.gold, 0.58 * C.SY, C.FONT_TEXT, "left", "top")
        local listY = layout.infoY + sv(22)
        local listedMine = false
        for _, cell in ipairs(tbl.cellBets or {}) do
            for _, p in ipairs(cell.players or {}) do
                if p.name == C.casino.localName then
                    listedMine = true
                    if listY + sv(20) > layout.listMaxY then break end
                    dxDrawText(crazyLabel(cell.betType) .. ": " .. C.formatMoney(p.amount), layout.boardX, listY, layout.boardX + layout.boardW, listY + sv(20), C.THEME.text, 0.48 * C.SY, C.FONT_TEXT, "left", "top")
                    listY = listY + sv(20)
                end
            end
        end
        if not listedMine then
            dxDrawText("Sin fichas colocadas.", layout.boardX, listY, layout.boardX + layout.boardW, listY + sv(20), C.THEME.textDim, 0.48 * C.SY, C.FONT_TEXT, "left", "top")
        end
    end

    drawCrazyOutcomeBanner()
end
