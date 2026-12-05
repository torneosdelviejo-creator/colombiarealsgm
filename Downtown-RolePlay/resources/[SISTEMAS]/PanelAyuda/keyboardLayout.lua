--[[
    Layout QWERTY para la sección Atajos.
    w = ancho en unidades; spacer = hueco horizontal.
]]

local KEY_ROWS = {
    {
        { id = "escape", label = "Esc", w = 1.3 },
        { spacer = 0.45 },
        { id = "f1", label = "F1" },
        { id = "f2", label = "F2" },
        { id = "f3", label = "F3" },
        { id = "f4", label = "F4" },
        { id = "f5", label = "F5" },
        { id = "f6", label = "F6" },
        { id = "f7", label = "F7" },
        { id = "f8", label = "F8" },
        { id = "f9", label = "F9" },
        { id = "f10", label = "F10" },
        { id = "f11", label = "F11" },
        { id = "f12", label = "F12" },
    },
    {
        { id = "grave", label = "`" },
        { id = "1", label = "1" },
        { id = "2", label = "2" },
        { id = "3", label = "3" },
        { id = "4", label = "4" },
        { id = "5", label = "5" },
        { id = "6", label = "6" },
        { id = "7", label = "7" },
        { id = "8", label = "8" },
        { id = "9", label = "9" },
        { id = "0", label = "0" },
        { id = "minus", label = "-" },
        { id = "equals", label = "=" },
        { id = "backspace", label = "Bksp", w = 1.9 },
    },
    {
        { id = "tab", label = "Tab", w = 1.45 },
        { id = "q", label = "Q" },
        { id = "w", label = "W" },
        { id = "e", label = "E" },
        { id = "r", label = "R" },
        { id = "t", label = "T" },
        { id = "y", label = "Y" },
        { id = "u", label = "U" },
        { id = "i", label = "I" },
        { id = "o", label = "O" },
        { id = "p", label = "P" },
        { id = "lbracket", label = "[" },
        { id = "rbracket", label = "]" },
        { id = "backslash", label = "\\", w = 1.35 },
    },
    {
        { id = "capslock", label = "Caps", w = 1.7 },
        { id = "a", label = "A" },
        { id = "s", label = "S" },
        { id = "d", label = "D" },
        { id = "f", label = "F" },
        { id = "g", label = "G" },
        { id = "h", label = "H" },
        { id = "j", label = "J" },
        { id = "k", label = "K" },
        { id = "l", label = "L" },
        { id = "semicolon", label = ";" },
        { id = "quote", label = "'" },
        { id = "enter", label = "Enter", w = 2.15 },
    },
    {
        { id = "lshift", label = "Shift", w = 2.2 },
        { id = "z", label = "Z" },
        { id = "x", label = "X" },
        { id = "c", label = "C" },
        { id = "v", label = "V" },
        { id = "b", label = "B" },
        { id = "n", label = "N" },
        { id = "m", label = "M" },
        { id = "comma", label = "," },
        { id = "period", label = "." },
        { id = "slash", label = "/" },
        { id = "rshift", label = "Shift", w = 2.7 },
    },
    {
        { id = "lctrl", label = "Ctrl", w = 1.25 },
        { id = "lwin", label = "Win", w = 1.25 },
        { id = "lalt", label = "Alt", w = 1.25 },
        { id = "space", label = "", w = 6.2 },
        { id = "ralt", label = "Alt", w = 1.25 },
        { id = "rwin", label = "Win", w = 1.25 },
        { id = "menu", label = "Menu", w = 1.25 },
        { id = "rctrl", label = "Ctrl", w = 1.25 },
    },
}

local KEY_GAP_RATIO = 0.1
local KEY_H_RATIO = 1

local function rowWidth(row)
    local total = 0
    for _, key in ipairs(row) do
        if key.spacer then
            total = total + key.spacer
        else
            total = total + (key.w or 1)
        end
    end
    local gaps = #row - 1
    return total + gaps * KEY_GAP_RATIO
end

local function maxRowWidth()
    local maxW = 0
    for _, row in ipairs(KEY_ROWS) do
        maxW = math.max(maxW, rowWidth(row))
    end
    return maxW
end

local LAYOUT_W = maxRowWidth()
local LAYOUT_H = #KEY_ROWS * KEY_H_RATIO + (#KEY_ROWS - 1) * KEY_GAP_RATIO

function KeyboardLayout_normalizeKeyId(key)
    if not key or key == "" then
        return nil
    end
    return key:lower():gsub("%s+", "")
end

function KeyboardLayout_buildBindingMap(teclas)
    local map = {}
    for _, item in ipairs(teclas or {}) do
        local keyStr = item.key or ""
        for part in keyStr:gmatch("[^/]+") do
            local id = KeyboardLayout_normalizeKeyId(part)
            if id then
                map[id] = item
            end
        end
    end
    return map
end

function KeyboardLayout_compute(areaX, areaY, areaW, areaH, scaleFactor)
    scaleFactor = scaleFactor or 0.8
    local targetW = areaW * scaleFactor
    local targetH = areaH * scaleFactor
    local unit = math.min(targetW / LAYOUT_W, targetH / LAYOUT_H)
    local gap = unit * KEY_GAP_RATIO
    local keyH = unit * KEY_H_RATIO

    local drawW = 0
    for _, row in ipairs(KEY_ROWS) do
        local rw = rowWidth(row) * unit + (#row - 1) * gap
        if rw > drawW then
            drawW = rw
        end
    end

    local drawH = #KEY_ROWS * keyH + (#KEY_ROWS - 1) * gap
    local startX = areaX + (areaW - drawW) / 2
    local startY = areaY

    local keys = {}
    local y = startY

    for _, row in ipairs(KEY_ROWS) do
        local rowUnitW = rowWidth(row)
        local rowPixelW = rowUnitW * unit + (#row - 1) * gap
        local x = startX + (drawW - rowPixelW) / 2

        for _, key in ipairs(row) do
            if key.spacer then
                x = x + key.spacer * unit + gap
            else
                local kw = (key.w or 1) * unit
                keys[#keys + 1] = {
                    id = key.id,
                    label = key.label,
                    x = x,
                    y = y,
                    w = kw,
                    h = keyH,
                }
                x = x + kw + gap
            end
        end
        y = y + keyH + gap
    end

    return keys
end
