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

local bg = dxCreateTexture("modules/panel_pd/img/rectangle.png", "dxt5")
local leave = dxCreateTexture("modules/panel_pd/img/leave.png")
local button = dxCreateTexture("modules/panel_pd/img/button.png", "dxt5")
local inputImg = dxCreateTexture("modules/panel_pd/img/input.png", "dxt5")
local logo = dxCreateTexture("modules/panel_pd/img/logo.png")
local font = dxCreateFont("modules/panel_pd/fonts/sfprodisplay-bold.ttf", 14*sy)
local fontTitle = dxCreateFont("modules/panel_pd/fonts/sfprodisplay-bold.ttf", 22*sy)

local activeMenu = "main"
local buttons = {}

local selectedAmmo = nil
local ammoFocused = nil
local ammoInputs = {
    m4 = { texto = "", focused = false },
    deagle = { texto = "", focused = false },
    mp5 = { texto = "", focused = false },
}

function limpiarFocoAmmo()
    if ammoFocused then
        ammoFocused.focused = false
        ammoFocused = nil
    end
end

function establecerFocoAmmo(weapon)
    limpiarFocoAmmo()
    local inp = ammoInputs[weapon]
    if inp then
        inp.focused = true
        ammoFocused = inp
    end
end

function realizarObtencion()
    if not selectedAmmo then return end
    local inp = ammoInputs[selectedAmmo]
    local val = tonumber(inp.texto) or 0
    if val < 1 then val = 1 end
    if val > 8 then val = 8 end
    triggerServerEvent("pd:giveAmmo", localPlayer, selectedAmmo, val)
    selectedAmmo = nil
    limpiarFocoAmmo()
    for _, w in pairs(ammoInputs) do w.texto = "" end
end

local marker = createMarker(240.7998046875, 112.8984375, 1003.21875 - 1, "cylinder", 1.5, 0, 100, 255, 255)
setElementInterior(marker, 10)
setElementDimension(marker, 981)

function showPanel(state)
    if state then
        panelVisible = true
        showCursor(true)
        panelAnimating = true
        panelStartTick = getTickCount()
        panelStartY = sh
        panelEndY = (sh - panelH) / 2
        panelAlpha = 0
        activeMenu = "main"
        selectedAmmo = nil
        limpiarFocoAmmo()
        for _, w in pairs(ammoInputs) do w.texto = "" end
        addEventHandler("onClientRender", root, renderPanel)
    else
        panelAnimating = true
        panelStartTick = getTickCount()
        panelStartY = (sh - panelH) / 2
        panelEndY = sh
        panelAlpha = 1
        selectedAmmo = nil
        limpiarFocoAmmo()
        for _, w in pairs(ammoInputs) do w.texto = "" end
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
        x + panelW/2 - (160*sx)/2, 
        y + 10*sy, 
        160*sx, 
        160*sy, 
        logo, 
        0,0,0,
        tocolor(255,255,255,255 * panelAlpha)
    )

    dxDrawText(
        "Panel Policial — Colombia Reals",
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

        if hover then
            dxDrawImage(bx, by, bw, bh, button, 0, 0, 0, tocolor(255,60,60,255 * panelAlpha))
        else
            dxDrawImage(bx, by, bw, bh, button, 0, 0, 0, tocolor(255,255,255,255 * panelAlpha))
        end

        dxDrawText(text, bx, by, bx + bw, by + bh, tocolor(255,255,255,255 * panelAlpha), 1, font, "center", "center")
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
        local bx = x + 225*sx
        local bw, bh = 250*sx, 55*sy

        drawButton("m4ammo", "Cargas M4", bx, baseY)
        drawButton("deagleammo", "Cargas Deagle", bx, baseY + 70*sy)
        drawButton("mp5ammo", "Cargas MP5", bx, baseY + 140*sy)
        drawButton("volver", "Volver", bx, baseY + 220*sy)

        if selectedAmmo then
            local by
            if selectedAmmo == "m4" then by = baseY
            elseif selectedAmmo == "deagle" then by = baseY + 70*sy
            elseif selectedAmmo == "mp5" then by = baseY + 140*sy
            end

            if by then
                local inputW, inputH = 70*sx, bh
                local inputX = bx + bw + 15*sx
                local inputY = by

                local inp = ammoInputs[selectedAmmo]
                local hoverInput = cx and cy and cx >= inputX and cx <= inputX + inputW and cy >= inputY and cy <= inputY + inputH

                dxDrawImage(inputX, inputY, inputW, inputH, inputImg, 0, 0, 0, tocolor(255,255,255,255 * panelAlpha))

                local placeholder = "1-8"
                local mostrar = inp.texto ~= "" and inp.texto or placeholder
                local colorTexto = inp.texto ~= "" and tocolor(255,255,255,255 * panelAlpha) or tocolor(180,180,180,160 * panelAlpha)
                dxDrawText(mostrar, inputX, inputY, inputX + inputW, inputY + inputH, colorTexto, 1, font, "center", "center")

                if inp.focused and (getTickCount() % 1000 < 500) then
                    local textW = inp.texto ~= "" and dxGetTextWidth(inp.texto, 1, font) or 0
                    local caretX = inputX + inputW/2 + textW/2 + 3*sx
                    dxDrawLine(caretX, inputY + inputH*0.25, caretX, inputY + inputH*0.75, tocolor(255,255,255,255 * panelAlpha), 1)
                end

                local obtenerW, obtenerH = 100*sx, 40*sy
                local obtenerX = inputX + (inputW - obtenerW)/2
                local obtenerY = inputY + inputH + 10*sy
                local hoverObtener = cx and cy and cx >= obtenerX and cx <= obtenerX + obtenerW and cy >= obtenerY and cy <= obtenerY + obtenerH

                if hoverObtener then
                    dxDrawImage(obtenerX, obtenerY, obtenerW, obtenerH, button, 0, 0, 0, tocolor(255,60,60,255 * panelAlpha))
                else
                    dxDrawImage(obtenerX, obtenerY, obtenerW, obtenerH, button, 0, 0, 0, tocolor(255,255,255,255 * panelAlpha))
                end
                dxDrawText("Obtener", obtenerX, obtenerY, obtenerX + obtenerW, obtenerY + obtenerH, tocolor(255,255,255,255 * panelAlpha), 1, font, "center", "center")

                buttons["ammoinput"] = {x = inputX, y = inputY, w = inputW, h = inputH}
                buttons["obtener"] = {x = obtenerX, y = obtenerY, w = obtenerW, h = obtenerH}
            end
        end

    elseif activeMenu == "utiles" then
        local baseY = y + 210*sy
        drawButton("esposas", "Esposas", x + 225*sx, baseY)
        drawButton("credenciales", "Credenciales", x + 225*sx, baseY + 70*sy)
        drawButton("volver", "Volver", x + 225*sx, baseY + 150*sy)
    end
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
                    selectedAmmo = nil
                    limpiarFocoAmmo()
                elseif id == "armas" then
                    activeMenu = "armas"
                elseif id == "cargas" then
                    activeMenu = "cargas"
                elseif id == "utiles" then
                    activeMenu = "utiles"
                elseif id == "duty" then
                    triggerServerEvent("pd:toggleDuty", localPlayer)
                elseif id == "m4" or id == "deagle" or id == "mp5" then
                    triggerServerEvent("pd:giveWeapon", localPlayer, id)
                elseif id == "m4ammo" or id == "deagleammo" or id == "mp5ammo" then
                    local weapon = id:gsub("ammo", "")
                    if selectedAmmo == weapon then
                        selectedAmmo = nil
                        limpiarFocoAmmo()
                    else
                        selectedAmmo = weapon
                        establecerFocoAmmo(weapon)
                    end
                elseif id == "ammoinput" then
                    if selectedAmmo then
                        establecerFocoAmmo(selectedAmmo)
                    end
                elseif id == "obtener" then
                    realizarObtencion()
                elseif id == "esposas" then
                    triggerServerEvent("pd:giveItem", localPlayer, "esposas")
                elseif id == "credenciales" then
                    triggerServerEvent("pd:giveItem", localPlayer, "credenciales")
                end
                break
            end
        end
    end
)

addEventHandler("onClientCharacter", root,
    function(character)
        if not panelVisible or not ammoFocused or not ammoFocused.focused then return end
        local n = tonumber(character)
        if not n or n < 1 or n > 8 then return end
        if ammoFocused.texto ~= "" then return end
        ammoFocused.texto = character
    end
)

addEventHandler("onClientKey", root,
    function(tecla, press)
        if not panelVisible or not press then return end
        if ammoFocused and ammoFocused.focused then
            if tecla == "backspace" then
                ammoFocused.texto = ""
            elseif tecla == "return" then
                realizarObtencion()
            end
        end
    end
)

addEventHandler("onClientMarkerHit", marker,
    function(hitPlayer, dim)
        if hitPlayer ~= localPlayer or not dim then return end
        if getElementDimension(localPlayer) ~= 981 then
            exports["crp_notify"]:AddDefault("error", "Colombia Reals", "Debes estar en la comisaria para acceder al panel policial.")
            return
        end
        showPanel(true)
    end
)