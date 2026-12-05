-- ============================================================
-- 🔥 UNIFORMES — CLIENT (REDISEÑO)
-- Panel a la DERECHA, centrado VERTICALMENTE.
-- Iconografía SVG (sin PNGs feos): close (X), hanger, person,
-- chevron up/down. Botones con esquinas redondeadas dx.
-- ============================================================

local sw, sh = guiGetScreenSize()

-- =====================================================================
-- 🔥 ESCALADO RESPONSIVE
--   - `scale` es un factor unificado basado en la dimensión MENOR
--     respecto a 1366x768. Así el panel se ve igual de proporcionado en
--     1366x768, 1600x900, 1920x1080, 2560x1440, 3840x2160…
--   - Se hace clamp [0.75 .. 1.6] para que en 4K no quede gigante ni
--     en netbooks micro.
-- =====================================================================
local scaleRaw = math.min(sw / 1366, sh / 768)
local scale    = math.max(0.75, math.min(1.6, scaleRaw))

local function s(v) return v * scale end

local uiVisible    = false
local uiAnimating  = false
local uiStartTick  = 0
local uiDuration   = 500
local attachUniformesRender
local detachUniformesRender
local renderUniformesPanel

-- =====================================================================
-- 🔥 PANEL: A LA DERECHA, CENTRADO VERTICAL
--   Dimensiones más compactas y siempre dentro del 85% del alto/ancho
--   disponibles (para resoluciones extremas).
-- =====================================================================
local panelW = math.min(s(290), sw * 0.30)
local panelH = math.min(s(440), sh * 0.85)
local marginRight = math.max(12, s(22))

local uiEndX     = sw - panelW - marginRight
local uiStartX   = sw + 20
local uiCurrentX = uiStartX
local uiAlpha    = 0

-- =====================================================================
-- 🔥 FUENTES (tamaños escalados según resolución)
-- =====================================================================
local function fontSize(n)
    return math.max(7, math.floor(n * scale + 0.5))
end

local fontItem  = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fontSize(10))
local fontBtn   = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fontSize(11))
local fontTitle = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fontSize(14))
local fontMini  = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fontSize(8))
-- Fallback: si dxCreateFont falla por tamaño/resolución usar nil → default
fontItem  = fontItem  or "default-bold"
fontBtn   = fontBtn   or "default-bold"
fontTitle = fontTitle or "default-bold"
fontMini  = fontMini  or "default"

-- =====================================================================
-- 🔥 COLORES
-- =====================================================================
local C_BG          = { 14, 16, 22, 235 }
local C_BG_TOP      = { 28, 32, 44, 245 }
local C_ACCENT      = { 200, 35, 45 }
local C_ITEM_BG     = { 30, 33, 42, 200 }
local C_ITEM_HOVER  = { 200, 35, 45, 200 }
local C_DIV         = { 255, 255, 255, 35 }
local C_TEXT        = { 235, 235, 240 }
local C_SUB         = { 165, 168, 178 }

-- =====================================================================
-- 🔥 SVG ICONS (svgCreate)
-- =====================================================================
local function makeSvg(w, h, raw)
    return svgCreate(w, h, raw)
end

local iconClose = makeSvg(24, 24, [[
<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
  <path d="M6 6L18 18 M18 6L6 18" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" fill="none"/>
</svg>
]])

local iconHanger = makeSvg(32, 32, [[
<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 24 24" fill="none">
  <path d="M12 6a2 2 0 1 1 2 2c-2 0-2 2-2 2v1" stroke="#FFFFFF" stroke-width="1.7" stroke-linecap="round"/>
  <path d="M12 11 3 17.5c-.7.5-.35 1.5.5 1.5h17c.85 0 1.2-1 .5-1.5L12 11Z" stroke="#FFFFFF" stroke-width="1.7" stroke-linejoin="round" fill="none"/>
</svg>
]])

local iconPerson = makeSvg(28, 28, [[
<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="0 0 24 24" fill="none">
  <circle cx="12" cy="8" r="4" stroke="#FFFFFF" stroke-width="1.8"/>
  <path d="M4 21c0-4 4-7 8-7s8 3 8 7" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/>
</svg>
]])

local iconUp = makeSvg(20, 20, [[
<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none">
  <path d="M6 15l6-6 6 6" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
]])

local iconDown = makeSvg(20, 20, [[
<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none">
  <path d="M6 9l6 6 6-6" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
]])

local iconRemove = makeSvg(22, 22, [[
<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="0 0 24 24" fill="none">
  <path d="M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
]])

-- =====================================================================
-- 🔥 STATE
-- =====================================================================
local data
local genero
local scroll = 0
local click = false
-- Bloquea inputs después de una acción confirmada (cerrar/aplicar/quitar)
-- para que el cursor no dispare otros items mientras la animación de salida
-- todavía corre por encima de la lista.
local actionLocked = false
-- ITEMS_VISIBLES se calcula dinámicamente abajo según la altura útil del
-- panel, para que la última fila NUNCA quede detrás del botón "Quitar".
local ITEMS_VISIBLES = 8

-- =====================================================================
-- 🔥 OPEN
-- =====================================================================
addEvent("Open:PanelUniformes", true)
addEventHandler("Open:PanelUniformes", root, function(v, gen)
    data         = v
    genero       = gen
    scroll       = 0
    uiVisible    = true
    uiAnimating  = true
    uiStartTick  = getTickCount()
    uiCurrentX   = uiStartX
    uiAlpha      = 0
    actionLocked = false
    click        = true -- evita auto-click al abrir si el botón seguía presionado
    showCursor(true)
    attachUniformesRender()
end)

-- =====================================================================
-- 🔥 UTILIDADES DX
-- =====================================================================
local function dxRoundedRect(x, y, w, h, color, radius)
    radius = radius or 8
    local rx = w - radius * 2
    local ry = h - radius * 2
    if rx < 0 or ry < 0 then return end
    local x2 = x + radius
    local y2 = y + radius
    dxDrawRectangle(x2, y2, rx, ry, color)
    dxDrawRectangle(x2, y2 - radius, rx, radius, color)
    dxDrawRectangle(x2, y2 + ry, rx, radius, color)
    dxDrawRectangle(x2 - radius, y2, radius, ry, color)
    dxDrawRectangle(x2 + rx, y2, radius, ry, color)
    dxDrawCircle(x2, y2, radius, 180, 270, color, color, 12)
    dxDrawCircle(x2 + rx, y2, radius, 270, 360, color, color, 12)
    dxDrawCircle(x2 + rx, y2 + ry, radius, 0, 90, color, color, 12)
    dxDrawCircle(x2, y2 + ry, radius, 90, 180, color, color, 12)
end

local function col(t, alphaMult)
    alphaMult = alphaMult or 1
    local a = (t[4] or 255) * alphaMult
    return tocolor(t[1], t[2], t[3], a)
end

local function ease(t)
    return 1 - (1 - t) ^ 3
end

local function closeUI()
    uiVisible    = false
    uiAnimating  = true
    uiStartTick  = getTickCount()
    actionLocked = true
    click        = true
    setTimer(function()
        data         = nil
        genero       = nil
        showCursor(false)
        uiCurrentX   = uiStartX
        uiAlpha      = 0
        uiAnimating  = false
        actionLocked = false
        detachUniformesRender()
    end, uiDuration, 1)
end

-- =====================================================================
-- 🔥 RENDER (idle-zero: solo con panel abierto / animando)
-- =====================================================================
local uniformesRenderAttached = false
attachUniformesRender = function()
    if uniformesRenderAttached then return end
    addEventHandler("onClientRender", root, renderUniformesPanel)
    uniformesRenderAttached = true
end

detachUniformesRender = function()
    if not uniformesRenderAttached then return end
    removeEventHandler("onClientRender", root, renderUniformesPanel)
    uniformesRenderAttached = false
end

renderUniformesPanel = function()
        if not data then
            detachUniformesRender()
            return
        end

            local now = getTickCount()
            local progress = math.min((now - uiStartTick) / uiDuration, 1)

            if uiAnimating then
        local eased = ease(progress)
        if uiVisible then
            uiCurrentX = uiStartX + (uiEndX - uiStartX) * eased
            uiAlpha = eased
        else
            uiCurrentX = uiEndX + (uiStartX - uiEndX) * eased
            uiAlpha = 1 - eased
        end
        if progress >= 1 then uiAnimating = false end
    end

    -- Si ya se accionó algo (cerrar / aplicar uniforme / quitar uniforme),
    -- ignora cualquier mouse input hasta que termine la animación de salida.
    local mouse = (not actionLocked) and getKeyState("mouse1") and not guiGetInputEnabled()

    local px = uiCurrentX
    local py = (sh - panelH) / 2

    -- =====================================================================
    -- 🔥 FONDO + HEADER
    -- =====================================================================
    dxRoundedRect(px, py, panelW, panelH, col(C_BG, uiAlpha), s(12))

    local headerH = s(74)
    dxRoundedRect(px, py, panelW, headerH, col(C_BG_TOP, uiAlpha), s(12))
    dxDrawRectangle(px, py + headerH - 2, panelW, 2, tocolor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 220 * uiAlpha))

    -- Acento lateral izquierdo
    dxDrawRectangle(px, py + s(12), 3, headerH - s(24),
        tocolor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 255 * uiAlpha))

    -- Icono percha
    local hangerSize = s(26)
        dxDrawImage(
        px + s(14), py + (headerH - hangerSize) / 2,
        hangerSize, hangerSize,
        iconHanger, 0, 0, 0,
        tocolor(255, 255, 255, 255 * uiAlpha)
    )

    -- Título
    dxDrawText(
        data.title or "Uniformes",
        px + s(50), py + s(16),
        px + panelW - s(42), py + s(16) + s(20),
        col(C_TEXT, uiAlpha),
        1, fontTitle, "left", "center"
    )
        dxDrawText(
        "Selecciona tu vestuario",
        px + s(50), py + s(40),
        px + panelW - s(42), py + s(40) + s(14),
        col(C_SUB, uiAlpha),
        1, fontMini, "left", "center"
    )

    -- Close
    local closeSize = s(22)
    local closeX = px + panelW - closeSize - s(10)
    local closeY = py + s(10)
        local hoverClose = isCursorOver(closeX, closeY, closeSize, closeSize)
    dxRoundedRect(
        closeX, closeY, closeSize, closeSize,
        tocolor(255, 60, 60, (hoverClose and 200 or 70) * uiAlpha),
        s(5)
    )
    dxDrawImage(closeX, closeY, closeSize, closeSize, iconClose, 0, 0, 0,
        tocolor(255, 255, 255, 255 * uiAlpha))

    if mouse and not click and hoverClose then
        closeUI()
        return
    end

    -- =====================================================================
    -- 🔥 LISTA DE UNIFORMES
    --   Se reserva una columna a la derecha (`scrollColW`) para los botones
    --   de scroll y la barra; así no se superponen con las filas.
    -- =====================================================================
    local scrollColW = s(26)
    local listX      = px + s(12)
    local listY      = py + headerH + s(12)
    local listW      = panelW - s(24) - scrollColW
    local itemH      = s(32)
    local itemGap    = s(3)
    local btnAreaH   = s(64)
    local listH      = panelH - headerH - s(12) - btnAreaH

    -- Calcula cuántos items caben sin pisar el botón
    ITEMS_VISIBLES = math.max(1, math.floor((listH + itemGap) / (itemH + itemGap)))

    local list = data[genero] or {}
    local total = #list

    -- =====================================================================
    -- 🔥 SCROLLBAR (columna lateral derecha, fuera del ancho de la lista)
    -- =====================================================================
    local arrowSize  = s(20)
    local scrollColX = listX + listW + s(4)
    local arrowUpX   = scrollColX + (scrollColW - arrowSize - s(4)) / 2
    local arrowUpY   = listY
    local arrowDnX   = arrowUpX
    local arrowDnY   = listY + listH - arrowSize

    local canScrollUp = scroll > 0
    local canScrollDn = (total - scroll) > ITEMS_VISIBLES
    local hasScroll   = total > ITEMS_VISIBLES

    if hasScroll then
        -- Carril vertical sutil
        local trackW = math.max(3, s(3))
        local trackX = scrollColX + (scrollColW - trackW - s(4)) / 2
        local trackY = arrowUpY + arrowSize + s(4)
        local trackH = (arrowDnY - s(4)) - trackY
        if trackH > 0 then
            dxRoundedRect(trackX, trackY, trackW, trackH,
                tocolor(255, 255, 255, 30 * uiAlpha), 2)

            local thumbH = math.max(s(18), trackH * (ITEMS_VISIBLES / total))
            local maxScroll = math.max(1, total - ITEMS_VISIBLES)
            local thumbY = trackY + (trackH - thumbH) * (scroll / maxScroll)
            dxRoundedRect(trackX, thumbY, trackW, thumbH,
                tocolor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 220 * uiAlpha), 2)
        end

        local hUp = isCursorOver(arrowUpX, arrowUpY, arrowSize, arrowSize)
        local hDn = isCursorOver(arrowDnX, arrowDnY, arrowSize, arrowSize)
        dxRoundedRect(arrowUpX, arrowUpY, arrowSize, arrowSize,
            tocolor(255, 255, 255, ((canScrollUp and (hUp and 70 or 28)) or 12) * uiAlpha), s(4))
        dxRoundedRect(arrowDnX, arrowDnY, arrowSize, arrowSize,
            tocolor(255, 255, 255, ((canScrollDn and (hDn and 70 or 28)) or 12) * uiAlpha), s(4))
        dxDrawImage(arrowUpX, arrowUpY, arrowSize, arrowSize, iconUp, 0, 0, 0,
            tocolor(255, 255, 255, (canScrollUp and 230 or 70) * uiAlpha))
        dxDrawImage(arrowDnX, arrowDnY, arrowSize, arrowSize, iconDown, 0, 0, 0,
            tocolor(255, 255, 255, (canScrollDn and 230 or 70) * uiAlpha))

        if mouse and not click then
            if hUp and canScrollUp then
                scroll = scroll - 1
                click = true
            elseif hDn and canScrollDn then
                scroll = scroll + 1
                click = true
            end
            end
        end

    -- Items
        local y = 0
    for i = 1 + scroll, math.min(ITEMS_VISIBLES + scroll, total) do
        local v = list[i]
        if v then
            local itemY = listY + y
            local hover = isCursorOver(listX, itemY, listW, itemH)

            dxRoundedRect(
                listX, itemY, listW, itemH,
                hover and col(C_ITEM_HOVER, uiAlpha) or col(C_ITEM_BG, uiAlpha),
                s(7)
            )

            -- Indicador lateral
            dxDrawRectangle(
                listX + s(4), itemY + s(6),
                math.max(2, s(2)), itemH - s(12),
                hover
                    and tocolor(255, 255, 255, 220 * uiAlpha)
                    or tocolor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 180 * uiAlpha)
            )

            -- Icono persona
            local persSize = s(18)
            dxDrawImage(
                listX + s(11), itemY + (itemH - persSize) / 2,
                persSize, persSize,
                iconPerson, 0, 0, 0,
                tocolor(255, 255, 255, 230 * uiAlpha)
            )

            dxDrawText(
                tostring(v[2] or ""),
                listX + s(36), itemY,
                listX + listW - s(12), itemY + itemH,
                col(C_TEXT, uiAlpha),
                1, fontItem, "left", "center"
            )

            -- ID skin (decoración)
            dxDrawText(
                "#" .. tostring(v[1] or ""),
                listX, itemY,
                listX + listW - s(10), itemY + itemH,
                col(C_SUB, uiAlpha * 0.85),
                1, fontMini, "right", "center"
            )

            if hover and mouse and not click then
                triggerServerEvent("Uniforme:Colocar", resourceRoot, v[1])
                closeUI()
                return
            end

            y = y + itemH + itemGap
        end
    end

    -- Línea divisoria
    dxDrawRectangle(
        listX, py + panelH - btnAreaH - 2,
        listW + scrollColW, 1,
        col(C_DIV, uiAlpha)
    )

    -- =====================================================================
    -- 🔥 BOTÓN QUITAR UNIFORME
    -- =====================================================================
    local btnW = listW + scrollColW
    local btnH = s(36)
    local btnX = listX
    local btnY = py + panelH - btnAreaH + (btnAreaH - btnH) / 2

        local hoverBtn = isCursorOver(btnX, btnY, btnW, btnH)

    dxRoundedRect(
        btnX, btnY, btnW, btnH,
        hoverBtn
            and tocolor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 255 * uiAlpha)
            or tocolor(C_ACCENT[1], C_ACCENT[2], C_ACCENT[3], 180 * uiAlpha),
        s(8)
    )

    local rmSize = s(18)
        dxDrawImage(
        btnX + s(14), btnY + (btnH - rmSize) / 2,
        rmSize, rmSize,
        iconRemove, 0, 0, 0,
        tocolor(255, 255, 255, 255 * uiAlpha)
        )

        dxDrawText(
            "Quitar Uniforme",
        btnX + s(36), btnY,
        btnX + btnW, btnY + btnH,
        col(C_TEXT, uiAlpha),
        1, fontBtn, "center", "center"
    )

        if hoverBtn and mouse and not click then
            triggerServerEvent("Uniforme:Quitar", resourceRoot)
        closeUI()
        return
        end

        click = mouse
end

-- =====================================================================
-- 🔥 SCROLL CON RUEDA
-- =====================================================================
bindKey("mouse_wheel_up", "down", function()
    if not data then return end
            if scroll > 0 then scroll = scroll - 1 end
end)

bindKey("mouse_wheel_down", "down", function()
    if not data then return end
    local list = data[genero] or {}
    if (#list - scroll) > ITEMS_VISIBLES then scroll = scroll + 1 end
end)

-- =====================================================================
-- 🔥 EVENTOS AUXILIARES
-- =====================================================================
addEvent("uniforme:closeCursor", true)
addEventHandler("uniforme:closeCursor", root, function()
    if isCursorShowing() then showCursor(false) end
    if not data then
        detachUniformesRender()
    end
end)
