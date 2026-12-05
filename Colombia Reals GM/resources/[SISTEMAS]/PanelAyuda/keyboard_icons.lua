--[[ Iconos vectoriales del teclado (flechas). Un SVG base tintado + rotación. ]]

KeyboardIcons = {}

local ICON_SIZE = 32

local ARROW_SVG = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
    <path fill="#ffffff" d="M12 6.5 6.8 16h10.4L12 6.5Z"/>
</svg>]]

local ROTATIONS = {
    up = 0,
    right = 90,
    down = 180,
    left = 270,
}

function KeyboardIcons_load()
    if KeyboardIcons.base and isElement(KeyboardIcons.base) then
        return
    end
    local raw = string.format(ARROW_SVG, ICON_SIZE, ICON_SIZE)
    local ok, tex = pcall(svgCreate, ICON_SIZE, ICON_SIZE, raw)
    KeyboardIcons.base = (ok and isElement(tex)) and tex or false
end

function KeyboardIcons_draw(name, x, y, w, h, color, postGUI)
    local tex = KeyboardIcons.base
    if not tex or not isElement(tex) then
        return false
    end
    dxDrawImage(x, y, w, h, tex, ROTATIONS[name] or 0, 0, 0, color or tocolor(255, 255, 255, 255), postGUI == true)
    return true
end

function KeyboardIcons_destroy()
    if KeyboardIcons.base and isElement(KeyboardIcons.base) then
        destroyElement(KeyboardIcons.base)
    end
    KeyboardIcons.base = nil
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    KeyboardIcons_destroy()
    KeyboardIcons_load()
end)
