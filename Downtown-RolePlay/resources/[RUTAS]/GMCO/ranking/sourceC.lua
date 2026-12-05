local panelRutas = false
local datosRutas = {}
local screenW, screenH = guiGetScreenSize()
local panelW, panelH = 750, 520
local animStartTick = 0
local searchActive = false
local searchText = ""
local offsetNombreY = 3
local subMenuActive = false
local subMenuData = {}
local subMenuFactionName = ""
local subMenuFactionID = nil
local scrollOffset = 0
local subScrollOffset = 0
-- IPB ~0 en idle: handlers solo con panel abierto
local rankingHandlersAttached = false
local drawRankingPanel, onRankingClick, onRankingCharacter, onRankingKey

local fontTitle = dxCreateFont("Assets/fonchis/Poppins-Bold.ttf", 16) or "default-bold"
local fontText = dxCreateFont("Assets/fonchis/Poppins-Medium.ttf", 11) or "default-bold"
local fontList = dxCreateFont("Assets/fonchis/Poppins-Regular.ttf", 10) or "default"

local function setRankingHandlers(active)
    if active and not rankingHandlersAttached then
        addEventHandler("onClientRender", root, drawRankingPanel)
        addEventHandler("onClientClick", root, onRankingClick)
        addEventHandler("onClientCharacter", root, onRankingCharacter)
        addEventHandler("onClientKey", root, onRankingKey)
        rankingHandlersAttached = true
    elseif not active and rankingHandlersAttached then
        removeEventHandler("onClientRender", root, drawRankingPanel)
        removeEventHandler("onClientClick", root, onRankingClick)
        removeEventHandler("onClientCharacter", root, onRankingCharacter)
        removeEventHandler("onClientKey", root, onRankingKey)
        rankingHandlersAttached = false
    end
end

function cerrarPanel()
    panelRutas = false
    searchActive = false
    searchText = ""
    subMenuActive = false
    subMenuData = {}
    subMenuFactionName = ""
    subMenuFactionID = nil
    scrollOffset = 0
    subScrollOffset = 0
    showCursor(false)
    guiSetInputEnabled(false)
    setRankingHandlers(false)
end

addCommandHandler("rankingrutas",
function()
    if not getElementData(localPlayer, "account:gmduty") then
        outputChatBox("Debes estar en servicio (/staffduty) para abrir este panel.", 255, 0, 0)
        return
    end
    panelRutas = not panelRutas
    showCursor(panelRutas)
    if panelRutas then
        animStartTick = getTickCount()
        setRankingHandlers(true)
        triggerServerEvent("rutas:pedirDatos", resourceRoot)
    else
        cerrarPanel()
    end
end)

addEvent("rutas:recibirDatos", true)
addEventHandler("rutas:recibirDatos", root,
function(tabla)
    datosRutas = tabla
end)

addEvent("rutas:recibirMiembros", true)
addEventHandler("rutas:recibirMiembros", root,
function(factionID, tabla)
    if panelRutas and subMenuFactionID == factionID then
        subMenuActive = true
        subMenuData = tabla
    end
end)

function cursorInPosition(x, y, width, height)
    if not isCursorShowing() then
        return false
    end
    local mx, my = getCursorPosition()
    if not mx then
        return false
    end
    local cx, cy = mx * screenW, my * screenH
    return (cx >= x and cx <= x + width) and (cy >= y and cy <= y + height)
end

onRankingClick = function(button, state)
    if not panelRutas then
        return
    end
    screenW, screenH = guiGetScreenSize()
    if button == "left" and state == "down" then
        local progress = math.min(1, (getTickCount() - animStartTick) / 250)
        local scale = getEasingValue(progress, "OutBack")
        local curW = panelW * scale
        local curH = panelH * scale
        local curX = (screenW - curW) / 2
        local curY = (screenH - curH) / 2

        if not subMenuActive then
            local searchX = curX + (curW - 680 * scale) / 2
            local searchY = curY + 75 * scale
            local searchW = 680 * scale
            local searchH = 35 * scale

            if cursorInPosition(searchX, searchY, searchW, searchH) then
                searchActive = true
                guiSetInputEnabled(true)
                return
            else
                searchActive = false
                guiSetInputEnabled(false)
            end

            local startY = curY + 130 * scale
            local rowW, rowH = 680 * scale, 45 * scale
            local gap = 10 * scale
            local rowX = curX + (curW - rowW) / 2

            local datosFiltrados = {}
            local textoBusqueda = string.lower(searchText)
            for _, data in ipairs(datosRutas) do
                local factionNameLower = string.lower(data.factionName or "")
                if textoBusqueda == "" or string.find(factionNameLower, textoBusqueda, 1, true) then
                    table.insert(datosFiltrados, data)
                end
            end

            local totalFilas = #datosFiltrados
            local finalRender = math.min(6, totalFilas)

            for idx = 1, finalRender do
                local i = idx + scrollOffset
                local rowY = startY + (idx - 1) * (rowH + gap)
                if cursorInPosition(rowX, rowY, rowW, rowH) then
                    local data = datosFiltrados[i]
                    if data then
                        subMenuFactionID = data.factionID
                        subMenuFactionName = data.factionName
                        subScrollOffset = 0
                        triggerServerEvent("rutas:pedirMiembros", resourceRoot, data.factionID)
                    end
                    return
                end
            end
        end
    end
end

onRankingCharacter = function(character)
    if not panelRutas or not searchActive then
        return
    end
    if string.len(searchText) < 20 then
        searchText = searchText .. character
        scrollOffset = 0
    end
end

onRankingKey = function(button, press)
    if not panelRutas then
        return
    end
    if press then
        if button == "backspace" then
            if searchActive then
                if string.len(searchText) > 0 then
                    searchText = string.sub(searchText, 1, -2)
                    scrollOffset = 0
                end
            else
                if not isChatBoxInputActive() and not isConsoleActive() then
                    if subMenuActive then
                        subMenuActive = false
                        subMenuData = {}
                        subMenuFactionID = nil
                        subMenuFactionName = ""
                        subScrollOffset = 0
                    else
                        cerrarPanel()
                    end
                end
            end
        elseif button == "enter" or button == "escape" then
            if searchActive then
                searchActive = false
                guiSetInputEnabled(false)
            end
        elseif button == "mouse_wheel_up" then
            if subMenuActive then
                subScrollOffset = math.max(0, subScrollOffset - 1)
            else
                scrollOffset = math.max(0, scrollOffset - 1)
            end
        elseif button == "mouse_wheel_down" then
            if subMenuActive then
                local maxScroll = math.max(0, #subMenuData - 8)
                subScrollOffset = math.min(maxScroll, subScrollOffset + 1)
            else
                local datosFiltrados = {}
                local textoBusqueda = string.lower(searchText)
                for _, data in ipairs(datosRutas) do
                    local factionNameLower = string.lower(data.factionName or "")
                    if textoBusqueda == "" or string.find(factionNameLower, textoBusqueda, 1, true) then
                        table.insert(datosFiltrados, data)
                    end
                end
                local maxScroll = math.max(0, #datosFiltrados - 6)
                scrollOffset = math.min(maxScroll, scrollOffset + 1)
            end
        end
    end
end

drawRankingPanel = function()
    if not panelRutas then
        setRankingHandlers(false)
        return
    end
    if not getElementData(localPlayer, "account:gmduty") then
        cerrarPanel()
        return
    end

    screenW, screenH = guiGetScreenSize()
    local progress = math.min(1, (getTickCount() - animStartTick) / 250)
    local scale = getEasingValue(progress, "OutBack")

    local curW = panelW * scale
    local curH = panelH * scale
    local curX = (screenW - curW) / 2
    local curY = (screenH - curH) / 2

    dxDrawImage(
        curX,
        curY,
        curW,
        curH,
        "Assets/IMG/rectangle0.png",
        0, 0, 0,
        tocolor(255, 255, 255, 255)
    )

    if subMenuActive then
        local titTxt = "MIEMBROS | " .. string.upper(subMenuFactionName)
        dxDrawText(
            titTxt,
            curX + 70 * scale,
            curY + 20 * scale,
            curX + curW - 70 * scale,
            curY + 50 * scale,
            tocolor(255, 255, 255, 255),
            scale,
            fontTitle,
            "center",
            "center"
        )



        local startY = curY + 85 * scale
        local rowW, rowH = 680 * scale, 42 * scale
        local gap = 8 * scale
        local rowX = curX + (curW - rowW) / 2
        local totalFilas = #subMenuData
        local maxScroll = math.max(0, totalFilas - 8)
        if subScrollOffset > maxScroll then
            subScrollOffset = maxScroll
        end
        local finalRender = math.min(8, totalFilas)

        for idx = 1, finalRender do
            local i = idx + subScrollOffset
            local data = subMenuData[i]
            if data then
                local rowY = startY + (idx - 1) * (rowH + gap)
                local rowHoverAlpha = 220
                local nameColor = tocolor(255, 255, 255, 255)

                if cursorInPosition(rowX, rowY, rowW, rowH) then
                    rowHoverAlpha = 255
                    nameColor = tocolor(255, 220, 100, 255)
                end

                dxDrawImage(
                    rowX,
                    rowY,
                    rowW,
                    rowH,
                    "Assets/IMG/list0.png",
                    0, 0, 0,
                    tocolor(255, 255, 255, rowHoverAlpha)
                )

                local rankColor = tocolor(255, 255, 255, 220)
                if i == 1 then
                    rankColor = tocolor(255, 215, 0, 255)
                elseif i == 2 then
                    rankColor = tocolor(200, 200, 200, 255)
                elseif i == 3 then
                    rankColor = tocolor(205, 127, 50, 255)
                end

                dxDrawText(
                    tostring(i),
                    rowX + 15 * scale,
                    rowY,
                    rowX + 45 * scale,
                    rowY + rowH,
                    rankColor,
                    scale,
                    fontText,
                    "center",
                    "center"
                )

                dxDrawText(
                    data.nombre or "Desconocido",
                    rowX + 60 * scale,
                    rowY,
                    rowX + 450 * scale,
                    rowY + rowH,
                    nameColor,
                    scale,
                    fontText,
                    "left",
                    "center"
                )

                dxDrawText(
                    tostring(data.rutas or 0) .. " rutas",
                    rowX + 460 * scale,
                    rowY,
                    rowX + rowW - 20 * scale,
                    rowY + rowH,
                    tocolor(255, 200, 0, 255),
                    scale,
                    fontText,
                    "right",
                    "center"
                )
            end
        end
    else
        dxDrawText(
            "RUTAS RANKING | Colombia Reals",
            curX,
            curY + 20 * scale,
            curX + curW,
            curY + 55 * scale,
            tocolor(255, 255, 255, 255),
            scale,
            fontTitle,
            "center",
            "center"
        )

        local searchX = curX + (curW - 680 * scale) / 2
        local searchY = curY + 75 * scale
        local searchW = 680 * scale
        local searchH = 35 * scale

        local searchColor = tocolor(255, 255, 255, 120)
        if searchActive then
            searchColor = tocolor(255, 200, 0, 220)
        elseif cursorInPosition(searchX, searchY, searchW, searchH) then
            searchColor = tocolor(255, 255, 255, 180)
        end

        dxDrawImage(
            searchX,
            searchY,
            searchW,
            searchH,
            "Assets/IMG/input0.png",
            0, 0, 0,
            searchColor
        )

        local iconSize = 18 * scale
        local iconX = searchX + 15 * scale
        local iconY = searchY + (searchH - iconSize) / 2
        dxDrawImage(
            iconX,
            iconY,
            iconSize,
            iconSize,
            "Assets/IMG/search.png",
            0, 0, 0,
            tocolor(255, 255, 255, 200)
        )

        local mostrarTexto = searchText
        local textColor = tocolor(255, 255, 255, 255)
        if searchText == "" and not searchActive then
            mostrarTexto = "Buscar faccion..."
            textColor = tocolor(200, 200, 200, 120)
        end

        if searchActive and (getTickCount() % 1000 < 500) then
            mostrarTexto = mostrarTexto .. "|"
        end

        dxDrawText(
            mostrarTexto,
            searchX + 45 * scale,
            searchY,
            searchX + searchW - 15 * scale,
            searchY + searchH,
            textColor,
            scale,
            fontText,
            "left",
            "center"
        )

        local startY = curY + 130 * scale
        local rowW, rowH = 680 * scale, 45 * scale
        local gap = 10 * scale
        local rowX = curX + (curW - rowW) / 2

        local datosFiltrados = {}
        local textoBusqueda = string.lower(searchText)
        for _, data in ipairs(datosRutas) do
            local factionNameLower = string.lower(data.factionName or "")
            if textoBusqueda == "" or string.find(factionNameLower, textoBusqueda, 1, true) then
                table.insert(datosFiltrados, data)
            end
        end

        local totalFilas = #datosFiltrados
        local maxScroll = math.max(0, totalFilas - 6)
        if scrollOffset > maxScroll then
            scrollOffset = maxScroll
        end
        local finalRender = math.min(6, totalFilas)

        for idx = 1, finalRender do
            local i = idx + scrollOffset
            local data = datosFiltrados[i]
            if data then
                local rowY = startY + (idx - 1) * (rowH + gap)
                local rowHoverAlpha = 220
                local nameColor = tocolor(255, 255, 255, 255)

                if cursorInPosition(rowX, rowY, rowW, rowH) then
                    rowHoverAlpha = 255
                    nameColor = tocolor(255, 220, 100, 255)
                end

                dxDrawImage(
                    rowX,
                    rowY,
                    rowW,
                    rowH,
                    "Assets/IMG/list0.png",
                    0, 0, 0,
                    tocolor(255, 255, 255, rowHoverAlpha)
                )

                local rankColor = tocolor(255, 255, 255, 220)
                if i == 1 then
                    rankColor = tocolor(255, 215, 0, 255)
                elseif i == 2 then
                    rankColor = tocolor(200, 200, 200, 255)
                elseif i == 3 then
                    rankColor = tocolor(205, 127, 50, 255)
                end

                dxDrawText(
                    tostring(i),
                    rowX + 15 * scale,
                    rowY,
                    rowX + 45 * scale,
                    rowY + rowH,
                    rankColor,
                    scale,
                    fontText,
                    "center",
                    "center"
                )

                dxDrawText(
                    data.factionName or "Desconocida",
                    rowX + 60 * scale,
                    rowY + (5 + offsetNombreY) * scale,
                    rowX + 330 * scale,
                    rowY + (23 + offsetNombreY) * scale,
                    nameColor,
                    scale,
                    fontText,
                    "left",
                    "center"
                )

                dxDrawText(
                    "ID: " .. tostring(data.factionID),
                    rowX + 60 * scale,
                    rowY + (23 + offsetNombreY) * scale,
                    rowX + 330 * scale,
                    rowY + (40 + offsetNombreY) * scale,
                    tocolor(200, 200, 200, 200),
                    scale,
                    fontList,
                    "left",
                    "center"
                )

                dxDrawText(
                    "Ultima ruta",
                    rowX + 350 * scale,
                    rowY + 5 * scale,
                    rowX + 540 * scale,
                    rowY + 23 * scale,
                    tocolor(255, 255, 255, 200),
                    scale,
                    fontList,
                    "left",
                    "center"
                )

                local fechaTxt = (data.fecha and data.fecha ~= "") and data.fecha or "Ninguna"
                dxDrawText(
                    fechaTxt,
                    rowX + 350 * scale,
                    rowY + 23 * scale,
                    rowX + 540 * scale,
                    rowY + 40 * scale,
                    tocolor(255, 255, 255, 150),
                    scale,
                    fontList,
                    "left",
                    "center"
                )

                dxDrawText(
                    tostring(data.rutas or 0) .. " rutas",
                    rowX + 550 * scale,
                    rowY,
                    rowX + rowW - 20 * scale,
                    rowY + rowH,
                    tocolor(255, 200, 0, 255),
                    scale,
                    fontText,
                    "right",
                    "center"
                )
            end
        end
    end

    dxDrawText(
        "Para Cerrar/Volver en el Panel Es Con Backspace (Tecla Borrar)",
        curX,
        curY + curH - 30 * scale,
        curX + curW,
        curY + curH - 10 * scale,
        tocolor(200, 200, 200, 150),
        scale,
        fontList,
        "center",
        "center"
    )
end
