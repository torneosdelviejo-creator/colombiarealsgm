--[[ Iconos vectoriales SVG (estilo shop_icons.lua) ]]

casinoIcons = {}

local ICON_SIZE = 96

local svgDefs = {
    close = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><path fill="#ffffff" d="M6.4 5 12 10.6 17.6 5 19 6.4 13.4 12 19 17.6 17.6 19 12 13.4 6.4 19 5 17.6 10.6 12 5 6.4 6.4 5Z"/></svg>]],
    money = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><circle cx="12" cy="12" r="9" fill="none" stroke="#ffffff" stroke-width="1.8"/><path fill="#ffffff" d="M12.9 6.5v1.1c1.4.2 2.4 1 2.4 2.2h-1.7c0-.5-.5-.9-1.3-.9-.9 0-1.4.4-1.4.9 0 .5.4.7 1.6 1 1.9.4 3 .9 3 2.5 0 1.2-1 2-2.6 2.2v1.1h-1.6v-1.1c-1.6-.2-2.7-1.1-2.7-2.4h1.7c0 .6.6 1 1.6 1 1 0 1.5-.4 1.5-.9 0-.5-.5-.8-1.7-1-1.8-.4-2.9-.9-2.9-2.4 0-1.1.9-1.9 2.4-2.1V6.5h1.7Z"/></svg>]],
    sparkle = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><path fill="#ffffff" d="M12 2l1.6 6.4L20 10l-6.4 1.6L12 18l-1.6-6.4L4 10l6.4-1.6L12 2Z"/></svg>]],
    roulette = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><circle cx="12" cy="12" r="9" fill="none" stroke="#ffffff" stroke-width="1.8"/><circle cx="12" cy="12" r="2" fill="#ffffff"/><path stroke="#ffffff" stroke-width="1.6" d="M12 3v4M12 17v4M3 12h4M17 12h4"/></svg>]],
    slots = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><rect x="3" y="5" width="18" height="14" rx="2" fill="none" stroke="#ffffff" stroke-width="1.6"/><path fill="#ffffff" d="M7 9h2v6H7zm4 0h2v6h-2zm4 0h2v6h-2z"/></svg>]],
    cards = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><rect x="4" y="6" width="12" height="16" rx="1.5" fill="none" stroke="#ffffff" stroke-width="1.5"/><rect x="8" y="2" width="12" height="16" rx="1.5" fill="#ffffff" opacity="0.85"/></svg>]],
    mine = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><circle cx="12" cy="13" r="5" fill="#ffffff"/><path fill="#ffffff" d="M12 2v4M12 20v2M2 13h4M18 13h4M5 6l3 3M16 16l3 3M19 6l-3 3M8 16l-3 3"/></svg>]],
    scratch = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><rect x="4" y="4" width="16" height="16" rx="2" fill="none" stroke="#ffffff" stroke-width="1.6"/><path fill="#ffffff" d="M8 8h8v2H8zm0 4h8v2H8zm0 4h5v2H8z"/></svg>]],
    chip = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><circle cx="12" cy="12" r="9" fill="none" stroke="#ffffff" stroke-width="1.8"/><circle cx="12" cy="12" r="4" fill="none" stroke="#ffffff" stroke-width="1.4"/><path fill="#ffffff" d="M12 3v2M12 19v2M3 12h2M19 12h2"/></svg>]],
    add = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><path fill="#ffffff" d="M11 5h2v6h6v2h-6v6h-2v-6H5v-2h6V5Z"/></svg>]],
    remove = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d"><path fill="#ffffff" d="M5 11h14v2H5z"/></svg>]],
}

function loadCasinoIcons()
    for name, def in pairs(svgDefs) do
        if not casinoIcons[name] or not isElement(casinoIcons[name]) then
            local raw = string.format(def, ICON_SIZE, ICON_SIZE)
            local ok, tex = pcall(svgCreate, ICON_SIZE, ICON_SIZE, raw)
            casinoIcons[name] = (ok and isElement(tex)) and tex or false
        end
    end
end

function drawCasinoIcon(name, x, y, w, h, color, rotation)
    local tex = casinoIcons[name]
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, rotation or 0, 0, 0, color or tocolor(255, 255, 255, 255))
        return true
    end
    return false
end

function destroyCasinoIcons()
    for name, tex in pairs(casinoIcons) do
        if tex and isElement(tex) then destroyElement(tex) end
        casinoIcons[name] = nil
    end
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then return end
    destroyCasinoIcons()
    loadCasinoIcons()
end)
