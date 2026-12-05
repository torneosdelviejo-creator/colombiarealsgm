local reanimando = {}

--  Comando para descongelar el vehículo
addCommandHandler("dcar", function(player)
    if isPedInVehicle(player) then
        local veh = getPedOccupiedVehicle(player)
        setElementFrozen(veh, false)
        outputChatBox("El vehículo ha sido descongelado.", player, 0, 255, 0)
    else
        outputChatBox("Debes estar dentro de un vehículo.", player, 255, 0, 0)
    end
end)

function usarBotiquinComando(player, command, targetName)
    if reanimando[player] then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "Ya estás reanimando")
        return
    end

    local tieneItem, slot, _ = exports.items:has(player, 117)
    if not tieneItem then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "No tienes un botiquín")
        return
    end

    local targetPlayer, nombre = exports.players:getFromName(player, targetName)
    if not targetPlayer then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "Jugador no encontrado")
        return
    end

    if getElementData(player, "muerto") then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "No puedes revivir si estas muerto!")
        return
    end

    if not getElementData(targetPlayer, "muerto") then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "El jugador no está muerto")
        return
    end

    if not getElementData(targetPlayer, "jugando") then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "¡no puedes hacer eso!")
        return
    end

    local x1, y1, z1 = getElementPosition(player)
    local x2, y2, z2 = getElementPosition(targetPlayer)
    if getDistanceBetweenPoints3D(x1, y1, z1, x2, y2, z2) > 2 then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "El jugador está demasiado lejos")
        return
    end

    if targetPlayer == player then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "No puedes usar el botiquín en ti mismo")
        return
    end    

    -- Notificaciones
    exports["crp_notify"]:AddDefault(player, "success", "Información", "Estás reanimando a "..nombre)
    exports["crp_notify"]:AddDefault(targetPlayer, "success", "Información", "Estás siendo reanimado por "..getPlayerName(player))
    exports.items:guardarArmas(targetPlayer, true)
    exports.items:take(player, slot)

    -- Animación del médico
    setElementFrozen(player, true)
    setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", -1, true, false, false)
    reanimando[player] = true

    setTimer(function()
        if not isElement(targetPlayer) then return end

        -- Reset médico
        setElementFrozen(player, false)
        setPedAnimation(player)
        reanimando[player] = nil

        -- 🔹 FASE 1: LIMPIAR MUERTE
        setPedAnimation(targetPlayer, false)
        removeElementData(targetPlayer, "muerto")
        removeElementData(targetPlayer, "accidente")
        removeElementData(targetPlayer, "recogido")
        removeElementData(targetPlayer, "MDavisado")
        removeElementData(targetPlayer, "reduccNOMD")
        removeElementData(targetPlayer, "autoreanimacionTimer")

        -- 🔹 FASE 2: Guardar datos previos
        local x, y, z = getElementPosition(targetPlayer)
        local rot = getPedRotation(targetPlayer)
        local skin = getElementModel(targetPlayer)
        local dim = getElementDimension(targetPlayer)
        local int = getElementInterior(targetPlayer)

        -- 🔹 FASE 3: Respawn limpio
        triggerClientEvent(targetPlayer, "onClientNoMuerto", targetPlayer)
        spawnPlayer(targetPlayer, x, y, z, rot, skin, int, dim)
        fadeCamera(targetPlayer, true)
        setCameraTarget(targetPlayer, targetPlayer)
        setCameraInterior(targetPlayer, int)
        setElementHealth(targetPlayer, 20)

        -- 🔹 FASE 4: Bloquear al reanimado unos segundos
        setElementFrozen(targetPlayer, true)
        setPedAnimation(targetPlayer, "clothes", "clo_pose_legs", -1, true, false, false)
        exports["crp_notify"]:AddDefault(targetPlayer, "warning", "Información", "Espera 10 segundos para continuar")

        setTimer(function()
            if not isElement(targetPlayer) then return end
            setElementFrozen(targetPlayer, false)
            setPedAnimation(targetPlayer, false)
            exports["crp_notify"]:AddDefault(targetPlayer, "warning", "Información", "Ya puedes continuar, ¡Recuerda rolear heridas!")
            exports["crp_notify"]:AddDefault(player, "success", "Información", "Lograste devolverle la vida a un civil")
        end, 10000, 1)

        -- 🔹 FASE 5: Verificaciones anti-bug
        setTimer(function()
            if isElement(targetPlayer) then
                setElementFrozen(targetPlayer, false)
                setPedAnimation(targetPlayer, false)
                toggleAllControls(targetPlayer, true)
                local tx, ty, tz = getElementPosition(targetPlayer)
                setElementPosition(targetPlayer, tx + 0.01, ty + 0.01, tz)
            end
        end, 500, 1)

        setTimer(function()
            if isElement(targetPlayer) then
                toggleAllControls(targetPlayer, true)
                setElementFrozen(targetPlayer, false)
                setPedAnimation(targetPlayer, false)
                local tx, ty, tz = getElementPosition(targetPlayer)
                setElementPosition(targetPlayer, tx - 0.01, ty - 0.01, tz)
                outputChatBox("Has sido reanimado. Si no puedes moverte, usa /liberarme", targetPlayer, 0, 255, 0)
            end
        end, 2000, 1)

        setTimer(function()
            if isElement(targetPlayer) then
                toggleAllControls(targetPlayer, true)
                setPedAnimation(targetPlayer, false)
                outputChatBox("Si sigues sin poder moverte, usa /liberarme", targetPlayer, 255, 255, 0)
            end
        end, 5000, 1)

    end, 10000, 1)
end
addCommandHandler("usarboti", usarBotiquinComando)



--[[

function guardarArmaAuto(weapon)
    if not weapon or weapon <= 0 then return end

    local weaponName = getWeaponNameFromID(weapon)
    local itemName = "Arma "..weaponName

    exports.chat:me(source, "deja de disparar y guarda su "..weaponName..".", "")
    outputChatBox("Tu "..weaponName.." se ha quedado sin balas y fue guardada automáticamente.", source, 255, 100, 100)

    exports.items:give(source, 29, weapon, itemName, 0) -- Guardado sin balas
    takeWeapon(source, weapon)
end
addEvent("guardarArmaAuto", true)
addEventHandler("guardarArmaAuto", root, guardarArmaAuto)

addCommandHandler("dameak", function(player)
    local weaponID = 30 -- AK-47
    local ammo = 3
    giveWeapon(player, weaponID, ammo, true)
    outputChatBox("Te han dado un AK-47 con 3 balas.", player, 0, 255, 0)
end)
--]]

-- Función auxiliar para verificar cooldown
local commandCooldown = {}

local function checkCooldown(player, cmd)
    if not commandCooldown[player] then
        commandCooldown[player] = {}
    end

    local lastUse = commandCooldown[player][cmd] or 0
    local now = getTickCount()
    if now - lastUse < 4000 then -- 4000 ms = 4s
        exports["crp_notify"]:AddDefault(player, "error", "Sistema", "Debes esperar 4 segundos para volver a usar /"..cmd..".")
        return false
    end

    commandCooldown[player][cmd] = now
    return true
end

addEventHandler("onPlayerQuit", root,
    function()
        commandCooldown[source] = nil
    end
)

--[[
addCommandHandler("pd", function(player, cmd, ...)
    if not checkCooldown(player, cmd) then return end
    if not exports.factions:isPlayerInFaction(player, 1) then
        exports["crp_notify"]:AddDefault(player, "error", "Policía", "No perteneces a la Policía.")
        return
    end
    local mensaje = table.concat({...}, " ")
    if mensaje == "" then
        exports["crp_notify"]:AddDefault(player, "error", "Policía", "Debes escribir un mensaje. Ej: /pd Hay un robo en progreso.")
        return
    end
    local nombre = getPlayerName(player)
    for _, target in ipairs(getElementsByType("player")) do
        exports["crp_notify"]:AddDefault(target, "warning", "Policía - "..nombre,mensaje)
    end
end)

addCommandHandler("meca", function(player, cmd, ...)
    if not checkCooldown(player, cmd) then return end
    if not exports.factions:isPlayerInFaction(player, 3) then
        exports["crp_notify"]:AddDefault(player, "error", "Mecánico", "No perteneces a los mecánicos.")
        return
    end
    local mensaje = table.concat({...}, " ")
    if mensaje == "" then
        exports["crp_notify"]:AddDefault(player, "error", "Mecánico", "Debes escribir un mensaje. Ej: /meca texto.")
        return
    end
    local nombre = getPlayerName(player)
    for _, target in ipairs(getElementsByType("player")) do
        exports["crp_notify"]:AddDefault(target, "warning", "Mecánico - "..nombre,mensaje)
    end
end)

addCommandHandler("sura", function(player, cmd, ...)
    if not checkCooldown(player, cmd) then return end
    if not exports.factions:isPlayerInFaction(player, 2) then
        exports["crp_notify"]:AddDefault(player, "error", "Sura EPS", "No perteneces a los sura.")
        return
    end
    local mensaje = table.concat({...}, " ")
    if mensaje == "" then
        exports["crp_notify"]:AddDefault(player, "error", "Sura EPS", "Debes escribir un mensaje. Ej: /sura texto.")
        return
    end
    local nombre = getPlayerName(player)
    for _, target in ipairs(getElementsByType("player")) do
        exports["crp_notify"]:AddDefault(target, "warning", "Sura EPS - "..nombre,mensaje)
    end
end)

addCommandHandler("marina", function(player, cmd, ...)
    if not checkCooldown(player, cmd) then return end
    if not exports.factions:isPlayerInFaction(player, 16) then
        exports["crp_notify"]:AddDefault(player, "error", "Marina Fuerzas Especiales", "No perteneces a los sura.")
        return
    end
    local mensaje = table.concat({...}, " ")
    if mensaje == "" then
        exports["crp_notify"]:AddDefault(player, "error", "Marina Fuerzas Especiales", "Debes escribir un mensaje. Ej: /marina texto.")
        return
    end
    local nombre = getPlayerName(player)
    for _, target in ipairs(getElementsByType("player")) do
        exports["crp_notify"]:AddDefault(target, "warning", "Marina Fuerzas Especiales - "..nombre,mensaje)
    end
end)

addCommandHandler("ej", function(player, cmd, ...)
    if not checkCooldown(player, cmd) then return end
    if not exports.factions:isPlayerInFaction(player, 13) then
        exports["crp_notify"]:AddDefault(player, "error", "Ejercito Nacional Colombia", "No perteneces a Ejercito Nacional Colombia.")
        return
    end
    local mensaje = table.concat({...}, " ")
    if mensaje == "" then
        exports["crp_notify"]:AddDefault(player, "error", "Ejercito Nacional Colombia", "Debes escribir un mensaje. Ej: /ej texto.")
        return
    end
    local nombre = getPlayerName(player)
    for _, target in ipairs(getElementsByType("player")) do
        exports["crp_notify"]:AddDefault(target, "warning", "Ejercito Nacional Colombia - "..nombre,mensaje)
    end
end)

addCommandHandler("tr", function(player, cmd, ...)
    if not checkCooldown(player, cmd) then return end
    if not exports.factions:isPlayerInFaction(player, 21) then
        exports["crp_notify"]:AddDefault(player, "error", "Transito Colombiano", "No perteneces a los mecánicos.")
        return
    end
    local mensaje = table.concat({...}, " ")
    if mensaje == "" then
        exports["crp_notify"]:AddDefault(player, "error", "Transito Colombiano", "Debes escribir un mensaje. Ej: /tr texto.")
        return
    end
    local nombre = getPlayerName(player)
    for _, target in ipairs(getElementsByType("player")) do
        exports["crp_notify"]:AddDefault(target, "warning", "Transito Colombiano - "..nombre,mensaje)
    end
end)
--]]

-- HUD nativo al conectar: crp_options_default (server.lua)

addEvent("fixBugArmas", true)
addEventHandler("fixBugArmas", root, function(armas)
    local player = source
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if type(armas) ~= "table" or #armas == 0 then return end

    for _, info in ipairs(armas) do
        local weapon = tonumber(info.weapon)
        local ammo = tonumber(info.ammo) or 0
        if weapon and weapon > 0 then
            local name = "Arma " .. weapon
            exports.items:give(player, 29, weapon, name, ammo)
            takeWeapon(player, weapon)
        end
    end
    outputChatBox("🔒 Se guardó el arma automáticamente tras quedarse sin balas.", player, 0, 255, 0)
end)

addCommandHandler("dueño", function(player, cmd, vehicleID)
    vehicleID = tonumber(vehicleID)
    if not vehicleID then
        --outputChatBox("✏️ Usa: /dueño [vehicleID]", player, 255, 255, 0)
        exports["crp_notify"]:AddDefault(player, "info", "Transito De Colombia", "Usa: /dueño [vehicleID]")

        return
    end

    local data = exports.sql:query_assoc_single("SELECT characterID FROM vehicles WHERE vehicleID = "..vehicleID)

    if not data then
        outputChatBox("❌ El vehículo con ID "..vehicleID.." no existe o hubo un error en la base de datos.", player, 255, 0, 0)
        return
    end

    local charID = tonumber(data.characterID)
    if charID and charID > 0 then
        local name = exports.players:getCharacterName(charID)
        if name then
           -- outputChatBox(" El dueño del vehículo "..vehicleID.." es: "..name, player, 0, 255, 0)
            exports["crp_notify"]:AddDefault(player, "info", "Transito De Colombia", " El dueño del vehículo "..vehicleID.." es: "..name)
        else
            exports["crp_notify"]:AddDefault(player, "error", "Transito De Colombia", "El vehículo pertenece a un personaje que ya no existe.")
            --outputChatBox("⚠️ El vehículo pertenece a un personaje que ya no existe.", player, 255, 200, 0)
        end
    elseif charID and charID < 0 then
        local facName = exports.factions:getFactionName(-charID)
        outputChatBox("🏢 El vehículo "..vehicleID.." pertenece a la facción: "..tostring(facName), player, 0, 200, 255)
    else
        outputChatBox("❌ No se pudo determinar el propietario del vehículo "..vehicleID..".", player, 255, 0, 0)
    end
end)

addCommandHandler("anunciar", function(player, cmd, ...)
	if not hasObjectPermissionTo(player, "command.modchat", false) then 
        exports["crp_notify"]:AddDefault(player, "default", "Staff Colombia Reals", "No perteneces a los Staffs.")
        return
    end

    local mensaje = table.concat({...}, " ")
    if mensaje == "" then
        exports["crp_notify"]:AddDefault(player, "default", "Staff Colombia Reals", "Debes escribir un mensaje. Ej: /anunciar texto.")
        return
    end

    local nombre = getPlayerName(player)
    for _, target in ipairs(getElementsByType("player")) do
        exports["crp_notify"]:AddDefault(target, "default", "Staff Colombia Reals - "..nombre,mensaje)
    end
end)

addCommandHandler("gotoposa", function(player)
	if not isElement(player) then return end
	if not hasObjectPermissionTo(player, "command.modchat", false) then
		return
	end

	setElementPosition(player, 336.29999, 1415.9, 5.8)
	setElementInterior(player, 0)
	setElementDimension(player, 0)

	outputChatBox("Has sido teletransportado a la posición del objeto.", player, 100, 255, 100)
end)

addCommandHandler("explopush", function(player)
	if not isElement(player) then return end
	if not hasObjectPermissionTo(player, "command.modchat", false) then
		return
	end
	local x, y, z = getElementPosition(player)
	createExplosion(x, y, z, 10, player, false, true)
end)



-- 📁 server.lua




addEventHandler("onProjectileCreation", root, function()
    setTimer(function(projectile)
        if isElement(source) then
            destroyElement(source)
        end
    end, 50, 1, source)
end)


addEventHandler("onProjectileCreation", root, function(projectile)
    if isElement(projectile) then
        local weaponID = getProjectileType(projectile)
        if weaponID == 17 then -- Tear Gas
            destroyElement(projectile)
            outputChatBox("[AntiGranada] Se eliminó una granada de gas.", source or root, 255, 0, 0)
        end
    end
end)


addCommandHandler("darteargasx", function(player)
    giveWeapon(player, 17, 1, true) -- ID 17 = Tear Gas
    outputChatBox("[DEBUG] Tear Gas entregado para pruebas.", player, 255, 255, 0)
end)

-- Tabla para guardar el dinero anterior de cada jugador
local previousMoney = {}

-- Función que revisa el dinero de todos los jugadores cada 2 segundos
setTimer(function()
    for _, player in ipairs(getElementsByType("player")) do
        local currentMoney = exports.players:getMoney(player) or 0
        local lastMoney = previousMoney[player] or currentMoney

        if currentMoney > 10000000000 then -- 10 mil millones
            exports.players:takeMoney(player, currentMoney) -- resetear a 0
            exports.players:giveMoney(player, lastMoney) -- devolver dinero anterior

            local name = getPlayerName(player)
            
            -- Solo GM con account:gmduty ven el mensaje
            for _, gm in ipairs(getElementsByType("player")) do
                if getElementData(gm, "account:gmduty") then
                    outputChatBox("[ANTICHEAT] "..name.." intentó tener $"..tostring(currentMoney).." → restaurado a $"..tostring(lastMoney), gm, 255, 0, 0, true)
                end
            end

            -- Siempre log en consola
            outputServerLog("[ANTICHEAT] "..name.." intentó tener $"..tostring(currentMoney).." → restaurado a $"..tostring(lastMoney))
        end

        -- Actualizar dinero anterior
        previousMoney[player] = exports.players:getMoney(player)
    end
end, 2000, 0) -- cada 2 segundos


-- Guardar dinero inicial cuando entra un jugador
addEventHandler("onPlayerJoin", root, function()
    previousMoney[source] = exports.players:getMoney(source) or 0
end)

-- Limpiar datos al salir
addEventHandler("onPlayerQuit", root, function()
    previousMoney[source] = nil
end)


addEventHandler("onPlayerBan", root,
    function(banned, responsible, reason)

        if not isElement(responsible)
        or getElementType(responsible) ~= "player"
        or getElementData(responsible, "staffduty") then
            return
        end

        local bannedName  = isElement(banned) and getPlayerName(banned) or "N/A"
        local bannedIP    = isElement(banned) and getPlayerIP(banned) or "N/A"
        local bannedSerial= isElement(banned) and getPlayerSerial(banned) or "N/A"

        local adminName = getPlayerName(responsible)

        -- Log servidor
        outputServerLog(
            "[ALERTA] " .. adminName ..
            " baneo a " .. bannedName ..
            " SIN staffduty | IP: " .. bannedIP ..
            " | Serial: " .. bannedSerial
        )

        -- Avisar a todos los staffs en duty
        for _, player in ipairs(getElementsByType("player")) do
            if getElementData(player, "staffduty") then
                outputChatBox("🚨 ALERTA DE SEGURIDAD 🚨", player, 255, 50, 50, true)
                outputChatBox(
                    "Admin: " .. adminName .. " (SIN staffduty)",
                    player,
                    255, 120, 120,
                    true
                )
                outputChatBox(
                    "Baneado: " .. bannedName,
                    player,
                    255, 255, 255,
                    true
                )
                outputChatBox(
                    "IP: " .. bannedIP .. " | Serial: " .. bannedSerial,
                    player,
                    255, 200, 0,
                    true
                )
            end
        end
    end
)


local DIM_PERMITIDA = 981      -- Cambia por tu dimensión
local INT_PERMITIDO = 10      -- Cambia por tu interior
local MAX_GRANADAS = 2

local granadasUsadas = {}

addCommandHandler("ghumo", function(player)

    local dim = getElementDimension(player)
    local interior = getElementInterior(player)

    -- Verificar dimensión e interior
    if dim ~= DIM_PERMITIDA or interior ~= INT_PERMITIDO then
        outputChatBox("No puedes usar este comando aquí.", player, 255, 0, 0)
        return
    end

    if not exports.factions:isPlayerInFaction(player,1) then 
        outputChatBox("No eres miembro de la Policia Nacional.", player, 255, 0, 0)
        return 
    end


    -- Inicializar contador si no existe
    if not granadasUsadas[player] then
        granadasUsadas[player] = 0
    end

    -- Verificar límite
    if granadasUsadas[player] >= MAX_GRANADAS then
        outputChatBox("Ya no puedes llevar más granadas.", player, 255, 0, 0)
        return
    end

    -- Dar granada
    giveWeapon(player, 17, 1, true)
    granadasUsadas[player] = granadasUsadas[player] + 1

    outputChatBox("Recibiste una granada de humo.", player, 0, 255, 0)

end)



local DIM_PERMITIDAx = 1771      -- Cambia por tu dimensión
local INT_PERMITIDOx = 3      -- Cambia por tu interior


local granadasUsadasx = {}

addCommandHandler("ghumos", function(player)

    local dim = getElementDimension(player)
    local interior = getElementInterior(player)

    -- Verificar dimensión e interior
    if dim ~= DIM_PERMITIDAx or interior ~= INT_PERMITIDOx then
        outputChatBox("No puedes usar este comando aquí.", player, 255, 0, 0)
        return
    end

    if not exports.factions:isPlayerInFaction(player,13) then 
        outputChatBox("No eres miembro al Ejercito Nacional.", player, 255, 0, 0)
        return 
    end


    -- Inicializar contador si no existe
    if not granadasUsadasx[player] then
        granadasUsadasx[player] = 0
    end

    -- Verificar límite
    if granadasUsadasx[player] >= MAX_GRANADAS then
        outputChatBox("Ya no puedes llevar más granadas.", player, 255, 0, 0)
        return
    end

    -- Dar granada
    giveWeapon(player, 17, 1, true)
    granadasUsadasx[player] = granadasUsadasx[player] + 1

    outputChatBox("Recibiste una granada de humo.", player, 0, 255, 0)

end)

local flashCooldown = {}

addEvent("flashbang:apply", true)
addEventHandler("flashbang:apply", root,
function(x,y,z)

    local player = client
    if not isElement(player) then return end
    if source ~= player then return end

    if flashCooldown[player] and getTickCount() - flashCooldown[player] < 3000 then
        return
    end

    flashCooldown[player] = getTickCount()

    for _, target in ipairs(getElementsByType("player")) do

        local tx,ty,tz = getElementPosition(target)
        local dist = getDistanceBetweenPoints3D(x,y,z,tx,ty,tz)

        if dist <= 10 then
            triggerClientEvent(target,"flashbang:effect",target,dist)
        end

    end

end)


addCommandHandler("horast",
function(player, _, hour, minute)


    hour = tonumber(hour)
    minute = tonumber(minute) or 0

    if not hour then return end
    if hour < 0 or hour > 23 then return end
    if minute < 0 or minute > 59 then return end

    setTime(hour, minute)
    outputChatBox("Hora global cambiada a "..hour..":"..string.format("%02d",minute), root)

end)

