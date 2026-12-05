local centroX, centroY = guiGetScreenSize()
centroX = centroX * 0.5
centroY = centroY * 0.5
local ultimoClick = 0

local function estaAlt()
    return getKeyState("lalt") or getKeyState("ralt")
end

function raycastVehiculo()
    if getPedOccupiedVehicle(localPlayer) then return nil end
    local cx, cy, cz = getCameraMatrix()
    local wx, wy, wz = getWorldFromScreenPosition(centroX, centroY, 50)
    if not wx then return nil end
    local hit, _, _, _, el = processLineOfSight(cx, cy, cz, wx, wy, wz, true, true, true, true, true, false, false, false, localPlayer)
    if hit and isElement(el) and getElementType(el) == "vehicle" then
        local px, py, pz = getElementPosition(localPlayer)
        local vx, vy, vz = getElementPosition(el)
        if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) <= 8 then
            if getElementInterior(el) == getElementInterior(localPlayer) and getElementDimension(el) == getElementDimension(localPlayer) then
                return el
            end
        end
    end
    return nil
end

function registrarPerfiles()
    if not exports or not exports.cr_target then return end
    if not exports.cr_target.registerTargetProfile then return end

    local opcionCerrar = {
        id = "cerrar",
        label = "Cerrar",
        description = "Cerrar este menu",
        icon = "icon_close_action",
        danger = true,
    }

    local perfiles = {
        vehiculo_dueno = {
            label = "Vehiculo",
            subtitle = "Interacciones disponibles",
            headerIcon = "icon_info",
            maxDistance = 8,
            options = {
                { id = "abrir_maletero", label = "Abrir Maletero", description = "Guardar o sacar cosas del maletero", icon = "target_eye", clientEvent = "vehiculo:abrirMaletero" },
                { id = "abrir_capo", label = "Abrir/Cerrar Capo", description = "Abrir el capo del vehiculo", icon = "target_eye", clientEvent = "vehiculo:abrirCapo" },
                { id = "abrir_blindaje", label = "Blindaje", description = "Abrir panel de blindaje", icon = "target_eye", clientEvent = "vehiculo:abrirBlindaje" },
                opcionCerrar,
            },
        },
        vehiculo_dueno_pd = {
            label = "Vehiculo",
            subtitle = "Interacciones disponibles",
            headerIcon = "icon_info",
            maxDistance = 8,
            options = {
                { id = "abrir_maletero", label = "Abrir Maletero", description = "Guardar o sacar cosas del maletero", icon = "target_eye", clientEvent = "vehiculo:abrirMaletero" },
                { id = "abrir_capo", label = "Abrir/Cerrar Capo", description = "Abrir el capo del vehiculo", icon = "target_eye", clientEvent = "vehiculo:abrirCapo" },
                { id = "revisar_pd", label = "Revisar Maletero (PD)", description = "Revisar contenido del maletero", icon = "target_eye", clientEvent = "vehiculo:revisarPD" },
                { id = "abrir_blindaje", label = "Blindaje", description = "Abrir panel de blindaje", icon = "target_eye", clientEvent = "vehiculo:abrirBlindaje" },
                opcionCerrar,
            },
        },
        vehiculo_publico = {
            label = "Vehiculo",
            subtitle = "Interacciones disponibles",
            headerIcon = "icon_info",
            maxDistance = 8,
            options = {
                { id = "abrir_capo", label = "Abrir Capo", description = "Abrir el capo del vehiculo", icon = "target_eye", clientEvent = "vehiculo:abrirCapo" },
                opcionCerrar,
            },
        },
        vehiculo_pd = {
            label = "Vehiculo",
            subtitle = "Interacciones disponibles",
            headerIcon = "icon_info",
            maxDistance = 8,
            options = {
                { id = "abrir_capo", label = "Abrir Capo", description = "Abrir el capo del vehiculo", icon = "target_eye", clientEvent = "vehiculo:abrirCapo" },
                { id = "revisar_pd", label = "Revisar Maletero (PD)", description = "Revisar contenido del maletero", icon = "target_eye", clientEvent = "vehiculo:revisarPD" },
                opcionCerrar,
            },
        },
        vehiculo_cerrado = {
            label = "Vehiculo Cerrado",
            subtitle = "No puedes acceder porque esta cerrado",
            headerIcon = "icon_info",
            maxDistance = 8,
            options = {
                { id = "forzar_puerta", label = "Forzar Vehiculo", description = "Forzar la cerradura con una palanca", icon = "target_eye", clientEvent = "vehiculo:forzarVehiculo" },
                { id = "info_cerrado", label = "Vehiculo Cerrado", description = "No puedes acceder porque el vehiculo esta cerrado", icon = "target_eye", clientEvent = "vehiculo:sinAccion" },
                opcionCerrar,
            },
        },
    }

    for id, def in pairs(perfiles) do
        exports.cr_target:registerTargetProfile(id, def)
    end

    local function opcionCarpa(puesta)
        if puesta then
            return {
                id = "poner_carpa",
                label = "Quitar carpa",
                description = "Quita la carpa de la Huntley",
                icon = "target_eye",
                clientEvent = "vehiculo:ponerCarpa",
            }
        end
        return {
            id = "poner_carpa",
            label = "Poner carpa",
            description = "Pone la carpa de la Huntley",
            icon = "target_eye",
            clientEvent = "vehiculo:ponerCarpa",
        }
    end
    local opcionCaja = {
        id = "cargar_caja_armas",
        label = "Cargar caja de armas",
        description = "Muestra la siguiente caja, de la 1 a la 38",
        icon = "target_eye",
        clientEvent = "vehiculo:cargarCajaArmas",
    }
    local opcionBajar = {
        id = "bajar_caja_armas",
        label = "Bajar caja de armas",
        description = "Saca una caja y te queda en las manos",
        icon = "target_eye",
        clientEvent = "vehiculo:bajarCajaArmas",
    }
    local opcionMontarPaca = {
        id = "montar_paca",
        label = "Montar paca de coca",
        description = "Sube una paca de tu inventario a la Huntley",
        icon = "target_eye",
        clientEvent = "vehiculo:montarPaca",
    }
    local opcionBajarPaca = {
        id = "bajar_paca",
        label = "Bajar paca de coca",
        description = "Saca una paca de la Huntley a tu inventario",
        icon = "target_eye",
        clientEvent = "vehiculo:bajarPaca",
    }

    local function opcionesCon(base, extras)
        local out = {}
        for i = 1, #base do
            if base[i].id ~= "cerrar" then
                out[#out + 1] = base[i]
            end
        end
        for i = 1, #extras do
            out[#out + 1] = extras[i]
        end
        out[#out + 1] = opcionCerrar
        return out
    end

    for id, def in pairs(perfiles) do
        for carga = 0, 1 do
            for bajar = 0, 1 do
                for carpa = 0, 1 do
                    for montarPaca = 0, 1 do
                        for bajarPaca = 0, 1 do
                            local extras = {}
                            if carga == 1 then
                                extras[#extras + 1] = opcionCaja
                            end
                            if bajar == 1 then
                                extras[#extras + 1] = opcionBajar
                            end
                            if montarPaca == 1 then
                                extras[#extras + 1] = opcionMontarPaca
                            end
                            if bajarPaca == 1 then
                                extras[#extras + 1] = opcionBajarPaca
                            end
                            extras[#extras + 1] = opcionCarpa(carpa == 1)
                            exports.cr_target:registerTargetProfile(id .. "_h" .. carga .. bajar .. carpa .. montarPaca .. bajarPaca, {
                                label = def.label,
                                subtitle = def.subtitle,
                                headerIcon = def.headerIcon,
                                maxDistance = def.maxDistance,
                                options = opcionesCon(def.options, extras),
                            })
                        end
                    end
                end
            end
        end
    end
end

addEventHandler("onClientKey", root, function(key, press)
    if key == "mouse1" and press then
        local now = getTickCount()
        if now - ultimoClick < 300 then return end
        if not estaAlt() then return end
        if getPedOccupiedVehicle(localPlayer) then return end
        local v = raycastVehiculo()
        if v then
            ultimoClick = now
            cancelEvent()
            triggerServerEvent("vehiculo:obtenerPerfil", resourceRoot, v)
        end
    end
end, true, "high+1000")

addEvent("vehiculo:perfilListo", true)
addEventHandler("vehiculo:perfilListo", resourceRoot, function(perfil, vehicle)
    if not isElement(vehicle) then return end
    if not exports or not exports.cr_target or not exports.cr_target.openTargetMenu then return end
    local sw, sh = guiGetScreenSize()
    exports.cr_target:openTargetMenu(perfil, vehicle, sw * 0.5, sh * 0.5)
end)

addEvent("vehiculo:abrirMaletero", true)
addEventHandler("vehiculo:abrirMaletero", root, function(vehicle)
    local id = getElementData(vehicle, "idveh") or (exports.vehicles and exports.vehicles:getIDFromVehicle(vehicle))
    if id then triggerServerEvent("vehiculo:abrirMaleteroServer", resourceRoot, id) end
end)

addEvent("vehiculo:cerrarMaletero", true)
addEventHandler("vehiculo:cerrarMaletero", root, function(vehicle)
    local id = getElementData(vehicle, "idveh") or (exports.vehicles and exports.vehicles:getIDFromVehicle(vehicle))
    if id then triggerServerEvent("vehiculo:cerrarMaleteroServer", resourceRoot, id) end
end)

addEvent("vehiculo:abrirCapo", true)
addEventHandler("vehiculo:abrirCapo", root, function(vehicle)
    local id = getElementData(vehicle, "idveh") or getElementData(vehicle, "mid") or (exports.vehicles and exports.vehicles:getIDFromVehicle(vehicle))
    if id then triggerServerEvent("vehiculo:abrirCapoServer", resourceRoot, id) end
end)

addEvent("vehiculo:revisarPD", true)
addEventHandler("vehiculo:revisarPD", root, function(vehicle)
    local id = getElementData(vehicle, "idveh") or (exports.vehicles and exports.vehicles:getIDFromVehicle(vehicle))
    if id then triggerServerEvent("vehiculo:revisarPDServer", resourceRoot, id) end
end)

addEvent("vehiculo:abrirBlindaje", true)
addEventHandler("vehiculo:abrirBlindaje", root, function(vehicle)
    local id = getElementData(vehicle, "idveh") or (exports.vehicles and exports.vehicles:getIDFromVehicle(vehicle))
    if id then triggerServerEvent("vehiculo:abrirBlindajeServer", resourceRoot, id) end
end)

addEvent("vehiculo:cargarCajaArmas", true)
addEventHandler("vehiculo:cargarCajaArmas", root, function(vehicle)
    if isElement(vehicle) then
        triggerServerEvent("vehiculo:cargarCajaArmasServer", resourceRoot, vehicle)
    end
end)

addEvent("vehiculo:ponerCarpa", true)
addEventHandler("vehiculo:ponerCarpa", root, function(vehicle)
    if isElement(vehicle) then
        triggerServerEvent("vehiculo:ponerCarpaServer", resourceRoot, vehicle)
    end
end)

addEvent("vehiculo:bajarCajaArmas", true)
addEventHandler("vehiculo:bajarCajaArmas", root, function(vehicle)
    if isElement(vehicle) then
        triggerServerEvent("vehiculo:bajarCajaArmasServer", resourceRoot, vehicle)
    end
end)

addEvent("vehiculo:montarPaca", true)
addEventHandler("vehiculo:montarPaca", root, function(vehicle)
    if isElement(vehicle) then
        triggerServerEvent("vehiculo:montarPacaServer", resourceRoot, vehicle)
    end
end)

addEvent("vehiculo:bajarPaca", true)
addEventHandler("vehiculo:bajarPaca", root, function(vehicle)
    if isElement(vehicle) then
        triggerServerEvent("vehiculo:bajarPacaServer", resourceRoot, vehicle)
    end
end)

addEvent("vehiculo:sinAccion", true)
addEventHandler("vehiculo:sinAccion", root, function() end)

addEvent("blindajeVeh:openFromMaletero", true)

addEvent("vehiculo:maleteroData", true)
addEventHandler("vehiculo:maleteroData", resourceRoot, function(sql, vehicleID)
    if getElementData(localPlayer, "crp_inventory:visible") or getElementData(localPlayer, "crp_inventory:ignoreOpen") then
        return
    end
    triggerEvent("onAbrirMaletero", localPlayer, localPlayer, vehicleID, 4, sql)
    exports["crp_inventory"]:ShowMaleteroItems()
end)

addEventHandler("onClientResourceStart", root, function(startedResource)
    if source == resourceRoot or getResourceName(startedResource) == "cr_target" then
        registrarPerfiles()
    end
end)

-- ============================================================================
-- SISTEMA DE ROBO DE VEHICULOS (PALANCA Y GANZUA) - LADO CLIENTE
-- ============================================================================

local escalaX = (centroX * 2) / 1920
local escalaY = (centroY * 2) / 1080

local function escX(val) return val * escalaX end
local function escY(val) return val * escalaY end

local fuenteBlack = fileExists("fuentes/black.ttf") and dxCreateFont("fuentes/black.ttf", escY(14)) or "default-bold"
local fuenteMedium = fileExists("fuentes/medium.ttf") and dxCreateFont("fuentes/medium.ttf", escY(11)) or "default-bold"
local fuenteMediumSm = fileExists("fuentes/medium.ttf") and dxCreateFont("fuentes/medium.ttf", escY(9.5)) or "default"
local strokeShader = fileExists("stroke.fx") and dxCreateShader("stroke.fx") or nil

local function dxDrawRoundedRect(x, y, w, h, radius, color)
    radius = math.min(radius, w / 2, h / 2)
    local d = radius * 2
    dxDrawRectangle(x + radius, y, w - d, h, color)
    dxDrawRectangle(x, y + radius, radius, h - d, color)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - d, color)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color, 16)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color, 16)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color, 16)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color, 16)
end

local forzadoActivo = false
local forzadoVehiculo = nil
local forzadoInicio = 0
local forzadoDuracion = 10000

addEvent("vehiculo:forzarVehiculo", true)
addEventHandler("vehiculo:forzarVehiculo", root, function(vehicle)
    if forzadoActivo then return end

    if getPedWeapon(localPlayer) ~= 15 then
        if exports.crp_notify and exports.crp_notify.AddError then
            exports.crp_notify:AddError("Robo", "Debes tener la palanca equipada en la mano.")
        else
            outputChatBox("[Robo] Debes tener la palanca equipada en la mano.", 255, 50, 50)
        end
        return
    end

    triggerServerEvent("vehiculo:iniciarForzadoServer", resourceRoot, vehicle)
end)

function dibujarProgresoForzado()
    if not forzadoActivo then
        removeEventHandler("onClientRender", root, dibujarProgresoForzado)
        return
    end

    local actual = getTickCount()
    local transcurrido = actual - forzadoInicio
    local porcentaje = transcurrido / forzadoDuracion
    if porcentaje > 1 then porcentaje = 1 end

    local w = escX(420)
    local h = escY(46)
    local x = (centroX * 2 - w) / 2
    local y = (centroY * 2) - escY(190)

    dxDrawRoundedRect(x, y, w, h, escY(8), tocolor(0, 0, 0, 200))
    dxDrawRoundedRect(x + escX(4), y + escY(4), (w - escX(8)) * porcentaje, h - escY(8), escY(6), tocolor(200, 60, 60, 240))

    local texto = string.format("FORZANDO CERRADURA... %d%%", math.floor(porcentaje * 100))
    dxDrawText(texto, x, y, x + w, y + h, tocolor(255, 255, 255, 255), 1, fuenteMedium or "default-bold", "center", "center")

    if transcurrido >= forzadoDuracion then
        forzadoActivo = false
        removeEventHandler("onClientRender", root, dibujarProgresoForzado)
        triggerServerEvent("vehiculo:completarForzadoServer", resourceRoot, forzadoVehiculo)
    end
end

addEvent("vehiculo:iniciarForzadoCliente", true)
addEventHandler("vehiculo:iniciarForzadoCliente", resourceRoot, function(vehicle)
    forzadoActivo = true
    forzadoVehiculo = vehicle
    forzadoInicio = getTickCount()
    addEventHandler("onClientRender", root, dibujarProgresoForzado)
end)

local minijuegoActivo = false
local minijuegoVehiculo = nil
local minijuegoConexiones = 0
local minijuegoErrores = 0
local agujaX = 0
local agujaDireccion = 1
local zonaRojaX = 0
local zonaRojaW = 60
local agujaVelocidad = 400
local ultimoTick = 0

local minijuegoAperturaTick = 0
local minijuegoAperturaDuracion = 350

function finalizarMinijuego(exito)
    minijuegoActivo = false
    removeEventHandler("onClientRender", root, dibujarMinijuego)
    removeEventHandler("onClientKey", root, manejarTeclasMinijuego)
    triggerServerEvent("vehiculo:completarMinijuegoServer", resourceRoot, minijuegoVehiculo, exito)
end

function manejarTeclasMinijuego(key, press)
    if not minijuegoActivo or not press then return end

    if key == "space" then
        cancelEvent()
        local minX = zonaRojaX
        local maxX = zonaRojaX + zonaRojaW

        if agujaX >= minX and agujaX <= maxX then
            minijuegoConexiones = minijuegoConexiones + 1
            if minijuegoConexiones >= 3 then
                finalizarMinijuego(true)
            else
                zonaRojaX = math.random(20, 320)
                agujaVelocidad = 400 + minijuegoConexiones * 100
            end
        else
            minijuegoErrores = minijuegoErrores + 1
            if minijuegoErrores >= 3 then
                finalizarMinijuego(false)
            end
        end
    end
end

function dibujarMinijuego()
    if not minijuegoActivo then
        removeEventHandler("onClientRender", root, dibujarMinijuego)
        return
    end

    local actual = getTickCount()
    local dt = (actual - ultimoTick) / 1000
    ultimoTick = actual

    local progress = (actual - minijuegoAperturaTick) / minijuegoAperturaDuracion
    if progress > 1 then progress = 1 end
    local animVal = getEasingValue(progress, "OutBack")

    if progress >= 1 then
        agujaX = agujaX + agujaVelocidad * dt * agujaDireccion
        if agujaX >= 400 then
            agujaX = 400
            agujaDireccion = -1
        elseif agujaX <= 0 then
            agujaX = 0
            agujaDireccion = 1
        end
    end

    local panelW = escX(480)
    local panelH = escY(280)
    local panelX = (centroX * 2 - panelW) / 2
    local panelY = ((centroY * 2 - panelH) / 2) + escY(40) * (1 - animVal)

    local alphaPanel = 200 * progress
    local alphaTexto = 255 * progress

    dxDrawRoundedRect(panelX + escX(1.5), panelY + escY(1.5), panelW - escX(3), panelH - escY(3), escY(12.5), tocolor(0, 0, 0, alphaPanel))
    
    if strokeShader then
        dxSetShaderValue(strokeShader, "BorderColor", {220/255, 50/255, 50/255, progress})
        dxSetShaderValue(strokeShader, "Radius", escY(14))
        dxSetShaderValue(strokeShader, "BorderWidth", 2.2)
        dxSetShaderValue(strokeShader, "Size", {panelW, panelH})
        dxDrawImage(panelX, panelY, panelW, panelH, strokeShader)
    else
        dxDrawRoundedRect(panelX + 1, panelY + 1, panelW - 2, panelH - 2, escY(13), tocolor(200, 50, 50, 200 * progress))
    end

    dxDrawRectangle(panelX + escX(40), panelY + escY(8), panelW - escX(80), escY(2), tocolor(200, 50, 50, 180 * progress))

    dxDrawText("PUENTEADO DE ENCENDIDO", panelX, panelY + escY(22), panelX + panelW, panelY + escY(52), tocolor(255, 255, 255, alphaTexto), 1, fuenteBlack or "default-bold", "center", "center")
    dxDrawText("Presiona ESPACIO cuando la aguja este en la zona roja", panelX, panelY + escY(52), panelX + panelW, panelY + escY(75), tocolor(150, 150, 165, 220 * progress), 1, fuenteMediumSm or "default", "center", "center")

    local barW = escX(400)
    local barH = escY(40)
    local barX = panelX + (panelW - barW) / 2
    local barY = panelY + escY(95)

    dxDrawRoundedRect(barX, barY, barW, barH, escY(8), tocolor(28, 28, 38, alphaPanel))

    local rZoneX = barX + escX(zonaRojaX)
    local rZoneW = escX(zonaRojaW)
    dxDrawRoundedRect(rZoneX, barY + escY(3), rZoneW, barH - escY(6), escY(5), tocolor(200, 45, 45, 255 * progress))

    local needleX = barX + escX(agujaX)
    local needleW = escX(3)
    dxDrawRectangle(needleX - needleW / 2, barY - escY(6), needleW, barH + escY(12), tocolor(255, 255, 255, alphaTexto))
    dxDrawRectangle(needleX - escX(1), barY - escY(4), escX(2), barH + escY(8), tocolor(255, 255, 255, 120 * progress))

    dxDrawRectangle(panelX + escX(30), panelY + escY(155), panelW - escX(60), escY(1), tocolor(50, 50, 65, 150 * progress))

    local startDotX = panelX + escX(220)
    for i = 1, 3 do
        local dotX = startDotX + (i - 1) * escX(30)
        local dotY = panelY + escY(182)
        local dotR = escY(7)
        if i <= minijuegoConexiones then
            dxDrawCircle(dotX, dotY, dotR, 0, 360, tocolor(50, 210, 110, 255 * progress), tocolor(50, 210, 110, 255 * progress), 16)
        else
            dxDrawCircle(dotX, dotY, dotR, 0, 360, tocolor(40, 40, 55, alphaPanel), tocolor(40, 40, 55, alphaPanel), 16)
        end
    end
    dxDrawText("ACERTADOS", panelX + escX(60), panelY + escY(170), panelX + escX(200), panelY + escY(195), tocolor(50, 210, 110, 230 * progress), 1, fuenteMedium or "default-bold", "right", "center")

    for i = 1, 3 do
        local dotX = startDotX + (i - 1) * escX(30)
        local dotY = panelY + escY(217)
        local dotR = escY(7)
        if i <= minijuegoErrores then
            dxDrawCircle(dotX, dotY, dotR, 0, 360, tocolor(220, 60, 60, 255 * progress), tocolor(220, 60, 60, 255 * progress), 16)
        else
            dxDrawCircle(dotX, dotY, dotR, 0, 360, tocolor(40, 40, 55, alphaPanel), tocolor(40, 40, 55, alphaPanel), 16)
        end
    end
    dxDrawText("FALLOS", panelX + escX(60), panelY + escY(205), panelX + escX(200), panelY + escY(230), tocolor(220, 60, 60, 230 * progress), 1, fuenteMedium or "default-bold", "right", "center")

    dxDrawText("[ESPACIO]", panelX, panelY + escY(245), panelX + panelW, panelY + escY(270), tocolor(100, 100, 120, 180 * progress), 1, fuenteMedium or "default", "center", "center")
end

addEvent("vehiculo:iniciarMinijuegoCliente", true)
addEventHandler("vehiculo:iniciarMinijuegoCliente", resourceRoot, function(vehicle)
    if minijuegoActivo then return end
    minijuegoActivo = true
    minijuegoVehiculo = vehicle
    minijuegoConexiones = 0
    minijuegoErrores = 0
    agujaX = 0
    agujaDireccion = 1
    zonaRojaX = math.random(20, 320)
    agujaVelocidad = 400
    ultimoTick = getTickCount()
    minijuegoAperturaTick = getTickCount()

    addEventHandler("onClientRender", root, dibujarMinijuego)
    addEventHandler("onClientKey", root, manejarTeclasMinijuego)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if forzadoActivo then
        removeEventHandler("onClientRender", root, dibujarProgresoForzado)
    end
    if minijuegoActivo then
        removeEventHandler("onClientRender", root, dibujarMinijuego)
        removeEventHandler("onClientKey", root, manejarTeclasMinijuego)
    end
    if fuenteBlack and isElement(fuenteBlack) then destroyElement(fuenteBlack) end
    if fuenteMedium and isElement(fuenteMedium) then destroyElement(fuenteMedium) end
    if fuenteMediumSm and isElement(fuenteMediumSm) then destroyElement(fuenteMediumSm) end
    if strokeShader and isElement(strokeShader) then destroyElement(strokeShader) end
end)
