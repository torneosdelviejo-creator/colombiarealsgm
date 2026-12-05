local sw, sh = guiGetScreenSize()
local relX, relY = (sw / 1920), (sh / 1080)
local panelW, panelH = 1050 * relX, 680 * relY
local panelX, panelY = (sw - panelW) / 2, (sh - panelH) / 2
local miniW, miniH = 480 * relX, 330 * relY
local miniX, miniY = (sw - miniW) / 2, (sh - miniH) / 2
local visible = false
local miniVisible = false
local currentTab = "llamados"
local activeCalls = {}
local completedCalls = {}
local selectedCallID = nil
local activeRoute = nil
local routeMarker = nil
local activeService = "medico"
local medicPacienteBlip = nil -- blip MTA (radar + maximap F11)

local function svcCfg()
    return (AvisosServices and AvisosServices[activeService]) or ConfigMeca
end

local function applyServiceBrand()
    local cfg = svcCfg()
    ConfigMeca.NotifyTitle = cfg.NotifyTitle
    ConfigMeca.NotifyTitlePatient = cfg.NotifyTitlePatient
    ConfigMeca.NotifyAnchor = cfg.NotifyAnchor
    ConfigMeca.NotifyDurationMs = cfg.NotifyDurationMs
    ConfigMeca.AlertSoundPath = cfg.AlertSoundPath
    ConfigMeca.AlertSoundDurationMs = cfg.AlertSoundDurationMs
    ConfigMeca.AlertSoundVolume = cfg.AlertSoundVolume
    ConfigMeca.DistanciaFinalizacion = cfg.DistanciaFinalizacion
    ConfigMeca.RutaMarkerColor = cfg.RutaMarkerColor
    ConfigMeca.AccentColor = cfg.AccentColor
    ConfigMeca.BlipIconPaciente = cfg.BlipIconPaciente
    ConfigMeca.AllowDelete = cfg.AllowDelete
end
local scrollPos = 0
local fontHead, fontSub, fontTab, fontRow, fontBtn
local shader = nil

local function findActiveCallById(callId)
    for _, call in ipairs(activeCalls) do
        if call.id == callId then
            return call
        end
    end
    return nil
end

local function canTakeCall(call)
    return call and (call.status or "Esperando") == "Esperando"
end

local function getNotifyExtra()
    return {
        anchor = ConfigMeca.NotifyAnchor or "left-center",
        duration = tonumber(ConfigMeca.NotifyDurationMs) or 4000,
    }
end

local function notify(kind, text)
    local title = ConfigMeca.NotifyTitle or "Central SURA"
    local opts = getNotifyExtra()
    local ok = pcall(function()
        if kind == "success" then
            exports.crp_notify:AddSuccess(title, text, opts)
        elseif kind == "error" then
            exports.crp_notify:AddError(title, text, opts)
        elseif kind == "warning" then
            exports.crp_notify:AddWarning(title, text, opts)
        else
            exports.crp_notify:AddInfo(title, text, opts)
        end
    end)

    if not ok then
        outputChatBox(text, 255, 255, 255, true)
    end
end

local alertSound = nil
local alertSoundTimer = nil

local function stopAlertSound()
    if isTimer(alertSoundTimer) then
        killTimer(alertSoundTimer)
        alertSoundTimer = nil
    end
    if isElement(alertSound) and getElementType(alertSound) == "sound" then
        stopSound(alertSound)
    end
    alertSound = nil
end

local function playAlertSound()
    stopAlertSound()

    local path = ConfigMeca.AlertSoundPath or "Assets/sound/avisos_sura.mp3"
    local duration = tonumber(ConfigMeca.AlertSoundDurationMs) or 4500
    local volume = tonumber(ConfigMeca.AlertSoundVolume) or 0.85

    alertSound = playSound(path, true)
    if not isElement(alertSound) then
        return
    end

    setSoundVolume(alertSound, volume)
    alertSoundTimer = setTimer(stopAlertSound, duration, 1)
end

local function loadFonts()
    if not fontHead then
        fontHead = dxCreateFont(ConfigMeca.FontPath, 30 * relY) or "default-bold"
        fontSub = dxCreateFont(ConfigMeca.FontPath, 10 * relY) or "default"
        fontTab = dxCreateFont(ConfigMeca.FontPath, 13 * relY) or "default-bold"
        fontRow = dxCreateFont(ConfigMeca.FontPath, 12 * relY) or "default"
        fontBtn = dxCreateFont(ConfigMeca.FontPath, 13 * relY) or "default-bold"
    end
end

function dxDrawBordosRectangle(x, y, width, height, color, borderColor, radius, borderSize, postGUI)
    radius = radius or 5
    borderSize = borderSize or 1
    local innerX = x + borderSize
    local innerY = y + borderSize
    local innerWidth = width - (borderSize * 2)
    local innerHeight = height - (borderSize * 2)
    dxDrawRectangle(x + radius, y, width - radius * 2, height, borderColor, postGUI)
    dxDrawRectangle(x, y + radius, radius, height - radius * 2, borderColor, postGUI)
    dxDrawRectangle(x + width - radius, y + radius, radius, height - radius * 2, borderColor, postGUI)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + width - radius, y + radius, radius, 270, 360, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + radius, y + height - radius, radius, 90, 180, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + width - radius, y + height - radius, radius, 0, 90, borderColor, borderColor, 8, 1, postGUI)
    dxDrawRectangle(innerX + radius, innerY, innerWidth - radius * 2, innerHeight, color, postGUI)
    dxDrawRectangle(innerX, innerY + radius, radius, innerHeight - radius * 2, color, postGUI)
    dxDrawRectangle(innerX + innerWidth - radius, innerY + radius, radius, innerHeight - radius * 2, color, postGUI)
    dxDrawCircle(innerX + radius, innerY + radius, radius, 180, 270, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + innerWidth - radius, innerY + radius, radius, 270, 360, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + radius, innerY + innerHeight - radius, radius, 90, 180, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + innerWidth - radius, innerY + innerHeight - radius, radius, 0, 90, color, color, 8, 1, postGUI)
end

local function drawShaderBackground(x, y, w, h, radius, borderCol, borderSize, alpha, fallbackCol)
    if shader then
        dxSetShaderValue(shader, "gSize", w - (borderSize * 2), h - (borderSize * 2))
        dxSetShaderValue(shader, "gRadius", radius or (15 * relY))
        dxDrawBordosRectangle(x, y, w, h, tocolor(0, 0, 0, 0), borderCol, radius, borderSize, true)
        dxDrawImage(x + borderSize, y + borderSize, w - (borderSize * 2), h - (borderSize * 2), shader, 0, 0, 0, tocolor(255, 255, 255, alpha or 220), true)
    else
        dxDrawBordosRectangle(x, y, w, h, fallbackCol or tocolor(20, 20, 20, 230), borderCol, radius, borderSize, true)
    end
end

local function renderLlamados()
    if not visible then return end
    loadFonts()
    if not shader then shader = dxCreateShader("Assets/Shader/Degrade.fx") end
    
    local accent = tocolor(unpack(ConfigMeca.AccentColor))
    local bCol = tocolor(65, 65, 65, 255)
    
    drawShaderBackground(panelX, panelY, panelW, panelH, 18 * relY, bCol, 2, 235, tocolor(10, 10, 10, 240))
    
    local headerH = 135 * relY
    local headerX, headerY, headerW = panelX + 40 * relX, panelY + 30 * relY, panelW - 80 * relX
    drawShaderBackground(headerX, headerY, headerW, headerH, 12 * relY, tocolor(60, 60, 60, 150), 1, 120, tocolor(20, 20, 20, 200))

    dxDrawText("The Reals", headerX + 35 * relX, headerY + 20 * relY, nil, nil, accent, 1, fontHead, "left", "top", false, false, true)
    local brand = (svcCfg() and svcCfg().Brand) or "Medical"
    dxDrawText(brand, headerX + 35 * relX, headerY + 58 * relY, nil, nil, tocolor(220, 220, 220, 255), 0.65, fontHead, "left", "top", false, false, true)
    
    local desc = activeService == "mecanico"
        and "Gestion centralizada de reportes mecanicos. Atiende solicitudes en tiempo real y revisa el historial."
        or "Gestion centralizada de reportes medicos. Atiende solicitudes en tiempo real y revisa el historial."
    dxDrawText(desc, headerX + 35 * relX, headerY + 100 * relY, headerX + headerW/2 + 30 * relX, nil, tocolor(120, 120, 120, 255), 0.9, fontSub, "left", "top", true, false, true)

    local mx, my = getCursorPosition()
    if mx then mx, my = mx * sw, my * sh else mx, my = -1, -1 end

    local tabW, tabH = 190 * relX, 50 * relY
    local tabAreaX = headerX + headerW - (tabW * 2) - 35 * relX
    local tabs = {{id = "llamados", name = "SOLICITUDES"}, {id = "history", name = "HISTORIAL"}}
    
    for i, tab in ipairs(tabs) do
        local tX = tabAreaX + (i-1) * (tabW + 15 * relX)
        local tY = headerY + (headerH - tabH) / 2
        local tAct = currentTab == tab.id
        local thvr = mx >= tX and mx <= tX + tabW and my >= tY and my <= tY + tabH
        
        dxDrawBordosRectangle(tX, tY, tabW, tabH, tAct and tocolor(40, 40, 40, 255) or tocolor(25, 25, 25, 180), tAct and accent or tocolor(75, 75, 75, 120), 10 * relY, 1, true)
        dxDrawText(tab.name, tX, tY, tX + tabW, tY + tabH, tAct and tocolor(255, 255, 255, 255) or tocolor(120, 120, 120, 255), 1, fontTab, "center", "center", false, false, true)
    end

    local tableY = headerY + headerH + 30 * relY
    local tableW = panelW - 80 * relX
    local tableH = panelH - headerH - 175 * relY
    
    drawShaderBackground(panelX + 40 * relX, tableY, tableW, tableH, 12 * relY, tocolor(50, 50, 50, 150), 1, 90, tocolor(15, 15, 15, 150))

    if currentTab == "llamados" then
        dxDrawText("Click izquierdo: atender | Click derecho: borrar solicitud", panelX + 70 * relX, tableY - 22 * relY, panelX + panelW - 70 * relX, tableY, tocolor(170, 170, 170, 220), 1, fontSub, "right", "center", false, false, true)
    end

    local headerCols = {}
    if currentTab == "llamados" then
        headerCols = {
            {name = "ID", w = 0.05},
            {name = "SOLICITANTE", w = 0.22},
            {name = "ZONA", w = 0.24},
            {name = "ESTADO", w = 0.14},
            {name = "HORA", w = 0.15},
            {name = "EXPIRA", w = 0.2}
        }
    else
        headerCols = {
            {name = "CLIENTE", w = 0.25},
            {name = "MEDICO", w = 0.25},
            {name = "ZONA", w = 0.3},
            {name = "CERRADO", w = 0.2}
        }
    end

    local hX = panelX + 70 * relX
    local hY = tableY + 15 * relY
    dxDrawRectangle(hX - 5 * relX, hY - 5 * relY, tableW - 50 * relX, 35 * relY, tocolor(40, 40, 40, 150), true)
    for _, col in ipairs(headerCols) do
        local colW = (tableW - 80 * relX) * col.w
        dxDrawText(col.name, hX, hY, hX + colW, hY + 25 * relY, accent, 1, fontTab, "left", "center", false, false, true)
        hX = hX + colW
    end

    local curList = currentTab == "llamados" and activeCalls or completedCalls
    local rowY = hY + 45 * relY
    local rowH = 85 * relY
    local maxVisible = 3
    for i=1, maxVisible do
        local idx = i + scrollPos
        local call = curList[idx]
        if call then
            local rY = rowY + (i-1) * (rowH + 12 * relY)
            local rX = panelX + 65 * relX
            local rW = tableW - 50 * relX
            local hvr = mx >= rX and mx <= rX + rW and my >= rY and my <= rY + rowH
            
            local rBG = hvr and tocolor(ConfigMeca.AccentColor[1], ConfigMeca.AccentColor[2], ConfigMeca.AccentColor[3], 45) or tocolor(25, 25, 25, 220)
            dxDrawBordosRectangle(rX, rY, rW, rowH, rBG, hvr and accent or tocolor(55, 55, 55, 150), 10 * relY, 1, true)
            
            local curX = rX + 20 * relX
            local tColW = tableW - 80 * relX
            if currentTab == "llamados" then
                local colWidths = {tColW * 0.05, tColW * 0.22, tColW * 0.24, tColW * 0.14, tColW * 0.15, tColW * 0.2}
                local status = call.status or "Esperando"
                local statusColor = status == "Esperando" and tocolor(0, 255, 130, 255) or tocolor(255, 180, 80, 255)
                dxDrawText(call.id, curX, rY, curX + colWidths[1], rY + rowH, tocolor(255, 255, 255, 255), 1, fontRow, "left", "center", false, false, true)
                curX = curX + colWidths[1]
                dxDrawText(call.clientName:upper(), curX, rY, curX + colWidths[2], rY + rowH, tocolor(210, 210, 210, 255), 1, fontRow, "left", "center", true, false, true)
                curX = curX + colWidths[2]
                dxDrawText(call.zone:upper(), curX, rY, curX + colWidths[3], rY + rowH, tocolor(150, 150, 150, 255), 1, fontRow, "left", "center", true, false, true)
                curX = curX + colWidths[3]
                dxDrawText(status:upper(), curX, rY, curX + colWidths[4], rY + rowH, statusColor, 1, fontRow, "left", "center", false, false, true)
                curX = curX + colWidths[4]
                dxDrawText(call.timeStr, curX, rY, curX + colWidths[5], rY + rowH, tocolor(130, 130, 130, 255), 0.95, fontRow, "left", "center", false, false, true)
                curX = curX + colWidths[5]
                dxDrawText(call.expiryStr, curX, rY, curX + colWidths[6], rY + rowH, tocolor(255, 100, 0, 255), 1, fontRow, "left", "center", false, false, true)
            else
                local colWidths = {tColW * 0.25, tColW * 0.25, tColW * 0.3, tColW * 0.2}
                dxDrawText(call.clientName:upper(), curX, rY, curX + colWidths[1], rY + rowH, tocolor(210, 210, 210, 255), 1, fontRow, "left", "center", true, false, true)
                curX = curX + colWidths[1]
                local assignee = call.medicoName or call.mecaName or "Sin asignar"
                dxDrawText(tostring(assignee):upper(), curX, rY, curX + colWidths[2], rY + rowH, accent, 1, fontRow, "left", "center", true, false, true)
                curX = curX + colWidths[2]
                dxDrawText(call.zone:upper(), curX, rY, curX + colWidths[3], rY + rowH, tocolor(150, 150, 150, 255), 1, fontRow, "left", "center", true, false, true)
                curX = curX + colWidths[3]
                dxDrawText(call.finishTime, curX, rY, curX + colWidths[4], rY + rowH, tocolor(0, 255, 130, 255), 0.95, fontRow, "left", "center", false, false, true)
            end
        end
    end

    if #curList > maxVisible then
        local scrollW = 4 * relX
        local scrollX = panelX + panelW - 55 * relX
        local scrollY = rowY
        local scrollH = (maxVisible * rowH) + ((maxVisible - 1) * 12 * relY)
        dxDrawRectangle(scrollX, scrollY, scrollW, scrollH, tocolor(30, 30, 30, 180), true)
        local barH = scrollH * (maxVisible / #curList)
        local barY = scrollY + (scrollH - barH) * (scrollPos / (#curList - maxVisible))
        dxDrawRectangle(scrollX, barY, scrollW, barH, accent, true)
    end
end

local function renderMiniConfirm()
    if not miniVisible or not selectedCallID then return end
    loadFonts()
    local accent = tocolor(unpack(ConfigMeca.AccentColor))
    
    drawShaderBackground(miniX, miniY, miniW, miniH, 15 * relY, tocolor(85, 85, 85, 255), 2, 250, tocolor(15, 15, 15, 250))
    
    local selCall = findActiveCallById(selectedCallID)

    if not selCall or not canTakeCall(selCall) then
        miniVisible = false
        visible = true
        selectedCallID = nil
        return
    end
    
    if selCall then
        dxDrawText("CONFIRMACION DE ATENCION", miniX, miniY + 40 * relY, miniX + miniW, nil, accent, 1.2, fontTab, "center", "top", false, false, true)
        
        local infoY = miniY + 100 * relY
        dxDrawText("SOLICITANTE: " .. selCall.clientName:upper(), miniX + 50 * relX, infoY, nil, nil, tocolor(255, 255, 255, 255), 1, fontRow, "left", "top", false, false, true)
        dxDrawText("ZONA: " .. selCall.zone:upper(), miniX + 50 * relX, infoY + 32 * relY, nil, nil, tocolor(180, 180, 180, 255), 1, fontSub, "left", "top", false, false, true)
        dxDrawText("MENSAJE: " .. selCall.message, miniX + 50 * relX, infoY + 65 * relY, miniX + miniW - 50 * relX, nil, tocolor(150, 150, 150, 255), 1, fontSub, "left", "top", true, false, true)
        
        local mx, my = getCursorPosition()
        if mx then mx, my = mx * sw, my * sh else mx, my = -1, -1 end
        
        local btnW, btnH = 175 * relX, 55 * relY
        local btnY = miniY + miniH - 85 * relY
        
        local hvrC = mx >= miniX + 45 * relX and mx <= miniX + 45 * relX + btnW and my >= btnY and my <= btnY + btnH
        dxDrawBordosRectangle(miniX + 45 * relX, btnY, btnW, btnH, hvrC and accent or tocolor(35, 35, 35, 255), tocolor(75, 75, 75, 100), 10 * relY, 1, true)
        dxDrawText("ATENDER", miniX + 45 * relX, btnY, miniX + 45 * relX + btnW, btnY + btnH, hvrC and tocolor(255, 255, 255, 255) or tocolor(210, 210, 210, 255), 1, fontBtn, "center", "center", false, false, true)
        
        local hvrX = mx >= miniX + miniW - btnW - 45 * relX and mx <= miniX + miniW - 45 * relX and my >= btnY and my <= btnY + btnH
        dxDrawBordosRectangle(miniX + miniW - btnW - 45 * relX, btnY, btnW, btnH, hvrX and tocolor(200, 0, 0, 200) or tocolor(35, 35, 35, 255), tocolor(75, 75, 75, 100), 10 * relY, 1, true)
        dxDrawText("CANCELAR", miniX + miniW - btnW - 45 * relX, btnY, miniX + miniW - 45 * relX, btnY + btnH, hvrX and tocolor(255, 255, 255, 255) or tocolor(210, 210, 210, 255), 1, fontBtn, "center", "center", false, false, true)
    end
end

local function getRouteBannerTop()
    local top = 50 * relY
    local hudRes = getResourceFromName("crp_hud_pro")
    if hudRes and getResourceState(hudRes) == "running" then
        local ok, bottom = pcall(function()
            return exports.crp_hud_pro:getLogoBottom()
        end)
        if ok and type(bottom) == "number" and bottom > 0 then
            -- Debajo del logo centrado de crp_hud_pro (+ margen)
            top = bottom + 14 * relY
        end
    end
    return top
end

local function renderRoute()
    if not activeRoute then return end
    loadFonts()
    local cx, cy, cz = getElementPosition(localPlayer)
    local tx, ty, tz = activeRoute.pos[1], activeRoute.pos[2], activeRoute.pos[3]
    local dist = getDistanceBetweenPoints3D(cx, cy, cz, tx, ty, tz)
    
    local accent = tocolor(unpack(ConfigMeca.AccentColor))
    local bCol = tocolor(60, 60, 60, 255)
    local routeTop = getRouteBannerTop()
    local bannerH = 90 * relY
    
    drawShaderBackground(sw/2 - 180*relX, routeTop, 360*relX, bannerH, 15*relY, bCol, 1, 245, tocolor(20, 20, 20, 245))
    dxDrawText(activeRoute.clientName:upper(), sw/2, routeTop + 15*relY, nil, nil, tocolor(255, 255, 255, 255), 1, fontTab, "center", "top", false, false, true)
    dxDrawText(math.floor(dist) .. " METROS", sw/2, routeTop + 48*relY, nil, nil, accent, 1.1, fontTab, "center", "top", false, false, true)
    
    if dist < ConfigMeca.DistanciaFinalizacion and not visible and not miniVisible then
        drawShaderBackground(sw/2 - 250*relX, sh - 180*relY, 500*relX, 100*relY, 18*relY, bCol, 1, 250, tocolor(15, 15, 15, 255))
        dxDrawText("LLEGADA AL PUNTO", sw/2, sh - 155*relY, nil, nil, tocolor(255, 255, 255, 255), 1.15, fontTab, "center", "top", false, false, true)
        dxDrawText("MANTEN 'H' PARA FINALIZAR SERVICIO", sw/2, sh - 120*relY, nil, nil, tocolor(0, 255, 130, 230), 0.9, fontTab, "center", "top", false, false, true)
    end
end

----------------------------------------------------------------
-- Render solo si hay panel, confirmación o ruta activa (IPB en idle ~0)
----------------------------------------------------------------
local renderHandlerActive = false

local function updateLayoutFromScreen()
    sw, sh = guiGetScreenSize()
    relX, relY = (sw / 1920), (sh / 1080)
    panelW, panelH = 1050 * relX, 680 * relY
    panelX, panelY = (sw - panelW) / 2, (sh - panelH) / 2
    miniW, miniH = 480 * relX, 330 * relY
    miniX, miniY = (sw - miniW) / 2, (sh - miniH) / 2
end

local function renderMain()
    renderLlamados()
    renderMiniConfirm()
    renderRoute()
    if not visible and not miniVisible and not activeRoute and renderHandlerActive then
        removeEventHandler("onClientRender", root, renderMain)
        renderHandlerActive = false
    end
end

local function attachMedRenderIfNeeded()
    if not (visible or miniVisible or activeRoute) then
        return
    end
    if not renderHandlerActive then
        updateLayoutFromScreen()
        addEventHandler("onClientRender", root, renderMain)
        renderHandlerActive = true
    end
end

addEventHandler("onClientRestore", root, function()
    if renderHandlerActive then
        updateLayoutFromScreen()
    end
end)

addEventHandler("onClientKey", root, function(btn, state)
    if (visible or miniVisible) and state then
        local curList = currentTab == "llamados" and activeCalls or completedCalls
        local maxVisible = 3
        if btn == "mouse_wheel_up" then scrollPos = math.max(0, scrollPos - 1)
        elseif btn == "mouse_wheel_down" then scrollPos = math.min(math.max(0, #curList - maxVisible), scrollPos + 1) end
    end
    if btn == "backspace" and state then
        if visible or miniVisible then
            visible = false
            miniVisible = false
            showCursor(false)
        end
    end
    if btn == "h" and state and activeRoute then
        local cx, cy, cz = getElementPosition(localPlayer)
        local tx, ty, tz = activeRoute.pos[1], activeRoute.pos[2], activeRoute.pos[3]
        if getDistanceBetweenPoints3D(cx, cy, cz, tx, ty, tz) < ConfigMeca.DistanciaFinalizacion then
            triggerServerEvent("Avisos:FinishCall", localPlayer, activeService, activeRoute.id)
            activeRoute = nil
            if isElement(routeMarker) then destroyElement(routeMarker) end
            notify("success", "Gestion de servicio finalizada con exito.")
        end
    end
end)

addEventHandler("onClientClick", root, function(btn, state)
    if state ~= "down" then return end
    local mx, my = getCursorPosition()
    if not mx then return end
    mx, my = mx * sw, my * sh
    
    if visible then
        local headerH = 135 * relY
        local headerX, headerY, headerW = panelX + 40 * relX, panelY + 30 * relY, panelW - 80 * relX
        local tabW, tabH = 190 * relX, 50 * relY
        local tabAreaX = headerX + headerW - (tabW * 2) - 35 * relX
        for i=1, 2 do
            local tX = tabAreaX + (i-1) * (tabW + 15 * relX)
            local tY = headerY + (headerH - tabH) / 2
            if mx >= tX and mx <= tX + tabW and my >= tY and my <= tY + tabH then
                currentTab = i == 1 and "llamados" or "history"
                selectedCallID = nil
                scrollPos = 0
                return
            end
        end
        
        local tableY = headerY + headerH + 30 * relY
        local rowY = tableY + 60 * relY
        local curList = currentTab == "llamados" and activeCalls or completedCalls
        local rowH = 85 * relY
        local maxVisible = 3
        for i=1, maxVisible do
            local idx = i + scrollPos
            local call = curList[idx]
            if call then
                local rY = rowY + (i-1) * (rowH + 12 * relY)
                local rX = panelX + 65 * relX
                local rW = (panelW - 80 * relX) - 50 * relX
                if mx >= rX and mx <= rX + rW and my >= rY and my <= rY + rowH then 
                    if btn == "right" and currentTab == "llamados" and ConfigMeca.AllowDelete ~= false then
                        triggerServerEvent("Avisos:DeleteCall", localPlayer, activeService, call.id)
                        return
                    end
                    if btn == "left" and currentTab == "llamados" and canTakeCall(call) then
                        selectedCallID = call.id
                        visible = false
                        miniVisible = true
                        attachMedRenderIfNeeded()
                    elseif btn == "left" and currentTab == "llamados" and not canTakeCall(call) then
                        notify("warning", "Ese reporte ya fue tomado.")
                    end
                    return 
                end
            end
        end
    elseif miniVisible then
        local btnW, btnH = 175 * relX, 55 * relY
        local btnY = miniY + miniH - 85 * relY
        
        if mx >= miniX + 45 * relX and mx <= miniX + 45 * relX + btnW and my >= btnY and my <= btnY + btnH then
            local selCall = findActiveCallById(selectedCallID)
            if not canTakeCall(selCall) then
                notify("warning", "Ese reporte ya no esta disponible.")
                miniVisible = false
                visible = true
                selectedCallID = nil
                return
            end
            triggerServerEvent("Avisos:TakeCall", localPlayer, activeService, selectedCallID)
            miniVisible = false
            showCursor(false)
        elseif mx >= miniX + miniW - btnW - 45 * relX and mx <= miniX + miniW - 45 * relX and my >= btnY and my <= btnY + btnH then
            miniVisible = false
            visible = true
        end
    end
end)

addEvent("Avisos:ReceiveCalls", true)
addEventHandler("Avisos:ReceiveCalls", root, function(serviceId, a, c)
    if serviceId then
        activeService = serviceId
        applyServiceBrand()
    end
    if selectedCallID and miniVisible then
        local stillAvailable = false
        for _, call in ipairs(a or {}) do
            if call.id == selectedCallID and canTakeCall(call) then
                stillAvailable = true
                break
            end
        end
        if not stillAvailable then
            notify("warning", "Otro unidad tomo ese reporte antes que tu.")
            miniVisible = false
            visible = true
            selectedCallID = nil
        end
    end

    activeCalls = a or {}
    completedCalls = c or {}

    if activeRoute then
        local stillExists = false
        for _, call in ipairs(activeCalls) do
            if call.id == activeRoute.id then
                stillExists = true
                break
            end
        end
        if not stillExists then
            activeRoute = nil
            if isElement(routeMarker) then destroyElement(routeMarker) end
        end
    end
end)

addEvent("Avisos:StartRoute", true)
addEventHandler("Avisos:StartRoute", root, function(serviceId, call)
    if serviceId then activeService = serviceId applyServiceBrand() end
    activeRoute = call
    if isElement(routeMarker) then destroyElement(routeMarker) end
    local routePos = call.routePos or call.pos
    local routeDim = call.routeDim or call.dim
    local routeInt = call.routeInt or call.int
    routeMarker = createMarker(routePos[1], routePos[2], routePos[3] - 1.5, "checkpoint", 8.0, unpack(ConfigMeca.RutaMarkerColor))
    setElementDimension(routeMarker, routeDim)
    setElementInterior(routeMarker, routeInt)
    attachMedRenderIfNeeded()
end)

addEvent("Avisos:SetGPSRoute", true)
addEventHandler("Avisos:SetGPSRoute", root, function(serviceId, x, y)
    if source ~= localPlayer then return end
end)

addEvent("Avisos:SetBlipPaciente", true)
addEventHandler("Avisos:SetBlipPaciente", root, function(serviceId, callId, x, y, z, icon)
    if source ~= localPlayer then return end
    if isElement(medicPacienteBlip) then destroyElement(medicPacienteBlip) end
    -- createBlip solo admite 0–63; iconos > 63 (p.ej. 68.png del radar) van por elementData.
    local iconId = tonumber(icon) or ConfigMeca.BlipIconPaciente or 41
    local nativeIcon = (iconId >= 0 and iconId <= 63) and iconId or 0
    medicPacienteBlip = createBlip(x, y, z or 0, nativeIcon, 2, 255, 80, 80, 255)
    if iconId > 63 and isElement(medicPacienteBlip) then
        setElementData(medicPacienteBlip, "radarIcon", iconId, false)
    end
end)

addEvent("Avisos:ClearGPSRoute", true)
addEventHandler("Avisos:ClearGPSRoute", root, function(serviceId)
    if source ~= localPlayer then return end
    if isElement(medicPacienteBlip) then
        destroyElement(medicPacienteBlip)
        medicPacienteBlip = nil
    end
    if isElement(routeMarker) then destroyElement(routeMarker) routeMarker = nil end
    activeRoute = nil
end)

addEvent("Avisos:OpenPanel", true)
addEventHandler("Avisos:OpenPanel", root, function(serviceId, a, c)
    if serviceId then activeService = serviceId applyServiceBrand() end
    activeCalls = a or {}
    completedCalls = c or {}
    visible = true
    currentTab = "llamados"
    showCursor(true)
    scrollPos = 0
    attachMedRenderIfNeeded()
end)

addEvent("Avisos:PlayAlertSound", true)
addEventHandler("Avisos:PlayAlertSound", root, function(serviceId)
    if source ~= localPlayer then return end
    if serviceId then activeService = serviceId applyServiceBrand() end
    if svcCfg().AlertSound then
        playAlertSound()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("Avisos:SyncData", localPlayer, "medico")
    triggerServerEvent("Avisos:SyncData", localPlayer, "mecanico")
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopAlertSound()
    if renderHandlerActive then
        removeEventHandler("onClientRender", root, renderMain)
        renderHandlerActive = false
    end
end)

