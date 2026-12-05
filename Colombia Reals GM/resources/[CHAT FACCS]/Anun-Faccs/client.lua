local screenW, screenH = guiGetScreenSize()
local tituloFont = dxCreateFont("assets/fonts/sfprodisplay-bold.ttf", 12)
local textoFont = dxCreateFont("assets/fonts/sfprodisplay-regular.otf", 10)
local anuncios = {}

local icons = {
    [1] = dxCreateTexture("assets/pd.png"),
    [2] = dxCreateTexture("assets/sura.png"),
    [3] = dxCreateTexture("assets/meca.png"),
    [13] = dxCreateTexture("assets/ejer.png"),
}

local factionColors = {
    [1] = {0, 100, 255},
    [2] = {0, 200, 255},
    [3] = {255, 128, 0},
    [13] = {0, 200, 0},
}

local soundPath = "assets/sound.mp3"
local panelWidth = 280
local margin = 12
local bottomOffset = 400
local strokeShader = dxCreateShader("stroke.fx")
local anunciosRenderAttached = false

local function wrapText(text)
    local maxW = panelWidth - 30
    local words = split(text, " ")
    local currentLine = ""
    local finalText = ""
    for i, word in ipairs(words) do
        local testLine = currentLine == "" and word or currentLine .. " " .. word
        local w = dxGetTextWidth(testLine, 1, textoFont)
        if w > maxW then
            finalText = finalText .. currentLine .. "\n"
            currentLine = word
        else
            currentLine = testLine
        end
    end
    finalText = finalText .. currentLine
    return finalText
end

local function calculateHeightWrapped(text)
    local lines = select(2, string.gsub(text, "\n", "")) + 1
    local lineH = dxGetFontHeight(1, textoFont)
    return 54 + (lines * (lineH + 3)) + 26
end

local function renderAnunciosPanel()
    local now = getTickCount()
    local accumulatedHeight = 0

    for _, anuncio in ipairs(anuncios) do
        local panelHeight = anuncio.height
        local elapsed = now - anuncio.startTick

        accumulatedHeight = accumulatedHeight + panelHeight + margin
        local targetX = screenW - panelWidth - 20
        local baseY = screenH - bottomOffset - accumulatedHeight + margin

        local x

        if anuncio.phase == "in" then
            local progress = math.min(elapsed / 500, 1)
            x = interpolateBetween(screenW + panelWidth, 0, 0, targetX, 0, 0, progress, "OutQuad")
            anuncio.alpha = progress * 255
            if progress >= 1 then
                anuncio.phase = "stay"
                anuncio.startTick = now
            end

        elseif anuncio.phase == "stay" then
            anuncio.alpha = 255
            x = targetX
            if elapsed >= 4000 then
                anuncio.phase = "out"
                anuncio.startTick = now
            end

        elseif anuncio.phase == "out" then
            local progress = math.min(elapsed / 500, 1)
            x = interpolateBetween(targetX, 0, 0, screenW + panelWidth, 0, 0, progress, "InQuad")
            anuncio.alpha = 255 - (progress * 255)
            if progress >= 1 then
                anuncio.remove = true
            end
        end

        local a = anuncio.alpha

        dxDrawRoundedRectangle(x + 1.5, baseY + 1.5, panelWidth - 3, panelHeight - 3, {0, 0, 0, a * 0.9}, {9, 9, 9, 9})

        if strokeShader then
            local color = factionColors[anuncio.facID] or {255, 255, 255}
            dxSetShaderValue(strokeShader, "BorderColor", {color[1]/255, color[2]/255, color[3]/255, a/255})
            dxSetShaderValue(strokeShader, "Radius", 10.0)
            dxSetShaderValue(strokeShader, "BorderWidth", 2.5)
            dxSetShaderValue(strokeShader, "Size", {panelWidth, panelHeight})
            dxDrawImage(x, baseY, panelWidth, panelHeight, strokeShader)
        end

        if anuncio.icon then
            dxDrawImage(x + 15, baseY + 8, 36, 36, anuncio.icon, 0, 0, 0, tocolor(255, 255, 255, a))
        end

        dxDrawText(anuncio.titulo, x + 58, baseY + 8, x + panelWidth - 15, baseY + 44, tocolor(255, 255, 255, a), 1, tituloFont, "left", "center", true)

        dxDrawLine(x + 15, baseY + 48, x + panelWidth - 15, baseY + 48, tocolor(255, 255, 255, a * 0.15))

        dxDrawText(anuncio.msg, x + 15, baseY + 54, x + panelWidth - 15, baseY + panelHeight - 26, tocolor(230, 230, 230, a), 1, textoFont, "left", "top", false, true)

        dxDrawText(anuncio.autor, x + 15, baseY + panelHeight - 20, x + panelWidth - 15, baseY + panelHeight - 6, tocolor(200, 200, 200, a * 0.7), 0.9, textoFont, "right", "center")
    end

    for i = #anuncios, 1, -1 do
        if anuncios[i].remove then
            table.remove(anuncios, i)
        end
    end

    if #anuncios == 0 and anunciosRenderAttached then
        removeEventHandler("onClientRender", root, renderAnunciosPanel)
        anunciosRenderAttached = false
    end
end

addEvent("pd:mostrarAnuncio", true)
addEventHandler("pd:mostrarAnuncio", resourceRoot, function(mensaje, nombre, titulo, facID)
    if not icons[facID] then return end
    local wrapped = wrapText(mensaje)
    local dynamicHeight = calculateHeightWrapped(wrapped)
    local anuncio = {
        msg = wrapped,
        autor = "- Enviado por " .. nombre,
        titulo = titulo,
        icon = icons[facID],
        facID = facID,
        startTick = getTickCount(),
        alpha = 0,
        phase = "in",
        height = dynamicHeight
    }
    table.insert(anuncios, 1, anuncio)
    playSound(soundPath)
    if not anunciosRenderAttached then
        addEventHandler("onClientRender", root, renderAnunciosPanel)
        anunciosRenderAttached = true
    end
end)

addEventHandler("onClientRestore", root, function()
    screenW, screenH = guiGetScreenSize()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if anunciosRenderAttached then
        removeEventHandler("onClientRender", root, renderAnunciosPanel)
        anunciosRenderAttached = false
    end
    if strokeShader and isElement(strokeShader) then
        destroyElement(strokeShader)
    end
    anuncios = {}
end)