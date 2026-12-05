local sx, sy = guiGetScreenSize()
local uiScale = math.min(sx / 1920, sy / 1080) * 0.78

local active = false
local currentIndex = 1
local panelAlpha = 0
local cameraAnimating = false
local textures = {}
local fonts = {}
local markerVisual = {
    texture = nil,
    font = nil,
}
local layout = {
    titleH = 0,
    descH = 0,
    titleDescGap = 0,
    descButtonGap = 0,
}

local panel = {
    width = 360 * uiScale,
    height = 118 * uiScale,
    padding = 12 * uiScale,
    x = 0,
    y = 0,
}

local button = {
    width = 118 * uiScale,
    height = 24 * uiScale,
    x = 0,
    y = 0,
}

local FONT_TITLE = math.max(15, math.floor(19 * uiScale))
local FONT_BODY = math.max(9, math.floor(10 * uiScale))
local FONT_BUTTON = math.max(10, math.floor(11 * uiScale))
local FONT_COUNTER = math.max(9, math.floor(10 * uiScale))
local TITLE_DESC_GAP = math.max(3, math.floor(4 * uiScale))
local DESC_BUTTON_GAP = math.max(5, math.floor(6 * uiScale))
local MAX_PANEL_H = 300 * uiScale

local function loadMarkerVisuals()
    markerVisual.texture = dxCreateTexture("modules/cinematic_tour/assets/book.png", "argb", true, "clamp")
    markerVisual.font = dxCreateFont("modules/cinematic_tour/fonts/Poppins-Bold.ttf", math.max(11, math.floor(13 * uiScale)), false, "cleartype")

    if not isElement(markerVisual.font) then
        markerVisual.font = "default-bold"
    end
end

local function unloadMarkerVisuals()
    if isElement(markerVisual.texture) then
        destroyElement(markerVisual.texture)
    end

    if isElement(markerVisual.font) then
        destroyElement(markerVisual.font)
    end

    markerVisual.texture = nil
    markerVisual.font = nil
end

local function renderMarkerVisual()
    if active or not isElement(markerVisual.texture) then
        return
    end

    local mx, my, mz = MARKER_POS[1], MARKER_POS[2], MARKER_POS[3]
    local px, py, pz = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints3D(px, py, pz, mx, my, mz)

    if dist > MARKER_ICON_DRAW_DISTANCE then
        return
    end

    local fade = math.max(0, math.min(255, 255 - (dist * 4.5)))
    local bob = math.sin(getTickCount() / 500) * 0.04
    local iconZ = mz + MARKER_ICON_HEIGHT + bob
    local iconSize = MARKER_ICON_SIZE
    local half = iconSize * 0.5

    dxDrawMaterialLine3D(
        mx - half, my, iconZ + iconSize,
        mx + half, my, iconZ,
        markerVisual.texture,
        iconSize,
        tocolor(255, 255, 255, fade),
        true
    )

    local labelZ = iconZ - 0.08
    local screenX, screenY = getScreenFromWorldPosition(mx, my, labelZ)

    if screenX and screenY then
        local labelScale = math.max(0.75, 1.15 - (dist / 70))
        local labelW = 90 * labelScale

        dxDrawText(
            MARKER_LABEL,
            screenX - labelW,
            screenY,
            screenX + labelW,
            screenY + (22 * labelScale),
            tocolor(235, 55, 55, fade),
            labelScale,
            markerVisual.font,
            "center",
            "top",
            false,
            false,
            true
        )
    end
end

local markerVisualRenderActive = false
local MARKER_CHECK_MS = 500
local MARKER_ACTIVATE_DIST = MARKER_ICON_DRAW_DISTANCE + 5

local function setMarkerVisualRender(activeState)
    if activeState and not markerVisualRenderActive then
        markerVisualRenderActive = true
        addEventHandler("onClientRender", root, renderMarkerVisual, false, "low")
    elseif not activeState and markerVisualRenderActive then
        markerVisualRenderActive = false
        removeEventHandler("onClientRender", root, renderMarkerVisual)
    end
end

local function checkMarkerVisualProximity()
    if active then
        setMarkerVisualRender(false)
        return
    end
    local mx, my, mz = MARKER_POS[1], MARKER_POS[2], MARKER_POS[3]
    local px, py, pz = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints3D(px, py, pz, mx, my, mz)
    setMarkerVisualRender(dist <= MARKER_ACTIVATE_DIST)
end

local function updatePanelPosition()
    panel.x = (sx - panel.width) / 2
    button.x = panel.x + (panel.width - button.width) / 2
    button.y = panel.y + panel.height - button.height - panel.padding
end

local function updatePanelLayout(location, locationIndex, totalLocations)
    if not location or not fonts.bold or not fonts.regular then
        return
    end

    local contentW = panel.width - (panel.padding * 2)

    layout.titleDescGap = TITLE_DESC_GAP
    layout.descButtonGap = DESC_BUTTON_GAP

    local _, titleH = dxGetTextSize(location.title or "", contentW, 1, fonts.bold, true)
    local _, descH = dxGetTextSize(location.description or "", contentW, 1, fonts.regular, true)

    layout.titleH = titleH + 3
    layout.descH = descH + 2

    panel.height = panel.padding + layout.titleH + layout.titleDescGap + layout.descH + layout.descButtonGap + button.height + panel.padding
    panel.height = math.min(panel.height, MAX_PANEL_H)

    panel.y = sy - panel.height - (28 * uiScale)
    updatePanelPosition()
end

local function easeInOutCubic(t)
    if t < 0.5 then
        return 4 * t * t * t
    end

    return 1 - ((-2 * t + 2) ^ 3) / 2
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function matrixToCamera(m)
    local px, py, pz = m[4][1], m[4][2], m[4][3]
    local lx = px + m[2][1]
    local ly = py + m[2][2]
    local lz = pz + m[2][3]
    local roll = math.deg(math.asin(math.max(-1, math.min(1, m[3][1]))))

    return px, py, pz, lx, ly, lz, roll
end

local function getCurrentCameraState()
    local cx, cy, cz, lx, ly, lz, roll, fov = getCameraMatrix()
    return {
        px = cx, py = cy, pz = cz,
        lx = lx, ly = ly, lz = lz,
        roll = roll or 0,
        fov = fov or 70,
    }
end

local function getLocationCameraState(location)
    if location.camera then
        local c = location.camera

        return {
            px = c[1], py = c[2], pz = c[3],
            lx = c[4], ly = c[5], lz = c[6],
            roll = c[7] or 0,
            fov = c[8] or 70,
        }
    end

    local px, py, pz, lx, ly, lz, roll = matrixToCamera(location.matrix)

    return {
        px = px, py = py, pz = pz,
        lx = lx, ly = ly, lz = lz,
        roll = roll,
        fov = 58,
    }
end

local function hasLocationConfig(location)
    if type(location.camera) == "table" and location.camera[1] and location.camera[4] then
        return true
    end

    if type(location.matrix) == "table" then
        return true
    end

    return false
end

local function getValidLocations()
    local list = {}

    for i, location in ipairs(LOCATIONS) do
        if hasLocationConfig(location) then
            table.insert(list, location)
        end
    end

    return list
end

local function loadTextures()
    textures.blur = dxCreateTexture("modules/cinematic_tour/assets/blur.png", "argb", true, "clamp")
    textures.button = dxCreateTexture("modules/cinematic_tour/assets/button1.png", "argb", true, "clamp")

    fonts.bold = dxCreateFont("modules/cinematic_tour/fonts/Poppins-Bold.ttf", FONT_TITLE, false, "cleartype")
    fonts.regular = dxCreateFont("modules/cinematic_tour/fonts/Poppins-Regular.ttf", FONT_BODY, false, "cleartype")
    fonts.button = dxCreateFont("modules/cinematic_tour/fonts/Poppins-Bold.ttf", FONT_BUTTON, false, "cleartype")
    fonts.counter = dxCreateFont("modules/cinematic_tour/fonts/Poppins-Bold.ttf", FONT_COUNTER, false, "cleartype")

    if not isElement(fonts.bold) then
        fonts.bold = "default-bold"
    end

    if not isElement(fonts.regular) then
        fonts.regular = "default"
    end

    if not isElement(fonts.button) then
        fonts.button = fonts.bold
    end

    if not isElement(fonts.counter) then
        fonts.counter = fonts.bold
    end
end

local function unloadTextures()
    for key, texture in pairs(textures) do
        if isElement(texture) then
            destroyElement(texture)
        end
    end

    for key, font in pairs(fonts) do
        if isElement(font) then
            destroyElement(font)
        end
    end

    textures = {}
    fonts = {}
end

local function setTourControls(enabled)
    toggleAllControls(enabled, true, false)
    setElementFrozen(localPlayer, not enabled)
    showCursor(not enabled)
end

local function attachScriptedCamera()
    local cx, cy, cz, lx, ly, lz, roll, fov = getCameraMatrix()
    setCameraMatrix(cx, cy, cz, lx, ly, lz, roll or 0, fov or 70)
end

local function finishTour()
    if not active then
        return
    end

    active = false
    cameraAnimating = false
    panelAlpha = 0

    removeEventHandler("onClientRender", root, renderTourUI)
    removeEventHandler("onClientClick", root, onTourClick)

    setTourControls(true)
    setElementFrozen(localPlayer, false)
    setCameraTarget(localPlayer)
    fadeCamera(true, 600)

    triggerServerEvent("cinematicTour:finished", localPlayer)
end

local function animateCameraTo(location, onComplete)
    local target = getLocationCameraState(location)
    local start = getCurrentCameraState()
    local startedAt = getTickCount()

    cameraAnimating = true
    fadeCamera(true, 300)

    local function step()
        if not active then
            return
        end

        local progress = math.min(1, (getTickCount() - startedAt) / CAMERA_MOVE_DURATION)
        local eased = easeInOutCubic(progress)

        local px = lerp(start.px, target.px, eased)
        local py = lerp(start.py, target.py, eased)
        local pz = lerp(start.pz, target.pz, eased)
        local lx = lerp(start.lx, target.lx, eased)
        local ly = lerp(start.ly, target.ly, eased)
        local lz = lerp(start.lz, target.lz, eased)
        local roll = lerp(start.roll, target.roll, eased)
        local fov = lerp(start.fov, target.fov, eased)

        setCameraMatrix(px, py, pz, lx, ly, lz, roll, fov)

        if progress < 1 then
            return
        end

        removeEventHandler("onClientPreRender", root, step)
        removeEventHandler("onClientRender", root, step)
        cameraAnimating = false

        if onComplete then
            onComplete()
        end
    end

    addEventHandler("onClientPreRender", root, step)
    addEventHandler("onClientRender", root, step)
end

local function showLocation(index)
    local locations = getValidLocations()

    if not locations[index] then
        finishTour()
        return
    end

    currentIndex = index
    panelAlpha = 0
    updatePanelLayout(locations[index], index, #locations)

    animateCameraTo(locations[index], function()
        local fadeStart = getTickCount()

        local function fadePanel()
            if not active then
                return
            end

            local progress = math.min(1, (getTickCount() - fadeStart) / PANEL_FADE_DURATION)
            panelAlpha = progress * 255

            if progress < 1 then
                return
            end

            removeEventHandler("onClientRender", root, fadePanel)
        end

        addEventHandler("onClientRender", root, fadePanel)
    end)
end

local function isCursorOver(x, y, w, h)
    if not isCursorShowing() or cameraAnimating then
        return false
    end

    local cx, cy = getCursorPosition()

    if not cx then
        return false
    end

    cx, cy = cx * sx, cy * sy
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

function renderTourUI()
    if not active or panelAlpha <= 0 then
        return
    end

    local locations = getValidLocations()
    local location = locations[currentIndex]

    if not location then
        return
    end

    local alpha = math.floor(panelAlpha)

    if isElement(textures.blur) then
        dxDrawImage(panel.x, panel.y, panel.width, panel.height, textures.blur, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    else
        dxDrawRectangle(panel.x, panel.y, panel.width, panel.height, tocolor(20, 20, 20, math.floor(alpha * 0.85)), true)
    end

    updatePanelLayout(location, currentIndex, #locations)

    local contentX = panel.x + panel.padding
    local contentW = panel.width - (panel.padding * 2)
    local titleY = panel.y + panel.padding
    local titleText = location.title
    local counterText = string.format("%d/%d", currentIndex, #locations)
    local titleBottom = titleY + layout.titleH
    local descY = titleY + layout.titleH + layout.titleDescGap
    local descBottom = button.y - layout.descButtonGap

    dxDrawText(
        titleText,
        contentX,
        titleY,
        contentX + contentW,
        titleBottom,
        tocolor(255, 255, 255, alpha),
        1,
        fonts.bold,
        "left",
        "top",
        true,
        true,
        true
    )

    dxDrawText(
        counterText,
        contentX,
        titleY,
        contentX + contentW,
        titleY + FONT_COUNTER + 2,
        tocolor(255, 196, 196, alpha),
        1,
        fonts.counter,
        "right",
        "top",
        false,
        false,
        true
    )

    dxDrawText(
        location.description,
        contentX,
        descY,
        contentX + contentW,
        descBottom,
        tocolor(228, 228, 228, alpha),
        1,
        fonts.regular,
        "left",
        "top",
        true,
        true,
        true
    )

    local hover = isCursorOver(button.x, button.y, button.width, button.height)
    local buttonAlpha = hover and alpha or math.floor(alpha * 0.88)

    if isElement(textures.button) then
        dxDrawImage(
            button.x,
            button.y,
            button.width,
            button.height,
            textures.button,
            0,
            0,
            0,
            tocolor(255, 255, 255, buttonAlpha),
            true
        )
    else
        dxDrawRectangle(button.x, button.y, button.width, button.height, tocolor(180, 40, 40, buttonAlpha), true)
    end

    local isLast = currentIndex >= #locations
    local buttonLabel = isLast and "Finalizar" or "Siguiente"

    dxDrawText(
        buttonLabel,
        button.x,
        button.y,
        button.x + button.width,
        button.y + button.height,
        tocolor(255, 255, 255, alpha),
        1,
        fonts.button,
        "center",
        "center",
        true,
        false,
        true
    )
end

function onTourClick(buttonName, state)
    if buttonName ~= "left" or state ~= "down" or not active or cameraAnimating or panelAlpha < 200 then
        return
    end

    if not isCursorOver(button.x, button.y, button.width, button.height) then
        return
    end

    local locations = getValidLocations()

    if currentIndex >= #locations then
        finishTour()
        return
    end

    showLocation(currentIndex + 1)
end

local function startTour()
    local locations = getValidLocations()

    if active or #locations == 0 then
        outputChatBox("No hay ubicaciones configuradas con camera o matrix.", 255, 80, 80)
        return
    end

    active = true
    currentIndex = 1
    panelAlpha = 0

    loadTextures()
    attachScriptedCamera()
    setTourControls(false)
    fadeCamera(true, 0)
    updatePanelLayout(locations[1], 1, #locations)

    addEventHandler("onClientRender", root, renderTourUI)
    addEventHandler("onClientClick", root, onTourClick)

    showLocation(1)
end

addEvent("cinematicTour:start", true)
addEventHandler("cinematicTour:start", root, function()
    if source ~= localPlayer then
        return
    end

    startTour()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadMarkerVisuals()
    setTimer(checkMarkerVisualProximity, MARKER_CHECK_MS, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if active then
        setTourControls(true)
        setCameraTarget(localPlayer)
    end

    setMarkerVisualRender(false)
    unloadMarkerVisuals()
    unloadTextures()
end)


addCommandHandler("matrix", function()
    local px, py, pz, lx, ly, lz, roll, fov = getCameraMatrix()

    outputChatBox("----- CAMERA (pega en camera = { ... }) -----", 0, 255, 0)
    outputChatBox(
        string.format(
            "camera = { %.10f, %.10f, %.10f, %.10f, %.10f, %.10f, %s, %s }",
            px, py, pz, lx, ly, lz, tostring(roll or 0), tostring(fov or 70)
        ),
        255,
        255,
        255
    )
end)
  