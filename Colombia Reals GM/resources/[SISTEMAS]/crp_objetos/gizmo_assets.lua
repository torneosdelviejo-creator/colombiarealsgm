--[[ Carga SVG gizmo + UI del editor — texturas 1:1 (sin estirar) ]]

GizmoAssets = GizmoAssets or {}

local resName = getResourceName(getThisResource())
local assets = {
    arrow = nil,
    center = nil,
    label = { x = nil, y = nil, z = nil },
    ui = {},
    uiSize = {},
    font = nil,
    fontBold = nil,
    fontSmall = nil,
}

-- path, w, h — viewBox = mismas dimensiones
local UIL = (Config and Config.UI and Config.UI.layout) or {}

local UI_SVGS = {
  dock_input      = { "assets/ui/dock_input.svg",      UIL.inputBarMaxW or 720, UIL.inputBarH or 92 },
  dock_editor     = { "assets/ui/dock_editor.svg",     UIL.editorToolMaxW or 900, UIL.editorToolH or 90 },
  dock_keyboard   = { "assets/ui/dock_keyboard.svg",   136, 136 },
  input_field     = { "assets/ui/input_field.svg",     360, 36 },
  divider_h       = { "assets/ui/divider_h.svg",       900, 2 },
  sep_v           = { "assets/ui/sep_v.svg",           2, 28 },
  btn_sm          = { "assets/ui/btn_sm.svg",          64, 34 },
  btn_sm_on       = { "assets/ui/btn_sm_on.svg",       64, 34 },
  btn_axis        = { "assets/ui/btn_axis.svg",        40, 34 },
  chip_ok         = { "assets/ui/chip_ok.svg",         160, 36 },
  chip_err        = { "assets/ui/chip_err.svg",        160, 36 },
  key_cap         = { "assets/ui/key_cap.svg",         36, 36 },
  key_cap_q       = { "assets/ui/key_cap_q.svg",       36, 36 },
  key_cap_e       = { "assets/ui/key_cap_e.svg",       36, 36 },
  btn_footer_ok   = { "assets/ui/btn_footer_ok.svg",   108, 34 },
  btn_footer_cancel = { "assets/ui/btn_footer_cancel.svg", 108, 34 },
  btn_copy        = { "assets/ui/btn_copy.svg",        80, 26 },
  btn_copy_on     = { "assets/ui/btn_copy_on.svg",     80, 26 },
  target_panel    = { "assets/ui/target_panel.svg",    248, 8 },
  target_header   = { "assets/ui/target_header.svg",   248, 52 },
  target_row      = { "assets/ui/target_row.svg",      248, 38 },
  target_row_hover = { "assets/ui/target_row_hover.svg", 248, 38 },
  target_row_danger = { "assets/ui/target_row_danger.svg", 248, 38 },
  target_row_danger_hover = { "assets/ui/target_row_danger_hover.svg", 248, 38 },
  target_eye      = { "assets/ui/target_eye.svg",      32, 32 },
  target_eye_active = { "assets/ui/target_eye_active.svg", 32, 32 },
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
    local tex = svgCreate(w, h, raw)
    if isElement(tex) then
        return tex
    end
    return nil
end

function GizmoAssets.isReady()
    return isElement(assets.arrow)
end

function GizmoAssets.isUiReady()
    return isElement(assets.ui.dock_input)
end

function GizmoAssets.getArrow()
    return assets.arrow
end

function GizmoAssets.getCenter()
    return assets.center
end

function GizmoAssets.getLabel(axis)
    return assets.label[tostring(axis or ""):lower()]
end

function GizmoAssets.getUi(name)
    return assets.ui[tostring(name or "")]
end

function GizmoAssets.getUiSize(name)
    local s = assets.uiSize[tostring(name or "")]
    if s then
        return s.w, s.h
    end
    return nil, nil
end

function GizmoAssets.getFont()
    return assets.font
end

function GizmoAssets.getFontBold()
    return assets.fontBold or assets.font
end

function GizmoAssets.getFontSmall()
    return assets.fontSmall or assets.font
end

function GizmoAssets.drawUi(name, x, y, w, h, col, postGui)
    local tex = GizmoAssets.getUi(name)
    if not isElement(tex) then
        return false
    end
    dxDrawImage(x, y, w, h, tex, 0, 0, 0, col or tocolor(255, 255, 255, 255), postGui == true)
    return true
end

-- Dibuja a tamaño nativo del SVG (sin deformar)
function GizmoAssets.drawUiExact(name, x, y, col, postGui)
    local w, h = GizmoAssets.getUiSize(name)
    if not w then
        return false
    end
    return GizmoAssets.drawUi(name, x, y, w, h, col, postGui)
end

function GizmoAssets.getUiFont(bold)
    local f = bold and assets.fontBold or assets.font
    if isElement(f) then
        return f
    end
    return bold and "default-bold" or "default"
end

local function destroyAssets()
    if isElement(assets.arrow) then destroyElement(assets.arrow) end
    assets.arrow = nil
    if isElement(assets.center) then destroyElement(assets.center) end
    assets.center = nil

    for _, k in ipairs({ "x", "y", "z" }) do
        if isElement(assets.label[k]) then destroyElement(assets.label[k]) end
        assets.label[k] = nil
    end

    for name, tex in pairs(assets.ui) do
        if isElement(tex) then destroyElement(tex) end
        assets.ui[name] = nil
    end
    assets.uiSize = {}

    for _, key in ipairs({ "font", "fontBold", "fontSmall" }) do
        if isElement(assets[key]) then destroyElement(assets[key]) end
        assets[key] = nil
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    destroyAssets()

    assets.arrow = loadSvg("assets/gizmo/arrow.svg", 256, 40)
    assets.center = loadSvg("assets/gizmo/center.svg", 48, 48)
    assets.label.x = loadSvg("assets/gizmo/label_x.svg", 28, 28)
    assets.label.y = loadSvg("assets/gizmo/label_y.svg", 28, 28)
    assets.label.z = loadSvg("assets/gizmo/label_z.svg", 28, 28)

    for name, info in pairs(UI_SVGS) do
        assets.ui[name] = loadSvg(info[1], info[2], info[3])
        assets.uiSize[name] = { w = info[2], h = info[3] }
    end

    -- Sin charset "latin": en varias builds de MTA desplaza glifos (~ASCII-1) y el texto se ve corrupto.
    local useCustomFont = not (Config and Config.UI and Config.UI.useCustomFont == false)
    local fontPath = resFile("font.ttf")
    if useCustomFont and fileExists(fontPath) then
        assets.font = dxCreateFont(fontPath, 11, false, "antialiased")
        assets.fontBold = dxCreateFont(fontPath, 13, false, "antialiased")
        assets.fontSmall = dxCreateFont(fontPath, 10, false, "antialiased")
        if not isElement(assets.font) then assets.font = nil end
        if not isElement(assets.fontBold) then assets.fontBold = nil end
        if not isElement(assets.fontSmall) then assets.fontSmall = nil end
    end

    outputDebugString(string.format(
        "[crp_objetos] Assets gizmo=%s ui=%s",
        tostring(isElement(assets.arrow)),
        tostring(isElement(assets.ui.dock_input))
    ), 3)
end)

addEventHandler("onClientResourceStop", resourceRoot, destroyAssets)
