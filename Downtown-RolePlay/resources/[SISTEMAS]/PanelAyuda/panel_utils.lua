--[[ Rectángulos redondeados nítidos vía SVG con cache (enfoque shop_panel_utils) ]]

HelpPanelRoundedCache = {}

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
    HelpPanelRoundedCache[rx] = HelpPanelRoundedCache[rx] or {}
    HelpPanelRoundedCache[rx][wf] = HelpPanelRoundedCache[rx][wf] or {}

    if not HelpPanelRoundedCache[rx][wf][hf] or not isElement(HelpPanelRoundedCache[rx][wf][hf]) then
        local markup = string.format(
            [[<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>]],
            wf, hf, wf, hf, wf, hf, rx
        )
        HelpPanelRoundedCache[rx][wf][hf] = svgCreate(wf, hf, markup)
    end

    return HelpPanelRoundedCache[rx][wf][hf]
end

function HelpPanel_drawRoundedRect(x, y, w, h, radius, color, postGUI)
    postGUI = postGUI == true
    local tex = getRoundedSvg(w, h, radius)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, postGUI)
        return true
    end
    dxDrawRectangle(x, y, w, h, color, postGUI)
    return false
end

function HelpPanel_destroyRoundedCache()
    for _, byW in pairs(HelpPanelRoundedCache) do
        for _, byH in pairs(byW) do
            for _, svg in pairs(byH) do
                if svg and isElement(svg) then
                    destroyElement(svg)
                end
            end
        end
    end
    HelpPanelRoundedCache = {}
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    HelpPanel_destroyRoundedCache()
end)
