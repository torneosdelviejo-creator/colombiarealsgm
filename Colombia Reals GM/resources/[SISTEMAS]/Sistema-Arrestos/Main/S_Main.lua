
addEventHandler("onResourceStart", resourceRoot, function()
    setTimer(function()
        if not Config or not Config.Marker then
            outputDebugString("el Config.Marker no esta definido", 1)
            return
        end
        
        local x, y, z = unpack(Config.Marker.posicion)
        local marker = createMarker(x, y, z, Config.Marker.tipo, Config.Marker.tamano, 
            Config.Marker.color[1], Config.Marker.color[2], Config.Marker.color[3], Config.Marker.color[4])
        
        if not marker then
            outputDebugString("no se creo el marker de arrestos", 1)
            return
        end
        
        setElementInterior(marker, Config.Marker.interior)
        setElementDimension(marker, Config.Marker.dimension)
        
        outputDebugString("Marker de arrestos creado exitosamente en " .. x .. ", " .. y .. ", " .. z, 3)
        
        addEventHandler("onMarkerHit", marker, function(hitElement, matchingDimension)
            if getElementType(hitElement) == "player" and matchingDimension then
                if hasPermission(hitElement) then
                    local emptyInfo = {
                        name = "-",
                        job = "-"
                    }
                    triggerClientEvent(hitElement, "arrestos:openPanel", hitElement, emptyInfo, nil)
                end
            end
        end)
    end, 100, 1)
end)



function getNameFaction(jugador)
    if exports.players:isLoggedIn(jugador) then
        local characterID = exports.players:getCharacterID(jugador)
        local sql = exports.sql:query_assoc_single("SELECT factionID FROM character_to_factions WHERE characterID = " .. characterID)
        
        if sql and sql.factionID then
            local factionID = tonumber(sql.factionID)
            local factionData = exports.sql:query_assoc_single("SELECT g.groupName FROM factions f LEFT JOIN wcf1_group g ON f.groupID = g.groupID WHERE f.factionID = " .. factionID)
            
            if factionData and factionData.groupName then
                return {
                    id = factionID,
                    name = factionData.groupName
                }
            end
        else
            return false
        end
    else
        return false
    end
end

addEvent("arrestos:arrest", true)
addEventHandler("arrestos:arrest", root, function(target, charges, totalFine, totalTime)
    local player = client
    
    if not hasPermission(player) then return end
    if not isElement(target) then return end

-- MAXIMO DE MINUTOS
totalTime = tonumber(totalTime) or 0
local MAX_JAIL_TIME = 60

if totalTime > MAX_JAIL_TIME then
    totalTime = MAX_JAIL_TIME
end

    
    local px, py, pz = getElementPosition(player)
    local tx, ty, tz = getElementPosition(target)
    local distance = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
    

    if distance > 5 then
        exports["crp_notify"]:AddDefault(player, "error", "Arrestos", "Debes estar cerca del sujeto para arrestarlo (máximo 5 metros).")
        return
    end
    
    setElementData(target, "ajail", tonumber(totalTime))

    local int = tonumber(Config.CeldasLaModelo and Config.CeldasLaModelo.interior) or 0
    local dim = tonumber(Config.CeldasLaModelo and Config.CeldasLaModelo.dimension) or 0
    setElementInterior(target, int)
    setElementDimension(target, dim)

    local cellOk = false
    local mapRes = getResourceFromName("carcel-celdas-la-modelo")
    if mapRes and getResourceState(mapRes) == "running" then
        local preferFloor = tonumber(Config.CeldasLaModelo and Config.CeldasLaModelo.preferFloor) or 0
        local ok, cellId, cellLabel = exports["carcel-celdas-la-modelo"]:assignPlayerToCell(target, preferFloor)
        if ok then
            cellOk = true
            exports["crp_notify"]:AddDefault(
                target, "warning", "Cárcel",
                "Asignado a " .. tostring(cellLabel or cellId) .. ". Solo puedes usar la puerta de tu celda."
            )
        end
    end

    if not cellOk then
        local x, y, z = unpack(Config.PosicionCarcel)
        setElementPosition(target, x, y, z)
        outputDebugString("[Sistema-Arrestos] Sin celda libre; PosicionCarcel de respaldo.", 2)
    end
    
    local agente = tostring(getPlayerName(player):gsub("_", " "))
    local targetName = getPlayerName(target):gsub("_", " ")
    local dni = tostring(20000000 + exports.players:getCharacterID(target))
    
    local razon = ""
    for i, charge in ipairs(charges) do
        razon = razon .. charge.articulo .. " - " .. charge.nombre
        if i < #charges then
            razon = razon .. ", "
        end
    end
    razon = razon .. " (( " .. totalTime .. " minutos.))"
    
    exports.sql:query_insertid("INSERT INTO `historiales` (`historialID`, `nombre`, `dni`, `residencia`, `profesion`, `delitos`, `agente`, `fecha`) VALUES (NULL, '%s', '%s', '%s', '%s', '%s', '%s', CURRENT_TIMESTAMP);", 
        targetName, dni, "No Procede", "No Procede", razon, agente)
    

    exports.sql:query_free("UPDATE characters SET ajail = " .. totalTime .. " WHERE characterID = " .. exports.players:getCharacterID(target))
    

    exports["crp_notify"]:AddDefault(target, "error", "Arrestos", "Has sido arrestado durante " .. totalTime .. " minutos.")
    exports["crp_notify"]:AddDefault(target, "error", "Arrestos", "Razón: " .. razon)
    exports["crp_notify"]:AddDefault(player, "success", "Arrestos", "Has arrestado a " .. targetName .. " por " .. totalTime .. " minutos.")
    
    outputServerLog("[By Samuelito x Colombia Reals] " .. agente .. " arrestó a " .. targetName .. " - Multa: $" .. totalFine .. " - Tiempo: " .. totalTime .. " meses")
    sendArrestToDiscord(player, target, charges, totalFine, totalTime)
end)

function sendArrestToDiscord(player, target, charges, totalFine, totalTime)
    local agentName = getPlayerName(player):gsub("_", " ")
    local agentDNI = 20000000 + exports.players:getCharacterID(player)
    local targetName = getPlayerName(target):gsub("_", " ")
    local targetDNI = 20000000 + exports.players:getCharacterID(target)
    local charID = exports.players:getCharacterID(target)
    local charData = exports.sql:query_assoc_single("SELECT edad, genero FROM characters WHERE characterID = " .. charID)
    local age = charData and charData.edad or "Desconocida"
    local gender = "HOMBRE"
    if charData and tonumber(charData.genero) == 2 then
        gender = "MUJER"
    end
    local factionInfo = getNameFaction(target)
    local factionTarget = factionInfo and factionInfo.name or "Ninguna"
    local reasonStr = ""
    for i, charge in ipairs(charges) do
        reasonStr = reasonStr .. "• " .. charge.articulo .. " - " .. charge.nombre .. "\n"
    end
    local timeStr = totalTime .. " meses"
    local fineStr = "$" .. totalFine
    local webhookURL = "https://discord.com/api/webhooks/1473782599083233350/2dnJHG0JQ-Gliw0jbIM1rpFPBYJSj9w7TOBLbKacGknSJmloiqzWg3UdusBxe4msGLss"
    local time = getRealTime()
    local dateStr = string.format("%02d/%02d/%04d %02d:%02d", time.monthday, time.month + 1, time.year + 1900, time.hour, time.minute)
    local payload = {
        embeds = {
            {
                title = "Arresto | Registro de Policia Nacional",
                color = 16711680,
                description = "🚔 **Información del Agente:**\n[ • ] Nombre Agente: **" .. agentName .. "**\n[ • ] DNI: **" .. agentDNI .. "**\n\n👤 **Información del Usuario:**\n[ • ] Nombre Arrestado: **" .. targetName .. "**\n[ • ] Edad: **" .. age .. "**\n[ • ] Género: **" .. gender .. "**\n[ • ] DNI: **" .. targetDNI .. "**\n[ • ] Facción: **" .. factionTarget .. "**\n\n⚖️ **Información del Arresto:**\n[ • ] Tiempo: **" .. timeStr .. "**\n[ • ] Multa: **" .. fineStr .. "**\n[ • ] Razones:\n" .. reasonStr,
                footer = {
                    text = "Colombia Reals RP | Sistema de Arresto • " .. dateStr
                }
            }
        }
    }
    exports.discord_webhooks:sendToURL(webhookURL, payload)
end

function hasPermission(player)
    if not isElement(player) then return false end
    local inFaction = exports.factions:isPlayerInFaction(player, 1)
    local inFactionx = exports.factions:isPlayerInFaction(player, 13)
    return inFaction or inFactionx or false
end

function getPlayerFromID(id)
    local idNum = tonumber(id)
    if not idNum then return false end
    
    for _, player in ipairs(getElementsByType("player")) do
        if tonumber(getElementData(player, "playerid")) == idNum or tonumber(getElementData(player, "ID")) == idNum then
            return player
        end
    end
    return false
end

function getNearestCivilian(player)
    local x, y, z = getElementPosition(player)
    local nearestPlayer = nil
    local nearestDistance = 5
    for _, target in ipairs(getElementsByType("player")) do
        if target ~= player and not hasPermission(target) then
            local tx, ty, tz = getElementPosition(target)
            local distance = getDistanceBetweenPoints3D(x, y, z, tx, ty, tz)
            if distance < nearestDistance then
                nearestDistance = distance
                nearestPlayer = target
            end
        end
    end
    return nearestPlayer
end

function getCivilInfo(player)
    if not isElement(player) then
        return { name = "-", job = "-" }
    end
    local fullName = getPlayerName(player):gsub("_", " ")
    local factionInfo = getNameFaction(player)
    local factionName = "-"
    if factionInfo and factionInfo.name then
        factionName = factionInfo.name
    end
    return { name = fullName, job = factionName }
end

addEvent("arrestos:searchPlayer", true)
addEventHandler("arrestos:searchPlayer", root, function(playerID)
    local player = client
    if not hasPermission(player) then return end
    local targetPlayer = getPlayerFromID(playerID)
    if targetPlayer then
        local civilInfo = getCivilInfo(targetPlayer)
        triggerClientEvent(player, "arrestos:updateCivilInfo", player, civilInfo, targetPlayer)
    else
        local emptyInfo = { name = "-", job = "-" }
        triggerClientEvent(player, "arrestos:updateCivilInfo", player, emptyInfo, nil)
    end
end)


addCommandHandler(Config.Comandos.liberar, function(player, cmd, idObjetivo)
    if not getElementData(player, "account:gmduty") and not hasPermission(player) then 
        exports["crp_notify"]:AddDefault(player, "error", "Arrestos", "No tienes permiso.")
        return 
    end
    
    if not idObjetivo then
        exports["crp_notify"]:AddDefault(player, "warning", "Arrestos", "Uso: /" .. cmd .. " [ID]")
        return
    end
    
    local target = getPlayerFromID(idObjetivo)
    if target then
        local charID = exports.players:getCharacterID(target)
        exports.sql:query_free("UPDATE characters SET ajail = 0 WHERE characterID = " .. charID)

        local jobsRes = getResourceFromName("sistema-jobs")
        if jobsRes and getResourceState(jobsRes) == "running"
            and exports["sistema-jobs"] and exports["sistema-jobs"].releaseIcPrisoner then
            exports["sistema-jobs"]:releaseIcPrisoner(target)
        else
            setElementData(target, "ajail", 0)
            removeElementData(target, "jail_time")
            local mapRes = getResourceFromName("carcel-celdas-la-modelo")
            if mapRes and getResourceState(mapRes) == "running" then
                exports["carcel-celdas-la-modelo"]:releasePlayerCell(target)
            end
            setPedAnimation(target, false)
            local x, y, z, int, dim = unpack(Config.PosicionSalida or { 2846.5625, -1892.2548828125, 10.9296875, 0, 0 })
            setElementPosition(target, x, y, z)
            setElementInterior(target, int)
            setElementDimension(target, dim)
            if type(executeCommandHandler) == "function" then
                executeCommandHandler("qrt", target)
            end
        end
        
        exports["crp_notify"]:AddDefault(player, "success", "Arrestos", "Has liberado a " .. getPlayerName(target):gsub("_", " ") .. " de prisión y enviado a la salida.")
        exports["crp_notify"]:AddDefault(target, "success", "Arrestos", "Has sido liberado de prisión por " .. getPlayerName(player):gsub("_", " ") .. ".")
    else
        exports["crp_notify"]:AddDefault(player, "error", "Arrestos", "Jugador no encontrado (ID: " .. idObjetivo .. ").")
    end
end)
