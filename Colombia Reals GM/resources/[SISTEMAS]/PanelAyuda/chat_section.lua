--[[ Sección Chat en PanelAyuda — exports de crp_chat ]]

ChatSection = {
    res = "crp_chat",
    tab = 1,
    tabs = { "Apariencia", "Canales" },
    prefs = nil,
    zones = {},
    scroll = 0,
    contentH = 0,
    drag = nil,
    ui = {
        titleX = 522,
        titleY = 154,
        tabY = 210,
        contentTop = 262,
        contentX = 522,
        contentW = 800,
        contentBottom = 980,
        tabH = 34,
        rowGap = 10,
        toggleH = 52,
        sliderH = 44,
        pillH = 34,
        pillGap = 8,
        leftW = 500,
        previewW = 268,
        previewH = 320,
    },
}

local H = {}

function ChatSection.init(helpers)
    H = helpers or {}
end

function ChatSection.running()
    local res = getResourceFromName(ChatSection.res)
    return res and getResourceState(res) == "running"
end

local function callExport(fn, ...)
    if not ChatSection.running() then
        return nil
    end
    local ok, result = pcall(exports[ChatSection.res][fn], exports[ChatSection.res], ...)
    if ok then
        return result
    end
    return nil
end

function ChatSection.refresh()
    ChatSection.prefs = callExport("getChatPrefsForPanel") or {}
    ChatSection.scroll = 0
end

local function offsetY()
    return H.getOffsetAnimY and H.getOffsetAnimY() or 0
end

local function animOpened()
    return H.getAnimState and H.getAnimState() == "opened"
end

local function inZone(x, y, w, h)
    if H.cursorInZone then
        return H.cursorInZone(x, y + offsetY(), w, h)
    end
    return false
end

local function drawText(text, x, y, w, h, color, font, ax, ay)
    if H.drawText then
        H.drawText(text, x, y + offsetY(), w, h, color, font, ax, ay)
    end
end

local function drawRounded(x, y, w, h, r, color)
    if H.drawPanelRounded then
        H.drawPanelRounded(x, y + offsetY(), w, h, r, color)
    end
end

local function colRed()
    return H.COL_REALS_RED or tocolor(220, 20, 20, 255)
end

local function fontValues()
    if H.getFuenteValores then return H.getFuenteValores() end
    return "default-bold"
end

local function fontNormal()
    if H.getFuente1 then return H.getFuente1() end
    return "default"
end

local function fontTitle()
    if H.getFuente3 then return H.getFuente3() end
    return "default-bold"
end

local function tabWidth()
    local ui = ChatSection.ui
    return (ui.contentW - (#ChatSection.tabs - 1) * 8) / #ChatSection.tabs
end

function ChatSection.drawTabs()
    local ui = ChatSection.ui
    local tw = tabWidth()
    for i, name in ipairs(ChatSection.tabs) do
        local tx = ui.contentX + (i - 1) * (tw + 8)
        local active = ChatSection.tab == i
        local hover = animOpened() and inZone(tx, ui.tabY, tw, ui.tabH)
        drawRounded(tx, ui.tabY, tw, ui.tabH, 8, active and colRed() or (hover and tocolor(40, 40, 46, 230) or tocolor(22, 22, 26, 210)))
        drawText(name, tx, ui.tabY, tw, ui.tabH, tocolor(255, 255, 255, 255), fontValues(), "center", "center")
        ChatSection.zones[#ChatSection.zones + 1] = { k = "tab", index = i, x = tx, y = ui.tabY, w = tw, h = ui.tabH }
    end
end

function ChatSection.toggleRow(x, y, w, title, desc, value, field, locked)
    local ui = ChatSection.ui
    local h = ui.toggleH
    local hover = (not locked) and animOpened() and inZone(x, y, w, h)
    drawRounded(x, y, w, h, 10, hover and tocolor(30, 30, 35, 230) or tocolor(20, 20, 24, 205))
    drawText(title, x + 14, y + 8, w - 90, 20, tocolor(255, 255, 255, locked and 180 or 255), fontValues(), "left", "top")
    drawText(desc or "", x + 14, y + 28, w - 90, 18, tocolor(160, 160, 168, 255), fontNormal(), "left", "top")
    local swW, swH = 46, 24
    local swX = x + w - swW - 14
    local swY = y + (h - swH) / 2
    drawRounded(swX, swY, swW, swH, swH / 2, value and colRed() or tocolor(70, 70, 78, 255))
    local knob = swH - 6
    local knobX = value and (swX + swW - knob - 3) or (swX + 3)
    drawRounded(knobX, swY + 3, knob, knob, knob / 2, tocolor(255, 255, 255, locked and 180 or 255))
    if not locked then
        ChatSection.zones[#ChatSection.zones + 1] = { k = "toggle", field = field, x = x, y = y, w = w, h = h }
    end
    return y + h + ui.rowGap
end

function ChatSection.sliderRow(x, y, w, label, value, minV, maxV, field, suffix)
    local ui = ChatSection.ui
    drawText(label, x, y, w, 18, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    local sy = y + 20
    local trackX, trackW = x + 14, w - 28
    drawRounded(trackX, sy + 10, trackW, 8, 4, tocolor(40, 40, 46, 255))
    local t = (value - minV) / (maxV - minV)
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    drawRounded(trackX, sy + 10, math.max(8, trackW * t), 8, 4, colRed())
    local thumbX = trackX + trackW * t - 7
    drawRounded(thumbX, sy + 4, 14, 20, 7, tocolor(255, 255, 255, 240))
    local shown = tostring(value) .. (suffix or "")
    drawText(shown, x + w - 70, y, 66, 18, tocolor(255, 255, 255, 220), fontValues(), "right", "top")
    ChatSection.zones[#ChatSection.zones + 1] = {
        k = "slider", field = field, minV = minV, maxV = maxV,
        trackX = trackX, trackW = trackW, x = x, y = sy, w = w, h = ui.sliderH,
    }
    return sy + ui.sliderH + ui.rowGap
end

local function drawSegmentRow(x, y, w, label, options, selectedId, kind)
    local ui = ChatSection.ui
    drawText(label, x, y, w, 18, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    y = y + 22
    local n = #options
    if n == 0 then
        return y
    end
    local gap = ui.pillGap
    local pw = (w - gap * (n - 1)) / n
    local ph = ui.pillH
    for i = 1, n do
        local opt = options[i]
        local px = x + (i - 1) * (pw + gap)
        local active = opt.id == selectedId
        local hover = animOpened() and inZone(px, y, pw, ph)
        drawRounded(px, y, pw, ph, 8, active and colRed() or (hover and tocolor(40, 40, 46, 230) or tocolor(22, 22, 26, 210)))
        drawText(opt.label or opt.id, px + 4, y, pw - 8, ph, tocolor(255, 255, 255, 240), fontValues(), "center", "center")
        ChatSection.zones[#ChatSection.zones + 1] = {
            k = kind, id = opt.id, x = px, y = y, w = pw, h = ph,
        }
    end
    return y + ph + ui.rowGap + 4
end

function ChatSection.drawTabApariencia(x, y, w, scroll)
    local p = ChatSection.prefs or {}
    local ui = ChatSection.ui
    local cy = y - scroll
    w = ui.leftW

    local sliderH = 20 + ui.sliderH + ui.rowGap
    if cy + sliderH > ui.contentTop and cy < ui.contentBottom then
        ChatSection.sliderRow(x, cy, w, "Tamaño del panel", p.chatScale or 100, 75, 135, "chatScale", "%")
    end
    cy = cy + sliderH

    if cy + sliderH > ui.contentTop and cy < ui.contentBottom then
        ChatSection.sliderRow(x, cy, w, "Tamaño del texto", p.textScale or 100, 80, 140, "textScale", "%")
    end
    cy = cy + sliderH + 4

    local fonts = p.fonts or {}
    local fontRowH = 22 + ui.pillH + ui.rowGap + 4
    if cy + fontRowH > ui.contentTop and cy < ui.contentBottom then
        drawSegmentRow(x, cy, w, "Tipo de letra", fonts, p.fontId or "reals", "font")
    end
    cy = cy + fontRowH

    local positions = p.positions or {}
    local cols = 3
    local gap = ui.pillGap
    local ph = ui.pillH
    local pw = (w - gap * (cols - 1)) / cols
    local posRows = math.max(1, math.ceil(math.max(#positions, 1) / cols))
    local posBlockH = 22 + posRows * (ph + gap) + 8

    if cy + 22 > ui.contentTop and cy < ui.contentBottom then
        drawText("Posición del chat", x, cy, w, 18, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    end
    local gridY = cy + 22
    for i = 1, #positions do
        local opt = positions[i]
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local px = x + col * (pw + gap)
        local py = gridY + row * (ph + gap)
        if py + ph > ui.contentTop and py < ui.contentBottom then
            local active = opt.id == (p.position or "topleft")
            local hover = animOpened() and inZone(px, py, pw, ph)
            drawRounded(px, py, pw, ph, 8, active and colRed() or (hover and tocolor(40, 40, 46, 230) or tocolor(22, 22, 26, 210)))
            drawText(opt.label or opt.id, px + 4, py, pw - 8, ph, tocolor(255, 255, 255, 240), fontValues(), "center", "center")
        end
        ChatSection.zones[#ChatSection.zones + 1] = {
            k = "position", id = opt.id, x = px, y = py, w = pw, h = ph,
        }
    end
    cy = cy + posBlockH

    local toggleH = ui.toggleH + ui.rowGap
    if cy + toggleH > ui.contentTop and cy < ui.contentBottom then
        ChatSection.toggleRow(
            x, cy, w,
            "Chat fijo (siempre visible)",
            "No recomendado: más consumo. Mejor dejar que se oculte solo.",
            p.alwaysVisible == true,
            "alwaysVisible"
        )
    end
    cy = cy + toggleH

    if cy + 48 > ui.contentTop and cy < ui.contentBottom then
        drawRounded(x, cy, w, 44, 10, tocolor(28, 18, 18, 220))
        drawText(
            "Recomendado: dejar el chat ocultable para mejor rendimiento (IPB).",
            x + 14, cy, w - 28, 44,
            tocolor(220, 180, 180, 255), fontNormal(), "left", "center"
        )
    end
    cy = cy + 54

    return cy - y + scroll
end

function ChatSection.drawPreview()
    local ui = ChatSection.ui
    local px = ui.contentX + ui.leftW + 16
    local py = ui.contentTop
    if not H.toScreenX or not H.toScreenY or not H.getScale then
        drawRounded(px, py, ui.previewW, ui.previewH, 12, tocolor(16, 16, 22, 235))
        drawText("Vista previa", px + 14, py + 10, ui.previewW - 28, 22, tocolor(255, 255, 255, 240), fontValues(), "left", "center")
        return
    end
    local scale = H.getScale() or 1
    local sx = H.toScreenX(px)
    local sy = H.toScreenY(py + offsetY())
    local sw = ui.previewW * scale
    local sh = ui.previewH * scale
    callExport("drawChatPreviewForPanel", sx, sy, sw, sh)
end

function ChatSection.drawTabCanales(x, y, w, scroll)
    local p = ChatSection.prefs or {}
    local ui = ChatSection.ui
    local cy = y - scroll
    local channels = p.channels or {}
    local channelCount = 0
    if type(channels) == "table" then
        channelCount = #channels
        if channelCount == 0 then
            for _ in pairs(channels) do
                channelCount = channelCount + 1
            end
        end
    end

    if cy + 40 > ui.contentTop and cy < ui.contentBottom then
        drawText(
            "Marca los canales que quieres en el selector. “Comando” siempre queda activo.",
            x, cy, w, 36,
            tocolor(160, 160, 168, 255), fontNormal(), "left", "top"
        )
    end
    cy = cy + 44

    local toggleH = ui.toggleH + ui.rowGap
    for i = 1, math.max(channelCount, #channels) do
        local ch = channels[i]
        if ch then
            local locked = ch.locked == true
            local title = ch.label or ch.id
            if locked then
                title = title .. " (obligatorio)"
            end
            if cy + toggleH > ui.contentTop and cy < ui.contentBottom then
                ChatSection.toggleRow(
                    x, cy, w,
                    title,
                    locked and "No se puede desactivar" or ("Canal /" .. tostring(ch.id)),
                    ch.enabled == true,
                    "channel:" .. tostring(ch.id),
                    locked
                )
            end
            cy = cy + toggleH
        end
    end

    local totalH = 44 + channelCount * toggleH
    return math.max(cy - y + scroll, totalH)
end

function ChatSection.draw()
    local ui = ChatSection.ui
    ChatSection.updateDrag()

    local title = "Configuración del chat"
    if H.drawSectionTitle then
        H.drawSectionTitle("chat", title, ui.titleX, ui.titleY, 800, 40, fontTitle())
    else
        drawText(title, ui.titleX, ui.titleY, 500, 40, tocolor(255, 255, 255, 255), fontTitle(), "left", "top")
    end

    ChatSection.zones = {}

    if not ChatSection.running() then
        drawText("El recurso crp_chat no está en ejecución.", ui.contentX, ui.contentTop, ui.contentW, 40, tocolor(255, 160, 120, 255), fontNormal(), "left", "top")
        return
    end

    if not ChatSection.prefs then
        ChatSection.refresh()
    end

    ChatSection.drawTabs()

    local x, y, w = ui.contentX, ui.contentTop, ui.contentW
    local scroll = ChatSection.scroll or 0
    local contentH
    if ChatSection.tab == 1 then
        contentH = ChatSection.drawTabApariencia(x, y, w, scroll)
        ChatSection.drawPreview()
    else
        contentH = ChatSection.drawTabCanales(x, y, w, scroll)
    end
    ChatSection.contentH = contentH or 0

    local visibleH = ui.contentBottom - ui.contentTop
    local maxScroll = math.max(0, (ChatSection.contentH or 0) - visibleH)
    if ChatSection.scroll > maxScroll then
        ChatSection.scroll = maxScroll
    end

    if maxScroll > 0 then
        local trackX = ui.contentX + ui.contentW + 8
        local thumbH = math.max(36, visibleH * (visibleH / (ChatSection.contentH or visibleH)))
        local thumbY = ui.contentTop + (visibleH - thumbH) * (ChatSection.scroll / maxScroll)
        drawRounded(trackX, ui.contentTop, 4, visibleH, 2, tocolor(40, 40, 46, 180))
        drawRounded(trackX, thumbY, 4, thumbH, 2, colRed())
    end

    local hint = "Los cambios se guardan en tu cliente y aplican al instante."
    drawText(hint, ui.contentX, 1010, ui.contentW - 160, 24, tocolor(140, 140, 148, 255), fontNormal(), "left", "center")

    local rbW, rbH = 140, 34
    local rbX = ui.contentX + ui.contentW - rbW
    local rbY = 1006
    local rbHover = animOpened() and inZone(rbX, rbY, rbW, rbH)
    drawRounded(rbX, rbY, rbW, rbH, 8, rbHover and tocolor(60, 30, 30, 240) or tocolor(40, 22, 22, 220))
    drawText("Restablecer", rbX, rbY, rbW, rbH, tocolor(255, 200, 200, 255), fontValues(), "center", "center")
    ChatSection.zones[#ChatSection.zones + 1] = { k = "reset", x = rbX, y = rbY, w = rbW, h = rbH }
end

local function sliderValueFromClick(z)
    if not H.getCursorDesignXY then
        return nil
    end
    local mx = H.getCursorDesignXY()
    if not mx then
        return nil
    end
    local t = (mx - z.trackX) / z.trackW
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local v = z.minV + (z.maxV - z.minV) * t
    return math.floor(v + 0.5)
end

function ChatSection.updateDrag()
    local drag = ChatSection.drag
    if not drag then
        return
    end
    if not getKeyState("mouse1") then
        ChatSection.drag = nil
        return
    end
    local v = sliderValueFromClick(drag)
    if not v then
        return
    end
    if drag.lastV == v then
        return
    end
    drag.lastV = v
    callExport("applyChatPrefNumber", drag.field, v)
    ChatSection.prefs = callExport("getChatPrefsForPanel") or ChatSection.prefs
end

function ChatSection.click()
    if not ChatSection.running() then
        return
    end
    ChatSection.updateDrag()
    for _, z in ipairs(ChatSection.zones or {}) do
        if inZone(z.x, z.y, z.w, z.h) then
            if z.k == "tab" then
                ChatSection.tab = z.index
                ChatSection.scroll = 0
                ChatSection.drag = nil
            elseif z.k == "toggle" then
                local field = z.field or ""
                if field:sub(1, 8) == "channel:" then
                    local id = field:sub(9)
                    local p = ChatSection.prefs or {}
                    local enabled = true
                    for _, ch in ipairs(p.channels or {}) do
                        if ch.id == id then
                            enabled = not (ch.enabled == true)
                            break
                        end
                    end
                    callExport("applyChatChannelEnabled", id, enabled)
                    ChatSection.prefs = callExport("getChatPrefsForPanel")
                elseif field == "alwaysVisible" then
                    local p = ChatSection.prefs or {}
                    callExport("applyChatPrefBool", "alwaysVisible", not (p.alwaysVisible == true))
                    ChatSection.prefs = callExport("getChatPrefsForPanel")
                end
            elseif z.k == "slider" then
                local v = sliderValueFromClick(z)
                ChatSection.drag = {
                    field = z.field,
                    minV = z.minV,
                    maxV = z.maxV,
                    trackX = z.trackX,
                    trackW = z.trackW,
                    lastV = v,
                }
                if v then
                    callExport("applyChatPrefNumber", z.field, v)
                    ChatSection.prefs = callExport("getChatPrefsForPanel")
                end
            elseif z.k == "font" then
                callExport("applyChatPrefString", "fontId", z.id)
                ChatSection.prefs = callExport("getChatPrefsForPanel")
            elseif z.k == "position" then
                callExport("applyChatPrefString", "position", z.id)
                ChatSection.prefs = callExport("getChatPrefsForPanel")
            elseif z.k == "reset" then
                callExport("resetChatPrefsForPanel")
                ChatSection.refresh()
            end
            break
        end
    end
end

function ChatSection.scrollBy(delta)
    local ui = ChatSection.ui
    local visibleH = math.max(1, (ui.contentBottom or 980) - (ui.contentTop or 262))
    local contentH = tonumber(ChatSection.contentH) or 0

    if ChatSection.tab == 2 then
        local channels = (ChatSection.prefs and ChatSection.prefs.channels) or {}
        local n = (type(channels) == "table" and #channels) or 0
        if n == 0 and type(channels) == "table" then
            for i, ch in pairs(channels) do
                if type(ch) == "table" and ch.id then
                    n = n + 1
                end
            end
        end
        local estimated = 50 + n * ((ui.toggleH or 52) + (ui.rowGap or 10))
        if estimated > contentH then
            contentH = estimated
            ChatSection.contentH = contentH
        end
    end

    local maxScroll = math.max(0, contentH - visibleH)
    if maxScroll <= 0 then
        return true
    end

    local nextScroll = (ChatSection.scroll or 0) + (tonumber(delta) or 0)
    if nextScroll < 0 then
        nextScroll = 0
    elseif nextScroll > maxScroll then
        nextScroll = maxScroll
    end
    ChatSection.scroll = nextScroll
    return true
end