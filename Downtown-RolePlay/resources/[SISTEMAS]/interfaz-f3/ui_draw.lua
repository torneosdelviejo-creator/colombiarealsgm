--[[
    ui_draw.lua — radios sin solapes (MTA DX)
]]

UI = UI or {}
UI.RADIUS = 12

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
    dxDrawRectangle(x + radius, y + radius, w - radius * 2, h - radius * 2, col, false)
    dxDrawRectangle(x + radius, y, w - radius * 2, radius, col, false)
    dxDrawRectangle(x + radius, y + h - radius, w - radius * 2, radius, col, false)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, col, false)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, col, false)
    for i = 0, radius - 1 do
        local dy = radius - i
        local dxv = radius - math.floor(math.sqrt(math.max(0, radius * radius - dy * dy)) + 0.5)
        local ww = radius - dxv
        if ww > 0 then
            dxDrawRectangle(x + dxv, y + i, ww, 1, col, false)
            dxDrawRectangle(x + w - radius, y + i, ww, 1, col, false)
            dxDrawRectangle(x + dxv, y + h - 1 - i, ww, 1, col, false)
            dxDrawRectangle(x + w - radius, y + h - 1 - i, ww, 1, col, false)
        end
    end
end
