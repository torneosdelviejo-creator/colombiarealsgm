--[[
    shop_panel_c.lua
    Tienda en el sistema visual de Colombia Reals.
    Lienzo 1920x1080 con escala uniforme, placas con corte
    arriba-derecha y abajo-izquierda, rojo solo de acento
    y verde solo en precio y compra.
]]

local screenW, screenH = guiGetScreenSize()

local DW, DH = 1180, 680

local function panelScreen()
    local sw, sh = guiGetScreenSize()
    screenW, screenH = sw, sh
    local s = math.min(sw / 1920, sh / 1080)
    if s < 0.01 then s = 0.01 end
    local ox = (sw - 1920 * s) / 2
    local oy = (sh - 1080 * s) / 2
    local x = ox + (1920 - DW) * s * 0.5
    local y = oy + (1080 - DH) * s * 0.5
    return x, y, s
end

local function S(n)
    local _, _, s = panelScreen()
    return n * s
end

local function fontPx(n)
    return math.max(9, math.floor(n * select(3, panelScreen()) + 0.5))
end

----------------------------------------------------------------------
-- FUENTES (SF Pro). Fallback a internas si fallan.
----------------------------------------------------------------------
local fontDisplay = "default-bold"
local fontPrice   = "default-bold"
local fontTitle   = "default-bold"
local fontBold    = "default-bold"
local fontSmall   = "default"
local fontHeavy   = "default-bold"

local fontsReady = false
local function loadShopFonts()
    if fontsReady then return end
    local display = dxCreateFont("fonts/sfprodisplay-bold.ttf", fontPx(18), false, "cleartype")
    local price   = dxCreateFont("fonts/sfprodisplay-bold.ttf", fontPx(15), false, "cleartype")
    local title   = dxCreateFont("fonts/sfprodisplay-bold.ttf", fontPx(13), false, "cleartype")
    local bold    = dxCreateFont("fonts/sfprodisplay-bold.ttf", fontPx(12), false, "cleartype")
    local heavy   = dxCreateFont("fonts/sfprodisplay-bold.ttf", fontPx(12), false, "cleartype")
    local light   = dxCreateFont("fonts/sfprodisplaylight.otf",  fontPx(11), false, "cleartype")
    if display and isElement(display) then fontDisplay = display end
    if price   and isElement(price)   then fontPrice   = price   end
    if title   and isElement(title)   then fontTitle   = title   end
    if bold    and isElement(bold)    then fontBold    = bold    end
    if heavy   and isElement(heavy)   then fontHeavy   = heavy   end
    if light   and isElement(light)   then fontSmall   = light   end
    fontsReady = true
end

----------------------------------------------------------------------
-- PALETA
----------------------------------------------------------------------
local COL = {
    text    = { 244, 241, 236 },
    textDim = { 155, 152, 148 },
    dim     = { 125, 123, 119 },
    accent  = { 239, 28, 49 },
    green   = { 34, 219, 119 },
    line    = { 74, 23, 34 },
}

local plates = {}
local PLATE_NAMES = {
    "panel", "field", "row", "row_hot", "cart", "dock",
    "btn_add", "btn_agregar", "btn_ghost", "btn_ghost_hot",
    "btn_buy", "btn_half", "btn_wide", "btn_wide_hot",
    "badge", "close", "close_hot",
}

local function loadShopPlates()
    for _, name in ipairs(PLATE_NAMES) do
        if not plates[name] or not isElement(plates[name]) then
            plates[name] = dxCreateTexture("files/" .. name .. ".png", "argb", false, "clamp")
        end
    end
end

local function destroyShopPlates()
    for name, tex in pairs(plates) do
        if tex and isElement(tex) then
            destroyElement(tex)
        end
        plates[name] = nil
    end
end

local function drawPlate(name, x, y, w, h, alpha)
    local tex = plates[name]
    local a = math.max(0, math.min(255, math.floor(alpha or 255)))
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, a), true)
        return
    end
    dxDrawRectangle(x, y, w, h, tocolor(12, 14, 18, a), true)
end

local function drawText(str, x, y, w, h, color, font, ax, ay, wrap)
    dxDrawText(tostring(str or ""), x, y - 1, x + w, y + h + 1, color, 1, font or fontSmall, ax or "left", ay or "center", true, wrap == true, true)
end

local function c(t, a)
    return tocolor(t[1], t[2], t[3], (a or 255))
end

----------------------------------------------------------------------
-- ESTADO
----------------------------------------------------------------------
local animState  = "closed"
local animStart  = 0
local panelAlpha = 0
local lastPanelCloseTick = 0

local items = {}
local filtered = {}
local currentShopName   = ""
local currentShopConfig = ""

local cart = {}
local scrollItems = 0
local scrollCart  = 0

local displayTotal = 0

local searchText   = ""
local searchActive = false

----------------------------------------------------------------------
-- LAYOUT COMPARTIDO  (render + click + scroll usan ESTO)
----------------------------------------------------------------------
local function getLayout()
    local x, y = panelScreen()
    local pad = S(20)
    local listW = S(810)
    local railW = S(316)
    local gap = S(14)
    local listX = x + pad
    local railX = listX + listW + gap
    local cols = 2
    local cardGap = S(10)
    local cardW = (listW - cardGap) / 2
    local itemH, itemGap = S(148), S(10)
    local rows = 3
    local searchH = S(32)
    local searchY = y + S(62)
    local listY = y + S(156)
    local railY = y + S(108)
    local railH = S(552)
    local railPad = S(14)
    local cartW = railW - railPad * 2
    local cartX = railX + railPad
    local cartHead = S(58)
    local footH = S(96)
    local cartY = railY + cartHead
    local cartH, cartGap = S(54), S(6)
    local cartAreaH = railH - cartHead - footH
    local maxCart = math.max(1, math.floor((cartAreaH + cartGap) / (cartH + cartGap)))
    local btnH = S(40)
    local btnY = railY + railH - railPad - btnH

    return {
        x = x, y = y, PAD = pad,
        searchX = listX, searchY = searchY, searchW = listW, searchH = searchH,
        cols = cols, cardW = cardW, cardGap = cardGap, rows = rows,
        listX = listX, listY = listY, listW = listW,
        itemH = itemH, itemGap = itemGap, maxItems = rows * cols, listAreaH = rows * itemH + (rows - 1) * itemGap,
        railX = railX, railY = railY, railW = railW, railH = railH, railPad = railPad,
        cartX = cartX, cartY = cartY, cartW = cartW,
        cartH = cartH, cartGap = cartGap, maxCart = maxCart, cartAreaH = cartAreaH,
        btnY = btnY, btnH = btnH, buyGap = S(10),
        closeBtnSize = S(28),
        closeX = x + S(DW) - S(28) - S(18),
        closeY = y + S(14),
        addW = S(108), addH = S(30),
        cartBtn = S(24), qtyW = S(20), trashBtn = S(24),
        panelW = S(DW), panelH = S(DH),
    }
end

local function cardBox(L, i)
    local col = (i - 1) % L.cols
    local row = math.floor((i - 1) / L.cols)
    return L.listX + col * (L.cardW + L.cardGap), L.listY + row * (L.itemH + L.itemGap)
end

local function addButtonBox(L, baseX, baseY)
    return baseX + L.cardW - L.addW - S(12), baseY + L.itemH - L.addH - S(12), L.addW, L.addH
end

local function cartControls(L, itemY)
    local btn = L.cartBtn
    local gap = S(6)
    local ctrlW = btn + L.qtyW + btn + gap + L.trashBtn
    local minusX = L.cartX + L.cartW - ctrlW - S(8)
    local plusX = minusX + btn + L.qtyW
    local trashX = plusX + btn + gap
    local centerY = itemY + (L.cartH - btn) / 2
    return minusX, plusX, trashX, centerY, btn
end

local function gridMaxScroll(L)
    local extra = #filtered - L.maxItems
    if extra <= 0 then return 0 end
    return math.ceil(extra / L.cols) * L.cols
end

----------------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------------
local function getCartTotal()
    local total = 0
    for _, item in ipairs(cart) do total = total + (item.price * item.quantity) end
    return total
end

local function getCartCount()
    local n = 0
    for _, it in ipairs(cart) do n = n + it.quantity end
    return n
end

local function addToCart(item)
    for _, cItem in ipairs(cart) do
        if cItem.name == item.name and cItem.originalIndex == item.originalIndex then
            cItem.quantity = cItem.quantity + 1
            return
        end
    end
    table.insert(cart, { name = item.name, price = item.price, image = item.image, quantity = 1, originalIndex = item.originalIndex })
end

local function removeFromCart(item, completely)
    for i, cItem in ipairs(cart) do
        if cItem.name == item.name and cItem.originalIndex == item.originalIndex then
            if completely then
                table.remove(cart, i)
            else
                cItem.quantity = cItem.quantity - 1
                if cItem.quantity <= 0 then table.remove(cart, i) end
            end
            return
        end
    end
end

local function isMouseInPosition(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    cx, cy = cx * screenW, cy * screenH
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function fitText(str, maxW, font)
    str = tostring(str or "")
    if maxW <= 8 then return "" end
    if dxGetTextWidth(str, 1, font) <= maxW then return str end
    local n = (utf8 and utf8.len(str)) or #str
    if not n or n < 1 then return "" end
    local lo, hi, best = 1, n, "..."
    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        local cut = ((utf8 and utf8.sub(str, 1, mid)) or str:sub(1, mid)) .. "..."
        if dxGetTextWidth(cut, 1, font) <= maxW then
            best = cut
            lo = mid + 1
        else
            hi = mid - 1
        end
    end
    return best
end

function formatNumber(n)
    local left, num, right = tostring(n):match("^([^%d]*%d)(%d*)(.-)$")
    return left .. (num:reverse():gsub("(%d%d%d)", "%1."):reverse()) .. right
end

local function drawItemImage(path, x, y, w, h, alpha)
    if type(path) == "string" and (path:match("^:") or fileExists(path)) then
        dxDrawImage(x, y, w, h, path, 0, 0, 0, tocolor(255, 255, 255, 255 * alpha), true)
        return
    end
    dxDrawRectangle(x, y, w, h, tocolor(12, 14, 18, 180 * alpha), true)
    drawSvgIcon("box", x + w * 0.22, y + h * 0.22, w * 0.56, h * 0.56, c(COL.textDim, 180 * alpha), 0, true)
end

local function applyFilter()
    filtered = {}
    local q = searchText:lower()
    for _, it in ipairs(items) do
        if q == "" or (it.name and it.name:lower():find(q, 1, true)) then
            table.insert(filtered, it)
        end
    end
    scrollItems = 0
end

----------------------------------------------------------------------
-- ABRIR / CERRAR
----------------------------------------------------------------------
local shopPanelRenderAttached = false
local attachShopPanelRender -- definido junto al render (idle-zero)

local function closeShop()
    if animState == "open" then
        animState = "closing"
        animStart = getTickCount()
        lastPanelCloseTick = getTickCount()
        searchActive = false
        guiSetInputEnabled(false)
        showCursor(false)
        triggerServerEvent("shops:close", localPlayer)
    end
end

function isShopPanelOpen()
    return animState ~= "closed"
end

function getShopPanelCloseTick()
    return lastPanelCloseTick
end

local function openMundialRuleta()
    closeShop()
    local ruletaRes = getResourceFromName("crp_ruleta_sobres")
    if not ruletaRes or getResourceState(ruletaRes) ~= "running" then
        outputChatBox("La ruleta no está disponible en este momento.", 255, 80, 80)
        return
    end
    pcall(function() exports.crp_ruleta_sobres:openRuleta() end)
end

local function applyShopItems(shopItems, shopName, shopConfig)
    items = shopItems or {}
    currentShopName = shopName or ""
    currentShopConfig = tostring(shopConfig or "")

    for _, item in ipairs(items) do
        if not item.image then
            local success, result
            if exports.items then
                success, result = pcall(function()
                    return exports.items:getImage(item.itemID, item.itemValue, item.name)
                end)
            end
            local imgPath = (success and result) or nil
            if item.itemID == 145 and type(imgPath) == "string" and imgPath:find("/145%.") then
                imgPath = ":items/images/gorra_white.png"
            elseif item.itemID == 146 and type(imgPath) == "string" and imgPath:find("/146%.") then
                imgPath = ":items/images/gorra_cap1.png"
            end
            if type(imgPath) == "table" then
                imgPath = imgPath[1]
            elseif type(imgPath) == "string" then
                local commaPos = string.find(imgPath, ",")
                if commaPos then imgPath = imgPath:sub(1, commaPos - 1) end
            end
            if type(imgPath) == "string" and (imgPath:match("^:") or fileExists(imgPath)) then
                item.image = imgPath
            else
                item.image = nil
            end
        end
    end

    cart = {}
    scrollItems = 0
    scrollCart = 0
    searchText = ""
    searchActive = false
    displayTotal = 0
    applyFilter()

    animState = "opening"
    animStart = getTickCount()
    showCursor(true)
    attachShopPanelRender()
end

function openShopPanel(shopItems, shopName, shopConfig)
    loadShopFonts()
    loadShopPlates()
    applyShopItems(shopItems, shopName, shopConfig)
end

local function destroyShopFonts()
    for _, f in pairs({ fontDisplay, fontPrice, fontTitle, fontBold, fontSmall, fontHeavy }) do
        if isElement(f) then destroyElement(f) end
    end
    fontDisplay = "default-bold"
    fontPrice   = "default-bold"
    fontTitle   = "default-bold"
    fontBold    = "default-bold"
    fontSmall   = "default"
    fontHeavy   = "default-bold"
    fontsReady = false
end

local function reloadShopGpuResources()
    destroyShopFonts()
    destroyShopPlates()
    if type(destroyShopRoundedCache) == "function" then
        destroyShopRoundedCache()
    end
    if type(destroyShopIcons) == "function" then
        destroyShopIcons()
    end
    if type(loadShopIcons) == "function" then
        loadShopIcons()
    end
    loadShopFonts()
    loadShopPlates()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadShopFonts()
    loadShopPlates()
end)

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    reloadShopGpuResources()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if type(destroyShopRoundedCache) == "function" then destroyShopRoundedCache() end
    if type(destroyShopIcons) == "function" then destroyShopIcons() end
    destroyShopFonts()
    destroyShopPlates()
end)

----------------------------------------------------------------------
-- RENDER PRINCIPAL (solo attach mientras el panel no está closed)
----------------------------------------------------------------------
local function renderShopPanel()
    local now = getTickCount()

    if animState == "opening" then
        local progress = math.min((now - animStart) / 220, 1)
        panelAlpha = progress
        if progress >= 1 then
            animState = "open"
            panelAlpha = 1
        end
    elseif animState == "closing" then
        local progress = math.min((now - animStart) / 180, 1)
        panelAlpha = 1 - progress
        if progress >= 1 then
            animState = "closed"
            panelAlpha = 0
            if shopPanelRenderAttached then
                removeEventHandler("onClientRender", root, renderShopPanel)
                shopPanelRenderAttached = false
            end
            return
        end
    elseif animState == "closed" then
        if shopPanelRenderAttached then
            removeEventHandler("onClientRender", root, renderShopPanel)
            shopPanelRenderAttached = false
        end
        return
    end

    local alpha = math.floor(255 * panelAlpha)
    local L = getLayout()
    local x, y = L.x, L.y
    local ink = c(COL.text, alpha)
    local muted = c(COL.textDim, alpha)
    local dim = c(COL.dim, alpha)
    local red = c(COL.accent, alpha)
    local green = c(COL.green, alpha)

    dxDrawRectangle(0, 0, screenW, screenH, tocolor(0, 0, 0, math.floor(150 * panelAlpha)), true)
    drawPlate("panel", x, y, L.panelW, L.panelH, alpha)

    local shopTitle = currentShopName ~= "" and string.upper(currentShopName) or "COLOMBIA REALS"
    local hx = x + S(20)
    local titleMax = S(560)
    local titleShown = fitText(shopTitle, titleMax, fontDisplay)
    drawText(titleShown, hx, y + S(12), titleMax, S(26), ink, fontDisplay, "left", "center")
    local titleW = dxGetTextWidth(titleShown, 1, fontDisplay)
    drawText("TIENDA", hx + titleW + S(12), y + S(16), S(120), S(18), red, fontBold, "left", "center")

    local closeHov = isMouseInPosition(L.closeX, L.closeY, L.closeBtnSize, L.closeBtnSize)
    drawPlate(closeHov and "close_hot" or "close", L.closeX, L.closeY, L.closeBtnSize, L.closeBtnSize, alpha)
    drawSvgIcon("close", L.closeX + S(8), L.closeY + S(8), L.closeBtnSize - S(16), L.closeBtnSize - S(16), closeHov and ink or muted, 0, true)

    local realTotal = getCartTotal()
    displayTotal = displayTotal + (realTotal - displayTotal) * 0.18
    if math.abs(realTotal - displayTotal) < 1 then displayTotal = realTotal end

    dxDrawRectangle(x + S(20), y + S(50), L.panelW - S(40), math.max(1, S(1)), c(COL.line, alpha), true)

    drawPlate("field", L.searchX, L.searchY, L.searchW, L.searchH, alpha)
    if searchActive then
        dxDrawRectangle(L.searchX, L.searchY + L.searchH - math.max(2, S(2)), L.searchW, math.max(2, S(2)), red, true)
    end
    drawSvgIcon("search", L.searchX + S(12), L.searchY + (L.searchH - S(16)) / 2, S(16), S(16), dim, 0, true)
    local shownText = searchText
    if searchActive and (now % 1000 < 500) then shownText = shownText .. "|" end
    if searchText == "" and not searchActive then
        drawText("Buscar producto", L.searchX + S(36), L.searchY, L.searchW - S(16), L.searchH, dim, fontSmall, "left", "center")
    else
        drawText(shownText, L.searchX + S(36), L.searchY, L.searchW - S(16), L.searchH, ink, fontSmall, "left", "center")
    end

    local cash = tonumber(getPlayerMoney(localPlayer)) or 0
    local cashStr = "$" .. formatNumber(cash)
    local cashW = dxGetTextWidth(cashStr, 1, fontPrice)
    drawText("EFECTIVO", L.railX, L.searchY, L.railW - cashW - S(12), L.searchH, dim, fontBold, "right", "center")
    drawText(cashStr, L.railX, L.searchY, L.railW, L.searchH, green, fontPrice, "right", "center")

    drawText("CATALOGO", L.listX, y + S(108), L.listW, S(14), red, fontBold, "left", "center")
    drawText("PRODUCTOS", L.listX, y + S(122), L.listW - S(140), S(24), ink, fontDisplay, "left", "center")
    drawText(#filtered .. " ARTICULOS", L.listX, y + S(126), L.listW, S(16), dim, fontBold, "right", "center")

    local maxScroll = gridMaxScroll(L)
    if scrollItems > maxScroll then scrollItems = maxScroll end

    for i = 1, L.maxItems do
        local index = i + scrollItems
        local item = filtered[index]
        if item then
            local baseX, baseY = cardBox(L, i)
            local hov = isMouseInPosition(baseX, baseY, L.cardW, L.itemH)
            drawPlate(hov and "row_hot" or "row", baseX, baseY, L.cardW, L.itemH, alpha)

            local imgSize = S(62)
            drawItemImage(item.image, baseX + S(12), baseY + (L.itemH - imgSize) / 2, imgSize, imgSize, panelAlpha)

            local btnAddX, btnAddY, btnAddW, btnAddH = addButtonBox(L, baseX, baseY)
            local txtX = baseX + S(12) + imgSize + S(12)
            local txtW = baseX + L.cardW - S(12) - txtX
            drawText(fitText(string.upper(item.name or ""), txtW, fontTitle), txtX, baseY + S(14), txtW, S(18), ink, fontTitle, "left", "center")
            if item.description and item.description ~= "" then
                drawText(item.description, txtX, baseY + S(34), txtW, S(40), muted, fontSmall, "left", "top", true)
            end
            drawText("$" .. formatNumber(item.price), txtX, btnAddY, txtW - btnAddW - S(12), btnAddH, green, fontPrice, "left", "center")

            drawPlate("btn_agregar", btnAddX, btnAddY, btnAddW, btnAddH, alpha)
            local addLabel = "AGREGAR"
            local iconSize = S(14)
            local addTxtW = dxGetTextWidth(addLabel, 1, fontBold)
            local block = iconSize + S(6) + addTxtW
            local startX = btnAddX + (btnAddW - block) / 2
            drawSvgIcon("add", startX, btnAddY + (btnAddH - iconSize) / 2, iconSize, iconSize, ink, 0, true)
            drawText(addLabel, startX + iconSize + S(6), btnAddY, addTxtW + S(4), btnAddH, ink, fontBold, "left", "center")
        end
    end

    if maxScroll > 0 then
        local trackX = L.listX + L.listW + S(6)
        local trackH = L.listAreaH
        local thumbH = math.max(trackH * (L.maxItems / math.max(#filtered, 1)), S(36))
        local ty = L.listY + (trackH - thumbH) * (scrollItems / maxScroll)
        dxDrawRectangle(trackX, ty, math.max(1, S(2)), thumbH, red, true)
    end

    drawPlate("dock", L.railX, L.railY, L.railW, L.railH, alpha)
    drawText("ORDEN DE COMPRA", L.cartX, L.railY + S(12), L.cartW - S(24), S(14), dim, fontBold, "left", "center")
    drawText("MI CARRITO", L.cartX, L.railY + S(26), S(150), S(24), ink, fontDisplay, "left", "center")
    local badgeX = L.cartX + dxGetTextWidth("MI CARRITO", 1, fontDisplay) + S(8)
    drawPlate("badge", badgeX, L.railY + S(28), S(28), S(20), alpha)
    drawText(tostring(getCartCount()), badgeX, L.railY + S(28), S(28), S(20), ink, fontBold, "center", "center")
    drawSvgIcon("cart", L.railX + L.railW - S(32), L.railY + S(24), S(16), S(16), red, 0, true)

    if #cart == 0 then
        drawText("AGREGA ALGO PARA LLEVAR", L.cartX, L.cartY, L.cartW, L.cartAreaH, dim, fontSmall, "left", "center")
    end

    for i = 1, L.maxCart do
        local index = i + scrollCart
        local item = cart[index]
        if item then
            local itemY = L.cartY + (i - 1) * (L.cartH + L.cartGap)
            drawPlate("cart", L.cartX, itemY, L.cartW, L.cartH, alpha)

            local minusX, plusX, trashX, centerY, btnSize = cartControls(L, itemY)
            local txtX = L.cartX + S(12)
            local txtW = minusX - txtX - S(8)
            drawText(fitText(string.upper(item.name or ""), txtW, fontBold), txtX, itemY + S(6), txtW, S(18), ink, fontBold, "left", "center")
            drawText("$" .. formatNumber(item.price) .. " c/u", txtX, itemY + S(24), txtW, S(16), dim, fontSmall, "left", "center")

            local minusHov = isMouseInPosition(minusX, centerY, btnSize, btnSize)
            drawPlate(minusHov and "btn_ghost_hot" or "btn_ghost", minusX, centerY, btnSize, btnSize, alpha)
            drawSvgIcon("remove", minusX + S(6), centerY + S(6), btnSize - S(12), btnSize - S(12), ink, 0, true)
            drawText(tostring(item.quantity), minusX + btnSize, itemY, L.qtyW, L.cartH, ink, fontBold, "center", "center")
            drawPlate("btn_add", plusX, centerY, btnSize, btnSize, alpha)
            drawSvgIcon("add", plusX + S(6), centerY + S(6), btnSize - S(12), btnSize - S(12), ink, 0, true)

            local trashHov = isMouseInPosition(trashX, centerY, L.trashBtn, L.trashBtn)
            drawPlate(trashHov and "btn_ghost_hot" or "btn_ghost", trashX, centerY, L.trashBtn, L.trashBtn, alpha)
            drawSvgIcon("trash", trashX + S(5), centerY + S(5), L.trashBtn - S(10), L.trashBtn - S(10), trashHov and red or muted, 0, true)
        end
    end

    if #cart > L.maxCart then
        local trackX = L.railX + L.railW - S(10)
        local trackH = L.cartAreaH
        local thumbH = math.max(trackH * (L.maxCart / #cart), S(20))
        local maxCartScroll = #cart - L.maxCart
        local ty = L.cartY + (trackH - thumbH) * (scrollCart / maxCartScroll)
        dxDrawRectangle(trackX, ty, math.max(2, S(2)), thumbH, red, true)
    end

    dxDrawRectangle(L.cartX, L.btnY - S(44), L.cartW, math.max(1, S(1)), tocolor(255, 255, 255, math.floor(alpha * 0.12)), true)
    drawText("TOTAL", L.cartX, L.btnY - S(40), S(72), S(32), dim, fontBold, "left", "center")
    drawText("$" .. formatNumber(math.floor(displayTotal + 0.5)), L.cartX + S(72), L.btnY - S(40), L.cartW - S(72), S(32), green, fontDisplay, "right", "center")

    local function drawAction(bx, bw, label, iconName, plateName, hotName, a)
        local hov = isMouseInPosition(bx, L.btnY, bw, L.btnH)
        drawPlate(hov and hotName or plateName, bx, L.btnY, bw, L.btnH, a)
        local labelColor = tocolor(244, 241, 236, a)
        local txtW = dxGetTextWidth(label, 1, fontHeavy)
        local iconSize = S(16)
        local block = iconSize + S(8) + txtW
        local startX = bx + (bw - block) / 2
        drawSvgIcon(iconName, startX, L.btnY + (L.btnH - iconSize) / 2, iconSize, iconSize, labelColor, 0, true)
        drawText(label, startX + iconSize + S(8), L.btnY, txtW + S(4), L.btnH, labelColor, fontHeavy, "left", "center")
    end

    local buyA = (#cart > 0) and alpha or math.floor(alpha * 0.38)
    if currentShopConfig == "mundial" then
        local btnW = (L.cartW - L.buyGap) / 2
        drawAction(L.cartX, btnW, "COMPRAR", "check", "btn_half", "btn_half", buyA)
        drawAction(L.cartX + btnW + L.buyGap, btnW, "RULETA", "roulette", "btn_wide", "btn_wide_hot", alpha)
    else
        drawAction(L.cartX, L.cartW, "COMPRAR", "check", "btn_buy", "btn_buy", buyA)
    end
end

local function attachShopPanelRender_impl()
    if shopPanelRenderAttached then return end
    addEventHandler("onClientRender", root, renderShopPanel)
    shopPanelRenderAttached = true
end
attachShopPanelRender = attachShopPanelRender_impl

----------------------------------------------------------------------
-- CLICKS
----------------------------------------------------------------------
addEventHandler("onClientClick", root, function(button, state)
    if button ~= "left" or state ~= "down" then return end
    if animState == "closed" then return end

    -- Evita que shop_c.lua interprete el clic como "abrir tienda" (NPC cercano).
    cancelEvent()

    if animState ~= "open" then return end
    local L = getLayout()

    if isMouseInPosition(L.closeX, L.closeY, L.closeBtnSize, L.closeBtnSize) then
        closeShop()
        return
    end

    -- buscador focus
    if isMouseInPosition(L.searchX, L.searchY, L.searchW, L.searchH) then
        searchActive = true
        guiSetInputEnabled(true)
    else
        searchActive = false
        guiSetInputEnabled(false)
    end

    -- items: boton agregar
    for i = 1, L.maxItems do
        local index = i + scrollItems
        local item = filtered[index]
        if item then
            local baseX, baseY = cardBox(L, i)
            local btnAddX, btnAddY, btnAddW, btnAddH = addButtonBox(L, baseX, baseY)
            if isMouseInPosition(btnAddX, btnAddY, btnAddW, btnAddH) then
                addToCart(item)
            end
        end
    end

    -- carrito: cantidad y quitar
    for i = 1, L.maxCart do
        local index = i + scrollCart
        local item = cart[index]
        if item then
            local itemY = L.cartY + (i - 1) * (L.cartH + L.cartGap)
            local minusX, plusX, trashX, centerY, btnSize = cartControls(L, itemY)
            if isMouseInPosition(minusX, centerY, btnSize, btnSize) then
                removeFromCart(item, false)
            elseif isMouseInPosition(plusX, centerY, btnSize, btnSize) then
                addToCart(item)
            elseif isMouseInPosition(trashX, centerY, L.trashBtn, L.trashBtn) then
                removeFromCart(item, true)
            end
        end
    end

    -- botones comprar / ruleta
    local function doBuy()
        if #cart > 0 then
            for _, item in ipairs(cart) do
                for _ = 1, item.quantity do
                    triggerServerEvent("shops:buy", localPlayer, item.originalIndex)
                end
            end
            cart = {}
            setTimer(closeShop, 220, 1)
        end
    end

    if currentShopConfig == "mundial" then
        local btnW = (L.cartW - L.buyGap) / 2
        if isMouseInPosition(L.cartX, L.btnY, btnW, L.btnH) then
            doBuy()
        elseif isMouseInPosition(L.cartX + btnW + L.buyGap, L.btnY, btnW, L.btnH) then
            openMundialRuleta()
        end
    elseif isMouseInPosition(L.cartX, L.btnY, L.cartW, L.btnH) then
        doBuy()
    end
end)

----------------------------------------------------------------------
-- SCROLL
----------------------------------------------------------------------
addEventHandler("onClientKey", root, function(btn, press)
    if not press or animState ~= "open" then return end
    local L = getLayout()

    if btn == "mouse_wheel_down" then
        local maxScroll = gridMaxScroll(L)
        if isMouseInPosition(L.listX, L.listY, L.listW, L.listAreaH) and scrollItems < maxScroll then
            scrollItems = math.min(maxScroll, scrollItems + L.cols)
        elseif isMouseInPosition(L.cartX, L.cartY, L.cartW, L.cartAreaH) and scrollCart < #cart - L.maxCart then
            scrollCart = scrollCart + 1
        end
    elseif btn == "mouse_wheel_up" then
        if isMouseInPosition(L.listX, L.listY, L.listW, L.listAreaH) and scrollItems > 0 then
            scrollItems = math.max(0, scrollItems - L.cols)
        elseif isMouseInPosition(L.cartX, L.cartY, L.cartW, L.cartAreaH) and scrollCart > 0 then
            scrollCart = scrollCart - 1
        end
    elseif btn == "backspace" then
        if searchActive then
            searchText = searchText:sub(1, -2)
            applyFilter()
        else
            closeShop()
        end
    end
end)

----------------------------------------------------------------------
-- ENTRADA DE TEXTO (buscador en vivo)
----------------------------------------------------------------------
addEventHandler("onClientCharacter", root, function(char)
    if animState ~= "open" or not searchActive then return end
    if #searchText < 24 and char:byte() >= 32 then
        searchText = searchText .. char
        applyFilter()
    end
end)
