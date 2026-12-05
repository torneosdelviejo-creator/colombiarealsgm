local sessionStarts = {}
p = {}

local warningDB = nil -- SQLite para motivos de advertencias

addEventHandler("onPlayerJoin", root, function()
    sessionStarts[source] = getTickCount()
end)

addEventHandler("onPlayerQuit", root, function()
    sessionStarts[source] = nil
end)

addEventHandler("onResourceStart", resourceRoot, function()
    for _, p in ipairs(getElementsByType("player")) do
        sessionStarts[p] = getTickCount()
    end
    
    exports.sql:query_free("DROP TABLE IF EXISTS faction_logs")
    exports.sql:query_free("CREATE TABLE IF NOT EXISTS faction_logs (id INT AUTO_INCREMENT PRIMARY KEY, factionID INT, action VARCHAR(64), member VARCHAR(64), reason TEXT, date DATETIME DEFAULT CURRENT_TIMESTAMP)")
    exports.sql:query_free("CREATE TABLE IF NOT EXISTS faction_warnings (factionID INTEGER PRIMARY KEY, count INTEGER DEFAULT 0)")

    -- Base SQLite local SOLO para historial de motivos de advertencias
    warningDB = dbConnect("sqlite", "faction_warning_logs.db")
    if warningDB then
        dbExec(warningDB, [[
            CREATE TABLE IF NOT EXISTS faction_warning_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                factionID INTEGER,
                staffName TEXT,
                action TEXT,
                reason TEXT,
                ts INTEGER
            )
        ]])
    else
        outputDebugString("[interfaz-f3] No se pudo abrir SQLite faction_warning_logs.db", 1)
    end
end)

function canManageFaction(player, factionID)
    local pFactions = exports.factions:getPlayerFactions(player)
    if not pFactions then return false end
    return true
end

--- getVehicleNameFromModel devuelve false en modelos custom (newmodels / crp_vehicle_models).
local function resolveFactionVehicleModelName(model)
	local mid = tonumber(model)
	if not mid then
		return tostring(model or "N/A")
	end
	local native = getVehicleNameFromModel(mid)
	if type(native) == "string" and native ~= "" then
		return native
	end
	local crp = getResourceFromName("crp_vehicle_models")
	if crp and getResourceState(crp) == "running" then
		local ok, label = pcall(function()
			return exports.crp_vehicle_models:getDisplayNameForModelId(mid)
		end)
		if ok and type(label) == "string" and label ~= "" then
			return label
		end
	end
	return "Modelo " .. mid
end

local function revokeWeaponLicensesForFactionRemoval(characterID, factionID, revokedByName)
    characterID = tonumber(characterID)
    factionID = tonumber(factionID)
    if not characterID or not factionID then return 0 end
    if factionID ~= 1 and factionID ~= 5 and factionID ~= 13 then return 0 end

    local affected = exports.sql:query_assoc("SELECT licenciaID FROM licencias_armas WHERE status = 0 AND cID = " .. characterID) or {}
    if #affected == 0 then return 0 end

    exports.sql:query_free("UPDATE licencias_armas SET status = 55 WHERE status = 0 AND cID = " .. characterID)
    return #affected
end

local function removeFactionMemberPlate(characterID, factionID)
    characterID = tonumber(characterID)
    factionID = tonumber(factionID)
    if not characterID or not factionID then return end
    exports.sql:query_free("DELETE FROM faction_member_plates WHERE characterID = " .. characterID .. " AND factionID = " .. factionID)
end

local function sendFactionData(player, fIndex)
    if not isElement(player) then return end
    
    local pFactions = exports.factions:getPlayerFactions(player)
    
    if not pFactions then return end
    
    local factionID
    
    if type(fIndex) == "number" then
        if fIndex <= #pFactions then
            factionID = pFactions[fIndex]
        else
            return 
        end
    else
        if #pFactions > 0 then factionID = pFactions[1] end
    end
    
    if not factionID then return end

    local faction = tonumber(factionID)
    
    local result = exports.sql:query_assoc("SELECT c.characterName, cf.factionLeader, cf.factionRank, cf.factionSueldo, DATEDIFF(NOW(),c.lastLogin) AS days FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. faction .. " ORDER BY cf.factionRank DESC, c.characterName ASC")

    local members = {}
    if result then
        for _, value in ipairs(result) do
             if value.characterName then
                local targetComp = getPlayerFromName(value.characterName:gsub(" ", "_"))
                local isOnline = targetComp and exports.players:isLoggedIn(targetComp)
                local pID = -1
                local hours = 0.0
                
                if isOnline then
                    pID = getElementData(targetComp, "playerid") or -1
                    if sessionStarts[targetComp] then
                        local ms = getTickCount() - sessionStarts[targetComp]
                        hours = math.floor( (ms / 3600000) * 10 ) / 10
                    end
                end
                
                table.insert(members, {
                    tostring(value.characterName), 
                    value.factionLeader, 
                    value.factionRank, 
                    value.factionSueldo, 
                    isOnline and -1 or value.days, 
                    pID, 
                    hours
                })
             end
        end
    end

    local dbRanks = {}
    local rankResult = exports.sql:query_assoc("SELECT factionRankName FROM faction_ranks WHERE factionID = " .. faction .. " ORDER BY factionRankID ASC")
    if rankResult then
        for _, v in ipairs(rankResult) do
            table.insert(dbRanks, v.factionRankName)
        end
    end

    local warnings = 0
    local warnResult = exports.sql:query_assoc_single("SELECT count FROM faction_warnings WHERE factionID = " .. faction)
    if warnResult then warnings = tonumber(warnResult.count) or 0 end
    
    -- cargar historial de advertencias desde SQLite
    local warningLogs = {}
    if warningDB then
        local qh = dbQuery(warningDB, "SELECT staffName, action, reason, ts AS timestamp FROM faction_warning_logs WHERE factionID = ? ORDER BY ts DESC LIMIT 20", faction)
        local result = dbPoll(qh, -1)
        if result and type(result) == "table" then
            warningLogs = result
        end
    end
    
    local budget = 0
    local bResult = exports.sql:query_assoc_single("SELECT factionPresupuesto FROM factions WHERE factionID = " .. faction)
    if bResult then budget = tonumber(bResult.factionPresupuesto) or 0 end
    
    local name = "Faccion"
    local nResult = exports.sql:query_assoc_single("SELECT groupName FROM wcf1_group WHERE groupID = (SELECT groupID FROM factions WHERE factionID = " .. faction .. ")") 
    
    if nResult then name = nResult.groupName end

    if name == "Faccion" then
         local fRes = exports.sql:query_assoc_single("SELECT factionName FROM factions WHERE factionID = " .. faction)
         if fRes and fRes.factionName then name = fRes.factionName end
    end
    
    
    local isAdmin = exports.players:getOption(player, "staffduty")
    
    local factionVehicles = {}
    local vResult = exports.sql:query_assoc("SELECT vehicleID, model, numberplate FROM vehicles WHERE characterID = " .. -faction)
    if vResult then
        -- Obtener la tabla global 'entrou' del sistema de maletero
        local entrou = getResourceFromName("ModdingCL_baul") and getResourceState(getResourceFromName("ModdingCL_baul")) == "running" and getResourceRootElement(getResourceFromName("ModdingCL_baul")) and getElementData(getResourceRootElement(getResourceFromName("ModdingCL_baul")), "entrou")
        if not entrou then
            -- fallback: intentar acceder como variable global
            entrou = _G["entrou"]
        end
        for _, veh in ipairs(vResult) do
            local vehID = tonumber(veh.vehicleID)
            local vehElement = exports.vehicles:getVehicle(vehID)
            local status = "Libre"
            local fuel = "100%"
            if isElement(vehElement) then
                local f = getElementData(vehElement, "fuel")
                if f then fuel = math.floor(tonumber(f)) .. "%" end
                -- Revisar ocupantes normales
                for i = 0, getVehicleMaxPassengers(vehElement) or 3 do
                    if getVehicleOccupant(vehElement, i) then
                        status = "En uso"
                        break
                    end
                end
                -- Si sigue libre, revisar si hay alguien en el maletero
                if status == "Libre" and entrou then
                    for player, _ in pairs(entrou) do
                        if isElement(player) and isElementAttached(player) then
                            local attachedTo = getElementAttachedTo(player)
                            if attachedTo == vehElement then
                                status = "Ocupado"
                                break
                            end
                        end
                    end
                end
            end
            table.insert(factionVehicles, {
                vehID,
                resolveFactionVehicleModelName(veh.model),
                fuel,
                status,
                veh.numberplate or "N/A",
                tonumber(veh.model) or 0,
                (isElement(vehElement) and getVehicleType(vehElement)) or "",
            })
        end
    end

    local kickLogs = {}
    local klResult = exports.sql:query_assoc("SELECT member, reason, date FROM faction_logs WHERE factionID = " .. faction .. " AND action = 'Expulsion' ORDER BY date DESC LIMIT 100")
    if klResult then
        for _, row in ipairs(klResult) do
            local razonCompleta = tostring(row.reason or "Sin razon")
            local encargado = "Desconocido"
            local razonLimpia = razonCompleta
            local patronEncargado = razonCompleta:match("%(por (.+)%)$")
            if patronEncargado then
                encargado = patronEncargado
                razonLimpia = razonCompleta:gsub("%s*%(por .+%)$", "")
            end
            local fechaStr = tostring(row.date or "")
            local anio, mes, dia, hora, minuto = fechaStr:match("(%d+)-(%d+)-(%d+)%s+(%d+):(%d+)")
            local fechaFormateada = "N/A"
            local horarioFormateado = "N/A"
            if anio and mes and dia and hora and minuto then
                fechaFormateada = dia .. "/" .. mes .. "/" .. anio
                local horaNum = tonumber(hora) or 0
                local minNum = tonumber(minuto) or 0
                horaNum = horaNum - 5
                if horaNum < 0 then horaNum = horaNum + 24 end
                horarioFormateado = string.format("%02d:%02d", horaNum, minNum)
            end
            table.insert(kickLogs, {
                encargado = encargado,
                expulsado = tostring(row.member or "Desconocido"),
                razon = razonLimpia,
                fecha = fechaFormateada,
                horario = horarioFormateado
            })
        end
    end

    local conquestData = nil
    local crp = getResourceFromName("crp_conquistas")
    if crp and getResourceState(crp) == "running" then
        local res = call(crp, "getFactionConquestInfo", faction)
        if type(res) == "table" and res.isConquestFaction then
            conquestData = res
        end
    end

    local uniformData = nil
    local uniRes = getResourceFromName("uniformes")
    if uniRes and getResourceState(uniRes) == "running" then
        local genero = 1
        local charID = exports.players and exports.players.getCharacterID and tonumber(exports.players:getCharacterID(player))
        if charID and charID > 0 then
            local row = exports.sql:query_assoc_single("SELECT genero FROM characters WHERE characterID = " .. charID .. " LIMIT 1")
            if row and tonumber(row.genero) == 2 then genero = 2 end
        end
        local res = call(uniRes, "getFactionUniforms", faction, genero)
        if type(res) == "table" and res.uniforms and #res.uniforms > 0 then
            uniformData = res
        end
    end

    if type(F3Logros_sendIfAllowed) == "function" then
        F3Logros_sendIfAllowed(player, faction)
    end

    local memberSlotCap, memberCountTowardCap
    if exports.factions and exports.factions.getFactionMemberSlotCapForFaction then
        memberSlotCap = tonumber(exports.factions:getFactionMemberSlotCapForFaction(faction))
    end
    if exports.factions and exports.factions.getFactionRosterCountTowardCap then
        memberCountTowardCap = tonumber(exports.factions:getFactionRosterCountTowardCap(faction))
    end

    local factionType = nil
    if exports.factions and exports.factions.getFactionTipe then
        factionType = tonumber(exports.factions:getFactionTipe(faction))
    end

    triggerClientEvent(player, "facc:show", player, faction, members, budget, name, dbRanks, isAdmin, warnings, warningLogs, factionVehicles, memberSlotCap, memberCountTowardCap, kickLogs, conquestData, uniformData, factionType)
end

local function refreshFactionPanelByID(player, factionID)
    if not isElement(player) then return end
    local playerFactions = exports.factions:getPlayerFactions(player) or {}
    local idx = 1

    factionID = tonumber(factionID)
    if factionID then
        for i, fid in ipairs(playerFactions) do
            if tonumber(fid) == factionID then
                idx = i
                break
            end
        end
    end

    sendFactionData(player, idx)
    triggerClientEvent(player, "facc:activateKey", player, idx, playerFactions)
end

addEvent("facc:show", true)
addEventHandler("facc:show", root, function(fIndex)
    if client ~= source then return end
    sendFactionData(source, fIndex)
end)

addEvent("facc:updateRanks", true)
addEventHandler("facc:updateRanks", root, function(factionID, ranksTable)
    if client ~= source then return end
    
    local factionID = tonumber(factionID)
    local player = source
    
    local isLeader = exports.factions:isPlayerInFaction(player, factionID, 1) or getElementData(player, "account:gmduty")
    if not isLeader then return end
    
    if type(ranksTable) ~= "table" then return end
    
    local count = #ranksTable
    
    exports.sql:query_free("DELETE FROM faction_ranks WHERE factionID = " .. factionID)
    
    for i, rankName in ipairs(ranksTable) do
        local safeName = rankName:gsub("'", "") 
        exports.sql:query_free("INSERT INTO faction_ranks (factionID, factionRankID, factionRankName) VALUES (%d, %d, '%s')", factionID, i, safeName)
    end
    
    exports.sql:query_free("UPDATE character_to_factions SET factionRank = " .. count .. " WHERE factionID = " .. factionID .. " AND factionRank > " .. count)
    
    outputChatBox("Lista de rangos guardada correctamente.", player, 0, 255, 0)
    
    setTimer(function()
        refreshFactionPanelByID(player, factionID)
    end, 200, 1)
end)

addEvent("facc:setMemberLevel", true)
addEventHandler("facc:setMemberLevel", root, function(factionID, charName, newLevel)
    if client ~= source then return end
    
    local factionID = tonumber(factionID)
    local newLevel = tonumber(newLevel)
    local player = source
    
    local isLeader = exports.factions:isPlayerInFaction(player, factionID, 1) or getElementData(player, "account:gmduty")
    
    if isLeader then
        local user = exports.sql:query_assoc_single("SELECT userID FROM characters WHERE characterName = '%s'", tostring(charName))
        if user then
            exports.sql:query_free("UPDATE character_to_factions SET factionLeader = " .. newLevel .. " WHERE factionID = " .. factionID .. " AND characterID = (SELECT characterID FROM characters WHERE characterName = '"..tostring(charName).."')")
            exports.GMCore:actualizarPermisosEnForo(user.userID)
            
            outputChatBox("Permisos actualizados para " .. charName, player, 0, 255, 0)
            
             setTimer(function()
                refreshFactionPanelByID(player, factionID)
            end, 200, 1)
        end
    end
end)

local pendingInvites = {}
local syncClientFactionKeys

local function processInviteDecision(player, accepted)
    local invite = pendingInvites[player]
    if not invite then
        outputChatBox("No tienes invitaciones pendientes.", player, 255, 0, 0)
        triggerClientEvent(player, "facc:clearInvite", player)
        return
    end

    if isTimer(invite.timer) then killTimer(invite.timer) end
    pendingInvites[player] = nil
    triggerClientEvent(player, "facc:clearInvite", player)

    if not accepted then
        outputChatBox("Has rechazado la invitacion.", player, 255, 0, 0)
        if isElement(invite.inviter) then
            outputChatBox(getPlayerName(player):gsub("_", " ") .. " rechazo tu invitacion.", invite.inviter, 255, 0, 0)
        end
        return
    end

    local factionID = tonumber(invite.faction)
    if not factionID then
        outputChatBox("Error interno: invitacion invalida.", player, 255, 0, 0)
        return
    end

    if exports.factions:isFactionMemberCapReachedForPlayer(factionID, player) then
        local cap = exports.factions:getFactionMemberSlotCapForFaction(factionID) or 0
        outputChatBox("Esta faccion ya tiene el maximo de " .. cap .. " miembros (sin contar personajes con pstaff=1). No puedes unirte.", player, 255, 0, 0)
        if isElement(invite.inviter) then
            outputChatBox(getPlayerName(player):gsub("_", " ") .. " no pudo unirse: cupo de " .. cap .. " miembros (sin contar personajes con pstaff=1).", invite.inviter, 255, 160, 0)
        end
        return
    end

    -- Keep factions resource cache and forum groups in sync instantly.
    local joined = exports.factions:joinFactionForcex(player, factionID)
    if not joined then
        local characterID = exports.players:getCharacterID(player)
        if not characterID then
            outputChatBox("Error interno: no se pudo verificar tu personaje.", player, 255, 0, 0)
            return
        end

        local already = exports.sql:query_assoc_single("SELECT 1 AS ok FROM character_to_factions WHERE characterID = " .. characterID .. " AND factionID = " .. factionID .. " LIMIT 1")
        if not already then
            if exports.factions:isFactionMemberCapReachedForPlayer(factionID, player) then
                local cap = exports.factions:getFactionMemberSlotCapForFaction(factionID) or 0
                outputChatBox("La faccion llego al maximo de " .. cap .. " miembros (sin contar personajes con pstaff=1). No se pudo completar el ingreso.", player, 255, 0, 0)
                if isElement(invite.inviter) then
                    outputChatBox("El cupo (" .. cap .. " miembros, sin contar personajes con pstaff=1) se lleno antes de que aceptara.", invite.inviter, 255, 160, 0)
                end
                return
            end
            exports.sql:query_free("INSERT INTO character_to_factions (characterID, factionID, factionRank) VALUES (" .. characterID .. ", " .. factionID .. ", 1)")
        end
        exports.factions:loadPlayer(player)
    end

    outputChatBox("Has aceptado la invitacion.", player, 0, 255, 0)
    if isElement(invite.inviter) then
        outputChatBox(getPlayerName(player):gsub("_", " ") .. " acepto tu invitacion.", invite.inviter, 0, 255, 0)
        refreshFactionPanelByID(invite.inviter, factionID)
    end

    syncClientFactionKeys(player, factionID)
end

syncClientFactionKeys = function(player, preferredFactionID)
    if not isElement(player) then return end
    local playerFactions = exports.factions:getPlayerFactions(player) or {}
    local idx = 1
    if preferredFactionID then
        for i, fid in ipairs(playerFactions) do
            if tonumber(fid) == tonumber(preferredFactionID) then
                idx = i
                break
            end
        end
    end
    triggerClientEvent(player, "facc:activateKey", player, idx, playerFactions)
end

-- Backward-compatible alias for previous typo used in some hot-reloaded states.
syncClientFactinKeys = syncClientFactionKeys

addEvent("facc:sendInvite", true)
addEventHandler("facc:sendInvite", root, function(factionID, targetName)
    if client ~= source then return end
    
    local player = source
    factionID = tonumber(factionID)
    if not factionID then
        outputChatBox("Faccion invalida.", player, 255, 0, 0)
        return
    end

    local canInvite = exports.factions:isPlayerInFaction(player, factionID, 1) or getElementData(player, "account:gmduty") or exports.players:getOption(player, "staffduty")
    if not canInvite then
        outputChatBox("No tienes permisos para invitar en esta faccion.", player, 255, 0, 0)
        return
    end

    local target = getPlayerFromName(targetName:gsub(" ", "_"))
    
    if not target then
        outputChatBox("Jugador no encontrado.", player, 255, 0, 0)
        return
    end
    
    if exports.factions:isPlayerInFaction(target, factionID) then
        outputChatBox("El jugador ya esta en esta faccion.", player, 255, 0, 0)
        return
    end

    if exports.factions:isFactionMemberCapReachedForPlayer(factionID, target) then
        local cap = exports.factions:getFactionMemberSlotCapForFaction(factionID) or 0
        outputChatBox("Esta faccion ya tiene el maximo de " .. cap .. " miembros (sin contar personajes con pstaff=1). No puedes invitar a mas gente.", player, 255, 0, 0)
        return
    end
    
    local targetFactions = exports.factions:getPlayerFactions(target)
    if targetFactions and #targetFactions > 0 then

    end

    pendingInvites[target] = {
        faction = factionID,
        inviter = player,
        timer = setTimer(function(p)
            if pendingInvites[p] then
                pendingInvites[p] = nil
                outputChatBox("La invitacion ha expirado.", p, 255, 0, 0)
                triggerClientEvent(p, "facc:inviteExpired", p)
            end
        end, 10000, 1, target)
    }

    local factionName = exports.factions:getFactionName(factionID) or ("Faccion " .. tostring(factionID))

    triggerClientEvent(target, "facc:receiveInvite", target, getPlayerName(player):gsub("_", " "), tonumber(factionID), factionName, 10)
    outputChatBox(getPlayerName(player):gsub("_", " ") .. " te ha invitado a unirte a: " .. factionName .. ".", target, 0, 255, 0)
    outputChatBox("Tienes una solicitud de faccion pendiente.", target, 0, 255, 0)
    outputChatBox("Invitacion enviada a " .. targetName .. " para la faccion " .. factionName .. ".", player, 0, 255, 0)
end)

addEvent("facc:respondInvite", true)
addEventHandler("facc:respondInvite", root, function(accepted)
    if client ~= source then return end
    processInviteDecision(source, accepted and true or false)
end)

addCommandHandler("aceptarinv", function(player)
    processInviteDecision(player, true)
end)

addCommandHandler("rechazarinv", function(player)
    processInviteDecision(player, false)
end)

addEvent("facc:updateSalary", true)
addEventHandler("facc:updateSalary", root, function(factionID, charName, newSalary)
    if client ~= source then return end
    
    local factionID = tonumber(factionID)
    local newSalary = tonumber(newSalary)
    local player = source
    
    if not newSalary or newSalary < 0 then
        outputChatBox("El sueldo debe ser un numero positivo.", player, 255, 0, 0)
        return
    end
    
    if newSalary > 10000000 then
        outputChatBox("El sueldo maximo permitido es de 10 Millones.", player, 255, 0, 0)
        return
    end
    
    local isLeader = exports.factions:isPlayerInFaction(player, factionID, 1) or getElementData(player, "account:gmduty")
    
    if isLeader then
        local safeName = tostring(charName):gsub("'", "''")
        local user = exports.sql:query_assoc_single("SELECT userID, characterID FROM characters WHERE characterName = '%s'", safeName)
        if user then
            exports.sql:query_free("UPDATE character_to_factions SET factionSueldo = " .. newSalary .. " WHERE factionID = " .. factionID .. " AND characterID = " .. user.characterID)
            
            outputChatBox("Sueldo actualizado para " .. charName .. " a $" .. newSalary, player, 0, 255, 0)
            
            setTimer(function()
                refreshFactionPanelByID(player, factionID)
            end, 200, 1)
        else
             outputChatBox("Error: Jugador no encontrado en base de datos.", player, 255, 0, 0)
        end
    else
        outputChatBox("No tienes permisos para realizar esta accion.", player, 255, 0, 0)
    end
end)

addEvent("facc:kickMember", true)
addEventHandler("facc:kickMember", root, function(factionID, memberName, reason)
    if client ~= source then return end
    local factionID = tonumber(factionID)
    local player = source
    local reason = (reason and reason ~= "") and reason or "Sin razon especificada"
    
    local isLeader = exports.factions:isPlayerInFaction(player, factionID, 1) or getElementData(player, "account:gmduty")
    
    if isLeader then
        local safeName = tostring(memberName):gsub("'", "''")
        local safeReason = tostring(reason):gsub("'", "''") .. " (por " .. getPlayerName(player):gsub("_", " ") .. ")"
        
        if memberName == getPlayerName(player):gsub("_", " ") then
             outputChatBox("No puedes expulsarte a ti mismo.", player, 255, 0, 0)
             return
        end

        local user = exports.sql:query_assoc_single("SELECT userID, characterID FROM characters WHERE characterName = '%s'", safeName)
        
        if user then
            local target = getPlayerFromName(memberName:gsub(" ", "_"))
            local removedLive = false

            if isElement(target) and exports.players:isLoggedIn(target) then
                removedLive = exports.factions:leaveFactionForcex(target, factionID) and true or false
            end

            if not removedLive then
                exports.sql:query_free("DELETE FROM character_to_factions WHERE factionID = " .. factionID .. " AND characterID = " .. user.characterID)

                local facInfo = exports.sql:query_assoc_single("SELECT groupID FROM factions WHERE factionID = " .. factionID)
                if facInfo and facInfo.groupID then
                     exports.sql:query_free("DELETE FROM wcf1_user_to_groups WHERE userID = " .. user.userID .. " AND groupID = " .. facInfo.groupID)
                end

                exports.GMCore:actualizarPermisosEnForo(user.userID)
            end

            local revokedCount = revokeWeaponLicensesForFactionRemoval(user.characterID, factionID, getPlayerName(player):gsub("_", " "))
            removeFactionMemberPlate(user.characterID, factionID)
            
            exports.sql:query_free("INSERT INTO faction_logs (factionID, action, member, reason) VALUES (%d, '%s', '%s', '%s')", factionID, "Expulsion", safeName, safeReason)
            
            outputChatBox("Has expulsado a " .. memberName .. " de la faccion.", player, 0, 255, 0)
            if revokedCount > 0 then
                outputChatBox("Se anularon automaticamente " .. revokedCount .. " licencia(s) de armas.", player, 255, 194, 14)
            end

            if target then
                outputChatBox("Has sido expulsado de la faccion por " .. getPlayerName(player):gsub("_", " ") .. ". Razon: " .. reason, target, 255, 0, 0)
                if revokedCount > 0 then
                    outputChatBox("Tus licencias de armas fueron anuladas automaticamente al salir de la faccion.", target, 255, 0, 0)
                end
                triggerClientEvent(target, "facc:hide", target)
                syncClientFactionKeys(target)
            end
            
            setTimer(function()
                refreshFactionPanelByID(player, factionID)
            end, 200, 1)
        else
            outputChatBox("Jugador no encontrado.", player, 255, 0, 0)
        end
    else
        outputChatBox("No tienes permisos.", player, 255, 0, 0)
    end
end)

addEvent("facc:promoteMember", true)
addEventHandler("facc:promoteMember", root, function(factionID, memberName)
    if client ~= source then return end
    
    local factionID = tonumber(factionID)
    local player = source
    
    local isLeader = exports.factions:isPlayerInFaction(player, factionID, 1) or getElementData(player, "account:gmduty")
    
    if isLeader then
        local safeName = tostring(memberName):gsub("'", "''")
        local user = exports.sql:query_assoc_single("SELECT userID, characterID FROM characters WHERE characterName = '%s'", safeName)
        
        if user then
            local current = exports.sql:query_assoc_single("SELECT factionRank FROM character_to_factions WHERE factionID = " .. factionID .. " AND characterID = " .. user.characterID)
            if current then
                local newRank = current.factionRank + 1
                
                local ranksQuery = exports.sql:query_assoc("SELECT factionRankID FROM faction_ranks WHERE factionID = " .. factionID)
                local maxRanks = ranksQuery and #ranksQuery or 0
                
                if newRank > maxRanks then
                    outputChatBox("Este jugador ya tiene el rango maximo.", player, 255, 0, 0)
                    return
                end
                
                exports.sql:query_free("UPDATE character_to_factions SET factionRank = " .. newRank .. " WHERE factionID = " .. factionID .. " AND characterID = " .. user.characterID)
                
                local rInfo = exports.sql:query_assoc_single("SELECT factionRankName FROM faction_ranks WHERE factionID = " .. factionID .. " AND factionRankID = " .. newRank)
                local rName = rInfo and rInfo.factionRankName or ("Rango " .. newRank)
                
                outputChatBox("Has ascendido a " .. memberName .. " al rango " .. rName, player, 0, 255, 0)
                
                 setTimer(function()
                    refreshFactionPanelByID(player, factionID)
                end, 200, 1)
            end
        end
    else
        outputChatBox("No tienes permisos.", player, 255, 0, 0)
    end
end)

addEvent("facc:demoteMember", true)
addEventHandler("facc:demoteMember", root, function(factionID, memberName)
    if client ~= source then return end
    
    local factionID = tonumber(factionID)
    local player = source
    
    local isLeader = exports.factions:isPlayerInFaction(player, factionID, 1) or getElementData(player, "account:gmduty")
    
    if isLeader then
        local safeName = tostring(memberName):gsub("'", "''")
        local user = exports.sql:query_assoc_single("SELECT userID, characterID FROM characters WHERE characterName = '%s'", safeName)
        
        if user then
            local current = exports.sql:query_assoc_single("SELECT factionRank FROM character_to_factions WHERE factionID = " .. factionID .. " AND characterID = " .. user.characterID)
            if current then
                local newRank = math.max(1, current.factionRank - 1)
                exports.sql:query_free("UPDATE character_to_factions SET factionRank = " .. newRank .. " WHERE factionID = " .. factionID .. " AND characterID = " .. user.characterID)
                
                local rInfo = exports.sql:query_assoc_single("SELECT factionRankName FROM faction_ranks WHERE factionID = " .. factionID .. " AND factionRankID = " .. newRank)
                local rName = rInfo and rInfo.factionRankName or ("Rango " .. newRank)
                
                outputChatBox("Has degradado a " .. memberName .. " al rango " .. rName, player, 0, 255, 0)
                
                 setTimer(function()
                    refreshFactionPanelByID(player, factionID)
                end, 200, 1)
            end
        end
    else
        outputChatBox("No tienes permisos.", player, 255, 0, 0)
    end
end)

local function addFactionWarning(player, fid, reason)
    if not exports.players:getOption(player, "staffduty") then return end
    fid = tonumber(fid)
    if not fid then return end

    reason = tostring(reason or ""):gsub("'", "")
    if reason == "" then
        outputChatBox("Debes ingresar un motivo para la advertencia.", player, 255, 100, 100)
        return
    end

    local query = exports.sql:query_assoc_single("SELECT count FROM faction_warnings WHERE factionID = " .. fid)
    local current = query and tonumber(query.count) or 0

    if current >= 3 then
        outputChatBox("La faccion ya tiene 3 advertencias.", player, 255, 0, 0)
        return
    end

    exports.sql:query_free("REPLACE INTO faction_warnings (factionID, count) VALUES (" .. fid .. ", " .. (current + 1) .. ")")

    local rt = getRealTime()
    local ts = rt and rt.timestamp or 0
    local staffName = getPlayerName(player):gsub("_", " ")
    if warningDB then
        dbExec(warningDB, "INSERT INTO faction_warning_logs (factionID, staffName, action, reason, ts) VALUES (?, ?, ?, ?, ?)",
            fid, staffName, "add", reason, ts
        )
    end

    outputChatBox("Advertencia anadida a faccion " .. fid .. ". Total: " .. (current + 1) .. "/3", player, 0, 255, 0)
    refreshFactionPanelByID(player, fid)
end

local function removeFactionWarning(player, fid, reason)
    if not exports.players:getOption(player, "staffduty") then return end
    fid = tonumber(fid)
    if not fid then return end

    reason = tostring(reason or ""):gsub("'", "")
    if reason == "" then
        outputChatBox("Debes ingresar un motivo para remover la advertencia.", player, 255, 100, 100)
        return
    end

    local query = exports.sql:query_assoc_single("SELECT count FROM faction_warnings WHERE factionID = " .. fid)
    local current = query and tonumber(query.count) or 0

    if current <= 0 then
        outputChatBox("La faccion no tiene advertencias.", player, 255, 0, 0)
        return
    end

    exports.sql:query_free("UPDATE faction_warnings SET count = " .. (current - 1) .. " WHERE factionID = " .. fid)

    local rt = getRealTime()
    local ts = rt and rt.timestamp or 0
    local staffName = getPlayerName(player):gsub("_", " ")
    if warningDB then
        dbExec(warningDB, "INSERT INTO faction_warning_logs (factionID, staffName, action, reason, ts) VALUES (?, ?, ?, ?, ?)",
            fid, staffName, "remove", reason, ts
        )
    end

    outputChatBox("Advertencia eliminada a faccion " .. fid .. ". Total: " .. (current - 1) .. "/3", player, 0, 255, 0)
    refreshFactionPanelByID(player, fid)
end

addCommandHandler("poneradv", function(player, cmd, fid, ...)
    if not fid then
        outputChatBox("Uso: /poneradv [ID Faccion] [motivo]", player, 255, 100, 100)
        return
    end
    local reason = table.concat({...}, " ")
    addFactionWarning(player, fid, reason)
end)

addCommandHandler("eliminaradv", function(player, cmd, fid, ...)
    if not fid then
        outputChatBox("Uso: /eliminaradv [ID Faccion] [motivo]", player, 255, 100, 100)
        return
    end
    local reason = table.concat({...}, " ")
    removeFactionWarning(player, fid, reason)
end)

addEvent("facc:addWarning", true)
addEventHandler("facc:addWarning", root, function(fid, reason)
    if client ~= source then return end
    addFactionWarning(source, fid, reason)
end)

addEvent("facc:removeWarning", true)
addEventHandler("facc:removeWarning", root, function(fid, reason)
    if client ~= source then return end
    removeFactionWarning(source, fid, reason)
end)

local CEPO_MSG = "Este vehículo está en el depósito policial por un cepo. No puedes traerlo."
local faccVehActionAt = {}

local function faccVehThrottled(player)
    local now = getTickCount()
    local last = faccVehActionAt[player]
    if last and now - last < 800 then
        return true
    end
    faccVehActionAt[player] = now
    return false
end

local function factionVehicleRow(vehID)
    return exports.sql:query_assoc_single(
        "SELECT vehicleID, characterID, cepo, garaje FROM vehicles WHERE vehicleID = " .. vehID
    )
end

local function vehicleHasCepo(vehicle, row)
    if isElement(vehicle) and tonumber(getElementData(vehicle, "cepo")) == 1 then
        return true
    end
    return row and tonumber(row.cepo) == 1
end

local function vehicleIsOccupied(vehicle)
    if not isElement(vehicle) then
        return false
    end
    for i = 0, getVehicleMaxPassengers(vehicle) or 3 do
        if getVehicleOccupant(vehicle, i) then
            return true
        end
    end
    return false
end

local function clearGarageFlag(vehID)
    exports.sql:query_free("UPDATE vehicles SET garaje = 0 WHERE vehicleID = " .. vehID)
end

local function spawnGarageVehicleAtRespawn(vehID)
    exports.sql:query_free(
        "UPDATE vehicles SET garaje = 0, inactivo = 0, "
        .. "posX = respawnPosX, posY = respawnPosY, posZ = respawnPosZ, "
        .. "rotX = respawnRotX, rotY = respawnRotY, rotZ = respawnRotZ, "
        .. "interior = respawnInterior, dimension = respawnDimension "
        .. "WHERE vehicleID = " .. vehID
    )
    if exports.vehicles and exports.vehicles.reloadVehicle then
        exports.vehicles:reloadVehicle(vehID)
    end
    local vehicle = exports.vehicles:getVehicle(vehID)
    if isElement(vehicle) then
        setElementFrozen(vehicle, false)
        return vehicle
    end
    return false
end

local function spawnGarageVehicleNearPlayer(player, vehID)
    if not exports.vehicles or not exports.vehicles.forceReloadVehicleBehindPlayer then
        return false
    end
    if not exports.vehicles:forceReloadVehicleBehindPlayer(player, vehID) then
        return false
    end
    local vehicle = exports.vehicles:getVehicle(vehID)
    if not isElement(vehicle) then
        return false
    end
    setElementFrozen(vehicle, false)
    setElementCollisionsEnabled(vehicle, true)
    setElementAlpha(vehicle, 255)
    return vehicle
end

addEvent("facc:respawnVehicle", true)
addEventHandler("facc:respawnVehicle", root, function(factionID, vehID)
    if client ~= source then return end

    local factionID = tonumber(factionID)
    local vehID = tonumber(vehID)
    local player = source
    if not factionID or not vehID then return end
    if faccVehThrottled(player) then return end

    if getElementDimension(player) == 3393 then
        outputChatBox("No puedes regenerar vehículos en esta dimensión.", player, 255, 0, 0)
        return
    end

    if not exports.factions:isPlayerInFaction(player, factionID) then return end

    local check = factionVehicleRow(vehID)
    if not check or tonumber(check.characterID) ~= -factionID then
        outputChatBox("Este vehiculo no pertenece a tu faccion.", player, 255, 0, 0)
        return
    end

    local vehicle = exports.vehicles:getVehicle(vehID)
    if vehicleHasCepo(vehicle, check) then
        outputChatBox(CEPO_MSG, player, 255, 80, 80)
        return
    end

    if isElement(vehicle) then
        if vehicleIsOccupied(vehicle) then
            outputChatBox("El vehiculo esta ocupado, no se puede regenerar.", player, 255, 0, 0)
            return
        end
        if tonumber(check.garaje) == 1 then
            clearGarageFlag(vehID)
        end
        local vida = getElementHealth(vehicle)
        respawnVehicle(vehicle)
        setElementHealth(vehicle, vida)
        setElementFrozen(vehicle, false)
        local rx, ry, rz = getElementRotation(vehicle)
        setVehicleRotation(vehicle, 0, 0, rz)
        outputChatBox("Vehiculo regenerado correctamente.", player, 0, 255, 0)
    elseif tonumber(check.garaje) == 1 then
        if not spawnGarageVehicleAtRespawn(vehID) then
            outputChatBox("No se pudo regenerar el vehiculo en su punto.", player, 255, 0, 0)
            return
        end
        outputChatBox("Vehiculo regenerado en su punto.", player, 0, 255, 0)
    else
        outputChatBox("El vehiculo no esta generado en el mundo.", player, 255, 0, 0)
        return
    end

    setTimer(function()
        if isElement(player) then
            refreshFactionPanelByID(player, factionID)
        end
    end, 200, 1)
end)

addEvent("facc:warpVehicle", true)
addEventHandler("facc:warpVehicle", root, function(factionID, vehID)
    if client ~= source then return end

    local factionID = tonumber(factionID)
    local vehID = tonumber(vehID)
    local player = source
    if not factionID or not vehID then return end
    if faccVehThrottled(player) then return end

    if getElementDimension(player) == 3393 then
        outputChatBox("No puedes traer vehículos en esta dimensión.", player, 255, 0, 0)
        return
    end

    if not exports.factions:isPlayerInFaction(player, factionID) then return end

    local check = factionVehicleRow(vehID)
    if not check or tonumber(check.characterID) ~= -factionID then
        outputChatBox("Este vehiculo no pertenece a tu faccion.", player, 255, 0, 0)
        return
    end

    local vehicle = exports.vehicles:getVehicle(vehID)
    if vehicleHasCepo(vehicle, check) then
        outputChatBox(CEPO_MSG, player, 255, 80, 80)
        return
    end

    if not isElement(vehicle) and tonumber(check.garaje) == 1 then
        vehicle = spawnGarageVehicleNearPlayer(player, vehID)
        if not isElement(vehicle) then
            outputChatBox("No se pudo sacar el vehiculo del garaje.", player, 255, 0, 0)
            return
        end
        outputChatBox("Vehiculo traido a tu posicion.", player, 0, 255, 0)
        setTimer(function()
            if isElement(player) then
                refreshFactionPanelByID(player, factionID)
            end
        end, 200, 1)
        return
    end

    if isElement(vehicle) then
        if vehicleIsOccupied(vehicle) then
            outputChatBox("El vehiculo esta ocupado, no se puede traer.", player, 255, 0, 0)
            return
        end
        if tonumber(check.garaje) == 1 then
            clearGarageFlag(vehID)
        end

        local x, y, z = getElementPosition(player)
        local _, _, rot = getElementRotation(player)

        x = x + 3 * math.sin(math.rad(-rot))
        y = y + 3 * math.cos(math.rad(-rot))

        setElementPosition(vehicle, x, y, z + 1)
        setVehicleRotation(vehicle, 0, 0, rot)
        setElementDimension(vehicle, getElementDimension(player))
        setElementInterior(vehicle, getElementInterior(player))
        setElementFrozen(vehicle, false)

        outputChatBox("Vehiculo traido a tu posicion.", player, 0, 255, 0)

        setTimer(function()
            if isElement(player) then
                refreshFactionPanelByID(player, factionID)
            end
        end, 200, 1)
    else
        outputChatBox("El vehiculo no esta generado en el mundo.", player, 255, 0, 0)
    end
end)

addEvent("facc:deleteVehicle", true)
addEventHandler("facc:deleteVehicle", root, function(factionID, vehID)
    if client ~= source then return end

    local player = source
    factionID = tonumber(factionID)
    vehID = tonumber(vehID)

    if not factionID or not vehID then return end

    local isStaff = exports.players:getOption(player, "staffduty") or getElementData(player, "account:gmduty")
    if not isStaff then
        outputChatBox("No tienes permisos para eliminar vehiculos de faccion.", player, 255, 0, 0)
        return
    end

    local check = exports.sql:query_assoc_single("SELECT characterID FROM vehicles WHERE vehicleID = " .. vehID)
    if not check then
        outputChatBox("Vehiculo no encontrado.", player, 255, 0, 0)
        return
    end

    if tonumber(check.characterID) ~= -factionID then
        outputChatBox("Ese vehiculo no pertenece a esa faccion.", player, 255, 0, 0)
        return
    end

    local vehElement = exports.vehicles:getVehicle(vehID)
    if isElement(vehElement) then
        for i = 0, getVehicleMaxPassengers(vehElement) or 3 do
            if getVehicleOccupant(vehElement, i) then
                outputChatBox("No puedes eliminar un vehiculo ocupado.", player, 255, 0, 0)
                return
            end
        end

        if not exports.vehicles:deleteVehicle(vehElement) then
            outputChatBox("No se pudo eliminar el vehiculo.", player, 255, 0, 0)
            return
        end
    else
        if not exports.sql:query_free("DELETE FROM vehicles WHERE vehicleID = " .. vehID .. " AND characterID = " .. -factionID .. " LIMIT 1") then
            outputChatBox("No se pudo eliminar el vehiculo en base de datos.", player, 255, 0, 0)
            return
        end
    end

    outputChatBox("Vehiculo de faccion eliminado correctamente (ID " .. vehID .. ").", player, 0, 255, 0)
    refreshFactionPanelByID(player, factionID)
end)

-- ========== EXPORTS DE FACCIONES PARA OTROS RESOURCES ==========
function joinFactionForce(player, factionID)
    local logMsg = "[interfaz-f3] joinFactionForce called for player: " .. tostring(getPlayerName(player)) .. ", factionID: " .. tostring(factionID)
    outputDebugString(logMsg)
    outputChatBox(logMsg, player, 255, 255, 0)
    local characterID = getElementData(player, "characterID")
    if not characterID then
        -- Buscar characterID por nombre
        local name = getPlayerName(player):gsub("_", " ")
        local data = exports.sql:query_assoc_single("SELECT characterID FROM characters WHERE characterName = '%s'", name)
        if data and data.characterID then
            characterID = tonumber(data.characterID)
            setElementData(player, "characterID", characterID)
            outputChatBox("[interfaz-f3] joinFactionForce: characterID encontrado por nombre: " .. tostring(characterID), player, 0, 255, 0)
        else
            outputChatBox("[interfaz-f3] joinFactionForce: characterID no encontrado por nombre", player, 255, 0, 0)
            return false
        end
    end
    local check = exports.sql:query_assoc_single("SELECT * FROM character_to_factions WHERE characterID = " .. characterID .. " AND factionID = " .. factionID)
    if not check then
        if exports.factions:isFactionMemberCapReachedForPlayer(factionID, player) then
            local cap = exports.factions:getFactionMemberSlotCapForFaction(factionID) or 0
            outputChatBox("[Facciones] Esta faccion ya tiene el maximo de " .. cap .. " miembros (sin contar personajes con pstaff=1).", player, 255, 0, 0)
            return false
        end
        -- Insertar en la tabla de facciones
        exports.sql:query_free("INSERT INTO character_to_factions (characterID, factionID, factionLeader, factionRank, factionSueldo) VALUES (" .. characterID .. ", " .. factionID .. ", 0, 1, 0)")
        local insMsg = "[interfaz-f3] joinFactionForce: INSERTED into character_to_factions"
        outputDebugString(insMsg)
        outputChatBox(insMsg, player, 0, 255, 0)
    else
        local alreadyMsg = "[interfaz-f3] joinFactionForce: already in faction"
        outputDebugString(alreadyMsg)
        outputChatBox(alreadyMsg, player, 0, 255, 0)
    end
    setElementData(player, "factionID", factionID)
    outputChatBox("[interfaz-f3] joinFactionForce: setElementData factionID", player, 0, 255, 0)
    -- Recargar datos del jugador antes de calcular el índice
    if loadPlayer then
        loadPlayer(player)
    end
    -- Volver a obtener las facciones después de recargar
    local playerFactions = exports.factions:getPlayerFactions(player)
    local fIndex = 1
    for idx, fid in ipairs(playerFactions) do
        if tonumber(fid) == tonumber(factionID) then
            fIndex = idx
            break
        end
    end
    sendFactionData(player, fIndex)
    triggerClientEvent(player, "facc:activateKey", player, fIndex, playerFactions)
    outputDebugString("[interfaz-f3] joinFactionForce: sendFactionData + facc:activateKey fIndex=" .. tostring(fIndex) .. ", playerFactions=" .. table.concat(playerFactions, ","))
    return true
end

function leaveFactionForce(player, factionID)
    local logMsg = "[interfaz-f3] leaveFactionForce called for player: " .. tostring(getPlayerName(player)) .. ", factionID: " .. tostring(factionID)
    outputDebugString(logMsg)
    outputChatBox(logMsg, player, 255, 255, 0)
    if not isElement(player) then
        local errMsg = "[interfaz-f3] leaveFactionForce: player missing"
        outputDebugString(errMsg)
        outputChatBox(errMsg, player, 255, 0, 0)
        return false
    end
    local characterID = getElementData(player, "characterID")
    local charMsg = "[interfaz-f3] leaveFactionForce: characterID: " .. tostring(characterID)
    outputDebugString(charMsg)
    outputChatBox(charMsg, player, 255, 255, 0)
    if not characterID then
        local errMsg = "[interfaz-f3] leaveFactionForce: characterID missing"
        outputDebugString(errMsg)
        outputChatBox(errMsg, player, 255, 0, 0)
        return false
    end
    -- Eliminar de la tabla de facciones
    exports.sql:query_free("DELETE FROM character_to_factions WHERE characterID = " .. characterID .. " AND factionID = " .. factionID)
    local revokedCount = revokeWeaponLicensesForFactionRemoval(characterID, factionID, "Sistema")
    removeFactionMemberPlate(characterID, factionID)
    local delMsg = "[interfaz-f3] leaveFactionForce: DELETED from character_to_factions"
    outputDebugString(delMsg)
    outputChatBox(delMsg, player, 0, 255, 0)
    if revokedCount > 0 then
        outputChatBox("Tus licencias de armas fueron anuladas automaticamente al salir de la faccion.", player, 255, 0, 0)
    end
    removeElementData(player, "factionID")
    local remMsg = "[interfaz-f3] leaveFactionForce: removeElementData factionID"
    outputDebugString(remMsg)
    outputChatBox(remMsg, player, 0, 255, 0)
    -- Recargar datos del jugador
    if loadPlayer then
        loadPlayer(player)
    end
    -- Ocultar el panel de facción en el cliente
    triggerClientEvent(player, "facc:hide", player)
    return true
end

addEvent("joinFactionForce", true)
addEventHandler("joinFactionForce", root, function(factionID)
    if joinFaction then
        joinFaction(client, factionID)
    else
        joinFactionForce(client, factionID)
    end
end)

addEvent("leaveFactionForce", true)
addEventHandler("leaveFactionForce", root, function(factionID)
    leaveFactionForce(client, factionID)
end)

addEvent("facc:leaveFaction", true)
addEventHandler("facc:leaveFaction", root, function(factionID)
    if client ~= source then return end
    local fid = tonumber(factionID)
    if not fid then return end
    local isStaff = getElementData(source, "account:gmduty") or getElementData(source, "staffduty") or exports.players:getOption(source, "staffduty")
    if not isStaff then
        outputChatBox("Solo el personal administrativo con duty puede utilizar esta funcion.", source, 255, 0, 0)
        return
    end
    local removed = exports.factions:leaveFactionForcex(source, fid)
    if not removed then
        leaveFactionForce(source, fid)
    end
    -- Siempre cerrar el panel al salir (antes solo se cerraba si leaveFactionForcex devolvia true)
    triggerClientEvent(source, "facc:hide", source)
    outputChatBox("Has salido de la faccion correctamente.", source, 0, 255, 0)
end)

-- Función loadPlayer para recargar datos de facciones
function loadPlayer(player)
    local characterID = exports.players:getCharacterID(player)
    if characterID then
        p[player] = { factions = {}, rfactions = {}, types = {} }
        local result = exports.sql:query_assoc("SELECT factionID, factionLeader, factionSueldo FROM character_to_factions WHERE characterID = " .. characterID)
        for key, value in ipairs(result) do
            local factionID = value.factionID
            local facName = exports.factions:getFactionName(factionID)
            if facName and facName ~= "" then
                table.insert(p[player].factions, factionID)
                p[player].rfactions[factionID] = { leader = value.factionLeader, id = factionID, sueldo = value.factionSueldo }
                -- Si tienes tipos definidos en la base de datos, puedes agregarlos aquí
            else
                outputDebugString("Faction " .. factionID .. " does not exist in DB, removing players from it.")
            end
        end
    end
end