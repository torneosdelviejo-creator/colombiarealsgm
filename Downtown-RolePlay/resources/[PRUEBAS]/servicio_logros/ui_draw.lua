--[[
    ui_draw.lua — radios sin círculos y SIN solapes (evita “sombras” DX)
]]

UI = UI or {}
UI.INSET = 28
UI.GAP = 16
UI.RADIUS = 12

--- Rectángulo redondeado: regiones sin solape (alpha estable en MTA)
function UI_roundRect(x, y, w, h, r, g, b, a, radius)
    a = math.floor(math.max(0, math.min(255, tonumber(a) or 255)))
    w, h = math.floor(w + 0.5), math.floor(h + 0.5)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if w < 2 or h < 2 or a <= 0 then return end

    radius = math.floor(math.min(tonumber(radius) or 8, math.floor(w / 2), math.floor(h / 2)))
    local col = tocolor(r, g, b, a)

    if radius <= 1 then
        dxDrawRectangle(x, y, w, h, col, false)
        return
    end

    -- Centro + bordes (sin solapes)
    dxDrawRectangle(x + radius, y + radius, w - radius * 2, h - radius * 2, col, false)
    dxDrawRectangle(x + radius, y, w - radius * 2, radius, col, false)
    dxDrawRectangle(x + radius, y + h - radius, w - radius * 2, radius, col, false)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, col, false)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, col, false)

    -- Esquinas: franjas horizontales sin solape entre sí
    for i = 0, radius - 1 do
        local dy = radius - i
        local dx = radius - math.floor(math.sqrt(math.max(0, radius * radius - dy * dy)) + 0.5)
        local ww = radius - dx
        if ww > 0 then
            dxDrawRectangle(x + dx, y + i, ww, 1, col, false)
            dxDrawRectangle(x + w - radius, y + i, ww, 1, col, false)
            dxDrawRectangle(x + dx, y + h - 1 - i, ww, 1, col, false)
            dxDrawRectangle(x + w - radius, y + h - 1 - i, ww, 1, col, false)
        end
    end
end

function UI_card(x, y, w, h, a, radius, selected)
    a = a or 1
    local aa = math.floor(255 * math.max(0, math.min(1, a)))
    radius = radius or UI.RADIUS
    local dark = type(Theme_isDark) == "function" and Theme_isDark()
    if selected then
        if dark then
            UI_roundRect(x, y, w, h, 30, 50, 40, aa, radius)
        else
            UI_roundRect(x, y, w, h, 236, 253, 245, aa, radius)
        end
    else
        if dark then
            UI_roundRect(x, y, w, h, 28, 34, 48, aa, radius)
        else
            UI_roundRect(x, y, w, h, 255, 255, 255, aa, radius)
        end
    end
end

function UI_progress(x, y, w, h, progress, a)
    a = a or 1
    progress = math.max(0, math.min(1, progress or 0))
    local rr = math.floor(h / 2)
    local dark = type(Theme_isDark) == "function" and Theme_isDark()
    if dark then
        UI_roundRect(x, y, w, h, 45, 55, 70, math.floor(255 * a), rr)
    else
        UI_roundRect(x, y, w, h, 226, 232, 240, math.floor(255 * a), rr)
    end
    local fw = math.floor(w * progress)
    if fw > h then
        UI_roundRect(x, y, fw, h, 59, 130, 246, math.floor(255 * a), rr)
    elseif fw > 0 then
        dxDrawRectangle(x, y, fw, h, tocolor(59, 130, 246, math.floor(255 * a)), false)
    end
end

function UI_button(x, y, w, h, label, a, hover, style)
    a = a or 1
    style = style or "dark"
    -- Radio visible (casi pill en botones bajos)
    local rr = math.max(6, math.min(14, math.floor(h * 0.45)))
    local bg
    if style == "accent" or style == "red" then
        bg = hover and { 200, 55, 55 } or { 185, 40, 40 }
    elseif style == "success" then
        bg = hover and { 60, 210, 100 } or { 52, 199, 89 }
    elseif style == "blue" then
        bg = hover and { 50, 120, 245 } or { 37, 99, 235 }
    else
        bg = hover and { 55, 62, 75 } or { 36, 42, 54 }
    end
    UI_roundRect(x, y, w, h, bg[1], bg[2], bg[3], math.floor(255 * a), rr)
    if label and label ~= "" then
        dxDrawText(label, x, y, x + w, y + h, tocolor(255, 255, 255, math.floor(255 * a)), 1,
            (fuentes and fuentes.pequena) or "default", "center", "center", true)
    end
end
