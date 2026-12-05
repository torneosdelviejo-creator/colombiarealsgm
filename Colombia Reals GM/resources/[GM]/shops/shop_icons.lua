--[[
    shop_icons.lua
    Iconos Lucide en PNG blanco. dxDrawImage los tinta con el color del tema.
]]

shopIcons = {}

local ICON_NAMES = {
    "add", "remove", "trash", "cart", "search", "close", "check", "box", "roulette",
}

function loadShopIcons()
    for _, name in ipairs(ICON_NAMES) do
        if not shopIcons[name] or not isElement(shopIcons[name]) then
            shopIcons[name] = dxCreateTexture("files/icons/" .. name .. ".png", "argb", false, "clamp")
        end
    end
end

function drawSvgIcon(name, x, y, w, h, color, rotation, postGUI)
    local tex = shopIcons[name]
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, rotation or 0, 0, 0, color or tocolor(255, 255, 255, 255), postGUI == true)
        return true
    end
    return false
end

function destroyShopIcons()
    for name, tex in pairs(shopIcons) do
        if tex and isElement(tex) then
            destroyElement(tex)
        end
        shopIcons[name] = nil
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadShopIcons()
end)

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    destroyShopIcons()
    loadShopIcons()
end)
