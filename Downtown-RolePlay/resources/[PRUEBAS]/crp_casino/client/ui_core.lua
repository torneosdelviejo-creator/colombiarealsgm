--[[ crp_casino — UI estilo shops (SVG nítido + glass oscuro + oro casino) ]]
CasinoUI = {}

local uiScale = 1
local screenW, screenH = guiGetScreenSize()

local function S(n) return n * uiScale end
local function px(n) return math.max(8, math.floor(n * uiScale + 0.5)) end

CasinoUI.COL = {
    glass      = { 14, 12, 18 },
    glassEdge  = { 48, 42, 58 },
    header     = { 58, 12, 22 },
    accent     = { 228, 188, 62 },
    accentSoft = { 255, 215, 90 },
    felt       = { 10, 58, 38 },
    feltEdge   = { 18, 92, 58 },
    green      = { 46, 204, 113 },
    greenHov   = { 72, 230, 130 },
    red        = { 220, 48, 58 },
    redHov     = { 255, 80, 90 },
    gold       = { 240, 190, 48 },
    goldHov    = { 255, 220, 80 },
    text       = { 244, 246, 250 },
    textDim    = { 148, 150, 162 },
    card       = { 26, 24, 34 },
    cardHov    = { 42, 36, 52 },
}

function CasinoUI.c(t, a)
    return tocolor(t[1], t[2], t[3], a or 255)
end

-- Compatibilidad con client.lua (THEME.gold etc.)
CasinoUI.THEME = setmetatable({}, {
    __index = function(_, k)
        local map = {
            dim = CasinoUI.c({ 0, 0, 0 }, 165),
            panel = CasinoUI.c(CasinoUI.COL.glass, 245),
            panelTop = CasinoUI.c(CasinoUI.COL.header, 235),
            card = CasinoUI.c(CasinoUI.COL.card),
            cardSoft = CasinoUI.c(CasinoUI.COL.cardHov),
            line = CasinoUI.c(CasinoUI.COL.accent, 90),
            felt = CasinoUI.c(CasinoUI.COL.felt),
            feltDark = CasinoUI.c({ 6, 38, 26 }),
            gold = CasinoUI.c(CasinoUI.COL.accent),
            goldSoft = CasinoUI.c(CasinoUI.COL.accent, 70),
            goldGlow = CasinoUI.c(CasinoUI.COL.accentSoft, 40),
            text = CasinoUI.c(CasinoUI.COL.text),
            textDim = CasinoUI.c(CasinoUI.COL.textDim),
            green = CasinoUI.c(CasinoUI.COL.green),
            greenDark = CasinoUI.c({ 18, 110, 68 }),
            red = CasinoUI.c(CasinoUI.COL.red),
            redDark = CasinoUI.c({ 120, 24, 32 }),
            black = CasinoUI.c({ 22, 22, 28 }),
            chip = CasinoUI.c(CasinoUI.COL.card),
            white = tocolor(255, 255, 255, 255),
        }
        return map[k]
    end
})

local fontTitle = "default-bold"
local fontBold = "default-bold"
local fontSmall = "default"
local fontHeavy = "default-bold"
local fontsReady = false

function CasinoUI.getFonts()
    return fontTitle, fontBold, fontSmall, fontHeavy
end

function CasinoUI.loadFonts()
    if fontsReady then return end
    local title = dxCreateFont("fonts/sfprodisplay-bold.ttf", px(16), false, "cleartype")
    local bold = dxCreateFont("fonts/sfprodisplay-bold.ttf", px(12), false, "cleartype")
    local heavy = dxCreateFont("fonts/sfprodisplay-bold.ttf", px(13), false, "cleartype")
    local light = dxCreateFont("fonts/sfprodisplaylight.otf", px(11), false, "cleartype")
    if title and isElement(title) then fontTitle = title end
    if bold and isElement(bold) then fontBold = bold end
    if heavy and isElement(heavy) then fontHeavy = heavy end
    if light and isElement(light) then fontSmall = light end
    fontsReady = true
end

function CasinoUI.destroyFonts()
    for _, f in pairs({ fontTitle, fontBold, fontSmall, fontHeavy }) do
        if isElement(f) then destroyElement(f) end
    end
    fontTitle, fontBold, fontSmall, fontHeavy = "default-bold", "default-bold", "default", "default-bold"
    fontsReady = false
end

function CasinoUI.init(opts)
    opts = opts or {}
    if opts.screenW then screenW = opts.screenW end
    if opts.screenH then screenH = opts.screenH end
    if opts.scale then
        uiScale = opts.scale
    elseif opts.SX then
        uiScale = opts.SX
    end
end

function CasinoUI.S(n) return S(n) end

local uiTextures = {}

function CasinoUI.loadTextures()
    if not uiTextures.panel_bg or not isElement(uiTextures.panel_bg) then
        uiTextures.panel_bg = dxCreateTexture("assets/ui/panel_bg.png", "dxt5", true, "clamp")
    end
    if not uiTextures.chip_red or not isElement(uiTextures.chip_red) then
        uiTextures.chip_red = dxCreateTexture("assets/ui/chip_red.png", "dxt5", true, "clamp")
    end
    if not uiTextures.spark or not isElement(uiTextures.spark) then
        uiTextures.spark = dxCreateTexture("assets/ui/spark_win.png", "dxt5", true, "clamp")
    end

    if uiTextures.panel_bg and not isElement(uiTextures.panel_bg) then uiTextures.panel_bg = nil end
    if uiTextures.chip_red and not isElement(uiTextures.chip_red) then uiTextures.chip_red = nil end
    if uiTextures.spark and not isElement(uiTextures.spark) then uiTextures.spark = nil end
end

function CasinoUI.destroyTextures()
    for _, tex in pairs(uiTextures) do
        if tex and isElement(tex) then
            destroyElement(tex)
        end
    end
    uiTextures = {}
end

function CasinoUI.getTexture(name)
    local tex = uiTextures[name]
    return (tex and isElement(tex)) and tex or nil
end

local function drawPanelBgImage(x, y, w, h, alpha)
    local tex = uiTextures.panel_bg
    if not tex or not isElement(tex) then
        return false
    end

    dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, math.floor(255 * (alpha or 1))))
    return true
end

function CasinoUI.drawChipIcon(x, y, size, alpha)
    local tex = uiTextures.chip_red
    if not tex or not isElement(tex) then
        return false
    end

    dxDrawImage(x, y, size, size, tex, 0, 0, 0, tocolor(255, 255, 255, alpha or 255))
    return true
end

function CasinoUI.drawPanelContentArea(x, y, w, h, alpha)
    alpha = alpha or 1

    if drawPanelBgImage(x, y, w, h, alpha) then
        return
    end

    casinoDxDrawRoundedRectangle(
        x, y, w, h, S(16),
        CasinoUI.c(CasinoUI.COL.felt, math.floor(220 * alpha)),
        false,
        CasinoUI.c(CasinoUI.COL.feltEdge, math.floor(160 * alpha))
    )
end

function CasinoUI.roundRect(x, y, w, h, radius, color, borderColor)
    casinoDxDrawRoundedRectangle(x, y, w, h, radius, color, false, borderColor)
end

function CasinoUI.drawRoundRect(x, y, w, h, color, radius)
    CasinoUI.roundRect(x, y, w, h, radius or S(10), color)
end

function CasinoUI.drawBorder(x, y, w, h, color, thick)
    thick = thick or 1
    dxDrawRectangle(x, y, w, thick, color)
    dxDrawRectangle(x, y + h - thick, w, thick, color)
    dxDrawRectangle(x, y, thick, h, color)
    dxDrawRectangle(x + w - thick, y, thick, h, color)
end

local particles = {}

function CasinoUI.spawnPanelParticles()
    particles = {}
    for i = 1, 22 do
        particles[i] = { x = math.random(), y = math.random(), s = math.random(6, 18) / 10, sp = math.random(3, 12) / 1000, a = math.random(25, 65) }
    end
end

function CasinoUI.drawPanelParticles(x, y, w, h, headerH, alpha)
    for _, p in ipairs(particles) do
        p.y = p.y - p.sp
        if p.y < 0 then p.y = 1; p.x = math.random() end
        local px2 = x + p.x * w
        local py2 = y + p.y * h
        if py2 > y + headerH and py2 < y + h - S(8) then
            dxDrawRectangle(px2, py2, S(p.s), S(p.s), CasinoUI.c(CasinoUI.COL.accentSoft, p.a * alpha))
        end
    end
end

function CasinoUI.drawPanelFrame(baseX, baseY, w, h, alpha, headerH)
    alpha = alpha or 1
    headerH = headerH or S(96)

    dxDrawRectangle(0, 0, screenW, screenH, tocolor(0, 0, 0, math.floor(165 * alpha)))

    casinoDxDrawRoundedRectangle(baseX - S(8), baseY + S(12), w + S(16), h + S(8), S(24), tocolor(0, 0, 0, math.floor(130 * alpha)))
    casinoDxDrawRoundedRectangle(baseX, baseY, w, h, S(22), CasinoUI.c(CasinoUI.COL.glass, math.floor(248 * alpha)), false, CasinoUI.c(CasinoUI.COL.glassEdge, math.floor(70 * alpha)))

    casinoDxDrawRoundedRectangle(baseX, baseY, w, headerH, S(22), CasinoUI.c(CasinoUI.COL.header, math.floor(238 * alpha)))
    dxDrawRectangle(baseX, baseY + headerH - S(28), w, S(28), CasinoUI.c(CasinoUI.COL.glass, math.floor(235 * alpha)))
    dxDrawRectangle(baseX + S(22), baseY + headerH - S(2), w - S(44), S(2), CasinoUI.c(CasinoUI.COL.accent, math.floor(230 * alpha)))

    CasinoUI.drawPanelParticles(baseX, baseY, w, h, headerH, alpha)

    return baseX, baseY, w, h
end

function CasinoUI.drawFeltTable(x, y, w, h, alpha)
    alpha = alpha or 1

    if drawPanelBgImage(x, y, w, h, alpha) then
        dxDrawRectangle(x + S(14), y + S(14), w - S(28), S(3), CasinoUI.c(CasinoUI.COL.accent, math.floor(120 * alpha)))
        return
    end

    casinoDxDrawRoundedRectangle(x, y, w, h, S(18), CasinoUI.c(CasinoUI.COL.felt, math.floor(255 * alpha)), false, CasinoUI.c(CasinoUI.COL.feltEdge, math.floor(200 * alpha)))
    dxDrawRectangle(x + S(14), y + S(14), w - S(28), S(3), CasinoUI.c(CasinoUI.COL.accent, math.floor(120 * alpha)))
end

function CasinoUI.pointIn(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

function CasinoUI.uiButton(ctx, x, y, w, h, label, opt)
    opt = opt or {}
    local hover = CasinoUI.pointIn(ctx.cursorX, ctx.cursorY, x, y, w, h)
    local accentCol = opt.accentCol or CasinoUI.COL.accent
    local radius = opt.radius or S(12)
    local legacy = opt.color ~= nil

    if hover and not opt.disabled then
        casinoDxDrawRoundedRectangle(x - S(2), y - S(2), w + S(4), h + S(4), radius + S(2), CasinoUI.c(accentCol, 55))
    end

    local fill
    if legacy then
        fill = opt.color
        if opt.disabled then
            fill = tocolor(36, 36, 42, 180)
        elseif hover and opt.hoverColor then
            fill = opt.hoverColor
        end
        casinoDxDrawRoundedRectangle(x, y, w, h, radius, fill, false, CasinoUI.c(accentCol, hover and 180 or 80))
    else
        local baseCol = opt.baseCol or CasinoUI.COL.card
        local hovCol = opt.hoverCol or CasinoUI.COL.cardHov
        local col = baseCol
        if opt.disabled then
            col = { 36, 36, 42 }
        elseif hover then
            col = hovCol
        end
        casinoDxDrawRoundedRectangle(x, y, w, h, radius, CasinoUI.c(col, opt.disabled and 180 or 240), false, CasinoUI.c(accentCol, hover and 180 or 80))
    end

    local textCol = CasinoUI.c(CasinoUI.COL.text)
    if opt.disabled then
        textCol = CasinoUI.c(CasinoUI.COL.textDim)
    elseif legacy and opt.hoverTextColor and hover then
        textCol = opt.hoverTextColor
    end

    local scale = opt.scale or 1
    local fnt = opt.font or fontHeavy
    local clip = opt.clip == true
    if opt.chipIcon and CasinoUI.drawChipIcon(x + S(8), y + h / 2 - S(14), S(28), 255) then
        dxDrawText(label, x + S(38), y, x + w - S(6), y + h, textCol, scale, fnt, "center", "center", clip, false, false)
    elseif opt.icon or opt.chipIcon then
        drawCasinoIcon(opt.icon or "chip", x + S(12), y + h / 2 - S(11), S(22), S(22), textCol)
        dxDrawText(label, x + S(40), y, x + w - S(8), y + h, textCol, scale, fnt, "left", "center", clip, false, false)
    else
        dxDrawText(label, x, y, x + w, y + h, textCol, scale, fnt, "center", "center", clip, false, false)
    end

    local clicked = false
    if not opt.disabled and ctx.frameClick and CasinoUI.pointIn(ctx.frameClick.x, ctx.frameClick.y, x, y, w, h) then
        ctx.frameClick = nil
        clicked = true
        if CasinoSFX then CasinoSFX.play("click") end
    end
    return clicked, hover
end

function CasinoUI.uiZone(ctx, x, y, w, h)
    local clicked = false
    if ctx.frameClick and CasinoUI.pointIn(ctx.frameClick.x, ctx.frameClick.y, x, y, w, h) then
        ctx.frameClick = nil
        clicked = true
        if CasinoSFX then CasinoSFX.play("click") end
    end
    return clicked, CasinoUI.pointIn(ctx.cursorX, ctx.cursorY, x, y, w, h)
end

function CasinoUI.drawTab(ctx, x, y, w, h, label, iconName, active, alpha)
    alpha = alpha or 1
    local hover = CasinoUI.pointIn(ctx.cursorX, ctx.cursorY, x, y, w, h)
    local bg = active and CasinoUI.COL.header or (hover and CasinoUI.COL.cardHov or CasinoUI.COL.card)
    casinoDxDrawRoundedRectangle(x + S(4), y + S(6), w - S(8), h - S(10), S(10), CasinoUI.c(bg, math.floor(235 * alpha)), false, active and CasinoUI.c(CasinoUI.COL.accent, 200) or CasinoUI.c(CasinoUI.COL.glassEdge, 90))
    if active then
        dxDrawRectangle(x + S(8), y + h - S(12), w - S(16), S(3), CasinoUI.c(CasinoUI.COL.accent, math.floor(255 * alpha)))
    end
    drawCasinoIcon(iconName, x + S(14), y + S(14), S(18), S(18), CasinoUI.c(active and CasinoUI.COL.accent or CasinoUI.COL.textDim, math.floor(255 * alpha)))
    dxDrawText(label, x + S(38), y + S(8), x + w - S(8), y + h, CasinoUI.c(active and CasinoUI.COL.text or CasinoUI.COL.textDim, math.floor(255 * alpha)), 1, fontBold, "left", "center", true)
    if ctx.frameClick and CasinoUI.pointIn(ctx.frameClick.x, ctx.frameClick.y, x, y, w, h) and not active then
        ctx.frameClick = nil
        if CasinoSFX then CasinoSFX.play("click") end
        return true
    end
    return false
end

function CasinoUI.drawReelFrame(x, y, w, h, tick)
    CasinoUI.drawFeltTable(x, y, w, h, 1)
    local lineY = y + h * 0.5 - S(2)
    dxDrawRectangle(x + S(12), lineY, w - S(24), S(4), CasinoUI.c(CasinoUI.COL.accent, 220))
    dxDrawRectangle(x + S(12), lineY - S(32), w - S(24), S(28), tocolor(0, 0, 0, 90))
    dxDrawRectangle(x + S(12), lineY + S(8), w - S(24), S(28), tocolor(0, 0, 0, 90))
    tick = tick or getTickCount()
    for i = 0, 5 do
        local t = (tick / 380 + i * 0.4) % (math.pi * 2)
        dxDrawRectangle(x + S(16) + i * ((w - S(32)) / 5), y + S(12), S(8), S(8), CasinoUI.c(CasinoUI.COL.accent, math.floor(90 + math.sin(t) * 80)))
    end
end

function CasinoUI.drawSlotBlurStreak(x, y, w, h, tick, index)
    for i = 1, 5 do
        local off = ((tick * (0.85 + index * 0.06) + i * 36) % h)
        dxDrawRectangle(x + S(10), y + off, w - S(20), S(10), tocolor(255, 255, 255, 22))
    end
end

function CasinoUI.drawInteractPrompt(sx, sy, label, fonts)
    fonts = fonts or {}
    local keyS = S(32)
    local pad = S(14)
    local restText = "Pulsa E · " .. (label or "Casino")
    local tw = keyS + S(10) + dxGetTextWidth(restText, 1, fonts.text or fontSmall) + pad * 2
    local th = S(48)
    local bx, by = sx - tw / 2, sy - th / 2
    casinoDxDrawRoundedRectangle(bx, by, tw, th, S(12), CasinoUI.c(CasinoUI.COL.glass, 230), false, CasinoUI.c(CasinoUI.COL.accent, 160))
    casinoDxDrawRoundedRectangle(bx + pad, by + (th - keyS) / 2, keyS, keyS, S(8), CasinoUI.c(CasinoUI.COL.accent))
    dxDrawText("E", bx + pad, by, bx + pad + keyS, by + th, tocolor(18, 14, 10, 255), 1, fonts.title or fontHeavy, "center", "center")
    dxDrawText(restText, bx + pad + keyS + S(10), by, bx + tw - pad, by + th, CasinoUI.c(CasinoUI.COL.text), 1, fonts.text or fontSmall, "left", "center")
end

function CasinoUI.reloadGpu()
    CasinoUI.destroyTextures()
    CasinoUI.destroyFonts()
    if type(destroyCasinoRoundedCache) == "function" then destroyCasinoRoundedCache() end
    if type(destroyCasinoIcons) == "function" then destroyCasinoIcons() end
    if type(loadCasinoIcons) == "function" then loadCasinoIcons() end
    CasinoUI.loadFonts()
    CasinoUI.loadTextures()
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    CasinoUI.destroyTextures()
    CasinoUI.destroyFonts()
    if type(destroyCasinoRoundedCache) == "function" then destroyCasinoRoundedCache() end
    if type(destroyCasinoIcons) == "function" then destroyCasinoIcons() end
end)
