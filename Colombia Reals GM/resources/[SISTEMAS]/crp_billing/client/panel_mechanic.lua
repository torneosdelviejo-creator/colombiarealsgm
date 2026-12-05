local sW, sH = guiGetScreenSize()
local sx, sy = sW / 1920, sH / 1080
local tamano = math.min(sx, sy)

local fuentePequena = dxCreateFont("Assets/Fonts/font.ttf", 11 * tamano) or "default"
local fuente = dxCreateFont("Assets/Fonts/font.ttf", 14 * tamano) or "default-bold"
local fuenteNegrita = dxCreateFont("Assets/Fonts/font.ttf", 18 * tamano) or "default-bold"
local fuenteGigante = dxCreateFont("Assets/Fonts/font.ttf", 22 * tamano) or "default-bold"

local panelW, panelH = 950 * tamano, 650 * tamano
local panelX, panelY = (sW - panelW) / 2, (sH - panelH) / 2

local facturaW, facturaH = 650 * tamano, 800 * tamano
local facturaX, facturaY = (sW - facturaW) / 2, (sH - facturaH) / 2

local panelVisible = false
local totalCuenta = 0
local inputCliente = ""
local inputServicio = ""
local inputPrecio = ""
local inputActivo = nil

local scrollFactura = 0
local serviciosCargados = {}
local seleccionadosFactura = {}
local seleccionadosCantidad = {}
local facturaPage = 1

local renderBound, clickBound, keyBound, charBound = false, false, false, false
local detachPanelUI, attachPanelUI

function rectanguloRedondeado(x, y, w, h, color, radio)
    radio = radio or 10 * tamano
    dxDrawRectangle(x + radio, y, w - radio * 2, h, color)
    dxDrawRectangle(x, y + radio, radio, h - radio * 2, color)
    dxDrawRectangle(x + w - radio, y + radio, radio, h - radio * 2, color)
    dxDrawCircle(x + radio, y + radio, radio, 180, 270, color, color, 4)
    dxDrawCircle(x + w - radio, y + radio, radio, 270, 360, color, color, 4)
    dxDrawCircle(x + radio, y + h - radio, radio, 90, 180, color, color, 4)
    dxDrawCircle(x + w - radio, y + h - radio, radio, 0, 90, color, color, 4)
end

function mouseEnPosicion(x, y, w, h)
    if not isCursorShowing() then return false end
    local mx, my = getCursorPosition()
    if not mx then return false end
    local fx, fy = mx * sW, my * sH
    return fx >= x and fx <= x + w and fy >= y and fy <= y + h
end

function formatearNumero(n)
    local valor = tostring(n)
    if not valor:match("^%d+$") then return valor end
    local left, num, right = string.match(valor, '^([^%d]*%d)(%d*)(.-)$')
    if not left then return valor end
    return left .. (num:reverse():gsub('(%d%d%d)', '%1.'):reverse()) .. right
end

function dibujarEntrada(x, y, w, h, texto, placeholder, id)
    local enfocado = (inputActivo == id)
    local fondo = enfocado and tocolor(45, 45, 50, 255) or tocolor(35, 35, 40, 255)
    local borde = enfocado and tocolor(0, 180, 255, 255) or tocolor(70, 70, 75, 255)

    rectanguloRedondeado(x, y, w, h, fondo, 8 * tamano)
    dxDrawRectangle(x + 5 * tamano, y + h - 2 * tamano, w - 10 * tamano, 2 * tamano, borde)

    if texto == "" and not enfocado then
        dxDrawText(placeholder, x + 15 * tamano, y, x + w - 15 * tamano, y + h, tocolor(150, 150, 150, 150), 1, fuentePequena, "left", "center")
    else
        local cursor = (enfocado and math.sin(getTickCount() / 300) > 0) and "|" or ""
        dxDrawText(texto .. cursor, x + 15 * tamano, y, x + w - 15 * tamano, y + h, tocolor(255, 255, 255, 255), 1, fuente, "left", "center", true)
    end
end

local function renderMechanicPanel()
    if not panelVisible then return end

    rectanguloRedondeado(panelX, panelY, panelW, panelH, tocolor(15, 15, 20, 245), 20 * tamano)
        dxDrawRectangle(panelX + 20 * tamano, panelY + 60 * tamano, panelW - 40 * tamano, 2, tocolor(50, 50, 60, 150))
        dxDrawText("SISTEMA DE FACTURACIÓN - MECÁNICOS", panelX + 30 * tamano, panelY + 20 * tamano, panelX + panelW - 30 * tamano, panelY + 60 * tamano, tocolor(255, 255, 255, 255), 1, fuenteNegrita, "left", "top")
        
        local cX, cY, cW, cH = panelX + panelW - 50 * tamano, panelY + 15 * tamano, 35 * tamano, 35 * tamano
        local hoverX = mouseEnPosicion(cX, cY, cW, cH)
        rectanguloRedondeado(cX, cY, cW, cH, hoverX and tocolor(200, 50, 50, 200) or tocolor(40, 40, 45, 150), 8 * tamano)
        dxDrawText("✕", cX, cY, cX + cW, cY + cH, tocolor(255, 255, 255, 255), 1, fuente, "center", "center")

        local col1X, col1W = panelX + 30 * tamano, (panelW / 2) - 45 * tamano
        local colY, colH = panelY + 85 * tamano, panelH - 220 * tamano
        local col2X = col1X + col1W + 30 * tamano

        rectanguloRedondeado(col1X, colY, col1W, colH, tocolor(25, 25, 30, 200), 12 * tamano)
        dxDrawText("CATÁLOGO DE SERVICIOS", col1X + 10 * tamano, colY - 25 * tamano, col1X + col1W - 10 * tamano, colY - 5 * tamano, tocolor(0, 180, 255, 255), 1, fuente, "left", "top")

        local altoItem = 45 * tamano
        local maxInt = math.floor((colH - 20 * tamano) / altoItem)

        for i = 1, maxInt do
            local idx = i + scrollFactura
            local v = serviciosCargados[idx]
            if v then
                local rx, ry = col1X + 10 * tamano, colY + 10 * tamano + (i - 1) * altoItem
                local rw = col1W - 20 * tamano
                local sel = seleccionadosFactura[idx]
                local hov = mouseEnPosicion(rx, ry, rw, altoItem - 8 * tamano)
                local bg = sel and tocolor(0, 150, 255, 180) or (hov and tocolor(60, 60, 70, 150) or tocolor(45, 45, 50, 100))
                rectanguloRedondeado(rx, ry, rw, altoItem - 8 * tamano, bg, 8 * tamano)
                dxDrawText(v.nombre, rx + 15 * tamano, ry, rx + rw, ry + altoItem - 8 * tamano, tocolor(255, 255, 255, 255), 1, fuente, "left", "center")
                dxDrawText("$"..formatearNumero(v.precio), rx, ry, rx + rw - 15 * tamano, ry + altoItem - 8 * tamano, tocolor(120, 255, 120, 255), 1, fuente, "right", "center")
            end
        end

        rectanguloRedondeado(col2X, colY, col1W, colH, tocolor(25, 25, 30, 200), 12 * tamano)
        dxDrawText("RESUMEN DE FACTURA", col2X + 10 * tamano, colY - 25 * tamano, col2X + col1W - 10 * tamano, colY - 5 * tamano, tocolor(0, 180, 255, 255), 1, fuente, "left", "top")
        
        dxDrawText("ID DEL CLIENTE", col2X + 20 * tamano, colY + 20 * tamano, col2X + col1W - 10 * tamano, colY + 45 * tamano, tocolor(180, 180, 180, 255), 1, fuentePequena)
        dibujarEntrada(col2X + 130 * tamano, colY + 12 * tamano, 140 * tamano, 40 * tamano, inputCliente, "ID...", "cliente")

        local count = 0
        local previewY = colY + 80 * tamano
        -- gather selected indices in deterministic order
        local selIndices = {}
        for idx, _ in pairs(seleccionadosFactura) do table.insert(selIndices, idx) end
        table.sort(selIndices)
        local totalSeleccionados = #selIndices
        local pageSize = 5
        local itemHeight = 55 * tamano
        local pages = math.max(1, math.ceil(totalSeleccionados / pageSize))
        if facturaPage > pages then facturaPage = pages end
        local startI = (facturaPage - 1) * pageSize + 1
        local endI = math.min(totalSeleccionados, startI + pageSize - 1)
        for i = startI, endI do
            local idx = selIndices[i]
            local v = serviciosCargados[idx]
            if v then
                local dy = previewY + (i - startI) * itemHeight

                -- layout: name (70%) on first line, price (30%) on first line
                local padding = 20 * tamano
                local contentX = col2X + padding
                local contentW = col1W - (padding * 2)

                local nameW = contentW * 0.70
                local priceW = contentW * 0.30

                local nameX = contentX
                local priceX = nameX + nameW

                -- first line: name and subtotal
                dxDrawText(v.nombre, nameX, dy, nameX + nameW, dy + 25 * tamano, tocolor(230,230,230,255), 1, fuente, "left", "center", true)
                local qty = seleccionadosCantidad[idx] or 1
                dxDrawText("$"..formatearNumero(v.precio * qty), priceX, dy, priceX + priceW, dy + 25 * tamano, tocolor(120,255,120,255), 1, fuente, "right", "center")

                -- second line: centered quantity controls
                local minusW, minusH = 32 * tamano, 26 * tamano
                local qtyW = 45 * tamano
                local spacing = 10 * tamano
                local totalWidth = minusW + spacing + qtyW + spacing + minusW
                local baseX = col2X + (col1W - totalWidth) / 2
                local drawY = dy + 28 * tamano
                local minusX = baseX
                local qtyX = minusX + minusW + spacing
                local plusX = qtyX + qtyW + spacing

                local hovMinus = mouseEnPosicion(minusX, drawY, minusW, minusH)
                local hovPlus = mouseEnPosicion(plusX, drawY, minusW, minusH)
                rectanguloRedondeado(minusX, drawY, minusW, minusH, hovMinus and tocolor(70,70,75,200) or tocolor(40,40,45,150), 6 * tamano)
                rectanguloRedondeado(plusX, drawY, minusW, minusH, hovPlus and tocolor(70,70,75,200) or tocolor(40,40,45,150), 6 * tamano)
                dxDrawText("-", minusX, drawY, minusX + minusW, drawY + minusH, tocolor(255,255,255,255), 1, fuenteNegrita, "center", "center")
                dxDrawText("+", plusX, drawY, plusX + minusW, drawY + minusH, tocolor(255,255,255,255), 1, fuenteNegrita, "center", "center")
                dxDrawText(tostring(qty), qtyX, drawY, qtyX + qtyW, drawY + minusH, tocolor(220,220,220,255), 1, fuente, "center", "center")

                count = count + 1
            end
        end

        -- draw pagination arrows and page indicator
        if totalSeleccionados > pageSize then
            local arrowW, arrowH = 36 * tamano, 28 * tamano
            local arrowY = previewY + pageSize * itemHeight
            local leftX = col2X + 25 * tamano
            local rightX = col2X + col1W - 25 * tamano - arrowW
            local hoverLeft = mouseEnPosicion(leftX, arrowY, arrowW, arrowH)
            local hoverRight = mouseEnPosicion(rightX, arrowY, arrowW, arrowH)
            rectanguloRedondeado(leftX, arrowY, arrowW, arrowH, hoverLeft and tocolor(70,70,75,200) or tocolor(40,40,45,150), 6 * tamano)
            rectanguloRedondeado(rightX, arrowY, arrowW, arrowH, hoverRight and tocolor(70,70,75,200) or tocolor(40,40,45,150), 6 * tamano)
            dxDrawText("<", leftX, arrowY, leftX + arrowW, arrowY + arrowH, tocolor(255,255,255,255), 1, fuenteNegrita, "center", "center")
            dxDrawText(">", rightX, arrowY, rightX + arrowW, arrowY + arrowH, tocolor(255,255,255,255), 1, fuenteNegrita, "center", "center")
            dxDrawText(tostring(facturaPage) .. "/" .. tostring(pages), col2X + (col1W / 2) - 20 * tamano, arrowY, col2X + (col1W / 2) + 20 * tamano, arrowY + arrowH, tocolor(180,180,180,220), 1, fuentePequena, "center", "center")
        end

        dxDrawRectangle(col2X + 20 * tamano, colY + colH - 75 * tamano, col1W - 40 * tamano, 1, tocolor(100, 100, 110, 100))
        dxDrawText("TOTAL: $"..formatearNumero(totalCuenta), col2X + 25 * tamano, colY + colH - 50 * tamano, col2X + col1W - 10 * tamano, colY + colH - 20 * tamano, tocolor(255, 255, 255, 255), 1, fuenteGigante, "left", "center")
        
        local bX, bY, bW, bH = col2X + col1W - 175 * tamano, colY + colH - 65 * tamano, 150 * tamano, 45 * tamano
        local hoverSend = mouseEnPosicion(bX, bY, bW, bH)
        do
            local scale = hoverSend and 1.06 or 1.0
            local drawW, drawH = bW * scale, bH * scale
            local drawX, drawY = bX - (drawW - bW) / 2, bY - (drawH - bH) / 2
            dxDrawImage(drawX, drawY, drawW, drawH, "Assets/Imgs/enviar.png")
        end

        local fY = colY + colH + 45 * tamano
        dxDrawText("NUEVO SERVICIO", panelX + 30 * tamano, fY - 25 * tamano, panelX + panelW - 30 * tamano, fY, tocolor(150, 150, 160, 255), 1, fuentePequena)
        dibujarEntrada(panelX + 30 * tamano, fY, 350 * tamano, 45 * tamano, inputServicio, "Nombre del servicio (Ej: Motor V8)...", "servicio")
        dibujarEntrada(panelX + 400 * tamano, fY, 180 * tamano, 45 * tamano, inputPrecio, "Precio ($)...", "precio")
        
        local bcX, bcW = panelX + 600 * tamano, 140 * tamano
        local hoverAdd = mouseEnPosicion(bcX, fY, bcW, 45 * tamano)
        do
            local scale = hoverAdd and 1.06 or 1.0
            local w,h = bcW, 45 * tamano
            local drawW, drawH = w * scale, h * scale
            local drawX, drawY = bcX - (drawW - w) / 2, fY - (drawH - h) / 2
            dxDrawImage(drawX, drawY, drawW, drawH, "Assets/Imgs/guardar.png")
        end
end

local function onPanelClick(btn, state)
    if state ~= "down" then return end
    if not panelVisible then return end
        local cX, cY, cW, cH = panelX + panelW - 50 * tamano, panelY + 15 * tamano, 35 * tamano, 35 * tamano
        if btn == "left" and mouseEnPosicion(cX, cY, cW, cH) then
            panelVisible = false
            showCursor(false)
            toggleAllControls(true)
            inputActivo = nil
            detachPanelUI()
            return
        end

        local col1X, colY, col1W, colH = panelX + 30 * tamano, panelY + 85 * tamano, (panelW / 2) - 45 * tamano, panelH - 220 * tamano
        if mouseEnPosicion(col1X, colY, col1W, colH) then
            inputActivo = nil
            local hItem = 45 * tamano
            local maxI = math.floor((colH - 20 * tamano) / hItem)
            for i = 1, maxI do
                local idx = i + scrollFactura
                local v = serviciosCargados[idx]
                if v then
                    local rx, ry = col1X + 10 * tamano, colY + 10 * tamano + (i - 1) * hItem
                    if mouseEnPosicion(rx, ry, col1W - 20 * tamano, hItem - 8 * tamano) then
                        if btn == "left" then
                            if seleccionadosFactura[idx] then
                                -- remove selection and its quantity impact
                                local qty = seleccionadosCantidad[idx] or 1
                                seleccionadosFactura[idx] = nil
                                seleccionadosCantidad[idx] = nil
                                totalCuenta = math.max(0, totalCuenta - (v.precio * qty))
                            else
                                seleccionadosFactura[idx] = true
                                seleccionadosCantidad[idx] = 1
                                totalCuenta = totalCuenta + v.precio
                            end
                        elseif btn == "right" then
                            triggerServerEvent("borrarServicioMecanico", localPlayer, v.id)
                        end
                        return
                    end
                end
            end
            return
        end

        local col1W = (panelW / 2) - 45 * tamano
        local col2X = panelX + 30 * tamano + col1W + 30 * tamano
        if btn == "left" and mouseEnPosicion(col2X + 130 * tamano, colY + 12 * tamano, 140 * tamano, 40 * tamano) then
            inputActivo = "cliente"
            return
        end

        local bX, bY, bW, bH = col2X + col1W - 175 * tamano, colY + colH - 65 * tamano, 150 * tamano, 45 * tamano
        if btn == "left" and mouseEnPosicion(bX, bY, bW, bH) then
            inputActivo = nil
            if inputCliente == "" then
                outputChatBox("Error: Debes ingresar la ID del cliente.", 255, 50, 50)
                return
            end
            local list = {}
            for i in pairs(seleccionadosFactura) do
                local s = serviciosCargados[i]
                if s then
                    table.insert(list, { id = s.id, nombre = s.nombre, precio = s.precio, cantidad = seleccionadosCantidad[i] or 1 })
                end
            end
            if #list == 0 then
                outputChatBox("Error: Selecciona al menos un servicio.", 255, 50, 50)
                return
            end
            triggerServerEvent("generarFacturaMecanico", localPlayer, inputCliente, list)
            return
        end

        local fY = colY + colH + 45 * tamano
        if btn == "left" and mouseEnPosicion(panelX + 30 * tamano, fY, 350 * tamano, 45 * tamano) then
            inputActivo = "servicio"
            return
        end
        if btn == "left" and mouseEnPosicion(panelX + 400 * tamano, fY, 180 * tamano, 45 * tamano) then
            inputActivo = "precio"
            return
        end

        local bcX, bcW = panelX + 600 * tamano, 140 * tamano
        if btn == "left" and mouseEnPosicion(bcX, fY, bcW, 45 * tamano) then
            inputActivo = nil
            if inputServicio == "" or inputPrecio == "" then 
                 outputChatBox("Error: Completa los datos del nuevo servicio.", 255, 50, 50)
                 return 
            end
            triggerServerEvent("crearServicioMecanico", localPlayer, inputServicio, tonumber(inputPrecio))
            inputServicio, inputPrecio = "", ""
            return
        end
        inputActivo = nil
        -- pagination click handling for factura preview
        do
            local previewY = colY + 80 * tamano
            local totalSeleccionados = 0
            for _ in pairs(seleccionadosFactura) do totalSeleccionados = totalSeleccionados + 1 end
            local pageSize = 5
            local itemHeight = 55 * tamano
            local pages = math.max(1, math.ceil(totalSeleccionados / pageSize))
            local arrowW, arrowH = 36 * tamano, 28 * tamano
            local arrowY = previewY + pageSize * itemHeight
            local leftX = col2X + 25 * tamano
            local rightX = col2X + col1W - 25 * tamano - arrowW
            if btn == "left" and mouseEnPosicion(leftX, arrowY, arrowW, arrowH) then
                facturaPage = math.max(1, facturaPage - 1)
                return
            end
            if btn == "left" and mouseEnPosicion(rightX, arrowY, arrowW, arrowH) then
                facturaPage = math.min(pages, facturaPage + 1)
                return
            end
            -- handle quantity +/- clicks in the preview list
            local selIndices = {}
            for idx, _ in pairs(seleccionadosFactura) do table.insert(selIndices, idx) end
            table.sort(selIndices)
            local startI = (facturaPage - 1) * pageSize + 1
            local endI = math.min(#selIndices, startI + pageSize - 1)
            for i = startI, endI do
                local idx = selIndices[i]
                local v = serviciosCargados[idx]
                if v then
                    local dy = previewY + (i - startI) * itemHeight
                    -- compute click hitboxes for the centered qty controls (match render)
                    local minusW, minusH = 32 * tamano, 26 * tamano
                    local qtyW = 45 * tamano
                    local spacing = 10 * tamano
                    local totalWidth = minusW + spacing + qtyW + spacing + minusW
                    local baseX = col2X + (col1W - totalWidth) / 2
                    local minusX = baseX
                    local qtyX = minusX + minusW + spacing
                    local plusX = qtyX + qtyW + spacing
                    local hitY = dy + 28 * tamano
                    if btn == "left" and mouseEnPosicion(minusX, hitY, minusW, minusH) then
                        local cur = seleccionadosCantidad[idx] or 1
                        if cur > 1 then
                            seleccionadosCantidad[idx] = cur - 1
                            totalCuenta = math.max(0, totalCuenta - v.precio)
                        end
                        return
                    end
                    if btn == "left" and mouseEnPosicion(plusX, hitY, minusW, minusH) then
                        seleccionadosCantidad[idx] = (seleccionadosCantidad[idx] or 1) + 1
                        totalCuenta = totalCuenta + v.precio
                        return
                    end
                end
            end
        end
end

local function onPanelCharacter(c)
    if not panelVisible or not inputActivo then return end
    if inputActivo == "cliente" then
        if c:match("%d") and #inputCliente < 5 then inputCliente = inputCliente .. c end
    elseif inputActivo == "servicio" then
        if #inputServicio < 35 then inputServicio = inputServicio .. c end
    elseif inputActivo == "precio" then
        if c:match("%d") and #inputPrecio < 8 then inputPrecio = inputPrecio .. c end
    end
end

local function onPanelKey(key, press)
    if not panelVisible or not press then return end

    if inputActivo and key ~= "escape" then
        cancelEvent()
    end

    if key == "backspace" and inputActivo then
        if inputActivo == "cliente" then inputCliente = utf8.sub(inputCliente, 1, -2)
        elseif inputActivo == "servicio" then inputServicio = utf8.sub(inputServicio, 1, -2)
        elseif inputActivo == "precio" then inputPrecio = utf8.sub(inputPrecio, 1, -2)
        end
    end
    if key == "mouse_wheel_up" then
        scrollFactura = math.max(0, scrollFactura - 1)
    elseif key == "mouse_wheel_down" and panelVisible then
        local mI = math.floor((panelH - 220 * tamano - 20 * tamano) / (45 * tamano))
        scrollFactura = math.min(math.max(0, #serviciosCargados - mI), scrollFactura + 1)
    end
end

detachPanelUI = function()
    if renderBound then removeEventHandler("onClientRender", root, renderMechanicPanel) renderBound = false end
    if clickBound then removeEventHandler("onClientClick", root, onPanelClick) clickBound = false end
    if keyBound then removeEventHandler("onClientKey", root, onPanelKey) keyBound = false end
    if charBound then removeEventHandler("onClientCharacter", root, onPanelCharacter) charBound = false end
end

attachPanelUI = function()
    if not renderBound then addEventHandler("onClientRender", root, renderMechanicPanel, true, "low-5") renderBound = true end
    if not clickBound then addEventHandler("onClientClick", root, onPanelClick) clickBound = true end
    if not keyBound then addEventHandler("onClientKey", root, onPanelKey) keyBound = true end
    if not charBound then addEventHandler("onClientCharacter", root, onPanelCharacter) charBound = true end
end

local function setPanelOpen(open, clienteID)
    panelVisible = open == true
    showCursor(panelVisible)
    inputActivo = nil
    if panelVisible then
        seleccionadosFactura, seleccionadosCantidad = {}, {}
        totalCuenta, scrollFactura, facturaPage = 0, 0, 1
        inputCliente = tostring(clienteID or inputCliente or "")
        if clienteID ~= nil then
            inputCliente = tostring(clienteID or "")
        end
        toggleAllControls(false)
        attachPanelUI()
        triggerServerEvent("pedirServiciosFactura", localPlayer)
    else
        toggleAllControls(true)
        detachPanelUI()
    end
end

addEvent("togglePanelFactura", true)
addEventHandler("togglePanelFactura", root, function()
    setPanelOpen(not panelVisible)
end)

addEvent("abrirPanelFacturaMecanico", true)
addEventHandler("abrirPanelFacturaMecanico", root, function(clienteID)
    setPanelOpen(true, clienteID)
end)

addEvent("recibirServiciosFactura", true)
addEventHandler("recibirServiciosFactura", root, function(data)
    serviciosCargados = {}
    for i, v in ipairs(data or {}) do
        serviciosCargados[i] = {id = tonumber(v.id), nombre = v.nombre, precio = tonumber(v.precio), creadorTxt = v.creador}
    end
    scrollFactura = 0
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if panelVisible then
        showCursor(false)
        toggleAllControls(true)
    end
    detachPanelUI()
end)
