--[[ crp_billing — UI factura receptor (SURA / mecánico). Render solo al abrir. ]]

local sW, sH = guiGetScreenSize()
local sx, sy = sW / 1920, sH / 1080
local tamano = math.min(sx, sy)

local fuentePequena = dxCreateFont("Assets/Fonts/font.ttf", 11 * tamano) or "default"
local fuenteTabla = dxCreateFont("Assets/Fonts/font.ttf", 9 * tamano) or "default"
local fuente = dxCreateFont("Assets/Fonts/font.ttf", 14 * tamano) or "default-bold"
local fuenteNegrita = dxCreateFont("Assets/Fonts/font.ttf", 18 * tamano) or "default-bold"

local facturaW, facturaH = 650 * tamano, 800 * tamano
local facturaX, facturaY = (sW - facturaW) / 2, (sH - facturaH) / 2

local facturaVisible = false
local renderBound = false
local clickBound = false
local keyBound = false
local facturaClientPage = 1
local facturaForceFade = false

local datosFactura = {
    brand = "sura",
    emisor = "",
    emisorElement = nil,
    cliente = "",
    servicios = {},
    total = 0,
    baseTotal = 0,
    descripcion = "",
}

local THEMES = {
    sura = {
        bg = "Assets/Imgs/Factura_sura.png",
        efectivo = "Assets/Imgs/efectivo_sura.png",
        banco = "Assets/Imgs/banco_sura.png",
        rechazar = "Assets/Imgs/rechazar_sura.png",
        colorTexto = {30, 50, 90, 255},
        colorSuave = {80, 100, 140, 240},
        layout = "sura",
        chatTag = "[SURA]",
    },
    mechanic = {
        bg = "Assets/Imgs/Factura.png",
        efectivo = "Assets/Imgs/efectivo.png",
        banco = "Assets/Imgs/banco.png",
        rechazar = "Assets/Imgs/cerrar.png",
        colorTexto = {20, 20, 25, 255},
        colorSuave = {60, 60, 70, 240},
        layout = "mechanic",
        chatTag = "[Mecánico]",
    },
}

local function theme()
    return THEMES[datosFactura.brand] or THEMES.sura
end

local function mouseEnPosicion(x, y, w, h)
    if not isCursorShowing() then return false end
    local mx, my = getCursorPosition()
    if not mx then return false end
    local fx, fy = mx * sW, my * sH
    return fx >= x and fx <= x + w and fy >= y and fy <= y + h
end

local function formatearNumero(n)
    local valor = tostring(n)
    if not valor:match("^%d+$") then return valor end
    local left, num, right = string.match(valor, "^([^%d]*%d)(%d*)(.-)$")
    if not left then return valor end
    return left .. (num:reverse():gsub("(%d%d%d)", "%1."):reverse()) .. right
end

local function col(t)
    return tocolor(t[1], t[2], t[3], t[4] or 255)
end

local detachUI

local function rejectInvoice()
    triggerServerEvent("billing:reject", localPlayer)
    facturaVisible = false
    showCursor(false)
    toggleAllControls(true)
    setElementData(localPlayer, "facturaSuraAbierta", false)
    if facturaForceFade and (isPedDead(localPlayer) or getElementData(localPlayer, "muerto")) then
        fadeCamera(false, 0.5)
    end
    facturaForceFade = false
    detachUI()
end

local function renderSura(th)
    dxDrawImage(facturaX, facturaY, facturaW, facturaH, th.bg, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    local colorTexto = col(th.colorTexto)
    local colorTextoSuave = col(th.colorSuave)

    local headerRight = facturaX + facturaW - 45 * tamano
    local headerLeft = facturaX + 330 * tamano
    dxDrawText(os.date("%d/%m/%Y"), headerLeft + 125 * tamano, facturaY + 100 * tamano, headerRight, facturaY + 122 * tamano, colorTexto, 1, fuentePequena, "left", "center", false, false, true)
    dxDrawText(tostring(datosFactura.cliente or "N/A"), headerLeft + 60 * tamano, facturaY + 315 * tamano, headerRight, facturaY + 415 * tamano, colorTexto, 1, fuentePequena, "left", "center", true, false, true)

    local m = facturaX + 125 * tamano
    local colDescW, colCantW, colUnitW, colTotalW = 165 * tamano, 65 * tamano, 95 * tamano, 75 * tamano
    local colDescX, colCantX = m, m + colDescW
    local colUnitX = m + colDescW + colCantW
    local colTotalX = m + colDescW + colCantW + colUnitW

    local services = datosFactura.servicios or {}
    local totalServices = #services
    local pageSizeClient = 5
    local pagesClient = math.max(1, math.ceil(totalServices / pageSizeClient))
    if facturaClientPage > pagesClient then facturaClientPage = pagesClient end
    local startIdx = (facturaClientPage - 1) * pageSizeClient + 1
    local endIdx = math.min(totalServices, startIdx + pageSizeClient - 1)

    local filaInicioY = facturaY + 410 * tamano
    local altoFila = 21 * tamano

    for i = startIdx, endIdx do
        local serv = services[i]
        if serv then
            local curY = filaInicioY + (i - startIdx) * altoFila
            local nombre = type(serv) == "table" and tostring(serv.nombre or "Servicio") or tostring(serv)
            local qty = type(serv) == "table" and (tonumber(serv.cantidad) or 1) or 1
            local unit = type(serv) == "table" and (tonumber(serv.precio) or 0) or 0
            local totalServ = unit * qty
            dxDrawText(nombre, colDescX, curY, colCantX - 4 * tamano, curY + altoFila, colorTexto, 1, fuenteTabla, "left", "center", true, false, true)
            dxDrawText(tostring(qty), colCantX, curY, colUnitX - 4 * tamano, curY + altoFila, colorTexto, 1, fuenteTabla, "center", "center", false, false, true)
            dxDrawText("$" .. formatearNumero(unit), colUnitX, curY, colTotalX - 4 * tamano, curY + altoFila, colorTexto, 1, fuenteTabla, "right", "center", false, false, true)
            dxDrawText("$" .. formatearNumero(totalServ), colTotalX, curY, m + colDescW + colCantW + colUnitW + colTotalW, curY + altoFila, colorTexto, 1, fuenteTabla, "right", "center", false, false, true)
        end
    end

    local descMargen = m + 10 * tamano
    local descY = facturaY + 475 * tamano
    if datosFactura.descripcion and datosFactura.descripcion ~= "" then
        dxDrawText(datosFactura.descripcion, descMargen, descY, facturaX + facturaW - 40 * tamano, descY + 45 * tamano, colorTextoSuave, 1, fuentePequena, "left", "top", true, false, true)
    end

    local totalY = facturaY + 490 * tamano
    dxDrawText("Total: $" .. formatearNumero(datosFactura.total), descMargen, totalY, facturaX + facturaW - 40 * tamano, totalY + 30 * tamano, colorTexto, 1, fuenteNegrita, "left", "center", false, false, true)
    if datosFactura.baseTotal and datosFactura.baseTotal ~= datosFactura.total then
        dxDrawText("(Precio base completo: $" .. formatearNumero(datosFactura.baseTotal) .. ")", descMargen, totalY + 32 * tamano, facturaX + facturaW - 40 * tamano, totalY + 52 * tamano, colorTextoSuave, 1, fuentePequena, "left", "center", false, false, true)
    end

    local pieY = facturaY + 545 * tamano
    local pieX = m + 160 * tamano
    dxDrawText(tostring(datosFactura.emisor or "N/A"), pieX, pieY, facturaX + facturaW - 40 * tamano, pieY + 22 * tamano, colorTexto, 1, fuente, "left", "center", true, false, true)

    if totalServices > pageSizeClient then
        local arrowW, arrowH = 36 * tamano, 28 * tamano
        local arrowY = filaInicioY + (math.min(totalServices, pageSizeClient) * altoFila) / 2 - arrowH / 2 + 40 * tamano
        local midX = facturaX + facturaW / 2
        local leftX = midX - 130 * tamano - arrowW / 2
        local rightX = midX + 130 * tamano - arrowW / 2
        dxDrawRectangle(leftX, arrowY, arrowW, arrowH, mouseEnPosicion(leftX, arrowY, arrowW, arrowH) and tocolor(70, 70, 75, 200) or tocolor(40, 40, 45, 120), true)
        dxDrawRectangle(rightX, arrowY, arrowW, arrowH, mouseEnPosicion(rightX, arrowY, arrowW, arrowH) and tocolor(70, 70, 75, 200) or tocolor(40, 40, 45, 120), true)
        dxDrawText("<", leftX, arrowY, leftX + arrowW, arrowY + arrowH, tocolor(255, 255, 255, 255), 1, fuenteNegrita, "center", "center", false, false, true)
        dxDrawText(">", rightX, arrowY, rightX + arrowW, arrowY + arrowH, tocolor(255, 255, 255, 255), 1, fuenteNegrita, "center", "center", false, false, true)
        dxDrawText(tostring(facturaClientPage) .. "/" .. tostring(pagesClient), facturaX + facturaW / 2 - 25 * tamano, arrowY, facturaX + facturaW / 2 + 25 * tamano, arrowY + arrowH, colorTextoSuave, 1, fuentePequena, "center", "center", false, false, true)
    end

    local btnW, btnH = 130 * tamano, 42 * tamano
    local btnGap = 10 * tamano
    local totalBtnWidth = btnW * 3 + btnGap * 2
    local btnStartX = facturaX + facturaW - totalBtnWidth - 120 * tamano
    local btnY = facturaY + 660 * tamano
    local btnX1, btnX2, btnX3 = btnStartX, btnStartX + btnW + btnGap, btnStartX + (btnW + btnGap) * 2

    local function drawBtn(x, hover, img)
        local scale = hover and 1.08 or 1.0
        local drawW, drawH = btnW * scale, btnH * scale
        dxDrawImage(x - (drawW - btnW) / 2, btnY - (drawH - btnH) / 2, drawW, drawH, img, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    end
    drawBtn(btnX1, mouseEnPosicion(btnX1, btnY, btnW, btnH), th.efectivo)
    drawBtn(btnX2, mouseEnPosicion(btnX2, btnY, btnW, btnH), th.banco)
    drawBtn(btnX3, mouseEnPosicion(btnX3, btnY, btnW, btnH), th.rechazar)
end

-- Layout nativo de Assets/Imgs/Factura.png (752x868). Botones quedan a la derecha.
local MECHANIC_IMG_W, MECHANIC_IMG_H = 752, 868

local function mechanicLayout()
    local btnW = 200 * tamano
    local gap = 24 * tamano
    local scale = math.min((sW * 0.48) / MECHANIC_IMG_W, (sH * 0.88) / MECHANIC_IMG_H, tamano)
    local w = MECHANIC_IMG_W * scale
    local h = MECHANIC_IMG_H * scale
    local totalW = w + gap + btnW
    local x = (sW - totalW) / 2
    local y = (sH - h) / 2
    return {
        x = x, y = y, w = w, h = h, scale = scale,
        btnW = btnW, btnH = 60 * tamano,
        btnX = x + w + gap,
        btnY1 = y + h * 0.38,
        btnY2 = y + h * 0.38 + 70 * tamano,
        btnY3 = y + h * 0.38 + 140 * tamano,
        -- coords en píxeles del PNG → pantalla
        nx = function(px) return x + px * scale end,
        ny = function(py) return y + py * scale end,
    }
end

local function renderMechanic(th)
    local L = mechanicLayout()
    dxDrawImage(L.x, L.y, L.w, L.h, th.bg, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    local colorTexto = col(th.colorTexto)

    -- Cliente debajo del título (zona libre del PNG)
    dxDrawText(
        tostring(datosFactura.cliente or "N/A"),
        L.nx(175), L.ny(198), L.nx(480), L.ny(230),
        colorTexto, 1, fuente, "left", "center", true, false, true
    )

    local services = datosFactura.servicios or {}
    local totalServices = #services
    local pageSizeClient = 5
    local pagesClient = math.max(1, math.ceil(totalServices / pageSizeClient))
    if facturaClientPage > pagesClient then facturaClientPage = pagesClient end
    local startIdx = (facturaClientPage - 1) * pageSizeClient + 1
    local endIdx = math.min(totalServices, startIdx + pageSizeClient - 1)

    -- Líneas punteadas de SERVICIO OFRECIDO (~y 300–470, x ~210–560)
    local listY = L.ny(305)
    local lineH = 38 * L.scale
    local textLeft, textRight = L.nx(210), L.nx(560)
    for i = startIdx, endIdx do
        local serv = services[i]
        if serv then
            local curY = listY + (i - startIdx) * lineH
            local label
            if type(serv) == "table" then
                local qty = tonumber(serv.cantidad) or 1
                label = tostring(serv.nombre or "Servicio") .. (qty > 1 and (" x" .. qty) or "")
                label = label .. "  $" .. formatearNumero((tonumber(serv.precio) or 0) * qty)
            else
                label = tostring(serv)
            end
            dxDrawText(label, textLeft, curY, textRight, curY + lineH, colorTexto, 1, fuentePequena, "left", "center", true, false, true)
        end
    end

    -- Monto dentro del recuadro de VALOR TOTAL (PNG ~288–540, y ~535–558)
    dxDrawText(
        "$" .. formatearNumero(datosFactura.total),
        L.nx(300), L.ny(532), L.nx(535), L.ny(560),
        colorTexto, 1, fuenteNegrita, "left", "center", false, false, true
    )

    dxDrawImage(L.btnX, L.btnY1, L.btnW, L.btnH, th.efectivo, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    dxDrawImage(L.btnX, L.btnY2, L.btnW, L.btnH, th.banco, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    dxDrawImage(L.btnX, L.btnY3, L.btnW, L.btnH, th.rechazar, 0, 0, 0, tocolor(255, 255, 255, 255), true)
end

local function renderInvoice()
    if not facturaVisible then return end
    local th = theme()
    if th.layout == "mechanic" then
        renderMechanic(th)
    else
        renderSura(th)
    end
end

local function onClick(btn, state)
    if state ~= "down" or btn ~= "left" or not facturaVisible then return end
    local th = theme()
    local services = datosFactura.servicios or {}
    local totalServices = #services
    local pageSizeClient = 5

    if th.layout == "sura" then
        if totalServices > pageSizeClient then
            local arrowW, arrowH = 36 * tamano, 28 * tamano
            local filaInicioY = facturaY + 410 * tamano
            local altoFila = 21 * tamano
            local arrowY = filaInicioY + (math.min(totalServices, pageSizeClient) * altoFila) / 2 - arrowH / 2 + 40 * tamano
            local midX = facturaX + facturaW / 2
            local leftX = midX - 130 * tamano - arrowW / 2
            local rightX = midX + 130 * tamano - arrowW / 2
            if mouseEnPosicion(leftX, arrowY, arrowW, arrowH) then
                facturaClientPage = math.max(1, facturaClientPage - 1)
                return
            end
            if mouseEnPosicion(rightX, arrowY, arrowW, arrowH) then
                local pagesClient = math.max(1, math.ceil(totalServices / pageSizeClient))
                facturaClientPage = math.min(pagesClient, facturaClientPage + 1)
                return
            end
        end

        local btnW, btnH = 130 * tamano, 42 * tamano
        local btnGap = 10 * tamano
        local totalBtnWidth = btnW * 3 + btnGap * 2
        local btnStartX = facturaX + facturaW - totalBtnWidth - 95 * tamano
        local btnY = facturaY + 660 * tamano
        local btnX1 = btnStartX
        local btnX2 = btnStartX + btnW + btnGap
        local btnX3 = btnStartX + (btnW + btnGap) * 2
        if mouseEnPosicion(btnX1, btnY, btnW, btnH) then
            triggerServerEvent("billing:pay", localPlayer, 1)
        elseif mouseEnPosicion(btnX2, btnY, btnW, btnH) then
            triggerServerEvent("billing:pay", localPlayer, 2)
        elseif mouseEnPosicion(btnX3, btnY, btnW, btnH) then
            rejectInvoice()
        end
    else
        local L = mechanicLayout()
        if mouseEnPosicion(L.btnX, L.btnY1, L.btnW, L.btnH) then
            triggerServerEvent("billing:pay", localPlayer, 1)
        elseif mouseEnPosicion(L.btnX, L.btnY2, L.btnW, L.btnH) then
            triggerServerEvent("billing:pay", localPlayer, 2)
        elseif mouseEnPosicion(L.btnX, L.btnY3, L.btnW, L.btnH) then
            rejectInvoice()
        end
    end
end

local function onKey(key, press)
    if not facturaVisible or not press then return end
    if key == "escape" then
        rejectInvoice()
        cancelEvent()
    end
end

detachUI = function()
    if renderBound then
        removeEventHandler("onClientRender", root, renderInvoice)
        renderBound = false
    end
    if clickBound then
        removeEventHandler("onClientClick", root, onClick)
        clickBound = false
    end
    if keyBound then
        removeEventHandler("onClientKey", root, onKey)
        keyBound = false
    end
end

local function attachUI()
    if not renderBound then
        addEventHandler("onClientRender", root, renderInvoice, true, "low-5")
        renderBound = true
    end
    if not clickBound then
        addEventHandler("onClientClick", root, onClick)
        clickBound = true
    end
    if not keyBound then
        addEventHandler("onClientKey", root, onKey)
        keyBound = true
    end
end

local function openInvoice(emitter, targetName, list, amount, baseTotal, descripcion, brand)
    brand = tostring(brand or "sura")
    if isPedDead(localPlayer) or getElementData(localPlayer, "muerto") then
        fadeCamera(true, 0.5)
        facturaForceFade = true
    else
        facturaForceFade = false
    end

    facturaVisible = true
    facturaClientPage = 1
    datosFactura = {
        brand = brand,
        emisor = isElement(emitter) and getPlayerName(emitter):gsub("#%x%x%x%x%x%x", ""):gsub("_", " ") or "N/A",
        emisorElement = emitter,
        cliente = targetName,
        servicios = list or {},
        total = tonumber(amount) or 0,
        baseTotal = tonumber(baseTotal) or tonumber(amount) or 0,
        descripcion = tostring(descripcion or ""),
    }
    showCursor(true)
    toggleAllControls(false)
    if brand == "sura" then
        setElementData(localPlayer, "facturaSuraAbierta", true)
    end
    local th = theme()
    outputChatBox(th.chatTag .. " Recibiste una factura. Selecciona un método de pago.", 180, 220, 255)
    attachUI()
end

local function closeInvoice()
    facturaVisible = false
    showCursor(false)
    toggleAllControls(true)
    setElementData(localPlayer, "facturaSuraAbierta", false)
    if facturaForceFade and (isPedDead(localPlayer) or getElementData(localPlayer, "muerto")) then
        fadeCamera(false, 0.5)
    end
    facturaForceFade = false
    detachUI()
end

addEvent("billing:showInvoice", true)
addEventHandler("billing:showInvoice", resourceRoot, openInvoice)

addEvent("billing:closeInvoice", true)
addEventHandler("billing:closeInvoice", resourceRoot, closeInvoice)

addEvent("recibirFactura", true)
addEventHandler("recibirFactura", root, function(emitter, targetName, list, amount, baseTotal, descripcion)
    openInvoice(emitter, targetName, list, amount, baseTotal, descripcion, "sura")
end)

addEvent("cerrarFactura", true)
addEventHandler("cerrarFactura", root, closeInvoice)

addEvent("recibirFacturaMecanico", true)
addEventHandler("recibirFacturaMecanico", root, function(mechanic, targetName, list, amount)
    openInvoice(mechanic, targetName, list, amount, amount, "", "mechanic")
end)

addEvent("cerrarFacturaMecanico", true)
addEventHandler("cerrarFacturaMecanico", root, closeInvoice)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if facturaVisible then
        showCursor(false)
        toggleAllControls(true)
        setElementData(localPlayer, "facturaSuraAbierta", false)
    end
    detachUI()
end)
