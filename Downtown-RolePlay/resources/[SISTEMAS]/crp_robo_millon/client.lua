--[[ Barra de los 6 minutos. Solo mientras el robo está activo. ]]

local activo = false
local inicio = 0
local duracion = 360000
local drawing = false
local draw

local function stopDraw()
    if not drawing then
        return
    end
    removeEventHandler("onClientRender", root, draw)
    drawing = false
end

local function startDraw()
    if drawing then
        return
    end
    addEventHandler("onClientRender", root, draw)
    drawing = true
end

draw = function()
    if not activo then
        stopDraw()
        return
    end
    local p = math.min((getTickCount() - inicio) / math.max(1, duracion), 1)
    local sx, sy = guiGetScreenSize()
    local w, h = 440, 32
    local x, y = (sx - w) / 2, sy - 200
    local resto = math.max(0, math.ceil((duracion - (getTickCount() - inicio)) / 1000))
    dxDrawRectangle(x - 2, y - 2, w + 4, h + 4, tocolor(0, 0, 0, 180))
    dxDrawRectangle(x, y, w * p, h, tocolor(210, 140, 30, 230))
    dxDrawText(
        ("Robando La Casa Los Millone$$  %d%%  (%d:%02d)"):format(math.floor(p * 100), math.floor(resto / 60), resto % 60),
        x, y, x + w, y + h,
        tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center"
    )
    if p >= 1 then
        activo = false
        stopDraw()
    end
end

addEvent("crp_robo_millon:start", true)
addEventHandler("crp_robo_millon:start", localPlayer, function(ms)
    activo = true
    duracion = tonumber(ms) or 360000
    inicio = getTickCount()
    startDraw()
    playSoundFrontEnd(44)
end)

addEvent("crp_robo_millon:stop", true)
addEventHandler("crp_robo_millon:stop", localPlayer, function()
    activo = false
    stopDraw()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopDraw()
end)
