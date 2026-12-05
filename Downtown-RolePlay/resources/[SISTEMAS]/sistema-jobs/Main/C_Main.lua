local localPlayer = getLocalPlayer()
local root = getRootElement()
local sw, sh = guiGetScreenSize()
local relX, relY = (sw / 1920), (sh / 1080)
local panelW, panelH = 1000 * relX, 640 * relY
local panelX, panelY = (sw - panelW) / 2, (sh - panelH) / 2
local visible = false
local fontHead, fontSub, fontBtn, fontCard, fontReward
local shader = nil

local deliveryMarkers = {}
local trashMarkers = {}
local trashObjects = {}

local function loadFonts()
    if not fontHead then
        fontHead = dxCreateFont(ConfigJobs.FontPath, 34 * relY) or "default-bold"
        fontSub = dxCreateFont(ConfigJobs.FontPath, 11 * relY) or "default"
        fontBtn = dxCreateFont(ConfigJobs.FontPath, 14 * relY) or "default-bold"
        fontCard = dxCreateFont(ConfigJobs.FontPath, 20 * relY) or "default-bold"
        fontReward = dxCreateFont(ConfigJobs.FontPath, 13 * relY) or "default-bold"
    end
end

local function createMarkers()
    if not ConfigJobs or not ConfigJobs.MarkerPositions then
        outputDebugString("[sistema-jobs] ConfigJobs no cargado; markers omitidos.", 2)
        return
    end
    -- Mesero usa cr_target en mesas 12842; ya no hay markers de entrega por cilindro
    for i, pos in ipairs(ConfigJobs.MarkerPositions) do
        local m = createMarker(pos[1], pos[2], pos[3] - 1, "cylinder", 1.5, 0, 0, 0, 0)
        setElementAlpha(m, 0)
        setElementInterior(m, pos.int or 0)
        setElementDimension(m, pos.dim or 0)
        deliveryMarkers[i] = m
    end
    
    for i, pos in ipairs(ConfigJobs.LugarezBasurasz) do
        local obj = createObject(1265, pos[1], pos[2], pos[3] - 0.7)
        local m = createMarker(pos[1], pos[2], pos[3] - 1, "cylinder", 1.5, 0, 0, 0, 0)
        setElementInterior(obj, pos.int or 0)
        setElementDimension(obj, pos.dim or 0)
        setElementInterior(m, pos.int or 0)
        setElementDimension(m, pos.dim or 0)
        setElementData(m, "Job:TrashMarker", i)
        trashMarkers[i] = m
        trashObjects[i] = obj
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    createMarkers()
end)

addEvent("Samuelito:VerBasura", true)
addEventHandler("Samuelito:VerBasura", root, function(index, isVisible)
    if trashObjects[index] then
        setElementAlpha(trashObjects[index], isVisible and 255 or 0)
        setElementCollisionsEnabled(trashObjects[index], isVisible)
    end
end)

local currentTrash = nil
addEventHandler("onClientMarkerHit", root, function(hitPlayer, matchDim)
    if hitPlayer == localPlayer and matchDim then
        if getElementData(source, "Job:TrashMarker") then
            if getElementData(localPlayer, "Job:Running") == "basura" then
                local index = getElementData(source, "Job:TrashMarker")
                if getElementAlpha(trashObjects[index]) > 0 then
                    currentTrash = index
                    exports["crp_notify"]:AddDefault("warning", "Trabajos Prision", "Presiona 'H' para recolectar los residuos.")
                end
            end
        end
    end
end)

addEventHandler("onClientMarkerLeave", root, function(hitPlayer)
    if hitPlayer == localPlayer then
        if getElementData(source, "Job:TrashMarker") then
            currentTrash = nil
        end
    end
end)

bindKey("h", "down", function()
    if currentTrash and getElementData(localPlayer, "Job:Running") == "basura" then
        if not isElementFrozen(localPlayer) then
            triggerServerEvent("Samuelito:MisionBasura", localPlayer, currentTrash)
            exports["crp_notify"]:AddDefault("success", "Trabajos Prision", "Limpiando zona... Aguarda 10 segundos.")
            currentTrash = nil
        end
    end
end)


function dxDrawBordosRectangle(x, y, width, height, color, borderColor, radius, borderSize, postGUI)
    radius = radius or 5
    borderSize = borderSize or 1
    local innerX, innerY = x + borderSize, y + borderSize
    local innerW, innerH = width - (borderSize * 2), height - (borderSize * 2)
    dxDrawRectangle(x + radius, y, width - radius * 2, height, borderColor, postGUI)
    dxDrawRectangle(x, y + radius, radius, height - radius * 2, borderColor, postGUI)
    dxDrawRectangle(x + width - radius, y + radius, radius, height - radius * 2, borderColor, postGUI)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + width - radius, y + radius, radius, 270, 360, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + radius, y + height - radius, radius, 90, 180, borderColor, borderColor, 8, 1, postGUI)
    dxDrawCircle(x + width - radius, y + height - radius, radius, 0, 90, borderColor, borderColor, 8, 1, postGUI)
    dxDrawRectangle(innerX + radius, innerY, innerW - radius * 2, innerH, color, postGUI)
    dxDrawRectangle(innerX, innerY + radius, radius, innerH - radius * 2, color, postGUI)
    dxDrawRectangle(innerX + innerW - radius, innerY + radius, radius, innerH - radius * 2, color, postGUI)
    dxDrawCircle(innerX + radius, innerY + radius, radius, 180, 270, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + innerW - radius, innerY + radius, radius, 270, 360, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + radius, innerY + innerH - radius, radius, 90, 180, color, color, 8, 1, postGUI)
    dxDrawCircle(innerX + innerW - radius, innerY + innerH - radius, radius, 0, 90, color, color, 8, 1, postGUI)
end

local function drawShaderBackground(x, y, w, h, radius, borderCol, borderSize, alpha, fallbackCol)
    if not shader then shader = dxCreateShader("Assets/Shader/Degrade.fx") end
    if shader then
        dxSetShaderValue(shader, "gSize", w - (borderSize * 2), h - (borderSize * 2))
        dxSetShaderValue(shader, "gRadius", radius or (18 * relY))
        dxDrawBordosRectangle(x, y, w, h, tocolor(0, 0, 0, 0), borderCol, radius, borderSize, true)
        dxDrawImage(x + borderSize, y + borderSize, w - (borderSize * 2), h - (borderSize * 2), shader, 0, 0, 0, tocolor(255, 255, 255, alpha or 220), true)
    else
        dxDrawBordosRectangle(x, y, w, h, fallbackCol or tocolor(20, 20, 20, 230), borderCol, radius, borderSize, true)
    end
end

local function renderWorkerPanel()
    local runningJob = getElementData(localPlayer, "Job:Running")
    local isTrashJob = (runningJob == "basura")
    local wW, wH = 450 * relX, (isTrashJob and 220 or 300) * relY
    local wX, wY = (sw - wW) / 2, (sh - wH) / 2
    local accent = tocolor(unpack(ConfigJobs.AccentColor))
    drawShaderBackground(wX, wY, wW, wH, 15 * relY, tocolor(60, 60, 60, 255), 2, 245, tocolor(10, 10, 10, 250))
    dxDrawText("GESTIÓN DE TURNO TRABAJO", wX, wY + 25 * relY, wX + wW, nil, accent, 0.7, fontHead, "center", "top", false, false, true)
    dxDrawRectangle(wX + 50 * relX, wY + 75 * relY, wW - 100 * relX, 1, tocolor(255, 255, 255, 30), true)
    local mx, my = getCursorPosition()
    if mx then mx, my = mx * sw, my * sh else mx, my = -1, -1 end
    local btnW, btnH = 300 * relX, 55 * relY
    local btnX = wX + (wW - btnW) / 2
    if not isTrashJob then
        local b1Y = wY + 110 * relY
        local b1Hvr = mx >= btnX and mx <= btnX + btnW and my >= b1Y and my <= b1Y + btnH
        dxDrawBordosRectangle(btnX, b1Y, btnW, btnH, b1Hvr and accent or tocolor(30, 30, 30, 200), b1Hvr and tocolor(255, 255, 255, 100) or tocolor(60, 60, 60, 150), 10 * relY, 1, true)
        dxDrawText("IR A COCINA (OJO)", btnX, b1Y, btnX + btnW, b1Y + btnH, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", false, false, true)
        local b2Y = wY + 185 * relY
        local b2Hvr = mx >= btnX and mx <= btnX + btnW and my >= b2Y and my <= b2Y + btnH
        dxDrawBordosRectangle(btnX, b2Y, btnW, btnH, b2Hvr and tocolor(200, 50, 50, 255) or tocolor(100, 30, 30, 200), b2Hvr and tocolor(255, 255, 255, 100) or tocolor(60, 60, 60, 150), 10 * relY, 1, true)
        dxDrawText("QUITAR TRABAJO", btnX, b2Y, btnX + btnW, b2Y + btnH, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", false, false, true)
    else
        local b2Y = wY + 110 * relY
        local b2Hvr = mx >= btnX and mx <= btnX + btnW and my >= b2Y and my <= b2Y + btnH
        dxDrawBordosRectangle(btnX, b2Y, btnW, btnH, b2Hvr and tocolor(200, 50, 50, 255) or tocolor(100, 30, 30, 200), b2Hvr and tocolor(255, 255, 255, 100) or tocolor(60, 60, 60, 150), 10 * relY, 1, true)
        dxDrawText("QUITAR TRABAJO", btnX, b2Y, btnX + btnW, b2Y + btnH, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", false, false, true)
    end
    dxDrawText("Presiona 'Backspace' para cerrar gestión", wX, wY + wH - 30 * relY, wX + wW, nil, tocolor(150, 150, 150, 200), 0.8, fontSub, "center", "top", false, false, true)
end

local function renderJobs()
    if not visible then return end
    loadFonts()
    if getElementData(localPlayer, "Job:Running") then
        renderWorkerPanel()
        return
    end
    local accent = tocolor(unpack(ConfigJobs.AccentColor))
    local bCol = tocolor(60, 60, 60, 255)
    drawShaderBackground(panelX, panelY, panelW, panelH, 18 * relY, bCol, 2, 245, tocolor(10, 10, 10, 250))
    local headerH = 140 * relY
    local headerX, headerY, headerW = panelX + 45 * relX, panelY + 35 * relY, panelW - 90 * relX
    drawShaderBackground(headerX, headerY, headerW, headerH, 15 * relY, tocolor(75, 75, 75, 150), 1, 140, tocolor(25, 25, 25, 200))
    dxDrawImage(headerX + 35 * relX, headerY + (headerH - 70 * relY) / 2, 70 * relX, 70 * relY, ConfigJobs.JobIcon, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    dxDrawText("TRABAJOS PRISIÓN", headerX + 120 * relX, headerY + 25 * relY, nil, nil, accent, 1, fontHead, "left", "top", false, false, true)
    local workersC = getElementData(root, "Jobs:WorkersCount_comida") or 0
    local workersB = getElementData(root, "Jobs:WorkersCount_basura") or 0
    dxDrawText("Meseros: "..workersC.."/3 | Recogedores: "..workersB.."/3", headerX + 120 * relX, headerY + 65 * relY, nil, nil, tocolor(200, 200, 200, 200), 1, fontSub, "left", "top", false, false, true)
    dxDrawText(ConfigJobs.HeaderDesc, headerX + 120 * relX, headerY + 95 * relY, headerX + headerW - 50 * relX, nil, tocolor(180, 180, 180, 255), 1, fontSub, "left", "top", true, false, true)
    local mx, my = getCursorPosition()
    if mx then mx, my = mx * sw, my * sh else mx, my = -1, -1 end
    local cardW, cardH = 430 * relX, 390 * relY
    local cardAreaY = headerY + headerH + 30 * relY
    for i, job in ipairs(ConfigJobs.Jobs) do
        local cX = panelX + 45 * relX + (i-1) * (cardW + 50 * relX)
        local cY = cardAreaY
        drawShaderBackground(cX, cY, cardW, cardH, 15 * relY, tocolor(60, 60, 60, 180), 1, 100, tocolor(15, 15, 15, 180))
        dxDrawText(job.name:upper(), cX, cY + 40 * relY, cX + cardW, nil, accent, 1, fontCard, "center", "top", false, false, true)
        dxDrawRectangle(cX + 70 * relX, cY + 90 * relY, cardW - 140 * relX, 1, accent, true)
        dxDrawText(job.desc, cX + 50 * relX, cY + 115 * relY, cX + cardW - 50 * relX, cY + 220 * relY, tocolor(230, 230, 230, 255), 1, fontSub, "center", "top", true, true, true)
        local infoY = cY + 235 * relY
        dxDrawText("RECOMPENSA POR ACCIÓN", cX, infoY, cX + cardW, nil, tocolor(120, 120, 120, 255), 0.9, fontReward, "center", "top", false, false, true)
        dxDrawText(job.reward, cX, infoY + 25 * relY, cX + cardW, nil, tocolor(0, 255, 130, 255), 1.1, fontReward, "center", "top", false, false, true)
        local btnW, btnH = 240 * relX, 60 * relY
        local btnX, btnY = cX + (cardW - btnW) / 2, cY + cardH - 85 * relY
        local bHvr = mx >= btnX and mx <= btnX + btnW and my >= btnY and my <= btnY + btnH
        dxDrawBordosRectangle(btnX, btnY, btnW, btnH, bHvr and accent or tocolor(35, 35, 35, 255), bHvr and tocolor(255, 255, 255, 120) or tocolor(80, 80, 80, 150), 12 * relY, 1, true)
        dxDrawText("COMENZAR TURNO", btnX, btnY, btnX + btnW, btnY + btnH, bHvr and tocolor(255, 255, 255, 255) or tocolor(210, 210, 210, 255), 1, fontBtn, "center", "center", false, false, true)
    end
end

----------------------------------------------------------------
-- Panel DX: handler solo con visible=true (IPB en idle ~0)
----------------------------------------------------------------
local renderHandlerActive = false

local function updateLayoutFromScreen()
    sw, sh = guiGetScreenSize()
    relX, relY = (sw / 1920), (sh / 1080)
    panelW, panelH = 1000 * relX, 640 * relY
    panelX, panelY = (sw - panelW) / 2, (sh - panelH) / 2
end

local function renderJobsMain()
    renderJobs()
    if not visible and renderHandlerActive then
        removeEventHandler("onClientRender", root, renderJobsMain)
        renderHandlerActive = false
    end
end

local function attachJobsRender()
    if not renderHandlerActive then
        updateLayoutFromScreen()
        addEventHandler("onClientRender", root, renderJobsMain)
        renderHandlerActive = true
    end
end

local function detachJobsRender()
    if renderHandlerActive then
        removeEventHandler("onClientRender", root, renderJobsMain)
        renderHandlerActive = false
    end
end

addEventHandler("onClientRestore", root, function()
    if renderHandlerActive then
        updateLayoutFromScreen()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    detachJobsRender()
end)

addEventHandler("onClientClick", root, function(btn, state, cx, cy, wx, wy, wz, element)
    if btn == "left" and state == "down" then
        if element and getElementData(element, "jobPed") then
            local px, py, pz = getElementPosition(localPlayer)
            local ex, ey, ez = getElementPosition(element)
            local dist = getDistanceBetweenPoints3D(px, py, pz, ex, ey, ez)
            if dist < 6 then
                if not visible then
                    visible = true
                    showCursor(true)
                    playSoundFrontEnd(1)
                    attachJobsRender()
                end
            else
                exports["crp_notify"]:AddDefault("error", "Trabajos Prision", "Acércate más al encargado de labores.")
            end
            return
        end
        local mx, my = getCursorPosition()
        if not mx then return end
        mx, my = mx * sw, my * sh
        if visible then
            local runningJob = getElementData(localPlayer, "Job:Running")
            if runningJob then
                local isTrashJob = (runningJob == "basura")
                local wW, wH = 450 * relX, (isTrashJob and 220 or 300) * relY
                local wX, wY = (sw - wW) / 2, (sh - wH) / 2
                local btnW, btnH = 300 * relX, 55 * relY
                local btnX = wX + (wW - btnW) / 2
                if mx >= btnX and mx <= btnX + btnW then
                    if not isTrashJob then
                        if my >= wY + 110 * relY and my <= wY + 110 * relY + btnH then
                            triggerServerEvent("Samuelito:OtraBandeja", localPlayer)
                            visible = false; showCursor(false)
                        elseif my >= wY + 185 * relY and my <= wY + 185 * relY + btnH then
                            triggerServerEvent("Samuelito:DejarLaburo", localPlayer)
                            visible = false; showCursor(false)
                        end
                    else
                        if my >= wY + 110 * relY and my <= wY + 110 * relY + btnH then
                            triggerServerEvent("Samuelito:DejarLaburo", localPlayer)
                            visible = false; showCursor(false)
                        end
                    end
                end
                return
            end
            local cardW, cardH = 430 * relX, 390 * relY
            local cardAreaY = (panelY + 35 * relY) + 140 * relY + 30 * relY
            for i, job in ipairs(ConfigJobs.Jobs) do
                local cX = panelX + 45 * relX + (i-1) * (cardW + 50 * relX)
                local btnW, btnH = 240 * relX, 60 * relY
                local btnX, btnY = cX + (cardW - btnW) / 2, cardAreaY + cardH - 85 * relY
                if mx >= btnX and mx <= btnX + btnW and my >= btnY and my <= btnY + btnH then
                    triggerServerEvent("Samuelito:EmpezarLaburo", localPlayer, job.id)
                    visible = false; showCursor(false)
                    return
                end
            end
        end
    end
end)

addEventHandler("onClientKey", root, function(btn, state)
    if btn == "backspace" and state and visible then
        visible = false
        showCursor(false)
        detachJobsRender()
    end
end)

addCommandHandler("trabajospara", function()
    visible = not visible
    showCursor(visible)
    if visible then
        attachJobsRender()
    else
        detachJobsRender()
    end
end)
