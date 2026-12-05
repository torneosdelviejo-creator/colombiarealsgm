CRPUtils = {
    textures = {},
    HUD_BASE_W = 1920,
    HUD_BASE_H = 1080,
}

local function resPath(path)
    return ":" .. getResourceName(getThisResource()) .. "/" .. path
end

-- Caché de tamaño de pantalla y escala HUD. guiGetScreenSize se llamaba varias
-- veces por frame (getRadarSize, layout, iconos, flecha…); solo cambia al variar
-- la resolución, así que se cachea y se invalida en onClientRestore.
CRPUtils._sw = nil
CRPUtils._sh = nil
CRPUtils._hudScale = nil

local function refreshScreenCache()
    local sw, sh = guiGetScreenSize()
    CRPUtils._sw, CRPUtils._sh = sw, sh
    CRPUtils._hudScale = math.min(sw / CRPUtils.HUD_BASE_W, sh / CRPUtils.HUD_BASE_H)
    return CRPUtils._hudScale
end

addEventHandler("onClientRestore", root, refreshScreenCache)

-- Escala HUD uniforme (ancho + alto). Evita desproporción en ultrawide o 4:3.
function CRPUtils.getHudScale()
    return CRPUtils._hudScale or refreshScreenCache()
end

function CRPUtils.scaleHud(value)
    return (value or 0) * CRPUtils.getHudScale()
end

function CRPUtils.scaleHudInt(value)
    return CRPMath.floorPositive(CRPUtils.scaleHud(value))
end

function CRPUtils.getScreenSize()
    if not CRPUtils._sw then
        refreshScreenCache()
    end
    return CRPUtils._sw, CRPUtils._sh
end

function CRPUtils.getTexture(path)
    if CRPUtils.textures[path] and isElement(CRPUtils.textures[path]) then
        return CRPUtils.textures[path]
    end

    local candidates = { path, resPath(path) }
    for i = 1, #candidates do
        local tryPath = candidates[i]
        if fileExists(tryPath) then
            local texture = dxCreateTexture(tryPath)
            if texture and isElement(texture) then
                CRPUtils.textures[path] = texture
                return texture
            end
        end
    end

    outputDebugString("[crp_radar] No se pudo cargar: " .. tostring(path), 2)
    return false
end

function CRPUtils.hexToColor(hex, alpha)
    alpha = alpha or 255
    hex = hex:gsub("#", "")
    if #hex ~= 6 then
        return tocolor(255, 255, 255, alpha)
    end
    local r = tonumber(hex:sub(1, 2), 16) or 255
    local g = tonumber(hex:sub(3, 4), 16) or 255
    local b = tonumber(hex:sub(5, 6), 16) or 255
    return tocolor(r, g, b, alpha)
end

function CRPUtils.rgbaTableToColor(rgba)
    return tocolor(rgba[1] or 255, rgba[2] or 255, rgba[3] or 255, rgba[4] or 255)
end

function CRPUtils.destroyTextures()
    for path, texture in pairs(CRPUtils.textures) do
        if isElement(texture) then
            destroyElement(texture)
        end
        CRPUtils.textures[path] = nil
    end
end

function CRPUtils.getScreenAnchor(anchorX, anchorY, width, height, margin)
    local screenW, screenH = CRPUtils.getScreenSize()
    margin = CRPUtils.scaleHudInt(margin or 0)
    width = math.floor(width + 0.5)
    height = math.floor(height + 0.5)
    local x, y

    if anchorX == "left" then
        x = margin
    elseif anchorX == "right" then
        x = screenW - width - margin
    else
        x = (screenW - width) * 0.5
    end

    if anchorY == "top" then
        y = margin
    elseif anchorY == "bottom" then
        y = screenH - height - margin
    else
        y = (screenH - height) * 0.5
    end

    return x, y, screenW, screenH
end

function CRPUtils.isPlayerReady()
    if not isElement(localPlayer) then
        return false
    end
    if getElementInterior(localPlayer) ~= 0 or getElementDimension(localPlayer) ~= 0 then
        return false
    end
    return true
end
