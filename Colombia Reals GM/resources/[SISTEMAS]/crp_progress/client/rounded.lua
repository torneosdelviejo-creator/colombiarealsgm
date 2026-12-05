--[[ Rectangulos redondeados ligeros (SVG cache, sin dependencias externas). ]]

ProgressRounded = ProgressRounded or {}

local cache = {}

local function key(w, h, r)
    local wf = math.max(1, math.floor(w + 0.5))
    local hf = math.max(1, math.floor(h + 0.5))
    local rx = math.max(0, math.floor(math.min(r or 0, wf / 2, hf / 2) * 100 + 0.5) / 100)
    return wf, hf, rx
end

local function getSvg(w, h, r)
    if type(svgCreate) ~= "function" then
        return nil
    end
    local wf, hf, rx = key(w, h, r)
    cache[rx] = cache[rx] or {}
    cache[rx][wf] = cache[rx][wf] or {}
    if not cache[rx][wf][hf] or not isElement(cache[rx][wf][hf]) then
        local markup = string.format(
            [[<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>]],
            wf, hf, wf, hf, wf, hf, rx
        )
        cache[rx][wf][hf] = svgCreate(wf, hf, markup)
    end
    return cache[rx][wf][hf]
end

function ProgressRounded.draw(x, y, w, h, radius, color, postGUI)
    local tex = getSvg(w, h, radius)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, postGUI == true)
        return
    end
    dxDrawRectangle(x, y, w, h, color, postGUI == true)
end

function ProgressRounded.clearCache()
    for _, byW in pairs(cache) do
        for _, byH in pairs(byW) do
            for _, svg in pairs(byH) do
                if svg and isElement(svg) then
                    destroyElement(svg)
                end
            end
        end
    end
    cache = {}
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets then
        ProgressRounded.clearCache()
    end
end)
