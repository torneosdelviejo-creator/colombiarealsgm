--[[
    components.lua — piezas PNG del render API (estilo mrp_garage)
]]

Components = { tex = {}, loaded = false }

local MANIFEST = {
    "panels/bg",
    "panels/content",
    "panels/menu_shell",
    "panels/options_frame",
    "panels/tile",
    "panels/tile_sm",
    "panels/tile_wide",
    "panels/tile_tall",
    "panels/tile_accent",
    "panels/tile_accent_sm",
    "panels/tile_accent_wide",
    "panels/tile_accent_tall",
    "panels/strip",
    "panels/cash",
    "panels/stat_card",
    "panels/row",
    "panels/row_selected",
    "panels/modal",
    "panels/modal_header",
    "panels/context",
    "panels/alert",
    "panels/banner",
    "buttons/btn_primary",
    "buttons/btn_secondary",
    "buttons/btn_green",
    "buttons/btn_yellow",
    "buttons/btn_blue",
    "buttons/btn_orange",
    "buttons/btn_danger",
    "buttons/btn_close",
    "buttons/btn_delete",
    "buttons/btn_delete_hover",
    "inputs/search",
    "inputs/search_focus",
    "inputs/field",
    "widgets/progress_bg",
    "widgets/progress_green",
    "widgets/progress_yellow",
    "widgets/progress_orange",
    "widgets/progress_red",
    "widgets/dot_green",
    "widgets/dot_red",
    "widgets/dot_yellow",
    "widgets/dot_white",
    "icons/ic_users",
    "icons/ic_users_red",
    "icons/ic_car",
    "icons/ic_car_red",
    "icons/ic_logs",
    "icons/ic_ranks",
    "icons/ic_faction",
    "icons/ic_map",
    "icons/ic_clothes",
    "icons/ic_user",
    "icons/ic_search",
    "icons/ic_close",
    "icons/ic_back",
    "icons/ic_dollar",
    "icons/ic_alert",
    "icons/ic_info",
    "icons/ic_exit",
    "icons/ic_check",
    "icons/ic_plus",
    "icons/ic_trash",
    "icons/ic_refresh",
    "icons/ic_key",
    "icons/ic_trophy",
}

local STYLE_BTN = {
    primary = "buttons/btn_primary",
    secondary = "buttons/btn_secondary",
    green = "buttons/btn_green",
    yellow = "buttons/btn_yellow",
    blue = "buttons/btn_blue",
    orange = "buttons/btn_orange",
    danger = "buttons/btn_danger",
}

local STYLE_FALLBACK = {
    primary = { 58, 24, 34 },
    secondary = { 23, 27, 34 },
    green = { 20, 36, 28 },
    yellow = { 36, 28, 18 },
    blue = { 22, 30, 42 },
    orange = { 38, 24, 18 },
    danger = { 42, 20, 26 },
}

function Components_cargar()
    for _, key in ipairs(MANIFEST) do
        local path = "img/components/" .. key .. ".png"
        if isElement(Components.tex[key]) then destroyElement(Components.tex[key]) end
        local tex = dxCreateTexture(path, "argb", true, "clamp")
        if not tex then tex = dxCreateTexture(path, "dxt5") end
        if tex then Components.tex[key] = tex end
    end
    Components.loaded = true
end

function Components_destroy()
    for k, tex in pairs(Components.tex) do
        if isElement(tex) then destroyElement(tex) end
        Components.tex[k] = nil
    end
    Components.loaded = false
end

function Components_get(key)
    return Components.tex[key]
end

function Components_plate(key, x, y, w, h, a)
    return Components_draw(key, x, y, w, h, a)
end

function Components_draw(key, x, y, w, h, a, r, g, b)
    a = a or 1
    r, g, b = r or 255, g or 255, b or 255
    local tex = Components.tex[key]
    if isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(r, g, b, math.floor(255 * a)), false)
        return true
    end
    return false
end

local function drawChamfer(tex, x, y, w, h, color)
    local tw, th = dxGetMaterialSize(tex)
    if not tw or tw < 8 or not th or th < 4 then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, false)
        return
    end
    local srcCut = math.floor(th * 0.2 + 0.5)
    local cap = math.max(4, math.floor(h * (srcCut / th) + 0.5))
    if cap > w - 4 then cap = math.max(2, math.floor(w * 0.2)) end
    local body = w - cap
    dxDrawImageSection(x, y, body, h, 0, 0, tw - srcCut, th, tex, 0, 0, 0, color, false)
    dxDrawImageSection(x + body, y, cap, h, tw - srcCut, 0, srcCut, th, tex, 0, 0, 0, color, false)
end

function Components_button(style, x, y, w, h, label, a, hover, font)
    a = a or 1
    x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)
    local key = STYLE_BTN.danger
    local tex = Components.tex[key]
    if isElement(tex) then
        local tint = tocolor(255, 255, 255, math.floor(255 * a))
        drawChamfer(tex, x, y, w, h, tint)
        if hover then
            dxSetBlendMode("add")
            drawChamfer(tex, x, y, w, h, tocolor(255, 255, 255, math.floor(22 * a)))
            dxSetBlendMode("blend")
        end
    else
        local bg = STYLE_FALLBACK.danger
        local r, g, b = bg[1], bg[2], bg[3]
        if hover then
            r = math.min(255, r + 22)
            g = math.min(255, g + 22)
            b = math.min(255, b + 22)
        end
        dxDrawRectangle(x, y, w, h, tocolor(r, g, b, math.floor(255 * a)), false)
    end
    if label and label ~= "" then
        dxDrawText(label, x, y, x + w, y + h, tocolor(255, 255, 255, math.floor(255 * a)), 1,
            font or "default-bold", "center", "center", true)
    end
end

function Components_deleteBtn(x, y, size, a, hover)
    a = a or 1
    size = size or 32
    local key = hover and "buttons/btn_delete_hover" or "buttons/btn_delete"
    if Components_draw(key, x, y, size, size, a) then
        return true
    end
    if type(UI_roundRect) == "function" then
        UI_roundRect(x, y, size, size, 220, 38, 38, math.floor(255 * a), 10)
    else
        dxDrawRectangle(x, y, size, size, tocolor(220, 38, 38, math.floor(255 * a)), false)
    end
    return false
end

function Components_row(x, y, w, h, a, selected, hover)
    a = a or 1
    local key = selected and "panels/row_selected" or "panels/row"
    if not Components_draw(key, x, y, w, h, a) then
        local bg = selected and { 26, 18, 20 } or { 20, 24, 31 }
        if hover and not selected then bg = { 36, 42, 52 } end
        if type(UI_roundRect) == "function" then
            UI_roundRect(x, y, w, h, bg[1], bg[2], bg[3], math.floor(255 * a), 8)
        else
            dxDrawRectangle(x, y, w, h, tocolor(bg[1], bg[2], bg[3], math.floor(255 * a)), false)
        end
    elseif hover and not selected then
        dxDrawRectangle(x, y, w, h, tocolor(255, 255, 255, math.floor(18 * a)), false)
    end
end

function Components_progress(x, y, w, h, pct, a)
    a = a or 1
    pct = math.max(0, math.min(100, tonumber(pct) or 0))
    Components_draw("widgets/progress_bg", x, y, w, h, a)
    if pct <= 0 then return end
    local fill = "widgets/progress_green"
    if pct < 25 then fill = "widgets/progress_red"
    elseif pct < 50 then fill = "widgets/progress_orange"
    elseif pct < 80 then fill = "widgets/progress_yellow" end
    local fw = math.max(2, math.floor(w * pct / 100 + 0.5))
    local tex = Components.tex[fill]
    if isElement(tex) then
        -- recorta desde la izquierda (no aplasta el PNG a 2px)
        local tw, th = dxGetMaterialSize(tex)
        if tw and tw > 0 then
            local srcW = math.max(1, math.floor(tw * pct / 100 + 0.5))
            dxDrawImageSection(x, y, fw, h, 0, 0, srcW, th, tex, 0, 0, 0, tocolor(255, 255, 255, math.floor(255 * a)), false)
            return
        end
        Components_draw(fill, x, y, fw, h, a)
    elseif type(UI_roundRect) == "function" then
        local rgb = { 34, 197, 94 }
        if pct < 25 then rgb = { 239, 68, 68 }
        elseif pct < 50 then rgb = { 249, 115, 22 }
        elseif pct < 80 then rgb = { 234, 179, 8 } end
        UI_roundRect(x, y, fw, h, rgb[1], rgb[2], rgb[3], math.floor(255 * a), math.floor(h / 2))
    else
        dxDrawRectangle(x, y, fw, h, tocolor(34, 197, 94, math.floor(255 * a)), false)
    end
end

--- Circulo tintable (usa dot blanco o fallback roundRect)
function Components_circle(x, y, size, r, g, b, a)
    a = a or 1
    size = size or 20
    r, g, b = r or 255, g or 255, b or 255
    if Components_draw("widgets/dot_white", x, y, size, size, a, r, g, b) then
        return true
    end
    -- fallback: pill/circulo via roundRect
    if type(UI_roundRect) == "function" then
        UI_roundRect(x, y, size, size, r, g, b, math.floor(255 * a), math.floor(size / 2))
        return true
    end
    dxDrawRectangle(x, y, size, size, tocolor(r, g, b, math.floor(255 * a)), false)
    return false
end

addEventHandler("onClientResourceStop", resourceRoot, Components_destroy)
