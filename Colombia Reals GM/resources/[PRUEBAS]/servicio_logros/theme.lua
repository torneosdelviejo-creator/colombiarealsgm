--[[
    theme.lua — tema claro / oscuro (persistente en cliente)
    Uso:
      Theme_isDark()
      Theme_toggle()
      Theme_c("ink") -> {r,g,b}
      Theme_tocolor("ink", alpha01)
      Theme_asset("chrome/frame_app") -> key con _dark si aplica
]]

Theme = {
    mode = "dark", -- default noche
    hitToggle = nil,
}

local FILE = "@tablet_theme.txt"

local PALETTE = {
    light = {
        screen = { 242, 244, 247 },
        ink = { 20, 28, 40 },
        muted = { 120, 130, 145 },
        card = { 255, 255, 255 },
        row = { 255, 255, 255 },
        title = { 15, 23, 32 },
        hint = { 120, 130, 145 },
        statusInk = { 28, 32, 40 },
        statusInkHome = { 255, 255, 255 },
        btn = { 36, 42, 54 },
        accent = { 185, 40, 40 },
        link = { 37, 99, 235 },
        linkHover = { 185, 28, 28 },
        name = { 30, 41, 59 },
        plate = { 100, 116, 139 },
        streak = { 180, 120, 40 },
        hours = { 30, 64, 120 },
        rank = { 100, 116, 139 },
        sep = { 0, 0, 0 },
        homeLabel = { 255, 255, 255 },
        widgetLabel = { 100, 110, 125 },
        widgetSub = { 55, 65, 80 },
    },
    dark = {
        screen = { 18, 21, 28 },
        ink = { 226, 232, 240 },
        muted = { 148, 163, 184 },
        card = { 28, 34, 48 },
        row = { 28, 34, 48 },
        title = { 241, 245, 249 },
        hint = { 148, 163, 184 },
        statusInk = { 226, 232, 240 },
        statusInkHome = { 226, 232, 240 },
        btn = { 36, 42, 54 },
        accent = { 220, 55, 55 },
        link = { 96, 165, 250 },
        linkHover = { 248, 113, 113 },
        name = { 241, 245, 249 },
        plate = { 148, 163, 184 },
        streak = { 251, 191, 36 },
        hours = { 147, 197, 253 },
        rank = { 203, 213, 225 },
        sep = { 255, 255, 255 },
        homeLabel = { 226, 232, 240 },
        widgetLabel = { 148, 163, 184 },
        widgetSub = { 203, 213, 225 },
    },
}

-- assets que tienen variante _dark
local DARK_ASSETS = {
    ["chrome/frame_app"] = "chrome/frame_app_dark",
    ["chrome/frame_home"] = "chrome/frame_home_dark",
    ["chrome/wallpaper"] = "chrome/wallpaper_dark",
    ["panels/row"] = "panels/row_dark",
    ["panels/row_top"] = "panels/row_top_dark",
    ["panels/card"] = "panels/card_dark_ui",
    ["panels/service_card"] = "panels/service_card_dark",
    ["panels/panel_dark"] = "panels/panel_side_dark",
    ["inputs/search"] = "inputs/search_dark",
    ["inputs/input"] = "inputs/input_dark",
    ["inputs/input_focus"] = "inputs/input_focus_dark",
    ["widgets/widget_duty"] = "widgets/widget_duty_dark",
    ["widgets/widget_prestige"] = "widgets/widget_prestige_dark",
    ["widgets/badge"] = "widgets/badge_dark",
}

local function loadSaved()
    if fileExists(FILE) then
        local f = fileOpen(FILE, true)
        if f then
            local size = fileGetSize(f) or 0
            local data = size > 0 and fileRead(f, size) or ""
            fileClose(f)
            data = tostring(data or ""):gsub("%s+", "")
            if data == "light" or data == "dark" then
                Theme.mode = data
            end
        end
    end
end

local function save()
    if fileExists(FILE) then fileDelete(FILE) end
    local f = fileCreate(FILE)
    if f then
        fileWrite(f, Theme.mode)
        fileClose(f)
    end
end

function Theme_init()
    loadSaved()
end

function Theme_isDark()
    return Theme.mode == "dark"
end

function Theme_mode()
    return Theme.mode
end

function Theme_set(mode)
    if mode ~= "light" and mode ~= "dark" then return end
    Theme.mode = mode
    save()
end

function Theme_toggle()
    Theme_set(Theme_isDark() and "light" or "dark")
    return Theme.mode
end

function Theme_c(key)
    local pal = PALETTE[Theme.mode] or PALETTE.dark
    return pal[key] or pal.ink
end

function Theme_tocolor(key, a)
    a = a or 1
    local c = Theme_c(key)
    return tocolor(c[1], c[2], c[3], math.floor(255 * math.max(0, math.min(1, a))))
end

--- Resuelve key de componente según tema
function Theme_asset(key)
    if Theme_isDark() and DARK_ASSETS[key] then
        return DARK_ASSETS[key]
    end
    return key
end

function Theme_draw(key, x, y, w, h, a, r, g, b)
    return Components_draw(Theme_asset(key), x, y, w, h, a, r, g, b)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    Theme_init()
end)
