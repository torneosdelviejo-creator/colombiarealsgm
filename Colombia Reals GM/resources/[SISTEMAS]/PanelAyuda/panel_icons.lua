--[[ Iconos de menú lateral — PNG (API) con fallback SVG Font Awesome ]]

PanelMenuIcons = {}

local MENU_ICON_SIZE = 40

local function buildSvg(viewBox, pathD)
    return string.format(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" width="%d" height="%d"><path fill="#ffffff" d="%s"/></svg>',
        viewBox, MENU_ICON_SIZE, MENU_ICON_SIZE, pathD
    )
end

-- PNG generados con la herramienta local (/api/render + lucide)
local ICON_PNG = {
    graficos = "assets/UI/icon_graficos.png",
    radar = "assets/UI/icon_radar.png",
    miras = "assets/UI/icon_miras.png",
    inventario = "assets/UI/icon_inventario.png",
}

local ICON_DEFS = {
    comunidad = {
        viewBox = "0 0 640 512",
        path = "M144 0a80 80 0 1 1 0 160A80 80 0 1 1 144 0zM512 0a80 80 0 1 1 0 160A80 80 0 1 1 512 0zM0 298.7C0 239.8 47.8 192 106.7 192h42.7c15.9 0 31 3.5 44.6 9.7c-1.3 7.2-1.9 14.7-1.9 22.3c0 38.2 16.8 72.5 43.3 96c-.2 0-.4 0-.7 0H21.3C9.6 320 0 310.4 0 298.7zM405.3 320c-.2 0-.4 0-.7 0c26.6-23.5 43.3-57.8 43.3-96c0-7.6-.7-15-1.9-22.3c13.6-6.3 28.7-9.7 44.6-9.7h42.7C592.2 192 640 239.8 640 298.7c0 11.8-9.6 21.3-21.3 21.3H405.3zM224 224a96 96 0 1 1 192 0 96 96 0 1 1 -192 0zM128 485.3C128 411.7 187.7 352 261.3 352H378.7C452.3 352 512 411.7 512 485.3c0 14.7-11.9 26.7-26.7 26.7H154.7c-14.7 0-26.7-11.9-26.7-26.7z",
    },
    -- fallbacks SVG si falta el PNG
    graficos = {
        viewBox = "0 0 512 512",
        path = "M0 416c0 17.7 14.3 32 32 32h32c17.7 0 32-14.3 32-32V352H0v64zm512-64H448v64c0 17.7 14.3 32 32 32h32c17.7 0 32-14.3 32-32V352zM416 96c0-17.7-14.3-32-32-32H352c-17.7 0-32 14.3-32 32v64h96V96zM32 256c-17.7 0-32 14.3-32 32v64c0 17.7 14.3 32 32 32h32c17.7 0 32-14.3 32-32V288H32zm512 0H448v64c0 17.7 14.3 32 32 32h32c17.7 0 32-14.3 32-32V288zM288 352V288H224v64H96v32c0 17.7 14.3 32 32 32h256c17.7 0 32-14.3 32-32V352H288zM224 96V32c0-17.7-14.3-32-32-32H160c-17.7 0-32 14.3-32 32v64H224z",
    },
    radar = {
        viewBox = "0 0 576 512",
        path = "M408 120c0 54.6-73.1 151.9-105.2 192c-7.7 9.6-22 9.6-29.6 0C241.1 271.9 168 174.6 168 120C168 53.7 221.7 0 288 0s120 53.7 120 120zm8 168.2c-2.5 3.1-5.9 4.8-9.5 4.8s-7-1.7-9.5-4.8C359.5 265.8 304 178.6 304 120c0-26.5 21.5-48 48-48s48 21.5 48 48c0 58.6-55.5 145.8-72 168.2zM496 512H80c-8.8 0-16-7.2-16-16V416c0-8.8 7.2-16 16-16H496c8.8 0 16 7.2 16 16v80c0 8.8-7.2 16-16 16z",
    },
    miras = {
        viewBox = "0 0 512 512",
        path = "M256 0c17.7 0 32 14.3 32 32V46.4c73.2 5.3 132.8 45.5 162.1 102.2l-22.6 13.1c-22.8-38.8-63-65.9-109.5-71.8V192h32c17.7 0 32 14.3 32 32s-14.3 32-32 32H288v96h32c17.7 0 32 14.3 32 32s-14.3 32-32 32H288v64.8c46.5-5.9 86.7-33 109.5-71.8l22.6 13.1c-29.3 56.7-88.9 96.9-162.1 102.2V480c0 17.7-14.3 32-32 32s-32-14.3-32-32V445.6C150.8 440.3 91.2 400.1 61.9 343.4l22.6-13.1c22.8 38.8 63 65.9 109.5 71.8V288H160c-17.7 0-32-14.3-32-32s14.3-32 32-32h64V160H160c-17.7 0-32-14.3-32-32s14.3-32 32-32h64V32c0-17.7 14.3-32 32-32z",
    },
    inventario = {
        viewBox = "0 0 512 512",
        path = "M176 56V96H336V56c0-4.4-3.6-8-8-8H184c-4.4 0-8 3.6-8 8zM128 96V56c0-30.9 25.1-56 56-56H328c30.9 0 56 25.1 56 56V96h64c35.3 0 64 28.7 64 64V416c0 35.3-28.7 64-64 64H64c-35.3 0-64-28.7-64-64V160c0-35.3 28.7-64 64-64h64zm240 48H144V432H368V144z",
    },
    chat = {
        viewBox = "0 0 512 512",
        path = "M64 0C28.7 0 0 28.7 0 64V352c0 35.3 28.7 64 64 64h96v80c0 6.1 3.4 11.6 8.8 14.3s11.9 2.1 16.8-1.5L309.3 416H448c35.3 0 64-28.7 64-64V64c0-35.3-28.7-64-64-64H64z",
    },
    camuflaje = {
        viewBox = "0 0 576 512",
        path = "M528 56c0-13.3-10.7-24-24-24s-24 10.7-24 24v8H400c-8.8 0-16 7.2-16 16v16H192V80c0-8.8-7.2-16-16-16H96c-8.8 0-16 7.2-16 16v48H48c-26.5 0-48 21.5-48 48v64c0 26.5 21.5 48 48 48h32v112c0 26.5 21.5 48 48 48h32c26.5 0 48-21.5 48-48V264h176c8.8 0 16-7.2 16-16v-16h80c13.3 0 24-10.7 24-24s-10.7-24-24-24h-8V80h8c13.3 0 24-10.7 24-24zM80 176v-16h32v48H80v-32zm64 176c0 8.8-7.2 16-16 16s-16-7.2-16-16V264h32v88z",
    },
}

local function createIcon(key, def)
    if PanelMenuIcons[key] and isElement(PanelMenuIcons[key]) then
        return
    end
    local png = ICON_PNG[key]
    if png and fileExists(png) then
        local tex = dxCreateTexture(png, "argb", true, "clamp")
        if isElement(tex) then
            PanelMenuIcons[key] = tex
            return
        end
    end
    if def and def.viewBox and def.path then
        local raw = buildSvg(def.viewBox, def.path)
        local ok, tex = pcall(svgCreate, MENU_ICON_SIZE, MENU_ICON_SIZE, raw)
        PanelMenuIcons[key] = (ok and isElement(tex)) and tex or false
        return
    end
    PanelMenuIcons[key] = false
end

function PanelMenuIcons_load()
    local keys = {}
    for key in pairs(ICON_PNG) do
        keys[key] = true
    end
    for key in pairs(ICON_DEFS) do
        keys[key] = true
    end
    for key in pairs(keys) do
        createIcon(key, ICON_DEFS[key])
    end
end

function PanelMenuIcons_destroy()
    local keys = {}
    for key in pairs(ICON_PNG) do keys[key] = true end
    for key in pairs(ICON_DEFS) do keys[key] = true end
    for key in pairs(keys) do
        if PanelMenuIcons[key] and isElement(PanelMenuIcons[key]) then
            destroyElement(PanelMenuIcons[key])
        end
        PanelMenuIcons[key] = nil
    end
end

function PanelMenuIcons_get(key)
    local tex = PanelMenuIcons[key]
    if tex and isElement(tex) then
        return tex
    end
    return nil
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    PanelMenuIcons_destroy()
    PanelMenuIcons_load()
end)
