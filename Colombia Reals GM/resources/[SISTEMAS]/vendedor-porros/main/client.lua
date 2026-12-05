local visible = false

local MARKET_POS   = {1424.42578125, -1291.896484375, 12.557426452637}
local RENDER_RANGE = 35
local CIRCLE_RANGE = 18
local ICON_RANGE   = 25
local ICON_SIZE    = 32
local textureCircle = nil

local sx, sy = guiGetScreenSize()
local s      = math.max(0.80, math.min(1.20, math.min(sx / 1366, sy / 768)))

local fSub   = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", 10, false, "proof")
local fBody  = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", 12, false, "proof")
local fMed   = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", 15, false, "proof")
local fTitle = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", 20, false, "proof")


local PW = math.floor(590 * s)
local PH = math.floor(452 * s)
local PX = math.floor((sx - PW) / 2)
local PY = math.floor((sy - PH) / 2)
local PR = math.floor(14 * s)

local HEADER_H   = math.floor(66 * s)
local PAD_X      = math.floor(24 * s)
local ICON_SZ    = math.floor(78 * s)
local ICON_OX    = PAD_X
local ICON_OY    = HEADER_H + math.floor(14 * s)
local INFO_OX    = ICON_OX + ICON_SZ + math.floor(18 * s)
local INFO_W     = PW - PAD_X - INFO_OX

local CLOSE_SZ   = math.floor(32 * s)
local CLOSE_OX   = PW - CLOSE_SZ - math.floor(16 * s)
local CLOSE_OY   = math.floor(17 * s)

local BTN_W      = math.floor(72 * s)
local BTN_H      = math.floor(36 * s)
local BTN_GAP    = math.floor(8  * s)
local allBtns    = {1, 5, 10, 25, "Todos"}
local TOT_BTN_W  = #allBtns * BTN_W + (#allBtns - 1) * BTN_GAP
local QTY_OX     = math.floor((PW - TOT_BTN_W) / 2)

local DIV1_OY    = HEADER_H + math.floor(150 * s)
local QLBL_OY    = DIV1_OY  + math.floor(12 * s)
local QBTN_OY    = QLBL_OY  + math.floor(20 * s)
local DIV2_OY    = QBTN_OY  + BTN_H + math.floor(12 * s)
local ACT_OY     = DIV2_OY  + math.floor(12 * s)
local ACT_H      = math.floor(54 * s)
local ACT_BR     = math.floor(10 * s)
local ACT_W      = math.floor((PW - PAD_X * 2 - math.floor(10 * s)) / 2)
local SELL_OX    = PAD_X
local BUY_OX     = SELL_OX + ACT_W + math.floor(10 * s)
-- Sub-botones de compra (limpio / sucio) dentro del area del antiguo COMPRAR
local BUY_GAP    = math.floor(6 * s)
local BUY_HALF_W = math.floor((ACT_W - BUY_GAP) / 2)
local BUY_CLEAN_OX = BUY_OX
local BUY_DIRTY_OX = BUY_OX + BUY_HALF_W + BUY_GAP
local BAR_OY     = ACT_OY + ACT_H + math.floor(14 * s)
local BAR_H      = math.floor(6 * s)
local SLIDE      = math.floor(22 * s)

local anim      = 0
local animState = "none"
local animSpeed = 0.09

local cantidadDisponible   = 0
local stockTienda          = 0
local cantidadSeleccionada = 1
local saldoLimpio          = 0
local saldoSucio           = 0

local function ac(r, g, b, a)
    return tocolor(r, g, b, math.min(255, math.max(0, math.floor(a))))
end

local function rr(x, y, w, h, r, color)
    if r <= 0 then dxDrawRectangle(x, y, w, h, color); return end
    r = math.min(r, math.floor(w * 0.48), math.floor(h * 0.48))
    dxDrawRectangle(x + r,     y,     w - r * 2, h,     color)
    dxDrawRectangle(x,         y + r, r,         h-r*2, color)
    dxDrawRectangle(x + w - r, y + r, r,         h-r*2, color)
    dxDrawCircle(x + r,     y + r,     r, 180, 270, color, color, 12)
    dxDrawCircle(x + w - r, y + r,     r, 270, 360, color, color, 12)
    dxDrawCircle(x + r,     y + h - r, r,  90, 180, color, color, 12)
    dxDrawCircle(x + w - r, y + h - r, r,   0,  90, color, color, 12)
end

local function glowLine(x, y, w, r, g, b, fa)
    dxDrawRectangle(x, y,   w, 1, ac(r, g, b, fa * 0.28))
    dxDrawRectangle(x, y+1, w, 2, ac(r, g, b, fa))
    dxDrawRectangle(x, y+3, w, 1, ac(r, g, b, fa * 0.28))
end

local function isIn(ax, ay, aw, ah, mx, my)
    return mx and my and mx >= ax and mx <= ax + aw and my >= ay and my <= ay + ah
end

local function easeOutCubic(t)
    return 1 - (1 - t) ^ 3
end

local function renderPanel()
    if not visible then return end

    if animState == "fadeIn" then
        anim = math.min(anim + animSpeed, 1)
        if anim >= 1 then animState = "opened" end
    end

    local ea    = easeOutCubic(anim)
    local fa    = ea * 255
    local oa    = ea * 188
    local slide = math.floor((1 - ea) * SLIDE)
    local py    = PY + slide

    local mx, my
    local cx, cy = getCursorPosition()
    if cx and cy then mx, my = cx * sx, cy * sy end

    local iconY   = py + ICON_OY
    local closeY  = py + CLOSE_OY
    local div1Y   = py + DIV1_OY
    local qLblY   = py + QLBL_OY
    local qBtnY   = py + QBTN_OY
    local div2Y   = py + DIV2_OY
    local actY    = py + ACT_OY
    local barY    = py + BAR_OY
    local infoX   = PX + INFO_OX
    local iconX   = PX + ICON_OX
    local closeX  = PX + CLOSE_OX
    local sellX   = PX + SELL_OX
    local buyX    = PX + BUY_OX
    local buyClX  = PX + BUY_CLEAN_OX
    local buyDtX  = PX + BUY_DIRTY_OX

    dxDrawRectangle(0, 0, sx, sy, ac(0, 0, 0, oa))

    dxDrawRectangle(PX + 6, py + 10, PW, PH, ac(0, 0, 0, fa * 0.38))

    rr(PX, py, PW, PH, PR, ac(10, 14, 22, fa))

    rr(PX,   py,   PW,   PH,   PR,   ac(68, 195, 82, fa * 0.22))
    rr(PX+1, py+1, PW-2, PH-2, PR-1, ac(10, 14,  22, fa))

    rr(PX, py, PW, HEADER_H, PR, ac(16, 23, 36, fa))
    dxDrawRectangle(PX, py + HEADER_H - PR, PW, PR, ac(16, 23, 36, fa))

    glowLine(PX, py + HEADER_H, PW, 68, 195, 82, fa)

    dxDrawCircle(PX + math.floor(26*s), py + math.floor(33*s),
        math.floor(7*s), 0, 360, ac(68, 195, 82, fa), ac(38, 154, 54, fa), 14)

    dxDrawText("VENDEDOR DE PORROS",
        PX + math.floor(44*s), py + math.floor(13*s),
        PX + CLOSE_OX - math.floor(4*s), py + math.floor(40*s),
        ac(230, 240, 255, fa), 1, fTitle, "left", "center")

    dxDrawText("Mercado negro  •  Downtown LS",
        PX + math.floor(44*s), py + math.floor(40*s),
        PX + CLOSE_OX - math.floor(4*s), py + HEADER_H - math.floor(5*s),
        ac(68, 195, 82, fa * 0.82), 1, fSub, "left", "center")

    local hClose = isIn(closeX, closeY, CLOSE_SZ, CLOSE_SZ, mx, my)
    rr(closeX, closeY, CLOSE_SZ, CLOSE_SZ, math.floor(8*s),
        hClose and ac(205, 52, 52, fa) or ac(32, 42, 62, fa))
    dxDrawText("×", closeX, closeY, closeX + CLOSE_SZ, closeY + CLOSE_SZ,
        ac(230, 240, 255, fa), 1, fTitle, "center", "center")

    rr(iconX - math.floor(4*s), iconY - math.floor(4*s),
       ICON_SZ + math.floor(8*s), ICON_SZ + math.floor(8*s),
       math.floor(10*s), ac(18, 26, 42, fa))
    dxDrawImage(iconX, iconY, ICON_SZ, ICON_SZ, ":items/images/18.png",
        0, 0, 0, ac(255, 255, 255, fa))

    dxDrawText("Porros",
        infoX, iconY, infoX + INFO_W, iconY + math.floor(22*s),
        ac(230, 240, 255, fa), 1, fMed, "left", "center")

    local b1y = iconY + math.floor(28*s)
    local b1w = math.floor(154*s)
    rr(infoX, b1y, b1w, math.floor(22*s), math.floor(5*s), ac(68, 195, 82, fa * 0.18))
    dxDrawText("Inventario: " .. cantidadDisponible,
        infoX + math.floor(7*s), b1y, infoX + b1w, b1y + math.floor(22*s),
        ac(68, 195, 82, fa), 1, fSub, "left", "center")

    local b2y = b1y + math.floor(28*s)
    local b2w = math.floor(154*s)
    rr(infoX, b2y, b2w, math.floor(22*s), math.floor(5*s), ac(30, 138, 228, fa * 0.18))
    dxDrawText("Tienda: " .. stockTienda,
        infoX + math.floor(7*s), b2y, infoX + b2w, b2y + math.floor(22*s),
        ac(30, 138, 228, fa), 1, fSub, "left", "center")

    local p1y = b2y + math.floor(30*s)
    dxDrawText("$2.200.000 / u  venta (sucio)",
        infoX, p1y, infoX + INFO_W, p1y + math.floor(16*s),
        ac(190, 140, 70, fa * 0.95), 1, fSub, "left", "center")
    dxDrawText("$2.800.000 / u  compra (limpio o sucio)",
        infoX, p1y + math.floor(18*s), infoX + INFO_W, p1y + math.floor(34*s),
        ac(30, 138, 228, fa * 0.85), 1, fSub, "left", "center")

    dxDrawRectangle(PX + PAD_X, div1Y, PW - PAD_X * 2, 1, ac(38, 52, 74, fa))

    dxDrawText("CANTIDAD",
        PX + PAD_X, qLblY, PX + PW - PAD_X, qLblY + math.floor(14*s),
        ac(108, 128, 158, fa), 1, fSub, "left", "center")

    local maxSel = math.max(0, cantidadDisponible, stockTienda)
    for i, q in ipairs(allBtns) do
        local bx  = PX + QTY_OX + (i - 1) * (BTN_W + BTN_GAP)
        local hov = isIn(bx, qBtnY, BTN_W, BTN_H, mx, my)
        local sel
        if q == "Todos" then
            sel = cantidadSeleccionada == maxSel and maxSel > 0
        else
            sel = cantidadSeleccionada == math.min(q, maxSel) and q <= maxSel
        end

        if sel then
            rr(bx, qBtnY, BTN_W, BTN_H, math.floor(8*s), ac(68, 195, 82, fa))
        else
            rr(bx,   qBtnY,   BTN_W,   BTN_H,   math.floor(8*s),
                hov and ac(68, 195, 82, fa * 0.35) or ac(38, 52, 74, fa * 0.85))
            rr(bx+1, qBtnY+1, BTN_W-2, BTN_H-2, math.floor(7*s), ac(18, 26, 42, fa))
        end

        local label = q == "Todos" and "Todos" or tostring(q)
        local tc    = sel  and ac(8, 14, 22, fa)
                    or (hov and ac(68, 195, 82, fa)
                    or ac(142, 160, 188, fa))
        dxDrawText(label, bx, qBtnY, bx + BTN_W, qBtnY + BTN_H,
            tc, 1, fBody, "center", "center")
    end

    dxDrawRectangle(PX + PAD_X, div2Y, PW - PAD_X * 2, 1, ac(38, 52, 74, fa))

    local canSell = cantidadDisponible >= 1
    local canBuy  = stockTienda >= 1
    local aVend   = math.min(cantidadSeleccionada, cantidadDisponible)
    local aComp   = math.min(cantidadSeleccionada, stockTienda)

    local hSell  = isIn(sellX, actY, ACT_W, ACT_H, mx, my)
    local sellBg = not canSell and ac(18, 26, 42, fa)
                   or (hSell and ac(85, 218, 96, fa) or ac(58, 182, 72, fa))
    rr(sellX, actY, ACT_W, ACT_H, ACT_BR, sellBg)
    dxDrawText("VENDER",
        sellX, actY, sellX + ACT_W, actY + math.floor(ACT_H * 0.55),
        canSell and ac(8, 14, 22, fa) or ac(62, 78, 100, fa),
        1, fMed, "center", "center")
    dxDrawText(canSell and (aVend .. " × $2.000.000") or "Sin porros",
        sellX, actY + math.floor(ACT_H * 0.50), sellX + ACT_W, actY + ACT_H,
        canSell and ac(8, 14, 22, fa * 0.72) or ac(48, 62, 82, fa),
        1, fSub, "center", "center")

    -- 🔥 BOTONES COMPRAR: divididos en LIMPIO / SUCIO
    local costoCompra  = aComp * 2500000
    local canBuyClean  = canBuy and saldoLimpio >= costoCompra
    local canBuyDirty  = canBuy and saldoSucio  >= costoCompra

    local hBuyCl = isIn(buyClX, actY, BUY_HALF_W, ACT_H, mx, my)
    local buyClBg = not canBuyClean and ac(18, 26, 42, fa)
                   or (hBuyCl and ac(50, 158, 255, fa) or ac(28, 138, 228, fa))
    rr(buyClX, actY, BUY_HALF_W, ACT_H, ACT_BR, buyClBg)
    dxDrawText("COMPRAR",
        buyClX, actY, buyClX + BUY_HALF_W, actY + math.floor(ACT_H * 0.42),
        canBuyClean and ac(230, 240, 255, fa) or ac(62, 78, 100, fa),
        1, fSub, "center", "center")
    dxDrawText("LIMPIO",
        buyClX, actY + math.floor(ACT_H * 0.38), buyClX + BUY_HALF_W, actY + math.floor(ACT_H * 0.68),
        canBuyClean and ac(230, 240, 255, fa) or ac(62, 78, 100, fa),
        1, fBody, "center", "center")
    dxDrawText(canBuy and (aComp .. " × $2.8M") or "Sin stock",
        buyClX, actY + math.floor(ACT_H * 0.65), buyClX + BUY_HALF_W, actY + ACT_H,
        canBuyClean and ac(198, 220, 255, fa * 0.78) or ac(48, 62, 82, fa),
        1, fSub, "center", "center")

    local hBuyDt = isIn(buyDtX, actY, BUY_HALF_W, ACT_H, mx, my)
    local buyDtBg = not canBuyDirty and ac(18, 26, 42, fa)
                   or (hBuyDt and ac(190, 130, 60, fa) or ac(160, 100, 40, fa))
    rr(buyDtX, actY, BUY_HALF_W, ACT_H, ACT_BR, buyDtBg)
    dxDrawText("COMPRAR",
        buyDtX, actY, buyDtX + BUY_HALF_W, actY + math.floor(ACT_H * 0.42),
        canBuyDirty and ac(245, 230, 200, fa) or ac(62, 78, 100, fa),
        1, fSub, "center", "center")
    dxDrawText("SUCIO",
        buyDtX, actY + math.floor(ACT_H * 0.38), buyDtX + BUY_HALF_W, actY + math.floor(ACT_H * 0.68),
        canBuyDirty and ac(255, 240, 210, fa) or ac(62, 78, 100, fa),
        1, fBody, "center", "center")
    dxDrawText(canBuy and (aComp .. " × $2.8M") or "Sin stock",
        buyDtX, actY + math.floor(ACT_H * 0.65), buyDtX + BUY_HALF_W, actY + ACT_H,
        canBuyDirty and ac(245, 220, 190, fa * 0.82) or ac(48, 62, 82, fa),
        1, fSub, "center", "center")

    if barY + math.floor(30*s) <= py + PH - math.floor(8*s) then
        local barX = PX + PAD_X
        local barW = PW - PAD_X * 2
        local colW = math.floor((barW - math.floor(8*s)) / 2)

        local function fmtCash(n)
            local txt = tostring(math.floor(n))
            local out, count = {}, 0
            for i = #txt, 1, -1 do
                table.insert(out, 1, txt:sub(i, i))
                count = count + 1
                if count % 3 == 0 and i > 1 then table.insert(out, 1, ".") end
            end
            return "$" .. table.concat(out)
        end

        -- Caja: dinero limpio
        rr(barX, barY, colW, math.floor(28*s), math.floor(6*s), ac(28, 138, 228, fa * 0.18))
        dxDrawText("LIMPIO",
            barX + math.floor(8*s), barY, barX + colW - math.floor(8*s), barY + math.floor(14*s),
            ac(30, 138, 228, fa), 1, fSub, "left", "top")
        dxDrawText(fmtCash(saldoLimpio),
            barX + math.floor(8*s), barY + math.floor(12*s),
            barX + colW - math.floor(8*s), barY + math.floor(28*s),
            ac(230, 240, 255, fa), 1, fBody, "right", "top")

        -- Caja: dinero sucio
        local dx2 = barX + colW + math.floor(8*s)
        rr(dx2, barY, colW, math.floor(28*s), math.floor(6*s), ac(190, 130, 60, fa * 0.20))
        dxDrawText("SUCIO",
            dx2 + math.floor(8*s), barY, dx2 + colW - math.floor(8*s), barY + math.floor(14*s),
            ac(210, 150, 80, fa), 1, fSub, "left", "top")
        dxDrawText(fmtCash(saldoSucio),
            dx2 + math.floor(8*s), barY + math.floor(12*s),
            dx2 + colW - math.floor(8*s), barY + math.floor(28*s),
            ac(255, 235, 200, fa), 1, fBody, "right", "top")
    end
end

bindKey("backspace", "down", function()
    if visible then
        visible = false
        showCursor(false)
    end
end)

addEventHandler("onClientClick", root, function(button, state, mx, my)
    if not visible or animState ~= "opened" then return end
    if button ~= "left" or state ~= "down" then return end

    local maxSel  = math.max(0, cantidadDisponible, stockTienda)
    local qBtnY   = PY + QBTN_OY
    local actY    = PY + ACT_OY
    local closeY  = PY + CLOSE_OY
    local closeX  = PX + CLOSE_OX
    local sellX   = PX + SELL_OX
    local buyX    = PX + BUY_OX

    for i, q in ipairs(allBtns) do
        local bx = PX + QTY_OX + (i - 1) * (BTN_W + BTN_GAP)
        if isIn(bx, qBtnY, BTN_W, BTN_H, mx, my) then
            if q == "Todos" then
                cantidadSeleccionada = maxSel
            else
                cantidadSeleccionada = math.min(q, maxSel)
            end
            return
        end
    end

    if isIn(closeX, closeY, CLOSE_SZ, CLOSE_SZ, mx, my) then
        visible = false
        showCursor(false)
        return
    end

    if isIn(sellX, actY, ACT_W, ACT_H, mx, my) then
        local aVend = math.min(cantidadSeleccionada, cantidadDisponible)
        if aVend >= 1 then
            visible = false
            showCursor(false)
            triggerServerEvent("vender_item_18", localPlayer, aVend)
        end
        return
    end

    local buyClX = PX + BUY_CLEAN_OX
    local buyDtX = PX + BUY_DIRTY_OX
    if isIn(buyClX, actY, BUY_HALF_W, ACT_H, mx, my) then
        local aComp = math.min(cantidadSeleccionada, stockTienda)
        local costo = aComp * 2500000
        if aComp >= 1 then
            if saldoLimpio < costo then
                exports["crp_notify"]:AddInfo(localPlayer, "Error",
                    "No tienes suficiente dinero limpio para esta compra.")
                return
            end
            visible = false
            showCursor(false)
            triggerServerEvent("comprar_item_18", localPlayer, aComp, "clean")
        end
        return
    end

    if isIn(buyDtX, actY, BUY_HALF_W, ACT_H, mx, my) then
        local aComp = math.min(cantidadSeleccionada, stockTienda)
        local costo = aComp * 2500000
        if aComp >= 1 then
            if saldoSucio < costo then
                exports["crp_notify"]:AddInfo(localPlayer, "Error",
                    "No tienes suficiente dinero sucio para esta compra.")
                return
            end
            visible = false
            showCursor(false)
            triggerServerEvent("comprar_item_18", localPlayer, aComp, "dirty")
        end
        return
    end
end)

local renderAttached = false
local nearMarket     = false
local CHECK_INTERVAL = 600

local function needsRender()
    return visible or nearMarket
end

local function updateNearMarket()
    local px, py, pz = getElementPosition(localPlayer)
    nearMarket = getDistanceBetweenPoints3D(px, py, pz,
        MARKET_POS[1], MARKET_POS[2], MARKET_POS[3]) <= RENDER_RANGE
    if nearMarket and not textureCircle then
        textureCircle = dxCreateTexture("assets/images/circle.png", "argb", true, "wrap")
    elseif not nearMarket and textureCircle and isElement(textureCircle) then
        destroyElement(textureCircle)
        textureCircle = nil
    end
end

local function doRender()
    if visible then
        renderPanel()
        return
    end
    if not nearMarket then return end

    local px, py, pz = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints3D(px, py, pz,
        MARKET_POS[1], MARKET_POS[2], MARKET_POS[3])
    if dist > RENDER_RANGE then return end

    local now  = getTickCount()
    local time = now / 600
    local wx, wy, wz = MARKET_POS[1], MARKET_POS[2], MARKET_POS[3]

    if dist <= ICON_RANGE then
        local bounce = math.sin(time) * 0.25
        local scrX, scrY = getScreenFromWorldPosition(wx, wy, wz + 1.2 + bounce)
        if scrX and scrY then
            if textureCircle and isElement(textureCircle) and dist <= CIRCLE_RANGE then
                local radius = 0.9
                local color  = tocolor(100, 100, 255, 200)
                local angle  = time * 0.8
                local c, ss  = math.cos(angle), math.sin(angle)
                local x1, y1 = wx - radius*c + radius*ss, wy - radius*ss - radius*c
                local x2, y2 = wx + radius*c + radius*ss, wy + radius*ss - radius*c
                local x3, y3 = wx - radius*c - radius*ss, wy - radius*ss + radius*c
                local x4, y4 = wx + radius*c - radius*ss, wy + radius*ss + radius*c
                dxDrawMaterialPrimitive3D("trianglestrip", textureCircle, "postfx",
                    {x1, y1, wz+0.02, color, 0, 0}, {x2, y2, wz+0.02, color, 1, 0},
                    {x3, y3, wz+0.02, color, 0, 1}, {x4, y4, wz+0.02, color, 1, 1})
            end
            dxDrawImage(scrX - ICON_SIZE/2, scrY - ICON_SIZE/2, ICON_SIZE, ICON_SIZE,
                "assets/images/shop.png", 0, 0, 0, tocolor(100, 100, 255, 230))
        end
    end
end

local function onRender()
    doRender()
    if not needsRender() and renderAttached then
        removeEventHandler("onClientRender", root, onRender)
        renderAttached = false
    end
end

updateNearMarket()
setTimer(function()
    updateNearMarket()
    if needsRender() and not renderAttached then
        addEventHandler("onClientRender", root, onRender)
        renderAttached = true
    end
end, CHECK_INTERVAL, 0)

addEvent("cr_venderMaterial:abrirPanel", true)
addEventHandler("cr_venderMaterial:abrirPanel", root, function(cantidad, stock, clean, dirty)
    cantidadDisponible   = tonumber(cantidad) or 0
    stockTienda          = tonumber(stock)    or 0
    saldoLimpio          = tonumber(clean)    or 0
    saldoSucio           = tonumber(dirty)    or 0
    local maxSel = math.max(0, cantidadDisponible, stockTienda)
    cantidadSeleccionada = math.min(1, maxSel)
    visible     = true
    anim        = 0
    animState   = "fadeIn"
    showCursor(true)
    if not renderAttached then
        addEventHandler("onClientRender", root, onRender)
        renderAttached = true
    end
end)