local visible = false

local LAB_POS = {1305.3704833984, -1976.8841552734, 50.46875}
local RENDER_RANGE = 35
local CIRCLE_RANGE = 18
local ICON_RANGE = 25
local ICON_SIZE = 32

local textureCircle = nil
local textureCache = {}
local textureLoadFailed = {}

local sx, sy = guiGetScreenSize()
local aspect = sx / sy
local baseScale = math.min(sx / 1366, sy / 768)
local aspectAdjust = 1
if aspect >= 2.1 then
    aspectAdjust = 0.95
elseif aspect >= 1.95 then
    aspectAdjust = 0.98
elseif aspect <= 1.45 then
    aspectAdjust = 0.90
elseif aspect <= 1.60 then
    aspectAdjust = 0.94
end
local s = math.max(0.76, math.min(1.22, baseScale * aspectAdjust))
local panelScaleX = (aspect >= 2.1 and 1.05) or (aspect <= 1.45 and 0.92) or 1.0
local panelScaleY = (aspect <= 1.45 and 0.95) or 1.0

local fSub = "default-bold"
local fBody = "default-bold"
local fMed = "default-bold"
local fTitle = "default-bold"

local PW = math.floor(900 * s * panelScaleX)
local PH = math.floor(580 * s * panelScaleY)
local PX = math.floor((sx - PW) / 2)
local PY = math.floor((sy - PH) / 2)

local HEADER_H = math.floor(68 * s)
local PAD = math.floor(20 * s)
local CLOSE_SZ = math.floor(32 * s)
local TOP_TRACK_H = math.floor(36 * s)

local LIST_X = PX + PAD
local LIST_Y = PY + HEADER_H + PAD + TOP_TRACK_H
local LIST_W = math.floor(318 * s)
local LIST_H = PH - HEADER_H - PAD * 2 - TOP_TRACK_H

local GAME_X = LIST_X + LIST_W + math.floor(14 * s)
local GAME_Y = LIST_Y
local GAME_W = PW - PAD - GAME_X + PX
local GAME_H = LIST_H

local SLOT_W = math.floor(72 * s)
local SLOT_H = math.floor(72 * s)
local SLOT_G = math.floor(12 * s)

local anim = 0
local animState = "none"
local animSpeed = 0.1

local counts = {}
local cardRects = {}
local cardLayout = {}
local uiRects = {}

local stageMixOrder = {148, 152, 150, 149, 153}
local stageMixPlaced = {}
local hammerEquipped = false
local crushProgress = 0
local packaged = false
local isStriking = false
local reactionProgress = 0
local reactionNeedle = 0
local reactionDir = 1
local reactionTarget = 0.5
local reactionFeedbackText = ""
local reactionFeedbackColor = {180, 220, 255}
local reactionFeedbackTick = 0
local reactionLocked = false
local reactionScore = 0
local reactionTimeMs = 15000
local REACTION_TIME_LIMIT_MS = 15000
local alertaFabricacionMetaEnviada = false
local panelOpenTick = 0
local renderNow = 0

local dragging = {
    active = false,
    itemId = nil
}

local itemDefs = {
    {id = 148, name = "Acido clorhidrico"},
    {id = 149, name = "Acido tartarico"},
    {id = 150, name = "Alcohol etilico"},
    {id = 152, name = "Agua destilada"},
    {id = 153, name = "Filtro"},
    {id = 154, name = "Bolsas"},
    {id = 155, name = "Martillo"}
}

local function rebuildCardLayout()
    cardLayout = {}

    local cols = 2
    local cardW = math.floor((LIST_W - math.floor(36 * s)) / cols)
    local cardH = math.floor(94 * s)
    local gapX = math.floor(12 * s)
    local gapY = math.floor(10 * s)

    for i, it in ipairs(itemDefs) do
        local row = math.floor((i - 1) / cols)
        local col = (i - 1) % cols
        local x = LIST_X + math.floor(12 * s) + col * (cardW + gapX)
        local y = LIST_Y + math.floor(24 * s) + row * (cardH + gapY)
        cardLayout[#cardLayout + 1] = {x = x, y = y, w = cardW, h = cardH, itemId = it.id, name = it.name}
    end

    cardRects = cardLayout
end

local function ac(r, g, b, a)
    return tocolor(r, g, b, math.min(255, math.max(0, math.floor(a))))
end

local function rr(x, y, w, h, r, color)
    if r <= 0 then
        dxDrawRectangle(x, y, w, h, color)
        return
    end

    r = math.min(r, math.floor(w * 0.48), math.floor(h * 0.48))
    dxDrawRectangle(x + r, y, w - r * 2, h, color)
    dxDrawRectangle(x, y + r, r, h - r * 2, color)
    dxDrawRectangle(x + w - r, y + r, r, h - r * 2, color)
    dxDrawCircle(x + r, y + r, r, 180, 270, color, color, 12)
    dxDrawCircle(x + w - r, y + r, r, 270, 360, color, color, 12)
    dxDrawCircle(x + r, y + h - r, r, 90, 180, color, color, 12)
    dxDrawCircle(x + w - r, y + h - r, r, 0, 90, color, color, 12)
end

local function getTexture(path)
    local tex = textureCache[path]
    if tex and isElement(tex) then
        return tex
    end

    local created = dxCreateTexture(path, "argb", true, "clamp")
    if created then
        textureCache[path] = created
        return created
    end

    if not textureLoadFailed[path] then
        textureLoadFailed[path] = true
        outputDebugString(("[methCraft] No se pudo cargar textura: %s"):format(path), 2)
    end

    return nil
end

local function drawImageCached(x, y, w, h, path, rot, cx, cy, color)
    local tex = getTexture(path)
    if tex then
        dxDrawImage(x, y, w, h, tex, rot or 0, cx or 0, cy or 0, color)
    end
end

local function isIn(ax, ay, aw, ah, mx, my)
    return mx and my and mx >= ax and mx <= ax + aw and my >= ay and my <= ay + ah
end

local function easeOutCubic(t)
    return 1 - (1 - t) ^ 3
end

local function phaseReveal(index)
    local delay = (index - 1) * 170
    local t = (renderNow - panelOpenTick - delay) / 280
    t = math.max(0, math.min(1, t))
    return easeOutCubic(t)
end

local function getCount(itemId)
    return tonumber(counts[itemId] or counts[tostring(itemId)]) or 0
end

local function resetMinigame()
    stageMixPlaced = {}
    for i = 1, #stageMixOrder do
        stageMixPlaced[i] = false
    end
    hammerEquipped = false
    crushProgress = 0
    packaged = false
    isStriking = false
    reactionProgress = 0
    reactionNeedle = 0
    reactionDir = 1
    reactionTarget = 0.5
    reactionFeedbackText = ""
    reactionFeedbackTick = 0
    reactionLocked = false
    reactionScore = 0
    reactionTimeMs = REACTION_TIME_LIMIT_MS
    dragging.active = false
    dragging.itemId = nil
    alertaFabricacionMetaEnviada = false
    if #cardLayout == 0 then
        rebuildCardLayout()
    end
end

local function nextMixIndex()
    for i = 1, #stageMixOrder do
        if not stageMixPlaced[i] then
            return i
        end
    end
    return nil
end

local function mixDone()
    return nextMixIndex() == nil
end

local function reactionDone()
    return reactionLocked
end

local function canDragItem(itemId)
    if getCount(itemId) < 1 then
        return false
    end

    local nextIdx = nextMixIndex()
    if nextIdx then
        return itemId == stageMixOrder[nextIdx]
    end

    if not reactionDone() then
        return false
    end

    if not hammerEquipped then
        return itemId == 155
    end

    if crushProgress >= 100 and not packaged then
        return itemId == 154
    end

    return false
end

local function getCloseRect()
    local x = PX + PW - CLOSE_SZ - math.floor(16 * s)
    local y = PY + math.floor(17 * s)
    return x, y, CLOSE_SZ, CLOSE_SZ
end

local function getCraftButtonRect(baseX, crushW, bagX, bagY, bagW, bagH)
    local bw = math.floor(72 * s)
    local bh = bw
    local x = math.min(
        bagX + bagW + math.floor(10 * s),
        baseX + crushW - bw - math.floor(10 * s)
    )
    local y = bagY + math.floor((bagH - bh) / 2)
    return x, y, bw, bh
end

local function drawHeader(fa, mx, my)
    rr(PX, PY, PW, PH, math.floor(14 * s), ac(10, 14, 22, fa))
    rr(PX + 1, PY + 1, PW - 2, PH - 2, math.floor(13 * s), ac(18, 24, 36, fa))

    rr(PX, PY, PW, HEADER_H, math.floor(14 * s), ac(16, 23, 36, fa))
    dxDrawRectangle(PX, PY + HEADER_H - math.floor(14 * s), PW, math.floor(14 * s), ac(16, 23, 36, fa))

    dxDrawText("LABORATORIO DE METANFETAMINA",
        PX + math.floor(20 * s), PY + math.floor(14 * s),
        PX + PW - math.floor(70 * s), PY + math.floor(40 * s),
        ac(227, 241, 255, fa), 1, fTitle, "left", "center")

    dxDrawText("Mezcla insumos, equipa martillo y manten para golpear la bolsa sin procesar",
        PX + math.floor(20 * s), PY + math.floor(40 * s),
        PX + PW - math.floor(70 * s), PY + math.floor(58 * s),
        ac(90, 196, 255, fa), 1, fSub, "left", "center")

    local chipIn = phaseReveal(1)
    local chipY = PY + HEADER_H + PAD + math.floor((TOP_TRACK_H - math.floor(24 * s)) / 2) + math.floor((1 - chipIn) * 8)
    local chipW = math.floor(136 * s)
    local chipH = math.floor(24 * s)
    local chipGap = math.floor(8 * s)
    local chipX = PX + math.floor(20 * s)

    local chips = {
        {label = "Mezcla", done = mixDone()},
        {label = "Reaccion", done = reactionDone()},
        {label = "Molido", done = crushProgress >= 100}
    }

    for _, chip in ipairs(chips) do
        rr(chipX, chipY, chipW, chipH, math.floor(8 * s), chip.done and ac(48, 126, 76, fa * chipIn) or ac(30, 44, 64, fa * chipIn))
        dxDrawText(chip.done and (chip.label .. " OK") or chip.label,
            chipX, chipY, chipX + chipW, chipY + chipH,
            chip.done and ac(184, 245, 196, fa * chipIn) or ac(162, 186, 218, fa * chipIn), 1, fSub, "center", "center")
        chipX = chipX + chipW + chipGap
    end

    local cx, cy, cw, ch = getCloseRect()
    local hover = isIn(cx, cy, cw, ch, mx, my)
    rr(cx, cy, cw, ch, math.floor(8 * s), hover and ac(205, 52, 52, fa) or ac(32, 42, 62, fa))
    dxDrawText("x", cx, cy, cx + cw, cy + ch, ac(230, 240, 255, fa), 1, fTitle, "center", "center")
end

local function drawInventory(fa, mx, my)
    rr(LIST_X, LIST_Y, LIST_W, LIST_H, math.floor(12 * s), ac(13, 18, 28, fa))
    dxDrawText("INSUMOS", LIST_X + math.floor(12 * s), LIST_Y + math.floor(6 * s), LIST_X + LIST_W, LIST_Y + math.floor(24 * s), ac(126, 150, 184, fa), 1, fSub, "left", "top")

    if #cardLayout == 0 then
        rebuildCardLayout()
    end

    for _, card in ipairs(cardLayout) do
        local x, y = card.x, card.y
        local cardW, cardH = card.w, card.h

        local count = getCount(card.itemId)
        local allowed = canDragItem(card.itemId)
        local hover = isIn(x, y, cardW, cardH, mx, my)

        local bg = ac(24, 33, 49, fa)
        if allowed then
            bg = hover and ac(44, 88, 125, fa) or ac(30, 60, 88, fa)
        elseif count < 1 then
            bg = ac(16, 21, 32, fa)
        end

        rr(x, y, cardW, cardH, math.floor(9 * s), bg)
        rr(x + 1, y + 1, cardW - 2, cardH - 2, math.floor(8 * s), ac(11, 16, 24, fa * 0.7))

        local icon = math.floor(40 * s)
        drawImageCached(x + math.floor(10 * s), y + math.floor(10 * s), icon, icon, "assets/images/" .. card.itemId .. ".png", 0, 0, 0, count > 0 and ac(255, 255, 255, fa) or ac(110, 110, 110, fa))

        dxDrawText(card.name, x + math.floor(56 * s), y + math.floor(10 * s), x + cardW - math.floor(8 * s), y + math.floor(42 * s), ac(214, 229, 248, fa), 1, fSub, "left", "top", true, true)
        dxDrawText("x" .. count, x + math.floor(56 * s), y + math.floor(48 * s), x + cardW - math.floor(8 * s), y + cardH - math.floor(8 * s), count > 0 and ac(90, 196, 255, fa) or ac(100, 116, 140, fa), 1, fBody, "left", "bottom")
    end
end

local function drawProcess(fa, mx, my)
    rr(GAME_X, GAME_Y, GAME_W, GAME_H, math.floor(12 * s), ac(13, 18, 28, fa))
    dxDrawText("PROCESO", GAME_X + math.floor(12 * s), GAME_Y + math.floor(6 * s), GAME_X + GAME_W, GAME_Y + math.floor(24 * s), ac(126, 150, 184, fa), 1, fSub, "left", "top")

    local baseX = GAME_X + math.floor(20 * s)
    local baseY = GAME_Y + math.floor(34 * s)
    local inMix = phaseReveal(1)
    local inReact = phaseReveal(2)
    local inCrush = phaseReveal(3)
    local yMix = math.floor((1 - inMix) * 12)
    local yReact = math.floor((1 - inReact) * 12)
    local yCrush = math.floor((1 - inCrush) * 12)

    dxDrawText("Fase 1: mezcla en orden", baseX, baseY + yMix, GAME_X + GAME_W - math.floor(20 * s), baseY + math.floor(18 * s) + yMix, ac(166, 188, 216, fa * inMix), 1, fSub, "left", "top")

    local nextIdx = nextMixIndex()
    for i, itemId in ipairs(stageMixOrder) do
        local x = baseX + ((i - 1) % 3) * (SLOT_W + SLOT_G)
        local y = baseY + math.floor(22 * s) + math.floor((i - 1) / 3) * (SLOT_H + SLOT_G) + yMix

        local placed = stageMixPlaced[i]
        local isNext = nextIdx == i

        local slotBg = placed and ac(35, 92, 58, fa * inMix) or ac(24, 34, 52, fa * inMix)
        if isNext then
            slotBg = ac(44, 108, 156, fa * inMix)
        end

        rr(x, y, SLOT_W, SLOT_H, math.floor(10 * s), slotBg)

        local alpha = placed and 255 or 150
        drawImageCached(x + math.floor(18 * s), y + math.floor(18 * s), math.floor(46 * s), math.floor(46 * s), "assets/images/" .. itemId .. ".png", 0, 0, 0, ac(255, 255, 255, alpha * (fa / 255) * inMix))

        if isNext then
                dxDrawText("SIGUE", x, y + SLOT_H - math.floor(18 * s), x + SLOT_W, y + SLOT_H - math.floor(4 * s), ac(190, 220, 255, fa * inMix), 1, fSub, "center", "center")
        end
    end

    local chemY = baseY + math.floor(188 * s) + yReact
    local chemH = math.floor(64 * s)
    local chemW = GAME_W - math.floor(40 * s)

    rr(baseX, chemY, chemW, chemH, math.floor(10 * s), ac(18, 28, 41, fa * inReact))
    dxDrawText("Fase 1.5: estabiliza reaccion (clic cuando aguja entre en zona verde)",
        baseX + math.floor(10 * s), chemY + math.floor(6 * s), baseX + chemW - math.floor(10 * s), chemY + math.floor(22 * s),
        ac(166, 188, 216, fa * inReact), 1, fSub, "left", "top")

    local chemBarX = baseX + math.floor(12 * s)
    local chemBarY = chemY + math.floor(24 * s)
    local chemBarW = chemW - math.floor(24 * s)
    local chemBarH = math.floor(14 * s)
    local targetW = math.floor(chemBarW * 0.16)
    local targetX = chemBarX + math.floor((chemBarW - targetW) * reactionTarget)
    local needleX = chemBarX + math.floor(chemBarW * reactionNeedle)

    rr(chemBarX, chemBarY, chemBarW, chemBarH, math.floor(5 * s), ac(22, 32, 46, fa * inReact))
    rr(targetX, chemBarY, targetW, chemBarH, math.floor(5 * s), ac(68, 188, 104, fa * 0.9 * inReact))
    rr(needleX - math.floor(3 * s), chemBarY - math.floor(3 * s), math.floor(6 * s), chemBarH + math.floor(6 * s), math.floor(3 * s), ac(210, 236, 255, fa * inReact))

    local reactFillW = math.floor((chemW - math.floor(140 * s)) * math.max(0, math.min(1, reactionProgress / 100)))
    rr(baseX + math.floor(12 * s), chemY + math.floor(45 * s), chemW - math.floor(140 * s), math.floor(10 * s), math.floor(5 * s), ac(22, 32, 46, fa * inReact))
    if reactFillW > 0 then
        rr(baseX + math.floor(12 * s), chemY + math.floor(45 * s), reactFillW, math.floor(10 * s), math.floor(5 * s), ac(66, 166, 240, fa * inReact))
    end
    dxDrawText(("Reaccion: %d%%"):format(math.floor(reactionProgress)),
        baseX + chemW - math.floor(120 * s), chemY + math.floor(38 * s), baseX + chemW - math.floor(10 * s), chemY + chemH,
        ac(172, 214, 252, fa * inReact), 1, fSub, "right", "center")

    local timeLabel = math.max(0, math.ceil(reactionTimeMs / 1000))
    dxDrawText(("Tiempo: %ds"):format(timeLabel),
        baseX + chemW - math.floor(120 * s), chemY + math.floor(20 * s), baseX + chemW - math.floor(10 * s), chemY + math.floor(36 * s),
        reactionLocked and ac(166, 206, 236, fa * inReact) or ac(255, 214, 138, fa * inReact), 1, fSub, "right", "center")

    if reactionFeedbackTick > 0 then
        local elapsed = renderNow - reactionFeedbackTick
        if elapsed <= 700 then
            local p = 1 - (elapsed / 700)
            local tScale = 1 + (0.35 * p)
            dxDrawText(reactionFeedbackText,
                chemBarX, chemBarY - math.floor(22 * s), chemBarX + chemBarW, chemBarY,
                ac(reactionFeedbackColor[1], reactionFeedbackColor[2], reactionFeedbackColor[3], fa * p * inReact),
                tScale, fBody, "center", "bottom")
        end
    end

    local crushY = chemY + chemH + math.floor(10 * s) + yCrush
    local crushH = math.floor(108 * s)
    local crushW = GAME_W - math.floor(40 * s)

    rr(baseX, crushY, crushW, crushH, math.floor(10 * s), ac(18, 28, 41, fa * inCrush))
    dxDrawText("Fase 2: equipa martillo, muele y luego empaca con bolsa", baseX + math.floor(10 * s), crushY + math.floor(8 * s), baseX + crushW - math.floor(10 * s), crushY + math.floor(24 * s), ac(166, 188, 216, fa * inCrush), 1, fSub, "left", "top")

    local equipX = baseX + math.floor(14 * s)
    local equipY = crushY + math.floor(30 * s)
    local equipW = math.floor(112 * s)
    local equipH = math.floor(66 * s)

    rr(equipX, equipY, equipW, equipH, math.floor(8 * s), hammerEquipped and ac(45, 98, 63, fa * inCrush) or ac(27, 40, 58, fa * inCrush))
    drawImageCached(equipX + math.floor(8 * s), equipY + math.floor(12 * s), math.floor(38 * s), math.floor(38 * s), "assets/images/155.png", 0, 0, 0, ac(255, 255, 255, fa * inCrush))
    dxDrawText(hammerEquipped and "MARTILLO EQUIPADO" or "ARRASTRA MARTILLO", equipX + math.floor(52 * s), equipY, equipX + equipW - math.floor(6 * s), equipY + equipH, hammerEquipped and ac(172, 240, 186, fa * inCrush) or ac(152, 176, 206, fa * inCrush), 1, fSub, "left", "center", true, true)

    local bagX = equipX + equipW + math.floor(18 * s)
    local bagY = equipY - math.floor(8 * s)
    local bagW = math.floor(138 * s)
    local bagH = math.floor(80 * s)

    local pulse = (math.sin(getTickCount() / 80) + 1) * 0.5
    local shake = isStriking and (2 + pulse * 3) or 0

    rr(bagX, bagY, bagW, bagH, math.floor(9 * s), mixDone() and ac(44, 64, 84, fa * inCrush) or ac(24, 34, 49, fa * inCrush))
    drawImageCached(bagX + math.floor(20 * s) + shake, bagY + math.floor(8 * s), math.floor(108 * s), math.floor(66 * s), "assets/images/metasinproce.png", 0, 0, 0, mixDone() and ac(255, 255, 255, fa * inCrush) or ac(130, 130, 130, fa * inCrush))

    local progressX = bagX
    local progressY = bagY + bagH + math.floor(8 * s)
    local progressW = bagW
    local progressH = math.floor(16 * s)

    rr(progressX, progressY, progressW, progressH, math.floor(6 * s), ac(19, 28, 40, fa * inCrush))
    local fill = math.max(0, math.min(1, crushProgress / 100))
    if fill > 0 then
        rr(progressX, progressY, math.max(progressH, math.floor(progressW * fill)), progressH, math.floor(6 * s), ac(76, 208, 104, fa * inCrush))
    end

    dxDrawText(("MOLIDO: %d%%"):format(math.floor(crushProgress)),
        bagX, progressY + math.floor(14 * s), bagX + bagW, progressY + math.floor(30 * s),
        ac(172, 228, 182, fa * inCrush), 1, fBody, "center", "top")

    local helpText = "Golpea directo la bolsa (no la barra)"
    if crushProgress >= 100 and not packaged then
        helpText = "Molienda lista: arrastra BOLSAS para empacar"
    elseif packaged then
        helpText = "Empaquetado listo: ya puedes fabricar"
    end
    dxDrawText(helpText,
        bagX, progressY + math.floor(28 * s), bagX + bagW, progressY + math.floor(44 * s),
        ac(188, 216, 196, fa * inCrush), 1, fSub, "center", "top")

    if packaged then
        rr(bagX + math.floor(8 * s), bagY + math.floor(8 * s), math.floor(34 * s), math.floor(18 * s), math.floor(5 * s), ac(58, 172, 88, fa * inCrush))
        dxDrawText("OK", bagX + math.floor(8 * s), bagY + math.floor(8 * s), bagX + math.floor(42 * s), bagY + math.floor(26 * s), ac(12, 24, 16, fa * inCrush), 1, fSub, "center", "center")
    end

    local btnX, btnY, btnW, btnH = getCraftButtonRect(baseX, crushW, bagX, bagY, bagW, bagH)
    local ready = crushProgress >= 100 and packaged
    local hBtn = isIn(btnX, btnY, btnW, btnH, mx, my)
    rr(btnX, btnY, btnW, btnH, math.floor(10 * s), ready and (hBtn and ac(88, 202, 108, fa) or ac(60, 178, 86, fa)) or ac(30, 42, 60, fa))
    dxDrawText("FABRICAR", btnX, btnY, btnX + btnW, btnY + btnH, ready and ac(10, 20, 12, fa) or ac(110, 126, 146, fa), 1, fSub, "center", "center")

    return {
        equipZone = {x = equipX, y = equipY, w = equipW, h = equipH},
        bagZone = {x = bagX, y = bagY, w = bagW, h = bagH},
        bagHitZone = {x = bagX + math.floor(20 * s), y = bagY + math.floor(8 * s), w = math.floor(108 * s), h = math.floor(66 * s)},
        packZone = {x = bagX, y = bagY, w = bagW, h = bagH},
        reactTapZone = {x = chemBarX, y = chemBarY - math.floor(6 * s), w = chemBarW, h = chemBarH + math.floor(12 * s)},
        craftButton = {x = btnX, y = btnY, w = btnW, h = btnH}
    }
end

local lastTick = getTickCount()

local function onReactionTap()
    if not mixDone() or reactionLocked then
        return
    end

    local hitMin = math.max(0, reactionTarget - 0.08)
    local hitMax = math.min(1, reactionTarget + 0.08)
    if reactionNeedle >= hitMin and reactionNeedle <= hitMax then
        local distance = math.abs(reactionNeedle - reactionTarget)
        if distance <= 0.03 then
            reactionProgress = math.min(100, reactionProgress + 30)
            reactionFeedbackText = "PERFECTO GOLPE +30"
            reactionFeedbackColor = {116, 255, 154}
        else
            reactionProgress = math.min(100, reactionProgress + 20)
            reactionFeedbackText = "BUEN GOLPE +20"
            reactionFeedbackColor = {144, 214, 255}
        end
    else
        reactionProgress = math.max(0, reactionProgress - 10)
        reactionFeedbackText = "FALLO -10"
        reactionFeedbackColor = {255, 154, 154}
    end
    reactionFeedbackTick = getTickCount()

    if reactionProgress >= 100 then
        reactionProgress = 100
        reactionScore = 100
        reactionLocked = true
    end

    reactionTarget = math.random(15, 75) / 100
end

local function updateReactionState(dt)
    if not mixDone() or reactionLocked then
        return
    end

    reactionTimeMs = math.max(0, reactionTimeMs - dt)
    if reactionTimeMs <= 0 then
        reactionLocked = true
        reactionScore = math.floor(reactionProgress)
        reactionFeedbackText = ("TIEMPO! FINAL %d%%"):format(reactionScore)
        reactionFeedbackColor = {255, 210, 140}
        reactionFeedbackTick = getTickCount()
        return
    end

    local speed = 0.0012 * dt
    reactionNeedle = reactionNeedle + reactionDir * speed

    if reactionNeedle >= 1 then
        reactionNeedle = 1
        reactionDir = -1
    elseif reactionNeedle <= 0 then
        reactionNeedle = 0
        reactionDir = 1
    end
end

local function updateStrikeState(mx, my, dt)
    if not mixDone() or not reactionDone() or not hammerEquipped then
        isStriking = false
        return
    end

    local zone = uiRects.bagHitZone
    local canHit = zone and isIn(zone.x, zone.y, zone.w, zone.h, mx, my)
    local mouseDown = getKeyState("mouse1")

    if mouseDown and canHit then
        isStriking = true
        crushProgress = math.min(100, crushProgress + dt * 0.012)
    else
        isStriking = false
    end
end

local function renderPanel()
    if not visible then return end

    if animState == "fadeIn" then
        anim = math.min(anim + animSpeed, 1)
        if anim >= 1 then
            animState = "opened"
        end
    end

    local ea = easeOutCubic(anim)
    local fa = ea * 255
    local oa = ea * 182

    local mx, my
    local cx, cy = getCursorPosition()
    if cx and cy then
        mx, my = cx * sx, cy * sy
    end

    local now = getTickCount()
    local dt = math.max(0, now - lastTick)
    lastTick = now
    renderNow = now

    dxDrawRectangle(0, 0, sx, sy, ac(0, 0, 0, oa))

    drawHeader(fa, mx, my)
    drawInventory(fa, mx, my)
    uiRects = drawProcess(fa, mx, my)

    updateReactionState(dt)
    updateStrikeState(mx, my, dt)

    if dragging.active and dragging.itemId and mx and my then
        local img = math.floor(50 * s)
        drawImageCached(mx - img / 2, my - img / 2, img, img, "assets/images/" .. dragging.itemId .. ".png", 0, 0, 0, ac(255, 255, 255, fa))
    end

    if hammerEquipped and mixDone() and mx and my then
        local rot = isStriking and math.sin(now / 60) * 25 or -20
        local hs = math.floor(54 * s)
        drawImageCached(mx - hs / 2, my - hs / 2, hs, hs, "assets/images/155.png", rot, 0, 0, ac(255, 255, 255, fa * 0.92))
    end
end

local renderAttached = false
local nearLab = false
local CHECK_INTERVAL = 600

local function needsRender()
    return visible or nearLab
end

local function updateNearLab()
    local px, py, pz = getElementPosition(localPlayer)
    nearLab = getDistanceBetweenPoints3D(px, py, pz, LAB_POS[1], LAB_POS[2], LAB_POS[3]) <= RENDER_RANGE

    if nearLab and not textureCircle then
        textureCircle = dxCreateTexture("assets/images/circle.png", "argb", true, "wrap")
    elseif not nearLab and textureCircle and isElement(textureCircle) then
        destroyElement(textureCircle)
        textureCircle = nil
    end
end

local function drawWorldMarker()
    if visible then
        renderPanel()
        return
    end

    if not nearLab then
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints3D(px, py, pz, LAB_POS[1], LAB_POS[2], LAB_POS[3])
    if dist > RENDER_RANGE then
        return
    end

    local now = getTickCount()
    local time = now / 600
    local wx, wy, wz = LAB_POS[1], LAB_POS[2], LAB_POS[3]

    if dist <= ICON_RANGE then
        local bounce = math.sin(time) * 0.25
        local scrX, scrY = getScreenFromWorldPosition(wx, wy, wz + 1.2 + bounce)
        if scrX and scrY then
            if textureCircle and isElement(textureCircle) and dist <= CIRCLE_RANGE then
                local radius = 0.9
                local color = tocolor(90, 196, 255, 200)
                local angle = time * 0.8
                local c, ss = math.cos(angle), math.sin(angle)
                local x1, y1 = wx - radius * c + radius * ss, wy - radius * ss - radius * c
                local x2, y2 = wx + radius * c + radius * ss, wy + radius * ss - radius * c
                local x3, y3 = wx - radius * c - radius * ss, wy - radius * ss + radius * c
                local x4, y4 = wx + radius * c - radius * ss, wy + radius * ss + radius * c
                dxDrawMaterialPrimitive3D("trianglestrip", textureCircle, "postfx",
                    {x1, y1, wz + 0.02, color, 0, 0}, {x2, y2, wz + 0.02, color, 1, 0},
                    {x3, y3, wz + 0.02, color, 0, 1}, {x4, y4, wz + 0.02, color, 1, 1})
            end
            drawImageCached(scrX - ICON_SIZE / 2, scrY - ICON_SIZE / 2, ICON_SIZE, ICON_SIZE,
                "assets/images/shop.png", 0, 0, 0, tocolor(90, 196, 255, 230))
        end
    end
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    for _, tex in pairs(textureCache) do
        if isElement(tex) then
            destroyElement(tex)
        end
    end
    textureCache = {}
    textureLoadFailed = {}
end)

local function onRender()
    drawWorldMarker()
    if not needsRender() and renderAttached then
        removeEventHandler("onClientRender", root, onRender)
        renderAttached = false
    end
end

updateNearLab()
setTimer(function()
    updateNearLab()
    if needsRender() and not renderAttached then
        addEventHandler("onClientRender", root, onRender)
        renderAttached = true
    end
end, CHECK_INTERVAL, 0)

local function tryDrop(itemId, mx, my)
    local nextIdx = nextMixIndex()
    if nextIdx then
        local slotCol = (nextIdx - 1) % 3
        local slotRow = math.floor((nextIdx - 1) / 3)
        local baseX = GAME_X + math.floor(20 * s)
        local baseY = GAME_Y + math.floor(34 * s)
        local slotX = baseX + slotCol * (SLOT_W + SLOT_G)
        local slotY = baseY + math.floor(22 * s) + slotRow * (SLOT_H + SLOT_G)

        if isIn(slotX, slotY, SLOT_W, SLOT_H, mx, my) and itemId == stageMixOrder[nextIdx] then
            stageMixPlaced[nextIdx] = true
            if nextIdx == 1 and not alertaFabricacionMetaEnviada then
                alertaFabricacionMetaEnviada = true
                triggerServerEvent("methCraft:alertaCamaraPolicias", localPlayer)
            end
            return true
        end
        return false
    end

    if reactionDone() and not hammerEquipped and uiRects.equipZone then
        local r = uiRects.equipZone
        if isIn(r.x, r.y, r.w, r.h, mx, my) and itemId == 155 then
            hammerEquipped = true
            return true
        end
    end

    if hammerEquipped and crushProgress >= 100 and not packaged and uiRects.packZone then
        local r = uiRects.packZone
        if isIn(r.x, r.y, r.w, r.h, mx, my) and itemId == 154 then
            packaged = true
            return true
        end
    end

    return false
end

bindKey("backspace", "down", function()
    if visible then
        visible = false
        showCursor(false)
        resetMinigame()
    end
end)

addEventHandler("onClientClick", root, function(button, state, mx, my)
    if not visible or animState ~= "opened" then return end
    if button ~= "left" then return end

    local cx, cy, cw, ch = getCloseRect()

    if state == "down" then
        if isIn(cx, cy, cw, ch, mx, my) then
            visible = false
            showCursor(false)
            resetMinigame()
            return
        end

        local btn = uiRects.craftButton
        if btn and isIn(btn.x, btn.y, btn.w, btn.h, mx, my) and crushProgress >= 100 and packaged then
            triggerServerEvent("methCraft:finish", localPlayer, math.floor(reactionScore))
            return
        end

        local reactZone = uiRects.reactTapZone
        if reactZone and isIn(reactZone.x, reactZone.y, reactZone.w, reactZone.h, mx, my) then
            onReactionTap()
            return
        end

        if not isStriking then
            for _, card in ipairs(cardRects) do
                if isIn(card.x, card.y, card.w, card.h, mx, my) and canDragItem(card.itemId) then
                    dragging.active = true
                    dragging.itemId = card.itemId
                    return
                end
            end
        end
    end

    if state == "up" and dragging.active and dragging.itemId then
        tryDrop(dragging.itemId, mx, my)
        dragging.active = false
        dragging.itemId = nil
    end
end)

addEvent("methCraft:openPanel", true)
addEventHandler("methCraft:openPanel", root, function(serverCounts)
    counts = serverCounts or {}
    rebuildCardLayout()
    resetMinigame()
    visible = true
    anim = 0
    animState = "fadeIn"
    panelOpenTick = getTickCount()
    lastTick = getTickCount()
    showCursor(true)

    if not renderAttached then
        addEventHandler("onClientRender", root, onRender)
        renderAttached = true
    end
end)

addEvent("methCraft:syncCounts", true)
addEventHandler("methCraft:syncCounts", root, function(serverCounts)
    counts = serverCounts or {}
    resetMinigame()
end)
