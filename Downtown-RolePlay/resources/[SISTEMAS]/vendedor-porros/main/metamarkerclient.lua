local visible = false

local MARKET_POS = {315.888671875, -1333.5732421875, 14.463705062866}
local RENDER_RANGE = 35
local CIRCLE_RANGE = 18
local ICON_RANGE = 25
local ICON_SIZE = 32

local textureCircle = nil

local sx, sy = guiGetScreenSize()
local s = math.max(0.80, math.min(1.20, math.min(sx / 1366, sy / 768)))

local fSub = "default-bold"
local fBody = "default-bold"
local fMed = "default-bold"
local fTitle = "default-bold"

local PW = math.floor(590 * s)
local PH = math.floor(452 * s)
local PX = math.floor((sx - PW) / 2)
local PY = math.floor((sy - PH) / 2)
local PR = math.floor(14 * s)

local HEADER_H = math.floor(66 * s)
local PAD_X = math.floor(24 * s)
local ICON_SZ = math.floor(78 * s)
local ICON_OX = PAD_X
local ICON_OY = HEADER_H + math.floor(14 * s)
local INFO_OX = ICON_OX + ICON_SZ + math.floor(18 * s)
local INFO_W = PW - PAD_X - INFO_OX

local CLOSE_SZ = math.floor(32 * s)
local CLOSE_OX = PW - CLOSE_SZ - math.floor(16 * s)
local CLOSE_OY = math.floor(17 * s)

local BTN_W = math.floor(72 * s)
local BTN_H = math.floor(36 * s)
local BTN_GAP = math.floor(8 * s)
local allBtns = {1, 5, 10, 25, "Todos"}
local TOT_BTN_W = #allBtns * BTN_W + (#allBtns - 1) * BTN_GAP
local QTY_OX = math.floor((PW - TOT_BTN_W) / 2)

local DIV1_OY = HEADER_H + math.floor(150 * s)
local QLBL_OY = DIV1_OY + math.floor(12 * s)
local QBTN_OY = QLBL_OY + math.floor(20 * s)
local DIV2_OY = QBTN_OY + BTN_H + math.floor(12 * s)
local ACT_OY = DIV2_OY + math.floor(12 * s)
local ACT_H = math.floor(54 * s)
local ACT_BR = math.floor(10 * s)
local ACT_W = math.floor((PW - PAD_X * 2 - math.floor(10 * s)) / 2)
local SELL_OX = PAD_X
local BUY_OX = SELL_OX + ACT_W + math.floor(10 * s)
-- Sub-botones de compra (limpio / sucio) dentro del area del antiguo COMPRAR
local BUY_GAP = math.floor(6 * s)
local BUY_HALF_W = math.floor((ACT_W - BUY_GAP) / 2)
local BUY_CLEAN_OX = BUY_OX
local BUY_DIRTY_OX = BUY_OX + BUY_HALF_W + BUY_GAP
local BAR_OY = ACT_OY + ACT_H + math.floor(14 * s)
local BAR_H = math.floor(6 * s)
local SLIDE = math.floor(22 * s)

local anim = 0
local animState = "none"
local animSpeed = 0.09

local cantidadDisponible = 0
local stockTienda = 0
local cantidadSeleccionada = 1
local priceSell = 2500000
local priceBuy = 3500000
local saldoLimpio = 0
local saldoSucio  = 0

local function ac(r, g, b, a)
    return tocolor(r, g, b, math.min(255, math.max(0, math.floor(a))))
end

local function rr(x, y, w, h, r, color)
    if r <= 0 then dxDrawRectangle(x, y, w, h, color); return end
    r = math.min(r, math.floor(w * 0.48), math.floor(h * 0.48))
    dxDrawRectangle(x + r, y, w - r * 2, h, color)
    dxDrawRectangle(x, y + r, r, h - r * 2, color)
    dxDrawRectangle(x + w - r, y + r, r, h - r * 2, color)
    dxDrawCircle(x + r, y + r, r, 180, 270, color, color, 12)
    dxDrawCircle(x + w - r, y + r, r, 270, 360, color, color, 12)
    dxDrawCircle(x + r, y + h - r, r, 90, 180, color, color, 12)
    dxDrawCircle(x + w - r, y + h - r, r, 0, 90, color, color, 12)
end

local function isIn(ax, ay, aw, ah, mx, my)
    return mx and my and mx >= ax and mx <= ax + aw and my >= ay and my <= ay + ah
end

local function easeOutCubic(t)
    return 1 - (1 - t) ^ 3
end

local function fmtMoney(v)
    local sMoney = tostring(math.floor(tonumber(v) or 0))
    local parts = {}
    for i = #sMoney, 1, -3 do
        table.insert(parts, 1, sMoney:sub(math.max(1, i - 2), i))
    end
    return "$" .. table.concat(parts, ".")
end

local function renderPanel()
    if not visible then return end

    if animState == "fadeIn" then
        anim = math.min(anim + animSpeed, 1)
        if anim >= 1 then animState = "opened" end
    end

    local ea = easeOutCubic(anim)
    local fa = ea * 255
    local oa = ea * 188
    local slide = math.floor((1 - ea) * SLIDE)
    local py = PY + slide

    local mx, my
    local cx, cy = getCursorPosition()
    if cx and cy then mx, my = cx * sx, cy * sy end

    local iconY = py + ICON_OY
    local closeY = py + CLOSE_OY
    local div1Y = py + DIV1_OY
    local qLblY = py + QLBL_OY
    local qBtnY = py + QBTN_OY
    local div2Y = py + DIV2_OY
    local actY = py + ACT_OY
    local barY = py + BAR_OY
    local infoX = PX + INFO_OX
    local iconX = PX + ICON_OX
    local closeX = PX + CLOSE_OX
    local sellX = PX + SELL_OX
    local buyX = PX + BUY_OX
    local buyClX = PX + BUY_CLEAN_OX
    local buyDtX = PX + BUY_DIRTY_OX

    dxDrawRectangle(0, 0, sx, sy, ac(0, 0, 0, oa))
    dxDrawRectangle(PX + 6, py + 10, PW, PH, ac(0, 0, 0, fa * 0.38))

    rr(PX, py, PW, PH, PR, ac(11, 14, 20, fa))
    rr(PX, py, PW, PH, PR, ac(255, 255, 255, fa * 0.16))
    rr(PX + 1, py + 1, PW - 2, PH - 2, PR - 1, ac(11, 14, 20, fa))

    rr(PX, py, PW, HEADER_H, PR, ac(20, 24, 33, fa))
    dxDrawRectangle(PX, py + HEADER_H - PR, PW, PR, ac(20, 24, 33, fa))

    dxDrawRectangle(PX, py + HEADER_H, PW, 1, ac(255, 255, 255, fa * 0.35))

    dxDrawCircle(PX + math.floor(26 * s), py + math.floor(33 * s), math.floor(7 * s), 0, 360, ac(238, 242, 250, fa), ac(180, 188, 204, fa), 14)

    dxDrawText("VENDEDOR DE METANFETAMINA",
        PX + math.floor(44 * s), py + math.floor(13 * s),
        PX + CLOSE_OX - math.floor(4 * s), py + math.floor(40 * s),
        ac(235, 241, 255, fa), 1, fTitle, "left", "center")

    dxDrawText("Distribucion premium  •  Downtown LS",
        PX + math.floor(44 * s), py + math.floor(40 * s),
        PX + CLOSE_OX - math.floor(4 * s), py + HEADER_H - math.floor(5 * s),
        ac(197, 210, 232, fa), 1, fSub, "left", "center")

    local hClose = isIn(closeX, closeY, CLOSE_SZ, CLOSE_SZ, mx, my)
    rr(closeX, closeY, CLOSE_SZ, CLOSE_SZ, math.floor(8 * s),
        hClose and ac(205, 52, 52, fa) or ac(40, 48, 66, fa))
    dxDrawText("x", closeX, closeY, closeX + CLOSE_SZ, closeY + CLOSE_SZ,
        ac(230, 240, 255, fa), 1, fTitle, "center", "center")

    rr(iconX - math.floor(4 * s), iconY - math.floor(4 * s),
        ICON_SZ + math.floor(8 * s), ICON_SZ + math.floor(8 * s),
        math.floor(10 * s), ac(18, 24, 36, fa))
    dxDrawImage(iconX, iconY, ICON_SZ, ICON_SZ, "assets/images/151.png", 0, 0, 0, ac(255, 255, 255, fa))

    dxDrawText("Metanfetamina",
        infoX, iconY, infoX + INFO_W, iconY + math.floor(22 * s),
        ac(235, 241, 255, fa), 1, fMed, "left", "center")

    local b1y = iconY + math.floor(28 * s)
    local b1w = math.floor(154 * s)
    rr(infoX, b1y, b1w, math.floor(22 * s), math.floor(5 * s), ac(248, 252, 255, fa * 0.14))
    dxDrawText("Inventario: " .. cantidadDisponible,
        infoX + math.floor(7 * s), b1y, infoX + b1w, b1y + math.floor(22 * s),
        ac(238, 242, 250, fa), 1, fSub, "left", "center")

    local b2y = b1y + math.floor(28 * s)
    local b2w = math.floor(154 * s)
    rr(infoX, b2y, b2w, math.floor(22 * s), math.floor(5 * s), ac(210, 220, 240, fa * 0.12))
    dxDrawText("Tienda: " .. stockTienda,
        infoX + math.floor(7 * s), b2y, infoX + b2w, b2y + math.floor(22 * s),
        ac(210, 220, 240, fa), 1, fSub, "left", "center")

    local p1y = b2y + math.floor(30 * s)
    dxDrawText(fmtMoney(priceSell) .. " / u  venta (sucio)",
        infoX, p1y, infoX + INFO_W, p1y + math.floor(16 * s),
        ac(228, 196, 140, fa * 0.95), 1, fSub, "left", "center")
    dxDrawText(fmtMoney(priceBuy) .. " / u  compra (limpio o sucio)",
        infoX, p1y + math.floor(18 * s), infoX + INFO_W, p1y + math.floor(34 * s),
        ac(198, 210, 232, fa * 0.92), 1, fSub, "left", "center")

    dxDrawRectangle(PX + PAD_X, div1Y, PW - PAD_X * 2, 1, ac(58, 70, 92, fa))

    dxDrawText("CANTIDAD",
        PX + PAD_X, qLblY, PX + PW - PAD_X, qLblY + math.floor(14 * s),
        ac(148, 166, 196, fa), 1, fSub, "left", "center")

    local maxSel = math.max(0, cantidadDisponible, stockTienda)
    for i, q in ipairs(allBtns) do
        local bx = PX + QTY_OX + (i - 1) * (BTN_W + BTN_GAP)
        local hov = isIn(bx, qBtnY, BTN_W, BTN_H, mx, my)
        local sel
        if q == "Todos" then
            sel = cantidadSeleccionada == maxSel and maxSel > 0
        else
            sel = cantidadSeleccionada == math.min(q, maxSel) and q <= maxSel
        end

        if sel then
            rr(bx, qBtnY, BTN_W, BTN_H, math.floor(8 * s), ac(238, 242, 250, fa))
        else
            rr(bx, qBtnY, BTN_W, BTN_H, math.floor(8 * s), hov and ac(238, 242, 250, fa * 0.30) or ac(46, 58, 78, fa * 0.85))
            rr(bx + 1, qBtnY + 1, BTN_W - 2, BTN_H - 2, math.floor(7 * s), ac(18, 24, 36, fa))
        end

        local label = q == "Todos" and "Todos" or tostring(q)
        local tc = sel and ac(8, 14, 22, fa)
            or (hov and ac(238, 242, 250, fa) or ac(158, 176, 204, fa))
        dxDrawText(label, bx, qBtnY, bx + BTN_W, qBtnY + BTN_H, tc, 1, fBody, "center", "center")
    end

    dxDrawRectangle(PX + PAD_X, div2Y, PW - PAD_X * 2, 1, ac(58, 70, 92, fa))

    local canSell = cantidadDisponible >= 1
    local canBuy = stockTienda >= 1
    local toSell = math.min(cantidadSeleccionada, cantidadDisponible)
    local toBuy = math.min(cantidadSeleccionada, stockTienda)

    local hSell = isIn(sellX, actY, ACT_W, ACT_H, mx, my)
    local sellBg = not canSell and ac(18, 26, 42, fa)
        or (hSell and ac(242, 246, 255, fa) or ac(214, 224, 240, fa))
    rr(sellX, actY, ACT_W, ACT_H, ACT_BR, sellBg)
    dxDrawText("VENDER",
        sellX, actY, sellX + ACT_W, actY + math.floor(ACT_H * 0.55),
        canSell and ac(10, 18, 30, fa) or ac(70, 82, 102, fa),
        1, fMed, "center", "center")
    dxDrawText(canSell and (toSell .. " x " .. fmtMoney(priceSell)) or "Sin meta",
        sellX, actY + math.floor(ACT_H * 0.50), sellX + ACT_W, actY + ACT_H,
        canSell and ac(20, 28, 40, fa * 0.75) or ac(48, 62, 82, fa),
        1, fSub, "center", "center")

    -- 🔥 BOTONES COMPRAR: divididos en LIMPIO / SUCIO
    local costoCompra = toBuy * priceBuy
    local canBuyClean = canBuy and saldoLimpio >= costoCompra
    local canBuyDirty = canBuy and saldoSucio  >= costoCompra

    local hBuyCl = isIn(buyClX, actY, BUY_HALF_W, ACT_H, mx, my)
    local buyClBg = not canBuyClean and ac(18, 26, 42, fa)
        or (hBuyCl and ac(210, 224, 248, fa) or ac(188, 205, 232, fa))
    rr(buyClX, actY, BUY_HALF_W, ACT_H, ACT_BR, buyClBg)
    dxDrawText("COMPRAR",
        buyClX, actY, buyClX + BUY_HALF_W, actY + math.floor(ACT_H * 0.42),
        canBuyClean and ac(10, 18, 30, fa) or ac(70, 82, 102, fa),
        1, fSub, "center", "center")
    dxDrawText("LIMPIO",
        buyClX, actY + math.floor(ACT_H * 0.38), buyClX + BUY_HALF_W, actY + math.floor(ACT_H * 0.68),
        canBuyClean and ac(10, 18, 30, fa) or ac(70, 82, 102, fa),
        1, fBody, "center", "center")
    dxDrawText(canBuy and (toBuy .. " x " .. fmtMoney(priceBuy)) or "Sin stock",
        buyClX, actY + math.floor(ACT_H * 0.65), buyClX + BUY_HALF_W, actY + ACT_H,
        canBuyClean and ac(20, 28, 40, fa * 0.78) or ac(48, 62, 82, fa),
        1, fSub, "center", "center")

    local hBuyDt = isIn(buyDtX, actY, BUY_HALF_W, ACT_H, mx, my)
    local buyDtBg = not canBuyDirty and ac(18, 26, 42, fa)
        or (hBuyDt and ac(200, 145, 70, fa) or ac(170, 110, 50, fa))
    rr(buyDtX, actY, BUY_HALF_W, ACT_H, ACT_BR, buyDtBg)
    dxDrawText("COMPRAR",
        buyDtX, actY, buyDtX + BUY_HALF_W, actY + math.floor(ACT_H * 0.42),
        canBuyDirty and ac(252, 240, 215, fa) or ac(70, 82, 102, fa),
        1, fSub, "center", "center")
    dxDrawText("SUCIO",
        buyDtX, actY + math.floor(ACT_H * 0.38), buyDtX + BUY_HALF_W, actY + math.floor(ACT_H * 0.68),
        canBuyDirty and ac(255, 245, 220, fa) or ac(70, 82, 102, fa),
        1, fBody, "center", "center")
    dxDrawText(canBuy and (toBuy .. " x " .. fmtMoney(priceBuy)) or "Sin stock",
        buyDtX, actY + math.floor(ACT_H * 0.65), buyDtX + BUY_HALF_W, actY + ACT_H,
        canBuyDirty and ac(252, 230, 198, fa * 0.85) or ac(48, 62, 82, fa),
        1, fSub, "center", "center")

    if barY + math.floor(30 * s) <= py + PH - math.floor(8 * s) then
        local barX = PX + PAD_X
        local barW = PW - PAD_X * 2
        local colW = math.floor((barW - math.floor(8 * s)) / 2)

        -- Caja: dinero limpio
        rr(barX, barY, colW, math.floor(28 * s), math.floor(6 * s), ac(210, 222, 248, fa * 0.16))
        dxDrawText("LIMPIO",
            barX + math.floor(8 * s), barY, barX + colW - math.floor(8 * s), barY + math.floor(14 * s),
            ac(198, 212, 236, fa), 1, fSub, "left", "top")
        dxDrawText(fmtMoney(saldoLimpio),
            barX + math.floor(8 * s), barY + math.floor(12 * s),
            barX + colW - math.floor(8 * s), barY + math.floor(28 * s),
            ac(238, 246, 255, fa), 1, fBody, "right", "top")

        -- Caja: dinero sucio
        local dx2 = barX + colW + math.floor(8 * s)
        rr(dx2, barY, colW, math.floor(28 * s), math.floor(6 * s), ac(190, 130, 60, fa * 0.20))
        dxDrawText("SUCIO",
            dx2 + math.floor(8 * s), barY, dx2 + colW - math.floor(8 * s), barY + math.floor(14 * s),
            ac(220, 158, 84, fa), 1, fSub, "left", "top")
        dxDrawText(fmtMoney(saldoSucio),
            dx2 + math.floor(8 * s), barY + math.floor(12 * s),
            dx2 + colW - math.floor(8 * s), barY + math.floor(28 * s),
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

    local maxSel = math.max(0, cantidadDisponible, stockTienda)
    local qBtnY = PY + QBTN_OY
    local actY = PY + ACT_OY
    local closeY = PY + CLOSE_OY
    local closeX = PX + CLOSE_OX
    local sellX = PX + SELL_OX
    local buyX = PX + BUY_OX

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
        local amount = math.min(cantidadSeleccionada, cantidadDisponible)
        if amount >= 1 then
            visible = false
            showCursor(false)
            triggerServerEvent("methMarket:sell", localPlayer, amount)
        end
        return
    end

    local buyClX = PX + BUY_CLEAN_OX
    local buyDtX = PX + BUY_DIRTY_OX
    if isIn(buyClX, actY, BUY_HALF_W, ACT_H, mx, my) then
        local amount = math.min(cantidadSeleccionada, stockTienda)
        local costo = amount * priceBuy
        if amount >= 1 then
            if saldoLimpio < costo then
                exports["crp_notify"]:AddInfo(localPlayer, "Error",
                    "No tienes suficiente dinero limpio para esta compra.")
                return
            end
            visible = false
            showCursor(false)
            triggerServerEvent("methMarket:buy", localPlayer, amount, "clean")
        end
        return
    end

    if isIn(buyDtX, actY, BUY_HALF_W, ACT_H, mx, my) then
        local amount = math.min(cantidadSeleccionada, stockTienda)
        local costo = amount * priceBuy
        if amount >= 1 then
            if saldoSucio < costo then
                exports["crp_notify"]:AddInfo(localPlayer, "Error",
                    "No tienes suficiente dinero sucio para esta compra.")
                return
            end
            visible = false
            showCursor(false)
            triggerServerEvent("methMarket:buy", localPlayer, amount, "dirty")
        end
        return
    end
end)

local renderAttached = false
local nearMarket = false
local CHECK_INTERVAL = 600

local function needsRender()
    return visible or nearMarket
end

local function updateNearMarket()
    local px, py, pz = getElementPosition(localPlayer)
    nearMarket = getDistanceBetweenPoints3D(px, py, pz, MARKET_POS[1], MARKET_POS[2], MARKET_POS[3]) <= RENDER_RANGE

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
    local dist = getDistanceBetweenPoints3D(px, py, pz, MARKET_POS[1], MARKET_POS[2], MARKET_POS[3])
    if dist > RENDER_RANGE then return end

    local now = getTickCount()
    local time = now / 600
    local wx, wy, wz = MARKET_POS[1], MARKET_POS[2], MARKET_POS[3]

    if dist <= ICON_RANGE then
        local bounce = math.sin(time) * 0.25
        local scrX, scrY = getScreenFromWorldPosition(wx, wy, wz + 1.2 + bounce)
        if scrX and scrY then
            if textureCircle and isElement(textureCircle) and dist <= CIRCLE_RANGE then
                local radius = 0.9
                local color = tocolor(240, 245, 255, 190)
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
            dxDrawImage(scrX - ICON_SIZE / 2, scrY - ICON_SIZE / 2, ICON_SIZE, ICON_SIZE,
                "assets/images/shop.png", 0, 0, 0, tocolor(240, 245, 255, 230))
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

addEvent("methMarket:openPanel", true)
addEventHandler("methMarket:openPanel", root, function(cantidad, stock, serverSell, serverBuy, clean, dirty)
    cantidadDisponible = tonumber(cantidad) or 0
    stockTienda = tonumber(stock) or 0
    priceSell = tonumber(serverSell) or priceSell
    priceBuy = tonumber(serverBuy) or priceBuy
    saldoLimpio = tonumber(clean) or 0
    saldoSucio  = tonumber(dirty) or 0

    local maxSel = math.max(0, cantidadDisponible, stockTienda)
    cantidadSeleccionada = math.min(1, maxSel)

    visible = true
    anim = 0
    animState = "fadeIn"
    showCursor(true)

    if not renderAttached then
        addEventHandler("onClientRender", root, onRender)
        renderAttached = true
    end
end)
