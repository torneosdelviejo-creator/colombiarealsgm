-- client.lua
-- Barra de progreso DX y control cliente

local robProgress = 0
local robbing = false
local totalTime = 0
local startTick = 0
local renderActive = false

local function getScreen()
    local sw, sh = guiGetScreenSize()
    return sw, sh
end

local function dxDrawRoundedRectangle(x, y, w, h, radius, color)
    dxDrawRectangle(x + radius, y, w - radius * 2, h, color)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color)
    if dxDrawCircle then
        dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color, 6)
        dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color, 6)
        dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color, 6)
        dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color, 6)
    end
end

local function drawRobProgress()
    if not robbing then
        return
    end
    local sw, sh = getScreen()
    local elapsed = getTickCount() - startTick
    if totalTime and totalTime > 0 then
        robProgress = math.min((elapsed / totalTime) * 100, 100)
    else
        robProgress = 0
    end

    local w = sw * 0.30
    local h = sh * 0.04
    local x = (sw - w) / 2
    local y = sh * 0.82

    dxDrawRoundedRectangle(x - 2, y - 2, w + 4, h + 4, 8, tocolor(0, 0, 0, 200))
    dxDrawRoundedRectangle(x, y, w, h, 6, tocolor(30, 30, 30, 200))

    local fillW = (w - 4) * (robProgress / 100)
    dxDrawRoundedRectangle(x + 2, y + 2, math.max(fillW, 0), h - 4, 6, tocolor(255, 0, 0, 200))

    local pct = math.ceil(robProgress)
    dxDrawText("Robando... " .. tostring(pct) .. "%", x, y, x + w, y + h, tocolor(255, 255, 255, 255), 1.0, "default-bold", "center", "center", false, false, true)
end

local function setRobRender(active)
    if active and not renderActive then
        renderActive = true
        addEventHandler("onClientRender", root, drawRobProgress)
    elseif not active and renderActive then
        renderActive = false
        removeEventHandler("onClientRender", root, drawRobProgress)
    end
end

addEvent("startRobProgress", true)
addEventHandler("startRobProgress", localPlayer, function(time)
    if not time or type(time) ~= "number" then time = 10000 end
    robbing = true
    robProgress = 0
    totalTime = time
    startTick = getTickCount()
    setRobRender(true)
end)

addEvent("cancelRobProgress", true)
addEventHandler("cancelRobProgress", localPlayer, function()
    robbing = false
    robProgress = 0
    totalTime = 0
    startTick = 0
    setRobRender(false)
end)

addEvent("finishRobProgress", true)
addEventHandler("finishRobProgress", localPlayer, function()
    robProgress = 100
    robbing = false
    totalTime = 0
    startTick = 0
    setRobRender(false)
end)
