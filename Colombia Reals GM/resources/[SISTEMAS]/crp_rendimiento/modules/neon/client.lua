local sx, sy = guiGetScreenSize()

-------------------------------------------------
-- PANEL
-------------------------------------------------
local panel = {
    x = sx / 2 - 160,
    y = sy / 2 - 230,
    w = 320,
    h = 500,
    visible = false
}

local dragging = false
local dragX, dragY = 0, 0
local selectedColor = nil
local selectedZ = 0
local localIsVip = false
local RGB_NEON_ID = 14405

local font = "default-bold"
local fontSmall = "default"
local buttons = {}

local Z_STEP = 0.05
local Z_MIN = -0.45
local Z_MAX = 0.45

-------------------------------------------------
-- COLORES
-------------------------------------------------
local neonColors = {
    { name = "Rojo",     color = tocolor(255, 60, 60),   rgb = {255, 60, 60},   id = 14399 },
    { name = "Azul",     color = tocolor(70, 120, 255),  rgb = {70, 120, 255},  id = 14400 },
    { name = "Verde",    color = tocolor(80, 220, 120),  rgb = {80, 220, 120},  id = 14401 },
    { name = "Amarillo", color = tocolor(255, 210, 60),  rgb = {255, 210, 60},  id = 14402 },
    { name = "Rosado",   color = tocolor(255, 100, 210), rgb = {255, 100, 210}, id = 14403 },
    { name = "Blanco",   color = tocolor(235, 235, 235), rgb = {235, 235, 235}, id = 14404 },
}

local NEON_COLORS = {
    [14399] = {255, 60, 60},
    [14400] = {70, 120, 255},
    [14401] = {80, 220, 120},
    [14402] = {255, 210, 60},
    [14403] = {255, 100, 210},
    [14404] = {235, 235, 235},
}

local neonTexture = nil

-- Cache rendimiento
local GLOW_RANGE = 45
local GLOW_RANGE_SQ = GLOW_RANGE * GLOW_RANGE
local SCAN_MS = 1000
local nearbyNeons = {}
local sizeCache = {}
local panelRenderActive = false
local panelInputActive = false
local neonRenderActive = false
local neonScanTimer = nil
local onPanelClick
local closePanelFromKey
local rgbPalette = {
    r = 255, g = 40, b = 80,
    colorOuter = tocolor(255, 40, 80, 120),
    colorCore = tocolor(255, 40, 80, 235),
    tick = 0,
}
local RGB_TICK_MS = 90

-------------------------------------------------
-- HELPERS UI
-------------------------------------------------
function getCursorScreenPosition()
    if not isCursorShowing() then return nil, nil end
    local cx, cy = getCursorPosition()
    if not cx or not cy then return nil, nil end
    return cx * sx, cy * sy
end

function isMouseInPosition(x, y, w, h)
    local mx, my = getCursorScreenPosition()
    if not mx then return false end
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end

function isMouseInCircle(cx, cy, radius)
    local mx, my = getCursorScreenPosition()
    if not mx then return false end
    local dx, dy = mx - cx, my - cy
    return (dx * dx + dy * dy) <= (radius * radius)
end

local function hsvToRgb(h, s, v)
    local c = v * s
    local x = c * (1 - math.abs((h / 60) % 2 - 1))
    local m = v - c
    local r, g, b = 0, 0, 0
    if h < 60 then
        r, g, b = c, x, 0
    elseif h < 120 then
        r, g, b = x, c, 0
    elseif h < 180 then
        r, g, b = 0, c, x
    elseif h < 240 then
        r, g, b = 0, x, c
    elseif h < 300 then
        r, g, b = x, 0, c
    else
        r, g, b = c, 0, x
    end
    return (r + m) * 255, (g + m) * 255, (b + m) * 255
end

local function tickRgbPalette()
    local now = getTickCount()
    if now - rgbPalette.tick < RGB_TICK_MS then
        return
    end
    rgbPalette.tick = now
    local h = (now / 18) % 360
    local r, g, b = hsvToRgb(h, 1, 1)
    r, g, b = math.floor(r + 0.5), math.floor(g + 0.5), math.floor(b + 0.5)
    rgbPalette.r, rgbPalette.g, rgbPalette.b = r, g, b
    rgbPalette.colorOuter = tocolor(r, g, b, 120)
    rgbPalette.colorCore = tocolor(r, g, b, 235)
end

function dxDrawRoundedRectangle(x, y, w, h, color, radius)
    dxDrawRectangle(x + radius, y, w - radius * 2, h, color)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color)
end

local function drawUIColorCircle(cx, cy, radius, data, hover, selected)
    local r, g, b = data.rgb[1], data.rgb[2], data.rgb[3]
    if hover or selected then
        dxDrawCircle(cx, cy, radius + 6, 0, 360, tocolor(r, g, b, 40), tocolor(r, g, b, 40), 24)
    end
    dxDrawCircle(cx, cy, radius + 2, 0, 360, tocolor(40, 40, 40, 220), tocolor(40, 40, 40, 220), 32)
    dxDrawCircle(cx, cy, radius, 0, 360, data.color, data.color, 32)
end

-------------------------------------------------
-- PANEL
-------------------------------------------------
local function stopPanelRender()
    if panelRenderActive then
        removeEventHandler("onClientRender", root, renderPanel)
        panelRenderActive = false
    end
end

local function stopPanelInput()
    if not panelInputActive then return end
    removeEventHandler("onClientClick", root, onPanelClick)
    unbindKey("escape", "down", closePanelFromKey)
    panelInputActive = false
end

local function startPanelInput()
    if panelInputActive then return end
    addEventHandler("onClientClick", root, onPanelClick)
    bindKey("escape", "down", closePanelFromKey)
    panelInputActive = true
end

local function closePanel()
    panel.visible = false
    dragging = false
    buttons = {}
    showCursor(false)
    toggleControl("fire", true)
    toggleControl("aim_weapon", true)
    stopPanelRender()
    stopPanelInput()
end

function renderPanel()
    if not panel.visible then
        stopPanelRender()
        return
    end

    if dragging then
        local cx, cy = getCursorScreenPosition()
        if cx then
            panel.x = cx - dragX
            panel.y = cy - dragY
        end
    end

    buttons = {}

    dxDrawRoundedRectangle(panel.x - 4, panel.y - 4, panel.w + 8, panel.h + 8, tocolor(0, 0, 0, 90), 18)
    dxDrawRoundedRectangle(panel.x, panel.y, panel.w, panel.h, tocolor(12, 12, 16, 248), 16)
    dxDrawRoundedRectangle(panel.x, panel.y, panel.w, 48, tocolor(22, 22, 28, 255), 16)

    dxDrawText("Neon", panel.x, panel.y, panel.x + panel.w, panel.y + 48, tocolor(255, 255, 255), 1, font, "center", "center")

    local closeCX, closeCY, closeR = panel.x + panel.w - 28, panel.y + 24, 12
    local hoverClose = isMouseInCircle(closeCX, closeCY, closeR + 3)
    dxDrawCircle(closeCX, closeCY, closeR, 0, 360,
        hoverClose and tocolor(220, 50, 50, 230) or tocolor(80, 30, 30, 200),
        hoverClose and tocolor(220, 50, 50, 230) or tocolor(80, 30, 30, 200), 24)
    dxDrawText("×", closeCX - closeR, closeCY - closeR, closeCX + closeR, closeCY + closeR, tocolor(255, 255, 255), 1.1, font, "center", "center")
    buttons.close = { closeCX, closeCY, closeR + 3 }

    dxDrawText("Color", panel.x, panel.y + 52, panel.x + panel.w, panel.y + 72, tocolor(140, 140, 150), 1, fontSmall, "center", "center")

    local cols, circleR, gridTop = 3, 26, panel.y + 85
    local colGap, rowGap = panel.w / cols, 78
    for i, data in ipairs(neonColors) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local cx = panel.x + colGap * col + colGap / 2
        local cy = gridTop + row * rowGap + circleR
        local hover = isMouseInCircle(cx, cy, circleR + 5)
        drawUIColorCircle(cx, cy, circleR, data, hover, selectedColor == data.id)
        dxDrawText(data.name, cx - circleR, cy + circleR + 4, cx + circleR, cy + circleR + 20, tocolor(200, 200, 210), 1, fontSmall, "center", "top")
        buttons[i] = { cx, cy, circleR + 5 }
    end

    local rgbY = panel.y + 248
    local rgbX, rgbW, rgbH = panel.x + 24, panel.w - 48, 34
    local hoverRgb = isMouseInPosition(rgbX, rgbY, rgbW, rgbH)
    local rgbOn = selectedColor == RGB_NEON_ID
    local rgbBg
    if not localIsVip then
        rgbBg = hoverRgb and tocolor(70, 55, 90, 230) or tocolor(42, 34, 52, 220)
    elseif rgbOn then
        rgbBg = tocolor(90, 40, 160, 240)
    else
        rgbBg = hoverRgb and tocolor(80, 50, 140, 240) or tocolor(50, 32, 90, 220)
    end
    dxDrawRoundedRectangle(rgbX, rgbY, rgbW, rgbH, rgbBg, 10)
    local rgbLabel = localIsVip and (rgbOn and "RGB  VIP  ON" or "RGB  VIP") or "RGB  VIP  (bloqueado)"
    dxDrawText(rgbLabel, rgbX, rgbY, rgbX + rgbW, rgbY + rgbH, tocolor(255, 255, 255), 1, font, "center", "center")
    buttons.rgb = { rgbX, rgbY, rgbW, rgbH }

    -- Altura
    local heightY = panel.y + 292
    dxDrawText("Altura  (" .. string.format("%.2f", selectedZ) .. ")", panel.x, heightY, panel.x + panel.w, heightY + 20, tocolor(180, 180, 190), 1, fontSmall, "center", "center")

    local btnW, btnH = 90, 30
    local downX = panel.x + 30
    local upX = panel.x + panel.w - 30 - btnW
    local btnY = heightY + 28
    local hoverDown = isMouseInPosition(downX, btnY, btnW, btnH)
    local hoverUp = isMouseInPosition(upX, btnY, btnW, btnH)

    dxDrawRoundedRectangle(downX, btnY, btnW, btnH, hoverDown and tocolor(70, 110, 200, 240) or tocolor(40, 60, 120, 220), 10)
    dxDrawText("Bajar", downX, btnY, downX + btnW, btnY + btnH, tocolor(255, 255, 255), 1, font, "center", "center")
    buttons.down = { downX, btnY, btnW, btnH }

    dxDrawRoundedRectangle(upX, btnY, btnW, btnH, hoverUp and tocolor(70, 110, 200, 240) or tocolor(40, 60, 120, 220), 10)
    dxDrawText("Subir", upX, btnY, upX + btnW, btnY + btnH, tocolor(255, 255, 255), 1, font, "center", "center")
    buttons.up = { upX, btnY, btnW, btnH }

    local resetH = 34
    local resetY = panel.y + panel.h - resetH - 16
    local resetX, resetW = panel.x + 24, panel.w - 48
    local hoverReset = isMouseInPosition(resetX, resetY, resetW, resetH)
    dxDrawRoundedRectangle(resetX, resetY, resetW, resetH, hoverReset and tocolor(200, 45, 45, 240) or tocolor(130, 30, 30, 220), resetH / 2)
    dxDrawText("Resetear Neon", resetX, resetY, resetX + resetW, resetY + resetH, tocolor(255, 255, 255), 1, font, "center", "center")
    buttons.reset = { resetX, resetY, resetW, resetH }
end

local function startPanelRender()
    if panelRenderActive then return end
    addEventHandler("onClientRender", root, renderPanel)
    panelRenderActive = true
end

local function openPanel()
    panel.visible = true
    dragging = false
    buttons = {}

    local veh = getPedOccupiedVehicle(localPlayer)
    if veh then
        selectedColor = getElementData(veh, "neon") or getElementData(localPlayer, "neon")
        selectedZ = tonumber(getElementData(veh, "neon:z")) or 0
    else
        selectedZ = 0
    end

    showCursor(true)
    toggleControl("fire", false)
    toggleControl("aim_weapon", false)
    startPanelRender()
    startPanelInput()
end

addEvent("neon:abrirPanel", true)
addEventHandler("neon:abrirPanel", root, function(vipFlag)
    localIsVip = vipFlag == true or getElementData(localPlayer, "vip_colocado") == true
    if panel.visible then closePanel() else openPanel() end
end)

onPanelClick = function(button, state)
    if not panel.visible or button ~= "left" then return end

    if state == "down" then
        if isMouseInPosition(panel.x, panel.y, panel.w, 48) then
            local cx, cy = getCursorScreenPosition()
            if cx then
                dragging = true
                dragX = cx - panel.x
                dragY = cy - panel.y
            end
        end
        return
    end

    dragging = false

    if buttons.close and isMouseInCircle(unpack(buttons.close)) then
        closePanel()
        return
    end

    if buttons.reset and isMouseInPosition(unpack(buttons.reset)) then
        local veh = getPedOccupiedVehicle(localPlayer)
        if veh then
            selectedColor = nil
            selectedZ = 0
            triggerServerEvent("detachNeon", localPlayer, veh, true)
            outputChatBox("#ff5555Neon removido.", 255, 255, 255, true)
        end
        return
    end

    if buttons.down and isMouseInPosition(unpack(buttons.down)) then
        local veh = getPedOccupiedVehicle(localPlayer)
        if not veh then return end
        selectedZ = math.max(Z_MIN, (tonumber(selectedZ) or 0) - Z_STEP)
        triggerServerEvent("neon:setHeight", localPlayer, veh, selectedZ)
        sizeCache[veh] = nil
        return
    end

    if buttons.up and isMouseInPosition(unpack(buttons.up)) then
        local veh = getPedOccupiedVehicle(localPlayer)
        if not veh then return end
        selectedZ = math.min(Z_MAX, (tonumber(selectedZ) or 0) + Z_STEP)
        triggerServerEvent("neon:setHeight", localPlayer, veh, selectedZ)
        sizeCache[veh] = nil
        return
    end

    if buttons.rgb and isMouseInPosition(unpack(buttons.rgb)) then
        local veh = getPedOccupiedVehicle(localPlayer)
        if not veh then
            outputChatBox("#ff5555Debes estar en un vehículo.", 255, 255, 255, true)
            return
        end
        if not localIsVip then
            outputChatBox("#ff55ffEl neón RGB es exclusivo VIP.", 255, 255, 255, true)
            return
        end
        selectedColor = RGB_NEON_ID
        triggerServerEvent("attachNeon", localPlayer, veh, RGB_NEON_ID, selectedZ)
        outputChatBox("#aa66ffNeon RGB activado.", 255, 255, 255, true)
        return
    end

    for i, data in ipairs(neonColors) do
        local b = buttons[i]
        if b and isMouseInCircle(unpack(b)) then
            local veh = getPedOccupiedVehicle(localPlayer)
            if not veh then
                outputChatBox("#ff5555Debes estar en un vehículo.", 255, 255, 255, true)
                return
            end
            selectedColor = data.id
            triggerServerEvent("attachNeon", localPlayer, veh, data.id, selectedZ)
            outputChatBox("#55ff55Neon cambiado a " .. data.name, 255, 255, 255, true)
            return
        end
    end
end

closePanelFromKey = function()
    if panel.visible then closePanel() end
end

-------------------------------------------------
-- NEON DDS (constante, sin parpadeo, bajo IPB)
-------------------------------------------------
local function getNeonDrawSize(veh)
    local cached = sizeCache[veh]
    if cached then return cached[1], cached[2], cached[3] end

    local minx, miny, minz, maxx, maxy = getElementBoundingBox(veh)
    local halfLen, width, baseZ
    if not minx then
        halfLen, width, baseZ = 1.25, 2.35, -0.50
    else
        halfLen = math.max(0.85, (maxy - miny) * 0.46)
        width = math.max(1.7, (maxx - minx) * 1.35)
        baseZ = minz + 0.08
    end
    sizeCache[veh] = { halfLen, width, baseZ }
    return halfLen, width, baseZ
end

local function isVehicleOccupied(veh)
    local occupants = getVehicleOccupants(veh)
    if not occupants then
        return false
    end
    for _ in pairs(occupants) do
        return true
    end
    return false
end

local function drawVehicleNeon(veh, r, g, b, zExtra, halfLen, width, baseZ, colorOuter, colorCore)
    if not halfLen or not width or not baseZ then
        halfLen, width, baseZ = getNeonDrawSize(veh)
    end

    local zOff = baseZ + (tonumber(zExtra) or 0)
    local m = getElementMatrix(veh)
    if not m then return end

    local function offset(ox, oy, oz)
        return ox * m[1][1] + oy * m[2][1] + oz * m[3][1] + m[4][1],
               ox * m[1][2] + oy * m[2][2] + oz * m[3][2] + m[4][2],
               ox * m[1][3] + oy * m[2][3] + oz * m[3][3] + m[4][3]
    end

    local fx, fy, fz = offset(0, 0, zOff + 1.0)
    local x1, y1, z1 = offset(0, halfLen, zOff)
    local x2, y2, z2 = offset(0, -halfLen, zOff)

    -- 2 capas fijas (sin pulse = sin parpadeo)
    dxDrawMaterialLine3D(x1, y1, z1, x2, y2, z2, neonTexture, width * 1.30, colorOuter, fx, fy, fz)
    dxDrawMaterialLine3D(x1, y1, z1, x2, y2, z2, neonTexture, width * 0.95, colorCore, fx, fy, fz)
end

local function stopNeonRender()
    if neonRenderActive then
        removeEventHandler("onClientRender", root, renderNeons)
        neonRenderActive = false
    end
end

local function stopNeonScan()
    if neonScanTimer and isTimer(neonScanTimer) then
        killTimer(neonScanTimer)
    end
    neonScanTimer = nil
end

local function startNeonScan()
    if neonScanTimer and isTimer(neonScanTimer) then
        return
    end
    neonScanTimer = setTimer(function()
        scanNearbyNeons()
    end, SCAN_MS, 0)
end

function renderNeons()
    if not isElement(neonTexture) then
        stopNeonRender()
        return
    end

    local needRgb = false
    for i = 1, #nearbyNeons do
        if nearbyNeons[i].rgb then
            needRgb = true
            break
        end
    end
    if needRgb then
        tickRgbPalette()
    end

    for i = #nearbyNeons, 1, -1 do
        local e = nearbyNeons[i]
        local veh = e.veh
        if isElement(veh) and isVehicleOccupied(veh) then
            if e.rgb then
                drawVehicleNeon(veh, rgbPalette.r, rgbPalette.g, rgbPalette.b, e.z, e.halfLen, e.width, e.baseZ, rgbPalette.colorOuter, rgbPalette.colorCore)
            else
                drawVehicleNeon(veh, e.r, e.g, e.b, e.z, e.halfLen, e.width, e.baseZ, e.colorOuter, e.colorCore)
            end
        else
            if not isElement(veh) then
                sizeCache[veh] = nil
            end
            table.remove(nearbyNeons, i)
        end
    end

    if #nearbyNeons == 0 then
        stopNeonRender()
    end
end

local function startNeonRender()
    if neonRenderActive then return end
    addEventHandler("onClientRender", root, renderNeons)
    neonRenderActive = true
end

function scanNearbyNeons()
    if not isElement(neonTexture) then
        stopNeonRender()
        stopNeonScan()
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local found = {}

    for _, veh in ipairs(getElementsByType("vehicle", root, true)) do
        local neonId = tonumber(getElementData(veh, "neon"))
        if neonId and neonId ~= 0 and isVehicleOccupied(veh) then
            local isRgb = neonId == RGB_NEON_ID
            local rgb = NEON_COLORS[neonId]
            if isRgb or rgb then
                local vx, vy, vz = getElementPosition(veh)
                local dx, dy, dz = px - vx, py - vy, pz - vz
                if (dx * dx + dy * dy + dz * dz) <= GLOW_RANGE_SQ then
                    local halfLen, width, baseZ = getNeonDrawSize(veh)
                    local r, g, b = 255, 40, 80
                    if rgb then
                        r, g, b = rgb[1], rgb[2], rgb[3]
                    end
                    found[#found + 1] = {
                        veh = veh,
                        rgb = isRgb,
                        r = r, g = g, b = b,
                        z = tonumber(getElementData(veh, "neon:z")) or 0,
                        halfLen = halfLen,
                        width = width,
                        baseZ = baseZ,
                        colorOuter = tocolor(r, g, b, 120),
                        colorCore = tocolor(r, g, b, 235),
                    }
                end
            end
        end
    end

    nearbyNeons = found
    if #found > 0 then
        startNeonRender()
        startNeonScan()
    else
        stopNeonRender()
        -- Sin neones visibles: no seguir scaneando hasta que algo despierte el sistema
        stopNeonScan()
    end
end

local function wakeNeonSystem()
    scanNearbyNeons()
    if #nearbyNeons > 0 then
        startNeonScan()
    end
end

addEvent("neon:wake", true)
addEventHandler("neon:wake", root, function(veh)
    if isElement(veh) then
        sizeCache[veh] = nil
    end
    wakeNeonSystem()
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "vehicle" then
        sizeCache[source] = nil
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "vehicle" and tonumber(getElementData(source, "neon") or 0) ~= 0 then
        wakeNeonSystem()
    end
end)

addEventHandler("onClientVehicleEnter", root, function()
    if tonumber(getElementData(source, "neon") or 0) ~= 0 then
        wakeNeonSystem()
    end
end)

addEventHandler("onClientVehicleExit", root, function()
    -- Al bajarse, re-scan: si queda vacío se apaga el render
    setTimer(wakeNeonSystem, 100, 1)
end)

local neonBooted = false
local onBootPlayerData

local function canBootNeon()
    if getElementData(localPlayer, "login:visible") then return false end
    if getElementData(localPlayer, "selector:visible") then return false end
    local charId = tonumber(getElementData(localPlayer, "characterID"))
    return charId and charId > 0
end

local function stopBootWatch()
    if onBootPlayerData then
        removeEventHandler("onClientElementDataChange", localPlayer, onBootPlayerData)
        onBootPlayerData = nil
    end
end

local function tryBootNeon()
    if neonBooted then return end
    if not canBootNeon() then return end
    neonBooted = true
    stopBootWatch()
    neonTexture = dxCreateTexture((NeonRoot or "") .. "neon.dds", "dxt5", true, "clamp") or dxCreateTexture((NeonRoot or "") .. "neon.dds")
    if not neonTexture then
        outputDebugString("[neon_sistema] No se pudo cargar neon.dds", 1)
    end
    wakeNeonSystem()
end

onBootPlayerData = function(dataName)
    if dataName == "characterID" or dataName == "login:visible" or dataName == "selector:visible" then
        tryBootNeon()
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    addEventHandler("onClientElementDataChange", localPlayer, onBootPlayerData)
    setTimer(tryBootNeon, 1500, 1)
    setTimer(tryBootNeon, 4000, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if panel.visible then closePanel() end
    stopBootWatch()
    stopNeonRender()
    stopNeonScan()
    stopPanelRender()
    stopPanelInput()
    if isElement(neonTexture) then destroyElement(neonTexture) end
    nearbyNeons = {}
    sizeCache = {}
end)
