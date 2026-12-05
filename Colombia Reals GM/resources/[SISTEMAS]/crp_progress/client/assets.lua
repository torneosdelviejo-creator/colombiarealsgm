ProgressAssets = ProgressAssets or {}

local resName = getResourceName(getThisResource())
local textures = {}

local UI_SVGS = {
    progress_panel = { "assets/ui/progress_panel.svg", 400, 72 },
    progress_top_line = { "assets/ui/progress_top_line.svg", 420, 3 },
    progress_row = { "assets/ui/progress_row.svg", 360, 50 },
    progress_track = { "assets/ui/progress_track.svg", 360, 10 },
    progress_fill = { "assets/ui/progress_fill.svg", 360, 10 },
    progress_accent_bar = { "assets/ui/progress_accent_bar.svg", 3, 56 },
    progress_accent_pointer = { "assets/ui/progress_accent_pointer.svg", 10, 12 },
}

local function resFile(rel)
    return ":" .. resName .. "/" .. rel
end

local function readResourceFile(rel)
    if not fileExists(resFile(rel)) then
        return nil
    end
    local fh = fileOpen(resFile(rel), true)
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
    if type(svgCreate) ~= "function" then
        return nil
    end
    return svgCreate(w, h, raw)
end

function ProgressAssets.init()
    for name, info in pairs(UI_SVGS) do
        textures[name] = loadSvg(info[1], info[2], info[3])
    end
end

function ProgressAssets.destroy()
    for name, tex in pairs(textures) do
        if isElement(tex) then
            destroyElement(tex)
        end
        textures[name] = nil
    end
end

function ProgressAssets.get(name)
    local tex = textures[name]
    if tex and isElement(tex) then
        return tex
    end
    local info = UI_SVGS[name]
    if info then
        tex = loadSvg(info[1], info[2], info[3])
        textures[name] = tex
        return tex
    end
    return nil
end

function ProgressAssets.baseSize(name)
    local info = UI_SVGS[name]
    if info then
        return info[2], info[3]
    end
    return nil, nil
end

function ProgressAssets.draw(name, x, y, w, h, col, postGui)
    local tex = ProgressAssets.get(name)
    if not isElement(tex) then
        return false
    end
    dxDrawImage(x, y, w, h, tex, 0, 0, 0, col or tocolor(255, 255, 255, 255), postGui == true)
    return true
end

function ProgressAssets.drawSection(name, destX, destY, destW, destH, srcW, srcH, col, postGui)
    local tex = ProgressAssets.get(name)
    if not isElement(tex) or destW <= 0 then
        return false
    end
    local baseW, baseH = ProgressAssets.baseSize(name)
    baseW = baseW or srcW
    baseH = baseH or srcH
    srcW = math.max(1, math.min(baseW, srcW))
    srcH = math.max(1, baseH)
    dxDrawImageSection(destX, destY, destW, destH, 0, 0, srcW, srcH, tex, 0, 0, 0, col or tocolor(255, 255, 255, 255), postGui == true)
    return true
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    ProgressAssets.init()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    ProgressAssets.destroy()
end)

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets then
        ProgressAssets.destroy()
        ProgressAssets.init()
    end
end)
