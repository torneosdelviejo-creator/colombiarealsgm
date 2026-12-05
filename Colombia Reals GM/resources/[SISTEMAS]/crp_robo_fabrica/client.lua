addEvent("crp_robo_fabrica:zone", true)
addEvent("crp_robo_fabrica:unloadZone", true)
addEvent("crp_robo_fabrica:edit", true)

local C = RoboFabricaConfig
local floorTex = nil
local fontBody = nil
local fontTitle = nil
local editing = false
local edit = nil
local parkReadySent = false
local parkStreak = 0
local parkUi = nil
local renderOn = false

local fillColor = tocolor(220, 40, 40, 110)
local borderColor = tocolor(255, 80, 80, 220)
local textWhite = tocolor(255, 255, 255, 230)
local textOk = tocolor(160, 220, 150, 240)
local textNeed = tocolor(255, 214, 140, 240)

local screenW, screenH = guiGetScreenSize()
local cached = nil
local cachedUnload = nil
local unloadFill = tocolor(40, 110, 220, 110)
local unloadBorder = tocolor(80, 170, 255, 220)

local FONT_BODY = ":crp_hud_pro/assets/velocimetro/fonts/medium.ttf"
local FONT_TITLE = ":crp_hud_pro/assets/velocimetro/fonts/black.ttf"

local function ensureFonts()
    if not isElement(fontBody) then
        fontBody = dxCreateFont(FONT_BODY, 15, false, "cleartype") or "default"
    end
    if not isElement(fontTitle) then
        fontTitle = dxCreateFont(FONT_TITLE, 18, false, "cleartype") or fontBody
    end
end

local function ensureFloorTex()
    if isElement(floorTex) then
        return true
    end
    floorTex = dxCreateRenderTarget(1, 1, true)
    if not floorTex then
        return false
    end
    dxSetRenderTarget(floorTex, true)
    dxDrawRectangle(0, 0, 1, 1, tocolor(255, 255, 255, 255))
    dxSetRenderTarget()
    return true
end

local function refreshColors()
    local col = C.color or { 220, 40, 40, 110 }
    local b = C.border or { 255, 80, 80, 220 }
    fillColor = tocolor(col[1] or 220, col[2] or 40, col[3] or 40, col[4] or 110)
    borderColor = tocolor(b[1] or 255, b[2] or 80, b[3] or 80, b[4] or 220)
    local U = C.unload or {}
    local uc = U.color or { 40, 110, 220, 110 }
    local ub = U.border or { 80, 170, 255, 220 }
    unloadFill = tocolor(uc[1] or 40, uc[2] or 110, uc[3] or 220, uc[4] or 110)
    unloadBorder = tocolor(ub[1] or 80, ub[2] or 170, ub[3] or 255, ub[4] or 220)
end

local function corner(cx, cy, lx, ly, rot)
    local rad = math.rad(rot or 0)
    local c, s = math.cos(rad), math.sin(rad)
    return cx + lx * c - ly * s, cy + lx * s + ly * c
end

local function buildRect(zx, zy, zz, rot, width, depth)
    local hw = (tonumber(width) or 6) * 0.5
    local hd = (tonumber(depth) or 4) * 0.5
    local z = zz + 0.04
    local x1, y1 = corner(zx, zy, -hw, 0, rot)
    local x2, y2 = corner(zx, zy, hw, 0, rot)
    local c1x, c1y = corner(zx, zy, -hw, -hd, rot)
    local c2x, c2y = corner(zx, zy, hw, -hd, rot)
    local c3x, c3y = corner(zx, zy, hw, hd, rot)
    local c4x, c4y = corner(zx, zy, -hw, hd, rot)
    return {
        x1 = x1, y1 = y1, x2 = x2, y2 = y2, z = z,
        lookZ = z + 1, zx = zx, zy = zy,
        width = hd * 2,
        c1x = c1x, c1y = c1y,
        c2x = c2x, c2y = c2y,
        c3x = c3x, c3y = c3y,
        c4x = c4x, c4y = c4y,
    }
end

local function rebuildCache()
    local U = C.unload or {}
    if editing and edit and edit.mode == "unload" then
        cachedUnload = buildRect(edit.x, edit.y, edit.z, edit.rot, U.width or C.width, U.depth or C.depth)
        cached = buildRect(C.x, C.y, C.z, tonumber(C.rot) or 0, C.width, C.depth)
        return
    end
    if editing and edit then
        cached = buildRect(edit.x, edit.y, edit.z, edit.rot, C.width, C.depth)
    else
        cached = buildRect(C.x, C.y, C.z, tonumber(C.rot) or 0, C.width, C.depth)
    end
    if U.x and U.y and U.z then
        cachedUnload = buildRect(U.x, U.y, U.z, tonumber(U.rot) or 0, U.width or C.width, U.depth or C.depth)
    end
end

local function vehicleSpeed(vehicle)
    local vx, vy, vz = getElementVelocity(vehicle)
    return math.sqrt(vx * vx + vy * vy + vz * vz) * 180
end

local function drawParkPrompt()
    if not parkUi then
        return
    end
    local font = fontBody
    if parkUi == "ready" or parkUi == "ready-unload" then
        dxDrawText(
            parkUi == "ready-unload" and "Vehículo listo. Aquí puedes bajar las cajas." or "Vehículo listo. Aquí puedes cargar las cajas.",
            0, screenH * 0.78, screenW, screenH * 0.84,
            textOk, 1, font, "center", "center"
        )
        return
    end
    dxDrawText(parkUi.title or "Detén el Huntley en la zona", 0, screenH * 0.72, screenW, screenH * 0.76, textWhite, 1, fontTitle or font, "center", "center")
    dxDrawText(parkUi.motor, 0, screenH * 0.76, screenW, screenH * 0.80, parkUi.motorColor, 1, font, "center", "center")
    dxDrawText(parkUi.freno, 0, screenH * 0.80, screenW, screenH * 0.84, parkUi.frenoColor, 1, font, "center", "center")
end

local function drawRect(g, fill, border)
    if not g or not floorTex then
        return
    end
    dxDrawMaterialLine3D(g.x1, g.y1, g.z, g.x2, g.y2, g.z, floorTex, g.width, fill, g.zx, g.zy, g.lookZ)
    dxDrawLine3D(g.c1x, g.c1y, g.z, g.c2x, g.c2y, g.z, border, 2)
    dxDrawLine3D(g.c2x, g.c2y, g.z, g.c3x, g.c3y, g.z, border, 2)
    dxDrawLine3D(g.c3x, g.c3y, g.z, g.c4x, g.c4y, g.z, border, 2)
    dxDrawLine3D(g.c4x, g.c4y, g.z, g.c1x, g.c1y, g.z, border, 2)
end

local function onRender()
    if editing then
        rebuildCache()
    end
    if not floorTex then
        return
    end
    drawRect(cached, fillColor, borderColor)
    drawRect(cachedUnload, unloadFill, unloadBorder)

    if editing and edit then
        dxDrawText(
            (edit.mode == "unload" and "Descarga  " or "Carga  ") .. string.format("X %.2f   Y %.2f   Z %.2f   Rot %.0f", edit.x, edit.y, edit.z, edit.rot),
            0, screenH - 92, screenW, screenH - 68,
            textWhite, 1, fontTitle or fontBody, "center", "center"
        )
        dxDrawText(
            "Flechas mueven   Q/E giran   RePág/AvPág altura   Shift rápido\nEnter guarda   Retroceso cancela",
            0, screenH - 68, screenW, screenH - 18,
            textNeed, 1, fontBody, "center", "top"
        )
        return
    end

    drawParkPrompt()
end

local function setRender(on)
    if on and not renderOn then
        ensureFonts()
        ensureFloorTex()
        if not cached then
            rebuildCache()
        end
        addEventHandler("onClientRender", root, onRender, false, "low-5")
        renderOn = true
    elseif not on and renderOn then
        removeEventHandler("onClientRender", root, onRender)
        renderOn = false
    end
end

local function nearPoint(x, y, z)
    local px, py, pz = getElementPosition(localPlayer)
    local dx, dy, dz = px - x, py - y, pz - z
    local maxDist = (tonumber(C.drawDistance) or 80) + 8
    return (dx * dx + dy * dy + dz * dz) <= (maxDist * maxDist)
end

local function playerNearZone()
    if nearPoint(C.x, C.y, C.z) then
        return true
    end
    local U = C.unload
    return U and U.x and nearPoint(U.x, U.y, U.z)
end

local function windowActive()
    if type(isMTAWindowFocused) == "function" and not isMTAWindowFocused() then
        return false
    end
    return true
end

local function clearParkUi()
    parkUi = nil
    parkStreak = 0
    parkReadySent = false
end

local function tickPark()
    if not windowActive() then
        return
    end
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle or getPedOccupiedVehicleSeat(localPlayer) ~= 0 or not RoboFabrica_isHuntley(vehicle) then
        clearParkUi()
        return
    end
    local x, y, z = getElementPosition(vehicle)
    local inLoad = RoboFabrica_isInside(x, y, z)
    local inUnload = RoboFabrica_isInsideUnload(x, y, z)
    if (not inLoad and not inUnload) or vehicleSpeed(vehicle) > (tonumber(C.stopSpeed) or 3) then
        clearParkUi()
        return
    end

    local engineOff = getVehicleEngineState(vehicle) ~= true
    local brakeOn = isElementFrozen(vehicle) == true
    local title = inUnload and "Zona de descarga" or "Detén el Huntley en la zona"
    if engineOff and brakeOn then
        parkUi = inUnload and "ready-unload" or "ready"
        parkStreak = parkStreak + 1
        if inLoad and parkStreak >= 2 and not parkReadySent then
            parkReadySent = true
            triggerServerEvent("crp_robo_fabrica:parked", resourceRoot)
        end
        return
    end

    parkStreak = 0
    parkReadySent = false
    parkUi = {
        title = title,
        motor = engineOff and "Motor apagado" or "Apaga el motor (J)",
        freno = brakeOn and "Freno de mano puesto" or "Pon el freno de mano (N)",
        motorColor = engineOff and textOk or textNeed,
        frenoColor = brakeOn and textOk or textNeed,
    }
end

local function syncRender()
    if not windowActive() then
        setRender(false)
        return
    end
    setRender(editing or playerNearZone())
end

local function onEditKey(key, press)
    if not editing or not edit or not press then
        return
    end

    if key == "enter" or key == "num_enter" then
        if edit.mode == "unload" then
            triggerServerEvent("crp_robo_fabrica:saveUnload", resourceRoot, edit.x, edit.y, edit.z, edit.rot)
        else
            triggerServerEvent("crp_robo_fabrica:saveZone", resourceRoot, edit.x, edit.y, edit.z, edit.rot)
        end
        editing = false
        edit = nil
        rebuildCache()
        syncRender()
        cancelEvent()
        return
    end
    if key == "backspace" then
        editing = false
        edit = nil
        rebuildCache()
        syncRender()
        outputChatBox("Edición cancelada.", 255, 180, 80)
        cancelEvent()
        return
    end

    local fast = getKeyState("lshift") or getKeyState("rshift")
    local step = fast and 0.5 or 0.1
    local rotStep = fast and 15 or 5
    local moved = false

    if key == "q" then
        edit.rot = (edit.rot - rotStep) % 360
        moved = true
    elseif key == "e" then
        edit.rot = (edit.rot + rotStep) % 360
        moved = true
    elseif key == "pgup" then
        edit.z = edit.z + step
        moved = true
    elseif key == "pgdn" then
        edit.z = edit.z - step
        moved = true
    elseif key == "arrow_u" or key == "arrow_d" or key == "arrow_l" or key == "arrow_r" then
        local rz = math.rad(getPedRotation(localPlayer))
        local fx, fy = -math.sin(rz), math.cos(rz)
        local rx, ry = fy, -fx
        local sx, sy = 0, 0
        if key == "arrow_u" then
            sx, sy = fx, fy
        elseif key == "arrow_d" then
            sx, sy = -fx, -fy
        elseif key == "arrow_l" then
            sx, sy = -rx, -ry
        else
            sx, sy = rx, ry
        end
        edit.x = edit.x + sx * step
        edit.y = edit.y + sy * step
        moved = true
    end

    if moved then
        cancelEvent()
    end
end

addEventHandler("crp_robo_fabrica:zone", resourceRoot, function(data)
    if type(data) ~= "table" then
        return
    end
    C.x = tonumber(data.x) or C.x
    C.y = tonumber(data.y) or C.y
    C.z = tonumber(data.z) or C.z
    C.rot = tonumber(data.rot) or C.rot
    if tonumber(data.width) then
        C.width = tonumber(data.width)
    end
    if tonumber(data.depth) then
        C.depth = tonumber(data.depth)
    end
    refreshColors()
    if editing and edit and edit.mode ~= "unload" then
        editing = false
        edit = nil
    end
    rebuildCache()
    syncRender()
end)

addEventHandler("crp_robo_fabrica:edit", resourceRoot, function(x, y, z, rot, mode)
    editing = true
    edit = {
        mode = mode == "unload" and "unload" or "load",
        x = tonumber(x) or C.x,
        y = tonumber(y) or C.y,
        z = tonumber(z) or C.z,
        rot = tonumber(rot) or 0,
    }
    ensureFonts()
    rebuildCache()
    setRender(true)
end)

addEventHandler("crp_robo_fabrica:unloadZone", resourceRoot, function(data)
    if type(data) ~= "table" then
        return
    end
    C.unload = C.unload or {}
    C.unload.x = tonumber(data.x) or C.unload.x
    C.unload.y = tonumber(data.y) or C.unload.y
    C.unload.z = tonumber(data.z) or C.unload.z
    C.unload.rot = tonumber(data.rot) or C.unload.rot
    if tonumber(data.width) then
        C.unload.width = tonumber(data.width)
    end
    if tonumber(data.depth) then
        C.unload.depth = tonumber(data.depth)
    end
    refreshColors()
    if editing and edit and edit.mode == "unload" then
        editing = false
        edit = nil
    end
    rebuildCache()
    syncRender()
end)

addEventHandler("onClientRestore", root, function()
    screenW, screenH = guiGetScreenSize()
    if isElement(floorTex) then
        destroyElement(floorTex)
        floorTex = nil
    end
    if renderOn then
        ensureFloorTex()
    end
end)

addEventHandler("onClientKey", root, onEditKey)

addEventHandler("onClientResourceStart", resourceRoot, function()
    screenW, screenH = guiGetScreenSize()
    refreshColors()
    rebuildCache()
    syncRender()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    setRender(false)
    if isElement(floorTex) then
        destroyElement(floorTex)
    end
    if isElement(fontBody) then
        destroyElement(fontBody)
    end
    if isElement(fontTitle) and fontTitle ~= fontBody then
        destroyElement(fontTitle)
    end
    floorTex = nil
    fontBody = nil
    fontTitle = nil
end)

setTimer(function()
    syncRender()
    if renderOn or playerNearZone() then
        tickPark()
    else
        clearParkUi()
    end
end, 500, 0)
