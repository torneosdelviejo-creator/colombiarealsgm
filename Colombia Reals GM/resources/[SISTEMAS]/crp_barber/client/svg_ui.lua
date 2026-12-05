--[[
  UI vectorial alineada con crp_clotheshop: misma paleta y plantilla SVG redondeada.
]]

--- Namespace propio (no reutilizar un `BUI` global de otro recurso).
BarberBUI = {
    colors = {
    primary = {255, 26, 26},
    primaryDark = {179, 0, 0},
    accentGlow = {255, 59, 59},
    background = {11, 11, 13},
    surface = {21, 23, 28},
    card = {30, 33, 40},
    border = {43, 47, 56},
    textPrimary = {255, 255, 255},
    textSecondary = {184, 189, 199},
    success = {34, 197, 94},
    warning = {245, 158, 11},
    danger = {239, 68, 68},
    },
    UR = {
    panel = 16,
    inner = 12,
    ctrl = 12,
    btn = 11,
    btnSm = 9,
    slot = 10,
    row = 8,
    mini = 8,
    accentH = 3,
    },
}

--- Opcional: alinear con Config.Menu_Color del shared (si existe).
function BarberBUI.applyMenuColorFromConfig()
    local M = type(Config) == "table" and Config.Menu_Color
    if type(M) ~= "table" then
        return
    end
    local function rgb(key, dst)
        local v = M[key]
        if type(v) == "table" and v[1] and v[2] and v[3] then
            BarberBUI.colors[dst] = {tonumber(v[1]) or 0, tonumber(v[2]) or 0, tonumber(v[3]) or 0}
        end
    end
    rgb("Primary", "primary")
    rgb("Secondary", "textSecondary")
    rgb("Background", "background")
    rgb("Value_Box", "card")
    rgb("Icon_Border", "border")
    rgb("Hair_Text", "textPrimary")
end

local barberSvgTextCache = {}
local svgsBarberRounded = {}
local barberIconSvgElements = {}

local function barberDataPath(rel)
    if type(rel) ~= "string" then
        return rel
    end
    if rel:sub(1, 1) == ":" then
        return rel
    end
    local rn = getResourceName(getThisResource())
    if rn and #rn > 0 then
        return ":" .. rn .. "/" .. rel
    end
    return rel
end

function BarberBUI.rgba(c, a)
    if type(c) == "number" then
        return c
    end
    if type(c) ~= "table" then
        return tocolor(255, 255, 255, a or 255)
    end
    return tocolor(c[1], c[2], c[3], a or 255)
end

local function readBarberSvgFile(relPath)
    if barberSvgTextCache[relPath] ~= nil then
        return barberSvgTextCache[relPath]
    end
    local fh = fileOpen(barberDataPath(relPath), true)
    if not fh then
        barberSvgTextCache[relPath] = false
        return false
    end
    local data = fileRead(fh, fileGetSize(fh))
    fileClose(fh)
    barberSvgTextCache[relPath] = data
    return data
end

local function getRoundedRectSvgMarkup(wf, hf, rx)
    local raw = readBarberSvgFile("files/images/ui/shop_rounded_rect_template.svg")
    if raw and type(raw) == "string" then
        return raw
            :gsub("__W__", tostring(wf))
            :gsub("__H__", tostring(hf))
            :gsub("__R__", tostring(rx))
    end
    return string.format(
        [[<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 %s %s" fill="none"><rect width="%s" height="%s" rx="%s" fill="#FFFFFF"/></svg>]],
        wf, hf, wf, hf, wf, hf, rx
    )
end

local function svgRoundedRectKey(w, h, radius)
    local wf = math.max(1, math.floor(w + 0.5))
    local hf = math.max(1, math.floor(h + 0.5))
    local rx = math.min(radius, wf / 2, hf / 2)
    rx = math.max(0, math.floor(rx * 100 + 0.5) / 100)
    return wf, hf, rx
end

function BarberBUI.drawRoundedRect(x, y, w, h, radius, color, post)
    local wf, hf, rx = svgRoundedRectKey(w, h, radius or 0)
    if rx < 0.5 then
        return dxDrawRectangle(x, y, w, h, color)
    end
    if not svgsBarberRounded[rx] then
        svgsBarberRounded[rx] = {}
    end
    if not svgsBarberRounded[rx][wf] then
        svgsBarberRounded[rx][wf] = {}
    end
    if not svgsBarberRounded[rx][wf][hf] then
        local markup = getRoundedRectSvgMarkup(wf, hf, rx)
        svgsBarberRounded[rx][wf][hf] = svgCreate(wf, hf, markup)
    end
    local tex = svgsBarberRounded[rx][wf][hf]
    if tex then
        return dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, post or false)
    end
end

function BarberBUI.drawRoundedFrame(x, y, w, h, radius, borderW, borderColor, fillColor, post)
    borderW = borderW or 1
    BarberBUI.drawRoundedRect(x, y, w, h, radius, borderColor, post)
    local innerR = math.max(0, radius - borderW * 0.75)
    BarberBUI.drawRoundedRect(x + borderW, y + borderW, w - borderW * 2, h - borderW * 2, innerR, fillColor, post)
end

function BarberBUI.drawGlow(x, y, w, h, color, intensity)
    intensity = intensity or 0.28
    for i = 3, 1, -1 do
        local alpha = math.floor(255 * intensity * (1 - i / 4))
        local off = i * 2
        BarberBUI.drawRoundedRect(
            x - off,
            y - off,
            w + off * 2,
            h + off * 2,
            BarberBUI.UR.btn + i * 2,
            BarberBUI.rgba(color, alpha)
        )
    end
end

function BarberBUI.drawIcon(iconName, x, y, size, color, post)
    if type(svgCreate) ~= "function" then
        return false
    end
    local rel = "files/images/ui/shop_icon_" .. iconName .. ".svg"
    local raw = readBarberSvgFile(rel)
    if not raw or raw == false then
        return false
    end
    if not barberIconSvgElements[iconName] then
        barberIconSvgElements[iconName] = svgCreate(64, 64, raw)
    end
    local el = barberIconSvgElements[iconName]
    if not el or not isElement(el) then
        return false
    end
    dxDrawImage(x, y, size, size, el, 0, 0, 0, color, post or false)
    return true
end

function BarberBUI.destroy()
    if svgsBarberRounded then
        for _, byW in pairs(svgsBarberRounded) do
            for _, byH in pairs(byW) do
                for _, svg in pairs(byH) do
                    if svg and isElement(svg) then
                        destroyElement(svg)
                    end
                end
            end
        end
    end
    svgsBarberRounded = {}
    if barberIconSvgElements then
        for _, el in pairs(barberIconSvgElements) do
            if el and isElement(el) then
                destroyElement(el)
            end
        end
    end
    barberIconSvgElements = {}
    barberSvgTextCache = {}
end
