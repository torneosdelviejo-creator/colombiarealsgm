sw, sh = guiGetScreenSize()
sx, sy = sw / 1366, sh / 768
escalaY = sh / 1080

fontRegular = dxCreateFont("assets/fonts/Poppins-Regular.ttf", 12 * escalaY)
fontBold = dxCreateFont("assets/fonts/Poppins-Bold.ttf", 14 * escalaY)
fontMedium = dxCreateFont("assets/fonts/Poppins-Medium.ttf", 11 * escalaY)
fontSemiBold = dxCreateFont("assets/fonts/Poppins-SemiBold.ttf", 13 * escalaY)
fontTitle = dxCreateFont("assets/fonts/Poppins-Bold.ttf", 18 * escalaY)
fontSmall = dxCreateFont("assets/fonts/Poppins-Regular.ttf", 10 * escalaY)
fontPrice = dxCreateFont("assets/fonts/Poppins-Bold.ttf", 20 * escalaY)
fontBtn = dxCreateFont("assets/fonts/Poppins-SemiBold.ttf", 10 * escalaY)
fontLeave = dxCreateFont("assets/fonts/Poppins-Bold.ttf", 12 * escalaY)

xC, yC, zC, rX, rY, rZ = nil, nil, nil, nil, nil, nil
xV, yV, zV, rotV = nil, nil, nil, nil

local tabVeh = {}
local indexV = 1
local vehTest = nil
local scrollOffset = 0
local panelOpen = false
local buyPanelOpen = false
local isInTestDrive = false
local timerTestDrive = nil
local cuponInput = ""
local cuponDescuento = 0
local metodoPagoSel = "efectivo"
local cuponInputActive = false
local cuponMsgInvalido = false

local selectedColor = {255, 255, 255}

local hsvHue = 0
local hsvSat = 1
local hsvVal = 1
local hsvPickerDragging = false
local hsvHueBarDragging = false

panelIzqW = sx * 220
panelIzqY = sy * 70
panelIzqH = sh - panelIzqY
panelDerW = sx * 280
panelDerH = sh * 0.65
panelDerX = sw - panelDerW - sx * 15
panelDerY = sy * 15

itemHeight = sy * 55
listStartY = sy * 130
listAreaH = sh - listStartY - sy * 40
maxVisibleItems = 1

leaveX = sx * 15
leaveY = sy * 15
leaveW = sx * 180
leaveH = sy * 42
leaveIconW = sx * 22
leaveIconH = sy * 22

texLeaveBtn = nil
texLeaveIcon = nil
texBtn67 = nil
btn67W = sx * 105
btn67H = sy * 35
listViewportH = 100
scrollBarX = 0
scrollBarW = sx * 8

scrollDragging = false
scrollDragOffsetY = 0

smoothStats = {velocidad = 0, manejo = 0, frenado = 0, aceleracion = 0, potencia = 0}
targetStats = {velocidad = 0, manejo = 0, frenado = 0, aceleracion = 0, potencia = 0}

testDriveEndTime = nil
testDriveYOffset = 150

function updatePositions()
    xC = Config.Camera.x
    yC = Config.Camera.y
    zC = Config.Camera.z
    rX = Config.Camera.lx
    rY = Config.Camera.ly
    rZ = Config.Camera.lz
    xV = Config.PreviewLocation.x
    yV = Config.PreviewLocation.y
    zV = Config.PreviewLocation.z
    rotV = Config.PreviewLocation.rz
end

function initConceLayout()
    texLeaveBtn = dxCreateTexture("assets/TotoInterface/button_leave.png")
    texLeaveIcon = dxCreateTexture("assets/TotoInterface/leave_icon.png")
    texBtn67 = dxCreateTexture("assets/TotoInterface/button67.png")
    texBgCenter = dxCreateTexture("assets/TotoInterface/bg_center.png")
    texBtn69 = dxCreateTexture("assets/TotoInterface/button69.png")
    texPunto = dxCreateTexture("assets/TotoInterface/punto.png")
    texCheck = dxCreateTexture("assets/TotoInterface/check.png")
    leaveH = sy * 44
    if texLeaveIcon then
        leaveIconW, leaveIconH = dxGetMaterialSize(texLeaveIcon)
    else
        leaveIconW = sx * 22
        leaveIconH = sy * 22
    end
    if texBtn67 then
        btn67W, btn67H = dxGetMaterialSize(texBtn67)
    else
        btn67W = sx * 105
        btn67H = sy * 35
    end
    local gapAfterLeave = sy * 12
    panelIzqY = leaveY + leaveH + gapAfterLeave
    panelIzqH = sh - panelIzqY
    listStartY = panelIzqY + sy * 70
    listAreaH = sh - listStartY - sy * 40
    maxVisibleItems = math.max(1, math.floor(listAreaH / itemHeight))
    listViewportH = maxVisibleItems * itemHeight
    leaveX = 0
    leaveW = panelIzqW + sx * 10
    scrollBarX = panelIzqW + sx * 10 - scrollBarW - sx * 4
    updatePositions()
end
addEventHandler("onClientResourceStart", resourceRoot, initConceLayout)

function dealerCreateVehicleClient(modelID, x, y, z)
    modelID = tonumber(modelID)
    if not modelID then
        return nil
    end
    local nm = exports.newmodels_red
    if nm and nm.createVehicle then
        local veh = nm:createVehicle(modelID, x, y, z)
        if veh and isElement(veh) then
            return veh
        end
    end
    return createVehicle(modelID, x, y, z)
end

local function configurePreviewVehicle(veh)
    if not isElement(veh) then
        return
    end
    setElementDimension(veh, getElementDimension(localPlayer))
    setElementInterior(veh, getElementInterior(localPlayer))
    setElementFrozen(veh, true)
    setElementRotation(veh, 0, 0, rotV)
    setVehicleColor(
        veh,
        selectedColor[1],
        selectedColor[2],
        selectedColor[3],
        selectedColor[1],
        selectedColor[2],
        selectedColor[3]
    )
end

function applyPreviewModel()
    if #tabVeh == 0 then
        return
    end
    local mid = tonumber(tabVeh[indexV].model)
    if not mid or mid <= 0 then
        return
    end

    if isElement(vehTest) then
        destroyElement(vehTest)
        vehTest = nil
    end

    vehTest = dealerCreateVehicleClient(mid, xV, yV, zV)
    if isElement(vehTest) then
        configurePreviewVehicle(vehTest)
        updateStats()
        setTimer(updateStats, 100, 1)
        setTimer(updateStats, 750, 1)
    else
        outputDebugString("[crp_conceV2] No se pudo crear preview para modelo " .. tostring(mid), 1)
    end
end

function isCursorOver(x, y, w, h)
    local cx, cy = getCursorPosition()
    if cx and cy then
        cx, cy = cx * sw, cy * sh
        return cx >= x and cx <= x + w and cy >= y and cy <= y + h
    end
    return false
end

function isPointInRect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

function dxDrawRoundedRect(rx, ry, rw, rh, color, radius)
    radius = radius or (rh / 2)
    if radius > rh / 2 then radius = rh / 2 end
    if radius > rw / 2 then radius = rw / 2 end
    if radius < 1 then
        dxDrawRectangle(rx, ry, rw, rh, color)
        return
    end
    dxDrawRectangle(rx + radius, ry, rw - radius * 2, rh, color)
    dxDrawRectangle(rx, ry + radius, radius, rh - radius * 2, color)
    dxDrawRectangle(rx + rw - radius, ry + radius, radius, rh - radius * 2, color)
    dxDrawCircle(rx + radius, ry + radius, radius, 180, 270, color, color, 16)
    dxDrawCircle(rx + rw - radius, ry + radius, radius, 270, 360, color, color, 16)
    dxDrawCircle(rx + radius, ry + rh - radius, radius, 90, 180, color, color, 16)
    dxDrawCircle(rx + rw - radius, ry + rh - radius, radius, 0, 90, color, color, 16)
end

function formatNumber(number)
    local formatted = tostring(number)
    while true do
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then break end
    end
    return formatted
end

function lerpValue(current, target, speed)
    local diff = target - current
    if math.abs(diff) < 0.5 then return target end
    return current + diff * speed
end

function hsvToRgb(h, s, v)
    local r, g, b
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    local mod = i % 6
    if mod == 0 then
        r, g, b = v, t, p
    elseif mod == 1 then
        r, g, b = q, v, p
    elseif mod == 2 then
        r, g, b = p, v, t
    elseif mod == 3 then
        r, g, b = p, q, v
    elseif mod == 4 then
        r, g, b = t, p, v
    else
        r, g, b = v, p, q
    end
    return math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)
end

function updateStats()
    if not isElement(vehTest) then return end
    local handling = getVehicleHandling(vehTest)
    if not handling then return end
    local maxVel = handling["maxVelocity"] or 200
    local accel = handling["engineAcceleration"] or 10
    local brake = handling["brakeDeceleration"] or 5
    local steering = handling["steeringLock"] or 30
    local mass = handling["mass"] or 1500
    targetStats.velocidad = math.min((maxVel / 300) * 100, 100)
    targetStats.manejo = math.min((steering / 40) * 100, 100)
    targetStats.frenado = math.min((brake / 20) * 100, 100)
    targetStats.aceleracion = math.min((accel / 30) * 100, 100)
    targetStats.potencia = math.min(((accel * mass / 1000) / 50) * 100, 100)
end

function getScrollThumbGeometry()
    local totalItems = #tabVeh
    local maxOffset = math.max(0, totalItems - maxVisibleItems)
    local trackY = listStartY
    local trackH = listViewportH
    if maxOffset <= 0 or totalItems <= 0 then
        return scrollBarX, trackY, scrollBarW, trackH, trackY, trackH
    end
    local thumbH = math.max(sy * 28, (maxVisibleItems / totalItems) * trackH)
    thumbH = math.min(thumbH, trackH)
    local t = scrollOffset / maxOffset
    local thumbY = trackY + (trackH - thumbH) * t
    return scrollBarX, thumbY, scrollBarW, thumbH, trackY, trackH
end

function getColorPickerGeometry()
    local derContentX = panelDerX + sx * 20
    local derContentW = panelDerW - sx * 40
    local statSpacing = sy * 38
    local statsStartY = panelDerY + sy * 70
    local priceY = statsStartY + 5 * statSpacing + sy * 10
    local colorY = priceY + sy * 45
    local labelY = colorY
    local pickerY = colorY + sy * 25
    local hueBarW = sx * 18
    local hueBarGap = sx * 8
    local pickerW = derContentW - hueBarW - hueBarGap
    local pickerH = sy * 80
    local hueBarX = derContentX + pickerW + hueBarGap
    local hueBarH = pickerH
    return derContentX, pickerY, pickerW, pickerH, hueBarX, hueBarW, hueBarH, labelY
end

function handleConceClick(absX, absY)
    if isPointInRect(absX, absY, leaveX, leaveY, leaveW, leaveH) then
        closePanelConce()
        return
    end
    if #tabVeh == 0 then return end
    local pickerX, pickerY, pickerW, pickerH, hueBarX, hueBarW, hueBarH = getColorPickerGeometry()
    if isPointInRect(absX, absY, pickerX, pickerY, pickerW, pickerH) then
        hsvPickerDragging = true
        local relX = (absX - pickerX) / pickerW
        local relY = (absY - pickerY) / pickerH
        hsvSat = math.max(0, math.min(1, relX))
        hsvVal = math.max(0, math.min(1, 1 - relY))
        local r, g, b = hsvToRgb(hsvHue, hsvSat, hsvVal)
        selectedColor = {r, g, b}
        if isElement(vehTest) then
            setVehicleColor(vehTest, r, g, b, r, g, b)
        end
        return
    end
    if isPointInRect(absX, absY, hueBarX, pickerY, hueBarW, hueBarH) then
        hsvHueBarDragging = true
        local relY = (absY - pickerY) / hueBarH
        hsvHue = math.max(0, math.min(0.9999, relY))
        local r, g, b = hsvToRgb(hsvHue, hsvSat, hsvVal)
        selectedColor = {r, g, b}
        if isElement(vehTest) then
            setVehicleColor(vehTest, r, g, b, r, g, b)
        end
        return
    end
    local totalItems = #tabVeh
    local maxOffset = math.max(0, totalItems - maxVisibleItems)
    scrollOffset = math.max(0, math.min(scrollOffset, maxOffset))
    if totalItems > maxVisibleItems then
        local tx, ty, tw, th, trackY, trackH = getScrollThumbGeometry()
        if isPointInRect(absX, absY, tx, ty, tw, th) then
            scrollDragging = true
            scrollDragOffsetY = absY - ty
            return
        end
        if isPointInRect(absX, absY, scrollBarX, trackY, scrollBarW, trackH) then
            local rel = (absY - trackY) / trackH
            rel = math.max(0, math.min(1, rel))
            scrollOffset = math.floor(rel * maxOffset + 0.5)
            local ntx, nty, ntw, nth = getScrollThumbGeometry()
            scrollDragging = true
            scrollDragOffsetY = absY - nty
            return
        end
    end
    local listRowWClick = panelIzqW - sx * 6
    if totalItems > maxVisibleItems then
        listRowWClick = math.max(sx * 50, scrollBarX - sx * 12)
    end
    for i = 0, maxVisibleItems - 1 do
        local idx = scrollOffset + i + 1
        if idx <= totalItems then
            local itemY = listStartY + (i * itemHeight)
            if isPointInRect(absX, absY, sx * 8, itemY, listRowWClick, itemHeight - sy * 3) then
                indexV = idx
                applyPreviewModel()
                return
            end
        end
    end
    local btnScale = 1.25
    local btnDrawW = btn67W * btnScale
    local btnDrawH = btn67H * btnScale
    local btnY = panelDerY + panelDerH - btnDrawH - sy * 15
    local btnComprarX = panelDerX + sx * 20
    local btnTestX = panelDerX + panelDerW - btnDrawW - sx * 20
    if isPointInRect(absX, absY, btnComprarX, btnY, btnDrawW, btnDrawH) then
        buyPanelOpen = true
        cuponInput = ""
        cuponDescuento = 0
        metodoPagoSel = "efectivo"
        cuponInputActive = false
        return
    end
    if isPointInRect(absX, absY, btnTestX, btnY, btnDrawW, btnDrawH) then
        local modelID = tabVeh[indexV].model
        triggerServerEvent("probarVehiculo", localPlayer, modelID, selectedColor[1], selectedColor[2], selectedColor[3])
        closePanelConce()
        return
    end
end
function drawTestDriveHUD()
    if not isInTestDrive then
        removeEventHandler("onClientRender", root, drawTestDriveHUD)
        return
    end
    local remaining = math.max(0, math.ceil((testDriveEndTime - getTickCount()) / 1000))
    if remaining <= 0 then
        isInTestDrive = false
        removeEventHandler("onClientRender", root, drawTestDriveHUD)
        return
    end
    local mins = math.floor(remaining / 60)
    local secs = remaining % 60
    local timeStr = string.format("%d:%02d", mins, secs)
    local boxW = sx * 180
    local boxH = sy * 50
    local boxX = (sw - boxW) / 2
    local boxY = sy * testDriveYOffset
    dxDrawRectangle(boxX, boxY, boxW, boxH, tocolor(0, 0, 0, 170))
    dxDrawRectangle(boxX, boxY, boxW, 2, tocolor(200, 80, 80, 255))
    dxDrawText("Test Drive", boxX, boxY + sy * 4, boxX + boxW, boxY + sy * 20, tocolor(200, 200, 200, 255), 1, fontSmall, "center", "center", true, false, false, false, false)
    dxDrawText(timeStr, boxX, boxY + sy * 18, boxX + boxW, boxY + sy * 48, tocolor(255, 255, 255, 255), 1, fontPrice, "center", "center", true, false, false, false, false)
end

function conceClickHandler(button, state, absX, absY)
    if not panelOpen then return end
    if button ~= "left" then return end
    if state == "down" then
        if buyPanelOpen then
            handleBuyPanelClick(absX, absY)
        else
            handleConceClick(absX, absY)
        end
    elseif state == "up" then
        scrollDragging = false
        hsvPickerDragging = false
        hsvHueBarDragging = false
    end
end

function conceScrollUp()
    if not panelOpen then return end
    scrollOffset = math.max(0, scrollOffset - 3)
end

function conceScrollDown()
    if not panelOpen then return end
    local maxOffset = math.max(0, #tabVeh - maxVisibleItems)
    scrollOffset = math.min(maxOffset, scrollOffset + 3)
end

function conceEscapeHandler(key, press)
    if not panelOpen then return end
    if key == "escape" and press then
        if buyPanelOpen then
            buyPanelOpen = false
            cuponInputActive = false
            guiSetInputMode("allow_binds")
            cancelEvent()
            return
        end
        closePanelConce()
        cancelEvent()
    end
    if cuponInputActive and buyPanelOpen and press then
        if key == "backspace" then
            cuponInput = string.sub(cuponInput, 1, -2)
            cancelEvent()
        elseif #key == 1 then
            cuponInput = cuponInput .. key
            cancelEvent()
        end
    end
end

function conceMoveHandler()
    local cx, cy = getCursorPosition()
    if not cx or not cy then return end
    cx, cy = cx * sw, cy * sh
    if hsvPickerDragging and getKeyState("mouse1") then
        local pickerX, pickerY, pickerW, pickerH = getColorPickerGeometry()
        local relX = (cx - pickerX) / pickerW
        local relY = (cy - pickerY) / pickerH
        hsvSat = math.max(0, math.min(1, relX))
        hsvVal = math.max(0, math.min(1, 1 - relY))
        local r, g, b = hsvToRgb(hsvHue, hsvSat, hsvVal)
        selectedColor = {r, g, b}
        if isElement(vehTest) then
            setVehicleColor(vehTest, r, g, b, r, g, b)
        end
        return
    elseif hsvPickerDragging then
        hsvPickerDragging = false
    end
    if hsvHueBarDragging and getKeyState("mouse1") then
        local pickerX, pickerY, pickerW, pickerH, hueBarX, hueBarW, hueBarH = getColorPickerGeometry()
        local relY = (cy - pickerY) / hueBarH
        hsvHue = math.max(0, math.min(0.9999, relY))
        local r, g, b = hsvToRgb(hsvHue, hsvSat, hsvVal)
        selectedColor = {r, g, b}
        if isElement(vehTest) then
            setVehicleColor(vehTest, r, g, b, r, g, b)
        end
        return
    elseif hsvHueBarDragging then
        hsvHueBarDragging = false
    end
    if not scrollDragging then return end
    if not getKeyState("mouse1") then
        scrollDragging = false
        return
    end
    local totalItems = #tabVeh
    local maxOffset = math.max(0, totalItems - maxVisibleItems)
    if maxOffset <= 0 then
        scrollDragging = false
        return
    end
    local trackY = listStartY
    local trackH = listViewportH
    local thumbH = math.max(sy * 28, (maxVisibleItems / totalItems) * trackH)
    thumbH = math.min(thumbH, trackH)
    local usable = trackH - thumbH
    if usable <= 0 then
        scrollDragging = false
        return
    end
    local thumbTop = cy - scrollDragOffsetY
    local t = (thumbTop - trackY) / usable
    t = math.max(0, math.min(1, t))
    scrollOffset = math.floor(t * maxOffset + 0.5)
end

function getStackColor(stack)
    local colors = {
        Deportivo = {255, 80, 80},
        SUV = {80, 160, 255},
        Sedan = {180, 180, 180},
        Muscle = {255, 150, 50},
        Classic = {200, 160, 100},
        Pickup = {150, 120, 80},
        Van = {120, 150, 180},
        Camion = {100, 100, 140},
        Motocicletas = {255, 200, 50},
        Exclusivos = {220, 180, 255},
        Nuevos = {46, 200, 110},
        Automoviles = {180, 180, 180},
        Camionetas = {80, 160, 255},
        Industrial = {140, 100, 60},
        Servicios = {80, 200, 120},
        Lujo = {220, 180, 255},
        Lowrider = {255, 100, 200},
        Helicoptero = {100, 200, 255},
        Avion = {150, 220, 255},
        Familiar = {160, 200, 160},
        Coupe = {200, 150, 255},
        Custom = {255, 220, 100},
        Carrera = {255, 60, 60},
        Compacto = {100, 220, 200},
        Bicicleta = {180, 220, 130},
        Especial = {220, 200, 100},
        Transporte = {120, 140, 160},
        ATV = {180, 160, 100},
        Camper = {140, 180, 140},
        Golf = {100, 200, 100},
        Off = {200, 160, 80}
    }
    return colors[stack] or {150, 150, 150}
end

function drawColorPicker()
    local derContentX = panelDerX + sx * 20
    local derContentW = panelDerW - sx * 40
    local pickerX, pickerY, pickerW, pickerH, hueBarX, hueBarW, hueBarH, labelY = getColorPickerGeometry()
    dxDrawText("Color del vehiculo:", derContentX, labelY, derContentX + derContentW, labelY + sy * 20, tocolor(200, 200, 200, 255), 1, fontMedium, "left", "center", true, false, false, false, false)
    local segsX = 32
    local segsY = 32
    local segW = pickerW / segsX
    local segH = pickerH / segsY
    for ix = 0, segsX - 1 do
        for iy = 0, segsY - 1 do
            local s = ix / (segsX - 1)
            local v = 1 - (iy / (segsY - 1))
            local r, g, b = hsvToRgb(hsvHue, s, v)
            dxDrawRectangle(pickerX + ix * segW, pickerY + iy * segH, segW + 1, segH + 1, tocolor(r, g, b, 255))
        end
    end
    dxDrawRectangle(pickerX, pickerY, pickerW, 1, tocolor(60, 60, 60, 200))
    dxDrawRectangle(pickerX, pickerY + pickerH - 1, pickerW, 1, tocolor(60, 60, 60, 200))
    dxDrawRectangle(pickerX, pickerY, 1, pickerH, tocolor(60, 60, 60, 200))
    dxDrawRectangle(pickerX + pickerW - 1, pickerY, 1, pickerH, tocolor(60, 60, 60, 200))
    local cursorPosX = pickerX + hsvSat * pickerW
    local cursorPosY = pickerY + (1 - hsvVal) * pickerH
    local circleRadius = sx * 5
    dxDrawCircle(cursorPosX, cursorPosY, circleRadius + 1, 0, 360, tocolor(0, 0, 0, 180), tocolor(0, 0, 0, 180), 20)
    dxDrawCircle(cursorPosX, cursorPosY, circleRadius, 0, 360, tocolor(255, 255, 255, 255), tocolor(255, 255, 255, 255), 20)
    dxDrawCircle(cursorPosX, cursorPosY, circleRadius - 1.5, 0, 360, tocolor(selectedColor[1], selectedColor[2], selectedColor[3], 255), tocolor(selectedColor[1], selectedColor[2], selectedColor[3], 255), 20)
    local hueStrips = 64
    local hueStripH = hueBarH / hueStrips
    for iy = 0, hueStrips - 1 do
        local h = iy / (hueStrips - 1)
        local r, g, b = hsvToRgb(h, 1, 1)
        dxDrawRectangle(hueBarX, pickerY + iy * hueStripH, hueBarW, hueStripH + 1, tocolor(r, g, b, 255))
    end
    dxDrawRectangle(hueBarX, pickerY, hueBarW, 1, tocolor(60, 60, 60, 200))
    dxDrawRectangle(hueBarX, pickerY + hueBarH - 1, hueBarW, 1, tocolor(60, 60, 60, 200))
    dxDrawRectangle(hueBarX, pickerY, 1, hueBarH, tocolor(60, 60, 60, 200))
    dxDrawRectangle(hueBarX + hueBarW - 1, pickerY, 1, hueBarH, tocolor(60, 60, 60, 200))
    local hueIndicY = pickerY + hsvHue * hueBarH
    local indicH = sy * 3
    dxDrawRectangle(hueBarX - 2, hueIndicY - indicH / 2, hueBarW + 4, indicH, tocolor(255, 255, 255, 255))
    dxDrawRectangle(hueBarX - 2, hueIndicY - indicH / 2, hueBarW + 4, 1, tocolor(0, 0, 0, 150))
    dxDrawRectangle(hueBarX - 2, hueIndicY + indicH / 2 - 1, hueBarW + 4, 1, tocolor(0, 0, 0, 150))
    local previewY = pickerY + pickerH + sy * 6
    local previewSize = sy * 14
    dxDrawRectangle(derContentX - 1, previewY - 1, previewSize + 2, previewSize + 2, tocolor(60, 60, 60, 200))
    dxDrawRectangle(derContentX, previewY, previewSize, previewSize, tocolor(selectedColor[1], selectedColor[2], selectedColor[3], 255))
    local hexText = string.format("#%02X%02X%02X", selectedColor[1], selectedColor[2], selectedColor[3])
    dxDrawText(hexText, derContentX + previewSize + sx * 6, previewY, derContentX + derContentW, previewY + previewSize, tocolor(200, 200, 200, 255), 1, fontSmall, "left", "center", true, false, false, false, false)
end

function panelConce()
    if #tabVeh == 0 then return end
    conceMoveHandler()
    local dt = 0.08
    smoothStats.velocidad = lerpValue(smoothStats.velocidad, targetStats.velocidad, dt)
    smoothStats.manejo = lerpValue(smoothStats.manejo, targetStats.manejo, dt)
    smoothStats.frenado = lerpValue(smoothStats.frenado, targetStats.frenado, dt)
    smoothStats.aceleracion = lerpValue(smoothStats.aceleracion, targetStats.aceleracion, dt)
    smoothStats.potencia = lerpValue(smoothStats.potencia, targetStats.potencia, dt)
    local nombreVeh = tabVeh[indexV].name
    local precioVeh = formatNumber(tabVeh[indexV].cost)
    local stackVeh = tabVeh[indexV].category
    dxDrawImage(0, panelIzqY, panelIzqW + sx * 10, panelIzqH, "assets/TotoInterface/bg_izq.png", 0, 0, 0, tocolor(255, 255, 255, 245))
    dxDrawText("Concesionario", sx * 15, panelIzqY + sy * 15, panelIzqW, panelIzqY + sy * 50, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center", true, false, false, false, false)
    dxDrawRectangle(sx * 15, panelIzqY + sy * 55, panelIzqW - sx * 20, 1, tocolor(255, 255, 255, 40))
    local totalItems = #tabVeh
    local maxOffset = math.max(0, totalItems - maxVisibleItems)
    scrollOffset = math.max(0, math.min(scrollOffset, maxOffset))
    local listRowW = panelIzqW - sx * 6
    if totalItems > maxVisibleItems then
        listRowW = math.max(sx * 50, scrollBarX - sx * 12)
    end
    for i = 0, maxVisibleItems - 1 do
        local idx = scrollOffset + i + 1
        if idx <= totalItems then
            local itemY = listStartY + (i * itemHeight)
            local isSelected = (idx == indexV)
            if isSelected then
                dxDrawRectangle(sx * 8, itemY, listRowW, itemHeight - sy * 3, tocolor(180, 80, 80, 60))
                dxDrawRectangle(sx * 8, itemY, sx * 3, itemHeight - sy * 3, tocolor(200, 80, 80, 255))
            end
            local stackColor = getStackColor(tabVeh[idx].category)
            local catRight = listRowW - sx * 10
            if tabVeh[idx].nuevo then
                local badgeW, badgeH = sx * 46, sy * 13
                local bx = listRowW - badgeW - sx * 8
                local by = itemY + sy * 3
                catRight = bx - sx * 6
                dxDrawRoundedRect(bx, by, badgeW, badgeH, tocolor(46, 180, 90, 235), 3)
                dxDrawText("NUEVO", bx, by, bx + badgeW, by + badgeH, tocolor(255, 255, 255, 255), 1, fontSmall, "center", "center", true, false, false, false, false)
            end
            dxDrawText(tabVeh[idx].category, sx * 18, itemY + sy * 3, catRight, itemY + sy * 16, tocolor(stackColor[1], stackColor[2], stackColor[3], 200), 1, fontSmall, "left", "center", true, false, false, false, false)
            dxDrawText(tabVeh[idx].name, sx * 18, itemY + sy * 15, catRight, itemY + sy * 32, tocolor(255, 255, 255, 255), 1, fontSemiBold, "left", "center", true, false, false, false, false)
            dxDrawText("$" .. formatNumber(tabVeh[idx].cost), sx * 18, itemY + sy * 32, panelIzqW - sx * 15, itemY + sy * 48, tocolor(80, 200, 80, 255), 1, fontMedium, "left", "center", true, false, false, false, false)
            
            local stockVal = tonumber(tabVeh[idx].stock) or 0
            local stockText, stockColor
            if stockVal <= 0 then
                stockText = "AGOTADO"
                stockColor = tocolor(220, 80, 80, 255)
            else
                stockText = "Stock: " .. stockVal
                stockColor = tocolor(200, 200, 200, 255)
            end
            dxDrawText(stockText, sx * 18, itemY + sy * 32, listRowW - sx * 10, itemY + sy * 48, stockColor, 1, fontSmall, "right", "center", true, false, false, false, false)

            if i < maxVisibleItems - 1 and idx < totalItems then
                dxDrawRectangle(sx * 18, itemY + itemHeight - sy * 4, panelIzqW - sx * 40, 1, tocolor(255, 255, 255, 15))
            end
        end
    end
    if totalItems > maxVisibleItems then
        local tx, ty, tw, th, trackY, trackH = getScrollThumbGeometry()
        dxDrawRoundedRect(scrollBarX, trackY, scrollBarW, trackH, tocolor(30, 30, 30, 180))
        local thumbColor = scrollDragging and tocolor(220, 180, 180, 255) or tocolor(180, 120, 120, 220)
        dxDrawRoundedRect(tx, ty, tw, th, thumbColor)
    end
    dxDrawText(tostring(totalItems) .. " vehiculo(s)", sx * 15, sh - sy * 35, panelIzqW, sh - sy * 15, tocolor(255, 255, 255, 120), 1, fontSmall, "center", "center", true, false, false, false, false)
    dxDrawImage(panelDerX, panelDerY, panelDerW, panelDerH, "assets/TotoInterface/bg_der.png", 0, 0, 0, tocolor(255, 255, 255, 245))
    local derContentX = panelDerX + sx * 20
    local derContentW = panelDerW - sx * 40
    dxDrawText(stackVeh, derContentX, panelDerY + sy * 15, derContentX + derContentW, panelDerY + sy * 30, tocolor(150, 150, 150, 200), 1, fontSmall, "left", "center", true, false, false, false, false)
    dxDrawText(nombreVeh, derContentX, panelDerY + sy * 28, derContentX + derContentW, panelDerY + sy * 55, tocolor(255, 255, 255, 255), 1, fontTitle, "left", "center", true, false, false, false, false)
    if tabVeh[indexV].nuevo then
        local badgeW, badgeH = sx * 52, sy * 16
        local bx = derContentX + derContentW - badgeW
        local by = panelDerY + sy * 14
        dxDrawRoundedRect(bx, by, badgeW, badgeH, tocolor(46, 180, 90, 235), 4)
        dxDrawText("NUEVO", bx, by, bx + badgeW, by + badgeH, tocolor(255, 255, 255, 255), 1, fontSmall, "center", "center", true, false, false, false, false)
    end
    dxDrawRectangle(derContentX, panelDerY + sy * 60, derContentW, 1, tocolor(255, 255, 255, 30))
    local statsData = {
        {name = "Velocidad", value = smoothStats.velocidad, color = {80, 200, 120}},
        {name = "Manejo", value = smoothStats.manejo, color = {80, 150, 220}},
        {name = "Frenado", value = smoothStats.frenado, color = {220, 80, 80}},
        {name = "Aceleracion", value = smoothStats.aceleracion, color = {220, 180, 60}},
        {name = "Potencia", value = smoothStats.potencia, color = {180, 100, 220}}
    }
    local statsStartY = panelDerY + sy * 70
    local barH = sy * 8
    local statSpacing = sy * 38
    for i, stat in ipairs(statsData) do
        local statY = statsStartY + (i - 1) * statSpacing
        dxDrawText(stat.name, derContentX, statY, derContentX + derContentW * 0.5, statY + sy * 18, tocolor(200, 200, 200, 255), 1, fontMedium, "left", "center", true, false, false, false, false)
        dxDrawText(math.floor(stat.value) .. "%", derContentX + derContentW * 0.5, statY, derContentX + derContentW, statY + sy * 18, tocolor(255, 255, 255, 255), 1, fontMedium, "right", "center", true, false, false, false, false)
        local barY = statY + sy * 20
        local barRadius = barH / 2
        dxDrawRoundedRect(derContentX, barY, derContentW, barH, tocolor(40, 40, 40, 200), barRadius)
        local fillW = (stat.value / 100) * derContentW
        if fillW > barH then
            dxDrawRoundedRect(derContentX, barY, fillW, barH, tocolor(stat.color[1], stat.color[2], stat.color[3], 220), barRadius)
        elseif fillW > 0 then
            dxDrawRoundedRect(derContentX, barY, barH, barH, tocolor(stat.color[1], stat.color[2], stat.color[3], 220), barRadius)
        end
    end
    local priceY = statsStartY + #statsData * statSpacing + sy * 10
    dxDrawText("$" .. precioVeh, derContentX, priceY, derContentX + derContentW, priceY + sy * 35, tocolor(80, 200, 80, 255), 1, fontPrice, "center", "center", true, false, false, false, false)
    drawColorPicker()
    local btnScale = 1.25
    local btnDrawW = btn67W * btnScale
    local btnDrawH = btn67H * btnScale
    local btnY = panelDerY + panelDerH - btnDrawH - sy * 15
    local btnComprarX = panelDerX + sx * 20
    local btnTestX = panelDerX + panelDerW - btnDrawW - sx * 20
    local texBtn67Path = texBtn67 or "assets/TotoInterface/button67.png"
    dxDrawImage(btnComprarX, btnY, btnDrawW, btnDrawH, texBtn67Path, 0, 0, 0, tocolor(255, 255, 255, 255))
    dxDrawImage(btnTestX, btnY, btnDrawW, btnDrawH, texBtn67Path, 0, 0, 0, tocolor(255, 255, 255, 255))
    dxDrawText("Comprar", btnComprarX, btnY, btnComprarX + btnDrawW, btnY + btnDrawH, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", true, false, false, false, false)
    dxDrawText("Test Drive", btnTestX, btnY, btnTestX + btnDrawW, btnY + btnDrawH, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", true, false, false, false, false)
    if isElement(vehTest) then
        local rx, ry, rz = getElementRotation(vehTest)
        if getKeyState("arrow_l") then
            setElementRotation(vehTest, rx, ry, rz - 2)
        elseif getKeyState("arrow_r") then
            setElementRotation(vehTest, rx, ry, rz + 2)
        else
            setElementRotation(vehTest, rx, ry, rz + 0.4)
        end
    end
    local iconPad = sx * 18
    local iconDrawX = leaveX + iconPad
    local iconDrawY = leaveY + (leaveH - leaveIconH) / 2
    local textLeft = iconDrawX + leaveIconW + sx * 8
    dxDrawImage(leaveX, leaveY, leaveW, leaveH, texLeaveBtn or "assets/TotoInterface/button_leave.png", 0, 0, 0, tocolor(255, 255, 255, 255))
    dxDrawImage(iconDrawX, iconDrawY, leaveIconW, leaveIconH, texLeaveIcon or "assets/TotoInterface/leave_icon.png", 0, 0, 0, tocolor(255, 255, 255, 255))
    dxDrawText("Salir", textLeft, leaveY, leaveX + leaveW - sx * 12, leaveY + leaveH, tocolor(255, 255, 255, 255), 1, fontLeave, "left", "center", true, false, false, false, false)
    if buyPanelOpen then
        drawBuyPanel()
    end
end

function closePanelConce()
    if isElement(vehTest) then
        destroyElement(vehTest)
    end
    vehTest = nil
    scrollDragging = false
    hsvPickerDragging = false
    hsvHueBarDragging = false
    buyPanelOpen = false
    cuponInput = ""
    cuponDescuento = 0
    cuponInputActive = false
    cuponMsgInvalido = false
    guiSetInputMode("allow_binds")
    setCameraTarget(getLocalPlayer())
    removeEventHandler("onClientRender", root, panelConce)
    removeEventHandler("onClientClick", root, conceClickHandler)
    removeEventHandler("onClientKey", root, conceEscapeHandler)
    unbindKey("mouse_wheel_up", "down", conceScrollUp)
    unbindKey("mouse_wheel_down", "down", conceScrollDown)
    showCursor(false)
    showChat(true)
    setElementFrozen(getLocalPlayer(), false)
    panelOpen = false
    if getResourceFromName("crp_hud_pro") and getResourceState(getResourceFromName("crp_hud_pro")) == "running" then
        exports.crp_hud_pro:setHudProVisible(true)
    end
end

function openPanelConce()
    if panelOpen then return end
    tabVeh = vehiclesTable or {}
    if #tabVeh == 0 then return end
    if not texLeaveBtn then
        initConceLayout()
    end
    indexV = 1
    scrollOffset = 0
    scrollDragging = false
    hsvPickerDragging = false
    hsvHueBarDragging = false
    selectedColor = {255, 255, 255}
    hsvHue = 0
    hsvSat = 0
    hsvVal = 1
    panelOpen = true
    smoothStats = {velocidad = 0, manejo = 0, frenado = 0, aceleracion = 0, potencia = 0}
    applyPreviewModel()
    setCameraMatrix(xC, yC, zC, rX, rY, rZ)
    updateStats()
    addEventHandler("onClientRender", root, panelConce)
    addEventHandler("onClientClick", root, conceClickHandler)
    addEventHandler("onClientKey", root, conceEscapeHandler)
    bindKey("mouse_wheel_up", "down", conceScrollUp)
    bindKey("mouse_wheel_down", "down", conceScrollDown)
    showCursor(true)
    showChat(false)
    setElementFrozen(getLocalPlayer(), true)
    if getResourceFromName("crp_hud_pro") and getResourceState(getResourceFromName("crp_hud_pro")) == "running" then
        exports.crp_hud_pro:setHudProVisible(false)
    end
end

function drawBuyPanel()
    dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, 150))
    local cpW = sx * 380
    local cpH = sy * 420
    local cpX = (sw - cpW) / 2
    local cpY = (sh - cpH) / 2
    dxDrawImage(cpX, cpY, cpW, cpH, texBgCenter or "assets/TotoInterface/bg_center.png", 0, 0, 0, tocolor(255, 255, 255, 250))
    local pad = sx * 22
    local cX = cpX + pad
    local cW = cpW - pad * 2
    local tY = cpY + sy * 25
    dxDrawText("Comprar Vehiculo", cX, tY, cX + cW, tY + sy * 35, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center", true, false, false, false, false)
    local nombreVeh = tabVeh[indexV].name
    local precioBase = tabVeh[indexV].cost
    local precioFinal = math.floor(precioBase * (1 - cuponDescuento / 100))
    dxDrawText(nombreVeh, cX, tY + sy * 40, cX + cW, tY + sy * 65, tocolor(180, 180, 180, 255), 1, fontSemiBold, "center", "center", true, false, false, false, false)
    dxDrawRectangle(cX, tY + sy * 72, cW, 1, tocolor(255, 255, 255, 25))
    local metY = tY + sy * 82
    dxDrawText("Metodo de pago:", cX, metY, cX + cW, metY + sy * 24, tocolor(200, 200, 200, 255), 1, fontMedium, "left", "center", true, false, false, false, false)
    local optY = metY + sy * 30
    local optW = cW / 3
    local metodos = {"efectivo", "banco", "prestamo"}
    local metLabels = {"Efectivo", "Banco", "Prestamo"}
    local puntoSize = sy * 22
    for i, met in ipairs(metodos) do
        local ox = cX + (i - 1) * optW
        local selected = (metodoPagoSel == met)
        local puntoY = optY + (sy * 22 - puntoSize) / 2
        if selected then
            dxDrawImage(ox, puntoY, puntoSize, puntoSize, texPunto or "assets/TotoInterface/punto.png", 0, 0, 0, tocolor(80, 200, 120, 255))
        else
            dxDrawImage(ox, puntoY, puntoSize, puntoSize, texPunto or "assets/TotoInterface/punto.png", 0, 0, 0, tocolor(80, 80, 80, 200))
        end
        dxDrawText(metLabels[i], ox + puntoSize + sx * 5, optY, ox + optW, optY + sy * 22, tocolor(255, 255, 255, 255), 1, fontMedium, "left", "center", true, false, false, false, false)
    end
    if metodoPagoSel == "prestamo" then
        local prestY = optY + sy * 30
        local entrada = math.floor(precioFinal * 0.30)
        local cuota = math.floor(precioFinal / 96)
        if cuota < 100 then cuota = 100 end
        dxDrawText("Entrada (30%): $" .. formatNumber(entrada), cX, prestY, cX + cW, prestY + sy * 18, tocolor(220, 180, 60, 255), 1, fontSmall, "left", "center", true, false, false, false, false)
        dxDrawText("Cuota por payday: $" .. formatNumber(cuota), cX, prestY + sy * 20, cX + cW, prestY + sy * 38, tocolor(220, 180, 60, 255), 1, fontSmall, "left", "center", true, false, false, false, false)
    end
    local cupY = optY + sy * 72
    dxDrawText("Cupon de descuento (opcional):", cX, cupY, cX + cW, cupY + sy * 24, tocolor(200, 200, 200, 255), 1, fontMedium, "left", "center", true, false, false, false, false)
    local inputY = cupY + sy * 30
    local inputW = cW * 0.68
    local inputH = sy * 32
    local inputBorder = cuponInputActive and tocolor(80, 200, 120, 200) or tocolor(80, 80, 80, 200)
    dxDrawRectangle(cX, inputY, inputW, inputH, tocolor(15, 15, 15, 220))
    dxDrawRectangle(cX, inputY, inputW, 1, inputBorder)
    dxDrawRectangle(cX, inputY + inputH - 1, inputW, 1, inputBorder)
    dxDrawRectangle(cX, inputY, 1, inputH, inputBorder)
    dxDrawRectangle(cX + inputW - 1, inputY, 1, inputH, inputBorder)
    if cuponInput == "" and not cuponInputActive then
        dxDrawText("Ingresa codigo...", cX + sx * 8, inputY, cX + inputW - sx * 6, inputY + inputH, tocolor(100, 100, 100, 180), 1, fontMedium, "left", "center", true, false, false, false, false)
    else
        dxDrawText(cuponInput, cX + sx * 8, inputY, cX + inputW - sx * 6, inputY + inputH, tocolor(255, 255, 255, 255), 1, fontMedium, "left", "center", true, false, false, false, false)
    end
    if cuponDescuento > 0 then
        local checkSize = sy * 10
        local checkX = cX + inputW - checkSize - sx * 6
        local checkY = inputY + (inputH - checkSize) / 2
        dxDrawImage(checkX, checkY, checkSize, checkSize, texCheck or "assets/TotoInterface/check.png", 0, 0, 0, tocolor(255, 255, 255, 255))
    end
    local applyBtnX = cX + inputW + sx * 30
    local applyBtnW = cW - inputW - sx * 30
    local applyBtnH = inputH
    dxDrawImage(applyBtnX, inputY, applyBtnW, applyBtnH, texBtn69 or "assets/TotoInterface/button69.png", 0, 0, 0, tocolor(220, 180, 60, 255))
    dxDrawText("Aplicar", applyBtnX, inputY, applyBtnX + applyBtnW, inputY + applyBtnH, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", true, false, false, false, false)
    local feedbackY = inputY + inputH + sy * 5
    if cuponMsgInvalido then
        dxDrawText("Este Cupon No Es Valido", cX, feedbackY, cX + cW, feedbackY + sy * 18, tocolor(220, 60, 60, 255), 1, fontSmall, "left", "center", true, false, false, false, false)
    elseif cuponDescuento > 0 then
        dxDrawText("Descuento aplicado: " .. cuponDescuento .. "%", cX, feedbackY, cX + cW, feedbackY + sy * 18, tocolor(80, 200, 120, 255), 1, fontSmall, "left", "center", true, false, false, false, false)
    end
    local precioSecY = feedbackY + sy * 24
    dxDrawRectangle(cX, precioSecY, cW, 1, tocolor(255, 255, 255, 25))
    local prY = precioSecY + sy * 10
    if cuponDescuento > 0 then
        dxDrawText("Precio original: $" .. formatNumber(precioBase), cX, prY, cX + cW * 0.5, prY + sy * 24, tocolor(150, 150, 150, 180), 1, fontMedium, "left", "center", true, false, false, false, false)
        dxDrawText("$" .. formatNumber(precioFinal), cX + cW * 0.5, prY, cX + cW, prY + sy * 24, tocolor(80, 200, 80, 255), 1, fontBold, "right", "center", true, false, false, false, false)
    else
        dxDrawText("Precio:", cX, prY, cX + cW * 0.5, prY + sy * 24, tocolor(200, 200, 200, 255), 1, fontMedium, "left", "center", true, false, false, false, false)
        dxDrawText("$" .. formatNumber(precioBase), cX + cW * 0.5, prY, cX + cW, prY + sy * 24, tocolor(80, 200, 80, 255), 1, fontBold, "right", "center", true, false, false, false, false)
    end
    local actionY = prY + sy * 38
    local halfW = (cW - sx * 12) / 2
    local confirmX = cX
    local cancelX = cX + halfW + sx * 12
    local actionH = sy * 38
    dxDrawImage(confirmX, actionY, halfW, actionH, texBtn69 or "assets/TotoInterface/button69.png", 0, 0, 0, tocolor(80, 200, 120, 255))
    dxDrawText("Confirmar", confirmX, actionY, confirmX + halfW, actionY + actionH, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", true, false, false, false, false)
    dxDrawImage(cancelX, actionY, halfW, actionH, texBtn69 or "assets/TotoInterface/button69.png", 0, 0, 0, tocolor(200, 80, 80, 255))
    dxDrawText("Cancelar", cancelX, actionY, cancelX + halfW, actionY + actionH, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", true, false, false, false, false)
end

function handleBuyPanelClick(absX, absY)
    local cpW = sx * 380
    local cpH = sy * 420
    local cpX = (sw - cpW) / 2
    local cpY = (sh - cpH) / 2
    local pad = sx * 22
    local cX = cpX + pad
    local cW = cpW - pad * 2
    local tY = cpY + sy * 25
    local metY = tY + sy * 82
    local optY = metY + sy * 30
    local optW = cW / 3
    local metodos = {"efectivo", "banco", "prestamo"}
    for i, met in ipairs(metodos) do
        local ox = cX + (i - 1) * optW
        if isPointInRect(absX, absY, ox, optY, optW, sy * 22) then
            metodoPagoSel = met
            return
        end
    end
    local cupY = optY + sy * 72
    local inputY = cupY + sy * 30
    local inputW = cW * 0.68
    local inputH = sy * 32
    if isPointInRect(absX, absY, cX, inputY, inputW, inputH) then
        cuponInputActive = true
        guiSetInputMode("no_binds")
        return
    else
        cuponInputActive = false
        guiSetInputMode("allow_binds")
    end
    local applyBtnX = cX + inputW + sx * 30
    local applyBtnW = cW - inputW - sx * 30
    if isPointInRect(absX, absY, applyBtnX, inputY, applyBtnW, inputH) then
        if cuponInput ~= "" then
            cuponMsgInvalido = false
            triggerServerEvent("conceTrue:validarCupon", getLocalPlayer(), cuponInput)
        end
        return
    end
    local precioBase = tabVeh[indexV].cost
    local feedbackY = inputY + inputH + sy * 5
    local precioSecY = feedbackY + sy * 24
    local prY = precioSecY + sy * 10
    local actionY = prY + sy * 38
    local halfW = (cW - sx * 12) / 2
    local confirmX = cX
    local cancelX = cX + halfW + sx * 12
    local actionH = sy * 38
    if isPointInRect(absX, absY, confirmX, actionY, halfW, actionH) then
        local modelID = tabVeh[indexV].model
        triggerServerEvent("conceTrue:buyVehicle", resourceRoot, modelID, metodoPagoSel, cuponInput, selectedColor[1], selectedColor[2], selectedColor[3])
        buyPanelOpen = false
        cuponInputActive = false
        cuponMsgInvalido = false
        guiSetInputMode("allow_binds")
        closePanelConce()
        return
    end
    if isPointInRect(absX, absY, cancelX, actionY, halfW, actionH) then
        buyPanelOpen = false
        cuponInputActive = false
        cuponMsgInvalido = false
        guiSetInputMode("allow_binds")
        return
    end
end

addEvent("conceTrue:cuponResultado", true)
addEventHandler("conceTrue:cuponResultado", root, function(descuento)
    if descuento > 0 then
        cuponDescuento = descuento
        cuponMsgInvalido = false
    else
        cuponDescuento = 0
        cuponInput = ""
        cuponMsgInvalido = true
    end
end)

function initMarker()
    if Config.Marker then
        local m = createMarker(Config.Marker.x, Config.Marker.y, Config.Marker.z, Config.Marker.type, Config.Marker.size, unpack(Config.Marker.color))
        addEventHandler("onClientMarkerHit", m, function(hitPlayer)
            if hitPlayer == localPlayer and not isPedInVehicle(localPlayer) then
                openPanelConce()
                triggerServerEvent("requestDealerStock", localPlayer)
            end
        end)
    end
end
addEventHandler("onClientResourceStart", resourceRoot, initMarker)

addEvent("dealer:receiveStock", true)
addEventHandler("dealer:receiveStock", root, function(stockTable)
    for _, row in ipairs(stockTable) do
        for _, veh in ipairs(tabVeh) do
            if veh.model == row.model then
                veh.stock = tonumber(row.stock)
                break
            end
        end
    end
end)

addEvent("dealer:updateStock", true)
addEventHandler("dealer:updateStock", root, function(model, newStock)
    for _, v in ipairs(tabVeh) do
        if v.model == model then
            v.stock = newStock
            break
        end
    end
end)

addEvent("abrirPanelVehiculos", true)
addEventHandler("abrirPanelVehiculos", root, function()
    openPanelConce()
    triggerServerEvent("requestDealerStock", localPlayer)
end)

addEvent("compraExitosaCliente", true)
addEventHandler("compraExitosaCliente", root, function()
    closePanelConce()
end)

addEvent("compraFallidaCliente", true)
addEventHandler("compraFallidaCliente", root, function()
    buyPanelOpen = false
end)

addEvent("startTestDriveTimer", true)
addEventHandler("startTestDriveTimer", root, function(durationSeconds)
    isInTestDrive = true
    testDriveEndTime = getTickCount() + (durationSeconds * 1000)
    addEventHandler("onClientRender", root, drawTestDriveHUD)
    if getResourceFromName("crp_hud_pro") and getResourceState(getResourceFromName("crp_hud_pro")) == "running" then
        exports.crp_hud_pro:setHudProVisible(true)
    end
end)