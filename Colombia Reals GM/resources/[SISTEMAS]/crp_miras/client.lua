-- crp_miras — UI moderna SVG + mira custom

local XML_PATH = "prefs.xml"
local CALIBRATION_VER = 7

local sw, sh = guiGetScreenSize()
local cx, cy = sw * 0.5, sh * 0.5

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function rgba(c, a)
    return tocolor(c[1], c[2], c[3], a)
end

local COLORS = {
    { 255, 255, 255 },
    { 120, 200, 255 },
    { 80, 220, 140 },
    { 255, 210, 90 },
    { 255, 120, 120 },
    { 190, 140, 255 },
}

local CROSSHAIRS = {
    { id = "dot",        label = "Punto",      svg = "assets/crosshairs/dot.svg" },
    { id = "plus",       label = "Cruz",       svg = "assets/crosshairs/plus.svg" },
    { id = "gap_plus",   label = "Cruz gap",   svg = "assets/crosshairs/gap_plus.svg" },
    { id = "hollow_plus",label = "Cruz hollow",svg = "assets/crosshairs/hollow_plus.svg" },
    { id = "circle",     label = "Círculo",    svg = "assets/crosshairs/circle.svg" },
    { id = "circle_dot", label = "Círculo+",   svg = "assets/crosshairs/circle_dot.svg" },
    { id = "cross4",     label = "4 líneas",   svg = "assets/crosshairs/cross4.svg" },
    { id = "diamond_dot",label = "Diamante",   svg = "assets/crosshairs/diamond_dot.svg" },
    { id = "chevron",    label = "Chevron",    svg = "assets/crosshairs/chevron.svg" },
    { id = "t",          label = "T",          svg = "assets/crosshairs/t.svg" },
    { id = "minimal",    label = "Minimal",    svg = "assets/crosshairs/minimal.svg" },
    { id = "x",          label = "X",          svg = "assets/crosshairs/x.svg" },
}

local UI = {
    open = false,
    panelW = math.floor(math.min(920, sw * 0.60)),
    panelH = math.floor(math.min(560, sh * 0.68)),
}

local prefs = {
    enabled = true,
    onlyWhenAiming = true,
    hideNative = true,
    crosshairId = "plus",
    colorIndex = 1,
    alpha = 230,
    size = 26, -- px
    -- Offset para calzar con la mira nativa (~1 cm ≈ 38 px en 1080p).
    offsetX = 0,
    offsetY = 0,
    -- Brinco visual de la mira (no cambia balas; es solo UI)
    kickEnabled = true,
    kickSidePx = 7,   -- cuánto se mueve a los lados por tiro
    kickUpPx = 3,     -- cuánto sube por tiro
    kickDecay = 14,   -- qué tan rápido vuelve al centro
    -- Color avanzado (colorblender)
    useCustomColor = false,
    customR = 255,
    customG = 255,
    customB = 255,
}

local svgCache = {}
local function getSvg(key, w, h, rawOrPath)
    local k = string.format("%s:%dx%d", key, w, h)
    if svgCache[k] and isElement(svgCache[k]) then
        return svgCache[k]
    end
    local el = svgCreate(w, h, rawOrPath)
    svgCache[k] = el
    return el
end

local function loadPrefs()
    local xml = xmlLoadFile(XML_PATH)
    if not xml then return end
    local function ga(attr, default)
        local s = xmlNodeGetAttribute(xml, attr)
        if s == nil or s == "" then return default end
        return s
    end
    prefs.enabled = ga("enabled", "1") == "1"
    prefs.onlyWhenAiming = ga("onlyWhenAiming", "1") == "1"
    prefs.hideNative = ga("hideNative", "1") == "1"
    prefs.crosshairId = tostring(ga("crosshairId", prefs.crosshairId))
    prefs.colorIndex = tonumber(ga("colorIndex", prefs.colorIndex)) or prefs.colorIndex
    prefs.alpha = tonumber(ga("alpha", prefs.alpha)) or prefs.alpha
    prefs.size = tonumber(ga("size", prefs.size)) or prefs.size
    prefs.offsetX = tonumber(ga("offsetX", prefs.offsetX)) or prefs.offsetX
    prefs.offsetY = tonumber(ga("offsetY", prefs.offsetY)) or prefs.offsetY
    prefs.kickEnabled = ga("kickEnabled", prefs.kickEnabled and "1" or "0") == "1"
    prefs.kickSidePx = tonumber(ga("kickSidePx", prefs.kickSidePx)) or prefs.kickSidePx
    prefs.kickUpPx = tonumber(ga("kickUpPx", prefs.kickUpPx)) or prefs.kickUpPx
    prefs.kickDecay = tonumber(ga("kickDecay", prefs.kickDecay)) or prefs.kickDecay
    prefs.useCustomColor = ga("useCustomColor", "0") == "1"
    prefs.customR = tonumber(ga("customR", prefs.customR)) or prefs.customR
    prefs.customG = tonumber(ga("customG", prefs.customG)) or prefs.customG
    prefs.customB = tonumber(ga("customB", prefs.customB)) or prefs.customB
    prefs.colorIndex = clamp(prefs.colorIndex, 1, #COLORS)
    prefs.alpha = clamp(prefs.alpha, 40, 255)
    prefs.size = clamp(prefs.size, 10, 64)
    prefs.offsetX = clamp(prefs.offsetX, -120, 120)
    prefs.offsetY = clamp(prefs.offsetY, -120, 120)
    prefs.kickSidePx = clamp(prefs.kickSidePx, 0, 60)
    prefs.kickUpPx = clamp(prefs.kickUpPx, 0, 60)
    prefs.kickDecay = clamp(prefs.kickDecay, 4, 40)
    prefs.customR = clamp(prefs.customR, 0, 255)
    prefs.customG = clamp(prefs.customG, 0, 255)
    prefs.customB = clamp(prefs.customB, 0, 255)
    local savedCalib = tonumber(ga("calibrationVer", "0")) or 0
    if savedCalib < CALIBRATION_VER then
        prefs.offsetX = -5
        prefs.offsetY = 0
    end
    xmlUnloadFile(xml)
end

local function savePrefs()
    local xml = xmlLoadFile(XML_PATH)
    if not xml then
        xml = xmlCreateFile(XML_PATH, "miras")
    end
    if not xml then return end
    xmlNodeSetAttribute(xml, "enabled", prefs.enabled and "1" or "0")
    xmlNodeSetAttribute(xml, "onlyWhenAiming", prefs.onlyWhenAiming and "1" or "0")
    xmlNodeSetAttribute(xml, "hideNative", prefs.hideNative and "1" or "0")
    xmlNodeSetAttribute(xml, "crosshairId", tostring(prefs.crosshairId))
    xmlNodeSetAttribute(xml, "colorIndex", tostring(prefs.colorIndex))
    xmlNodeSetAttribute(xml, "alpha", tostring(prefs.alpha))
    xmlNodeSetAttribute(xml, "size", tostring(prefs.size))
    xmlNodeSetAttribute(xml, "offsetX", tostring(prefs.offsetX))
    xmlNodeSetAttribute(xml, "offsetY", tostring(prefs.offsetY))
    xmlNodeSetAttribute(xml, "calibrationVer", tostring(CALIBRATION_VER))
    xmlNodeSetAttribute(xml, "kickEnabled", prefs.kickEnabled and "1" or "0")
    xmlNodeSetAttribute(xml, "kickSidePx", tostring(prefs.kickSidePx))
    xmlNodeSetAttribute(xml, "kickUpPx", tostring(prefs.kickUpPx))
    xmlNodeSetAttribute(xml, "kickDecay", tostring(prefs.kickDecay))
    xmlNodeSetAttribute(xml, "useCustomColor", prefs.useCustomColor and "1" or "0")
    xmlNodeSetAttribute(xml, "customR", tostring(prefs.customR))
    xmlNodeSetAttribute(xml, "customG", tostring(prefs.customG))
    xmlNodeSetAttribute(xml, "customB", tostring(prefs.customB))
    xmlSaveFile(xml)
    xmlUnloadFile(xml)
end

local function isAiming()
    -- Drive-by (realdriveby): mouse2 activa isPedDoingGangDriveby sin aim_weapon.
    if isPedDoingGangDriveby(localPlayer) then
        return true
    end
    return getPedControlState(localPlayer, "aim_weapon") or getPedControlState(localPlayer, "fire")
end

local function getAimScreenPosition()
    local tx, ty, tz = getPedTargetEnd(localPlayer)
    if tx and ty and tz then
        local sx2, sy2 = getScreenFromWorldPosition(tx, ty, tz, 0.1)
        if sx2 and sy2 then
            return sx2, sy2
        end
    end

    if getPedOccupiedVehicle(localPlayer) or isPedDoingGangDriveby(localPlayer) then
        local camX, camY, camZ, lookX, lookY, lookZ = getCameraMatrix()
        if camX and lookX then
            local dx, dy, dz = lookX - camX, lookY - camY, lookZ - camZ
            local len = math.sqrt(dx * dx + dy * dy + dz * dz)
            if len > 0.0001 then
                local range = 150
                local wx = camX + (dx / len) * range
                local wy = camY + (dy / len) * range
                local wz = camZ + (dz / len) * range
                local sx2, sy2 = getScreenFromWorldPosition(wx, wy, wz, 0.1)
                if sx2 and sy2 then
                    return sx2, sy2
                end
            end
        end
    end

    return cx, cy
end

local function shouldDraw()

    if not prefs.enabled then
        return false
    end

    if prefs.onlyWhenAiming and not isAiming() then
        return false
    end

    return true
end
local function resolveCrosshair()
    for _, c in ipairs(CROSSHAIRS) do
        if c.id == prefs.crosshairId then
            return c
        end
    end
    return CROSSHAIRS[2]
end

local function getCrosshairColor()
    if prefs.useCustomColor then
        return { prefs.customR, prefs.customG, prefs.customB }
    end
    return COLORS[prefs.colorIndex]
end

local function setPanelAyudaOverlaySuspended(suspended)
    local panelRes = getResourceFromName("PanelAyuda")
    if panelRes and getResourceState(panelRes) == "running" then
        triggerEvent("PanelAyuda:suspendOverlay", getResourceRootElement(panelRes), suspended == true)
    end
end

local panelPickerWatchTimer = nil

local function stopPanelPickerWatch()
    if panelPickerWatchTimer and isTimer(panelPickerWatchTimer) then
        killTimer(panelPickerWatchTimer)
    end
    panelPickerWatchTimer = nil
end

local function resumePanelAyudaOverlay()
    setPanelAyudaOverlaySuspended(false)
    stopPanelPickerWatch()
    guiSetInputMode("allow_binds")
end

local function watchPanelColorPicker()
    stopPanelPickerWatch()
    panelPickerWatchTimer = setTimer(function()
        local open = exports.GMCore
            and exports.GMCore.isPickerOpened
            and exports.GMCore:isPickerOpened("crp_miras")
        if not open then
            resumePanelAyudaOverlay()
        end
    end, 200, 0)
end

local function positionColorPickerWindow(title, anchorX, anchorY, anchorW, fallbackCenterPanel)
    setTimer(function()
        local windows = getElementsByType("gui-window")
        local target = nil
        for _, w in ipairs(windows) do
            if isElement(w) and guiGetText(w) == title then
                target = w
                break
            end
        end
        if not target then
            return
        end

        local ww, wh = guiGetSize(target, false)
        local desiredX, desiredY

        if anchorX and anchorW then
            desiredX = anchorX + anchorW + 16
            desiredY = anchorY or math.floor((sh - 200) * 0.5)
            if desiredX + ww > sw - 10 then
                desiredX = anchorX - ww - 16
            end
        elseif fallbackCenterPanel and UI.open then
            local px = math.floor((sw - UI.panelW) * 0.5)
            local py = math.floor((sh - UI.panelH) * 0.5)
            desiredX = px + UI.panelW + 16
            desiredY = py
            if desiredX + ww > sw - 10 then
                desiredX = px - ww - 16
            end
        else
            desiredX = (sw - ww) * 0.5
            desiredY = (sh - wh) * 0.5
        end

        desiredX = clamp(desiredX, 10, sw - ww - 10)
        desiredY = clamp(desiredY, 10, sh - wh - 10)
        guiSetPosition(target, desiredX, desiredY, false)
        guiBringToFront(target)
    end, 0, 1)
end

local function shouldSuspendPanelAyudaForPicker()
    local panelRes = getResourceFromName("PanelAyuda")
    if not panelRes or getResourceState(panelRes) ~= "running" then
        return false
    end
    if exports.PanelAyuda and exports.PanelAyuda.isHelpPanelOpen then
        return exports.PanelAyuda:isHelpPanelOpen() == true
    end
    return false
end

local function openAdvancedColorPicker(anchorX, anchorY, anchorW)
    if not exports.GMCore or not exports.GMCore.openPicker then
        outputChatBox("[Miras] No se encontró el resource colorblender.", 255, 80, 80)
        return false
    end

    if shouldSuspendPanelAyudaForPicker() then
        setPanelAyudaOverlaySuspended(true)
        watchPanelColorPicker()
    end

    local startHex = string.format("#%02X%02X%02X", prefs.customR, prefs.customG, prefs.customB)
    local title = "Color de la mira"
    if not exports.GMCore:openPicker("crp_miras", startHex, title) then
        resumePanelAyudaOverlay()
        return false
    end

    positionColorPickerWindow(title, anchorX, anchorY, anchorW, anchorX == nil)
    guiSetInputMode("no_binds_when_editing")
    return true
end

addEvent("onColorPickerOK", true)
addEventHandler("onColorPickerOK", root, function(id, hex, r, g, b)
    if tostring(id) ~= "crp_miras" then return end
    prefs.useCustomColor = true
    prefs.customR = clamp(tonumber(r) or 255, 0, 255)
    prefs.customG = clamp(tonumber(g) or 255, 0, 255)
    prefs.customB = clamp(tonumber(b) or 255, 0, 255)
    savePrefs()
    resumePanelAyudaOverlay()
    guiSetInputMode("allow_binds")
end)

local kick = { x = 0, y = 0, lastTick = getTickCount(), flip = 1 }

local function isGummyBuffActive()
    if getElementData(localPlayer, "gummyBuff") == true then
        return true
    end
    local itemsRes = getResourceFromName("items")
    if itemsRes and getResourceState(itemsRes) == "running" then
        local ok, active = pcall(function()
            return exports.items:isGummyBuffActive()
        end)
        return ok and active == true
    end
    return false
end

local function updateKick()
    local now = getTickCount()
    local dt = now - (kick.lastTick or now)
    if dt <= 0 or dt > 80 then dt = 16 end
    kick.lastTick = now

    if not prefs.kickEnabled or isGummyBuffActive() then
        kick.x, kick.y = 0, 0
        return
    end

    local decay = tonumber(prefs.kickDecay) or 14
    local f = math.min(1, decay * dt / 1000)
    kick.x = kick.x + (0 - kick.x) * f
    kick.y = kick.y + (0 - kick.y) * f
end

local function getTacticalRecoilKickPx()
    if isGummyBuffActive() then
        return 0, 0
    end
    if not getPedOccupiedVehicle(localPlayer) and not isPedDoingGangDriveby(localPlayer) then
        return 0, 0
    end
    local rx = tonumber(getElementData(localPlayer, "tacrecoil:rx")) or 0
    local ry = tonumber(getElementData(localPlayer, "tacrecoil:ry")) or 0
    return rx * 0.9, -ry * 0.7
end

addEventHandler("onClientPlayerWeaponFire", root, function(weapon)
    if source ~= localPlayer then return end
    if isGummyBuffActive() then
        kick.x, kick.y = 0, 0
        return
    end
    if not prefs.enabled or not prefs.kickEnabled then return end
    local w = tonumber(weapon) or (getPedWeapon(localPlayer) or 0)
    if w < 22 or w > 38 then return end
    local inVehicle = getPedOccupiedVehicle(localPlayer) or isPedDoingGangDriveby(localPlayer)
    local vehMult = inVehicle and 0.55 or 1
    kick.flip = -kick.flip
    local side = (tonumber(prefs.kickSidePx) or 7) * kick.flip * vehMult
    local up = (tonumber(prefs.kickUpPx) or 3) * vehMult
    kick.x = clamp(kick.x + side, -80, 80)
    kick.y = clamp(kick.y - up, -80, 80)
    refreshMirasRender()
end)

local function applyNativeCrosshairVisibility()
    if not prefs.enabled then
        setPlayerHudComponentVisible("crosshair", true)
        setElementData(localPlayer, "crp_miras:hideCrosshair", false, false)
        setElementData(localPlayer, "crp_miras:active", false, false)
        return
    end
    if prefs.hideNative and shouldDraw() then
        setPlayerHudComponentVisible("crosshair", false)
        setElementData(localPlayer, "crp_miras:hideCrosshair", true, false)
        setElementData(localPlayer, "crp_miras:active", true, false)
    else
        setPlayerHudComponentVisible("crosshair", true)
        setElementData(localPlayer, "crp_miras:hideCrosshair", false, false)
        setElementData(localPlayer, "crp_miras:active", shouldDraw(), false)
    end
end

local function drawCrosshair()
    if not shouldDraw() then
        return
    end
    local c = resolveCrosshair()
    local size = prefs.size
    local col = getCrosshairColor()
    local alpha = prefs.alpha
    local tex = getSvg("ch:" .. c.id, size, size, c.svg)
    local ox = tonumber(prefs.offsetX) or 0
    local oy = tonumber(prefs.offsetY) or 0
    local x, y

if isAiming() then
    x, y = getAimScreenPosition()
else
    x, y = cx, cy
end
    local recoilX, recoilY = getTacticalRecoilKickPx()
    dxDrawImage((x + ox + kick.x + recoilX) - size * 0.5, (y + oy + kick.y + recoilY) - size * 0.5, size, size, tex, 0, 0, 0, rgba(col, alpha), true)
end

-- UI helpers
local function inside(x, y, w, h, mx, my)
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function drawToggle(x, y, label, value)
    local box = 18
    dxDrawImage(x, y, box, box, getSvg("ui:toggle", 18, 18, "assets/ui/toggle_box.svg"), 0, 0, 0, tocolor(255, 255, 255, value and 210 or 85), true)
    if value then
        dxDrawImage(x + 1, y + 1, box - 2, box - 2, getSvg("ui:check", 24, 24, "assets/ui/icon_check.svg"), 0, 0, 0, tocolor(255, 255, 255, 230), true)
    end
    dxDrawText(label, x + box + 10, y - 1, x + 260, y + box, tocolor(235, 240, 255, 230), 1, "default-bold", "left", "center", false, false, true)
end

local function drawSlider(x, y, w, label, value, minV, maxV)
    dxDrawText(string.format("%s: %d", label, value), x, y - 18, x + w, y, tocolor(235, 240, 255, 210), 1, "default-bold", "left", "bottom", false, false, true)
    dxDrawImage(x, y, w, 6, getSvg("ui:track", 260, 6, "assets/ui/slider_track.svg"), 0, 0, 0, tocolor(255,255,255,255), true)
    local t = (value - minV) / math.max(1, (maxV - minV))
    local fill = math.floor(w * t)
    dxDrawRectangle(x, y, fill, 6, tocolor(120, 200, 255, 160), true)
    dxDrawImage(x + fill - 5, y - 5, 10, 16, getSvg("ui:thumb", 10, 16, "assets/ui/slider_thumb.svg"), 0, 0, 0, tocolor(255,255,255,220), true)
end

local drag = { key = nil }

local function uiRender()
    if not UI.open then return end
    local px = math.floor((sw - UI.panelW) * 0.5)
    local py = math.floor((sh - UI.panelH) * 0.5)

    local bg = getSvg("ui:bg", UI.panelW, UI.panelH, "assets/ui/bg_blur.svg")
    dxDrawImage(px, py, UI.panelW, UI.panelH, bg, 0, 0, 0, tocolor(255, 255, 255, 255), true)

    local titleH = 58
    dxDrawImage(px + 22, py + 16, 24, 24, getSvg("ui:cross", 24, 24, "assets/ui/icon_crosshair.svg"), 0, 0, 0, tocolor(255, 255, 255, 230), true)
    dxDrawText("Miras", px + 56, py + 10, px + UI.panelW, py + titleH, tocolor(255, 255, 255, 235), 1.25, "default-bold", "left", "center", false, false, true)

    local closeW, closeH = 34, 34
    local closeX, closeY = px + UI.panelW - closeW - 18, py + 12
    dxDrawRectangle(closeX, closeY, closeW, closeH, tocolor(255, 255, 255, 22), true)
    dxDrawImage(closeX + 7, closeY + 7, 20, 20, getSvg("ui:close", 24, 24, "assets/ui/icon_close.svg"), 0, 0, 0, tocolor(255, 255, 255, 220), true)

    -- left column: toggles/sliders
    local lx = px + 30
    local ly = py + 76
    drawToggle(lx, ly, "Activar mira custom", prefs.enabled); ly = ly + 28
    drawToggle(lx, ly, "Solo al apuntar/disparar", prefs.onlyWhenAiming); ly = ly + 28
    drawToggle(lx, ly, "Ocultar mira nativa", prefs.hideNative); ly = ly + 42

    drawSlider(lx, ly, 260, "Tamaño", prefs.size, 10, 64); ly = ly + 44
    drawSlider(lx, ly, 260, "Opacidad", prefs.alpha, 40, 255); ly = ly + 50

    -- colors row
    dxDrawImage(lx, ly - 22, 18, 18, getSvg("ui:pal", 24, 24, "assets/ui/icon_palette.svg"), 0, 0, 0, tocolor(255,255,255,220), true)
    dxDrawText("Color", lx + 24, ly - 24, lx + 260, ly, tocolor(235, 240, 255, 210), 1, "default-bold", "left", "bottom", false, false, true)
    local csz = 22
    local pad = 8
    local rowY = ly
    for i, c in ipairs(COLORS) do
        local x = lx + (i - 1) * (csz + pad)
        dxDrawRectangle(x, rowY, csz, csz, tocolor(255,255,255, (prefs.colorIndex == i) and 220 or 60), true)
        dxDrawRectangle(x + 2, rowY + 2, csz - 4, csz - 4, tocolor(c[1], c[2], c[3], 240), true)
    end
    -- Botón color avanzado (colorblender)
    local advX, advY, advW, advH = lx + 6 * (csz + pad) + 10, rowY, 70, csz
    dxDrawRectangle(advX, advY, advW, advH, tocolor(255,255,255, 22), true)
    dxDrawText("RGB", advX, advY, advX + advW, advY + advH, tocolor(235,240,255,200), 1, "default-bold", "center", "center", false, false, true)

    -- right column: crosshair gallery
    local rx = px + UI.panelW - 378
    local ry = py + 76
    dxDrawText("Elige tu mira", rx, ry - 26, rx + 340, ry, tocolor(235, 240, 255, 220), 1, "default-bold", "left", "bottom", false, false, true)

    local cardW, cardH = 104, 104
    local gapX, gapY = 14, 14
    local cols = 3
    for idx, ch in ipairs(CROSSHAIRS) do
        local col = (idx - 1) % cols
        local row = math.floor((idx - 1) / cols)
        local x = rx + col * (cardW + gapX)
        local y = ry + row * (cardH + gapY)
        local selected = (prefs.crosshairId == ch.id)
        dxDrawImage(x, y, cardW, cardH, getSvg("ui:card", 104, 104, "assets/ui/card.svg"), 0, 0, 0, tocolor(255,255,255, selected and 90 or 45), true)
        local tex = getSvg("gal:" .. ch.id, 56, 56, ch.svg)
        local colr = getCrosshairColor()
        dxDrawImage(x + 24, y + 18, 56, 56, tex, 0, 0, 0, rgba(colr, prefs.alpha), true)
        dxDrawText(ch.label, x, y + 76, x + cardW, y + cardH, tocolor(235,240,255, 200), 1, "default-bold", "center", "center", false, false, true)
    end

    -- interactions
    local mx, my = getCursorPosition()
    if mx then
        mx, my = mx * sw, my * sh
        if inside(closeX, closeY, closeW, closeH, mx, my) then
            dxDrawRectangle(closeX, closeY, closeW, closeH, tocolor(255,255,255, 32), true)
        end
    end
end

local function uiClick(button, state)
    if not UI.open then return end
    if button ~= "left" then return end
    local mx, my = getCursorPosition()
    if not mx then return end
    mx, my = mx * sw, my * sh

    local px = math.floor((sw - UI.panelW) * 0.5)
    local py = math.floor((sh - UI.panelH) * 0.5)

    local closeW, closeH = 34, 34
    local closeX, closeY = px + UI.panelW - closeW - 14, py + 10

    local lx = px + 26
    local ly = py + 70

    local function toggleAt(y, key)
        local box = 18
        if inside(lx, y, box, box, mx, my) or inside(lx + box + 10, y, 240, box, mx, my) then
            prefs[key] = not prefs[key]
            savePrefs()
            applyNativeCrosshairVisibility()
            return true
        end
        return false
    end

    if state == "down" then
        if inside(closeX, closeY, closeW, closeH, mx, my) then
            UI.open = false
            showCursor(false)
            savePrefs()
            applyNativeCrosshairVisibility()
            return
        end

        if toggleAt(ly, "enabled") then return end
        ly = ly + 28
        if toggleAt(ly, "onlyWhenAiming") then return end
        ly = ly + 28
        if toggleAt(ly, "hideNative") then return end
        ly = ly + 42

        local sliderW = 260
        local function sliderAt(y, key, minV, maxV)
            if inside(lx, y - 6, sliderW, 22, mx, my) then
                drag.key = { key = key, x = lx, y = y, w = sliderW, minV = minV, maxV = maxV }
                return true
            end
            return false
        end
        if sliderAt(ly, "size", 10, 64) then return end
        ly = ly + 44
        if sliderAt(ly, "alpha", 40, 255) then return end
        ly = ly + 50

        -- colors
        local csz, pad = 22, 8
        for i = 1, #COLORS do
            local x = lx + (i - 1) * (csz + pad)
            if inside(x, ly, csz, csz, mx, my) then
                prefs.colorIndex = i
                prefs.useCustomColor = false
                savePrefs()
                return
            end
        end

        local advX, advY, advW, advH = lx + 6 * (csz + pad) + 6, ly, 64, csz
        if inside(advX, advY, advW, advH, mx, my) then
            openAdvancedColorPicker()
            return
        end

        -- gallery
        local rx = px + UI.panelW - 360
        local ry = py + 70
        local cardW, cardH = 104, 104
        local gapX, gapY = 14, 14
        local cols = 3
        for idx, ch in ipairs(CROSSHAIRS) do
            local col = (idx - 1) % cols
            local row = math.floor((idx - 1) / cols)
            local x = rx + col * (cardW + gapX)
            local y = ry + row * (cardH + gapY)
            if inside(x, y, cardW, cardH, mx, my) then
                prefs.crosshairId = ch.id
                savePrefs()
                return
            end
        end
    else
        drag.key = nil
    end
end

local function uiCursorMove()
    if not UI.open then return end
    if not drag.key then return end
    local mx = select(1, getCursorPosition())
    if not mx then return end
    mx = mx * sw
    local d = drag.key
    local t = clamp((mx - d.x) / d.w, 0, 1)
    local v = math.floor(0.5 + d.minV + t * (d.maxV - d.minV))
    prefs[d.key] = v
    savePrefs()
end

local mirasRenderActive = false

local function needsMirasRender()
    if UI.open then
        return true
    end
    if not prefs.enabled then
        return false
    end
    if math.abs(kick.x) > 0.05 or math.abs(kick.y) > 0.05 then
        return true
    end
    return shouldDraw()
end

local function mirasRender()
    applyNativeCrosshairVisibility()
    updateKick()
    drawCrosshair()
    if UI.open then
        uiRender()
        uiCursorMove()
    end
end

function refreshMirasRender()
    local need = needsMirasRender()
    if need and not mirasRenderActive then
        mirasRenderActive = true
        addEventHandler("onClientRender", root, mirasRender)
    elseif not need and mirasRenderActive then
        mirasRenderActive = false
        removeEventHandler("onClientRender", root, mirasRender)
        applyNativeCrosshairVisibility()
    end
end

-- Poll ligero: detecta aim on/off sin render idle
setTimer(refreshMirasRender, 100, 0)

addEventHandler("onClientClick", root, uiClick)

addCommandHandler("miras", function()
    UI.open = not UI.open
    showCursor(UI.open)
    savePrefs()
    applyNativeCrosshairVisibility()
    refreshMirasRender()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadPrefs()
    savePrefs()
    applyNativeCrosshairVisibility()
    refreshMirasRender()
end)

function getMirasPrefsForPanel()
    return {
        enabled = prefs.enabled,
        onlyWhenAiming = prefs.onlyWhenAiming,
        hideNative = prefs.hideNative,
        crosshairId = prefs.crosshairId,
        colorIndex = prefs.colorIndex,
        useCustomColor = prefs.useCustomColor,
        customR = prefs.customR,
        customG = prefs.customG,
        customB = prefs.customB,
        alpha = prefs.alpha,
        size = prefs.size,
    }
end

function getMirasCatalogForPanel()
    local list = {}
    for _, row in ipairs(CROSSHAIRS) do
        list[#list + 1] = {
            id = row.id,
            label = row.label,
            svg = row.svg,
        }
    end
    return list
end

function getMirasColorsForPanel()
    local list = {}
    for i, c in ipairs(COLORS) do
        list[#list + 1] = { r = c[1], g = c[2], b = c[3] }
    end
    return list
end

function setMirasToggleKey(key, value)
    if prefs[key] == nil then
        return false
    end
    prefs[key] = value == true
    savePrefs()
    applyNativeCrosshairVisibility()
    refreshMirasRender()
    return true
end

function setMirasPrefKey(key, value)
    if prefs[key] == nil then
        return false
    end
    prefs[key] = value
    if key == "colorIndex" then
        prefs.colorIndex = clamp(prefs.colorIndex, 1, #COLORS)
        prefs.useCustomColor = false
    elseif key == "alpha" then
        prefs.alpha = clamp(prefs.alpha, 40, 255)
    elseif key == "size" then
        prefs.size = clamp(prefs.size, 10, 64)
    end
    savePrefs()
    applyNativeCrosshairVisibility()
    refreshMirasRender()
    return true
end

function setMirasCrosshairId(id)
    for _, row in ipairs(CROSSHAIRS) do
        if row.id == id then
            prefs.crosshairId = id
            savePrefs()
            return true
        end
    end
    return false
end

function setMirasColorIndex(index)
    index = clamp(math.floor(tonumber(index) or 1), 1, #COLORS)
    prefs.colorIndex = index
    prefs.useCustomColor = false
    savePrefs()
    return true
end

function openMirasColorPickerForPanel(anchorX, anchorY, anchorW)
    openAdvancedColorPicker(anchorX, anchorY, anchorW)
end

function resetMirasPrefsForPanel()
    prefs.enabled = true
    prefs.onlyWhenAiming = true
    prefs.hideNative = true
    prefs.crosshairId = "plus"
    prefs.colorIndex = 1
    prefs.useCustomColor = false
    prefs.customR = 255
    prefs.customG = 255
    prefs.customB = 255
    prefs.alpha = 230
    prefs.size = 26
    savePrefs()
    applyNativeCrosshairVisibility()
    return true
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    savePrefs()
    setPlayerHudComponentVisible("crosshair", true)
end)

