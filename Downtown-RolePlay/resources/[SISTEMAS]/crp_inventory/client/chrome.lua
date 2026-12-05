--[[
    Marco visual del inventario. Los objetos, iconos y arrastre siguen en main.lua.
    Marco visual del inventario. Las teclas 1 a 5 usan el acceso del hotbar:
    la barra aparece un momento y vuelve a ocultarse.
    Las ranuras de cuerpo leen la ropa y los accesorios puestos.
]]

local INK = { 244, 241, 236 }
local WHITE = { 255, 255, 255 }
local MUTED = { 155, 152, 148 }
local DIM = { 125, 123, 119 }
local ACCENT = { 239, 28, 49 }
local GREEN = { 34, 219, 119 }
local LINE = { 74, 23, 34 }

local CLOTHES = {
    { "hat", "CABEZA", "cabeza" },
    { "head", "ROSTRO", "rostro" },
    { "shirt", "TORSO", "torso" },
    { "pants", "PIERNAS", "piernas" },
    { "shoes", "PIES", "pies" },
}
local ACCESS = {
    { "gem", "joya" },
    { "glasses", "gafas" },
    { "tie", "corbata" },
    { "watch", "reloj" },
    { "ring", "anillo" },
}
local VITALS = {
    { "food", "HAMBRE", { "hambre", "hunger" } },
    { "water", "SED", { "sed", "thirst" } },
    { "bolt", "ENERGIA", { "energia", "stamina" } },
    { "heart", "VIDA", "health" },
    { "shield", "CHALECO", "armor" },
}

local ROOT = "files/chrome/"
local builtScale = -1
local fontTitle, fontBody
local tex = {}
local icons = {}
local logoTex = {}
local logoTick = 0
local hudBackup = nil
local LOGO_REF_W, LOGO_REF_H = 512, 407

local LAYER_APTOS = { x = 9 / LOGO_REF_W, y = 0, w = 494 / LOGO_REF_W, h = 231 / LOGO_REF_H }
local LAYER_TEXTO = { x = 0, y = (LOGO_REF_H - 176) / LOGO_REF_H, w = 1, h = 176 / LOGO_REF_H }
local LAYER_PIZQ = { x = 122 / LOGO_REF_W, y = 15 / LOGO_REF_H, w = 187 / LOGO_REF_W, h = 231 / LOGO_REF_H }
local LAYER_PDER = { x = 244 / LOGO_REF_W, y = 11 / LOGO_REF_H, w = 176 / LOGO_REF_W, h = 222 / LOGO_REF_H }
local TEXTO_SHINE = {
    cycle = 4500, phase = 0, sparkSize = 0.11,
    points = {
        { t = 0.00, x = 0.137, y = 0.784 }, { t = 0.11, x = 0.180, y = 0.932 },
        { t = 0.22, x = 0.281, y = 0.932 }, { t = 0.33, x = 0.375, y = 0.909 },
        { t = 0.44, x = 0.461, y = 0.898 }, { t = 0.56, x = 0.520, y = 0.898 },
        { t = 0.67, x = 0.582, y = 0.898 }, { t = 0.78, x = 0.711, y = 0.932 },
        { t = 0.89, x = 0.801, y = 0.955 }, { t = 1.00, x = 0.859, y = 0.852 },
    },
}
local APTOS_SHINE = {
    cycle = 4800, phase = 0.45, sparkSize = 0.11,
    points = {
        { t = 0.00, x = 0.235, y = 0.416 }, { t = 0.11, x = 0.296, y = 0.338 },
        { t = 0.22, x = 0.368, y = 0.286 }, { t = 0.33, x = 0.457, y = 0.130 },
        { t = 0.44, x = 0.462, y = 0.121 }, { t = 0.56, x = 0.530, y = 0.035 },
        { t = 0.67, x = 0.583, y = 0.087 }, { t = 0.78, x = 0.656, y = 0.251 },
        { t = 0.89, x = 0.725, y = 0.303 }, { t = 1.00, x = 0.794, y = 0.416 },
    },
}

local function resourceOn(name)
    local res = getResourceFromName(name)
    return res and getResourceState(res) == "running"
end

local function hideGameUi()
    if hudBackup then
        return
    end
    hudBackup = true
    setElementData(localPlayer, "crp:blockGameplayHud", true, false)
    setPlayerHudComponentVisible("radar", false)
    showChat(false)
    if resourceOn("crp_hud_pro") then
        exports.crp_hud_pro:setHudProVisible(false)
        exports.crp_hud_pro:setLogoVisible(false)
    end
    if resourceOn("crp_chat") then
        exports.crp_chat:setCustomChatVisible(false)
    end
    if resourceOn("sistema-radarT") then
        exports["sistema-radarT"]:setCustomRadarVisible(false)
    end
end

local function restoreGameUi()
    if not hudBackup then
        return
    end
    hudBackup = nil
    setElementData(localPlayer, "crp:blockGameplayHud", false, false)
    setPlayerHudComponentVisible("radar", false)
    showChat(false)
    if resourceOn("crp_hud_pro") then
        exports.crp_hud_pro:setHudProVisible(true)
        exports.crp_hud_pro:setLogoVisible(true)
    end
    if resourceOn("crp_chat") then
        exports.crp_chat:setCustomChatVisible(true)
    end
    if resourceOn("sistema-radarT") then
        exports["sistema-radarT"]:setCustomRadarVisible(true)
    end
end

local function loadTex(path)
    local image = dxCreateTexture(path, "argb", false, "clamp")
    return (image and isElement(image)) and image or false
end

local function loadAssets()
    local plates = {
        "player", "slot", "slot_hot", "cell", "cell_hot",
        "grid", "vitals", "notify", "chip", "chip_hot", "note", "shade", "dialog", "field",
        "head", "body_inv", "scroll_track", "scroll_thumb",
    }
    for i = 1, #plates do
        local name = plates[i]
        if not isElement(tex[name]) then
            tex[name] = loadTex(ROOT .. name .. ".png")
        end
    end
    local names = {
        "bag", "close", "hat", "head", "shirt", "pants", "shoes", "gem", "glasses", "tie",
        "watch", "ring", "bell", "trash", "give", "cash", "bank", "heart", "shield",
        "food", "water", "bolt", "plus", "chevron_down", "chevron_up", "lock",
        "keys", "car", "house", "calavera",
    }
    for i = 1, #names do
        local name = names[i]
        if not isElement(icons[name]) then
            icons[name] = loadTex(ROOT .. "icons/" .. name .. ".png")
        end
    end
    local logoFiles = {
        aptos = ROOT .. "logo/apartamentos_sup.png",
        izq = ROOT .. "logo/palmera_izq.png",
        der = ROOT .. "logo/palmera_der.png",
        texto = ROOT .. "logo/texto_inf.png",
        spark = ROOT .. "logo/spark.png",
    }
    for name, path in pairs(logoFiles) do
        if not isElement(logoTex[name]) then
            logoTex[name] = loadTex(path)
        end
    end
    if logoTick == 0 then
        logoTick = getTickCount()
    end
    CRP_INV_CELL = tex.cell
    CRP_INV_CELL_HOT = tex.cell_hot
    CRP_INV_LOCK = icons.lock
    CRP_INV_CHROME = isElement(tex.cell) and isElement(tex.grid) and isElement(tex.body_inv)
end

local function ensureFonts(s)
    local size = math.max(9, math.floor(15 * s + 0.5))
    if size == builtScale and isElement(fontTitle) then
        return
    end
    builtScale = size
    if isElement(fontTitle) then destroyElement(fontTitle) end
    if isElement(fontBody) then destroyElement(fontBody) end
    fontTitle = dxCreateFont(ROOT .. "fonts/bold.ttf", size, false, "cleartype") or "default-bold"
    fontBody = dxCreateFont(ROOT .. "fonts/regular.ttf", math.max(8, math.floor(12 * s + 0.5)), false, "cleartype") or "default"
end

local front = true
local skipLogo = false
local skipShade = false
local animState = "closed"
local animStart = 0
local ANIM_IN = 500
local ANIM_STAGGER = 70
local CRP_INV_SLOT_SHIFT = { y = 0, a = 255 }
local CRP_INV_TARGET_SHIFT = { y = 0, a = 255 }
local keyMenuOpen = false

local function fade(c, alpha)
    return tocolor(c[1], c[2], c[3], alpha or 255)
end

local function plate(name, x, y, w, h, alpha)
    local image = tex[name]
    if isElement(image) then
        dxDrawImage(x, y, w, h, image, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), front)
    end
end

local function icon(name, x, y, w, h, color)
    local image = icons[name]
    if isElement(image) then
        dxDrawImage(x, y, w, h, image, 0, 0, 0, color or fade(WHITE), front)
    end
end

local function text(str, x, y, w, h, color, font, ax)
    dxDrawText(tostring(str or ""), x, y - 1, x + w, y + h + 1, color, 1, font or fontBody or "default-bold", ax or "left", "center", true, false, front)
end

local function shinePoint(t, points)
    if t <= 0 then return points[1].x, points[1].y end
    if t >= 1 then return points[#points].x, points[#points].y end
    for i = 1, #points - 1 do
        local a, b = points[i], points[i + 1]
        if t <= b.t then
            local span = b.t - a.t
            local lt = span > 0 and (t - a.t) / span or 0
            return a.x + (b.x - a.x) * lt, a.y + (b.y - a.y) * lt
        end
    end
    return points[#points].x, points[#points].y
end

local function drawSpark(rect, path, elapsed, tint)
    local spark = logoTex.spark
    if not isElement(spark) then return end
    local progress = ((elapsed + path.phase * path.cycle) % path.cycle) / path.cycle
    local head = 0.5 - 0.5 * math.cos(progress * math.pi)
    local rx, ry = shinePoint(head, path.points)
    local size = rect.w * path.sparkSize
    dxDrawImage(rect.x + rect.w * rx - size * 0.5, rect.y + rect.h * ry - size * 0.5, size, size, spark, progress * 120, size * 0.5, size * 0.5, tint, true)
end

local function windAngle(elapsed, phase)
    local t = elapsed * 0.001 * 1.9 + phase
    return math.sin(t) * 5 + math.sin(t * 2.35 + 0.8) * 5 * 0.38
end

local function drawLogo(x, y, bw, bh, alpha)
    if not isElement(logoTex.aptos) or not isElement(logoTex.texto) then return end
    local color = tocolor(255, 255, 255, alpha)
    local elapsed = getTickCount() - logoTick
    local aptos = {
        x = x + bw * LAYER_APTOS.x, y = y + bh * LAYER_APTOS.y,
        w = bw * LAYER_APTOS.w, h = bh * LAYER_APTOS.h,
    }
    local texto = {
        x = x + bw * LAYER_TEXTO.x, y = y + bh * LAYER_TEXTO.y,
        w = bw * LAYER_TEXTO.w, h = bh * LAYER_TEXTO.h,
    }
    local spread = bw * 0.14
    local izqW, izqH = bw * LAYER_PIZQ.w, bh * LAYER_PIZQ.h
    local derW, derH = bw * LAYER_PDER.w, bh * LAYER_PDER.h
    local izq = {
        x = x + bw * LAYER_PIZQ.x - spread, y = y + bh * LAYER_PIZQ.y,
        w = izqW, h = izqH, px = izqW * 0.13, py = izqH * 0.99,
    }
    local der = {
        x = x + bw * LAYER_PDER.x + spread, y = y + bh * LAYER_PDER.y,
        w = derW, h = derH, px = derW * 0.61, py = derH * 0.99,
    }
    dxDrawImage(aptos.x, aptos.y, aptos.w, aptos.h, logoTex.aptos, 0, 0, 0, color, true)
    if isElement(logoTex.izq) then
        dxDrawImage(izq.x, izq.y, izq.w, izq.h, logoTex.izq, windAngle(elapsed, 0), izq.px, izq.py, color, true)
    end
    if isElement(logoTex.der) then
        dxDrawImage(der.x, der.y, der.w, der.h, logoTex.der, windAngle(elapsed, 3.45575), der.px, der.py, color, true)
    end
    dxDrawImage(texto.x, texto.y, texto.w, texto.h, logoTex.texto, 0, 0, 0, color, true)
    dxSetBlendMode("modulate_add")
    drawSpark(aptos, APTOS_SHINE, elapsed, tocolor(255, 225, 225, alpha))
    drawSpark(texto, TEXTO_SHINE, elapsed, tocolor(255, 200, 200, alpha))
    dxSetBlendMode("blend")
end

local function money(n)
    local value = math.floor(tonumber(n) or 0)
    local negative = value < 0
    local digits = tostring(math.abs(value))
    local out = digits:reverse():gsub("(%d%d%d)", "%1."):reverse()
    if out:sub(1, 1) == "." then out = out:sub(2) end
    if negative then out = "-" .. out end
    return "$" .. out
end

local function cleanName(name)
    return (name or ""):gsub("#%x%x%x%x%x%x", ""):gsub("_", " ")
end

local function dataNumber(...)
    for i = 1, select("#", ...) do
        local key = select(i, ...)
        local value = tonumber(getElementData(localPlayer, key))
        if value then return value end
    end
    return nil
end

local function vitalValue(entry)
    if entry[3] == "health" then
        return math.max(0, math.min(100, getElementHealth(localPlayer) or 0))
    end
    if entry[3] == "armor" then
        return math.max(0, math.min(100, getPedArmor(localPlayer) or 0))
    end
    local keys = entry[3]
    return dataNumber(keys[1], keys[2])
end

local function countText(count, maxCount)
    return tostring(tonumber(count) or 0) .. " / " .. tostring(tonumber(maxCount) or 0)
end

local function pointerOver(rect)
    if not rect or not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    if not cx then return false end
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    return cx >= rect.x and cx <= rect.x + rect.w and cy >= rect.y and cy <= rect.y + rect.h
end

local function metrics()
    local sw, sh = guiGetScreenSize()
    local s = math.min(sw / 1920, sh / 1080)
    if s < 0.01 then s = 0.01 end
    local ox = (sw - 1920 * s) / 2
    local oy = (sh - 1080 * s) / 2
    local function X(n) return math.floor(ox + n * s + 0.5) end
    local function Y(n) return math.floor(oy + n * s + 0.5) end
    local function W(n) return math.max(1, math.floor(n * s + 0.5)) end
    return sw, sh, s, X, Y, W
end

local function fitTarget(content)
    if not content or (content.width or 0) <= 0 or (content.height or 0) <= 0 then
        return
    end
    local rt = content.render_target
    local need = not isElement(rt)
    if not need then
        local rw, rh = dxGetMaterialSize(rt)
        need = rw ~= content.width or rh ~= content.height
    end
    if need then
        if isElement(rt) then destroyElement(rt) end
        content.render_target = dxCreateRenderTarget(content.width, content.height, true)
    end
    content.render_target_need_update = true
end

local sceneCache, sceneKey
local function scene()
    local sw, sh, s, X, Y, W = metrics()
    local dual = inventory_ui and inventory_ui.target_background and inventory_ui.target_background.visible
    local key = sw .. "x" .. sh .. (dual and ":d" or ":s")
    if sceneCache and sceneKey == key then
        return sceneCache
    end
    ensureFonts(s)
    local cell, gap, pad = W(84), W(10), W(18)
    local gridW = cell * 5 + gap * 4
    local panelW = pad * 2 + gridW
    local layout = {
        sw = sw, sh = sh, s = s, X = X, Y = Y, W = W,
        cell = cell, gap = gap, pad = pad, gridW = gridW, panelW = panelW, dual = dual,
    }
    if dual then
        local headH, headGap = W(40), W(8)
        local rows = 5
        local cellsH = cell * rows + gap * (rows - 1)
        local bodyH = pad * 2 + cellsH
        local logoW = W(120)
        local logoH = math.max(1, math.floor(logoW * LOGO_REF_H / LOGO_REF_W + 0.5))
        local logoGap, panelGap = W(16), W(18)
        local blockW = panelW * 2 + panelGap
        local blockH = logoH + logoGap + headH + headGap + bodyH
        local uiX = math.floor((sw - blockW) / 2)
        local uiY = math.floor((sh - blockH) / 2)
        local panelsTop = uiY + logoH + logoGap
        layout.ui = { x = uiX, y = uiY, w = blockW, h = blockH }
        layout.logo = { x = math.floor((sw - logoW) / 2), y = uiY, w = logoW, h = logoH }
        layout.esc = { x = sw - W(48) - W(132), y = Y(28), w = W(132), h = W(36) }
        layout.playerBg = { x = 0, y = panelsTop - uiY, w = panelW, h = headH + headGap + bodyH }
        layout.playerContent = { x = pad, y = headH + headGap + pad, w = gridW, h = cellsH }
        layout.targetBg = { x = panelW + panelGap, y = panelsTop - uiY, w = panelW, h = headH + headGap + bodyH }
        layout.targetContent = { x = pad, y = headH + headGap + pad, w = gridW, h = cellsH }
        layout.left = { x = uiX, y = panelsTop, w = panelW, head = headH, bodyY = panelsTop + headH + headGap, bodyH = bodyH }
        layout.right = { x = uiX + panelW + panelGap, y = panelsTop, w = panelW, head = headH, bodyY = panelsTop + headH + headGap, bodyH = bodyH }
        sceneCache, sceneKey = layout, key
        return layout
    end

    local logoW = 120
    local logoH = logoW * (LOGO_REF_H / LOGO_REF_W)
    local chipH = 40
    local slot, slotGap = 72, 10
    local leftW = slot * 2 + slotGap
    local midW = 18 * 2 + 84 * 5 + 10 * 4
    local rightW = 420
    local colGap = 24
    local blockW = leftW + colGap + midW + colGap + rightW
    local leftX = (1920 - blockW) / 2
    local midX = leftX + leftW + colGap
    local rightX = midX + midW + colGap
    local playerH, gridHeader, vitalsH = 52, 36, 150
    local rows = 4
    local cellsH = cell * rows + gap * (rows - 1)
    local footer = W(54)
    local gridPlateH = W(gridHeader) + cellsH + footer
    local hot, hotGap = 72, 10
    local relPlayer, relGrid, relVitals, relHot = 110, 174, 642, 810
    local blockH = relHot + hot + 22
    local top = (1080 - blockH) / 2
    local playerY = top + relPlayer
    local gridY = top + relGrid
    local vitalsY = top + relVitals
    local hotY = top + relHot
    local clothBlock = slot * 5 + slotGap * 4
    local uiX, uiY = X(leftX), Y(top)
    local plateX, plateY = X(midX), Y(gridY)
    layout.ui = {
        x = uiX, y = uiY,
        w = math.max(1, X(leftX + blockW) - uiX),
        h = math.max(1, Y(top + blockH) - uiY),
    }
    layout.playerBg = { x = plateX - uiX, y = plateY - uiY, w = panelW, h = gridPlateH }
    layout.playerContent = { x = pad, y = W(gridHeader), w = gridW, h = cellsH }
    layout.targetBg = { x = 0, y = 0, w = 0, h = 0 }
    layout.targetContent = { x = 0, y = 0, w = 0, h = 0 }
    layout.logo = { x = X((1920 - logoW) / 2), y = Y(top), w = W(logoW), h = W(logoH) }
    layout.esc = { x = X(rightX + rightW - 148), y = Y(top + (logoH - chipH) / 2), w = W(148), h = W(chipH) }
    layout.invChip = { x = X(leftX), y = layout.esc.y, w = W(176), h = W(chipH) }
    layout.playerCard = { x = X(midX), y = Y(playerY), w = panelW, h = W(playerH), midX = midX, playerY = playerY, playerH = playerH, midW = midW }
    layout.gridPlate = { x = plateX, y = plateY, w = panelW, h = gridPlateH, midX = midX, gridY = gridY, midW = midW }
    layout.vitals = { x = X(midX), y = Y(vitalsY), w = panelW, h = W(vitalsH), midX = midX, vitalsY = vitalsY, vitalsH = vitalsH, midW = midW }
    layout.notify = { x = X(rightX), y = Y(playerY), w = W(rightW), h = Y(vitalsY + vitalsH) - Y(playerY), rightX = rightX, rightW = rightW, playerY = playerY }
    layout.clothes = { leftX = leftX, clothY = gridY + ((gridPlateH / math.max(s, 0.01)) - clothBlock) / 2, slot = slot, slotGap = slotGap }
    layout.hot = { x = X(midX + (midW - (hot * 5 + hotGap * 4)) / 2), y = Y(hotY), size = W(hot), gap = W(hotGap) }
    sceneCache, sceneKey = layout, key
    return layout
end

local function drawShade(g, alpha)
    if skipShade then
        return
    end
    if isElement(tex.shade) then
        dxDrawImage(0, 0, g.sw, g.sh, tex.shade, 0, 0, 0, tocolor(255, 255, 255, alpha), front)
    else
        dxDrawRectangle(0, 0, g.sw, g.sh, tocolor(0, 0, 0, math.floor(110 * (alpha / 255))), front)
    end
end

local function drawEsc(g, alpha)
    local hot = pointerOver(g.esc)
    plate(hot and "chip_hot" or "chip", g.esc.x, g.esc.y, g.esc.w, g.esc.h, alpha)
    text("ESC  SALIR", g.esc.x, g.esc.y, g.esc.w, g.esc.h, fade(hot and INK or MUTED, alpha), fontTitle, "center")
    CRP_INV_ESC = g.esc
end

local function drawSolo(g, alpha)
    local X, Y, W = g.X, g.Y, g.W
    drawShade(g, alpha)
    plate("chip", g.invChip.x, g.invChip.y, g.invChip.w, g.invChip.h, alpha)
    icon("bag", g.invChip.x + W(12), g.invChip.y + W(11), W(18), W(18), fade(ACCENT, alpha))
    text("INVENTARIO", g.invChip.x + W(36), g.invChip.y, g.invChip.w - W(44), g.invChip.h, fade(INK, alpha), fontTitle, "left")
    drawEsc(g, alpha)
    if not skipLogo then
        drawLogo(g.logo.x, g.logo.y, g.logo.w, g.logo.h, alpha)
    end

    local card = g.playerCard
    plate("player", card.x, card.y, card.w, card.h, alpha)
    local nombre = cleanName(getPlayerName(localPlayer))
    local pid = dataNumber("playerid", "characterID")
    local idText = pid and ("  #" .. tostring(math.floor(pid))) or ""
    text(nombre .. idText, X(card.midX + 14), Y(card.playerY), W(120), W(card.playerH), fade(INK, alpha), fontTitle, "left")
    icon("cash", X(card.midX + 140), Y(card.playerY + 18), W(16), W(16), fade(GREEN, alpha))
    text(money(getPlayerMoney(localPlayer)), X(card.midX + 158), Y(card.playerY), W(100), W(card.playerH), fade(GREEN, alpha), fontBody, "left")
    local banco = dataNumber("banco", "bankmoney")
    icon("bank", X(card.midX + 264), Y(card.playerY + 18), W(16), W(16), fade(WHITE, alpha))
    text(banco and money(banco) or "—", X(card.midX + 282), Y(card.playerY), W(88), W(card.playerH), fade(INK, alpha), fontBody, "left")

    local grid = g.gridPlate
    plate("grid", grid.x, grid.y, grid.w, grid.h, alpha)
    text("EQUIPO", X(grid.midX + 18), Y(grid.gridY + 6), W(180), W(28), fade(INK, alpha), fontTitle, "left")
    text(countText(CRP_INV_PLAYER_COUNT, CRP_INV_PLAYER_MAX), X(grid.midX + grid.midW - 180), Y(grid.gridY + 6), W(162), W(28), fade(MUTED, alpha), fontBody, "right")

    local extraW, extraH = W(176), W(34)
    plate("chip", grid.x + (grid.w - extraW) / 2, grid.y + grid.h - extraH - W(8), extraW, extraH, alpha)
    icon("plus", grid.x + (grid.w - extraW) / 2 + W(16), grid.y + grid.h - extraH - W(8) + W(9), W(16), W(16), fade(ACCENT, alpha))
    text("SLOTS EXTRA", grid.x + (grid.w - extraW) / 2 + W(34), grid.y + grid.h - extraH - W(8), extraW - W(42), extraH, fade(MUTED, alpha), fontTitle, "center")

    local vit = g.vitals
    plate("vitals", vit.x, vit.y, vit.w, vit.h, alpha)
    text("SIGNOS VITALES", X(vit.midX + 16), Y(vit.vitalsY + 8), W(220), W(22), fade(INK, alpha), fontTitle, "left")
    text("ESTADO DEL PERSONAJE", X(vit.midX + 220), Y(vit.vitalsY + 8), W(vit.midW - 236), W(22), fade(DIM, alpha), fontBody, "right")
    local rowPitch, rowStart = 21, vit.vitalsY + 34
    for i = 1, #VITALS do
        local entry = VITALS[i]
        local value = vitalValue(entry)
        local y = Y(rowStart + (i - 1) * rowPitch)
        local iconSize = W(16)
        icon(entry[1], X(vit.midX + 16), y, iconSize, iconSize, fade(WHITE, alpha))
        text(entry[2], X(vit.midX + 38), y - 1, W(78), iconSize + 2, fade(MUTED, alpha), fontBody, "left")
        local barX = X(vit.midX + 122)
        local barW = W(vit.midW - 222)
        local barH = W(8)
        local barY = y + (iconSize - barH) / 2
        dxDrawRectangle(barX, barY, barW, barH, fade(LINE, alpha), front)
        local tone = nil
        if value then
            local fill = math.max(0, math.min(1, value / 100))
            if entry[3] == "armor" then
                tone = value > 0 and GREEN or nil
            elseif value < 30 then
                tone = ACCENT
            else
                tone = GREEN
            end
            if tone and fill > 0 then
                dxDrawRectangle(barX, barY, math.max(barH, barW * fill), barH, fade(tone, alpha), front)
            end
            text(tostring(math.floor(value)) .. " / 100", X(vit.midX + vit.midW - 92), y - 1, W(76), iconSize + 2, fade(tone or DIM, alpha), fontBody, "right")
        else
            text("—", X(vit.midX + vit.midW - 92), y - 1, W(76), iconSize + 2, fade(DIM, alpha), fontBody, "right")
        end
    end

    local note = g.notify
    plate("notify", note.x, note.y, note.w, note.h, alpha)
    icon("bell", X(note.rightX + 16), Y(note.playerY + 18), W(16), W(16), fade(ACCENT, alpha))
    text("NOTIFICACIONES", X(note.rightX + 38), Y(note.playerY + 10), W(note.rightW - 56), W(32), fade(INK, alpha), fontTitle, "left")

    for i = 1, 5 do
        local x = g.hot.x + (i - 1) * (g.hot.size + g.hot.gap)
        plate("slot", x, g.hot.y, g.hot.size, g.hot.size, alpha)
        text(tostring(i), x, g.hot.y + g.hot.size + W(4), g.hot.size, W(18), fade(DIM, alpha), fontBody, "center")
    end
end

local function formatCash(amount)
    local n = math.floor(tonumber(amount) or 0)
    local sign = ""
    if n < 0 then
        sign = "-"
        n = -n
    end
    local digits = tostring(n):reverse():gsub("(%d%d%d)", "%1."):reverse()
    if digits:sub(1, 1) == "." then
        digits = digits:sub(2)
    end
    return sign .. "$" .. digits
end

local function cacheoKeyLayout(side, W, withMoney)
    local countW = W(72)
    local margin = W(12)
    local gap = W(8)
    local countX = side.x + side.w - margin - countW
    local moneyW = withMoney and W(110) or 0
    local anchorX = countX - (moneyW > 0 and (gap + moneyW) or 0)
    local keyW = W(132)
    local keyH = W(36)
    local keyX = anchorX - gap - keyW
    local keyY = side.y + (side.head - keyH) / 2
    local bagSize = W(16)
    local bagX = keyX - gap - bagSize
    local bagY = side.y + (side.head - bagSize) / 2
    return {
        bag = { x = bagX, y = bagY, w = bagSize, h = bagSize },
        key = { x = keyX, y = keyY, w = keyW, h = keyH },
        money = { x = anchorX, y = side.y, w = math.max(moneyW, 1), h = side.head },
        count = { x = countX, y = side.y, w = countW, h = side.head },
        titleW = math.max(W(40), bagX - side.x - W(12)),
        showMoney = withMoney == true,
    }
end

local function drawDual(g, alpha)
    local W = g.W
    drawShade(g, alpha)
    if not skipLogo then
        drawLogo(g.logo.x, g.logo.y, g.logo.w, g.logo.h, alpha)
    end
    drawEsc(g, alpha)
    local function drawHeader(side, title, count, withMoney)
    plate("head", side.x, side.y, side.w, side.head, alpha)
    local box = cacheoKeyLayout(side, W, withMoney)
    text(title, side.x + W(16), side.y, box.titleW, side.head, fade(INK, alpha), fontTitle, "left")
    icon("bag", box.bag.x, box.bag.y, box.bag.w, box.bag.h, fade(WHITE, alpha))
    if box.showMoney and CRP_INV_CACHEO_MONEY ~= nil then
        text(formatCash(CRP_INV_CACHEO_MONEY), box.money.x, box.money.y, box.money.w, box.money.h, fade(GREEN, alpha), fontBody, "center")
    end
    text(count, box.count.x, box.count.y, box.count.w, box.count.h, fade(INK, alpha), fontBody, "right")
    plate("body_inv", side.x, side.bodyY, side.w, side.bodyH, alpha)
end
    drawHeader(g.left, "INVENTARIO", countText(CRP_INV_PLAYER_COUNT, CRP_INV_PLAYER_MAX), false)
    dxDrawRectangle(g.left.x + g.left.w - W(2), g.left.bodyY + W(8), W(2), g.left.bodyH - W(16), fade(ACCENT, alpha), front)
    local extraW, extraH = W(132), W(26)
    local extraX = g.left.x + (g.left.w - extraW) / 2
    local extraY = g.left.bodyY + g.left.bodyH - extraH / 2
    plate("chip", extraX, extraY, extraW, extraH, alpha)
    text("SLOTS EXTRA", extraX, extraY, extraW, extraH, fade(INK, alpha), fontTitle, "center")
    drawHeader(g.right, CRP_INV_STORAGE_TITLE or "CONTENEDOR", countText(CRP_INV_TARGET_COUNT, CRP_INV_TARGET_MAX), CRP_INV_CACHEO_MONEY ~= nil)
end

local chromeRT, chromeRTKey

local function pieceMotion(index, fromTop, now, distance)
    if animState == "open" or animState == "closed" then
        return 0, 255
    end
    local elapsed = now - animStart - (index - 1) * ANIM_STAGGER
    local travel = fromTop and -distance or distance
    if animState == "opening" then
        if elapsed <= 0 then
            return travel, 0
        end
        local progress = math.min(1, elapsed / ANIM_IN)
        local _, yOff, alpha = interpolateBetween(0, travel, 0, 0, 0, 255, progress, "OutBack")
        return yOff, alpha
    end
    if elapsed <= 0 then
        return 0, 255
    end
    local progress = math.min(1, elapsed / (ANIM_IN * 0.6))
    local _, yOff, alpha = interpolateBetween(0, 0, 255, 0, travel, 0, progress, "InBack")
    return yOff, alpha
end

local function animTotal(count, closing)
    local duration = closing and (ANIM_IN * 0.6) or ANIM_IN
    return duration + math.max(0, count - 1) * ANIM_STAGGER + 80
end

function CRPInvAnimBusy()
    return animState == "opening" or animState == "closing"
end

local function finishAnim(count, now)
    if animState == "opening" and now - animStart >= animTotal(count, false) then
        animState = "open"
    elseif animState == "closing" and now - animStart >= animTotal(count, true) then
        animState = "closed"
        restoreGameUi()
        if not getElementData(localPlayer, "crp_inventory:visible") and not (CRPInvEvidenceOpen and CRPInvEvidenceOpen()) and isCursorShowing() then
            showCursor(false)
        end
    end
end

local function beginAnim(opening)
    animState = opening and "opening" or "closing"
    animStart = getTickCount()
end

local function shadeAlpha(now)
    local elapsed = now - animStart
    if animState == "opening" then
        return math.floor(255 * math.min(1, elapsed / 280))
    end
    if animState == "closing" then
        return math.floor(255 * (1 - math.min(1, elapsed / 180)))
    end
    return 255
end

local function chromePieces(g)
    if g.dual then
        local extra = math.floor(g.W(26) / 2)
        local leftH = (g.left.bodyY + g.left.bodyH + extra) - g.left.y
        local rightH = (g.right.bodyY + g.right.bodyH) - g.right.y
        return {
            { index = 1, top = true, logo = true, x = g.logo.x, y = g.logo.y, w = g.logo.w, h = g.logo.h },
            { index = 2, top = true, x = g.esc.x, y = g.esc.y, w = g.esc.w, h = g.esc.h },
            { index = 3, top = true, slots = "player", x = g.left.x, y = g.left.y, w = g.left.w, h = leftH },
            { index = 4, top = false, slots = "target", x = g.right.x, y = g.right.y, w = g.right.w, h = rightH },
        }
    end
    local size = g.W(g.clothes.slot)
    local gap = g.W(g.clothes.slotGap)
    return {
        { index = 1, top = true, logo = true, x = g.logo.x, y = g.logo.y, w = g.logo.w, h = g.logo.h },
        { index = 2, top = true, x = g.invChip.x, y = g.invChip.y, w = g.invChip.w, h = g.invChip.h },
        { index = 3, top = true, x = g.esc.x, y = g.esc.y, w = g.esc.w, h = g.esc.h },
        { index = 4, top = true, x = g.playerCard.x, y = g.playerCard.y, w = g.playerCard.w, h = g.playerCard.h },
        { index = 5, top = false, x = g.X(g.clothes.leftX), y = g.Y(g.clothes.clothY), w = size * 2 + gap, h = size * 5 + gap * 4 },
        { index = 6, top = false, x = g.notify.x, y = g.notify.y, w = g.notify.w, h = g.notify.h },
        { index = 7, top = false, slots = "player", x = g.gridPlate.x, y = g.gridPlate.y, w = g.gridPlate.w, h = g.gridPlate.h },
        { index = 8, top = false, x = g.vitals.x, y = g.vitals.y, w = g.vitals.w, h = g.vitals.h },
        { index = 9, top = false, x = g.hot.x, y = g.hot.y, w = g.hot.size * 5 + g.hot.gap * 4, h = g.hot.size + g.W(24) },
    }
end

local function chromeSignature(g)
    local hp = math.floor((getElementHealth(localPlayer) or 0) / 5)
    local armor = math.floor((getPedArmor(localPlayer) or 0) / 5)
    local function q(key)
        local value = tonumber(getElementData(localPlayer, key))
        return value and math.floor(value) or 0
    end
    return table.concat({
        g.sw, g.sh, g.dual and 1 or 0, hp, armor,
        getPlayerMoney(localPlayer) or 0,
        q("banco"), q("bankmoney"),
        q("hambre"), q("hunger"), q("sed"), q("thirst"), q("energia"), q("stamina"),
        CRP_INV_PLAYER_COUNT or 0, CRP_INV_PLAYER_MAX or 0,
        CRP_INV_TARGET_COUNT or 0, CRP_INV_TARGET_MAX or 0,
	CRP_INV_STORAGE_TITLE or "",
        CRP_INV_SHOW_CACHEO_KEYS and 1 or 0,
        CRP_INV_CACHEO_MONEY ~= nil and tostring(CRP_INV_CACHEO_MONEY) or "",
        getPlayerName(localPlayer) or "",
    }, "|")
end

local function paintChrome(g)
    if g.dual then
        drawDual(g, 255)
    else
        drawSolo(g, 255)
    end
end

function CRPInvDrawChrome(progress)
    if not CRP_INV_CHROME or not inventory_ui then
        return false
    end
    local g = scene()
    local sig = chromeSignature(g)
    if not isElement(chromeRT) or chromeRTKey ~= sig then
        if isElement(chromeRT) then
            destroyElement(chromeRT)
        end
        chromeRT = dxCreateRenderTarget(g.sw, g.sh, true)
        if isElement(chromeRT) then
            front = false
            skipLogo = true
            skipShade = true
            dxSetRenderTarget(chromeRT, true)
            dxSetBlendMode("modulate_add")
            paintChrome(g)
            dxSetBlendMode("blend")
            dxSetRenderTarget()
            front = true
            skipLogo = false
            skipShade = false
            chromeRTKey = sig
        end
    end
    local pieces = chromePieces(g)
    local now = getTickCount()
    if animState == "closed" and getElementData(localPlayer, "crp_inventory:visible") then
        beginAnim(true)
    end
    finishAnim(#pieces, now)
    if animState == "closed" then
        CRP_INV_SLOT_SHIFT = { y = 0, a = 0 }
        CRP_INV_TARGET_SHIFT = { y = 0, a = 0 }
        return true
    end
    local distance = math.max(160, math.floor(360 * g.s))
    CRP_INV_SLOT_SHIFT = { y = 0, a = 255 }
    CRP_INV_TARGET_SHIFT = { y = 0, a = 255 }
    drawShade(g, shadeAlpha(now))
    local function applyShift(piece, yOff, pieceAlpha)
        if piece.slots == "player" then
            CRP_INV_SLOT_SHIFT = { y = yOff, a = pieceAlpha }
        elseif piece.slots == "target" then
            CRP_INV_TARGET_SHIFT = { y = yOff, a = pieceAlpha }
        end
    end
    if isElement(chromeRT) and animState == "open" then
        dxSetBlendMode("add")
        dxDrawImage(0, 0, g.sw, g.sh, chromeRT, 0, 0, 0, tocolor(255, 255, 255, 255), true)
        dxSetBlendMode("blend")
        drawLogo(g.logo.x, g.logo.y, g.logo.w, g.logo.h, 255)
        return true
    end
    local logoPiece
    if isElement(chromeRT) then
        dxSetBlendMode("add")
        for i = 1, #pieces do
            local piece = pieces[i]
            local yOff, pieceAlpha = pieceMotion(piece.index, piece.top, now, distance)
            pieceAlpha = math.floor(math.max(0, math.min(255, pieceAlpha)))
            applyShift(piece, yOff, pieceAlpha)
            if piece.logo then
                logoPiece = { x = piece.x, y = piece.y + yOff, w = piece.w, h = piece.h, a = pieceAlpha }
            elseif pieceAlpha > 2 and piece.w > 0 and piece.h > 0 then
                dxDrawImageSection(piece.x, piece.y + yOff, piece.w, piece.h, piece.x, piece.y, piece.w, piece.h, chromeRT, 0, 0, 0, tocolor(255, 255, 255, pieceAlpha), true)
            end
        end
        dxSetBlendMode("blend")
        if logoPiece and logoPiece.a > 2 then
            drawLogo(logoPiece.x, logoPiece.y, logoPiece.w, logoPiece.h, logoPiece.a)
        end
    else
        paintChrome(g)
        drawLogo(g.logo.x, g.logo.y, g.logo.w, g.logo.h, 255)
    end
    return true
end

function CRPInvRedrawSlots()
    if not inventory_ui then
        return
    end
    local function blit(content, bg)
        if not content or not isElement(content.render_target) then
            return
        end
        if bg and bg.visible == false then
            return
        end
        if (content.width or 0) <= 0 or (content.height or 0) <= 0 then
            return
        end
        local x = (inventory_ui.x or 0) + ((bg and bg.x) or 0) + (content.x or 0)
        local y = (inventory_ui.y or 0) + ((bg and bg.y) or 0) + (content.y or 0)
        local shift = content == inventory_ui.target_content and CRP_INV_TARGET_SHIFT or CRP_INV_SLOT_SHIFT
        local pieceAlpha = math.floor(shift.a or 255)
        if pieceAlpha < 3 then
            return
        end
        dxSetBlendMode("add")
        dxDrawImage(x, y + (shift.y or 0), content.width, content.height, content.render_target, 0, 0, 0, tocolor(255, 255, 255, pieceAlpha), true)
        dxSetBlendMode("blend")
    end
    blit(inventory_ui.player_content, inventory_ui.player_background)
    if inventory_ui.target_background and inventory_ui.target_background.visible then
        blit(inventory_ui.target_content, inventory_ui.target_background)
    end
end

local function scrollOffset(content)
    local target = content.scroll_y or 0
    local from = content.scroll_to
    if from == nil or from == target then
        return target
    end
    local t = math.min(1, (getTickCount() - (content.scroll_tick or 0)) / 200)
    return interpolateBetween(from, 0, 0, target, 0, 0, t, "Linear")
end

function CRPInvDrawScroll()
    if not CRP_INV_CHROME or not inventory_ui then
        return
    end
    local g = scene()
    local function drawOne(content, bg, shift)
        if not content or not bg or bg.visible == false then
            return
        end
        local overflow = content.overflow_y or 0
        if overflow <= 1 or (content.width or 0) <= 0 or (content.height or 0) <= 0 then
            return
        end
        local pieceAlpha = math.floor((shift and shift.a) or 255)
        if pieceAlpha < 3 then
            return
        end
        local x = (inventory_ui.x or 0) + (bg.x or 0) + (content.x or 0)
        local y = (inventory_ui.y or 0) + (bg.y or 0) + (content.y or 0) + ((shift and shift.y) or 0)
        local w, h = content.width, content.height
        local gap = (bg.width or 0) - (content.x or 0) - w
        if gap < 8 then
            gap = g.W(14)
        end
        local barW = math.max(3, math.min(gap - 4, g.W(5)))
        local trackX = math.floor(x + w + (gap - barW) / 2)
        local inset = g.W(2)
        local trackY = math.floor(y + inset)
        local trackH = math.floor(h - inset * 2)
        if trackH < g.W(24) then
            return
        end
        local scrollY = scrollOffset(content)
        local moreAbove = scrollY < -2
        local moreBelow = scrollY > -(overflow - 2)
        local chev = g.W(12)
        dxSetBlendMode("blend")
        if isElement(tex.scroll_track) then
            dxDrawImage(trackX, trackY, barW, trackH, tex.scroll_track, 0, 0, 0, tocolor(255, 255, 255, math.floor(pieceAlpha * 0.85)), true)
        else
            dxDrawRectangle(trackX, trackY, barW, trackH, tocolor(LINE[1], LINE[2], LINE[3], math.floor(pieceAlpha * 0.85)), true)
        end
        local contentH = h + overflow
        local thumbH = math.max(g.W(22), math.floor(trackH * (h / contentH)))
        thumbH = math.min(thumbH, trackH)
        local ratio = math.min(1, math.max(0, (-scrollY) / overflow))
        local thumbY = trackY + (trackH - thumbH) * ratio
        if isElement(tex.scroll_thumb) then
            dxDrawImage(trackX, thumbY, barW, thumbH, tex.scroll_thumb, 0, 0, 0, tocolor(255, 255, 255, pieceAlpha), true)
        else
            dxDrawRectangle(trackX, thumbY, barW, thumbH, tocolor(ACCENT[1], ACCENT[2], ACCENT[3], pieceAlpha), true)
        end
        local tint = tocolor(ACCENT[1], ACCENT[2], ACCENT[3], pieceAlpha)
        if moreAbove and isElement(icons.chevron_up) then
            dxDrawImage(math.floor(trackX + (barW - chev) / 2), math.floor(trackY), chev, chev, icons.chevron_up, 0, 0, 0, tint, true)
        end
        if moreBelow and isElement(icons.chevron_down) then
            dxDrawImage(math.floor(x + (w - chev) / 2), math.floor(y + h), chev, chev, icons.chevron_down, 0, 0, 0, tint, true)
        end
    end
    drawOne(inventory_ui.player_content, inventory_ui.player_background, CRP_INV_SLOT_SHIFT)
    if inventory_ui.target_background and inventory_ui.target_background.visible then
        drawOne(inventory_ui.target_content, inventory_ui.target_background, CRP_INV_TARGET_SHIFT)
    end
end

local function keyButton(name, x, y, w, h, active, alpha)
    local hot = pointerOver({ x = x, y = y, w = w, h = h })
    plate((hot or active) and "slot_hot" or "slot", x, y, w, h, alpha)
    local size = math.floor(math.min(w, h) * 0.52)
    icon(name, x + (w - size) / 2, y + (h - size) / 2, size, size, fade(WHITE, alpha))
    return { x = x, y = y, w = w, h = h }
end

local function paintKeychain(x, y, w, h, alpha, menuOpen, isOpen)
    local chip = { x = x, y = y, w = w, h = h }
    local hot = pointerOver(chip)
    plate((hot or menuOpen) and "chip_hot" or "chip", x, y, w, h, alpha)
    local iconSize = math.max(1, math.floor(h * 0.44))
    icon("keys", x + math.floor(w * 0.09), y + (h - iconSize) / 2, iconSize, iconSize, fade(WHITE, alpha))
    text("LLAVERO", x + math.floor(w * 0.24), y, w - math.floor(w * 0.32), h, fade(hot and INK or WHITE, alpha), fontTitle, "left")
    if not menuOpen then
        return chip, nil, nil
    end
    local size = math.max(h, math.floor(h * 1.12))
    local gap = math.max(4, math.floor(h * 0.22))
    local rowW = size * 2 + gap
    local ox = x + math.floor((w - rowW) / 2)
    local oy = y + h + gap
    local car = keyButton("car", ox, oy, size, size, isOpen and isOpen(1), alpha)
    local house = keyButton("house", ox + size + gap, oy, size, size, isOpen and isOpen(2), alpha)
    return chip, car, house
end

function CRPInvDrawKeychain()
    CRP_INV_KEYS = nil
    CRP_INV_KEY_CAR = nil
    CRP_INV_KEY_HOUSE = nil
    if not CRP_INV_CHROME or not inventory_ui or animState == "closed" then
        return
    end
    local g = scene()
    if g.dual and g.left then
        local shift = CRP_INV_SLOT_SHIFT or { y = 0, a = 255 }
        local pieceAlpha = math.floor(shift.a or 255)
        if pieceAlpha < 3 then
            return
        end
        local box = cacheoKeyLayout(g.left, g.W, false)
        CRP_INV_KEYS, CRP_INV_KEY_CAR, CRP_INV_KEY_HOUSE = paintKeychain(
            box.key.x, box.key.y + (shift.y or 0), box.key.w, box.key.h, pieceAlpha, keyMenuOpen, CRPInvKeysOpen
        )
        return
    end
    if not g.playerCard then
        return
    end
    local yOff, pieceAlpha = 0, 255
    if animState ~= "open" then
        local distance = math.max(160, math.floor(360 * g.s))
        yOff, pieceAlpha = pieceMotion(4, true, getTickCount(), distance)
        pieceAlpha = math.floor(math.max(0, math.min(255, pieceAlpha)))
    end
    if pieceAlpha < 3 then
        return
    end
    local card = g.playerCard
    local bw, bh = g.W(132), g.W(36)
    local bx = card.x + card.w - bw - g.W(10)
    local by = card.y + math.floor((card.h - bh) / 2) + yOff
    local hot = pointerOver({ x = bx, y = by, w = bw, h = bh })
    plate((hot or keyMenuOpen) and "chip_hot" or "chip", bx, by, bw, bh, pieceAlpha)
    local iconSize = g.W(16)
    icon("keys", bx + g.W(12), by + (bh - iconSize) / 2, iconSize, iconSize, fade(WHITE, pieceAlpha))
    text("LLAVERO", bx + g.W(32), by, bw - g.W(40), bh, fade(hot and INK or WHITE, pieceAlpha), fontTitle, "left")
    CRP_INV_KEYS = { x = bx, y = by, w = bw, h = bh }
    if not keyMenuOpen then
        return
    end
    local size = g.W(40)
    local gap = g.W(8)
    local rowW = size * 2 + gap
    local ox = bx + math.floor((bw - rowW) / 2)
    local oy = by + bh + g.W(8)
    CRP_INV_KEY_CAR = keyButton("car", ox, oy, size, size, CRPInvKeysOpen and CRPInvKeysOpen(1), pieceAlpha)
    CRP_INV_KEY_HOUSE = keyButton("house", ox + size + gap, oy, size, size, CRPInvKeysOpen and CRPInvKeysOpen(2), pieceAlpha)
end

local cacheoKeyMenu = false

function CRPInvCloseStorageKeys()
    cacheoKeyMenu = false
end

function CRPInvDrawCacheoKeys()
    CRP_INV_CACHEO_KEYS = nil
    CRP_INV_CACHEO_KEY_CAR = nil
    CRP_INV_CACHEO_KEY_HOUSE = nil
    if not CRP_INV_SHOW_CACHEO_KEYS or not CRP_INV_CHROME or animState == "closed" then
        cacheoKeyMenu = false
        return
    end
    local g = scene()
    if not g.dual or not g.right then
        cacheoKeyMenu = false
        return
    end
    local shift = CRP_INV_TARGET_SHIFT or { y = 0, a = 255 }
    local pieceAlpha = math.floor(shift.a or 255)
    if pieceAlpha < 3 then
        return
    end
    local box = cacheoKeyLayout(g.right, g.W, CRP_INV_CACHEO_MONEY ~= nil)
    CRP_INV_CACHEO_KEYS, CRP_INV_CACHEO_KEY_CAR, CRP_INV_CACHEO_KEY_HOUSE = paintKeychain(
        box.key.x, box.key.y + (shift.y or 0), box.key.w, box.key.h, pieceAlpha, cacheoKeyMenu, CRPInvCacheoKeysOpen
    )
end

function CRPInvCacheoKeyClick()
    if not CRP_INV_CACHEO_KEYS or not pointerOver(CRP_INV_CACHEO_KEYS) and not (cacheoKeyMenu and CRP_INV_CACHEO_KEY_CAR and pointerOver(CRP_INV_CACHEO_KEY_CAR)) and not (cacheoKeyMenu and CRP_INV_CACHEO_KEY_HOUSE and pointerOver(CRP_INV_CACHEO_KEY_HOUSE)) then
        return false
    end
    if pointerOver(CRP_INV_CACHEO_KEYS) then
        cacheoKeyMenu = not cacheoKeyMenu
        if not cacheoKeyMenu and CRPInvClearCacheoKeyView then
            CRPInvClearCacheoKeyView()
        end
        return true
    end
    if cacheoKeyMenu and CRP_INV_CACHEO_KEY_CAR and pointerOver(CRP_INV_CACHEO_KEY_CAR) then
        if CRPInvSetCacheoKeyView then
            CRPInvSetCacheoKeyView(1)
        end
        return true
    end
    if cacheoKeyMenu and CRP_INV_CACHEO_KEY_HOUSE and pointerOver(CRP_INV_CACHEO_KEY_HOUSE) then
        if CRPInvSetCacheoKeyView then
            CRPInvSetCacheoKeyView(2)
        end
        return true
    end
    return false
end

local function meshWorn(slotName, skipHair)
    local raw = getElementData(localPlayer, "crp_mesh_appearance")
    local data = type(raw) == "string" and fromJSON(raw) or nil
    if type(data) ~= "table" then
        return false
    end
    local slot = data[slotName]
    if type(slot) ~= "table" then
        return false
    end
    local model = tostring(slot.model or slot[1] or "0")
    local tex = tonumber(slot.tex or slot[2]) or 0
    if model == "0" or model == "" or tex <= 0 then
        return false
    end
    if model == "body.cueca" then
        return false
    end
    if skipHair and (model:sub(1, 6) == "Cabelo" or model:sub(1, 5) == "hair.") then
        return false
    end
    return true
end

local function accKey(slotName)
    local value = getElementData(localPlayer, "accesorio:slot:" .. slotName)
    if value == nil or value == false then
        return nil
    end
    local text = tostring(value)
    if text == "" or text == "quitar" or text == "false" then
        return nil
    end
    return text
end

local function isBufandaKey(key)
    key = tostring(key or ""):lower()
    return key:find("bufanda", 1, true) ~= nil or key:find("panuelo", 1, true) ~= nil
end

local function wearSlotActive(id)
    local neck = accKey("neck")
    if id == "cabeza" then
        return meshWorn("head", true) or accKey("head") ~= nil or accKey("casco") ~= nil
    elseif id == "rostro" then
        return meshWorn("extra2") or accKey("face") ~= nil or getElementData(localPlayer, "mascara") == true
    elseif id == "torso" then
        return meshWorn("torso")
    elseif id == "piernas" then
        return meshWorn("legs")
    elseif id == "pies" then
        return meshWorn("feet")
    elseif id == "joya" then
        return (neck ~= nil and not isBufandaKey(neck)) or accKey("ears") ~= nil
    elseif id == "gafas" then
        return meshWorn("extra1") or accKey("misc_versace") ~= nil
    elseif id == "corbata" then
        return meshWorn("extra8") or isBufandaKey(neck) or accKey("panuelo") ~= nil
    elseif id == "reloj" then
        return meshWorn("extra6") or meshWorn("extra3") or accKey("wrist") ~= nil or accKey("wrist_r") ~= nil
    elseif id == "anillo" then
        return meshWorn("extra5") or accKey("ring") ~= nil
    end
    return false
end

local function drawWearCell(id, iconName, label, x, y, size, pieceAlpha)
    local worn = wearSlotActive(id)
    local plateAlpha = worn and pieceAlpha or math.floor(pieceAlpha * 0.5)
    local markAlpha = worn and pieceAlpha or math.floor(pieceAlpha * 0.32)
    local hot = pointerOver({ x = x, y = y, w = size, h = size })
    plate((worn and hot) and "slot_hot" or "slot", x, y, size, size, plateAlpha)
    local iconSize = math.floor(size * 0.36)
    local iconY = label and (y + size * 0.16) or (y + (size - iconSize) / 2)
    icon(iconName, x + (size - iconSize) / 2, iconY, iconSize, iconSize, fade(WHITE, markAlpha))
    if label then
        local labelH = math.floor(size * 0.24)
        text(label, x, y + size - math.floor(size * 0.28), size, labelH, fade(worn and INK or DIM, markAlpha), fontBody, "center")
    end
    return worn
end

function CRPInvWearIcon(name)
    return icons[name]
end

function CRPInvModalImage(name)
    return tex[name]
end

function CRPInvDrawHot()
    CRP_INV_HOT_HITS = nil
    if not CRP_INV_CHROME or not inventory_ui or animState == "closed" then
        return
    end
    local g = scene()
    if not g.hot or g.dual then
        return
    end
    local yOff, pieceAlpha = 0, 255
    if animState ~= "open" then
        local distance = math.max(160, math.floor(360 * g.s))
        yOff, pieceAlpha = pieceMotion(9, false, getTickCount(), distance)
        pieceAlpha = math.floor(math.max(0, math.min(255, pieceAlpha)))
    end
    if pieceAlpha < 3 then
        return
    end
    local hits = {}
    for i = 1, 5 do
        local x = g.hot.x + (i - 1) * (g.hot.size + g.hot.gap)
        local y = g.hot.y + yOff
        local size = g.hot.size
        hits[i] = { x = x, y = y, w = size, h = size }
        if pointerOver(hits[i]) or CRP_INV_HOT_ARMED == true then
            plate("slot_hot", x, y, size, size, pieceAlpha)
        end
        local image = InvHotbarIcon and InvHotbarIcon(i)
        if type(image) == "string" and image ~= "" then
            local iconSize = math.floor(size * 0.62)
            dxDrawImage(x + (size - iconSize) / 2, y + size * 0.12, iconSize, iconSize, image, 0, 0, 0, tocolor(255, 255, 255, pieceAlpha), true)
        end
        local count = InvHotbarCount and InvHotbarCount(i) or 0
        if count > 1 then
            text(tostring(count), x, y + size - g.W(20), size - g.W(6), g.W(16), fade(WHITE, pieceAlpha), fontBody, "right")
        end
    end
    CRP_INV_HOT_HITS = hits
end

function CRPInvDrawHotPeek(slide)
    slide = math.max(0, math.min(1, tonumber(slide) or 0))
    if slide <= 0.001 or not CRP_INV_CHROME then
        return
    end
    local sw, sh, s = metrics()
    ensureFonts(s)
    local size = math.max(1, math.floor(72 * s + 0.5))
    local gap = math.max(1, math.floor(10 * s + 0.5))
    local total = size * 5 + gap * 4
    local x0 = math.floor((sw - total) / 2)
    local margin = math.floor(36 * s + 0.5)
    local restY = sh - size - margin
    local y = math.floor(sh + size * 0.35 + (restY - (sh + size * 0.35)) * slide)
    local alpha = math.floor(255 * math.min(1, slide * 1.35))
    for i = 1, 5 do
        local x = x0 + (i - 1) * (size + gap)
        plate(CRP_INV_HOT_ARMED and "slot_hot" or "slot", x, y, size, size, alpha)
        local image = InvHotbarIcon and InvHotbarIcon(i)
        if type(image) == "string" and image ~= "" then
            local iconSize = math.floor(size * 0.58)
            dxDrawImage(x + (size - iconSize) / 2, y + math.floor(size * 0.1), iconSize, iconSize, image, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        end
        local count = InvHotbarCount and InvHotbarCount(i) or 0
        if count > 1 then
            text(tostring(count), x, y + size - math.floor(34 * s), size - math.floor(8 * s), math.floor(16 * s), fade(WHITE, alpha), fontBody, "right")
        end
        text(tostring(i), x, y + size - math.floor(20 * s), size, math.floor(16 * s), fade(DIM, alpha), fontBody, "center")
    end
end

local invNotices = {}
local noticeSeq = 0
CRP_INV_CLEAR = nil
CRP_INV_NOTICE_PANEL = nil

local function noticeStamp()
    local t = getRealTime()
    return string.format("%02d/%02d/%04d  %02d:%02d", t.monthday, t.month + 1, t.year + 1900, t.hour, t.minute)
end

local storeNotice

local function paydayTone(body)
    if string.find(body, "en contra", 1, true) then
        return ACCENT
    end
    if string.find(body, "a favor", 1, true) then
        return GREEN
    end
    return nil
end

function CRPInvPushNotice(title, body)
    title = tostring(title or "AVISO")
    body = tostring(body or "")
    if body == "" then
        return false
    end
    local tone = title == "PAYDAY" and paydayTone(body) or nil
    if title == "PAYDAY" then
        for i = 1, #invNotices do
            if invNotices[i].title == "PAYDAY" then
                local entry = table.remove(invNotices, i)
                entry.text = body
                entry.tone = tone
                entry.fresh = true
                entry.at = getTickCount()
                entry.when = noticeStamp()
                table.insert(invNotices, 1, entry)
                if not entry.token then
                    noticeSeq = noticeSeq + 1
                    entry.token = noticeSeq
                end
                storeNotice(entry, "update")
                return true
            end
        end
    end
    if title == "MUERTE" and invNotices[1] and invNotices[1].title == "MUERTE" and getTickCount() - (invNotices[1].at or 0) < 8000 then
        local previous = tostring(invNotices[1].text or "")
        local incomingUnknown = string.find(body, "Desconocido", 1, true) == 1
        local previousUnknown = string.find(previous, "Desconocido", 1, true) == 1
        if incomingUnknown and not previousUnknown then
            return false
        end
        if body == previous or (#body <= #previous and not (previousUnknown and not incomingUnknown)) then
            return false
        end
        invNotices[1].text = body
        invNotices[1].fresh = true
        invNotices[1].at = getTickCount()
        invNotices[1].when = noticeStamp()
        storeNotice(invNotices[1], "update")
        return true
    end
    noticeSeq = noticeSeq + 1
    local entry = { token = noticeSeq, title = title, text = body, tone = tone, fresh = true, at = getTickCount(), when = noticeStamp() }
    table.insert(invNotices, 1, entry)
    while #invNotices > 5 do
        table.remove(invNotices)
    end
    storeNotice(entry, "insert")
    return true
end

storeNotice = function(entry, kind)
    if not entry then
        return
    end
    triggerServerEvent(
        "crp_inventory:noticeStore",
        localPlayer,
        kind,
        tonumber(entry.dbId) or 0,
        tonumber(entry.token) or 0,
        tostring(entry.title or ""),
        tostring(entry.text or ""),
        tostring(entry.when or "")
    )
end

function CRPInvClearNotices()
    invNotices = {}
    triggerServerEvent("crp_inventory:noticeClear", localPlayer)
    return true
end

function CRPInvDropNotice(index)
    local entry = invNotices[tonumber(index) or 0]
    if not entry then
        return false
    end
    table.remove(invNotices, index)
    triggerServerEvent("crp_inventory:noticeDrop", localPlayer, tonumber(entry.dbId) or 0, tostring(entry.title or ""), tostring(entry.when or ""))
    return true
end

function CRPInvApplyNoticeList(rows)
    if #invNotices > 0 or type(rows) ~= "table" then
        return
    end
    local count = math.min(5, #rows)
    for i = 1, count do
        local row = rows[i]
        if type(row) == "table" then
            local title = tostring(row.title or "AVISO")
            local body = tostring(row.body or "")
            invNotices[#invNotices + 1] = {
                dbId = tonumber(row.id),
                title = title,
                text = body,
                when = tostring(row.stamp or ""),
                tone = title == "PAYDAY" and paydayTone(body) or nil,
                fresh = false,
                at = 0,
            }
        end
    end
end

function CRPInvAckNotice(token, dbId)
    token = tonumber(token)
    dbId = tonumber(dbId)
    if not token or not dbId then
        return
    end
    for i = 1, #invNotices do
        if invNotices[i].token == token then
            invNotices[i].dbId = dbId
            return
        end
    end
end

function CRPInvSeenNotices()
    for i = 1, #invNotices do
        invNotices[i].fresh = false
    end
end

function CRPInvNoticeAt(px, py)
    local hit = CRP_INV_NOTICE_PANEL
    if not hit or not px or not py then
        return false
    end
    return px >= hit.x and py >= hit.y and px <= hit.x + hit.w and py <= hit.y + hit.h
end

function CRPInvClearAt(px, py)
    local hit = CRP_INV_CLEAR
    if not hit or not px or not py then
        return false
    end
    return px >= hit.x and py >= hit.y and px <= hit.x + hit.w and py <= hit.y + hit.h
end

function CRPInvNoticeTrashAt(px, py)
    local hits = CRP_INV_NOTICE_TRASH
    if not hits or not px or not py then
        return nil
    end
    for i = 1, #hits do
        local hit = hits[i]
        if px >= hit.x and py >= hit.y and px <= hit.x + hit.w and py <= hit.y + hit.h then
            return hit.index
        end
    end
    return nil
end

local function noticeBodyOf(entry)
    local body = tostring(entry and entry.text or "")
    if entry and entry.title == "DESPOJO" then
        body = body:gsub(",%s+", "\n")
    end
    return body
end

local function noticeBodyFont(entry)
    if entry and (entry.title == "PAYDAY" or entry.title == "CEPO" or entry.title == "DESPOJO") then
        return fontBody or "default"
    end
    return fontTitle or "default-bold"
end

local function noticeLineCount(body, font, maxW)
    font = font or "default"
    local lines = 0
    local spaceW = dxGetTextWidth(" ", 1, font)
    for paragraph in (tostring(body or "") .. "\n"):gmatch("(.-)\n") do
        if paragraph == "" then
            lines = lines + 1
        else
            local width = 0
            local row = 1
            for word in paragraph:gmatch("%S+") do
                local wordW = dxGetTextWidth(word, 1, font)
                if width > 0 and width + spaceW + wordW > maxW then
                    row = row + 1
                    width = wordW
                else
                    width = (width > 0 and (width + spaceW) or 0) + wordW
                end
            end
            lines = lines + math.max(1, row)
        end
    end
    return math.max(1, lines)
end

function CRPInvDrawNotices()
    CRP_INV_CLEAR = nil
    CRP_INV_NOTICE_PANEL = nil
    CRP_INV_NOTICE_TRASH = nil
    if not CRP_INV_CHROME or not inventory_ui or animState == "closed" then
        return
    end
    local g = scene()
    if g.dual or not g.notify then
        return
    end
    local yOff, pieceAlpha = 0, 255
    if animState ~= "open" then
        local distance = math.max(160, math.floor(360 * g.s))
        yOff, pieceAlpha = pieceMotion(6, false, getTickCount(), distance)
        pieceAlpha = math.floor(math.max(0, math.min(255, pieceAlpha)))
    end
    if pieceAlpha < 3 then
        return
    end
    local note = g.notify
    local panel = { x = note.x, y = note.y + yOff, w = note.w, h = note.h }
    CRP_INV_NOTICE_PANEL = panel
    local pad = g.W(16)
    local top = panel.y + g.W(52)
    local clearH = g.W(40)
    local clearW = g.W(180)
    local clearX = panel.x + (panel.w - clearW) / 2
    local clearY = panel.y + panel.h - g.W(56)
    local listTop = top
    local listBottom = clearY - g.W(8)
    local gap = g.W(8)
    local cardH = g.W(88)
    local cardW = panel.w - pad * 2
    local cardX = panel.x + pad
    local textW = math.max(g.W(40), cardW - g.W(30))
    if #invNotices == 0 then
        plate("note", cardX, listTop, cardW, cardH, pieceAlpha)
        text("SIN AVISOS", cardX + g.W(14), listTop + g.W(12), cardW - g.W(28), g.W(22), fade(INK, pieceAlpha), fontTitle, "left")
        dxDrawText("Cuando llegue un aviso del servidor aparece aqui.", cardX + g.W(14), listTop + g.W(36), cardX + cardW - g.W(14), listTop + cardH - g.W(10), fade(MUTED, pieceAlpha), 1, fontBody or "default", "left", "top", true, true, true)
    else
        local shown = math.min(5, #invNotices)
        local trashHits = {}
        local y = listTop
        for i = 1, shown do
            local entry = invNotices[i]
            local bodyFont = noticeBodyFont(entry)
            local body = noticeBodyOf(entry)
            local lineH = math.max(g.W(14), dxGetFontHeight(1, bodyFont) or g.W(14))
            local lines = noticeLineCount(body, bodyFont, textW)
            local room = listBottom - y
            if room < g.W(36) then
                break
            end
            local thisH = math.max(cardH, g.W(26) + lines * lineH + g.W(10))
            thisH = math.min(thisH, room)
            plate("note", cardX, y, cardW, thisH, pieceAlpha)
            if entry.fresh then
                dxDrawRectangle(cardX + g.W(8), y + g.W(12), g.W(3), thisH - g.W(24), fade(ACCENT, pieceAlpha), true)
            end
            local skull = g.W(18)
            local textX = cardX + g.W(16)
            if entry.title == "MUERTE" and isElement(icons.calavera) then
                dxDrawImage(textX, y + g.W(8), skull, skull, icons.calavera, 0, 0, 0, tocolor(255, 255, 255, pieceAlpha), true)
                textX = textX + skull + g.W(8)
            end
            local trashS = g.W(16)
            local trashX = cardX + cardW - g.W(12) - trashS
            local trashY = y + g.W(8)
            local trashHit = { x = trashX, y = trashY, w = trashS, h = trashS, index = i }
            local trashHot = pointerOver(trashHit)
            icon("trash", trashX, trashY, trashS, trashS, fade(trashHot and ACCENT or WHITE, pieceAlpha))
            trashHits[#trashHits + 1] = trashHit
            local titleRight = trashX - g.W(8)
            local stamp = tostring(entry.when or "")
            if stamp ~= "" then
                local stampW = math.min(g.W(118), math.max(g.W(72), dxGetTextWidth(stamp, 1, fontBody or "default") + g.W(8)))
                titleRight = titleRight - stampW
                text(stamp, titleRight, y + g.W(8), stampW, g.W(18), fade(entry.fresh and INK or DIM, pieceAlpha), fontBody, "right")
            end
            if entry.fresh then
                local badgeW = g.W(52)
                titleRight = titleRight - badgeW
                text("NEW", titleRight, y + g.W(8), badgeW, g.W(20), fade(ACCENT, pieceAlpha), fontTitle, "right")
            end
            local titleColor = entry.tone or ((entry.title == "MUERTE" or entry.title == "CEPO") and ACCENT or INK)
            text(entry.title, textX, y + g.W(6), math.max(g.W(40), titleRight - textX), g.W(22), fade(titleColor, pieceAlpha), fontTitle, "left")
            local bodyColor = entry.tone or (entry.fresh and INK or MUTED)
            dxDrawText(body, cardX + g.W(16), y + g.W(26), cardX + cardW - g.W(14), y + thisH - g.W(8), fade(bodyColor, pieceAlpha), 1, bodyFont, "left", "top", true, true, true)
            y = y + thisH + gap
        end
        CRP_INV_NOTICE_TRASH = trashHits
    end
    local clearHit = { x = clearX, y = clearY, w = clearW, h = clearH }
    local hot = pointerOver(clearHit)
    plate(hot and "chip_hot" or "chip", clearX, clearY, clearW, clearH, pieceAlpha)
    icon("trash", clearX + g.W(22), clearY + g.W(12), g.W(16), g.W(16), fade(hot and INK or WHITE, pieceAlpha))
    text("LIMPIAR", clearX + g.W(42), clearY, g.W(110), clearH, fade(hot and INK or MUTED, pieceAlpha), fontTitle, "left")
    CRP_INV_CLEAR = clearHit
end

function CRPInvHotAt(px, py)
    local hits = CRP_INV_HOT_HITS
    if not hits or not px or not py then
        return nil
    end
    for i = 1, #hits do
        local hit = hits[i]
        if px >= hit.x and py >= hit.y and px <= hit.x + hit.w and py <= hit.y + hit.h then
            return i
        end
    end
    return nil
end

function CRPInvDrawTrash()
    CRP_INV_TRASH = nil
    CRP_INV_GIVE = nil
    if not CRP_INV_CHROME or not inventory_ui or animState == "closed" then
        return
    end
    local g = scene()
    local yOff, pieceAlpha = 0, 255
    local index, fromTop = 7, false
    if g.dual then
        index, fromTop = 3, true
    end
    if animState ~= "open" then
        local distance = math.max(160, math.floor(360 * g.s))
        yOff, pieceAlpha = pieceMotion(index, fromTop, getTickCount(), distance)
        pieceAlpha = math.floor(math.max(0, math.min(255, pieceAlpha)))
    end
    if pieceAlpha < 3 then
        return
    end
    local extraX, extraY, extraW, extraH
    if g.dual and g.left then
        extraW, extraH = g.W(132), g.W(26)
        extraX = g.left.x + (g.left.w - extraW) / 2
        extraY = g.left.bodyY + g.left.bodyH - extraH / 2
    elseif g.gridPlate then
        local grid = g.gridPlate
        extraW, extraH = g.W(176), g.W(34)
        extraX = grid.x + (grid.w - extraW) / 2
        extraY = grid.y + grid.h - extraH - g.W(8)
    else
        return
    end
    local size = math.max(extraH, g.W(36))
    local gap = g.W(8)
    local x = extraX + extraW + gap
    local y = extraY + (extraH - size) / 2 + yOff
    local iconSize = math.floor(size * 0.46)
    local hot = pointerOver({ x = x, y = y, w = size, h = size })
    plate(hot and "slot_hot" or "slot", x, y, size, size, pieceAlpha)
    icon("trash", x + (size - iconSize) / 2, y + (size - iconSize) / 2, iconSize, iconSize, fade(hot and ACCENT or WHITE, pieceAlpha))
    CRP_INV_TRASH = { x = x, y = y, w = size, h = size }
    local gx = x + size + gap
    local giveW = math.floor(size * 1.4)
    local ghot = pointerOver({ x = gx, y = y, w = giveW, h = size })
    plate(ghot and "slot_hot" or "slot", gx, y, giveW, size, pieceAlpha)
    local padX = math.floor(giveW * 0.08)
    local padY = math.floor(size * 0.14)
    icon("give", gx + padX, y + padY, giveW - padX * 2, size - padY * 2, fade(ghot and ACCENT or WHITE, pieceAlpha))
    CRP_INV_GIVE = { x = gx, y = y, w = giveW, h = size }
end

function CRPInvGiveAt(px, py)
    local hit = CRP_INV_GIVE
    if not hit then
        return false
    end
    return px >= hit.x and py >= hit.y and px <= hit.x + hit.w and py <= hit.y + hit.h
end

function CRPInvTrashAt(px, py)
    local hit = CRP_INV_TRASH
    if not hit then
        return false
    end
    return px >= hit.x and py >= hit.y and px <= hit.x + hit.w and py <= hit.y + hit.h
end

function CRPInvDrawWear()
    CRP_INV_WEAR_HITS = nil
    if not CRP_INV_CHROME or not inventory_ui or animState == "closed" then
        return
    end
    local g = scene()
    if g.dual or not g.clothes then
        return
    end
    local yOff, pieceAlpha = 0, 255
    if animState ~= "open" then
        local distance = math.max(160, math.floor(360 * g.s))
        yOff, pieceAlpha = pieceMotion(5, false, getTickCount(), distance)
        pieceAlpha = math.floor(math.max(0, math.min(255, pieceAlpha)))
    end
    if pieceAlpha < 3 then
        return
    end
    local size = g.W(g.clothes.slot)
    local step = g.W(g.clothes.slot + g.clothes.slotGap)
    local hits = {}
    for i = 1, #CLOTHES do
        local cloth = CLOTHES[i]
        local access = ACCESS[i]
        local y = g.Y(g.clothes.clothY) + (i - 1) * step + yOff
        local x1 = g.X(g.clothes.leftX)
        local wornL = drawWearCell(cloth[3], cloth[1], cloth[2], x1, y, size, pieceAlpha)
        hits[#hits + 1] = { id = cloth[3], icon = cloth[1], label = cloth[2], worn = wornL, x = x1, y = y, w = size, h = size }
        local x2 = x1 + size + g.W(g.clothes.slotGap)
        local wornR = drawWearCell(access[2], access[1], nil, x2, y, size, pieceAlpha)
        hits[#hits + 1] = { id = access[2], icon = access[1], label = access[1], worn = wornR, x = x2, y = y, w = size, h = size }
    end
    CRP_INV_WEAR_HITS = hits
end

function CRPInvWearAt(x, y)
    local hits = CRP_INV_WEAR_HITS
    if not hits then
        return nil
    end
    for i = 1, #hits do
        local hit = hits[i]
        if x >= hit.x and y >= hit.y and x <= hit.x + hit.w and y <= hit.y + hit.h then
            return hit
        end
    end
    return nil
end

function CRPInvKeychainClick()
    if not CRP_INV_KEYS or not pointerOver(CRP_INV_KEYS) and not (keyMenuOpen and CRP_INV_KEY_CAR and pointerOver(CRP_INV_KEY_CAR)) and not (keyMenuOpen and CRP_INV_KEY_HOUSE and pointerOver(CRP_INV_KEY_HOUSE)) then
        return false
    end
    if pointerOver(CRP_INV_KEYS) then
        keyMenuOpen = not keyMenuOpen
        if not keyMenuOpen and CRPInvClearKeyView then
            CRPInvClearKeyView()
        end
        return true
    end
    if keyMenuOpen and CRP_INV_KEY_CAR and pointerOver(CRP_INV_KEY_CAR) then
        if CRPInvSetKeyView then
            CRPInvSetKeyView(1)
        end
        return true
    end
    if keyMenuOpen and CRP_INV_KEY_HOUSE and pointerOver(CRP_INV_KEY_HOUSE) then
        if CRPInvSetKeyView then
            CRPInvSetKeyView(2)
        end
        return true
    end
    return false
end

function CRPInvApplyLayout()
    if not CRP_INV_CHROME or not inventory_ui or not inventory_ui.player_background then
        return false
    end
    local g = scene()
    CRP_INV_CELL_GAP = g.gap
    inventory_ui.x = g.ui.x
    inventory_ui.y = g.ui.y
    inventory_ui.width = g.ui.w
    inventory_ui.height = g.ui.h
    inventory_ui.player_background.x = g.playerBg.x
    inventory_ui.player_background.y = g.playerBg.y
    inventory_ui.player_background.width = g.playerBg.w
    inventory_ui.player_background.height = g.playerBg.h
    inventory_ui.player_content.x = g.playerContent.x
    inventory_ui.player_content.y = g.playerContent.y
    inventory_ui.player_content.width = g.playerContent.w
    inventory_ui.player_content.height = g.playerContent.h
    inventory_ui.target_background.x = g.targetBg.x
    inventory_ui.target_background.y = g.targetBg.y
    inventory_ui.target_background.width = g.targetBg.w
    inventory_ui.target_background.height = g.targetBg.h
    inventory_ui.target_content.x = g.targetContent.x
    inventory_ui.target_content.y = g.targetContent.y
    inventory_ui.target_content.width = g.targetContent.w
    inventory_ui.target_content.height = g.targetContent.h
    inventory_ui.player_content_header.height = 0
    inventory_ui.target_content_header.height = 0
    if inventory_ui.search_box then
        inventory_ui.search_box.height = 0
        inventory_ui.search_box.width = 0
    end
    if inventory_ui.player_content_progress then
        inventory_ui.player_content_progress.height = 0
    end
    if inventory_ui.target_content_progress then
        inventory_ui.target_content_progress.height = 0
    end
    fitTarget(inventory_ui.player_content)
    if g.dual then
        fitTarget(inventory_ui.target_content)
    end
    return true
end

local previousLayout = UpdateInventoryLayout
function UpdateInventoryLayout()
    if CRPInvApplyLayout and CRPInvApplyLayout() then
        return
    end
    if previousLayout then
        previousLayout()
    end
end

local previousToggle = ToggleUI
function ToggleUI(status)
    previousToggle(status)
    if not CRP_INV_CHROME then
        return
    end
    if status then
        hideGameUi()
        beginAnim(true)
    else
        keyMenuOpen = false
        cacheoKeyMenu = false
        if CRPInvClearKeyView then
            CRPInvClearKeyView()
        end
        if CRPInvClearCacheoKeyView then
            CRPInvClearCacheoKeyView()
        end
        beginAnim(false)
    end
end

local evidenceUi = false
local evidencePage = 1
local EVIDENCE_PAGE = 8

function CRPInvEvidenceOpen()
    return evidenceUi ~= false and evidenceUi ~= nil
end

local evidenceKeyBound = false
local evidenceCursorHolds = 0

local function nearEvidenceDesk()
    if getElementInterior(localPlayer) ~= 10 or getElementDimension(localPlayer) ~= 1286 then
        return false
    end
    local x, y, z = getElementPosition(localPlayer)
    return getDistanceBetweenPoints3D(x, y, z, 246.2685546875, 118.2626953125, 1003.21875) <= 4
end

local function evidenceEnsureCursor()
    local guard = 0
    while not isCursorShowing() and guard < 4 do
        showCursor(true)
        evidenceCursorHolds = evidenceCursorHolds + 1
        guard = guard + 1
    end
end

local function evidenceReleaseCursor()
    while evidenceCursorHolds > 0 do
        showCursor(false)
        evidenceCursorHolds = evidenceCursorHolds - 1
    end
end

local function evidenceCursor(on)
    if on then
        evidenceEnsureCursor()
        if not evidenceKeyBound then
            unbindKey("m", "down", "togglecursor")
            bindKey("m", "down", evidenceEnsureCursor)
            evidenceKeyBound = true
        end
        return
    end
    if evidenceKeyBound then
        unbindKey("m", "down", evidenceEnsureCursor)
        evidenceKeyBound = false
        if not getElementData(localPlayer, "crp_inventory:visible") then
            bindKey("m", "down", "togglecursor")
        end
    end
    evidenceReleaseCursor()
end

function CRPInvEvidenceClose()
    evidenceUi = false
    evidenceCursor(false)
end

function CRPInvEvidenceClick(px, py)
    if not evidenceUi or not evidenceUi.hits then
        return false
    end
    local hits = evidenceUi.hits
    local function hit(box)
        return box and px >= box.x and py >= box.y and px <= box.x + box.w and py <= box.y + box.h
    end
    if hit(hits.close) then
        CRPInvEvidenceClose()
        return true
    end
    if not hit(hits.panel) then
        CRPInvEvidenceClose()
        return true
    end
    if hit(hits.up) then
        evidencePage = math.max(1, evidencePage - 1)
        return true
    end
    if hit(hits.down) then
        local pages = math.max(1, math.ceil(#(evidenceUi.items or {}) / EVIDENCE_PAGE))
        evidencePage = math.min(pages, evidencePage + 1)
        return true
    end
    if hit(hits.deliver) and evidenceUi.canDeliver then
        triggerServerEvent("crp_inventory:evidenceDeliver", localPlayer)
        return true
    end
    return true
end

function CRPInvDrawEvidence()
    if not evidenceUi then
        return
    end
    local sw, sh = guiGetScreenSize()
    local _, _, s = metrics()
    local function W(n) return math.max(1, math.floor(n * s + 0.5)) end
    local items = evidenceUi.items or {}
    local pages = math.max(1, math.ceil(math.max(#items, 1) / EVIDENCE_PAGE))
    if evidencePage > pages then
        evidencePage = pages
    end
    local pw, ph = W(520), W(560)
    local x, y = math.floor((sw - pw) / 2), math.floor((sh - ph) / 2)
    local panel = { x = x, y = y, w = pw, h = ph }
    plate("shade", 0, 0, sw, sh, 170)
    plate("dialog", x, y, pw, ph, 255)
    dxDrawRectangle(x + W(18), y + W(58), pw - W(36), W(2), fade(ACCENT, 255), true)
    text("REPORTE", x + W(22), y + W(14), W(200), W(16), fade(ACCENT, 255), fontBody, "left")
    text("CADENA DE CUSTODIA", x + W(22), y + W(30), W(280), W(24), fade(INK, 255), fontTitle, "left")
    local pieceLabel = #items .. " / 30 PIEZAS"
    if (tonumber(evidenceUi.trayCount) or 1) > 1 then
        pieceLabel = "BANDEJA " .. (tonumber(evidenceUi.trayNo) or 1) .. " · " .. pieceLabel
    end
    text(pieceLabel, x + pw - W(250), y + W(32), W(192), W(20), fade(MUTED, 255), fontBody, "right")
    local close = { x = x + pw - W(42), y = y + W(16), w = W(24), h = W(24) }
    icon("close", close.x, close.y, close.w, close.h, fade(WHITE, 255))
    local start = (evidencePage - 1) * EVIDENCE_PAGE + 1
    local rowH = W(42)
    local listY = y + W(76)
    if #items == 0 then
        text("Sin piezas selladas.", x + W(22), listY + W(8), pw - W(44), W(24), fade(MUTED, 255), fontBody, "left")
        text("La bandeja está vacía. Lo incautado en un cacheo queda registrado aquí.", x + W(22), listY + W(34), pw - W(44), W(40), fade(DIM, 255), fontBody, "left")
    end
    for i = start, math.min(#items, start + EVIDENCE_PAGE - 1) do
        local row = items[i]
        local ry = listY + (i - start) * (rowH + W(6))
        plate("field", x + W(18), ry, pw - W(36), rowH, 255)
        dxDrawRectangle(x + W(18), ry, W(3), rowH, fade(ACCENT, 220), true)
        text(tostring(row.code or ("EV-" .. i)), x + W(30), ry, W(72), rowH, fade(ACCENT, 255), fontBody, "left")
        text(tostring(row.name or "Pieza"), x + W(104), ry, W(220), rowH, fade(INK, 255), fontBody, "left")
        text(tostring(row.kind or "PIEZA"), x + pw - W(188), ry, W(150), rowH, fade(MUTED, 255), fontBody, "right")
    end
    local up = { x = x + W(18), y = y + ph - W(64), w = W(36), h = W(32) }
    local down = { x = up.x + W(42), y = up.y, w = W(36), h = W(32) }
    plate("chip", up.x, up.y, up.w, up.h, 255)
    plate("chip", down.x, down.y, down.w, down.h, 255)
    icon("chevron_up", up.x + W(10), up.y + W(8), W(16), W(16), fade(WHITE, 255))
    icon("chevron_down", down.x + W(10), down.y + W(8), W(16), W(16), fade(WHITE, 255))
    text(evidencePage .. " / " .. pages, down.x + W(46), up.y, W(64), up.h, fade(MUTED, 255), fontBody, "left")
    local deliver = nil
    if evidenceUi.canDeliver or nearEvidenceDesk() then
        evidenceUi.canDeliver = true
        deliver = { x = x + pw - W(196), y = up.y - W(2), w = W(174), h = W(36) }
        plate("chip_hot", deliver.x, deliver.y, deliver.w, deliver.h, 255)
        text("ENTREGAR", deliver.x, deliver.y, deliver.w, deliver.h, fade(INK, 255), fontTitle, "center")
    else
        text("Trasladar a la sala de evidencias.", x + W(180), up.y, pw - W(200), up.h, fade(DIM, 255), fontBody, "right")
    end
    evidenceUi.hits = { panel = panel, close = close, up = up, down = down, deliver = deliver }
end

addEventHandler("crp_inventory:evidenceList", root, function(rows, canDeliver, trayNo, trayCount)
    if source ~= localPlayer then
        return
    end
    evidencePage = evidencePage or 1
    evidenceUi = { items = type(rows) == "table" and rows or {}, canDeliver = canDeliver == true, hits = nil, trayNo = tonumber(trayNo) or 1, trayCount = tonumber(trayCount) or 1 }
    if evidencePage > math.max(1, math.ceil(#evidenceUi.items / EVIDENCE_PAGE)) then
        evidencePage = 1
    end
    if type(CRPInvHideForEvidence) == "function" then
        CRPInvHideForEvidence()
    elseif type(ToggleUI) == "function" then
        ToggleUI(false)
    end
    evidenceCursor(true)
end)

addEventHandler("onClientRender", root, function()
    if evidenceUi then
        evidenceEnsureCursor()
        CRPInvDrawEvidence()
        return
    end
    if not nearEvidenceDesk() then
        return
    end
    local sw, sh = guiGetScreenSize()
    dxDrawText("E   ·   ENTREGAR EVIDENCIAS", 0, sh - 92, sw, sh - 60, tocolor(244, 244, 245, 230), 1, "default-bold", "center", "center")
end)

bindKey("e", "down", function()
    if not nearEvidenceDesk() then
        return
    end
    if isChatBoxInputActive() or isConsoleActive() or guiGetInputEnabled() then
        return
    end
    triggerServerEvent("crp_inventory:evidenceDeliver", localPlayer)
end)

addEventHandler("onClientKey", root, function(key, press)
    if not press or key ~= "escape" or not evidenceUi then
        return
    end
    CRPInvEvidenceClose()
    cancelEvent()
end, true, "high")

addEventHandler("onClientClick", root, function(button, state)
    if evidenceUi and button == "left" and state == "down" then
        return
    end
    if button ~= "left" or state ~= "down" then return end
    if evidenceUi then
        CRPInvEvidenceClose()
        cancelEvent()
        return
    end
    if not CRP_INV_CHROME or not CRP_INV_ESC then return end
    if not getElementData(localPlayer, "crp_inventory:visible") then return end
    if pointerOver(CRP_INV_ESC) then
        ToggleUI(false)
        cancelEvent()
    end
end, true, "high")

addEventHandler("crp_inventory:noticeAck", root, function(token, dbId)
    if source ~= localPlayer then
        return
    end
    CRPInvAckNotice(token, dbId)
end)

addEventHandler("crp_inventory:noticeList", root, function(rows)
    if source ~= localPlayer then
        return
    end
    CRPInvApplyNoticeList(rows)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadAssets()
    if CRP_INV_CHROME and type(UpdateInventoryLayout) == "function" then
        UpdateInventoryLayout()
    end
    triggerServerEvent("crp_inventory:noticeFetch", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    restoreGameUi()
    if isElement(chromeRT) then
        destroyElement(chromeRT)
    end
    for _, image in pairs(tex) do
        if isElement(image) then destroyElement(image) end
    end
    for _, image in pairs(icons) do
        if isElement(image) then destroyElement(image) end
    end
    for _, image in pairs(logoTex) do
        if isElement(image) then destroyElement(image) end
    end
    if isElement(fontTitle) then destroyElement(fontTitle) end
    if isElement(fontBody) then destroyElement(fontBody) end
end)

loadAssets()
