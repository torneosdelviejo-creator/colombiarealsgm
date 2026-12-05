--[[
    panel_utils.lua — rectángulos redondeados nítidos con SVG (misma lógica que shops/bolsa).
]]

local roundedCache = {}

local function roundedKey(w, h, radius)
    local wf = math.max(1, math.floor(w + 0.5))
    local hf = math.max(1, math.floor(h + 0.5))
    local rx = math.min(radius or 0, wf / 2, hf / 2)
    rx = math.max(0, math.floor(rx * 100 + 0.5) / 100)
    return wf, hf, rx
end

local function getRoundedSvg(w, h, radius)
    if type(svgCreate) ~= "function" then
        return nil
    end

    local wf, hf, rx = roundedKey(w, h, radius)
    roundedCache[rx] = roundedCache[rx] or {}
    roundedCache[rx][wf] = roundedCache[rx][wf] or {}

    if not roundedCache[rx][wf][hf] or not isElement(roundedCache[rx][wf][hf]) then
        local markup = string.format(
            [[<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>]],
            wf, hf, wf, hf, wf, hf, rx
        )
        roundedCache[rx][wf][hf] = svgCreate(wf, hf, markup)
    end

    return roundedCache[rx][wf][hf]
end

function drawRadarRoundedRectSVG(x, y, w, h, radius, color, borderColor, borderW, postGUI)
    postGUI = postGUI == true
    if borderColor and (borderW or 0) > 0 then
        local bw = borderW
        local tex = getRoundedSvg(w, h, radius)
        if tex and isElement(tex) then
            dxDrawImage(x, y, w, h, tex, 0, 0, 0, borderColor, postGUI)
            local innerR = math.max(0, radius - bw * 0.85)
            local inner = getRoundedSvg(w - bw * 2, h - bw * 2, innerR)
            if inner and isElement(inner) then
                dxDrawImage(x + bw, y + bw, w - bw * 2, h - bw * 2, inner, 0, 0, 0, color, postGUI)
                return
            end
        end
    end

    local tex = getRoundedSvg(w, h, radius)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, postGUI)
        return
    end
    dxDrawRectangle(x, y, w, h, color, postGUI)
end

function dxDrawRadarRoundedRectangle(x, y, w, h, radius, color, postGUI, borderColor)
    radius = math.max(0, math.min(radius or 0, math.min(w, h) / 2))
    if radius <= 0 and not borderColor then
        dxDrawRectangle(x, y, w, h, color, postGUI == true)
        return
    end
    drawRadarRoundedRectSVG(x, y, w, h, radius, color, borderColor, borderColor and 1.5 or 0, postGUI == true)
end

function destroyRadarRoundedCache()
    for _, byW in pairs(roundedCache) do
        for _, byH in pairs(byW) do
            for _, svg in pairs(byH) do
                if svg and isElement(svg) then
                    destroyElement(svg)
                end
            end
        end
    end
    roundedCache = {}
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    destroyRadarRoundedCache()
end)
