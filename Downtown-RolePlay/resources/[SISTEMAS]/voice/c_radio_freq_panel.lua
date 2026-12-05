--[[ Panel /frecuencia: lista en pantalla LCD de images/radio.png (fuente ds-digi) ]]

local IMG_PATH = "images/radio.png"
local IMG_NATURAL_W, IMG_NATURAL_H = 187, 407

-- Zona de lista bajo MENU / línea punteada (LCD abajo del PNG 187x407)
local LIST_PX = { x = 48, y = 300, w = 96, h = 82 }
local LCD_HEADER_PX = { y = 268, h = 32 }
local ROW_PX = 12
local MAX_VISIBLE = math.floor(LIST_PX.h / ROW_PX)
local LIST_CACHE_MS = 400
local RADIO_GAP = 6 -- separación respecto al Phone / velocímetro
-- El PNG tiene padding inferior; empuja el asset hacia abajo para pegarlo al borde
local RADIO_BOTTOM_NUDGE = 8

local sx, sy = guiGetScreenSize()
local uiScale = math.max(0.85, math.min(1.35, sy / 900))
local displayH = 340 * uiScale
local displayScale = displayH / IMG_NATURAL_H
local displayW = IMG_NATURAL_W * displayScale

local panel = {
    x = 0,
    y = 0,
    visible = false,
    dragging = false,
    offsetX = 0,
    offsetY = 0,
    scroll = 0,
    userMoved = false,
}

local function refreshDisplayMetrics()
    sx, sy = guiGetScreenSize()
    uiScale = math.max(0.85, math.min(1.35, sy / 900))
    displayH = 340 * uiScale
    displayScale = displayH / IMG_NATURAL_H
    displayW = IMG_NATURAL_W * displayScale
end

local function clampPanelToScreen()
    if panel.x < 8 then panel.x = 8 end
    if panel.y < 8 then panel.y = 8 end
    if panel.x + displayW > sx - 8 then panel.x = sx - displayW - 8 end
    -- permitir overflow inferior por el nudge del PNG
    if panel.y + displayH > sy + RADIO_BOTTOM_NUDGE then
        panel.y = sy - displayH + RADIO_BOTTOM_NUDGE
    end
end

local function tryPhoneRect()
    local res = getResourceFromName("Phone")
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    if not exports.Phone or not exports.Phone.isPhoneOpen or not exports.Phone:isPhoneOpen() then
        return nil
    end
    if exports.Phone.getPhoneScreenRect then
        local ok, x, y, w, h = pcall(function()
            return exports.Phone:getPhoneScreenRect()
        end)
        if ok and type(x) == "number" and type(w) == "number" and w > 0 then
            return x, y, w, h
        end
    end
    return nil
end

local function fallbackDockAnchor(gap)
    local marginR = 16 * (sy / 1080)
    local marginB = math.max(2, 10 * (sy / 1080) * 0.35)
    local dockBottom = sy - marginB
    local rightEdge
    if isPedInVehicle(localPlayer) then
        local uni = math.min(sx / 1920, sy / 1080) * 0.72
        uni = math.max(0.48, math.min(1.05, uni))
        local designW = (1911 - 1500) * uni
        rightEdge = sx - marginR - designW
    else
        rightEdge = sx - marginR
    end
    local x = math.max(8, rightEdge - gap - displayW)
    local y = dockBottom - displayH + RADIO_BOTTOM_NUDGE
    return x, y
end

local function refreshRadioAnchor(force)
    if panel.dragging then
        return
    end
    if panel.userMoved and not force then
        return
    end

    refreshDisplayMetrics()
    local gap = math.max(2, RADIO_GAP * (sy / 1080))
    local phoneX, phoneY, phoneW, phoneH = tryPhoneRect()

    local targetX, targetY
    if phoneX then
        -- Izquierda del Phone; mismo borde inferior (+ nudge del PNG)
        local dockBottom = phoneY + phoneH
        targetX = phoneX - gap - displayW
        targetY = dockBottom - displayH + RADIO_BOTTOM_NUDGE
    else
        local hudRes = getResourceFromName("crp_hud_pro")
        if hudRes and getResourceState(hudRes) == "running" and exports.crp_hud_pro then
            if exports.crp_hud_pro.getVelocimetroRadioSlot then
                local ok, x, y, _, dockBottom = pcall(function()
                    return exports.crp_hud_pro:getVelocimetroRadioSlot(displayW, displayH, gap)
                end)
                if ok and type(x) == "number" then
                    targetX = x
                    -- Preferir dockBottom del HUD + nudge (y del export aún no incluye nudge)
                    if type(dockBottom) == "number" then
                        targetY = dockBottom - displayH + RADIO_BOTTOM_NUDGE
                    else
                        targetY = y + RADIO_BOTTOM_NUDGE
                    end
                end
            elseif exports.crp_hud_pro.getVelocimetroPhoneSlot then
                local ok, x, y, _, dockBottom = pcall(function()
                    return exports.crp_hud_pro:getVelocimetroPhoneSlot(displayW, displayH, gap)
                end)
                if ok and type(x) == "number" then
                    targetX = x
                    if type(dockBottom) == "number" then
                        targetY = dockBottom - displayH + RADIO_BOTTOM_NUDGE
                    else
                        targetY = y + RADIO_BOTTOM_NUDGE
                    end
                end
            end
        end
        if not targetX then
            targetX, targetY = fallbackDockAnchor(gap)
        end
    end

    panel.x, panel.y = targetX, targetY
    clampPanelToScreen()
end

local function resetPanelPosition()
    panel.userMoved = false
    refreshRadioAnchor(true)
end

resetPanelPosition()

local renderActive = false
local radioTex
local fontDigi = "default-bold"
local fontInitDone = false
local cachedPlayers = {}
local cachedFreq = nil
local cacheTick = 0

local function initPanelAssets()
    if fontInitDone then return end
    fontInitDone = true

    if not radioTex or not isElement(radioTex) then
        radioTex = dxCreateTexture(IMG_PATH, "argb", true, "clamp")
    end

    local created = dxCreateFont("fonts/ds-digi.ttf", math.floor(9 * uiScale), false, "antialiased")
    if not created then
        created = dxCreateFont("RobotoL.ttf", math.floor(10 * uiScale), false, "cleartype")
    end
    if created then
        fontDigi = created
    end
end

local function invalidatePlayerCache()
    cacheTick = 0
    cachedFreq = nil
end

local function imgToScreen(px, py)
    return panel.x + px * displayScale, panel.y + py * displayScale
end

local function getListScreenRect()
    local x, y = imgToScreen(LIST_PX.x, LIST_PX.y)
    return x, y, LIST_PX.w * displayScale, LIST_PX.h * displayScale
end

local function cursorOverList()
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    if not cx then return false end
    cx, cy = cx * sx, cy * sy
    local lx, ly, lw, lh = getListScreenRect()
    return cx >= lx and cx <= lx + lw and cy >= ly and cy <= ly + lh
end

local function normalizeFreq(freq)
    local n = tonumber(freq)
    if not n then return nil end
    return n
end

local function sameRadioFrequency(a, b)
    a, b = normalizeFreq(a), normalizeFreq(b)
    if not a or not b then return false end
    return a == b
end

local function isOnSameFrequency(player, frecuencia)
    if not isElement(player) or not frecuencia then return false end
    if not sameRadioFrequency(getElementData(player, "radio:FrecuenciaActiva"), frecuencia) then return false end
    if getElementData(player, "radio:Estado") ~= true then return false end
    return true
end

local function isPlayerTalkingOnRadio(player, frecuencia)
    if not isOnSameFrequency(player, frecuencia) then return false end
    local est = getElementData(player, "voice:Estado")
    if not est or est.nombre ~= "Radio" then return false end
    return isTalking(player) == true
end

local function playerDisplayName(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return "?"
    end
    local raw = getPlayerName(player)
    if type(raw) ~= "string" then
        return "?"
    end
    local name = raw:gsub("_", " ")
    if player == localPlayer then
        name = name .. "*"
    end
    return name
end

local function sortPlayersOnFrequency(frecuencia)
    local talkers, idle = {}, {}
    for _, player in ipairs(getElementsByType("player")) do
        if isOnSameFrequency(player, frecuencia) then
            if isPlayerTalkingOnRadio(player, frecuencia) then
                talkers[#talkers + 1] = player
            else
                idle[#idle + 1] = player
            end
        end
    end
    local function byName(a, b)
        return playerDisplayName(a) < playerDisplayName(b)
    end
    table.sort(talkers, byName)
    table.sort(idle, byName)
    local ordered = {}
    for i = 1, #talkers do ordered[#ordered + 1] = talkers[i] end
    for i = 1, #idle do ordered[#ordered + 1] = idle[i] end
    return ordered
end

local function getPlayersOnFrequency(frecuencia)
    local now = getTickCount()
    if frecuencia ~= cachedFreq or (now - cacheTick) >= LIST_CACHE_MS then
        cachedFreq = frecuencia
        cacheTick = now
        cachedPlayers = sortPlayersOnFrequency(frecuencia)
    end
    return cachedPlayers
end

local function clampScroll(count)
    local maxScroll = math.max(0, count - MAX_VISIBLE)
    if panel.scroll < 0 then panel.scroll = 0 end
    if panel.scroll > maxScroll then panel.scroll = maxScroll end
end

local function truncateName(text, maxWidth, scale)
    if dxGetTextWidth(text, scale, fontDigi) <= maxWidth then
        return text
    end
    local ell = "."
    while #text > 1 and dxGetTextWidth(text .. ell, scale, fontDigi) > maxWidth do
        text = text:sub(1, -2)
    end
    return text .. ell
end

local function renderRadioFrequencyPanel()
    if not panel.visible then return end

    -- Sigue al Phone / velocímetro mientras no se haya arrastrado a mano
    refreshRadioAnchor(false)

    local drawImg = (radioTex and isElement(radioTex)) and radioTex or IMG_PATH
    local frecuencia = normalizeFreq(getElementData(localPlayer, "radio:FrecuenciaActiva"))
    dxDrawImage(panel.x, panel.y, displayW, displayH, drawImg, 0, 0, 0, tocolor(255, 255, 255, 255), false)

    local lx, ly, lw, lh = getListScreenRect()
    if not frecuencia then
        dxDrawText("NO SIG",
            lx, ly, lx + lw, ly + lh,
            tocolor(18, 48, 18, 255), 1, fontDigi,
            "center", "center", true, false, true)
        return
    end

    local players = getPlayersOnFrequency(frecuencia)
    clampScroll(#players)

    if #players == 0 then
        dxDrawText("VACIO",
            lx, ly, lx + lw, ly + lh,
            tocolor(22, 52, 22, 220), 0.9, fontDigi,
            "center", "center", true, false, true)
        return
    end

    local rowH = ROW_PX * displayScale
    local textScale = 1
    local textPad = 4 * displayScale

    for row = 0, MAX_VISIBLE - 1 do
        local idx = row + 1 + panel.scroll
        local player = players[idx]
        if not player then break end

        local rowY = ly + row * rowH
        local talking = isPlayerTalkingOnRadio(player, frecuencia)
        local label = truncateName(playerDisplayName(player), lw - textPad * 2, textScale)
        local prefix = talking and ">" or " "
        local line = prefix .. label

        dxDrawText(line,
            lx + textPad, rowY,
            lx + lw - textPad, rowY + rowH,
            talking and tocolor(8, 72, 8, 255) or tocolor(20, 46, 20, 240),
            textScale, fontDigi,
            "left", "center", true, false, true)
    end

    if #players > MAX_VISIBLE then
        local barX = lx + lw - (3 * displayScale)
        local barH = lh - (4 * displayScale)
        local thumbH = math.max(8 * displayScale, barH * (MAX_VISIBLE / #players))
        local maxScroll = math.max(1, #players - MAX_VISIBLE)
        local thumbY = ly + 2 * displayScale + (barH - thumbH) * (panel.scroll / maxScroll)
        dxDrawRectangle(barX, ly + 2 * displayScale, 2 * displayScale, barH, tocolor(40, 55, 40, 120), true)
        dxDrawRectangle(barX, thumbY, 2 * displayScale, thumbH, tocolor(28, 70, 32, 200), true)
    end
end

local function setPanelVisible(state)
    panel.visible = state == true
    if panel.visible and not renderActive then
        initPanelAssets()
        invalidatePlayerCache()
        panel.userMoved = false
        refreshRadioAnchor(true)
        renderActive = true
        addEventHandler("onClientRender", root, renderRadioFrequencyPanel, true, "low")
    elseif not panel.visible and renderActive then
        renderActive = false
        removeEventHandler("onClientRender", root, renderRadioFrequencyPanel)
        panel.scroll = 0
        panel.dragging = false
        invalidatePlayerCache()
    end
end

local function togglePanel()
    if getElementData(localPlayer, "radio:Estado") ~= true then
        outputChatBox("#FF8080[Radio] #FFFFFFActiva la radio (item 32) para ver la frecuencia.", 255, 255, 255, true)
        return
    end
    setPanelVisible(not panel.visible)
end

addCommandHandler("frecuencia", togglePanel)

addEventHandler("onClientKey", root, function(key, press)
    if not press or not panel.visible then return end
    if key ~= "mouse_wheel_up" and key ~= "mouse_wheel_down" then return end
    if not cursorOverList() then return end

    local frecuencia = normalizeFreq(getElementData(localPlayer, "radio:FrecuenciaActiva"))
    if not frecuencia then return end

    local count = #getPlayersOnFrequency(frecuencia)
    if key == "mouse_wheel_up" then
        panel.scroll = panel.scroll - 1
    else
        panel.scroll = panel.scroll + 1
    end
    clampScroll(count)
end)

addEventHandler("onClientClick", root, function(button, state, cx, cy)
    if not panel.visible or button ~= "left" then return end

    if state == "down" then
        local dragTop = panel.y + LCD_HEADER_PX.y * displayScale
        local dragBottom = panel.y + (LCD_HEADER_PX.y + LCD_HEADER_PX.h) * displayScale
        if cx >= panel.x and cx <= panel.x + displayW and cy >= dragTop and cy <= dragBottom then
            panel.dragging = true
            panel.offsetX = cx - panel.x
            panel.offsetY = cy - panel.y
        end
    else
        if panel.dragging then
            panel.userMoved = true
        end
        panel.dragging = false
    end
end)

addEventHandler("onClientCursorMove", root, function(_, _, cx, cy)
    if panel.dragging then
        panel.x = cx - panel.offsetX
        panel.y = cy - panel.offsetY
        clampPanelToScreen()
    end
end)

addEvent("voice:radioRosterChanged", true)
addEventHandler("voice:radioRosterChanged", localPlayer, function()
    invalidatePlayerCache()
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName == "radio:FrecuenciaActiva" or dataName == "radio:Estado" or dataName == "voice:Estado" then
        invalidatePlayerCache()
    end
    if source == localPlayer and dataName == "radio:Estado" and getElementData(localPlayer, "radio:Estado") ~= true then
        setPanelVisible(false)
    end
end)

addEventHandler("onClientPlayerVoiceStart", root, function()
    invalidatePlayerCache()
end)

addEventHandler("onClientPlayerVoiceStop", root, function()
    invalidatePlayerCache()
end)

addEventHandler("onClientRestore", root, function()
    resetPanelPosition()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if renderActive then
        removeEventHandler("onClientRender", root, renderRadioFrequencyPanel)
        renderActive = false
    end
    if type(fontDigi) ~= "string" and fontDigi and isElement(fontDigi) then
        destroyElement(fontDigi)
        fontDigi = nil
    end
    if radioTex and isElement(radioTex) then
        destroyElement(radioTex)
        radioTex = nil
    end
end)
