--[[
    components.lua — piezas PNG del render API
]]

Components = { tex = {}, loaded = false }

local MANIFEST = {
    "panels/bg",
    "panels/sidebar",
    "panels/stat_card",
    "panels/vehicle_card",
    "panels/vehicle_card_selected",
    "panels/nav_item",
    "panels/nav_item_active",
    "panels/tip",
    "panels/badge",
    "panels/badge_blue",
    "panels/badge_gray",
    "panels/star_badge",
    "buttons/btn_primary",
    "buttons/btn_secondary",
    "buttons/btn_close",
    "inputs/search",
    "inputs/search_focus",
    "widgets/progress_bg",
    "widgets/progress_green",
    "widgets/progress_yellow",
    "widgets/progress_red",
    "widgets/count_badge",
    "icons/ic_garage",
    "icons/ic_search",
    "icons/ic_close",
    "icons/ic_car",
    "icons/ic_car_green",
    "icons/ic_key",
    "icons/ic_lock",
    "icons/ic_bike",
    "icons/ic_truck",
    "icons/ic_ship",
    "icons/ic_plane",
    "icons/ic_grid",
    "icons/ic_map_pin",
    "icons/ic_share",
    "icons/ic_dollar",
    "icons/ic_exit",
    "icons/ic_info",
    "icons/ic_star",
    "icons/ic_building",
    "icons/ic_wrench",
}

function Components_cargar()
    for _, key in ipairs(MANIFEST) do
        local path = "modules/mrp_garage/img/components/" .. key .. ".png"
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

function Components_button(style, x, y, w, h, label, a, hover)
    a = a or 1
    if hover then a = math.min(1, a * 1.06) end
    local key = (style == "primary") and "buttons/btn_primary" or "buttons/btn_secondary"
    if not Components_draw(key, x, y, w, h, a) then
        local bg = (style == "primary") and { 225, 29, 46 } or { 28, 34, 43 }
        if type(UI_roundRect) == "function" then
            UI_roundRect(x, y, w, h, bg[1], bg[2], bg[3], math.floor(255 * a), 12)
        else
            dxDrawRectangle(x, y, w, h, tocolor(bg[1], bg[2], bg[3], math.floor(255 * a)), false)
        end
    end
    if label and label ~= "" then
        dxDrawText(label, x, y, x + w, y + h, tocolor(255, 255, 255, math.floor(255 * a)), 1,
            (fuentes and fuentes.pestana) or "default-bold", "center", "center", true)
    end
end

addEventHandler("onClientResourceStop", resourceRoot, Components_destroy)
