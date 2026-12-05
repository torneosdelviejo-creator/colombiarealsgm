local CFG = NARCO
local sw, sh = guiGetScreenSize()
local scale = math.min(sw / 1920, sh / 1080)

local fontTitle = dxCreateFont("fonts/Roboto-Bold.ttf", math.max(14, math.floor(22 * scale))) or "default-bold"
local fontBody = dxCreateFont("fonts/Roboto-Regular.ttf", math.max(11, math.floor(14 * scale))) or "default"
local fontSmall = dxCreateFont("fonts/Roboto-Medium.ttf", math.max(10, math.floor(12 * scale))) or "default-bold"
local fontHud = dxCreateFont("fonts/Roboto-Bold.ttf", math.max(9, math.floor(11 * scale))) or "default-bold"
local fontBtn = dxCreateFont("fonts/Roboto-Bold.ttf", math.max(11, math.floor(13 * scale))) or "default-bold"

local texAceptar = dxCreateTexture("img/aceptar.png")
local texCerrar = dxCreateTexture("img/cerrar.png")
local texAmbient = dxCreateTexture("img/ambient.png")
local circleShader = dxCreateShader("fx/circle.fx")
if circleShader and texAmbient then
    dxSetShaderValue(circleShader, "sTex", texAmbient)
end

local panelOpen = false
local panelData = { nearby = 0, need = 0 }
local state = { phase = "idle" }

local gpsSegs = { x = {}, y = {}, z = {} }
local gpsN = 0
local gpsTimer = nil
local cajaTimer = nil
local btnAceptar, btnCerrar
local renderHooked = false
local clickHooked = false
local keyHooked = false

local function sc(n)
    return n * scale
end

local function col(t, a)
    return tocolor(t[1], t[2], t[3], a or t[4] or 255)
end

local function inSlot(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function drawRoundRect(x, y, w, h, color)
    dxDrawRectangle(x + 8, y, w - 16, h, color)
    dxDrawRectangle(x, y + 8, w, h - 16, color)
    dxDrawRectangle(x + 2, y + 2, w - 4, h - 4, color)
end

local function drawPeopleIcon(x, y, s, color)
    local r = s * 0.16
    dxDrawCircle(x + s * 0.32, y + s * 0.28, r, 0, 360, color)
    dxDrawRectangle(x + s * 0.18, y + s * 0.46, s * 0.28, s * 0.38, color, false)
    dxDrawCircle(x + s * 0.68, y + s * 0.32, r * 0.85, 0, 360, color)
    dxDrawRectangle(x + s * 0.54, y + s * 0.50, s * 0.26, s * 0.32, color, false)
end

local function setCursor(on)
    showCursor(on)
end

local function setRadarGps(x, y, z)
    local res = getResourceFromName("sistema-radarT")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports["sistema-radarT"]:createGPSRoute(localPlayer, x, y, z or 0)
        end)
    end
end

local function clearRadarGps()
    local res = getResourceFromName("sistema-radarT")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports["sistema-radarT"]:clearRadarRoute()
        end)
    end
end

local function gpsActive()
    return state.phase == "hitch" or state.phase == "drive" or state.phase == "carry" or state.phase == "wait"
end

local function rebuildGps()
    gpsN = 0
    local dest = state.dest
    if not dest or not gpsActive() then
        return
    end
    local veh = getPedOccupiedVehicle(localPlayer)
    local px, py, pz
    if veh and state.phase == "drive" then
        px, py, pz = getElementPosition(veh)
    else
        px, py, pz = getElementPosition(localPlayer)
    end
    if state.phase == "hitch" and isElement(state.trailer) then
        dest = { getElementPosition(state.trailer) }
    end
    local dist2 = getDistanceBetweenPoints2D(px, py, dest[1], dest[2])
    local dist3 = getDistanceBetweenPoints3D(px, py, pz, dest[1], dest[2], dest[3])
    if dist3 < 3 then
        return
    end

    local climb = (state.phase == "carry" or state.phase == "wait") and math.abs(dest[3] - pz) > 6
    local n = dist2 < 40 and 6 or (dist2 < 120 and 8 or 10)
    if climb then
        n = math.max(n, 10)
    end
    local probeZ = math.max(pz, dest[3]) + 12
    for i = 1, n do
        local t = i / n
        local x = px + (dest[1] - px) * t
        local y = py + (dest[2] - py) * t
        local z
        if climb then
            z = pz + (dest[3] - pz) * t + 0.35
        else
            local gz = getGroundPosition(x, y, probeZ)
            if type(gz) ~= "number" or gz < -50 then
                gz = pz + (dest[3] - pz) * t
            end
            z = gz + 0.22
        end
        gpsSegs.x[i] = x
        gpsSegs.y[i] = y
        gpsSegs.z[i] = z
    end
    gpsN = n
end

local function syncGpsTimer()
    local need = gpsActive() and state.dest ~= nil
    if need then
        if not isTimer(gpsTimer) then
            rebuildGps()
            gpsTimer = setTimer(rebuildGps, CFG.GPS.rebuild_ms or 420, 0)
        else
            rebuildGps()
        end
        if state.dest then
            setRadarGps(state.dest[1], state.dest[2], state.dest[3])
        end
    else
        if isTimer(gpsTimer) then
            killTimer(gpsTimer)
            gpsTimer = nil
        end
        gpsN = 0
        clearRadarGps()
    end
end

local function drawGpsLine()
    if gpsN < 1 or not gpsActive() then
        return
    end
    local veh = getPedOccupiedVehicle(localPlayer)
    local px, py, pz
    if veh and state.phase == "drive" then
        px, py, pz = getElementPosition(veh)
    else
        px, py, pz = getElementPosition(localPlayer)
    end
    local c = col(CFG.GPS.color)
    local cEnd = col(CFG.GPS.color_fin)
    local thick = CFG.GPS.grosor or 4.4
    dxDrawLine3D(px, py, pz + 0.32, gpsSegs.x[1], gpsSegs.y[1], gpsSegs.z[1], c, thick)
    for i = 1, gpsN - 1 do
        dxDrawLine3D(gpsSegs.x[i], gpsSegs.y[i], gpsSegs.z[i], gpsSegs.x[i + 1], gpsSegs.y[i + 1], gpsSegs.z[i + 1], c, thick)
    end
    local i = gpsN
    local top = gpsSegs.z[i]
    if state.dest then
        top = math.max(top, state.dest[3])
    end
    dxDrawLine3D(gpsSegs.x[i], gpsSegs.y[i], gpsSegs.z[i], gpsSegs.x[i], gpsSegs.y[i], top + 1.6, cEnd, 2.6)
end

local function formatMeters(dist)
    if dist >= 1000 then
        return string.format("%.1f km", dist / 1000)
    end
    return tostring(math.floor(dist + 0.5))
end

local function drawWorldHint(x, y, z, text)
    local sx, sy = getScreenFromWorldPosition(x, y, z, 0.12, false)
    if not sx then
        return
    end
    local size = sc(86)
    local img = circleShader or texAmbient
    if img then
        dxDrawImage(sx - size / 2, sy - size / 2, size, size, img, 0, 0, 0, tocolor(255, 255, 255, 235))
    end
    dxDrawText(text, sx - 120, sy + size / 2 + 4, sx + 120, sy + size / 2 + 24, tocolor(255, 255, 255, 230), 1, fontSmall, "center", "top", false, false, false)
end

local function drawHudMeters()
    if state.phase == "idle" or not state.dest then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    local tx, ty, tz = state.dest[1], state.dest[2], state.dest[3]
    if state.phase == "hitch" and isElement(state.trailer) then
        tx, ty, tz = getElementPosition(state.trailer)
    end
    local dist = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
    local label
    if state.phase == "hitch" then
        label = CFG.HUD.enganchar
    elseif state.phase == "drive" then
        label = CFG.HUD.entregar
    elseif state.phase == "carry" then
        label = CFG.HUD.caja
    else
        label = CFG.HUD.esperar
    end
    local meters = string.format(CFG.HUD.metros, formatMeters(dist))
    dxDrawText(label, 0, sh * 0.78, sw, sh * 0.78, tocolor(255, 255, 255, 220), 1, fontHud, "center", "center")
    dxDrawText(meters, 0, sh * 0.78 + sc(18), sw, sh * 0.78 + sc(18), tocolor(255, 196, 40, 230), 1, fontSmall, "center", "center")
end

local function drawPanel()
    local pw, ph = sc(640), sc(340)
    local px = (sw - pw) / 2
    local py = (sh - ph) / 2

    drawRoundRect(px, py, pw, ph, tocolor(10, 12, 18, 230))
    dxDrawRectangle(px + 1, py + 1, pw - 2, 2, tocolor(60, 150, 255, 220))
    dxDrawRectangle(px + 1, py + ph - 3, pw - 2, 2, tocolor(60, 150, 255, 80))

    local imgS = sc(168)
    local imgX = px + sc(28)
    local imgY = py + (ph - imgS) / 2 - sc(18)
    local img = circleShader or texAmbient
    if img then
        dxDrawImage(imgX, imgY, imgS, imgS, img, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    end

    local tx = imgX + imgS + sc(28)
    local tw = px + pw - tx - sc(28)
    dxDrawText(CFG.PANEL.titulo, tx, py + sc(28), tx + tw, py + sc(58), tocolor(255, 255, 255, 245), 1, fontTitle, "left", "center")
    dxDrawText(CFG.PANEL.texto, tx, py + sc(64), tx + tw, py + sc(170), tocolor(210, 214, 222, 230), 1, fontBody, "left", "top", true, true, true)

    local iconS = sc(22)
    local rowY = py + sc(182)
    drawPeopleIcon(tx, rowY, iconS, tocolor(255, 255, 255, 230))
    local members = (panelData.nearby or 0) .. " / " .. (panelData.need or 0)
    dxDrawText("Miembros al lado   " .. members, tx + iconS + sc(8), rowY, tx + tw, rowY + iconS, tocolor(230, 230, 230, 235), 1, fontSmall, "left", "center")

    local bw, bh = sc(168), sc(46)
    local by = py + ph - bh - sc(24)
    btnAceptar = { x = tx, y = by, w = bw, h = bh }
    btnCerrar = { x = tx + bw + sc(16), y = by, w = bw, h = bh }

    local ha = inSlot(btnAceptar.x, btnAceptar.y, bw, bh) and 255 or 210
    local hc = inSlot(btnCerrar.x, btnCerrar.y, bw, bh) and 255 or 210
    if texAceptar then
        dxDrawImage(btnAceptar.x, btnAceptar.y, bw, bh, texAceptar, 0, 0, 0, tocolor(255, 255, 255, ha), true)
    else
        dxDrawRectangle(btnAceptar.x, btnAceptar.y, bw, bh, tocolor(40, 150, 255, ha), true)
    end
    if texCerrar then
        dxDrawImage(btnCerrar.x, btnCerrar.y, bw, bh, texCerrar, 0, 0, 0, tocolor(255, 255, 255, hc), true)
    else
        dxDrawRectangle(btnCerrar.x, btnCerrar.y, bw, bh, tocolor(30, 30, 30, hc), true)
    end
    dxDrawText(CFG.PANEL.aceptar, btnAceptar.x, btnAceptar.y, btnAceptar.x + bw, btnAceptar.y + bh, tocolor(255, 255, 255, 255), 1, fontBtn, "center", "center", false, false, true)
    dxDrawText(CFG.PANEL.cerrar, btnCerrar.x, btnCerrar.y, btnCerrar.x + bw, btnCerrar.y + bh, tocolor(255, 255, 255, 235), 1, fontBtn, "center", "center", false, false, true)
end

local function onRender()
    if panelOpen then
        drawPanel()
    end
    if state.phase == "idle" then
        return
    end
    if state.phase == "hitch" and isElement(state.trailer) then
        local x, y, z = getElementPosition(state.trailer)
        drawWorldHint(x, y, z + 1.8, CFG.HUD.enganchar)
    elseif state.phase == "drive" and state.dest then
        drawWorldHint(state.dest[1], state.dest[2], state.dest[3] + 1.4, CFG.HUD.entregar)
    elseif (state.phase == "carry" or state.phase == "wait") and state.dest then
        drawWorldHint(state.dest[1], state.dest[2], state.dest[3] + 1.1, CFG.HUD.esperar)
    end
    drawGpsLine()
    drawHudMeters()
end

local function needsDraw()
    return panelOpen or (state.phase and state.phase ~= "idle")
end

local function syncRender()
    local need = needsDraw()
    if need and not renderHooked then
        addEventHandler("onClientRender", root, onRender, false, "low")
        renderHooked = true
    elseif not need and renderHooked then
        removeEventHandler("onClientRender", root, onRender)
        renderHooked = false
    end
end

local function onPanelClick(button, btnState)
    if button ~= "left" or btnState ~= "down" or not panelOpen then
        return
    end
    if btnAceptar and inSlot(btnAceptar.x, btnAceptar.y, btnAceptar.w, btnAceptar.h) then
        triggerServerEvent("narco:aceptar", localPlayer)
        return
    end
    if btnCerrar and inSlot(btnCerrar.x, btnCerrar.y, btnCerrar.w, btnCerrar.h) then
        triggerServerEvent("narco:cerrar", localPlayer)
    end
end

local function onPanelKey(key, down)
    if down and key == "escape" and panelOpen then
        cancelEvent()
        triggerServerEvent("narco:cerrar", localPlayer)
    end
end

local function syncPanelInput()
    if panelOpen then
        if not clickHooked then
            addEventHandler("onClientClick", root, onPanelClick, false)
            clickHooked = true
        end
        if not keyHooked then
            addEventHandler("onClientKey", root, onPanelKey, true)
            keyHooked = true
        end
    else
        if clickHooked then
            removeEventHandler("onClientClick", root, onPanelClick)
            clickHooked = false
        end
        if keyHooked then
            removeEventHandler("onClientKey", root, onPanelKey)
            keyHooked = false
        end
    end
end

local function tickCajaAnim()
    if getElementData(localPlayer, "narco:caja") ~= true then
        return
    end
    if isPedInVehicle(localPlayer) then
        return
    end
    local lib = getPedAnimation(localPlayer)
    if lib ~= CFG.CAJA.anim_lib then
        setPedAnimation(localPlayer, CFG.CAJA.anim_lib, CFG.CAJA.anim, 0, true, false, true, true)
    end
end

local function syncCajaTimer()
    local need = getElementData(localPlayer, "narco:caja") == true
        or state.phase == "carry"
        or state.phase == "wait"
    if need then
        if not isTimer(cajaTimer) then
            cajaTimer = setTimer(tickCajaAnim, 450, 0)
        end
    elseif isTimer(cajaTimer) then
        killTimer(cajaTimer)
        cajaTimer = nil
    end
end

addEvent("narco:panel", true)
addEventHandler("narco:panel", localPlayer, function(open, data)
    panelOpen = open and true or false
    panelData = data or panelData
    setCursor(panelOpen)
    syncPanelInput()
    syncRender()
end)

addEvent("narco:sync", true)
addEventHandler("narco:sync", localPlayer, function(payload)
    state = payload or { phase = "idle" }
    if state.phase == "idle" then
        state.dest = nil
        state.trailer = nil
        clearRadarGps()
    end
    syncGpsTimer()
    syncCajaTimer()
    syncRender()
end)

addEventHandler("onClientVehicleEnter", root, function(player)
    if player == localPlayer then
        syncGpsTimer()
        syncCajaTimer()
    end
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName == "narco:caja" then
        syncCajaTimer()
        syncRender()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    setCursor(false)
    clearRadarGps()
    if renderHooked then
        removeEventHandler("onClientRender", root, onRender)
        renderHooked = false
    end
    if clickHooked then
        removeEventHandler("onClientClick", root, onPanelClick)
        clickHooked = false
    end
    if keyHooked then
        removeEventHandler("onClientKey", root, onPanelKey)
        keyHooked = false
    end
    if isTimer(gpsTimer) then
        killTimer(gpsTimer)
        gpsTimer = nil
    end
    if isTimer(cajaTimer) then
        killTimer(cajaTimer)
        cajaTimer = nil
    end
end)
