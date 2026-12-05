local screenW, screenH = guiGetScreenSize()
local sx, sy = screenW/1366, screenH/768

local isPanelOpen = false
local targetPlayer = nil
local civilInfo = {}
local selectedCharges = {}
local attributedCharges = {}
local searchText = ""
local scrollOffset = 0
local hoveredCharge = nil
local hoveredButton = nil
local isEditboxActive = false

local fontSamu = dxCreateFont("Assets/FontSamu.ttf", 9.5*sx) or "default"
local fontSamuBig = dxCreateFont("Assets/FontSamu.ttf", 11.5*sx) or "default-bold"
local fontSamuBigx = dxCreateFont("Assets/FontSamu.ttf", 14.5*sx) or "default-bold"

local panelW, panelH = 800*sx, 500*sy
local panelX, panelY = (screenW - panelW) / 2, (screenH - panelH) / 2


function dxDrawBordosRectangle(x, y, width, height, color, borderColor, radius, borderSize, postGUI)
    radius = radius or 5*sx
    borderSize = borderSize or 1*sx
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

function renderPanel()
    if not isPanelOpen then return end
    
    local cols = Config.Colores
    local fondoVentana = tocolor(unpack(cols.ventana.fondo))
    local bordeVentana = tocolor(unpack(cols.ventana.borde))
    
    dxDrawBordosRectangle(panelX, panelY, panelW, panelH, fondoVentana, bordeVentana, 12, 2)
    
    dxDrawImage(panelX + 15*sx, panelY + 15*sy, 32*sx, 32*sy, ":Sistema-Arrestos/Assets/Jud.png")
    dxDrawText("Panel de Arresto", panelX + 55*sx, panelY + 15*sy, panelX + panelW, panelY + 47*sy, tocolor(255, 255, 255, 255), 1.0, fontSamuBigx, "left", "center")
    
    local leftX = panelX + 20*sx
    local leftY = panelY + 70*sy
    local leftW = 280*sx
    
    dxDrawImage(leftX, leftY, 24*sx, 24*sy, ":Sistema-Arrestos/Assets/Search.png")
    local colorEditbox = isEditboxActive and tocolor(45, 45, 45, 255) or tocolor(unpack(cols.entrada.fondo))
    dxDrawBordosRectangle(leftX + 30*sx, leftY, leftW - 30*sx, 30*sy, colorEditbox, tocolor(unpack(cols.entrada.borde)), 5, 1)
    local textoPlaceholder = isEditboxActive and (searchText ~= "" and searchText or "") or "Buscar civil por ID..."
    dxDrawText(textoPlaceholder, leftX + 40*sx, leftY, leftX + leftW, leftY + 30*sy, tocolor(150, 150, 150, 255), 1, fontSamu, "left", "center")
    
    local infoY = leftY + 50*sy
    dxDrawBordosRectangle(leftX, infoY, leftW, 120*sy, tocolor(unpack(cols.entrada.fondo)), tocolor(unpack(cols.entrada.borde)), 8, 1)
    
    dxDrawText("Información Civil", leftX + 10*sx, infoY + 10*sy, 0, 0, tocolor(200, 200, 200, 255), 1, fontSamuBig)
    dxDrawText("Nombre: " .. (civilInfo.name or "-"), leftX + 10*sx, infoY + 40*sy, 0, 0, tocolor(255, 255, 255, 255), 1, fontSamu)
    dxDrawText("Trabajo: " .. (civilInfo.job or "-"), leftX + 10*sx, infoY + 70*sy, 0, 0, tocolor(255, 255, 255, 255), 1, fontSamu)
    
    local chargesLabelY = infoY + 140*sy
    dxDrawText("Artículos Atribuidos", leftX, chargesLabelY, 0, 0, tocolor(200, 200, 200, 255), 1, fontSamuBig)
    
    if #attributedCharges > 0 then
        local chargeY = chargesLabelY + 25*sy
        for i, cargo in ipairs(attributedCharges) do
            if i <= 5 then
                dxDrawText("• " .. cargo.articulo .. " - $" .. formatNumber(cargo.plataMulta), leftX, chargeY, leftX + leftW, 0, tocolor(120, 255, 120, 255), 0.85, fontSamu, "left", "top")
                chargeY = chargeY + 20*sy
            end
        end
        if #attributedCharges > 5 then
            dxDrawText("... y " .. (#attributedCharges - 5) .. " más", leftX, chargeY, leftX + leftW, 0, tocolor(150, 150, 150, 255), 0.8, fontSamu, "left", "top")
        end
    else
        dxDrawText("No tiene artículos atribuidos", leftX, chargesLabelY + 25*sy, leftX + leftW, 0, tocolor(150, 150, 150, 255), 0.9, fontSamu, "left", "top", false, true)
    end
    
    local rightX = panelX + 320*sx
    local rightY = panelY + 70*sy
    local rightW = panelW - 340*sx
    local rightH = panelH - 150*sy
    
    local headerH = 35*sy
    dxDrawBordosRectangle(rightX, rightY, rightW, headerH, tocolor(unpack(cols.tabla.cabecera)), bordeVentana, 8, 1)
    
    local col1W = 100*sx
    local col1Wx = 30*sx
    local col2W = rightW - col1W - 150*sx - 120*sx
    local col3W = 150*sx
    local col4W = 120*sx
    
    dxDrawText("Artículo", rightX + 10*sx, rightY, rightX + col1W, rightY + headerH, tocolor(255, 255, 255, 255), 1, fontSamuBig, "left", "center")
    dxDrawText("Multa", rightX + col1W + col2W + 10*sx, rightY, rightX + col1W + col2W + col3W, rightY + headerH, tocolor(255, 255, 255, 255), 1, fontSamuBig, "center", "center")
    dxDrawText("Tiempo", rightX + col1W + col2W + col3W + 10*sx, rightY, rightX + rightW, rightY + headerH, tocolor(255, 255, 255, 255), 1, fontSamuBig, "center", "center")
    
    local rowY = rightY + headerH + 5*sy
    local rowH = 35*sy
    local maxRows = math.floor((rightH - headerH - 10*sy) / rowH)
    
    local articulosFiltrados = Config.Articulos
    
    hoveredCharge = nil
    for i = 1 + scrollOffset, math.min(#articulosFiltrados, maxRows + scrollOffset) do
        local cargo = articulosFiltrados[i]
        local currentY = rowY + (i - 1 - scrollOffset) * rowH
        
        local isSelected = false
        for _, sel in ipairs(selectedCharges) do
            if sel.articulo == cargo.articulo then isSelected = true break end
        end
        
        local mx, my = getCursorPosition()
        local isHovered = false
        if mx and my then
            mx, my = mx * screenW, my * screenH
            if mx >= rightX and mx <= rightX + rightW and my >= currentY and my <= currentY + rowH then
                isHovered = true
                hoveredCharge = cargo
            end
        end
        
        local colorFila = isSelected and tocolor(60, 130, 180, 200) or (isHovered and tocolor(45, 45, 45, 200) or ((i % 2 == 0) and tocolor(unpack(cols.tabla.filaAlterna)) or tocolor(unpack(cols.tabla.fila))))
        
        dxDrawBordosRectangle(rightX, currentY, rightW, rowH, colorFila, tocolor(55, 55, 55, 100), 6, 1)
        
        dxDrawText(cargo.articulo, rightX + 10*sx, currentY, rightX + col1W, currentY + rowH, tocolor(255, 255, 255, 255), 0.9, fontSamu, "left", "center")
        dxDrawText(cargo.nombre, rightX + col1Wx + 1*sx, currentY, rightX + col1W + col2W, currentY + rowH, tocolor(200, 200, 200, 255), 0.85, fontSamu, "left", "center", false, false, false, true)
        dxDrawText("$" .. formatNumber(cargo.plataMulta), rightX + col1W + col2W + 10*sx, currentY, rightX + col1W + col2W + col3W, currentY + rowH, tocolor(120, 255, 120, 255), 0.9, fontSamu, "center", "center")
        dxDrawText(cargo.time .. " meses", rightX + col1W + col2W + col3W + 10*sx, currentY, rightX + rightW, currentY + rowH, tocolor(255, 180, 80, 255), 0.9, fontSamu, "center", "center")
    end
    
    if #articulosFiltrados > maxRows then
        local barraX = rightX + rightW + 8*sx
        local barraY = rightY + headerH + 5*sy
        local barraAncho = 5*sx
        local barraAlto = rightH - headerH - 10*sy
        local radioFondo = barraAncho / 2
        
        local colorFondo = tocolor(50, 50, 50, 180)
        dxDrawRectangle(barraX, barraY + radioFondo, barraAncho, barraAlto - barraAncho, colorFondo, true)
        dxDrawCircle(barraX + radioFondo, barraY + radioFondo, radioFondo, 0, 360, colorFondo, colorFondo, 16, 1, true)
        dxDrawCircle(barraX + radioFondo, barraY + barraAlto - radioFondo, radioFondo, 0, 360, colorFondo, colorFondo, 16, 1, true)
        
        local porcentaje = scrollOffset / math.max(1, #articulosFiltrados - maxRows)
        local radioBola = 5*sx
        local bolaY = barraY + radioFondo + (barraAlto - barraAncho - radioBola * 2) * porcentaje + radioBola
        
        dxDrawCircle(barraX + radioFondo, bolaY, radioBola, 0, 360, tocolor(120, 120, 120, 255), tocolor(100, 100, 100, 255), 32, 1, true)
    end
    
    local btnY = panelY + panelH - 70*sy
    local btnH = 50*sy
    local btnW = 200*sx
    
    local atribuirX = panelX + 320*sx
    local mx, my = getCursorPosition()
    local atribuirHover = false
    if mx and my then
        mx, my = mx * screenW, my * screenH
        if mx >= atribuirX and mx <= atribuirX + btnW and my >= btnY and my <= btnY + btnH then
            atribuirHover = true
            hoveredButton = "atribuir"
        end
    end
    
    local colorAtribuir = atribuirHover and tocolor(unpack(cols.boton.hover)) or tocolor(unpack(cols.boton.fondo))
    dxDrawBordosRectangle(atribuirX, btnY, btnW, btnH, colorAtribuir, tocolor(unpack(cols.boton.borde)), 8, 2)
    dxDrawImage(atribuirX + 15*sx, btnY + 10*sy, 30*sx, 30*sy, ":Sistema-Arrestos/Assets/Add.png")
    dxDrawText("Atribuir", atribuirX + 50*sx, btnY, atribuirX + btnW, btnY + btnH, tocolor(255, 255, 255, 255), 1.0, fontSamuBigx, "left", "center")
    
    local arrestarX = panelX + panelW - 220*sx
    local arrestarHover = false
    if mx and my then
        if mx >= arrestarX and mx <= arrestarX + btnW and my >= btnY and my <= btnY + btnH then
            arrestarHover = true
            hoveredButton = "arrestar"
        end
    end
    
    local colorArrestar = arrestarHover and tocolor(unpack(cols.boton.hover)) or tocolor(unpack(cols.boton.fondo))
    dxDrawBordosRectangle(arrestarX, btnY, btnW, btnH, colorArrestar, tocolor(unpack(cols.boton.borde)), 8, 2)
    dxDrawImage(arrestarX + 15*sx, btnY + 10*sy, 30*sx, 30*sy, ":Sistema-Arrestos/Assets/Esposas.png")
    dxDrawText("Arrestar", arrestarX + 50*sx, btnY, arrestarX + btnW, btnY + btnH, tocolor(255, 255, 255, 255), 1.0, fontSamuBigx, "left", "center")
end

function handleClick(button, state)
    if not isPanelOpen or button ~= "left" or state ~= "down" then return end
    
    local mx, my = getCursorPosition()
    if not mx or not my then return end
    mx, my = mx * screenW, my * screenH
    
    local leftX = panelX + 20*sx
    local leftY = panelY + 70*sy
    local leftW = 280*sx
    
    if mx >= leftX + 30*sx and mx <= leftX + leftW and my >= leftY and my <= leftY + 30*sy then
        isEditboxActive = true
        return
    else
        isEditboxActive = false
    end
    
    local btnY = panelY + panelH - 70*sy
    local btnH = 50*sy
    local btnW = 200*sx
    local atribuirX = panelX + 320*sx
    local arrestarX = panelX + panelW - 220*sx
    
    if mx >= atribuirX and mx <= atribuirX + btnW and my >= btnY and my <= btnY + btnH then
        if #selectedCharges > 0 then
            for _, charge in ipairs(selectedCharges) do
                local yaExiste = false
                for _, attr in ipairs(attributedCharges) do
                    if attr.articulo == charge.articulo then
                        yaExiste = true
                        break
                    end
                end
                if not yaExiste then
                    table.insert(attributedCharges, charge)
                end
            end
            selectedCharges = {}
            outputChatBox("Artículos atribuidos correctamente.", 0, 255, 0)
        else
            outputChatBox("Selecciona al menos un artículo.", 255, 100, 100)
        end
        return
    end
    
    if mx >= arrestarX and mx <= arrestarX + btnW and my >= btnY and my <= btnY + btnH then
        if #attributedCharges > 0 and targetPlayer then
            local multa = 0
            local tiempo = 0
            for _, charge in ipairs(attributedCharges) do
                multa = multa + charge.plataMulta
                tiempo = tiempo + charge.time
            end
            triggerServerEvent("arrestos:arrest", localPlayer, targetPlayer, attributedCharges, multa, tiempo)
            closePanel()
        else
            outputChatBox("Atribuye artículos y selecciona un civil primero ( Dale a la barrita, y dale enter despues de haber colocado el ID del preso.)", 255, 100, 100)
        end
        return
    end
    
    if hoveredCharge then
        local encontrado = false
        for i, sel in ipairs(selectedCharges) do
            if sel.articulo == hoveredCharge.articulo then
                table.remove(selectedCharges, i)
                encontrado = true
                break
            end
        end
        if not encontrado then
            table.insert(selectedCharges, hoveredCharge)
        end
    end
end

function closePanel()
    isPanelOpen = false
    showCursor(false)
    removeEventHandler("onClientRender", root, renderPanel)
    removeEventHandler("onClientClick", root, handleClick)
    selectedCharges = {}
    attributedCharges = {}
    searchText = ""
    scrollOffset = 0
    isEditboxActive = false
    targetPlayer = nil
end

function formatNumber(num)
    local formatted = tostring(num)
    local k
    while true do
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", '%1,%2')
        if k == 0 then break end
    end
    return formatted
end

addEvent("arrestos:openPanel", true)
addEventHandler("arrestos:openPanel", root, function(info, target)
    civilInfo = info
    targetPlayer = target
    isPanelOpen = true
    showCursor(true)
    addEventHandler("onClientRender", root, renderPanel)
    addEventHandler("onClientClick", root, handleClick)
    
    addEventHandler("onClientKey", root, function(key, press)
        if not isPanelOpen then return end
        if not press then return end
        
        if key == "mouse_wheel_down" then
            local maxScroll = math.max(0, #Config.Articulos - 10)
            scrollOffset = math.min(scrollOffset + 1, maxScroll)
        elseif key == "mouse_wheel_up" then
            scrollOffset = math.max(0, scrollOffset - 1)
        end
    end)
end)



addEventHandler("onClientCharacter", root, function(char)
    if isPanelOpen and isEditboxActive then
        searchText = searchText .. char
    end
end)

bindKey("backspace", "down", function()
    if isPanelOpen then
        if isEditboxActive and #searchText > 0 then
            searchText = string.sub(searchText, 1, -2)
        elseif not isEditboxActive then
            closePanel()
        end
    end
end)

bindKey("enter", "down", function()
    if isPanelOpen and isEditboxActive and searchText ~= "" then
        local playerID = tonumber(searchText)
        if playerID then
            triggerServerEvent("arrestos:searchPlayer", localPlayer, playerID)
            isEditboxActive = false
        else
            outputChatBox("Ingresa un ID válido.", 255, 100, 100)
        end
    end
end)

addEvent("arrestos:updateCivilInfo", true)
addEventHandler("arrestos:updateCivilInfo", root, function(info, target)
    civilInfo = info
    targetPlayer = target
    if not info.name or info.name == "-" then
        outputChatBox("No se encontró ningún jugador con ese ID.", 255, 100, 100)
    end
end)
