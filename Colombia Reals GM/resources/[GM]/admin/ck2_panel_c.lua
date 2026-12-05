local sw, sh = guiGetScreenSize()
local sx, sy = sw / 1920, sh / 1080

local panelData = {
    visible = false,
    foco = "jugador",
    editJugador = nil,
    editRazon = nil
}

function drawRoundedRectangle(x, y, w, h, radius, color)
    local r = math.min(radius, w * 0.5, h * 0.5)
    if r <= 0 then
        dxDrawRectangle(x, y, w, h, color)
        return
    end
    local centerW = w - r * 2
    local centerH = h - r * 2
    dxDrawRectangle(x + r, y, centerW, h, color)
    dxDrawRectangle(x, y + r, r, centerH, color)
    dxDrawRectangle(x + w - r, y + r, r, centerH, color)
    dxDrawCircle(x + r, y + r, r, 180, 270, color, nil, 32)
    dxDrawCircle(x + w - r, y + r, r, 270, 360, color, nil, 32)
    dxDrawCircle(x + w - r, y + h - r, r, 0, 90, color, nil, 32)
    dxDrawCircle(x + r, y + h - r, r, 90, 180, color, nil, 32)
end

function isCursorInArea(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

function renderPanelCK2()
    if not panelData.visible then return end

    local pw, ph = 500 * sx, 380 * sy
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    drawRoundedRectangle(px, py, pw, ph, 12 * sx, tocolor(20, 20, 25, 240))
    dxDrawRectangle(px, py, pw, 4 * sy, tocolor(220, 40, 40, 255))

    local textY = py + 20 * sy
    dxDrawText("SISTEMA DE GESTION CK2", px + 25 * sx, textY, px + pw - 25 * sx, textY + 30 * sy, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "top")

    textY = textY + 35 * sy
    local textoContexto = "Este panel permite aplicar CK2 a un personaje del servidor.\nAl aplicar el CK2, el personaje quedara bloqueado de forma permanente,\nimpidiendo que el usuario pueda volver a seleccionarlo o usarlo."
    dxDrawText(textoContexto, px + 25 * sx, textY, px + pw - 25 * sx, textY + 60 * sy, tocolor(180, 185, 195, 255), 1, "default", "center", "top")

    local inputW, inputH = pw - 50 * sx, 42 * sy
    local inputX = px + 25 * sx

    local input1Y = py + 140 * sy
    dxDrawText("JUGADOR (ID O NOMBRE):", inputX, input1Y - 20 * sy, inputX + inputW, input1Y, tocolor(220, 220, 225, 255), 1, "default-bold", "left", "top")
    
    local colorBorde1 = (panelData.foco == "jugador") and tocolor(220, 40, 40, 200) or tocolor(50, 55, 65, 180)
    drawRoundedRectangle(inputX - 2, input1Y - 2, inputW + 4, inputH + 4, 7 * sx, colorBorde1)
    drawRoundedRectangle(inputX, input1Y, inputW, inputH, 6 * sx, tocolor(30, 32, 40, 240))

    local textoJugador = guiGetText(panelData.editJugador)
    if textoJugador == "" then
        dxDrawText("Ingrese ID o nombre del jugador...", inputX + 12 * sx, input1Y, inputX + inputW, input1Y + inputH, tocolor(120, 125, 135, 255), 1, "default", "left", "center")
    else
        dxDrawText(textoJugador, inputX + 12 * sx, input1Y, inputX + inputW, input1Y + inputH, tocolor(255, 255, 255, 255), 1, "default", "left", "center")
    end

    if panelData.foco == "jugador" and math.floor(getTickCount() / 500) % 2 == 0 then
        local anchoTexto1 = dxGetTextWidth(textoJugador, 1, "default")
        local posXBarra1 = inputX + 12 * sx + anchoTexto1
        dxDrawText("|", posXBarra1, input1Y, inputX + inputW, input1Y + inputH, tocolor(255, 255, 255, 255), 1, "default", "left", "center")
    end

    local input2Y = py + 225 * sy
    dxDrawText("RAZON DEL CK2:", inputX, input2Y - 20 * sy, inputX + inputW, input2Y, tocolor(220, 220, 225, 255), 1, "default-bold", "left", "top")

    local colorBorde2 = (panelData.foco == "razon") and tocolor(220, 40, 40, 200) or tocolor(50, 55, 65, 180)
    drawRoundedRectangle(inputX - 2, input2Y - 2, inputW + 4, inputH + 4, 7 * sx, colorBorde2)
    drawRoundedRectangle(inputX, input2Y, inputW, inputH, 6 * sx, tocolor(30, 32, 40, 240))

    local textoRazon = guiGetText(panelData.editRazon)
    if textoRazon == "" then
        dxDrawText("Ingrese la razon detallada del CK2...", inputX + 12 * sx, input2Y, inputX + inputW, input2Y + inputH, tocolor(120, 125, 135, 255), 1, "default", "left", "center")
    else
        dxDrawText(textoRazon, inputX + 12 * sx, input2Y, inputX + inputW, input2Y + inputH, tocolor(255, 255, 255, 255), 1, "default", "left", "center")
    end

    if panelData.foco == "razon" and math.floor(getTickCount() / 500) % 2 == 0 then
        local anchoTexto2 = dxGetTextWidth(textoRazon, 1, "default")
        local posXBarra2 = inputX + 12 * sx + anchoTexto2
        dxDrawText("|", posXBarra2, input2Y, inputX + inputW, input2Y + inputH, tocolor(255, 255, 255, 255), 1, "default", "left", "center")
    end

    local btnW = (inputW - 15 * sx) / 2
    local btnH = 45 * sy
    local btnY = py + ph - 65 * sy

    local btnApplyX = inputX
    local isHoverApply = isCursorInArea(btnApplyX, btnY, btnW, btnH)
    local colorApply = isHoverApply and tocolor(240, 50, 50, 255) or tocolor(200, 40, 40, 230)
    drawRoundedRectangle(btnApplyX, btnY, btnW, btnH, 8 * sx, colorApply)
    dxDrawText("APLICAR CK2", btnApplyX, btnY, btnApplyX + btnW, btnY + btnH, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center")

    local btnCloseX = inputX + btnW + 15 * sx
    local isHoverClose = isCursorInArea(btnCloseX, btnY, btnW, btnH)
    local colorClose = isHoverClose and tocolor(80, 85, 95, 255) or tocolor(50, 55, 65, 230)
    drawRoundedRectangle(btnCloseX, btnY, btnW, btnH, 8 * sx, colorClose)
    dxDrawText("CERRAR", btnCloseX, btnY, btnCloseX + btnW, btnY + btnH, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center")
end

function abrirPanelCK2()
    if panelData.visible then return end

    panelData.visible = true
    panelData.foco = "jugador"
    showCursor(true)
    guiSetInputMode("no_binds")

    if not isElement(panelData.editJugador) then
        panelData.editJugador = guiCreateEdit(-1000, -1000, 10, 10, "", false)
        panelData.editRazon = guiCreateEdit(-1000, -1000, 10, 10, "", false)
    else
        guiSetText(panelData.editJugador, "")
        guiSetText(panelData.editRazon, "")
    end

    guiBringToFront(panelData.editJugador)
    addEventHandler("onClientRender", root, renderPanelCK2)
end

function cerrarPanelCK2()
    if not panelData.visible then return end

    panelData.visible = false
    showCursor(false)
    guiSetInputMode("allow_binds")

    if isElement(panelData.editJugador) then
        destroyElement(panelData.editJugador)
        destroyElement(panelData.editRazon)
        panelData.editJugador = nil
        panelData.editRazon = nil
    end

    removeEventHandler("onClientRender", root, renderPanelCK2)
end

function handleClickPanelCK2(btn, state)
    if btn ~= "left" or state ~= "down" or not panelData.visible then return end

    local pw, ph = 500 * sx, 380 * sy
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    local inputW, inputH = pw - 50 * sx, 42 * sy
    local inputX = px + 25 * sx
    local input1Y = py + 140 * sy
    local input2Y = py + 225 * sy

    if isCursorInArea(inputX, input1Y, inputW, inputH) then
        panelData.foco = "jugador"
        guiBringToFront(panelData.editJugador)
        return
    end

    if isCursorInArea(inputX, input2Y, inputW, inputH) then
        panelData.foco = "razon"
        guiBringToFront(panelData.editRazon)
        return
    end

    local btnW = (inputW - 15 * sx) / 2
    local btnH = 45 * sy
    local btnY = py + ph - 65 * sy

    local btnApplyX = inputX
    if isCursorInArea(btnApplyX, btnY, btnW, btnH) then
        local jugador = guiGetText(panelData.editJugador)
        local razon = guiGetText(panelData.editRazon)

        if #jugador < 1 then
            outputChatBox("Debes especificar un jugador o ID valido.", 255, 50, 50)
            return
        end

        if #razon < 3 then
            outputChatBox("Debes especificar una razon valida para el CK2.", 255, 50, 50)
            return
        end

        triggerServerEvent("admin:aplicarCK2DesdePanel", localPlayer, jugador, razon)
        cerrarPanelCK2()
        return
    end

    local btnCloseX = inputX + btnW + 15 * sx
    if isCursorInArea(btnCloseX, btnY, btnW, btnH) then
        cerrarPanelCK2()
        return
    end
end

addEvent("admin:abrirPanelCK2", true)
addEventHandler("admin:abrirPanelCK2", root, abrirPanelCK2)

addEventHandler("onClientClick", root, handleClickPanelCK2)
