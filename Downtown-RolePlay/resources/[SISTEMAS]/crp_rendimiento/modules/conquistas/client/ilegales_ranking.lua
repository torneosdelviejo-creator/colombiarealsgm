local screenW, screenH = guiGetScreenSize()
local sx, sy = screenW / 1920, screenH / 1080
local rankingVisible = false
local alphaRank = 0
local fadeSpeed = 7
local scrollRank = 0
local scrollSpeed = 25
local rankingData = {}
local rankingRenderAttached = false

local fontBold = dxCreateFont((ConqRoot or "").."files/fonts/sfprodisplay-bold.ttf", 18 * sy, false, "antialiased") or "default-bold"
local fontText = dxCreateFont((ConqRoot or "").."files/fonts/sfprodisplay-bold.ttf", 16 * sy, false, "cleartype") or "default"

function dxDrawRoundedRectangleBase(x, y, w, h, color, radius)
    dxDrawRectangle(x + radius, y, w - radius * 2, h, color)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color, 8)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color, 8)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color, 8)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color, 8)
end

local function drawRanking()
    if alphaRank <= 0 then return end

    local w, h = 800, 550
    local x, y = screenW/2 - w/2, screenH/2 - h/2

    dxDrawRoundedRectangleBase(x, y, w, h, tocolor(0,0,0,180 * alphaRank), 20)

    dxDrawText("Ranking de Facciones Ilegales", x, y + 20, x + w, y + 60,
        tocolor(255,255,255,255 * alphaRank), 1.4, fontBold, "center", "top")

    dxDrawText("Facción", x + 40, y + 90, x + 200, y + 120,
        tocolor(0,200,255,255 * alphaRank), 1.1, fontBold, "left", "top")

    dxDrawText("Zonas", x + w - 140, y + 90, x + w - 40, y + 120,
        tocolor(0,200,255,255 * alphaRank), 1.1, fontBold, "right", "top")

    dxDrawRoundedRectangleBase(x + 30, y + 120, w - 60, 400, tocolor(20,20,20,180 * alphaRank), 12)

    local clipX, clipY = x + 30, y + 120
    local clipW, clipH = w - 60, 400

    for i, row in ipairs(rankingData) do
        local ry = clipY + ((i - 1) * 45) + scrollRank
        if ry > clipY and ry < clipY + clipH - 40 then
            dxDrawText(i..".", clipX + 20, ry, clipX + 80, ry + 40,
                tocolor(255,255,255,255 * alphaRank), 1.1, fontBold, "left", "top")

            dxDrawText(row.name, clipX + 70, ry, clipX + 350, ry + 40,
                tocolor(230,230,230,255 * alphaRank), 1.1, fontText, "left", "top")

            dxDrawText(row.zones, clipX + clipW - 100, ry, clipX + clipW - 40, ry + 40,
                tocolor(255,255,255,255 * alphaRank), 1.1, fontBold, "right", "top")
        end
    end

    dxDrawText("Backspace para cerrar", x, y + h - 40, x + w, y + h,
        tocolor(200,200,200,200 * alphaRank), 1, fontText, "center", "top")
end

local function renderRank()
    if rankingVisible and alphaRank < 1 then
        alphaRank = math.min(1, alphaRank + fadeSpeed * 0.01)
    elseif not rankingVisible and alphaRank > 0 then
        alphaRank = math.max(0, alphaRank - fadeSpeed * 0.01)
    end
    if alphaRank > 0 then
        drawRanking()
    end
    if not rankingVisible and alphaRank <= 0 and rankingRenderAttached then
        rankingRenderAttached = false
        removeEventHandler("onClientRender", root, renderRank)
    end
end

local function ensureRankingRenderHandler()
    if rankingRenderAttached then
        return
    end
    rankingRenderAttached = true
    addEventHandler("onClientRender", root, renderRank, false)
end

addEvent("openIlegalesRanking", true)
addEventHandler("openIlegalesRanking", root, function(data)
    rankingData = data or {}
    scrollRank = 0
    rankingVisible = true
    showCursor(true)
    ensureRankingRenderHandler()
end)

addEventHandler("onClientKey", root, function(btn, press)
    if not rankingVisible then return end

    if btn == "mouse_wheel_up" and press then
        if scrollRank < 0 then scrollRank = scrollRank + scrollSpeed end
    end

    if btn == "mouse_wheel_down" and press then
        local maxScroll = -(#rankingData * 45 - 400)
        if scrollRank > maxScroll then scrollRank = scrollRank - scrollSpeed end
    end
end)

bindKey("backspace", "down", function()
    if rankingVisible then
        rankingVisible = false
        showCursor(false)
    end
end)