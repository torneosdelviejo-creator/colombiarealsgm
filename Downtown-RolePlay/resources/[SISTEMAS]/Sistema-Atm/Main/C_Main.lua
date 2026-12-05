local sw, sh = guiGetScreenSize()
local relX, relY = (sw/1920), (sh/1080)
local res = ":" .. getResourceName(getThisResource()) .. "/"

local visible = false
local currentTab = "dashboard"
local alpha = 0
local roundShader = dxCreateShader("Assets/Fx/rounded.fx")
local fontLogo = dxCreateFont("Assets/Fonts/FontSamu.ttf", 28*relY) or "default-bold"
local fontTab = dxCreateFont("Assets/Fonts/FontSamu.ttf", 11*relY) or "default-bold"
local fontTitle = dxCreateFont("Assets/Fonts/FontSamu.ttf", 26*relY) or "default-bold"
local fontNormal = dxCreateFont("Assets/Fonts/FontSamu.ttf", 10*relY) or "default-bold"
local fontBig = dxCreateFont("Assets/Fonts/FontSamu.ttf", 14*relY) or "default-bold"

local editAmount = ""
local isEditing = false
local activeEdit = "amount"
local scrollPos = 0
local maxScroll = 0

local clientBankMoney = 0
local clientTransactions = {}
local clientLastLogin = "Cargando..."

local hackActive = false
local hackProgress = 0
local hackMessage = ""
local serverRobberyStart = 0
local policeCount = 0

local exoticHacking = false
local hackStartTime = 0
local hackCharIndex = 0
local hackLastStep = 0
local hackCurrentMsg = ""
local hackTerminalLines = {}

local hackPhase = 1
local skillMarkerPos = 0
local skillMarkerDir = 1
local skillTargetPos = 0.5
local skillHits = 0
local skillRandOffset = 0

local uiWidth, uiHeight = 1000 * relX, 650 * relY
local uiX, uiY = (sw - uiWidth) / 2, (sh - uiHeight) / 2
local sidebarWidth = 220 * relX

local renderHandlerAttached = false
local policeTimerRef = nil

local function stopPoliceRefreshTimer()
    if policeTimerRef and isTimer(policeTimerRef) then
        killTimer(policeTimerRef)
    end
    policeTimerRef = nil
end

local function updatePoliceRefreshTimer()
    if visible and currentTab == "robbery" then
        if not policeTimerRef or not isTimer(policeTimerRef) then
            policeTimerRef = setTimer(function()
                if visible and currentTab == "robbery" then
                    triggerServerEvent("atm:requestPoliceCount", localPlayer)
                end
            end, 3000, 0)
        end
    else
        stopPoliceRefreshTimer()
    end
end

local renderClient
local function ensureRenderHandler()
    if not renderHandlerAttached then
        addEventHandler("onClientRender", root, renderClient)
        renderHandlerAttached = true
    end
end

local function tryDetachRenderHandler()
    if visible or exoticHacking or alpha > 0 then
        return
    end
    if renderHandlerAttached then
        removeEventHandler("onClientRender", root, renderClient)
        renderHandlerAttached = false
    end
end

function setVisible(state)
    visible = state
    showCursor(state)
    if state then
        currentTab = "dashboard"
        exoticHacking = false
        hackPhase = 1
        skillHits = 0
        triggerServerEvent("Crp:RequestAtmSync", localPlayer)
        ensureRenderHandler()
    else
        isEditing = false
        hackActive = false
    end
    scrollPos = 0
    updatePoliceRefreshTimer()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    serverRobberyStart = 0
    policeCount = 0
end)

addEvent("Crp:ReceiveAtmSync", true)
addEventHandler("Crp:ReceiveAtmSync", root, function(balance, tx, lastLogin)
    clientBankMoney = balance
    clientTransactions = tx
    clientLastLogin = lastLogin
end)

local function dxDrawBordosRectangle(x, y, width, height, color, borderColor, radius, borderSize, postGUI)
    radius = radius or 5
    borderSize = borderSize or 1
    local radius2 = radius * 2
    local innerX = x + borderSize
    local innerY = y + borderSize
    local innerWidth = width - (borderSize * 2)
    local innerHeight = height - (borderSize * 2)
    dxDrawRectangle(x + radius, y, width - radius2, height, borderColor, postGUI)
    dxDrawRectangle(x, y + radius, radius, height - radius2, borderColor, postGUI)
    dxDrawRectangle(x + width - radius, y + radius, radius, height - radius2, borderColor, postGUI)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + width - radius, y + radius, radius, 270, 360, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + radius, y + height - radius, radius, 90, 180, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + width - radius, y + height - radius, radius, 0, 90, borderColor, borderColor, 8, 1, postGUI)
    dxDrawRectangle(innerX + radius, innerY, innerWidth - radius2, innerHeight, color, postGUI)
    dxDrawRectangle(innerX, innerY + radius, radius, innerHeight - radius2, color, postGUI)
    dxDrawRectangle(innerX + innerWidth - radius, innerY + radius, radius, innerHeight - radius2, color, postGUI)
    dxDrawCircle(innerX + radius, innerY + radius, radius, 180, 270, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + innerWidth - radius, innerY + radius, radius, 270, 360, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + radius, innerY + innerHeight - radius, radius, 90, 180, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + innerWidth - radius, innerY + innerHeight - radius, radius, 0, 90, color, color, 8, 1, postGUI)
end

local function drawRoundedBox(x, y, w, h, radius, fillColor, borderColor, progress, borderWidth, useGradient, gradientColor)
    if roundShader then
        dxSetShaderValue(roundShader, "sTargetSize", {w, h})
        dxSetShaderValue(roundShader, "sRadius", radius)
        dxSetShaderValue(roundShader, "sColor", {1.0, 1.0, 1.0, 1.0})
        dxSetShaderValue(roundShader, "sFillColor", {fillColor[1]/255, fillColor[2]/255, fillColor[3]/255, (fillColor[4] or 255)/255}) 
        dxSetShaderValue(roundShader, "sBorderColor", {borderColor[1]/255, borderColor[2]/255, borderColor[3]/255, (borderColor[4] or 255)/255})
        dxSetShaderValue(roundShader, "sBorderWidth", borderWidth or 0)
        dxSetShaderValue(roundShader, "sProgress", progress or 1.0)
        if useGradient then
            dxSetShaderValue(roundShader, "sUseGradient", true)
            dxSetShaderValue(roundShader, "sGradientBase", {gradientColor[1]/255, gradientColor[2]/255, gradientColor[3]/255, (gradientColor[4] or 255)/255})
        else
            dxSetShaderValue(roundShader, "sUseGradient", false)
        end
        dxDrawImage(x, y, w, h, roundShader, 0, 0, 0, tocolor(255, 255, 255, alpha))
    else
        dxDrawBordosRectangle(x, y, w, h, tocolor(fillColor[1], fillColor[2], fillColor[3], (fillColor[4] or 255) * (alpha/255)), tocolor(borderColor[1], borderColor[2], borderColor[3], (borderColor[4] or 255) * (alpha/255)), radius, (borderWidth or 0) * relY)
    end
end

local function formatMoney(amount)
    if not amount then return "0" end
    local num = tonumber(amount) or 0
    local s = tostring(num)
    if #s <= 3 then return s end
    return s:reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')
end

local function isCursorIn(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function renderATM()
    if not visible and alpha == 0 then return end
    if visible then alpha = math.min(alpha + 25, 255) else alpha = math.max(alpha - 25, 0) end
    local bWd = Config.AjustesUI.AnchoBorde
    local bCol = {Config.Colores.Borde[1], Config.Colores.Borde[2], Config.Colores.Borde[3], Config.Colores.Borde[4] * (alpha/255)}
    drawRoundedBox(uiX, uiY, uiWidth, uiHeight, Config.AjustesUI.RadioEsquina * relY, Config.Colores.Fondo, bCol, 1.0, bWd)
    drawRoundedBox(uiX, uiY, sidebarWidth, uiHeight, Config.AjustesUI.RadioEsquina * relY, Config.Colores.BarraLateral, bCol, 1.0, bWd)
    dxDrawRectangle(uiX + sidebarWidth - 1, uiY + 1, 1, uiHeight - 2, tocolor(Config.Colores.BarraLateral[1], Config.Colores.BarraLateral[2], Config.Colores.BarraLateral[3], alpha))
    local logoSize = 52 * relY
    local logoX = uiX + 12*relX
    dxDrawImage(logoX, uiY + 10*relY, logoSize, logoSize, res.."Assets/Imgs/Users3.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
    local logoTextX = logoX + logoSize + 8*relX
    dxDrawText(Config.NombreBanco, logoTextX, uiY + 10*relY, uiX + sidebarWidth - 5*relX, uiY + 10*relY + logoSize, tocolor(255, 255, 255, alpha), 0.72, fontLogo, "left", "center", true)
    local profileY = uiY + 75*relY
    drawRoundedBox(uiX + 10*relX, profileY, sidebarWidth - 20*relX, 85*relY, 15*relY, {0,0,0,80}, bCol, 1.0, 1)
    dxDrawImage(uiX + 20*relX, profileY + 12*relY, 45*relY, 45*relY, res.."Assets/Imgs/User.png", 0, 0, 0, tocolor(0, 150, 255, alpha))
    dxDrawText(getPlayerName(localPlayer):gsub("_", " "), uiX + 75*relX, profileY + 14*relY, 0, profileY + 34*relY, tocolor(255, 255, 255, alpha), 1, fontBig, "left", "center")
    local pID = getElementData(localPlayer, "id") or "1"
    dxDrawText("ID: " .. pID, uiX + 75*relX, profileY + 36*relY, 0, profileY + 54*relY, tocolor(180, 180, 180, alpha), 1, fontNormal, "left", "center")
    drawRoundedBox(uiX + 75*relX, profileY + 58*relY, 95*relX, 22*relY, 10 * relY, {0, 150, 255, 30}, {0,0,0,0})
    dxDrawText("Cuenta Activa", uiX + 75*relX, profileY + 58*relY, uiX + 170*relX, profileY + 80*relY, tocolor(100, 200, 255, alpha), 1, fontNormal, "center", "center")
    local tabY = uiY + 180*relY
    for i, tab in ipairs(Config.Pestanas) do
        local isHover = isCursorIn(uiX, tabY, sidebarWidth, 45*relY)
        local isActive = currentTab == tab.id
        if isActive then
            dxDrawRectangle(uiX, tabY, 3*relX, 45*relY, tocolor(0, 150, 255, alpha))
            dxDrawRectangle(uiX, tabY, sidebarWidth, 45*relY, tocolor(255, 255, 255, 12 * (alpha/255)))
        elseif isHover then
            dxDrawRectangle(uiX, tabY, sidebarWidth, 45*relY, tocolor(255, 255, 255, 6 * (alpha/255)))
        end
        local iconColor = (isActive or isHover) and tocolor(0, 150, 255, alpha) or tocolor(160, 160, 160, alpha)
        dxDrawImage(uiX + 20*relX, tabY + 9*relY, 26*relY, 26*relY, res.."Assets/Imgs/"..(tab.icono or "Dashboard")..".png", 0, 0, 0, iconColor)
        dxDrawText(tab.nombre, uiX + 55*relX, tabY, 0, tabY + 45*relY, iconColor, 1, fontTab, "left", "center")
        tabY = tabY + 45*relY
    end
    local bottomY = uiY + uiHeight - 55*relY
    dxDrawRectangle(uiX + 10*relX, bottomY - 5*relY, sidebarWidth - 20*relX, 1, tocolor(255,255,255, 35 * (alpha/255)))
    dxDrawImage(uiX + 20*relX, bottomY + 10*relY, 25*relY, 25*relY, res.."Assets/Imgs/Dashboard.png", 0, 0, 0, tocolor(140, 140, 140, alpha))
    dxDrawText("Últ. Ingreso:\n" .. clientLastLogin, uiX + 55*relX, bottomY, 0, uiY + uiHeight, tocolor(140, 140, 140, alpha), 1, fontNormal, "left", "center")
    local contentX, contentY = uiX + sidebarWidth + 20*relX, uiY + 25*relY
    local contentW, contentH = uiWidth - sidebarWidth - 40*relX, uiHeight - 50*relY
    local bgLogoW, bgLogoH = contentW * 1.05, contentH * 1.07
    dxDrawImage(contentX + (contentW - bgLogoW)/2, contentY + (contentH - bgLogoH)/2, bgLogoW, bgLogoH, res.."Assets/Imgs/FondoBancolombia.png", 0, 0, 0, tocolor(255, 255, 255, 120 * (alpha/255)))
    local tabTitle = ""
    for _, t in ipairs(Config.Pestanas) do if t.id == currentTab then tabTitle = t.nombre end end
    dxDrawText(tabTitle, contentX, contentY, 0, 0, tocolor(255, 255, 255, alpha), 1, fontTitle, "left", "top")
    dxDrawRectangle(contentX, contentY + 42*relY, 50*relX, 3*relY, tocolor(0, 131, 202, alpha))
    if currentTab == "dashboard" then
        local statW = (contentW - 30*relX) / 3
        local statsY = contentY + 70*relY
        local bankMoney = clientBankMoney
        local moneyStr = "$ " .. formatMoney(bankMoney)
        local moneyScale = #moneyStr > 14 and 0.7 or 0.85
        drawRoundedBox(contentX, statsY, statW, 110*relY, 15*relY, {0, 100, 180, 240}, bCol, 1.0, 1, true, {0, 50, 100, 240})
        dxDrawImage(contentX + 15*relX, statsY + 12*relY, 30*relY, 30*relY, res.."Assets/Imgs/Dashboard.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
        dxDrawText("Balance Bancario Total", contentX, statsY + 32*relY, contentX + statW, 0, tocolor(200, 230, 255, alpha), 0.9, fontNormal, "center")
        dxDrawText(moneyStr, contentX, statsY + 62*relY, contentX + statW, 0, tocolor(255, 255, 255, alpha), moneyScale, fontTitle, "center")
        drawRoundedBox(contentX + statW + 15*relX, statsY, statW, 110*relY, 15*relY, {45, 45, 45, 240}, bCol, 1.0, 1)
        dxDrawImage(contentX + statW + 30*relX, statsY + 12*relY, 30*relY, 30*relY, res.."Assets/Imgs/Dashboard.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
        dxDrawText("Cajas Fuertes", contentX + statW + 15*relX, statsY + 35*relY, contentX + statW*2 + 15*relX, 0, tocolor(160, 160, 160, alpha), 1, fontNormal, "center")
        dxDrawText("$"..formatMoney(getElementData(localPlayer, "cajaTotalDinero") or "0"), contentX + statW + 15*relX, statsY + 60*relY, contentX + statW*2 + 15*relX, 0, tocolor(255, 255, 255, alpha), 1, fontTitle, "center")
        local realTime = getRealTime()
        local minsToPayday = 60 - realTime.minute
        drawRoundedBox(contentX + (statW + 15*relX) * 2, statsY, statW, 110*relY, 15*relY, {45, 45, 45, 240}, bCol, 1.0, 1)
        dxDrawImage(contentX + (statW + 15*relX) * 2 + 15*relX, statsY + 12*relY, 30*relY, 30*relY, res.."Assets/Imgs/Dashboard.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
        dxDrawText("Proximo Payday", contentX + (statW + 15*relX) * 2, statsY + 35*relY, contentX + contentW, 0, tocolor(160, 160, 160, alpha), 1, fontNormal, "center")
        dxDrawText("En " .. minsToPayday .. " Minutos", contentX + (statW + 15*relX) * 2, statsY + 60*relY, contentX + contentW, 0, tocolor(255, 255, 255, alpha), 1, fontBig, "center")
        local cardW = (contentW - 25*relX) / 2
        local cardY = statsY + 130*relY
        local pID = getElementData(localPlayer, "id") or "0"
        local cardID = string.format("%04d", (tonumber(pID) or 0) + 1234)
        local accNum = "IOE" .. string.format("%08d", (tonumber(pID) or 0) * 7 + 100000)
        drawRoundedBox(contentX, cardY, cardW, 135*relY, 20*relY, {40, 40, 40, 220}, bCol, 1.0, 1)
        dxDrawImage(contentX + 15*relX, cardY + 15*relY, 30*relY, 30*relY, res.."Assets/Imgs/Dashboard.png", 0, 0, 0, tocolor(255, 212, 0, alpha))
        dxDrawText("Número de Tarjeta", contentX + 20*relX, cardY + 45*relY, 0, 0, tocolor(140, 140, 140, alpha), 1, fontNormal)
        dxDrawText("**** **** **** " .. cardID, contentX + 20*relX, cardY + 62*relY, 0, 0, tocolor(255, 255, 255, alpha), 1, fontBig)
        dxDrawText("Titular", contentX + 20*relX, cardY + 90*relY, 0, 0, tocolor(140, 140, 140, alpha), 1, fontNormal)
        dxDrawText(getPlayerName(localPlayer):gsub("_", " "), contentX + 20*relX, cardY + 105*relY, 0, 0, tocolor(255, 255, 255, alpha), 1, fontBig)
        drawRoundedBox(contentX + cardW + 25*relX, cardY, cardW, 135*relY, 20*relY, {40, 40, 40, 220}, bCol, 1.0, 1)
        local createDate = getElementData(localPlayer, "account:creation") or os.date("%d/%m/%Y")
        local labels = {"Tipo de Cuenta:", "Número de Cuenta:", "Fecha de Creación:", "Estado:"}
        local values = {"Ahorros", accNum, createDate, "Activa"}
        for i, lbl in ipairs(labels) do
            local iy = cardY + 15*relY + (i-1)*23*relY
            dxDrawText(lbl, contentX + cardW + 30*relX, iy, 0, 0, tocolor(140, 140, 140, alpha), 1, fontNormal)
            local vCol = values[i] == "Activa" and tocolor(0, 180, 255, alpha) or tocolor(255, 255, 255, alpha)
            dxDrawText(values[i], contentX + cardW + cardW - 20*relX, iy, contentX + cardW + cardW - 20*relX, 0, vCol, 1, fontNormal, "right")
        end
    elseif currentTab == "deposit" or currentTab == "withdraw" then
        local bankMoney = clientBankMoney
        local cardW = 320 * relX
        local moneyStr = "$ " .. formatMoney(bankMoney)
        local moneyScale = #moneyStr > 14 and 0.8 or 1.0
        drawRoundedBox(contentX, contentY + 65*relY, cardW, 110*relY, 15*relY, {0, 100, 180, 240}, bCol, 1.0, 1, true, {0, 50, 100, 240})
        dxDrawImage(contentX + 15*relX, contentY + 75*relY, 30*relY, 30*relY, res.."Assets/Imgs/Dashboard.png", 0, 0, 0, tocolor(255, 255, 255, alpha))
        dxDrawText("Balance Actual", contentX, contentY + 100*relY, contentX + cardW, 0, tocolor(200, 230, 255, alpha), 1, fontNormal, "center")
        dxDrawText(moneyStr, contentX, contentY + 120*relY, contentX + cardW, 0, tocolor(255, 255, 255, alpha), moneyScale, fontTitle, "center")
        local inputX = contentX + cardW + 20*relX
        local inputY = contentY + 65*relY
        local inputW = contentW - cardW - 20*relX
        drawRoundedBox(inputX, inputY, inputW, 140*relY, 15*relY, {45, 45, 45, 200}, bCol, 1.0, 1)
        local editActive = isEditing and ((getTickCount() % 1000) < 500)
        local displayText = editAmount == "" and "Cantidad" or (formatMoney(editAmount) .. (editActive and "_" or ""))
        drawRoundedBox(inputX + 20*relX, inputY + 25*relY, inputW - 40*relX, 40*relY, 12*relY, isEditing and {40, 40, 40, 255} or {35, 35, 35, 255}, isEditing and {0, 131, 202, 200} or bCol, 1.0, 1)
        dxDrawText(displayText, inputX + 20*relX, inputY + 25*relY, inputX + inputW - 20*relX, inputY + 65*relY, tocolor(220, 220, 220, alpha), 1, fontNormal, "center", "center")
        local hvr = isCursorIn(inputX + 20*relX, inputY + 80*relY, inputW - 40*relX, 40*relY)
        local btnC = hvr and {0, 150, 255, 255} or {0, 131, 202, 220}
        drawRoundedBox(inputX + 20*relX, inputY + 80*relY, inputW - 40*relX, 40*relY, 12*relY, btnC, bCol, 1.0, 1)
        dxDrawText(currentTab == "deposit" and "Ingresar" or "Retirar", inputX + 20*relX, inputY + 80*relY, inputX + inputW - 20*relX, inputY + 120*relY, tocolor(255, 255, 255, alpha), 1, fontBig, "center", "center")
        local qW = (contentW - 30*relX) / 3
        for i, amt in ipairs(Config.CantidadesRapidas) do
            local qX = contentX + (i-1) * (qW + 15*relX)
            local qY = contentY + 215*relY
            local hvr = isCursorIn(qX, qY, qW, 100*relY)
            drawRoundedBox(qX, qY, qW, 100*relY, 18*relY, hvr and {0, 100, 180, 220} or {0, 100, 180, 180}, bCol, 1.0, 1.2, true, {0, 50, 100, 220})
            dxDrawText(currentTab == "deposit" and "Deposito Rápido" or "Retiro Rápido", qX, qY + 25*relY, qX + qW, 0, tocolor(200, 230, 255, alpha), 1, fontNormal, "center")
            dxDrawText(formatMoney(amt), qX, qY + 50*relY, qX + qW, 0, tocolor(255, 255, 255, alpha), 1, fontBig, "center")
        end
    elseif currentTab == "transactions" then
        local rectY = contentY + 65*relY
        local rectH = contentH - 75*relY
        drawRoundedBox(contentX, rectY, contentW, rectH, 15*relY, {42, 42, 42, 220}, bCol, 1.0, 1)
        dxDrawText("Historial de Transacciones", contentX + 20*relX, rectY + 15*relY, 0, 0, tocolor(255, 255, 255, alpha), 1, fontBig)
        dxDrawRectangle(contentX + 15*relX, rectY + 45*relY, contentW - 30*relX, 1, tocolor(255, 255, 255, 30 * (alpha/255)))
        local trans = clientTransactions
        local visibleCount = 6
        maxScroll = math.max(0, #trans - visibleCount)
        if scrollPos > maxScroll then scrollPos = maxScroll end
        local tY = rectY + 60*relY
        local displayed = 0
        for i = scrollPos + 1, #trans do
            if displayed >= visibleCount then break end
            local v = trans[i]
            if v then
                local isDep = v.type == "Deposit"
                local col = isDep and {46, 204, 113} or {231, 76, 60}
                drawRoundedBox(contentX + 20*relX, tY, 35*relY, 35*relY, 10*relY, {col[1], col[2], col[3], 40}, {col[1], col[2], col[3], 80}, 1.0, 1)
                dxDrawImage(contentX + 24*relX, tY + 4*relY, 27*relY, 27*relY, res.."Assets/Imgs/"..(isDep and "Deposito" or "Retiro")..".png", 0, 0, 0, tocolor(col[1], col[2], col[3], alpha))
                dxDrawText(v.label or (isDep and "Depósito" or "Retiro"), contentX + 70*relX, tY, 0, 0, tocolor(255, 255, 255, alpha), 1, fontNormal)
                dxDrawText(v.dateStr, contentX + 70*relX, tY + 18*relY, 0, 0, tocolor(140, 140, 140, alpha), 1, fontNormal)
                local txVal = (isDep and "+" or "-") .. formatMoney(v.amount)
                dxDrawText(txVal, contentX + contentW - 50*relX, tY, contentX + contentW - 50*relX, tY + 35*relY, tocolor(col[1], col[2], col[3], alpha), 1, fontBig, "right", "center")
                tY = tY + 55*relY
                displayed = displayed + 1
                if displayed < visibleCount and i < #trans then
                    dxDrawRectangle(contentX + 15*relX, tY - 10*relY, contentW - 30*relX, 1, tocolor(255, 255, 255, 15 * (alpha/255)))
                end
            end
        end
        if #trans > visibleCount then
            local barX = contentX + contentW - 15*relX
            local barY = rectY + 60*relY
            local barH = rectH - 80*relY
            local thumbH = (visibleCount / #trans) * barH
            local thumbY = barY + (scrollPos / (#trans - visibleCount)) * (barH - thumbH)
            dxDrawRectangle(barX, barY, 4*relX, barH, tocolor(255, 255, 255, 20 * (alpha/255)))
            dxDrawRectangle(barX, thumbY, 4*relX, thumbH, tocolor(Config.Colores.Principal[1], Config.Colores.Principal[2], Config.Colores.Principal[3], 200 * (alpha/255)))
        end
    elseif currentTab == "robbery" then
        local rectY = contentY + 65*relY
        local rectH = contentH - 75*relY
        drawRoundedBox(contentX, rectY, contentW, rectH, 15*relY, {20, 20, 20, 245}, bCol, 1.0, 1)
        local now = getTickCount()
        for i=0, sh/22 do
            local lineY = (rectY + (i*18*relY) + (now/40)%20) % rectH
            if lineY > 5 and lineY < rectH - 5 then
                dxDrawRectangle(contentX + 5, rectY + lineY, contentW - 10, 1, tocolor(0, 255, 0, 15 * (alpha/255)))
            end
        end
        local now = getRealTime().timestamp
        local isCooldown = (now - serverRobberyStart) < (Config.Robo.TiempoEspera / 1000)
        local insufficientPolice = policeCount < Config.Robo.PoliciaRequerida
        if isCooldown then
            dxDrawImage(contentX + (contentW-100*relY)/2, rectY + 40*relY, 100*relY, 100*relY, res.."Assets/Imgs/Robo.png", 0, 0, 0, tocolor(255, 0, 0, alpha))
            dxDrawText("SISTEMA BLOQUEADO", contentX, rectY + 150*relY, contentX + contentW, 0, tocolor(255, 50, 50, alpha), 1.3, fontTitle, "center")
            local remaining = math.ceil(((Config.Robo.TiempoEspera / 1000) - (now - serverRobberyStart)) / 60)
            dxDrawText("Reintentar en: " .. remaining .. " minutos", contentX, rectY + 190*relY, contentX + contentW, 0, tocolor(180, 180, 180, alpha), 1.1, fontNormal, "center")
            drawRoundedBox(contentX + 50*relX, rectY + 240*relY, contentW - 100*relX, 100*relY, 15*relY, {255, 0, 0, 20}, {255, 0, 0, 50}, 1.0, 1)
            dxDrawText("FALLO TÁCTICO DETECTADO\nLIMPIANDO RASTROS DIGITALES...", contentX, rectY + 240*relY, contentX + contentW, rectY + 340*relY, tocolor(255, 100, 100, alpha), 1, fontNormal, "center", "center")
        else
            dxDrawText("Policías Online: " .. policeCount .. "/" .. Config.Robo.PoliciaRequerida, contentX + 30*relX, rectY + 30*relY, 0, 0, insufficientPolice and tocolor(255, 100, 100, alpha) or tocolor(0, 255, 0, alpha), 1.1, fontNormal)
            dxDrawRectangle(contentX + 30*relX, rectY + 55*relY, 200*relX, 2, tocolor(0, 255, 0, 100 * (alpha/255)))
            if insufficientPolice then
                dxDrawText("SE REQUIEREN AL MENOS " .. Config.Robo.PoliciaRequerida .. " POLICÍAS", contentX, rectY + 70*relY, contentX + contentW, 0, tocolor(255, 100, 100, alpha), 1, fontNormal, "center")
            else
                dxDrawText("VULNERABILIDAD DETECTADA", contentX + 30*relX, rectY + 80*relY, 0, 0, tocolor(0, 255, 0, alpha), 1.1, fontNormal)
            end
            local techLines = {"MOD: BYPASS_V4.2", "LATENCY: 8ms", "ENCRYPTION: NONE", "TARGET: VAULT_01"}
            for i, line in ipairs(techLines) do
                dxDrawText(line, contentX + 30*relX, rectY + 105*relY + (i-1)*20*relY, 0, 0, tocolor(0, 200, 0, 150 * (alpha/255)), 0.8, fontNormal)
            end
            dxDrawImage(contentX + contentW - 140*relX, rectY + 30*relY, 100*relY, 100*relY, res.."Assets/Imgs/Robo.png", 0, 0, 0, tocolor(0, 255, 0, 50 * (alpha/255)))
            local btnW, btnH = 400*relX, 60*relY
            local btnX, btnY = contentX + (contentW-btnW)/2, rectY + rectH - 100*relY
            local isHover = isCursorIn(btnX, btnY, btnW, btnH)
            local btnDisabled = insufficientPolice
            local btnCol = btnDisabled and {100, 100, 100, 40} or (isHover and {0, 255, 0, 40} or {0, 255, 0, 20})
            local brdCol = btnDisabled and {100, 100, 100, 100} or (isHover and {0, 255, 0, 200} or {0, 255, 0, 100})
            local txtCol = btnDisabled and tocolor(150, 150, 150, alpha) or tocolor(0, 255, 0, alpha)
            drawRoundedBox(btnX, btnY, btnW, btnH, 15*relY, btnCol, brdCol, 1.0, 2)
            dxDrawText(btnDisabled and "Policías Insuficientes" or "Iniciar Extracción", btnX, btnY, btnX + btnW, btnY + btnH, txtCol, 1.1, fontBig, "center", "center")
            if not btnDisabled then
                dxDrawText("¡Advertencia! La Policia Nacional Sera Notificada !", contentX, btnY - 30*relY, contentX + contentW, 0, tocolor(255, 150, 0, alpha), 0.9, fontNormal, "center")
            end
            local orbit = (now/1000) % (math.pi*2)
            local orbX, orbY = btnX + btnW/2 + math.cos(orbit)*220*relX, btnY + btnH/2 + math.sin(orbit)*40*relY
            dxDrawCircle(orbX, orbY, 3*relY, 0, 360, tocolor(0, 255, 0, 150 * (alpha/255)))
        end
    end
    if currentTab == "dashboard" or currentTab == "deposit" or currentTab == "withdraw" then
        local rectY = uiY + uiHeight - 190*relY
        dxDrawText("Actividad Reciente", contentX, rectY - 30*relY, 0, 0, tocolor(255, 255, 255, alpha), 1, fontBig)
        drawRoundedBox(contentX, rectY, contentW, 150*relY, 15*relY, {40, 40, 40, 220}, bCol, 1.0, 1)
        local trans = clientTransactions
        local tY = rectY + 15*relY
        for i=1, 3 do
            local v = trans[i]
            if v then
                local isDep = v.type == "Deposit"
                local col = isDep and {46, 204, 113} or {231, 76, 60}
                drawRoundedBox(contentX + 20*relX, tY, 35*relY, 35*relY, 10*relY, {col[1], col[2], col[3], 40}, {col[1], col[2], col[3], 80}, 1.0, 1)
                dxDrawImage(contentX + 24*relX, tY + 4*relY, 27*relY, 27*relY, res.."Assets/Imgs/"..(isDep and "Deposito" or "Retiro")..".png", 0, 0, 0, tocolor(col[1], col[2], col[3], alpha))
                dxDrawText(v.label or (isDep and "Depósito" or "Retiro"), contentX + 70*relX, tY + 2*relY, 0, 0, tocolor(255, 255, 255, alpha), 1, fontNormal)
                dxDrawText(v.dateStr, contentX + 70*relX, tY + 20*relY, 0, 0, tocolor(140, 140, 140, alpha), 1, fontNormal)
                dxDrawText((isDep and "+" or "-") .. formatMoney(v.amount), contentX + contentW - 30*relX, tY, contentX + contentW - 30*relX, tY + 35*relY, tocolor(col[1], col[2], col[3], alpha), 1, fontBig, "right", "center")
                tY = tY + 48*relY
            end
        end
    end
end

local function renderHacking()
    if not exoticHacking then return end
    
    dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, 200))
    local now = getTickCount()
    for i=0, 20 do
        local lineY = (now / 10 + i * (sh/20)) % sh
        dxDrawRectangle(0, lineY, sw, 2 * relY, tocolor(0, 255, 100, 15))
    end

    local hW, hH = 600 * relX, 350 * relY
    local hX, hY = (sw - hW) / 2, (sh - hH) / 2
    
    drawRoundedBox(hX, hY, hW, hH, 15 * relY, {15, 15, 15, 245}, {255, 255, 255, 30}, 1, 1)
    
    local iconSize = 80 * relY
    dxDrawImage(hX + (hW - iconSize) / 2, hY + 30 * relY, iconSize, iconSize, res .. "Assets/Imgs/Robo.png", 0, 0, 0, tocolor(255, 255, 255, 255))
    dxDrawRectangle(hX + 10 * relX, hY + 125 * relY, hW - 20 * relX, 1, tocolor(255, 255, 255, 20))
    
    local elapsed = now - hackStartTime
    local stepDuration = 1800
    local totalSteps = #Config.Robo
    
    if hackPhase == 1 then
        local currentStep = math.floor(elapsed / stepDuration) + 1
        if currentStep > totalSteps then
            hackPhase = 2
            skillHits = 0
            skillTargetPos = 0.2 + math.random() * 0.6
            return
        end
        
        local stepMsg = Config.Robo.PasosHackeo[currentStep] or "INICIALIZANDO..."
        local stepElapsed = elapsed % stepDuration
        local charCount = math.floor((stepElapsed / stepDuration) * (#stepMsg * 1.5))
        local displayMsg = stepMsg:sub(1, charCount)
        
        dxDrawText(displayMsg, hX + 20*relX, hY + 140 * relY, hX + hW - 20*relX, hY + 240 * relY, tocolor(0, 255, 100, 255), 1.3, fontTitle, "center", "center", true, true)
        
        local totalRequiredTime = totalSteps * stepDuration
        local barW, barH = hW - 100 * relX, 10 * relY
        local barX, barY = hX + 50 * relX, hY + hH - 60 * relY
        dxDrawRectangle(barX, barY, barW, barH, tocolor(0, 255, 100, 20))
        drawRoundedBox(barX, barY, barW * math.min(1, elapsed / totalRequiredTime), barH, 4 * relY, {0, 255, 100, 200}, {0, 0, 0, 0})
    else
        dxDrawText("VERIFICACIÓN DE SEGURIDAD REQUERIDA", hX, hY + 135 * relY, hX + hW, 0, tocolor(255, 255, 255, 200), 1, fontNormal, "center")
        dxDrawText("PRESIONA ESPACIO EN LA ZONA ROJA ("..skillHits.."/3)", hX, hY + 155 * relY, hX + hW, 0, tocolor(0, 255, 100, 255), 1.1, fontBig, "center")
        
        local mainBarW, mainBarH = hW - 100 * relX, 35 * relY
        local mainBarX, mainBarY = hX + 50 * relX, hY + 210 * relY
        drawRoundedBox(mainBarX, mainBarY, mainBarW, mainBarH, 5*relY, {30, 30, 30, 255}, {255, 255, 255, 40}, 1, 1)
        
        local zoneW = mainBarW * 0.15
        local zoneX = mainBarX + (mainBarW - zoneW) * skillTargetPos
        dxDrawRectangle(zoneX, mainBarY + 2*relY, zoneW, mainBarH - 4*relY, tocolor(231, 76, 60, 150))
        
        skillMarkerPos = skillMarkerPos + (0.015 * skillMarkerDir)
        if skillMarkerPos >= 1 then skillMarkerPos = 1 skillMarkerDir = -1
        elseif skillMarkerPos <= 0 then skillMarkerPos = 0 skillMarkerDir = 1 end
        
        local markerX = mainBarX + mainBarW * skillMarkerPos
        dxDrawRectangle(markerX - 2*relX, mainBarY - 5*relY, 4*relX, mainBarH + 10*relY, tocolor(255, 255, 255, 255))
        
        if skillHits >= 3 then
            exoticHacking = false
            toggleAllControls(true)
            triggerServerEvent("atm:finishRobbery", localPlayer)
        end
    end
end

renderClient = function()
    renderATM()
    renderHacking()
    tryDetachRenderHandler()
end

addEventHandler("onClientClick", root, function(btn, state, cx, cy, wx, wy, wz, element)
    if not visible then
        if exoticHacking then return end
        if state == "down" and element and getElementType(element) == "object" then
            local model = getElementModel(element)
            local isAtm = false
            for _, m in ipairs(Config.ModelosCajeros) do if m == model then isAtm = true break end end
            if isAtm then
                local px, py, pz = getElementPosition(localPlayer)
                local dist = getDistanceBetweenPoints3D(px, py, pz, wx, wy, wz)
                if dist <= Config.DistanciaInteraccion then setVisible(true) end
            end
        end
        return
    end
    if state ~= "down" or btn ~= "left" then return end
    local tabY = uiY + 180*relY
    for i, tab in ipairs(Config.Pestanas) do
        if isCursorIn(uiX, tabY, sidebarWidth, 45*relY) then
            currentTab = tab.id
            isEditing = false
            editAmount = ""
            if currentTab == "robbery" then
                triggerServerEvent("atm:requestPoliceCount", localPlayer)
            end
            updatePoliceRefreshTimer()
            return
        end
        tabY = tabY + 45*relY
    end
    if currentTab == "deposit" or currentTab == "withdraw" then
        local contentX, contentY = uiX + sidebarWidth + 20*relX, uiY + 25*relY
        local contentW = uiWidth - sidebarWidth - 40*relX
        local cardW = 320 * relX
        local inputX = contentX + cardW + 20*relX
        local inputY = contentY + 65*relY
        local inputW = contentW - cardW - 20*relX
        if isCursorIn(inputX + 20*relX, inputY + 25*relY, inputW - 40*relX, 40*relY) then
            isEditing = true
            activeEdit = "amount"
            return
        else
            isEditing = false
        end
        if isCursorIn(inputX + 20*relX, inputY + 80*relY, inputW - 40*relX, 40*relY) then
            local amt = tonumber(editAmount)
            if amt and amt > 0 then
                if currentTab == "deposit" then triggerServerEvent("Crp:IngresarDinero", localPlayer, amt) else triggerServerEvent("Crp:RetirarDinero", localPlayer, amt) end
                editAmount = ""
            end
            return
        end
        local qW = (contentW - 30*relX) / 3
        for i, amt in ipairs(Config.CantidadesRapidas) do
            local qX = contentX + (i-1) * (qW + 15*relX)
            local qY = contentY + 215*relY
            if isCursorIn(qX, qY, qW, 100*relY) then
                if currentTab == "deposit" then triggerServerEvent("Crp:IngresarDinero", localPlayer, amt) else triggerServerEvent("Crp:RetirarDinero", localPlayer, amt) end
                return
            end
        end
    elseif currentTab == "robbery" then
        if not exoticHacking then
            local now = getRealTime().timestamp
            if (now - serverRobberyStart) < (Config.Robo.TiempoEspera / 1000) then return end
            if policeCount < Config.Robo.PoliciaRequerida then return end
            local contentW = uiWidth - sidebarWidth - 40*relX
            local contentX = uiX + sidebarWidth + 20*relX
            local rectY = uiY + 25*relY + 65*relY
            local rectH = uiHeight - 50*relY - 75*relY
            local btnW, btnH = 400*relX, 60*relY
            local btnX, btnY = contentX + (contentW-btnW)/2, rectY + rectH - 100*relY
            if isCursorIn(btnX, btnY, btnW, btnH) then
                triggerServerEvent("atm:startRobbery", localPlayer)
            end
        end
    end
end)

addEventHandler("onClientCharacter", root, function(char)
    if not visible or not isEditing then return end
    if tonumber(char) and #editAmount < 12 then editAmount = editAmount .. char end
end)

addCommandHandler("abriratm", function() setVisible(not visible) end)

addEventHandler("onClientKey", root, function(btn, state)
    if exoticHacking then
        if state and btn == "space" and hackPhase == 2 then
            local zoneW = 0.15
            local margin = 0.02
            if skillMarkerPos >= (skillTargetPos - margin) and skillMarkerPos <= (skillTargetPos + zoneW + margin) then
                skillHits = skillHits + 1
                skillTargetPos = 0.2 + math.random() * 0.6
                if skillHits < 3 then
                    outputChatBox("¡Acceso! ("..skillHits.."/3)", 0, 255, 100)
                end
            else
                outputChatBox("¡Error De Sincronizacion! Reintentando fase...", 255, 50, 50)
                skillHits = 0
                skillTargetPos = 0.2 + math.random() * 0.6
            end
        end
        if btn == "escape" then cancelEvent() end
        return
    end
    if not visible then return end
    if isEditing then
        if btn == "backspace" then editAmount = editAmount:sub(1, #editAmount - 1) end
    else
        if btn == "backspace" or btn == "escape" then setVisible(false) cancelEvent()
        elseif btn == "mouse_wheel_up" then scrollPos = math.max(0, scrollPos - 1)
        elseif btn == "mouse_wheel_down" then scrollPos = math.min(maxScroll, scrollPos + 1) end
    end
end)

addEvent("atm:syncCooldown", true)
addEventHandler("atm:syncCooldown", root, function(time) 
    serverRobberyStart = time
end)
triggerServerEvent("atm:requestRobberyStatus", localPlayer)

addEvent("atm:receivePoliceCount", true)
addEventHandler("atm:receivePoliceCount", root, function(count)
    policeCount = count
end)

addEvent("atm:allowHacking", true)
addEventHandler("atm:allowHacking", root, function()
    setVisible(false)
    exoticHacking = true
    toggleAllControls(false)
    hackStartTime = getTickCount()
    outputChatBox("¡Iniciando hackeo!", 0, 255, 0)
    ensureRenderHandler()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopPoliceRefreshTimer()
    if renderHandlerAttached then
        removeEventHandler("onClientRender", root, renderClient)
        renderHandlerAttached = false
    end
end)
