local anchoPantalla, altoPantalla = guiGetScreenSize()
local visible = false
local FontTitle = nil
local FontProgreso = nil
local rectangleBase = nil
local itemsList = nil
local itemFinal = nil
local items = nil

local itemsSlots = { nil, nil }
local itemsInventario = {}
local itemsValidos = {
    [75] = true,
    [41] = true,
    [119] = true,
    [74] = true
}

local arrastrandoItem = nil
local origenArrastre = nil
local origenIndex = nil

local fabricandoActivo = false
local fabricandoInicio = 0
local fabricandoDuracion = 0
local fabricandoNombre = ""

function cargarInventario()
    itemsInventario = {}
    local inventario = exports.items:get(localPlayer)
    if inventario then
        for i = 1, #inventario do
            local itemInfo = inventario[i]
            if itemsValidos[itemInfo.item] then
                table.insert(itemsInventario, {
                    item = itemInfo.item,
                    value = itemInfo.value,
                    name = itemInfo.name
                })
            end
        end
    end
end

function renderizarMenu()
    if not visible then
        return
    end
    dxFigmaInit()
    
    dxFigmaImage(678, 371, 538, 338, rectangleBase)
    dxFigmaImage(717, 613, 464, 79, itemsList)
    dxFigmaImage(721, 438, 161, 136, itemFinal)
    dxFigmaImage(960, 438, 105, 89, items)
    dxFigmaImage(1091, 438, 105, 89, items)
    dxFigmaText("Resultado Final", 730, 404, 92, 17, tocolor(255, 255, 255), FontTitle, "left", "center")
    dxFigmaText("Materiales", 1022, 401, 92, 17, tocolor(255, 255, 255), FontTitle, "left", "center")
    
    local id1 = itemsSlots[1] and itemsSlots[1].item
    local id2 = itemsSlots[2] and itemsSlots[2].item
    local recetaValida = nil
    
    if id1 and id2 then
        if (id1 == 75 and id2 == 41) or (id1 == 41 and id2 == 75) then
            recetaValida = { resultado = 20, nombre = "Tussi" }
        elseif (id1 == 119 and id2 == 74) or (id1 == 74 and id2 == 119) then
            recetaValida = { resultado = 21, nombre = "Cocaina" }
        end
    end
    
    if recetaValida then
        local imgResultado = exports.items:getImage(recetaValida.resultado) or ":items/images/" .. recetaValida.resultado .. ".png"
        dxFigmaImage(769, 474, 64, 64, imgResultado)
        dxFigmaText(recetaValida.nombre, 721, 545, 161, 20, tocolor(255, 255, 255), FontTitle, "center", "top")
    end
    
    if itemsSlots[1] then
        local img1 = exports.items:getImage(itemsSlots[1].item) or ":items/images/" .. itemsSlots[1].item .. ".png"
        dxFigmaImage(980, 450, 64, 64, img1)
    end
    
    if itemsSlots[2] then
        local img2 = exports.items:getImage(itemsSlots[2].item) or ":items/images/" .. itemsSlots[2].item .. ".png"
        dxFigmaImage(1111, 450, 64, 64, img2)
    end
    
    local inicioX = 731
    local slotY = 622
    local slotW = 60
    local slotH = 60
    local gap = 15
    
    for i = 1, 6 do
        local x = inicioX + (i - 1) * (slotW + gap)
        if itemsInventario[i] then
            local imgItem = exports.items:getImage(itemsInventario[i].item) or ":items/images/" .. itemsInventario[i].item .. ".png"
            dxFigmaImage(x, slotY, slotW, slotH, imgItem)
        end
    end
    
    if arrastrandoItem then
        local cx, cy = getCursorPosition()
        if cx and cy then
            local mx = cx * anchoPantalla
            local my = cy * altoPantalla
            local imgArrastre = exports.items:getImage(arrastrandoItem.item) or ":items/images/" .. arrastrandoItem.item .. ".png"
            dxDrawImage(mx - obtenerEscalaX(30), my - obtenerEscalaY(30), obtenerEscalaX(60), obtenerEscalaY(60), imgArrastre)
        end
    end
end

function verificarYEnviarReceta()
    local id1 = itemsSlots[1] and itemsSlots[1].item
    local id2 = itemsSlots[2] and itemsSlots[2].item
    if id1 and id2 then
        local recetaValida = nil
        if (id1 == 75 and id2 == 41) or (id1 == 41 and id2 == 75) then
            recetaValida = 1
        elseif (id1 == 119 and id2 == 74) or (id1 == 74 and id2 == 119) then
            recetaValida = 2
        end
        
        if recetaValida then
            toggleMenu(false)
            triggerServerEvent("fabricarDrogas:iniciar", localPlayer, recetaValida)
            itemsSlots = { nil, nil }
        end
    end
end

function clickMenu(boton, estado)
    if boton ~= "left" then
        return
    end
    
    local cx, cy = getCursorPosition()
    if not cx or not cy then
        return
    end
    local mx = cx * anchoPantalla
    local my = cy * altoPantalla
    
    if estado == "down" then
        if posicionMouseEnRectangulo(obtenerEscalaX(960), obtenerEscalaY(438), obtenerEscalaX(105), obtenerEscalaY(89)) then
            if itemsSlots[1] then
                arrastrandoItem = itemsSlots[1]
                origenArrastre = "slot1"
                itemsSlots[1] = nil
            end
            return
        end
        
        if posicionMouseEnRectangulo(obtenerEscalaX(1091), obtenerEscalaY(438), obtenerEscalaX(105), obtenerEscalaY(89)) then
            if itemsSlots[2] then
                arrastrandoItem = itemsSlots[2]
                origenArrastre = "slot2"
                itemsSlots[2] = nil
            end
            return
        end
        
        local inicioX = 731
        local slotY = 622
        local slotW = 60
        local slotH = 60
        local gap = 15
        
        for i = 1, 6 do
            local x = inicioX + (i - 1) * (slotW + gap)
            if posicionMouseEnRectangulo(obtenerEscalaX(x), obtenerEscalaY(slotY), obtenerEscalaX(slotW), obtenerEscalaY(slotH)) then
                if itemsInventario[i] then
                    arrastrandoItem = itemsInventario[i]
                    origenArrastre = "inventario"
                    origenIndex = i
                    table.remove(itemsInventario, i)
                    break
                end
            end
        end
        
    elseif estado == "up" then
        if arrastrandoItem then
            if posicionMouseEnRectangulo(obtenerEscalaX(960), obtenerEscalaY(438), obtenerEscalaX(105), obtenerEscalaY(89)) then
                if itemsSlots[1] then
                    table.insert(itemsInventario, itemsSlots[1])
                end
                itemsSlots[1] = arrastrandoItem
                arrastrandoItem = nil
                verificarYEnviarReceta()
            elseif posicionMouseEnRectangulo(obtenerEscalaX(1091), obtenerEscalaY(438), obtenerEscalaX(105), obtenerEscalaY(89)) then
                if itemsSlots[2] then
                    table.insert(itemsInventario, itemsSlots[2])
                end
                itemsSlots[2] = arrastrandoItem
                arrastrandoItem = nil
                verificarYEnviarReceta()
            else
                table.insert(itemsInventario, arrastrandoItem)
                arrastrandoItem = nil
            end
            origenArrastre = nil
            origenIndex = nil
        end
    end
end

function cerrarConTecla()
    if visible then
        toggleMenu(false)
    end
end

function toggleMenu(estado)
    if visible == estado then
        return
    end
    visible = estado
    showCursor(estado)
    if estado then
        cargarInventario()
        itemsSlots = { nil, nil }
        arrastrandoItem = nil
        origenArrastre = nil
        origenIndex = nil
        
        FontTitle = dxFigmaFont("modules/fabricacion_drogas/assets/fonts/sfprodisplay-bold.ttf", 14)
        rectangleBase = dxFigmaTexture("modules/fabricacion_drogas/assets/UI/rectangle.png", "argb")
        itemsList = dxFigmaTexture("modules/fabricacion_drogas/assets/UI/list.png", "argb")
        itemFinal = dxFigmaTexture("modules/fabricacion_drogas/assets/UI/itemfinal.png", "argb")
        items = dxFigmaTexture("modules/fabricacion_drogas/assets/UI/items.png", "argb")
        
        addEventHandler("onClientRender", root, renderizarMenu)
        addEventHandler("onClientClick", root, clickMenu)
        bindKey("backspace", "down", cerrarConTecla)
    else
        removeEventHandler("onClientRender", root, renderizarMenu)
        removeEventHandler("onClientClick", root, clickMenu)
        unbindKey("backspace", "down", cerrarConTecla)
        
        if isElement(FontTitle) then
            destroyElement(FontTitle)
        end
        if isElement(rectangleBase) then
            destroyElement(rectangleBase)
        end
        if isElement(itemsList) then
            destroyElement(itemsList)
        end
        if isElement(itemFinal) then
            destroyElement(itemFinal)
        end
        if isElement(items) then
            destroyElement(items)
        end
        
        FontTitle = nil
        rectangleBase = nil
        itemsList = nil
        itemFinal = nil
        items = nil
        
        arrastrandoItem = nil
        origenArrastre = nil
        origenIndex = nil
    end
end

function dibujarBarraProgreso()
    if not fabricandoActivo then
        return
    end
    
    local ticksActuales = getTickCount()
    local transcurrido = ticksActuales - fabricandoInicio
    local progreso = math.min(1, transcurrido / fabricandoDuracion)
    
    local anchoBarra = obtenerEscalaX(400)
    local altoBarra = obtenerEscalaY(24)
    local xBarra = (anchoPantalla - anchoBarra) / 2
    local yBarra = altoPantalla - obtenerEscalaY(120)
    
    dxDrawRectangle(xBarra, yBarra, anchoBarra, altoBarra, tocolor(20, 20, 20, 220))
    dxDrawRectangle(xBarra - obtenerEscalaX(2), yBarra - obtenerEscalaY(2), anchoBarra + obtenerEscalaX(4), obtenerEscalaY(2), tocolor(50, 50, 50, 255))
    dxDrawRectangle(xBarra - obtenerEscalaX(2), yBarra + altoBarra, anchoBarra + obtenerEscalaX(4), obtenerEscalaY(2), tocolor(50, 50, 50, 255))
    dxDrawRectangle(xBarra - obtenerEscalaX(2), yBarra - obtenerEscalaY(2), obtenerEscalaX(2), altoBarra + obtenerEscalaY(4), tocolor(50, 50, 50, 255))
    dxDrawRectangle(xBarra + anchoBarra, yBarra - obtenerEscalaY(2), obtenerEscalaX(2), altoBarra + obtenerEscalaY(4), tocolor(50, 50, 50, 255))
    
    dxDrawRectangle(xBarra + obtenerEscalaX(2), yBarra + obtenerEscalaY(2), (anchoBarra - obtenerEscalaX(4)) * progreso, altoBarra - obtenerEscalaY(4), tocolor(200, 30, 30, 255))
    
    local porcentaje = math.floor(progreso * 100)
    local texto = "Fabricando " .. fabricandoNombre .. "... (" .. porcentaje .. "%)"
    
    dxDrawText(texto, xBarra, yBarra, xBarra + anchoBarra, yBarra + altoBarra, tocolor(255, 255, 255, 255), 1, FontProgreso, "center", "center")
    
    if progreso >= 1 then
        fabricandoActivo = false
        removeEventHandler("onClientRender", root, dibujarBarraProgreso)
    end
end

addEvent("fabricarDrogas:abrirPanel", true)
addEventHandler("fabricarDrogas:abrirPanel", root, function()
    toggleMenu(true)
end)

addEvent("fabricarDrogas:cerrarPanel", true)
addEventHandler("fabricarDrogas:cerrarPanel", root, function()
    toggleMenu(false)
end)

addEvent("fabricarDrogas:iniciarProgreso", true)
addEventHandler("fabricarDrogas:iniciarProgreso", root, function(nombre, duracion)
    fabricandoActivo = true
    fabricandoInicio = getTickCount()
    fabricandoDuracion = duracion
    fabricandoNombre = nombre
    removeEventHandler("onClientRender", root, dibujarBarraProgreso)
    addEventHandler("onClientRender", root, dibujarBarraProgreso, false, "low")
end)

addEvent("fabricarDrogas:cancelarProgreso", true)
addEventHandler("fabricarDrogas:cancelarProgreso", root, function()
    fabricandoActivo = false
    removeEventHandler("onClientRender", root, dibujarBarraProgreso)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    FontProgreso = dxCreateFont("modules/fabricacion_drogas/assets/fonts/sfprodisplaylight.otf", 11) or "default"
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isElement(FontProgreso) then
        destroyElement(FontProgreso)
    end
    removeEventHandler("onClientRender", root, dibujarBarraProgreso)
end)
