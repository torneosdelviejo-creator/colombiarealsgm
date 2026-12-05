local sw, sh = guiGetScreenSize()
local sx, sy = sw/1920, sh/1080

local panelVisible = false
local panelAnimating = false
local panelStartTick = 0
local panelDuration = 800

local panelW, panelH = 700*sx, 500*sy
local panelStartY = sh
local panelEndY = (sh - panelH) / 2
local panelCurrentY = sh
local panelAlpha = 0

local bg = dxCreateTexture("modules/panel_ejc/img/rectangle.png")
local leave = dxCreateTexture("modules/panel_ejc/img/leave.png")
local button = dxCreateTexture("modules/panel_ejc/img/button.png")
local logo = dxCreateTexture("modules/panel_ejc/img/logo.png")
local font = dxCreateFont("modules/panel_ejc/fonts/sfprodisplay-bold.ttf", 14*sy)
local fontTitle = dxCreateFont("modules/panel_ejc/fonts/sfprodisplay-bold.ttf", 22*sy)

local activeMenu = "main"
local buttons = {}

local panelMarkerInterior = 18
local panelMarkerDimension = 30
local marker = createMarker(1577.5810546875, 1322.4111328125, 10.972893714905 - 1, "cylinder", 1.5, 0, 100, 255, 255)
setElementInterior(marker, panelMarkerInterior)
setElementDimension(marker, panelMarkerDimension)

addEvent("ejc:openPanel", true)
addEventHandler("ejc:openPanel", root, function()
    showPanel(true)
end)

function showPanel(state)
    if state then
        panelVisible = true
        showCursor(true)
        panelAnimating = true
        panelStartTick = getTickCount()
        panelStartY = sh
        panelEndY = (sh - panelH) / 2
        panelAlpha = 0
        addEventHandler("onClientRender", root, renderPanel)
    else
        panelAnimating = true
        panelStartTick = getTickCount()
        panelStartY = (sh - panelH) / 2
        panelEndY = sh
        panelAlpha = 1
        setTimer(function()
            panelVisible = false
            removeEventHandler("onClientRender", root, renderPanel)
            showCursor(false)
        end, panelDuration, 1)
    end
end

function renderPanel()
    if not panelVisible and not panelAnimating then return end

    local now = getTickCount()
    local progress = math.min((now - panelStartTick) / panelDuration, 1)

    if panelAnimating then
        panelCurrentY = interpolateBetween(
            panelStartY, 0, 0,
            panelEndY, 0, 0,
            progress,
            "OutBack"
        )
        panelAlpha = progress
        if progress == 1 then
            panelAnimating = false
        end
    end

    if not isCursorShowing() then showCursor(true) end

    local x = (sw - panelW) / 2
    local y = panelCurrentY

    local cx, cy = getCursorPosition()
    if cx and cy then
        cx = cx * sw
        cy = cy * sh
    end

    dxDrawImage(x, y, panelW, panelH, bg, 0, 0, 0, tocolor(255,255,255,255 * panelAlpha))

    dxDrawImage(
        x + panelW/2 - (150*sx)/2 + 5*sx, 
        y + 10*sy, 
        120*sx, 
        120*sy, 
        logo, 
        0,0,0,
        tocolor(255,255,255,255 * panelAlpha)
    )

    dxDrawText(
        "Panel Ejercito Nacional — Colombia Reals",
        x, y + 100*sy,
        x + panelW, y + 210*sy,
        tocolor(255,255,255,255 * panelAlpha),
        1, fontTitle, "center", "center"
    )

    local closeX = x + panelW - 45*sx
    local closeY = y + 20*sy
    local closeW, closeH = 25*sx, 25*sy

    local hoverClose = cx and cy and cx >= closeX and cx <= closeX + closeW and cy >= closeY and cy <= closeY + closeH

    if hoverClose then
        dxDrawImage(closeX, closeY, closeW, closeH, leave, 0, 0, 0, tocolor(255,60,60,255 * panelAlpha))
    else
        dxDrawImage(closeX, closeY, closeW, closeH, leave, 0, 0, 0, tocolor(255,255,255,255 * panelAlpha))
    end

    buttons = {close = {x = closeX, y = closeY, w = closeW, h = closeH}}

    local function drawButton(id, text, bx, by)
        local bw, bh = 250*sx, 55*sy

        local hover = cx and cy and cx >= bx and cx <= bx + bw and cy >= by and cy <= by + bh

        if id == "volver" and hover then
            dxDrawImage(bx, by, bw, bh, button, 0, 0, 0, tocolor(255,60,60,255 * panelAlpha))
        else
            dxDrawImage(bx, by, bw, bh, button, 0, 0, 0, tocolor(255,255,255,255 * panelAlpha))
        end

        dxDrawText(text, bx, by, bx + bw, by + bh, tocolor(0,0,0,255 * panelAlpha), 1, font, "center", "center")
        buttons[id] = {x = bx, y = by, w = bw, h = bh}
    end

    if activeMenu == "main" then
        local bx1 = x + 80*sx
        local bx2 = x + 370*sx
        local y1 = y + 240*sy
        local y2 = y + 315*sy

        drawButton("armas", "Armas", bx1, y1)
        drawButton("cargas", "Cargas", bx2, y1)
        drawButton("utiles", "Utiles", bx1, y2)
        drawButton("duty", "Duty", bx2, y2)

    elseif activeMenu == "armas" then
        local baseY = y + 190*sy
        drawButton("m4", "M4", x + 225*sx, baseY)
        drawButton("deagle", "Deagle", x + 225*sx, baseY + 70*sy)
        drawButton("mp5", "MP5", x + 225*sx, baseY + 140*sy)
        drawButton("volver", "Volver", x + 225*sx, baseY + 220*sy)

    elseif activeMenu == "cargas" then
        local baseY = y + 190*sy
        drawButton("m4ammo", "Cargas M4", x + 225*sx, baseY)
        drawButton("deagleammo", "Cargas Deagle", x + 225*sx, baseY + 70*sy)
        drawButton("mp5ammo", "Cargas MP5", x + 225*sx, baseY + 140*sy)
        drawButton("volver", "Volver", x + 225*sx, baseY + 220*sy)

    elseif activeMenu == "utiles" then
        local baseY = y + 210*sy
        drawButton("esposas", "Esposas", x + 225*sx, baseY)
        drawButton("credenciales", "Credenciales", x + 225*sx, baseY + 70*sy)
        drawButton("volver", "Volver", x + 225*sx, baseY + 150*sy)
    end

    dxDrawText(
        "Colombia Reals | V3",
        x, y + panelH - 35*sy,
        x + panelW, y + panelH - 10*sy,
        tocolor(167, 255, 140,255 * panelAlpha),
        1, font, "center", "center"
    )
end

addEventHandler("onClientClick", root,
    function(btn, state, cx, cy)
        if btn ~= "left" or state ~= "up" or not panelVisible then return end
        for id, b in pairs(buttons) do
            if cx >= b.x and cx <= b.x + b.w and cy >= b.y and cy <= b.y + b.h then
                if id == "close" then
                    showPanel(false)
                elseif id == "volver" then
                    activeMenu = "main"
                elseif id == "armas" then
                    activeMenu = "armas"
                elseif id == "cargas" then
                    activeMenu = "cargas"
                elseif id == "utiles" then
                    activeMenu = "utiles"
                elseif id == "duty" then
                    triggerServerEvent("ejc:toggleDuty", localPlayer)
                elseif id == "m4" or id == "deagle" or id == "mp5" then
                    triggerServerEvent("ejc:giveWeapon", localPlayer, id)
                elseif id == "m4ammo" then
                    triggerServerEvent("ejc:giveAmmo", localPlayer, "m4")
                elseif id == "deagleammo" then
                    triggerServerEvent("ejc:giveAmmo", localPlayer, "deagle")
                elseif id == "mp5ammo" then
                    triggerServerEvent("ejc:giveAmmo", localPlayer, "mp5")
                elseif id == "esposas" then
                    triggerServerEvent("ejc:giveItem", localPlayer, "esposas")
                elseif id == "credenciales" then
                    triggerServerEvent("ejc:giveItem", localPlayer, "credenciales")
                end
                break
            end
        end
    end
)

addEventHandler("onClientMarkerHit", marker,
    function(hitPlayer, dim)
        if hitPlayer ~= localPlayer or not dim then return end
        if getElementInterior(localPlayer) ~= panelMarkerInterior or getElementDimension(localPlayer) ~= panelMarkerDimension then
            exports["crp_notify"]:AddDefault("error", "Colombia Reals", "Debes estar en interior 18 y dimension 30 para acceder al panel.")
            return
        end
        showPanel(true)
    end
)