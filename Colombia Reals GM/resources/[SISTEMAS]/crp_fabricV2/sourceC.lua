local screenW, screenH = guiGetScreenSize()
local scale = (screenH / 1080) * 0.98
local sx, sy = screenW/1366, screenH/768
local visible = false
local selected = 1
local scroll = 0
local fabricaActual = "normal"
local recipesAll = nil
local recipeIndexMap = nil
local recipes = {
    {
        id = "info",
        name = "Informacion",
        desc = "Esta fabrica esta destinada a civiles y trabajadores independientes que no pertenecen a una faccion ilegal.\n\nDesventajas:\n- Cobro por fabricacion adicional a los materiales.\n- Horario de fabricacion mas corto (2 PM a 7 PM).\n- Menos posibilidades de salir vivo.\n\nEn cambio, la otra fabrica no cobra pero exige pertenecer a una faccion ilegal.",
        icon = "assets/imgs/info.png",
        isInfo = true,
        mats = {}
    },

    {
        id = "ak47",
        name = "Ak-47",
        desc = "Fusil de asalto calibre 7.62mm, potente y de gran alcance.",
        icon = "assets/imgs/ak.png",
        time = 15,
        price = 10000000,
        outputType = "weapon",
        outputId = 30,
        mats = {
            { id = 110, name = "Culata ak-47", need = 1 },
            { id = 112, name = "Cañon ak-47", need = 1 }
        }
    },
    {
        id = "colt45",
        name = "Colt-45",
        desc = "Pistola semiautomatica calibre .45, ligera y precisa.",
        icon = "assets/imgs/colt.png",
        time = 10,
        price = 4000000,
        outputType = "weapon",
        outputId = 22,
        mats = {
            { id = 113, name = "Cañon colt", need = 1 },
            { id = 114, name = "Culata colt", need = 1 }
        }
    },
    {
        id = "tec9",
        name = "Tec-9",
        desc = "Pistola ametralladora compacta, alta cadencia de disparo.",
        icon = "assets/imgs/tec.png",
        time = 12,
        price = 7000000,
        outputType = "weapon",
        outputId = 32,
        mats = {
            { id = 120, name = "Cuerpo tec-9", need = 1 },
            { id = 122, name = "Cañon tec-9", need = 1 }
        }
    },
    {
        id = "cargador_tec9",
        name = "Cargador Tec-9",
        desc = "Cargador para pistola ametralladora Tec-9.",
        icon = "assets/imgs/cr_charger2.png",
        time = 5,
        price = 4000000,
        outputType = "item",
        outputId = 43,
        outputValue = 32,
        outputQty = 50,
        mats = {
            { id = 106, name = "Hierro", need = 5 },
            { id = 125, name = "Plomo", need = 5 }
        }
    },
    {
        id = "cargador_ak47",
        name = "Cargador Ak-47",
        desc = "Cargador de 30 balas para fusil de asalto Ak-47.",
        icon = "assets/imgs/cr_charger.png",
        time = 6,
        price = 6000000,
        outputType = "item",
        outputId = 43,
        outputValue = 30,
        outputQty = 30,
        mats = {
            { id = 106, name = "Hierro", need = 6 },
            { id = 125, name = "Plomo", need = 6 }
        }
    },
    {
        id = "cargador_colt",
        name = "Cargador Colt-45",
        desc = "Cargador para pistola Colt-45.",
        icon = "assets/imgs/cr_charger3.png",
        time = 4,
        price = 2000000,
        outputType = "item",
        outputId = 43,
        outputValue = 22,
        outputQty = 12,
        mats = {
            { id = 106, name = "Hierro", need = 4 },
            { id = 125, name = "Plomo", need = 4 }
        }
    }
}

recipesAll = recipes

local fontBold = dxCreateFont("assets/fonts/Poppins-Bold.ttf", 36) or "default-bold"
local fontRegular = dxCreateFont("assets/fonts/Poppins-Regular.ttf", 22) or "default"

local typewriterStart = 0
local typewriterCharsPerSec = 35
local textures = {}
local buttons = {}
local crafting = { active = false, start = 0, duration = 0, name = "", progress = 0 }
local fadeStart = 0
local fadeDuration = 400
local recipeChangeStart = 0
local fabricaResName = getResourceName(getThisResource())
local fabricaWorldAttached = {}

local CCN_RECIPE_IDS = {
    ak47 = true,
    cargador_ak47 = true,
}

local function applyRecipeMode()
    if fabricaActual == "ccn" then
        recipes = {}
        recipeIndexMap = {}
        for i, r in ipairs(recipesAll) do
            if r.isInfo or CCN_RECIPE_IDS[r.id] then
                recipes[#recipes + 1] = r
                recipeIndexMap[#recipes] = i
            end
        end
    else
        recipes = recipesAll
        recipeIndexMap = nil
    end
end

function s(v)
    return math.max(1, math.floor(v * scale + 0.5))
end



function formatNumber(number)
    local formatted = tostring(number)
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then
            break
        end
    end
    return formatted
end

function loadTextures()
    textures.bg = dxCreateTexture("assets/UI/rectangle1.png", "dxt5", false, "clamp")
    textures.colLeft = dxCreateTexture("assets/UI/rectangle2.png", "dxt5", false, "clamp")
    textures.colCenter = dxCreateTexture("assets/UI/rectangle3.png", "dxt5", false, "clamp")
    textures.rowBg = dxCreateTexture("assets/UI/rectangle6.png", "dxt5", false, "clamp")
    textures.slotBg = dxCreateTexture("assets/UI/rectangle_items.png", "dxt5", false, "clamp")
    textures.previewBg = dxCreateTexture("assets/UI/rectangle_product.png", "dxt5", false, "clamp")
    textures.btn = dxCreateTexture("assets/UI/button.png", "dxt5", false, "clamp")

    textures.recipeIcons = {}
    for i, r in ipairs(recipesAll or recipes) do
        if r.icon then
            textures.recipeIcons[r.id] = dxCreateTexture(r.icon, "dxt5", false, "clamp")
        end
    end

    textures.matIcons = {}
    for _, r in ipairs(recipesAll or recipes) do
        for _, m in ipairs(r.mats) do
            if not textures.matIcons[m.id] then
                local matIconPath = exports.items:getImage(m.id) or ":items/images/" .. m.id .. ".png"
                textures.matIcons[m.id] = dxCreateTexture(matIconPath, "dxt5", false, "clamp")
            end
        end
    end
end

function destroyTextures()
    for k, v in pairs(textures) do
        if k == "recipeIcons" or k == "matIcons" then
            for _, tex in pairs(v) do
                if isElement(tex) then
                    destroyElement(tex)
                end
            end
        elseif isElement(v) then
            destroyElement(v)
        end
    end
    textures = {}
end

function pointInRect(mx, my, rx, ry, rw, rh)
    return mx >= rx and mx <= rx + rw and my >= ry and my <= ry + rh
end

function countPlayerItemsC(itemId)
    local count = 0
    local pItems = exports.items:get(localPlayer)
    if pItems then
        for _, v in ipairs(pItems) do
            if v.item == itemId then
                count = count + 1
            end
        end
    end
    return count
end

function render()
    if not visible then return end
    buttons = {}

    local mx, my = 0, 0
    if isCursorShowing() then
        local cx, cy = getCursorPosition()
        mx, my = cx * screenW, cy * screenH
    end

    local fadeAlpha = 255
    if fadeStart then
        local elapsed = getTickCount() - fadeStart
        local progress = elapsed / fadeDuration
        if progress < 1 then
            fadeAlpha = interpolateBetween(0, 0, 0, 255, 0, 0, progress, "Linear")
        else
            fadeAlpha = 255
        end
    end

    local matAlpha = fadeAlpha
    if recipeChangeStart then
        local elapsed = getTickCount() - recipeChangeStart
        local progress = elapsed / 250
        if progress < 1 then
            matAlpha = fadeAlpha * progress
        end
    end

    local pw = s(1072)
    local ph = s(672)
    local px = (screenW - pw) / 2
    local py = (screenH - ph) / 2

    dxDrawImage(px, py, pw, ph, textures.bg, 0, 0, 0, tocolor(255, 255, 255, fadeAlpha))
    dxDrawText("FABRICA DE ARMAS | CLR", px, py + s(20), px + pw, py + s(60), tocolor(255, 255, 255, fadeAlpha), 0.6 * sx, fontBold, "center", "center")

    local leftX = px + s(32)
    local leftY = py + s(88)
    local leftW = s(264)
    local leftH = s(553)
    dxDrawImage(leftX, leftY, leftW, leftH, textures.colLeft, 0, 0, 0, tocolor(255, 255, 255, fadeAlpha))

    dxDrawText("RECETAS", leftX, leftY + s(15), leftX + leftW, leftY + s(45), tocolor(255, 255, 255, fadeAlpha), 0.45 * sx, fontBold, "center", "center")

    local itY = leftY + s(60)
    local itH = s(65)
    local itGap = s(10)
    local rowW = s(238)
    local rowX = leftX + (leftW - rowW) / 2

    local maxVisible = 6
    if scroll > #recipes - maxVisible then
        scroll = math.max(0, #recipes - maxVisible)
    end

    for idx = 1, maxVisible do
        local i = idx + scroll
        local r = recipes[i]
        if r then
            local ry = itY + (idx - 1) * (itH + itGap)
            local isSel = (i == selected)
            local isHot = pointInRect(mx, my, rowX, ry, rowW, itH)
            
            local alpha = isSel and 255 or (isHot and 200 or 150)
            dxDrawImage(rowX, ry, rowW, itH, textures.rowBg, 0, 0, 0, tocolor(255, 255, 255, alpha * (fadeAlpha / 255)))
            
            if isSel then
                dxDrawRectangle(rowX + s(5), ry + s(5), s(4), itH - s(10), tocolor(200, 30, 30, fadeAlpha))
            end

            local iconTexture = textures.recipeIcons[r.id]
            if iconTexture then
                dxDrawImage(rowX + s(15), ry + s(12), s(40), s(40), iconTexture, 0, 0, 0, tocolor(255, 255, 255, fadeAlpha))
            end
            
            dxDrawText(r.name, rowX + s(65), ry, rowX + rowW - s(10), ry + itH, tocolor(255, 255, 255, fadeAlpha), 0.4 * sx, fontRegular, "left", "center")
            
            table.insert(buttons, { id = "recipe_" .. i, x = rowX, y = ry, w = rowW, h = itH })
        end
    end

    local centerX = px + s(320)
    local centerY = py + s(88)
    local centerW = s(467)
    local centerH = s(553)
    dxDrawImage(centerX, centerY, centerW, centerH, textures.colCenter, 0, 0, 0, tocolor(255, 255, 255, fadeAlpha))

    dxDrawText("PANEL DE CRAFTEO", centerX, centerY + s(15), centerX + centerW, centerY + s(45), tocolor(255, 255, 255, fadeAlpha), 0.45 * sx, fontBold, "center", "center")

    local activeRecipe = recipes[selected]
    if activeRecipe then
        if activeRecipe.isInfo then
            local titulo = "REGULACIONES CIVILES"
            if fabricaActual == "ilegal" then
                titulo = "REGULACIONES ILEGALES"
            elseif fabricaActual == "guette" then
                titulo = "MANSION GUETTE"
            elseif fabricaActual == "ccn" then
                titulo = "FABRICA CCN"
            end
            dxDrawText(titulo, centerX, centerY + s(40), centerX + centerW, centerY + s(70), tocolor(200, 30, 30, matAlpha), 0.5 * sx, fontBold, "center", "top")
            
            local infoY = centerY + s(100)
            local infoW = centerW - s(60)
            local infoX = centerX + s(30)
            
            local infoText
            if fabricaActual == "ccn" then
                infoText = "Mesa de fabricacion CCN (faccion 68).\n\nRecetas disponibles:\n- AK-47\n- Cargador AK-47\n\nVentajas:\n- Sin cobro por fabricacion (solo materiales).\n- Disponible en cualquier horario.\n- Sin requisito de policias en linea.\n\nAcceso: todos los miembros de la faccion."
            elseif fabricaActual == "guette" then
                infoText = "Mesa privada de la Mansion Guette.\n\nVentajas:\n- Sin cobro por fabricacion (solo materiales).\n- Disponible en cualquier horario.\n- Sin requisito de policias en linea.\n\nAcceso del dueno y de invitados con llave."
            elseif fabricaActual == "ilegal" then
                infoText = "Esta mesa de fabricacion es exclusiva para miembros de facciones ilegales oficiales.\n\nVentajas:\n- Sin cobro por fabricacion (solo materiales).\n- Horario extendido (11 AM a 10:30 PM).\n- Mayor seguridad al estar en zona controlada.\n\nRequisito: Pertenecer a una faccion ilegal oficial."
            else
                infoText = "Esta mesa de fabricacion esta habilitada para civiles e independientes que no forman parte de una faccion ilegal oficial.\n\nAl no pertenecer a una organizacion delictiva registrada, usted cuenta con las siguientes regulaciones y desventajas:\n\n- Cobro por fabricacion adicional a los materiales.\n- Horario de fabricacion mas corto (2 PM a 7 PM).\n- Menos posibilidades de salir vivo.\n\nEn cambio, la otra fabrica no cobra tarifas pero exige pertenecer a una faccion ilegal oficial para poder ser utilizada."
            end
            dxDrawText(infoText, infoX, infoY, infoX + infoW, centerY + centerH - s(40), tocolor(220, 220, 220, matAlpha), 0.38 * sx, fontRegular, "left", "top", false, true)
        else
            dxDrawText("MATERIALES REQUERIDOS", centerX, centerY + s(75), centerX + centerW, centerY + s(95), tocolor(180, 180, 180, matAlpha), 0.4 * sx, fontRegular, "center", "top")

            local numMats = #activeRecipe.mats
            local slotS = s(76)
            local slotGap = s(24)
            local totalW = numMats * slotS + (numMats - 1) * slotGap
            local startSlotX = centerX + (centerW - totalW) / 2
            local slotY = centerY + s(110)

            for i, m in ipairs(activeRecipe.mats) do
                local slotX = startSlotX + (i - 1) * (slotS + slotGap)
                
                dxDrawImage(slotX, slotY, slotS, slotS, textures.slotBg, 0, 0, 0, tocolor(255, 255, 255, matAlpha))
                
                local matTexture = textures.matIcons[m.id]
                if matTexture then
                    dxDrawImage(slotX + s(12), slotY + s(12), slotS - s(24), slotS - s(24), matTexture, 0, 0, 0, tocolor(255, 255, 255, matAlpha))
                end

                local have = countPlayerItemsC(m.id)
                local need = m.need

                local countText = have .. " / " .. need
                local countColor = (have >= need) and tocolor(80, 220, 80, matAlpha) or tocolor(220, 80, 80, matAlpha)
                dxDrawText(countText, slotX, slotY + slotS + s(5), slotX + slotS, slotY + slotS + s(25), countColor, 0.4 * sx, fontBold, "center", "top")
            end

            dxDrawText("TIEMPO ESTIMADO: " .. activeRecipe.time .. "s", centerX, centerY + s(250), centerX + centerW, centerY + s(270), tocolor(180, 180, 180, matAlpha), 0.4 * sx, fontRegular, "center", "top")
            if activeRecipe.price and activeRecipe.price > 0 then
                if fabricaActual == "ilegal" or fabricaActual == "guette" or fabricaActual == "ccn" then
                    dxDrawText("COSTO: Gratis", centerX, centerY + s(280), centerX + centerW, centerY + s(300), tocolor(100, 220, 100, matAlpha), 0.4 * sx, fontRegular, "center", "top")
                else
                    dxDrawText("COSTO: $" .. formatNumber(activeRecipe.price), centerX, centerY + s(280), centerX + centerW, centerY + s(300), tocolor(100, 220, 100, matAlpha), 0.4 * sx, fontRegular, "center", "top")
                end
            end

            local btnW = s(336)
            local btnH = s(51)
            local btnX = centerX + (centerW - btnW) / 2
            local btnY = centerY + centerH - btnH - s(40)

            local isBtnHot = pointInRect(mx, my, btnX, btnY, btnW, btnH)
            local btnAlpha = isBtnHot and 255 or 200
            dxDrawImage(btnX, btnY, btnW, btnH, textures.btn, 0, 0, 0, tocolor(255, 255, 255, btnAlpha * (fadeAlpha / 255)))
            
            dxDrawText("FABRICAR", btnX, btnY, btnX + btnW, btnY + btnH, tocolor(255, 255, 255, fadeAlpha), 0.45 * sx, fontBold, "center", "center")
            
            table.insert(buttons, { id = "craft", x = btnX, y = btnY, w = btnW, h = btnH })
        end
    end

    if activeRecipe and not activeRecipe.isInfo then
        local rightX = px + s(811)
        local rightY = py + s(88)
        local rightW = s(225)
        local rightH = s(553)

        dxDrawText("PRODUCTO FINAL", rightX, rightY + s(15), rightX + rightW, rightY + s(45), tocolor(255, 255, 255, fadeAlpha), 0.45 * sx, fontBold, "center", "center")

        dxDrawImage(rightX, rightY + s(60), rightW, rightW, textures.previewBg, 0, 0, 0, tocolor(255, 255, 255, fadeAlpha))
        
        local activeIconTexture = textures.recipeIcons[activeRecipe.id]
        if activeIconTexture then
            dxDrawImage(rightX + s(25), rightY + s(60) + s(25), rightW - s(50), rightW - s(50), activeIconTexture, 0, 0, 0, tocolor(255, 255, 255, fadeAlpha))
        end

        dxDrawText(activeRecipe.name, rightX, rightY + s(60) + rightW + s(20), rightX + rightW, rightY + s(60) + rightW + s(50), tocolor(200, 30, 30, fadeAlpha), 0.45 * sx, fontBold, "center", "top")

        local fullText = activeRecipe.desc
        local elapsed = (getTickCount() - typewriterStart) / 1000
        local charsToShow = math.floor(elapsed * typewriterCharsPerSec)
        if charsToShow > #fullText then charsToShow = #fullText end
        local visibleText = string.sub(fullText, 1, charsToShow)

        dxDrawText(visibleText, rightX + s(10), rightY + s(60) + rightW + s(60), rightX + rightW - s(10), rightY + rightH - s(10), tocolor(180, 180, 180, fadeAlpha), 0.38 * sx, fontRegular, "center", "top", false, true)
    end
end

function click(button, state)
    if not visible or button ~= "left" or state ~= "down" then return end
    local cx, cy = getCursorPosition()
    if not cx then return end
    local mx, my = cx * screenW, cy * screenH

    for _, btn in ipairs(buttons) do
        if pointInRect(mx, my, btn.x, btn.y, btn.w, btn.h) then
            if btn.id == "craft" then
                local activeRecipe = recipes[selected]
                if activeRecipe then
                    local hasAll = true
                    for _, m in ipairs(activeRecipe.mats) do
                        if countPlayerItemsC(m.id) < m.need then
                            hasAll = false
                        end
                    end
                    
                    if hasAll then
                        if fabricaActual == "normal" then
                            local money = getPlayerMoney(localPlayer)
                            if activeRecipe.price and money < activeRecipe.price then
                                exports.crp_notify:AddError("Mesa de fabricacion", "No tienes suficiente dinero.")
                                return
                            end
                        end
                        local eventName = "crp_fabricV2:startCrafting"
                        if fabricaActual == "ilegal" then
                            eventName = "crp_fabricV2:startCraftingIlegal"
                        elseif fabricaActual == "guette" then
                            eventName = "crp_fabricV2:startCraftingGuette"
                        elseif fabricaActual == "ccn" then
                            eventName = "crp_fabricV2:startCraftingCcn"
                        end
                        local serverIdx = selected
                        if recipeIndexMap and recipeIndexMap[selected] then
                            serverIdx = recipeIndexMap[selected]
                        end
                        triggerServerEvent(eventName, localPlayer, serverIdx)
                    else
                        exports.crp_notify:AddError("Mesa de fabricacion", "No tienes todos los materiales requeridos.")
                    end
                end
            else
                local rIdx = tonumber(btn.id:match("recipe_(%d+)"))
                if rIdx and selected ~= rIdx then
                    selected = rIdx
                    typewriterStart = getTickCount()
                    recipeChangeStart = getTickCount()
                end
            end
            return
        end
    end
end

function cerrarConTecla()
    if visible then
        setVisible(false)
    end
end

function setVisible(state)
    if visible == state then return end
    visible = state
    showCursor(state)
    if state then
        scroll = 0
        fadeStart = getTickCount()
        loadTextures()
        addEventHandler("onClientRender", root, render)
        bindKey("backspace", "down", cerrarConTecla)
    else
        removeEventHandler("onClientRender", root, render)
        destroyTextures()
        unbindKey("backspace", "down", cerrarConTecla)
    end
end

function drawProgressBarOverlay()
    if not crafting.active then return end
    
    local now = getTickCount()
    local elapsed = now - crafting.start
    local progress = math.min(1, elapsed / crafting.duration)
    
    local barW = s(400)
    local barH = s(24)
    local barX = (screenW - barW) / 2
    local barY = screenH - s(120)
    
    dxDrawRectangle(barX, barY, barW, barH, tocolor(20, 20, 20, 220))
    dxDrawRectangle(barX - s(2), barY - s(2), barW + s(4), s(2), tocolor(50, 50, 50, 255))
    dxDrawRectangle(barX - s(2), barY + barH, barW + s(4), s(2), tocolor(50, 50, 50, 255))
    dxDrawRectangle(barX - s(2), barY - s(2), s(2), barH + s(4), tocolor(50, 50, 50, 255))
    dxDrawRectangle(barX + barW, barY - s(2), s(2), barH + s(4), tocolor(50, 50, 50, 255))
    
    dxDrawRectangle(barX + s(2), barY + s(2), (barW - s(4)) * progress, barH - s(4), tocolor(200, 30, 30, 255))
    
    local percent = math.floor(progress * 100)
    local text = "Fabricando " .. crafting.name .. "... (" .. percent .. "%)"
    dxDrawText(text, barX, barY, barX + barW, barY + barH, tocolor(255, 255, 255, 255), 0.4 * sx, fontRegular, "center", "center")
    
    if progress >= 1 then
        crafting.active = false
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    if exports.cr_target then
        local ok1 = exports.cr_target:registerTargetProfile("fabricav2", {
            label = "Mesa de fabricacion",
            subtitle = "Fabrica armas y municion",
            headerIcon = "icon_info",
            parentModelId = 3383,
            maxDistance = 4.0,
            options = {
                { id = "abrir_fabrica", label = "Abrir fabricacion", description = "Acceder a las recetas", icon = "icon_chevron" },
                { id = "cerrar", label = "Cerrar", description = "Cerrar este menu", icon = "icon_close_action", danger = true }
            }
        })
        outputDebugString("[crp_fabricV2] Perfil fabricav2 registrado: " .. tostring(ok1))
    else
        outputDebugString("[crp_fabricV2] ERROR: cr_target no esta disponible")
    end

    addEventHandler("onClientClick", root, click)
    addEventHandler("onClientRender", root, drawProgressBarOverlay)
    setTimer(escanearYAcoplarMarcadores, 400, 1)
end)

addCommandHandler("debugtarget", function()
    local mesas = getElementsByType("object")
    for _, obj in ipairs(mesas) do
        local model = getElementModel(obj)
        if model == 941 or model == 3383 then
            local profile = getElementData(obj, "crp_target:profile")
            outputChatBox("Modelo: " .. model .. " | Int: " .. getElementInterior(obj) .. " | Dim: " .. getElementDimension(obj) .. " | Profile: " .. tostring(profile), 255, 255, 0)
        end
    end
end)

addEventHandler("onClientKey", root, function(button, press)
    if not visible or not press then return end
    
    local maxVisible = 6
    local maxScrollOffset = #recipes - maxVisible
    if maxScrollOffset <= 0 then return end
    
    if isCursorShowing() then
        local cx, cy = getCursorPosition()
        local mx, my = cx * screenW, cy * screenH
        local pw = s(1072)
        local ph = s(672)
        local px = (screenW - pw) / 2
        local py = (screenH - ph) / 2
        local leftX = px + s(32)
        local leftY = py + s(88)
        local leftW = s(264)
        local leftH = s(553)
        if not pointInRect(mx, my, leftX, leftY, leftW, leftH) then
            return
        end
    end

    if button == "mouse_wheel_up" then
        if scroll > 0 then
            scroll = scroll - 1
            cancelEvent()
        end
    elseif button == "mouse_wheel_down" then
        if scroll < maxScrollOffset then
            scroll = scroll + 1
            cancelEvent()
        end
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for marker in pairs(fabricaWorldAttached) do
        desacoplarMarcadorMundo(marker)
    end
    destroyTextures()
    if isElement(fontRegular) then destroyElement(fontRegular) end
    if isElement(fontBold) then destroyElement(fontBold) end
end)

addEvent("crp_fabricV2:abrirPanel", true)
addEventHandler("crp_fabricV2:abrirPanel", root, function()
    fabricaActual = "normal"
    applyRecipeMode()
    selected = 1
    setVisible(true)
    typewriterStart = getTickCount()
    recipeChangeStart = getTickCount()
end)

addEvent("crp_fabricV2:abrirPanelIlegal", true)
addEventHandler("crp_fabricV2:abrirPanelIlegal", root, function()
    fabricaActual = "ilegal"
    applyRecipeMode()
    selected = 1
    setVisible(true)
    typewriterStart = getTickCount()
    recipeChangeStart = getTickCount()
end)

addEvent("crp_fabricV2:abrirPanelGuette", true)
addEventHandler("crp_fabricV2:abrirPanelGuette", root, function()
    fabricaActual = "guette"
    applyRecipeMode()
    selected = 1
    setVisible(true)
    typewriterStart = getTickCount()
    recipeChangeStart = getTickCount()
end)

addEvent("crp_fabricV2:abrirPanelCcn", true)
addEventHandler("crp_fabricV2:abrirPanelCcn", root, function()
    fabricaActual = "ccn"
    applyRecipeMode()
    selected = 1
    scroll = 0
    setVisible(true)
    typewriterStart = getTickCount()
    recipeChangeStart = getTickCount()
end)

addEvent("crp_fabricV2:cerrarPanel", true)
addEventHandler("crp_fabricV2:cerrarPanel", root, function()
    if visible then
        setVisible(false)
    end
end)


addEvent("crp_fabricV2:onCraftingStarted", true)
addEventHandler("crp_fabricV2:onCraftingStarted", root, function(recipeIdx, durationMs)
    local r = (recipesAll or recipes)[recipeIdx]
    if r then
        crafting.active = true
        crafting.start = getTickCount()
        crafting.duration = durationMs
        crafting.name = r.name
        crafting.progress = 0
        setVisible(false)
    end
end)

addEvent("crp_fabricV2:onCraftingFinished", true)
addEventHandler("crp_fabricV2:onCraftingFinished", root, function()
    crafting.active = false
end)

function esFabricaWorldMarker(marker)
    return isElement(marker)
        and getElementType(marker) == "marker"
        and getElementData(marker, "fabricav2:ilegal_marker")
end

function obtenerOpcionesMarcadorFabrica()
    return {
        image = ":" .. fabricaResName .. "/assets/imgs/info.png",
        size = 32,
        iconColor = { 200, 30, 30, 230 },
        auraRGB = { 200, 30, 30 },
        maxDrawDist = 25,
        floorAuraDist = 18,
        showFloorAura = true,
        zOffset = 1.2,
        bounce = 0.25,
        floorRadius = 0.8,
        floorRadiusPulse = 0.25,
        rotationSpeed = 0.8,
    }
end

function acoplarMarcadorMundo(marker, reintentos)
    if not esFabricaWorldMarker(marker) or fabricaWorldAttached[marker] then
        return
    end

    local opts = obtenerOpcionesMarcadorFabrica()
    if not opts then
        return
    end

    local dxRes = getResourceFromName("dx_world_markers")
    if not dxRes or getResourceState(dxRes) ~= "running" then
        reintentos = reintentos or 5
        if reintentos > 0 then
            setTimer(acoplarMarcadorMundo, 500, 1, marker, reintentos - 1)
        end
        return
    end

    local dxw = exports.dx_world_markers
    if not dxw or not dxw.attachWorldIcon then
        reintentos = reintentos or 5
        if reintentos > 0 then
            setTimer(acoplarMarcadorMundo, 500, 1, marker, reintentos - 1)
        end
        return
    end

    if dxw:attachWorldIcon(marker, opts) then
        fabricaWorldAttached[marker] = true
    end
end

function desacoplarMarcadorMundo(marker)
    if marker == nil then
        return
    end
    local dxw = exports.dx_world_markers
    if dxw and dxw.detachWorldIcon then
        dxw:detachWorldIcon(marker)
    end
    fabricaWorldAttached[marker] = nil
end

function escanearYAcoplarMarcadores()
    for _, marker in ipairs(getElementsByType("marker", root, true)) do
        if esFabricaWorldMarker(marker) then
            acoplarMarcadorMundo(marker)
        end
    end
end

addEventHandler("onClientElementStreamIn", root, function()
    if esFabricaWorldMarker(source) then
        acoplarMarcadorMundo(source)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if esFabricaWorldMarker(source) then
        desacoplarMarcadorMundo(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if fabricaWorldAttached[source] then
        desacoplarMarcadorMundo(source)
    end
end)
