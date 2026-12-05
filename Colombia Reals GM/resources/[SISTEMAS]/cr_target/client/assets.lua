TargetAssets = TargetAssets or {}

local resName = getResourceName(getThisResource())
local textures = {}
local fonts = {}
local pngIconPaths = {}

local FONT_PATH = "assets/font/sfprodisplay-bold.ttf"
local PNG_ICON_DIR = "assets/ui/icons/"

local PLATES = {
    shell_top = "assets/ui/plates/shell_top.png",
    shell_bot = "assets/ui/plates/shell_bot.png",
    row = "assets/ui/plates/row.png",
    row_on = "assets/ui/plates/row_on.png",
    row_danger = "assets/ui/plates/row_danger.png",
    row_danger_on = "assets/ui/plates/row_danger_on.png",
    close = "assets/ui/plates/close.png",
}

-- Solo SVG de marco UI (ojos, panel, filas, chevrons, etc.)
local UI_SVGS = {
    target_eye = { "assets/ui/target_eye.svg", 32, 32 },
    target_eye_active = { "assets/ui/target_eye_active.svg", 32, 32 },
    target_modal = { "assets/ui/target_modal.svg", 320, 320 },
    target_header = { "assets/ui/target_header.svg", 320, 76 },
    target_row = { "assets/ui/target_row.svg", 292, 64 },
    target_row_hover = { "assets/ui/target_row_hover.svg", 292, 64 },
    target_row_danger = { "assets/ui/target_row_danger.svg", 292, 64 },
    target_row_danger_hover = { "assets/ui/target_row_danger_hover.svg", 292, 64 },
    target_icon_circle = { "assets/ui/target_icon_circle.svg", 44, 44 },
    target_row_icon_bg = { "assets/ui/target_row_icon_bg.svg", 40, 40 },
    target_row_icon_bg_hover = { "assets/ui/target_row_icon_bg_hover.svg", 40, 40 },
    target_row_icon_bg_danger = { "assets/ui/target_row_icon_bg_danger.svg", 40, 40 },
    target_accent_bar = { "assets/ui/target_accent_bar.svg", 3, 48 },
    target_accent_pointer = { "assets/ui/target_accent_pointer.svg", 10, 12 },
    icon_close_action = { "assets/ui/icon_close_action.svg", 24, 24 },
    icon_chevron = { "assets/ui/icon_chevron.svg", 16, 16 },
    icon_chevron_gold = { "assets/ui/icon_chevron_gold.svg", 16, 16 },
    icon_chevron_danger = { "assets/ui/icon_chevron_danger.svg", 16, 16 },
    icon_close_btn = { "assets/ui/icon_close_btn.svg", 20, 20 },
    icon_info = { "assets/ui/icon_info.svg", 14, 14 },
}

local function resFile(rel)
    return ":" .. resName .. "/" .. rel
end

local function readResourceFile(rel)
    local path = resFile(rel)
    if not fileExists(path) then
        return nil
    end
    local fh = fileOpen(path, true)
    if not fh then
        return nil
    end
    local size = fileGetSize(fh)
    if not size or size < 1 then
        fileClose(fh)
        return nil
    end
    local data = fileRead(fh, size)
    fileClose(fh)
    return data
end

local function loadSvg(rel, w, h)
    local raw = readResourceFile(rel)
    if not raw or raw == "" then
        return nil
    end
    return svgCreate(w, h, raw)
end

local function loadPng(rel)
    local path = resFile(rel)
    if not fileExists(path) then
        return nil
    end
    local tex = dxCreateTexture(path, "argb", true, "clamp")
    return (tex and isElement(tex)) and tex or nil
end

local function pngRelForIcon(name)
    name = tostring(name or ""):gsub("%.png$", "")
    if name == "" then
        return nil
    end
    return PNG_ICON_DIR .. name .. ".png"
end

function TargetAssets.isPngIcon(name)
    if not name or name == "" then
        return false
    end
    if pngIconPaths[name] then
        return true
    end
    local rel = pngRelForIcon(name)
    return rel ~= nil and fileExists(resFile(rel))
end

local function ensureTexture(name)
    if textures[name] and isElement(textures[name]) then
        return textures[name]
    end

    local rel = pngIconPaths[name] or pngRelForIcon(name)
    if rel and fileExists(resFile(rel)) then
        local tex = loadPng(rel)
        if tex then
            pngIconPaths[name] = rel
            textures[name] = tex
            return tex
        end
    end

    return textures[name]
end

function TargetAssets.preloadPngIcons(names)
    if type(names) ~= "table" then
        return
    end
    for _, name in ipairs(names) do
        ensureTexture(name)
    end
end

local function destroyFonts()
    for name, f in pairs(fonts) do
        if isElement(f) then
            destroyElement(f)
        end
        fonts[name] = nil
    end
end

local function loadFonts(uiScale)
    destroyFonts()
    local scale = uiScale or 1

    local function mk(size)
        local px = math.max(8, math.floor(size * scale + 0.5))
        local f = dxCreateFont(FONT_PATH, px, false, "antialiased", "latin")
        return (f and isElement(f)) and f or "default-bold"
    end

    fonts.title = mk(16)
    fonts.body = mk(13)
    fonts.small = mk(9)
    fonts.footer = mk(9)
end

function TargetAssets.refreshFonts(uiScale)
    loadFonts(uiScale)
end

function TargetAssets.init()
    for name, info in pairs(UI_SVGS) do
        local rel, w, h = info[1], info[2], info[3]
        textures[name] = loadSvg(rel, w, h)
    end
    loadFonts(1)
end

function TargetAssets.destroy()
    for name, tex in pairs(textures) do
        if isElement(tex) then
            destroyElement(tex)
        end
        textures[name] = nil
    end
    pngIconPaths = {}
    destroyFonts()
end

function TargetAssets.drawPlate(name, x, y, w, h, postGui)
    local rel = PLATES[name]
    if not rel then
        return false
    end
    if not textures[name] or not isElement(textures[name]) then
        textures[name] = loadPng(rel)
    end
    local tex = textures[name]
    if not isElement(tex) then
        return false
    end
    dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, 255), postGui == true)
    return true
end

function TargetAssets.getFont(kind)
    return fonts[kind] or fonts.body or "default-bold"
end

function TargetAssets.draw(name, x, y, w, h, col, postGui)
    local tex = ensureTexture(name)
    if not isElement(tex) then
        return false
    end
    dxDrawImage(x, y, w, h, tex, 0, 0, 0, col or tocolor(255, 255, 255, 255), postGui == true)
    return true
end
