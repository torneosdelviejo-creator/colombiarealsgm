--[[
    panel_icons.lua — iconos SVG monocromaticos (misma logica que shop_icons.lua).
]]

bolsaIcons = {}

local ICON_SIZE = 96

local svgDefs = {
    trash = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <path fill="#ffffff" d="M9 3h6l1 2h4v2H4V5h4l1-2Zm-3 6h12l-1 11a2 2 0 0 1-2 1.8H9A2 2 0 0 1 7 20L6 9Z"/>
    </svg>]],

    close = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <path fill="#ffffff" d="M6.4 5 12 10.6 17.6 5 19 6.4 13.4 12 19 17.6 17.6 19 12 13.4 6.4 19 5 17.6 10.6 12 5 6.4 6.4 5Z"/>
    </svg>]],

    check = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <path fill="#ffffff" d="M9.5 16.2 5.3 12l-1.4 1.4 5.6 5.6 12-12L20.1 5.6 9.5 16.2Z"/>
    </svg>]],

    money = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <circle cx="12" cy="12" r="9" fill="none" stroke="#ffffff" stroke-width="1.8"/>
        <path fill="#ffffff" d="M12.9 6.5v1.1c1.4.2 2.4 1 2.4 2.2h-1.7c0-.5-.5-.9-1.3-.9-.9 0-1.4.4-1.4.9 0 .5.4.7 1.6 1 1.9.4 3 .9 3 2.5 0 1.2-1 2-2.6 2.2v1.1h-1.6v-1.1c-1.6-.2-2.7-1.1-2.7-2.4h1.7c0 .6.6 1 1.6 1 1 0 1.5-.4 1.5-.9 0-.5-.5-.8-1.7-1-1.8-.4-2.9-.9-2.9-2.4 0-1.1.9-1.9 2.4-2.1V6.5h1.7Z"/>
    </svg>]],

    box = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <path fill="none" stroke="#ffffff" stroke-width="1.6" d="M12 3l8 4.5v9L12 21l-8-4.5v-9L12 3Z"/>
        <path fill="none" stroke="#ffffff" stroke-width="1.6" d="M4 7.5l8 4.5 8-4.5M12 12v9"/>
    </svg>]],
}

function loadBolsaIcons()
    for name, def in pairs(svgDefs) do
        if not bolsaIcons[name] then
            local raw = string.format(def, ICON_SIZE, ICON_SIZE)
            local ok, tex = pcall(svgCreate, ICON_SIZE, ICON_SIZE, raw)
            if ok and isElement(tex) then
                bolsaIcons[name] = tex
            else
                bolsaIcons[name] = false
            end
        end
    end
end

function drawBolsaIcon(name, x, y, w, h, color)
    local tex = bolsaIcons[name]
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255))
        return true
    end
    return false
end

function destroyBolsaIcons()
    for name, tex in pairs(bolsaIcons) do
        if tex and isElement(tex) then
            destroyElement(tex)
        end
        bolsaIcons[name] = nil
    end
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    destroyBolsaIcons()
    loadBolsaIcons()
end)
