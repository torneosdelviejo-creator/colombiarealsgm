--[[
    panel_icons.lua — iconos SVG monocromáticos (misma lógica que bolsa/shop).
]]

radarPanelIcons = {}

local ICON_SIZE = 96

local svgDefs = {
    close = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <path fill="#ffffff" d="M6.4 5 12 10.6 17.6 5 19 6.4 13.4 12 19 17.6 17.6 19 12 13.4 6.4 19 5 17.6 10.6 12 5 6.4 6.4 5Z"/>
    </svg>]],

    map = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <path fill="none" stroke="#ffffff" stroke-width="1.8" d="M3 7.5 9 5l6 2.5 6-2.5v11l-6 2.5-6-2.5-6 2.5V7.5Z"/>
        <path fill="none" stroke="#ffffff" stroke-width="1.8" d="M9 5v11M15 7.5v11"/>
    </svg>]],

    car = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <path fill="#ffffff" d="M5 11l1.5-4.5A2 2 0 0 1 8.4 5h7.2a2 2 0 0 1 1.9 1.3L19 11v6a1 1 0 0 1-1 1h-1a2 2 0 0 1-4 0H9a2 2 0 0 1-4 0H4a1 1 0 0 1-1-1v-6Zm2.2 0h9.6l-1-3H8.2l-1 3ZM7 16.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Zm10 0a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/>
    </svg>]],

    grid = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <rect x="3" y="3" width="5" height="5" rx="1" fill="#ffffff"/>
        <rect x="10" y="3" width="5" height="5" rx="1" fill="#ffffff"/>
        <rect x="17" y="3" width="4" height="5" rx="1" fill="#ffffff"/>
        <rect x="3" y="10" width="5" height="5" rx="1" fill="#ffffff"/>
        <rect x="10" y="10" width="5" height="5" rx="1" fill="#ffffff"/>
        <rect x="17" y="10" width="4" height="5" rx="1" fill="#ffffff"/>
        <rect x="3" y="17" width="5" height="4" rx="1" fill="#ffffff"/>
        <rect x="10" y="17" width="5" height="4" rx="1" fill="#ffffff"/>
        <rect x="17" y="17" width="4" height="4" rx="1" fill="#ffffff"/>
    </svg>]],

    check = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="%d" height="%d">
        <path fill="#ffffff" d="M9.5 16.2 5.3 12l-1.4 1.4 5.6 5.6 12-12L20.1 5.6 9.5 16.2Z"/>
    </svg>]],
}

function loadRadarPanelIcons()
    for name, def in pairs(svgDefs) do
        if not radarPanelIcons[name] then
            local raw = string.format(def, ICON_SIZE, ICON_SIZE)
            local ok, tex = pcall(svgCreate, ICON_SIZE, ICON_SIZE, raw)
            if ok and isElement(tex) then
                radarPanelIcons[name] = tex
            else
                radarPanelIcons[name] = false
            end
        end
    end
end

function drawRadarPanelIcon(name, x, y, w, h, color)
    local tex = radarPanelIcons[name]
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255), true)
        return true
    end
    return false
end

function destroyRadarPanelIcons()
    for name, tex in pairs(radarPanelIcons) do
        if tex and isElement(tex) then
            destroyElement(tex)
        end
        radarPanelIcons[name] = nil
    end
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    if not (CRPRadarPanel and CRPRadarPanel.open) then
        return
    end
    destroyRadarPanelIcons()
    loadRadarPanelIcons()
end)
