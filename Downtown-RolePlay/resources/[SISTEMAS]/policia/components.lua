--[[
    components.lua — piezas UI (dxDrawImage + texto DX)
]]

local dxCreateTexture = function(path, ...)
    return _G.dxCreateTexture(PoliFile(path), ...)
end
local dxDrawImage = function(x, y, w, h, src, ...)
    if type(src) == "string" then src = PoliFile(src) end
    return _G.dxDrawImage(x, y, w, h, src, ...)
end

Components = {
    tex = {},
    loaded = false,
}

local MANIFEST = {
    "chrome/bezel",
    "chrome/frame_app",
    "chrome/frame_app_dark",
    "chrome/frame_home",
    "chrome/frame_home_dark",
    "chrome/wallpaper",
    "chrome/wallpaper_dark",
    "chrome/veil",
    "chrome/dock",
    "chrome/status_bar",
    "chrome/app_header",
    "chrome/home_indicator",
    "chrome/screen_mask",
    "panels/panel_glass",
    "panels/panel_dark",
    "panels/panel_side_dark",
    "panels/card",
    "panels/card_dark",
    "panels/card_dark_ui",
    "panels/row",
    "panels/row_accent",
    "panels/row_top",
    "panels/row_dark",
    "panels/row_top_dark",
    "panels/modal",
    "panels/service_card",
    "panels/service_card_dark",
    "buttons/btn_accent",
    "buttons/btn_primary",
    "buttons/btn_secondary",
    "buttons/btn_success",
    "buttons/btn_blue",
    "buttons/btn_pill",
    "buttons/btn_nav",
    "buttons/btn_nav_prev",
    "buttons/btn_nav_next",
    "inputs/input",
    "inputs/input_dark",
    "inputs/input_focus",
    "inputs/input_focus_dark",
    "inputs/search",
    "inputs/search_dark",
    "widgets/widget_duty",
    "widgets/widget_duty_dark",
    "widgets/widget_prestige",
    "widgets/widget_prestige_dark",
    "widgets/progress_bg",
    "widgets/progress_fill",
    "widgets/badge",
    "widgets/badge_dark",
    "widgets/dot_duty",
    "widgets/dot_online",
    "widgets/dot_offline",
    "icons/app_logros",
    "icons/app_servicios",
    "icons/app_plantilla",
    "icons/app_perfil",
    "icons/app_ordenes",
    "icons/app_multas",
    "icons/app_arrestos",
    "icons/app_licencias",
    "icons/ic_back",
    "icons/ic_close",
    "icons/ic_search",
    "icons/ic_check",
    "icons/ic_wifi",
    "icons/ic_battery",
    "icons/ic_chevron_left",
    "icons/ic_chevron_right",
    "icons/ic_moon",
    "icons/ic_sun",
}

local STYLE_KEYS = {
    accent = "buttons/btn_accent",
    red = "buttons/btn_accent",
    primary = "buttons/btn_primary",
    dark = "buttons/btn_primary",
    secondary = "buttons/btn_secondary",
    success = "buttons/btn_success",
    blue = "buttons/btn_blue",
    pill = "buttons/btn_pill",
    nav = "buttons/btn_nav",
}

function Components_cargar()
    for _, key in ipairs(MANIFEST) do
        local path = "img/components/" .. key .. ".png"
        if isElement(Components.tex[key]) then
            destroyElement(Components.tex[key])
        end
        local tex = dxCreateTexture(path, "argb", true, "clamp")
        if not tex then
            tex = dxCreateTexture(path, "dxt5")
        end
        if tex then
            Components.tex[key] = tex
        end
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

function Components_draw(key, x, y, w, h, a, r, g, b)
    a = a or 1
    r, g, b = r or 255, g or 255, b or 255
    if type(Theme_asset) == "function" then
        key = Theme_asset(key)
    end
    local tex = Components.tex[key]
    if isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(r, g, b, math.floor(255 * a)), false)
        return true
    end
    return false
end

function Components_button(style, x, y, w, h, label, a, hover)
    a = a or 1
    if hover then a = math.min(1, a * 1.06) end
    local key = STYLE_KEYS[style] or STYLE_KEYS.dark
    if not Components_draw(key, x, y, w, h, a) then
        if type(UI_button) == "function" then
            UI_button(x, y, w, h, label, a, hover, style)
            return true
        end
        dxDrawRectangle(x, y, w, h, tocolor(36, 42, 54, math.floor(230 * a)), false)
    end
    if label and label ~= "" then
        local ink = (style == "secondary") and tocolor(30, 40, 55, math.floor(255 * a)) or tocolor(255, 255, 255, math.floor(255 * a))
        dxDrawText(label, x, y, x + w, y + h, ink, 1,
            (fuentes and fuentes.pequena) or "default", "center", "center", true)
    end
    return true
end

function Components_navBtn(dir, x, y, w, h, a, hover, enabled)
    a = a or 1
    enabled = enabled ~= false
    local mul = enabled and (hover and 1 or 0.92) or 0.35
    local key = (dir == "next") and "buttons/btn_nav_next" or "buttons/btn_nav_prev"
    return Components_draw(key, x, y, w, h, a * mul)
end

function Components_input(x, y, w, h, text, placeholder, focused, a)
    a = a or 1
    local key = focused and "inputs/input_focus" or "inputs/search"
    if not Components_draw(key, x, y, w, h, a) then
        if not Components_draw(focused and "inputs/input_focus" or "inputs/input", x, y, w, h, a) then
            local bg = (type(Theme_isDark) == "function" and Theme_isDark()) and { 28, 34, 48 } or { 255, 255, 255 }
            if type(UI_roundRect) == "function" then
                UI_roundRect(x, y, w, h, bg[1], bg[2], bg[3], math.floor(255 * a), math.floor(h / 2))
            else
                dxDrawRectangle(x, y, w, h, tocolor(bg[1], bg[2], bg[3], math.floor(245 * a)), false)
            end
        end
    end
    local shown = (text and text ~= "") and text or (placeholder or "")
    local has = text and text ~= ""
    local inkCol
    if type(Theme_tocolor) == "function" then
        inkCol = Theme_tocolor(has and "ink" or "muted", a)
    else
        inkCol = has and tocolor(20, 28, 40, math.floor(255 * a)) or tocolor(120, 130, 145, math.floor(220 * a))
    end
    dxDrawText(shown, x + 14 * (escaladoX or 1), y, x + w - 14 * (escaladoX or 1), y + h, inkCol, 1,
        (fuentes and fuentes.cuerpo) or "default", "left", "center", true)
end

function Components_getThemed(key)
    if type(Theme_asset) == "function" then
        key = Theme_asset(key)
    end
    return Components.tex[key]
end

function Components_row(x, y, w, h, selected, a)
    a = a or 1
    local key = selected and "panels/row_accent" or "panels/row"
    if Components_draw(key, x, y, w, h, a) then return true end
    if type(UI_card) == "function" then
        UI_card(x, y, w, h, a, 12, selected)
        return true
    end
    return false
end

function Components_card(x, y, w, h, a)
    a = a or 1
    if Components_draw("panels/card", x, y, w, h, a) then return true end
    if Components_draw("panels/service_card", x, y, w, h, a) then return true end
    if type(UI_card) == "function" then
        UI_card(x, y, w, h, a, 16)
        return true
    end
    return false
end

function Components_progress(x, y, w, h, progress, a)
    a = a or 1
    progress = math.max(0, math.min(1, progress or 0))
    Components_draw("widgets/progress_bg", x, y, w, h, a)
    if progress > 0.01 then
        Components_draw("widgets/progress_fill", x, y, w * progress, h, a)
    end
end

function Components_appIcon(name, x, y, size, a)
    return Components_draw("icons/app_" .. name, x, y, size, size, a or 1)
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    Components_destroy()
end)
