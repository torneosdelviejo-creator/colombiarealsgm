-- NPC de bienvenida (interior 3 / dim 663) → marca el trabajo en dim 0.

local JOB_X, JOB_Y, JOB_Z = 2095.4794921875, -1811.1669921875, 13.551607131958
local GUIDE_CLEAR_M = 5
local LABEL_DIST = 14

local sw, sh = guiGetScreenSize()
local scale = math.max(0.82, math.min(1.25, math.min(sw / 1366, sh / 768)))
local function s(v) return v * scale end

local fontTitle = dxCreateFont("fonts/bold.ttf", 13) or "default-bold"
local fontBody = dxCreateFont("fonts/medium.ttf", 9) or "default"
local fontSmall = dxCreateFont("fonts/semibold.ttf", 8) or "default"
local fontBtn = dxCreateFont("fonts/semibold.ttf", 11) or "default-bold"

local C_BG     = tocolor(14, 18, 32, 242)
local C_BLUE   = tocolor(32, 92, 188, 255)
local C_RED    = tocolor(196, 36, 52, 255)
local C_TEXT   = tocolor(236, 238, 244, 255)
local C_MUTED  = tocolor(168, 174, 188, 255)
local C_WHITE  = tocolor(255, 255, 255, 255)
local C_KEY    = tocolor(18, 22, 34, 230)
local C_KEY_T  = tocolor(230, 234, 242, 255)

local newbiePed = nil
local panelOpen = false
local panelAnim = 0
local clickLock = false
local renderOn = false
local clickOn = false

local guideOn = false
local guideBlip, guideMarker = nil, nil
local remainText = "Te faltan 0 m"

local PANEL_W, PANEL_H = s(340), s(248)
local panelX = (sw - PANEL_W) / 2
local panelY = (sh - PANEL_H) / 2 - s(12)

local function over(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function dist2d(x, y)
    local px, py = getElementPosition(localPlayer)
    return getDistanceBetweenPoints2D(px, py, x, y)
end

local function inWorld()
    return getElementDimension(localPlayer) == 0 and getElementInterior(localPlayer) == 0
end

local function clearGuideVisuals()
    if isElement(guideBlip) then destroyElement(guideBlip) end
    if isElement(guideMarker) then destroyElement(guideMarker) end
    guideBlip, guideMarker = nil, nil
end

local function stopGuide()
    guideOn = false
    clearGuideVisuals()
    remainText = "Te faltan 0 m"
end

local function showGuidePoint()
    if isElement(guideBlip) then return end
    guideBlip = createBlip(JOB_X, JOB_Y, JOB_Z, 0, 2, 32, 92, 188, 255, 0, 99999)
    guideMarker = createMarker(JOB_X, JOB_Y, JOB_Z - 1, "checkpoint", 1.6, 32, 92, 188, 110)
    if isElement(guideMarker) then
        setElementInterior(guideMarker, 0)
        setElementDimension(guideMarker, 0)
    end
end

local function startGuide()
    guideOn = true
    remainText = "Te faltan " .. math.max(0, math.floor(dist2d(JOB_X, JOB_Y) + 0.5)) .. " m"
    if inWorld() then
        showGuidePoint()
    else
        clearGuideVisuals()
    end
end

local function tickGuide()
    if not guideOn then return end
    local meters = math.max(0, math.floor(dist2d(JOB_X, JOB_Y) + 0.5))
    remainText = "Te faltan " .. meters .. " m"
    if not inWorld() then
        clearGuideVisuals()
        return
    end
    if meters <= GUIDE_CLEAR_M then
        stopGuide()
        return
    end
    showGuidePoint()
end

local function syncWelcomeRender()
    local near = isElement(newbiePed)
        and getElementDimension(localPlayer) == getElementDimension(newbiePed)
        and getElementInterior(localPlayer) == getElementInterior(newbiePed)
        and dist2d(1665.0966796875, -2518.6435546875) < 18
    local need = panelOpen or near or guideOn
    if need and not renderOn then
        addEventHandler("onClientRender", root, drawWelcome)
        renderOn = true
    elseif not need and renderOn then
        removeEventHandler("onClientRender", root, drawWelcome)
        renderOn = false
    end
end

local function closePanel()
    if not panelOpen then return end
    panelOpen = false
    showCursor(false)
    guiSetInputEnabled(false)
    syncWelcomeRender()
end

local function openPanel()
    if panelOpen then return end
    panelOpen = true
    panelAnim = getTickCount()
    clickLock = true
    showCursor(true)
    syncWelcomeRender()
    setTimer(function() clickLock = false end, 180, 1)
end

local function drawNewbieLabel()
    if not isElement(newbiePed) then return end
    if getElementDimension(localPlayer) ~= getElementDimension(newbiePed) then return end
    if getElementInterior(localPlayer) ~= getElementInterior(newbiePed) then return end
    local x, y, z = getElementPosition(newbiePed)
    local px, py, pz = getElementPosition(localPlayer)
    local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
    if d > LABEL_DIST then return end
    local sx, sy = getScreenFromWorldPosition(x, y, z + 1.05, 0.12, false)
    if not sx then return end
    local sc = d < 6 and 1 or math.max(0.78, 1 - (d - 6) / 16)
    local w, h = 132 * sc, 16 * sc
    dxDrawRectangle(sx - w / 2, sy - h / 2, w, h, C_KEY)
    dxDrawRectangle(sx - w / 2, sy - h / 2, 2, h, C_RED)
    dxDrawRectangle(sx + w / 2 - 2, sy - h / 2, 2, h, C_BLUE)
    dxDrawText("¿Eres nuevo? Clickeame",
        sx - w / 2, sy - h / 2, sx + w / 2, sy + h / 2,
        C_KEY_T, 1, fontSmall, "center", "center")
end

local function drawGuideHud()
    if not guideOn then return end
    local x, y = sw / 2, sh - s(92)
    dxDrawText(remainText, 0, y, sw, y + s(16), C_TEXT, 1, fontSmall, "center", "center")
    dxDrawText("/cancelargps", 0, y + s(14), sw, y + s(28), C_MUTED, 1, fontSmall, "center", "center")
end

local function drawGuideLine()
    if not guideOn or not inWorld() then return end
    if dist2d(JOB_X, JOB_Y) <= GUIDE_CLEAR_M then return end
    local px, py, pz = getElementPosition(localPlayer)
    dxDrawLine3D(px, py, pz + 0.25, JOB_X, JOB_Y, JOB_Z + 0.2, tocolor(32, 92, 188, 160), 2.4)
end

local function drawPanel()
    local t = math.min(1, (getTickCount() - panelAnim) / 180)
    local a = t * t * (3 - 2 * t)
    local x = panelX
    local y = panelY + (1 - a) * s(10)

    -- marco
    dxDrawRectangle(x - 2, y - 2, PANEL_W + 4, PANEL_H + 4, C_RED)
    dxDrawRectangle(x - 1, y - 1, PANEL_W + 2, PANEL_H + 4, C_BLUE)
    dxDrawRectangle(x, y, PANEL_W, PANEL_H, C_BG)
    dxDrawRectangle(x, y, PANEL_W, 3, C_RED)
    dxDrawRectangle(x, y + PANEL_H - 3, PANEL_W, 3, C_BLUE)

    dxDrawText("¿Eres nuevo?", x + s(18), y + s(16), x + PANEL_W - s(40), y + s(38),
        C_TEXT, 1, fontTitle, "left", "center")
    dxDrawText("Trabajo de repartidor", x + s(18), y + s(36), x + PANEL_W - s(18), y + s(52),
        C_MUTED, 1, fontSmall, "left", "center")

    local closeX, closeY, closeS = x + PANEL_W - s(28), y + s(12), s(16)
    local hovClose = over(closeX, closeY, closeS, closeS)
    dxDrawText("×", closeX, closeY, closeX + closeS, closeY + closeS,
        hovClose and C_RED or C_MUTED, 1, fontTitle, "center", "center")

    local body = "Toma una moto, sigue el punto y entrega pizzas.\nAl completar la ruta recibes $4.500.000.\nHabla con el encargado en el local."
    dxDrawText(body, x + s(18), y + s(64), x + PANEL_W - s(18), y + s(150),
        C_MUTED, 1, fontBody, "left", "top", false, true)

    local bw, bh = s(168), s(40)
    local bx = x + (PANEL_W - bw) / 2
    local by = y + PANEL_H - s(58)
    local hov = over(bx, by, bw, bh)
    dxDrawImage(bx, by, bw, bh, "rect.png", 0, 0, 0, tocolor(255, 255, 255, hov and 255 or 220))
    dxDrawText("Marcar", bx, by, bx + bw, by + bh, C_WHITE, 1, fontBtn, "center", "center")

    local mouse = getKeyState("mouse1")
    if mouse and not clickLock then
        if hovClose then
            closePanel()
            clickLock = true
            return
        end
        if hov then
            closePanel()
            startGuide()
            syncWelcomeRender()
            clickLock = true
            return
        end
    end
    if not mouse then clickLock = false end
end

function drawWelcome()
    if panelOpen then
        drawPanel()
    elseif isElement(newbiePed) then
        drawNewbieLabel()
    end
    if guideOn then
        drawGuideHud()
        drawGuideLine()
    end
end

addEvent("repartidor:openNewbie", true)
addEventHandler("repartidor:openNewbie", localPlayer, openPanel)

local function onWelcomeClick(button, state, _, _, _, _, _, clicked)
    if button ~= "left" or state ~= "down" then return end
    if panelOpen then return end
    if not isElement(newbiePed) then return end
    if clicked ~= newbiePed then return end
    if getElementDimension(localPlayer) ~= getElementDimension(newbiePed) then return end
    local px, py, pz = getElementPosition(localPlayer)
    local x, y, z = getElementPosition(newbiePed)
    if getDistanceBetweenPoints3D(px, py, pz, x, y, z) > 5 then return end
    openPanel()
    cancelEvent()
end

local function syncClick()
    local near = isElement(newbiePed)
        and getElementDimension(localPlayer) == 663
        and dist2d(1665.0966796875, -2518.6435546875) < 8
    if near and not clickOn then
        addEventHandler("onClientClick", root, onWelcomeClick, true, "high")
        clickOn = true
    elseif not near and clickOn then
        removeEventHandler("onClientClick", root, onWelcomeClick)
        clickOn = false
    end
end

addCommandHandler("cancelargps", function()
    if not guideOn then
        return
    end
    stopGuide()
    syncWelcomeRender()
end)

local function registerNewbieProfile(started)
    local name = started and getResourceName(started)
    if not started or name == getResourceName(resource) or name == "cr_target" then
        if exports.cr_target then
            exports.cr_target:registerTargetProfile("repartidor_newbie", {
                label = "Guía",
                subtitle = "Te explico el trabajo de repartidor",
                headerIcon = "icon_info",
                maxDistance = 4.0,
                options = {
                    { id = "hablar", label = "Soy nuevo", description = "Ver cómo funciona el trabajo", icon = "icon_info" },
                    { id = "cerrar", label = "Cerrar", description = "Cerrar menú", icon = "icon_close_action", danger = true }
                }
            })
        end
    end
end
addEventHandler("onClientResourceStart", root, registerNewbieProfile)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "ped" and getElementData(source, "repartidor:newbieNpc") then
        newbiePed = source
        setElementFrozen(source, true)
        syncWelcomeRender()
    end
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= "repartidor:newbieNpc" then return end
    if getElementType(source) ~= "ped" then return end
    if getElementData(source, "repartidor:newbieNpc") then
        newbiePed = source
    elseif newbiePed == source then
        newbiePed = nil
    end
    syncWelcomeRender()
end)

addEventHandler("onClientElementDestroy", root, function()
    if newbiePed == source then
        newbiePed = nil
        if panelOpen then closePanel() end
        syncWelcomeRender()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        if getElementData(ped, "repartidor:newbieNpc") then
            newbiePed = ped
            break
        end
    end
    setTimer(function()
        tickGuide()
        syncWelcomeRender()
        syncClick()
    end, 450, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    closePanel()
    stopGuide()
    if clickOn then
        removeEventHandler("onClientClick", root, onWelcomeClick)
        clickOn = false
    end
    if renderOn then
        removeEventHandler("onClientRender", root, drawWelcome)
        renderOn = false
    end
end)
