-- Persistent mapping of userID -> tjailCharID (declared early to avoid nil lookups)
local tjail_map = {}
local tjail_map_file = "tjail_map.txt"
local pendingScanTimer = nil

local function load_tjail_map()
	if not fileExists(tjail_map_file) then
		return
	end
	local f = fileOpen(tjail_map_file)
	if not f then
		return
	end
	local content = fileRead(f, fileGetSize(f))
	fileClose(f)
	for line in string.gmatch(content, "[^\n]+") do
		local user, char = line:match("^(%d+):(%d+)$")
		if user and char then
			tjail_map[tonumber(user)] = tonumber(char)
		end
	end
end

local function save_tjail_map()
	if fileExists(tjail_map_file) then
		fileDelete(tjail_map_file)
	end
	local f = fileCreate(tjail_map_file)
	if not f then
		return
	end
	for user, char in pairs(tjail_map) do
		fileWrite(f, tostring(user) .. ":" .. tostring(char) .. "\n")
	end
	fileClose(f)
end

local AJAIL_FALLBACK = { 2435.05078125, 4195.375, 6.206250190734, 21, 12 }
local TJAIL_FALLBACK = { 322.18, 302.35, 999.14, 5 }
local AJAIL_RELEASE_POS = { 2846.5625, -1892.2548828125, 10.9296875, 0, 0 }
local TJAIL_RELEASE_POS = { 635.6103515625, -570.626953125, 16.3359375, 0, 0 }

local function laModeloReady()
    local res = getResourceFromName("carcel-celdas-la-modelo")
    return res and getResourceState(res) == "running"
end

local function getStaffCharacterName(player)
    if not isElement(player) then
        return "Desconocido"
    end
    if getElementType(player) == "console" then
        return "Panel Web"
    end
    if getElementType(player) ~= "player" then
        return "Desconocido"
    end
    return getPlayerName(player):gsub("_", " ")
end

-- Schema + create viven en api.lua (ensureSancionesSchema / createSancion*)

local function registrarSancionJail(userID, staffPlayer, staffName, motivo, tiempoSancion)
	userID = tonumber(userID)
	tiempoSancion = math.floor(tonumber(tiempoSancion) or 0)
	motivo = tostring(motivo or "")
	staffName = tostring(staffName or "Desconocido")

	if not userID or userID <= 0 or tiempoSancion <= 0 or motivo == "" then
		return false, "Datos invalidos para registrar sancion"
	end

	local staffID = -1
	if isElement(staffPlayer) and getElementType(staffPlayer) == "player" then
		staffID = tonumber(exports.players:getUserID(staffPlayer)) or -1
	end

	-- /jail aplica de inmediato -> queda pendiente de evidencias
	return createSancion({
		userID = userID,
		staffID = staffID,
		staffResponsable = staffName,
		regla = motivo,
		tiempo = tiempoSancion,
		estado = "evidencias_pendientes",
		origen = "juego",
	})
end

local function stripIllegalWeapons(player)
	local tieneArmas, slot = exports.items:has(player, 29)
	if not tieneArmas then
		return
	end
	local sigueTeniendo = true
	exports.items:take(player, slot)
	while sigueTeniendo do
		local tiene2, slot2 = exports.items:has(player, 29)
		if tiene2 then
			exports.items:take(player, slot2)
		else
			sigueTeniendo = false
		end
	end
end

-- forward decl (usado por tryApplyPendingForUserID)
local placePlayerInLaModeloCell
local releaseLaModeloCell
local sendToCommunityTrash

function findPlayerByUserID(userID)
	userID = tonumber(userID)
	if not userID then
		return nil
	end
	for _, p in ipairs(getElementsByType("player")) do
		local uid = tonumber(exports.players:getUserID(p))
		if uid and uid == userID and exports.players:getCharacterID(p) then
			return p
		end
	end
	return nil
end

-- Aplica sanciones estado=pendiente de un userID si el jugador está con personaje cargado.
-- origen=web  -> en_proceso (al terminar el jail pasa a realizada)
-- origen=juego -> evidencias_pendientes
function tryApplyPendingForUserID(userID)
	userID = tonumber(userID)
	if not userID then
		return false, "userID invalido"
	end

	local player = findPlayerByUserID(userID)
	if not player then
		return false, "jugador offline o sin personaje"
	end

	local rows = exports.sql:query_assoc(
		"SELECT * FROM sanciones WHERE userID = "
			.. userID
			.. " AND validez = 1 AND estado = 'pendiente' ORDER BY sancionID ASC"
	)
	if not rows or #rows == 0 then
		return false, "sin pendientes"
	end

	-- Si ya está en jail, no apilar otra tanda ahora (se aplicará al salir / próximo scan tras liberar)
	local currentTjail = tonumber(getElementData(player, "tjail")) or 0
	if currentTjail > 0 then
		return false, "ya en jail"
	end

	local totalMin = 0
	local motivos = {}
	local staffName = "Sistema"
	local lastID = nil
	local fromWeb = false

	for _, row in ipairs(rows) do
		local mins = math.floor(tonumber(row.tiempo) or 0)
		if mins > 0 then
			totalMin = totalMin + mins
			motivos[#motivos + 1] = tostring(row.regla or "Sanción")
			staffName = tostring(row.staffResponsable or staffName)
			lastID = tonumber(row.sancionID)
			local origen = tostring(row.origen or "juego"):lower()
			local nuevoEstado = (origen == "web") and "en_proceso" or "evidencias_pendientes"
			if origen == "web" then
				fromWeb = true
			end
			exports.sql:query_free(
				"UPDATE sanciones SET estado = '%s' WHERE sancionID = " .. tonumber(row.sancionID),
				nuevoEstado
			)
		end
	end

	if totalMin <= 0 then
		return false, "tiempo total invalido"
	end

	local motivoTxt = table.concat(motivos, " + ")
	if #motivoTxt > 180 then
		motivoTxt = motivoTxt:sub(1, 177) .. "..."
	end

	if getPedOccupiedVehicle(player) then
		removePedFromVehicle(player)
	end
	setElementHealth(player, 100)
	stripIllegalWeapons(player)

	setElementData(player, "sancionIDJugador", lastID)
	setElementData(player, "tjail", totalMin)
	setElementData(player, "tjailRazon", motivoTxt)
	setElementData(player, "tjailAdminRes", staffName)
	setElementData(player, "tjailOrigenWeb", fromWeb and 1 or 0)
	setElementData(player, "cansancio", 100)
	setElementData(player, "hambre", 100)
	setElementData(player, "sed", 100)

	local charID = tonumber(exports.players:getCharacterID(player))
	if charID then
		setElementData(player, "tjailCharID", charID)
		tjail_map[userID] = charID
		save_tjail_map()
	end

	exports.sql:query_free("UPDATE wcf1_user SET tjail = " .. totalMin .. " WHERE userID = " .. userID)
	if not sendToCommunityTrash(player, totalMin) then
		placePlayerInLaModeloCell(player, true)
	end

	DiscordLogs(
		"**JAIL (PENDIENTE)**\nSe aplicaron **"
			.. tostring(#rows)
			.. "** sanción(es) pendiente(s) a **"
			.. getPlayerName(player):gsub("_", " ")
			.. "** por **"
			.. tostring(totalMin)
			.. "** minutos.\nRazón: **"
			.. motivoTxt
			.. "**.\nStaff: **"
			.. staffName
			.. "**."
	)

	outputChatBox(
		"#FFFFFFSe aplicó sanción pendiente OOC a #FFFF52"
			.. getPlayerName(player):gsub("_", " ")
			.. " #FFFFFFpor "
			.. tostring(totalMin)
			.. " minutos.\n#FC4738Razón: #FFFFFF"
			.. motivoTxt
			.. ".",
		root,
		255,
		0,
		0,
		true
	)
	local estadoMsg = fromWeb and "en_proceso" or "evidencias pendientes"
	outputChatBox(
		"#FCB838[SANCIONES] #FFFFFFTienes una sanción pendiente aplicada: #FFFF52"
			.. tostring(totalMin)
			.. " min#FFFFFF. Estado: "
			.. estadoMsg
			.. ".",
		player,
		255,
		255,
		255,
		true
	)

	return true, totalMin, #rows
end

function scanPendingSanctionsOnline()
	local rows = exports.sql:query_assoc(
		"SELECT DISTINCT userID FROM sanciones WHERE validez = 1 AND estado = 'pendiente' LIMIT 100"
	)
	if not rows then
		return 0
	end
	local applied = 0
	for _, row in ipairs(rows) do
		local ok = tryApplyPendingForUserID(row.userID)
		if ok then
			applied = applied + 1
		end
	end
	return applied
end

releaseLaModeloCell = function(player)
    if laModeloReady() then
        exports["carcel-celdas-la-modelo"]:releasePlayerCell(player)
    end
    setPedAnimation(player, false)
end

placePlayerInLaModeloCell = function(player, isTjail)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end

    setElementData(player, "cansancio", 100)
    setElementData(player, "hambre", 100)
    setElementData(player, "sed", 100)

    if laModeloReady() then
        local ok, _, cellLabel = exports["carcel-celdas-la-modelo"]:assignPlayerToCell(player, 0)
        if ok then
            local msg = isTjail and "Jail OOC" or "arresto"
            outputChatBox(
                "#FCB838[SANCIONES] #FFFFFFHas sido enviado a #FFFF52"
                    .. tostring(cellLabel or "La Modelo")
                    .. "#FFFFFF (" .. msg .. "). Solo puedes usar la puerta de tu celda.",
                player, 255, 0, 0, true
            )
            return true
        end
    end

    if isTjail then
        local charID = exports.players:getCharacterID(player)
        setElementPosition(player, TJAIL_FALLBACK[1], TJAIL_FALLBACK[2], TJAIL_FALLBACK[3])
        setElementInterior(player, TJAIL_FALLBACK[4])
        if charID then
            setElementDimension(player, charID)
        end
        outputDebugString("[sanciones_GTARG] La Modelo sin celda; respaldo jail OOC interior 5.", 2)
    else
        setElementPosition(player, AJAIL_FALLBACK[1], AJAIL_FALLBACK[2], AJAIL_FALLBACK[3])
        setElementInterior(player, AJAIL_FALLBACK[4])
        setElementDimension(player, AJAIL_FALLBACK[5])
        outputDebugString("[sanciones_GTARG] La Modelo sin celda; respaldo ajail.", 2)
    end
    return false
end

local function sendToLaModeloAjail(player, tiempo)
    setElementData(player, "ajail", tonumber(tiempo) or 0)
    return placePlayerInLaModeloCell(player, false)
end

local function sendToLaModeloTjail(player, tiempo)
    setElementData(player, "tjail", tonumber(tiempo) or 0)
    return placePlayerInLaModeloCell(player, true)
end

sendToCommunityTrash = function(player, minutes)
    if not isElement(player) then
        return false
    end
    if (tonumber(getElementData(player, "ajail")) or 0) > 0 then
        return false
    end
    local res = getResourceFromName("crp_comunitarias")
    if not res or getResourceState(res) ~= "running" or not exports.crp_comunitarias or not exports.crp_comunitarias.startFromJail then
        return false
    end
    releaseLaModeloCell(player)
    local ok = exports.crp_comunitarias:startFromJail(player, minutes)
    return ok == true
end

local function enforce_jail_for_player(player, punish)
    if not isElement(player) then
        return
    end
    if getElementData(player, "comunitaria") == 1 then
        return
    end
    if laModeloReady() then
        if not exports["carcel-celdas-la-modelo"]:isServingPrisonSentence(player) then
            return
        end
        exports["carcel-celdas-la-modelo"]:enforcePlayerPrisonBounds(player, punish == true)
        return
    end

    -- Respaldo antiguo solo si La Modelo no está disponible (tjail → interior 5)
    local tjail = tonumber(getElementData(player, "tjail")) or 0
    if tjail <= 0 then
        return
    end

    if isPedInVehicle(player) then
        removePedFromVehicle(player)
        setElementVelocity(player, 0, 0, 0)
    end

    local userID = exports.players:getUserID(player)
    local forced = getElementData(player, "tjailCharID") or 0
    if (not forced or tonumber(forced) <= 0) and userID and tjail_map[tonumber(userID)] then
        forced = tonumber(tjail_map[tonumber(userID)])
    end
    local targetDim = tonumber(forced) or tonumber(exports.players:getCharacterID(player))
    local curDim = tonumber(getElementDimension(player)) or 0
    local curInt = tonumber(getElementInterior(player)) or 0

    if (targetDim and curDim ~= targetDim) or curInt ~= 5 then
        setElementPosition(player, TJAIL_FALLBACK[1], TJAIL_FALLBACK[2], TJAIL_FALLBACK[3])
        setElementInterior(player, TJAIL_FALLBACK[4])
        if targetDim then
            setElementDimension(player, targetDim)
        end
        outputChatBox("#FCB838[SANCIONES] #FFFFFFEstás en jail: regresado al área de jail.", player, 255, 0, 0, true)
        if punish and userID then
            local newT = tjail + 20
            setElementData(player, "tjail", newT)
            exports.sql:query_free("UPDATE wcf1_user SET tjail = " .. tonumber(newT) .. " WHERE userID = " .. tonumber(userID))
            outputChatBox("#FCB838[SANCIONES] #FFFFFFHas evadido el jail: +20 minutos de sanción.", player, 255, 0, 0, true)
        end
    end
end

local function enforce_ajail_la_modelo(player, punish)
    enforce_jail_for_player(player, punish)
end

timerjail = setTimer ( 	
function ()	  
	for k, player in ipairs(getElementsByType("player")) do
		local tjail = tonumber(getElementData(player, "tjail"))
		local ajail = tonumber(getElementData(player, "ajail"))
		local tpd = tonumber(getElementData(player, "tpd"))
		if tjail and tjail >= 1 then
			setElementHealth(player, 100)
			if getElementData(player, "comunitaria") == 1 then
				-- El jail OOC se cumple recogiendo bolsas. El minuto no corre solo.
			else
			setElementData(player, "tjail", tjail-1)
			-- Read back the current element data to avoid race with enforcement penalties
			local updated_tjail = tonumber(getElementData(player, "tjail")) or 0
			local userID = exports.players:getUserID(player)
			if userID then
				exports.sql:query_free( "UPDATE wcf1_user SET tjail = "..tonumber(updated_tjail).." WHERE userID = " .. userID )
			end

			-- Enforce jail check (no punishment here)
			enforce_jail_for_player(player, false)
			end
		elseif ajail and ajail >= 1 and (not tjail or tjail == 0) then
			enforce_ajail_la_modelo(player, false)
		end
		if tjail and tjail >= 1 and getElementData(player, "comunitaria") ~= 1 then
			if tjail == 1 then
				setElementHealth(player, 100)
				triggerEvent("onJailFinalizar", player, player)
			end
		end
		if ajail and (not tjail or tjail == 0) then
			setElementHealth(player, 100)
			if ajail >= 2 then
				setElementData(player, "ajail", getElementData(player, "ajail")-1)
				exports.sql:query_free( "UPDATE characters SET ajail = "..tonumber(ajail-1).." WHERE characterID = " .. exports.players:getCharacterID(player) )
			elseif ajail == 1 then
				exports.sql:query_free( "UPDATE characters SET ajail = 0 WHERE characterID = " .. exports.players:getCharacterID(player) )
				local jobsRes = getResourceFromName("sistema-jobs")
				if jobsRes and getResourceState(jobsRes) == "running"
					and exports["sistema-jobs"] and exports["sistema-jobs"].releaseIcPrisoner then
					exports["sistema-jobs"]:releaseIcPrisoner(player)
				else
					removeElementData(player, "ajail")
					releaseLaModeloCell(player)
					setElementPosition(player, AJAIL_RELEASE_POS[1], AJAIL_RELEASE_POS[2], AJAIL_RELEASE_POS[3])
					setElementRotation(player, 0, 0, 0)
					setElementInterior(player, AJAIL_RELEASE_POS[4])
					setElementDimension(player, AJAIL_RELEASE_POS[5])
					if type(executeCommandHandler) == "function" then
						executeCommandHandler("qrt", player)
					end
				end
				outputChatBox("#59A7FF[PFA] #FFFFFFTu tiempo de #FFFF52prisión #FFFFFFha finalizado, has sido liberado.", player, 0, 255, 0, true)
			end
		end
		if tpd then				
			if tpd == 59 then -- Pasó un minuto y ya hay que dar el PayDay ;D
				exports.GMCore:darPayday(player)
				setElementData(player, "tpd", 0)
			else
				setElementData(player, "tpd", tonumber(tpd+1))
			end
		end
	end			
end 
, 60000, 0 )

local enforce_jail_timer = setTimer(function()
	for k, player in ipairs(getElementsByType("player")) do
		if isElement(player) then
			local tjail = tonumber(getElementData(player, "tjail")) or 0
			local ajail = tonumber(getElementData(player, "ajail")) or 0
			-- If player still jailed, enforce (with punishment)
			if tjail and tjail > 0 then
				local pname = getPlayerName(player) or "unknown"
				local userID = exports.players:getUserID(player)
				local forced = getElementData(player, "tjailCharID") or 0
				if (not forced or tonumber(forced) <= 0) and userID and tjail_map[tonumber(userID)] then
					forced = tonumber(tjail_map[tonumber(userID)])
				end
				outputDebugString(string.format("[jail] checking %s (userID=%s) tjail=%s forced=%s", tostring(pname), tostring(userID), tostring(tjail), tostring(forced)))
				enforce_jail_for_player(player, true)
			elseif ajail > 0 then
				enforce_ajail_la_modelo(player, true)
			end
		end
	end
end, 60000, 0)
  
function tiempoJail ( player )
	local bolsas = tonumber(getElementData(player, "comunitariaBolsas"))
	if getElementData(player, "comunitaria") == 1 and bolsas and bolsas > 0 then
		outputChatBox("#8DFF6A[COMUNITARIAS] #FFFFFFTe quedan #FFFF52" .. bolsas .. " bolsas #FFFFFFpor recoger. El tiempo no corre si no recoges.", player, 255, 255, 255, true)
		return
	end
	local tiempo = getElementData( player, "tjail" )
	if tiempo and tiempo >= 2 then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFTodavía te quedan #FFFF52" ..tiempo.. " minutos #FFFFFFde Jail OOC.", player, 255, 0, 0, true)
	elseif tiempo and tiempo == 1 then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFTodavía te queda #FFFF52" ..tiempo.. " minuto #FFFFFFde Jail OOC.", player, 255, 0, 0, true)
	end
	local tiempo2 = getElementData( player, "ajail" )
	if tiempo2 and tiempo2 >= 2 then
		outputChatBox("#59A7FF[PFA] #FFFFFFTodavía te quedan #FFFF52"..tiempo2.." minutos#FFFFFF de arresto.", player, 255, 255, 255, true)
	elseif tiempo2 and tiempo2 == 1 then
		outputChatBox("#59A7FF[PFA] #FFFFFFTodavía te queda #FFFF52"..tiempo2.." minuto#FFFFFF de arresto.", player, 255, 255, 255, true)
	end
end
addCommandHandler("tiempo", tiempoJail)

function verJailUsuario ( player, cmd, otherPlayer )
	local other, name = exports.players:getFromName( player, otherPlayer )
	if not other then outputChatBox("Sintaxis: /"..cmd.." [jugador]", player, 255, 255, 255) return end
	local tiempover1 = getElementData( other, "tjail" )
	local tiempover2 = getElementData( other, "ajail" )
	if hasObjectPermissionTo(player, 'command.modchat', false) then
		if tiempover1 or tiempover2 then
			if tiempover1 then
				if tiempover1 and tiempover1 >= 2 then
					outputChatBox("#FCB838[SANCIONES] #FFFFFFA el jugador #FFFF52"..tostring(name).." #FFFFFFle quedan #FFFF52"..tiempover1.." minutos #FFFFFFde Jail OOC.", player, 255, 0, 0, true)
				elseif tiempover1 and tiempover1 == 1 then
					outputChatBox("#FCB838[SANCIONES] #FFFFFFA el jugador #FFFF52"..tostring(name).." #FFFFFFle queda #FFFF52"..tiempover1.." minuto #FFFFFFde Jail OOC.", player, 255, 0, 0, true)
				end
			end
			if tiempover2 then
				if tiempover2 and tiempover2 >= 2 then
					outputChatBox("#FCB838[SANCIONES] #FFFFFFA el jugador #FFFF52"..tostring(name).." #FFFFFFle quedan #FFFF52"..tiempover2.." minutos #FFFFFFde arresto.", player, 255, 0, 0, true)
				elseif tiempover2 and tiempover2 == 1 then
					outputChatBox("#FCB838[SANCIONES] #FFFFFFA el jugador #FFFF52"..tostring(name).." #FFFFFFle queda #FFFF52"..tiempover2.." minuto #FFFFFFde arresto.", player, 255, 0, 0, true)
				end
			end
		else
			outputChatBox("#FCB838[SANCIONES] #FFFFFFEste jugador no está en #FFFF52jail IC/OOC#FFFFFF.", player, 255, 0, 0, true)
		end
	end
end
addCommandHandler("verjail", verJailUsuario)

function verSancionesUsuario(player, cmd, otherPlayer)
	if not isElement(player) then
		return
	end

	local target = player
	local nombre = getPlayerName(player):gsub("_", " ")

	if otherPlayer and otherPlayer ~= "" then
		local other, name = exports.players:getFromName(player, otherPlayer)
		if not other then
			outputChatBox("#FCB838[SANCIONES] #FFFFFFNo se encontró al jugador. Sintaxis: /" .. cmd .. " [jugador]", player, 255, 255, 255, true)
			return
		end
		if other ~= player and not hasObjectPermissionTo(player, "command.modchat", false) then
			outputChatBox("#FCB838[SANCIONES] #FFFFFFSolo el staff puede ver sanciones de otros jugadores.", player, 255, 0, 0, true)
			return
		end
		target = other
		nombre = name or getPlayerName(other):gsub("_", " ")
	end

	local userID = tonumber(exports.players:getUserID(target))
	if not userID then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFNo se pudo obtener el userID del jugador.", player, 255, 0, 0, true)
		return
	end

	local sql = exports.sql:query_assoc(
		"SELECT * FROM sanciones WHERE userID = " .. userID .. " ORDER BY sancionID DESC"
	)

	if not sql or type(sql) ~= "table" then
		sql = {}
	end

	if #sql == 0 then
		outputChatBox(
			"#FCB838[SANCIONES] #FFFFFF"
				.. tostring(nombre)
				.. " no tiene sanciones registradas.",
			player,
			255,
			255,
			255,
			true
		)
	end

	triggerClientEvent(player, "sanciones:VerSancionesJugador", player, sql, nombre)
end
addCommandHandler("sanciones", verSancionesUsuario)

-- Crea sanción pendiente (NO aplica jail). Útil para dejarla lista desde el juego.
function crearSancionPendienteCmd(player, cmd, targetArg, tiempo, ...)
	if not hasObjectPermissionTo(player, "command.modchat", false) then
		return
	end
	local motivo = table.concat({ ... }, " ")
	if not targetArg or not tiempo or motivo == "" then
		outputChatBox("Sintaxis: /" .. cmd .. " [jugador|userID] [minutos] [razon]", player, 255, 255, 255)
		return
	end

	local userID = tonumber(targetArg)
	local nombre = "userID " .. tostring(targetArg)
	if not userID then
		local other, name = exports.players:getFromName(player, targetArg)
		if not other then
			outputChatBox("#FCB838[SANCIONES] #FFFFFFJugador no encontrado.", player, 255, 0, 0, true)
			return
		end
		userID = tonumber(exports.players:getUserID(other))
		nombre = name or getPlayerName(other):gsub("_", " ")
	end

	local tiempoSancion = math.floor(tonumber(tiempo) or 0)
	if not userID or tiempoSancion <= 0 then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFuserID/tiempo invalidos.", player, 255, 0, 0, true)
		return
	end

	local staffID = tonumber(exports.players:getUserID(player)) or -1
	local staffName = getStaffCharacterName(player)
	local sancionID, err = createSancion({
		userID = userID,
		staffID = staffID,
		staffResponsable = staffName,
		regla = motivo,
		tiempo = tiempoSancion,
		estado = "pendiente",
		origen = "juego",
	})
	if not sancionID then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFNo se pudo crear pendiente: " .. tostring(err), player, 255, 0, 0, true)
		return
	end

	outputChatBox(
		"#FCB838[SANCIONES] #FFFFFFPendiente #"
			.. tostring(sancionID)
			.. " creada para #FFFF52"
			.. tostring(nombre)
			.. " #FFFFFF("
			.. tiempoSancion
			.. " min).",
		player,
		255,
		255,
		255,
		true
	)

	local applied = tryApplyPendingForUserID(userID)
	if applied then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFEl jugador estaba conectado: #FFFF52jail aplicado#FFFFFF.", player, 255, 255, 255, true)
	else
		outputChatBox("#FCB838[SANCIONES] #FFFFFFQuedó pendiente; se aplicará al conectar / en el próximo chequeo.", player, 255, 255, 255, true)
	end
end
addCommandHandler("sancionpendiente", crearSancionPendienteCmd)
addCommandHandler("pendientesancion", crearSancionPendienteCmd)


function alEntrarConPersonaje()
	local userID = exports.players:getUserID(source)
	local v = exports.sql:query_assoc_single("SELECT tjail FROM wcf1_user WHERE userID = "..tonumber(userID))
	if v and v.tjail and tonumber(v.tjail) > 1 then
		triggerEvent("onJail", source, source, tonumber(v.tjail), 1)
		return
	end
	-- Sanciones pendientes creadas desde web/juego
	tryApplyPendingForUserID(userID)

	local characterID = exports.players:getCharacterID(source)
	local v2 = exports.sql:query_assoc_single("SELECT ajail FROM characters WHERE characterID = "..tonumber(characterID))
	if v2 and v2.ajail and tonumber(v2.ajail) > 1 then
		triggerEvent("onJail", source, source, tonumber(v2.ajail), 2)
	end
end
addEventHandler("onCharacterLogin", root, alEntrarConPersonaje)

function sacarDatosAlDesconect()
	if (getElementData(source, "tjail")) then
		removeElementData(source, "tjail")
	elseif (getElementData(source, "ajail")) then
		removeElementData(source, "ajail")
	end
	if (getElementData(source, "tjailRazon")) then
		removeElementData(source, "tjailRazon")
	elseif (getElementData(source, "tjailAdminRes")) then
		removeElementData(source, "tjailAdminRes")
	elseif (getElementData(source, "sancionIDJugador")) then
		removeElementData(source, "sancionIDJugador")
	end
end
addEventHandler("onCharacterLogout", root, sacarDatosAlDesconect)

function continuarjail(otro, tiempo, tipo)

    -- Anti Cheat
    if client then
        if client ~= otro or source ~= client then
            outputDebugString(
                "[ANTI-CHEAT] "..getPlayerName(client).." intentó ejecutar onJail ilegalmente.",
                2
            )
            return
        end
    end

    if not isElement(otro) or getElementType(otro) ~= "player" then
        return
    end

    tiempo = tonumber(tiempo)
    tipo = tonumber(tipo)

    if not tiempo or tiempo < 0 then
        return
    end

    if tipo ~= 1 and tipo ~= 2 then
        return
    end

    if tipo == 1 then

        local userID = exports.players:getUserID(otro)
        local characterID = exports.players:getCharacterID(otro)

        local sql = exports.sql:query_assoc(
            "SELECT sancionID, staffResponsable, regla FROM sanciones WHERE userID = "..tonumber(userID)
        )

        setElementData(otro, "tjail", tiempo)

        local uid = exports.players:getUserID(otro)
        local persistentChar = nil

        if uid and tjail_map[tonumber(uid)] then
            persistentChar = tjail_map[tonumber(uid)]
        end

        if persistentChar and persistentChar > 0 then

            setElementData(otro, "tjailCharID", persistentChar)

        else

            setElementData(otro, "tjailCharID", characterID)

            if uid then
                tjail_map[tonumber(uid)] = tonumber(characterID)
                save_tjail_map()
            end
        end

        if sql and type(sql) == "table" then
            for _, v in ipairs(sql) do
                setElementData(otro, "tjailRazon", v.regla)
                setElementData(otro, "tjailAdminRes", v.staffResponsable)
                setElementData(otro, "sancionIDJugador", tonumber(v.sancionID))
            end
        end

        if not sendToCommunityTrash(otro, tiempo) then
            placePlayerInLaModeloCell(otro, true)
            outputChatBox(
                "#FCB838[SANCIONES] #FFFFFFTodavía estás #FFFF52jaileado #FFFFFFy debes complir el tiempo.",
                otro,
                255,
                0,
                0,
                true
            )
        end

    elseif tipo == 2 then

        sendToLaModeloAjail(otro, tiempo)

        outputChatBox(
            "#FCB838[SANCIONES] #FFFFFFTodavía estás #FFFF52arrestado #FFFFFFy debes complir el tiempo.",
            otro,
            255,
            0,
            0,
            true
        )
    end
end

addEvent("onJail", false)
addEventHandler("onJail", root, continuarjail)



function tiempofinal(otro)

    -- Anti Cheat
    if client then
        if client ~= otro or source ~= client then
            outputDebugString(
                "[ANTI-CHEAT] "..getPlayerName(client).." intentó ejecutar onJailFinalizar ilegalmente.",
                2
            )
            return
        end
    end

    if not isElement(otro) or getElementType(otro) ~= "player" then
        return
    end

    local userID = exports.players:getUserID(otro)

    removeElementData(otro, "tjail")
    removeElementData(otro, "tjailRazon")
    removeElementData(otro, "tjailAdminRes")
    removeElementData(otro, "sancionIDJugador")
    removeElementData(otro, "tjailCharID")
    removeElementData(otro, "tjailOrigenWeb")

    local uid = exports.players:getUserID(otro)

    if uid and tjail_map[tonumber(uid)] then
        tjail_map[tonumber(uid)] = nil
        save_tjail_map()
    end

    if userID then
        exports.sql:query_free(
            "UPDATE wcf1_user SET tjail = 0 WHERE userID = " .. userID
        )
        -- Sanciones web en_proceso: al cumplir el tiempo pasan a realizada
        exports.sql:query_free(
            "UPDATE sanciones SET estado = 'realizada' WHERE userID = "
                .. tonumber(userID)
                .. " AND validez = 1 AND estado = 'en_proceso'"
        )
    end

    releaseLaModeloCell(otro)

    outputChatBox(
        "#FCB838[SANCIONES] #FFFFFFTu tiempo en #FFFF52Jail OOC #FFFFFFha finalizado, has sido liberado.",
        otro,
        255,
        0,
        0,
        true
    )

    setElementPosition(
        otro,
        TJAIL_RELEASE_POS[1],
        TJAIL_RELEASE_POS[2],
        TJAIL_RELEASE_POS[3]
    )

    setElementInterior(otro, TJAIL_RELEASE_POS[4])
    setElementDimension(otro, TJAIL_RELEASE_POS[5])

	-- Si quedaron pendientes (p.ej. web mientras cumplía otra), aplicarlas
	if userID then
		setTimer(function()
			if isElement(otro) then
				tryApplyPendingForUserID(userID)
			end
		end, 1500, 1)
	end
end

addEvent("onJailFinalizar", false)
addEventHandler("onJailFinalizar", root, tiempofinal)

-- Helper usado por events.lua (registro tempr del requestForcedChar)
function getForcedTjailCharID(player)
	if not isElement(player) then
		return 0
	end
	local forced = tonumber(getElementData(player, "tjailCharID")) or 0
	if forced > 0 then
		return forced
	end
	local uid = exports.players:getUserID(player)
	if uid and tjail_map[tonumber(uid)] then
		return tonumber(tjail_map[tonumber(uid)]) or 0
	end
	return 0
end

addEventHandler("onResourceStart", resourceRoot, function()
	ensureSancionesSchema()
	load_tjail_map()
	-- La web puede insertar por SQL: revisar jugadores online cada 20s
	if isTimer(pendingScanTimer) then
		killTimer(pendingScanTimer)
	end
	pendingScanTimer = setTimer(function()
		scanPendingSanctionsOnline()
	end, 20000, 0)
end)

-- Enforce jail on player spawn to catch immediate evasion attempts
addEventHandler("onPlayerSpawn", root, function()
    enforce_jail_for_player(source, false)
    enforce_ajail_la_modelo(source, false)
end)
function jailPlayer(player, otherPlayer, tiempo, motivo)
	local isConsole = player and getElementType(player) == "console"
	local notifyPlayer = isConsole and nil or player

	if not isConsole and not hasObjectPermissionTo(player, "command.modchat", false) then
		return false, "Sin permiso"
	end

	motivo = tostring(motivo or "")
	if not otherPlayer or not tiempo or motivo == "" then
		if isConsole then
			return false, "Sintaxis: jail [jugador] [tiempo] [razon]"
		end
		outputChatBox("Sintaxis: /jail [jugador] [tiempo] [razón]", player, 255, 255, 255)
		return false, "Sintaxis incorrecta"
	end

	local otro, name = exports.players:getFromName(notifyPlayer, otherPlayer)
	local staffRes = getStaffCharacterName(player)

	if otro and otro ~= nil then
		if getElementData(otro, "tjail") and getElementData(otro, "tjail") > 0 then
			if isConsole then
				return false, "El jugador ya esta en Jail OOC"
			end
			outputChatBox("#FCB838[SANCIONES] #FFFFFFEl jugador #FFFF52"..getPlayerName(otro):gsub("_", " ").."#FFFFFF ya está en Jail OOC.", player, 255, 0, 0, true)
			return false, "El jugador ya esta en Jail OOC"
		end
        if getPedOccupiedVehicle(otro) then
			removePedFromVehicle(otro)
        end
		local userID = exports.players:getUserID(otro)
		local tiempoSancion = math.floor(tonumber(tiempo) or 0)
		if tiempoSancion <= 0 then
			return false, "Tiempo invalido"
		end
        setElementHealth(otro, 100)
		DiscordLogs("**JAIL**\nEl staff **"..staffRes.."** ha sancionado a **"..getPlayerName(otro):gsub("_", " ").."** con **JAIL OOC** por "..tostring(tiempoSancion).." minutos.\nRazón: **"..tostring(motivo).."**.")
		local tieneArmas, slot, value = exports.items:has(otro, 29)
		local tieneArmas2, slot2, value2
		local sigueTeniendo = false
		if tieneArmas then
			sigueTeniendo = true
			exports.items:take(otro, slot)
			while sigueTeniendo do
				tieneArmas2, slot2, value2 = exports.items:has(otro, 29)
				if tieneArmas2 then
					exports.items:take(otro, slot2)
					sigueTeniendo = true
				else
					sigueTeniendo = false
				end
			end
		end

		local sancionID, insertErr = registrarSancionJail(userID, player, staffRes, motivo, tiempoSancion)
		if not sancionID then
			if not isConsole then
				outputChatBox("#FCB838[SANCIONES] #FFFFFFEl jail se aplicó, pero #FFFF52NO se registró #FFFFFFen el historial: " .. tostring(insertErr), player, 255, 0, 0, true)
			end
		else
			setElementData(otro, "sancionIDJugador", sancionID)
		end
		setElementData(otro, "tjail", tonumber(tiempoSancion))
		local uid_for_persist = exports.players:getUserID(otro)
		local char_for_persist = exports.players:getCharacterID(otro)
		if char_for_persist and tonumber(char_for_persist) then
			setElementData(otro, "tjailCharID", tonumber(char_for_persist))
			if uid_for_persist then
				tjail_map[tonumber(uid_for_persist)] = tonumber(char_for_persist)
				save_tjail_map()
			end
		end
		setElementData(otro, "tjailRazon", tostring(motivo))
		setElementData(otro, "tjailAdminRes", staffRes)
		setElementData(otro, "cansancio", 100)
		setElementData(otro, "hambre", 100)
		setElementData(otro, "sed", 100)
        exports.sql:query_free("UPDATE wcf1_user SET tjail = "..tiempoSancion.." WHERE userID = "..exports.players:getUserID(otro))
		if not sendToCommunityTrash(otro, tiempoSancion) then
			placePlayerInLaModeloCell(otro, true)
		end
		outputChatBox("#FFFFFFEl staff #FCA338"..staffRes.." #FFFFFFmetió en Jail OOC a #FFFF52"..getPlayerName(otro):gsub("_", " ").." #FFFFFFpor "..tostring(tiempoSancion).." minutos.\n#FC4738Razón: #FFFFFF"..tostring(motivo)..".", root, 255, 0, 0, true)
		if sancionID then
			outputChatBox("#FCB838[SANCIONES] #FFFFFFRegistro #"..tostring(sancionID).." marcado como #FFFF52evidencias pendientes#FFFFFF.", player, 255, 255, 255, true)
		end
		return true, "Jugador sancionado en Jail OOC"
    end

	local nombrePersonaje = tostring(otherPlayer:gsub("_", " "))
    local data = exports.sql:query_assoc_single("SELECT characterName, characterID, userID FROM characters WHERE characterName = '%s'", nombrePersonaje)
	if data and data.userID then
		local userID = data.userID
		local tiempoSancion = math.floor(tonumber(tiempo) or 0)
		if tiempoSancion <= 0 then
			return false, "Tiempo invalido"
		end
		nombrePersonaje = data.characterName

		local data2 = exports.sql:query_assoc_single("SELECT tjail FROM wcf1_user WHERE userID = "..userID)
		if (data2) then
			local tiempoTotalSancion = tonumber(math.floor((tonumber(data2.tjail) or 0)+tiempoSancion))
			exports.sql:query_free("UPDATE wcf1_user SET tjail = "..tiempoTotalSancion.." WHERE userID = "..userID)
		end
		local sancionID, insertErr = registrarSancionJail(userID, player, staffRes, motivo, tiempoSancion)
		if not sancionID and not isConsole then
			outputChatBox("#FCB838[SANCIONES] #FFFFFFJail offline aplicado, pero #FFFF52NO se registró #FFFFFFen el historial: " .. tostring(insertErr), player, 255, 0, 0, true)
		end
		outputChatBox("#FFFFFFEl staff #FCA338"..staffRes.." #FFFFFFmetió en Jail OOC a #FFFF52"..nombrePersonaje.." #FFFFFFpor "..tostring(tiempoSancion).." minutos.\n#FC4738Razón: #FFFFFF"..tostring(motivo)..".", root, 255, 0, 0, true)
		return true, "Jugador offline sancionado en Jail OOC"
	end

	if isConsole then
		return false, "No se encontro jugador (revisa ID o sesion)"
	end
	outputChatBox("No hay jugadores que coincidan con la búsqueda.", player, 255, 0, 0)
	return false, "Jugador no encontrado"
end

function adminjail (player, commandName, otherPlayer, tiempo, ...)
	jailPlayer(player, otherPlayer, tiempo, table.concat({...}, " "))
end
addCommandHandler("jail", adminjail)

function adminjaildesconectado(player, commandName, id, tiempo, ...)
	if not hasObjectPermissionTo(player, "command.modchat", false) then return end
	if not id and not tiempo and not ... then outputChatBox("Sintaxis: /"..commandName.." [ID] [tiempo] [razón]", player, 255, 255, 255) return end

	local otro = exports.sql:query_assoc("SELECT * FROM `wcf1_user` WHERE `userID` LIKE '"..tostring(id).."'")
	local motivo = table.concat({...}, " ")
	local staffRes = getStaffCharacterName(player)
	local tiempoSancion = math.floor(tiempo)

	if not otro then 
		outputChatBox("El jugador con ID " .. id .. " no existe.", player, 255, 255, 255, true)
		return
	end

	outputChatBox("#FFFFFFEl administrador #FCA338"..staffRes.." #FFFFFFsanciono al usuario ID #00FFFF"..tostring(id).." #FFFFFFpor "..tostring(tiempo).." minutos.\n#FC4738Razón: #FFFFFF"..tostring(motivo)..".", root, 255, 0, 0, true)
	DiscordLogs("**JAIL DESCONECTADO**\nEl staff **"..staffRes.."** sanciono al usuario ID **"..tostring(id).."** por "..tostring(tiempo).." minutos.\nRazón: **"..tostring(motivo).."**.")
	local sancionID, insertErr = registrarSancionJail(id, player, staffRes, motivo, tiempoSancion)
	if not sancionID then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFNo se pudo registrar la sanción en historial: " .. tostring(insertErr), player, 255, 0, 0, true)
	end
	exports.sql:query_free("UPDATE wcf1_user SET tjail = "..tiempoSancion.." WHERE userID = "..tostring(id))
end
addCommandHandler("djail", adminjaildesconectado)

function unjailPlayer(player, otherPlayer)
	local isConsole = player and getElementType(player) == "console"
	local notifyPlayer = isConsole and nil or player

	if not otherPlayer or otherPlayer == "" then
		if isConsole then
			return false, "Uso: unjail <id>"
		end
		outputChatBox("Syntax: /unjail [Jugador]", player, 255, 0, 0)
		return false, "Sintaxis incorrecta"
	end

	if not isConsole and not hasObjectPermissionTo(player, "command.modchat", false) then
		return false, "Sin permiso"
	end

	local otro = exports.players:getFromName(notifyPlayer, otherPlayer)
	if not otro then
		if isConsole then
			return false, "No se encontro jugador (revisa ID o sesion)"
		end
		return false, "Jugador no encontrado"
	end

	local userID = tonumber(exports.players:getUserID(otro))
	local idSancion = tonumber(getElementData(otro, "sancionIDJugador"))

	if not (getElementData(otro, "tjail") and tonumber(getElementData(otro, "tjail")) > 0) then
		if isConsole then
			return false, "El jugador no esta en Jail OOC"
		end
		outputChatBox("#FCB838[SANCIONES] #FFFFFFEl jugador especificado no está en #FFFF52Jail OOC#FFFFFF.", player, 255, 0, 0, true)
		return false, "El jugador no esta en Jail OOC"
	end

	removeElementData(otro, "tjail")
	removeElementData(otro, "tjailRazon")
	removeElementData(otro, "tjailAdminRes")
	removeElementData(otro, "sancionIDJugador")
	removeElementData(otro, "tjailCharID")
	if userID then
		exports.sql:query_free("UPDATE wcf1_user SET tjail = 0 WHERE userID = " .. userID)
	end
	if idSancion then
		exports.sql:query_free(
			"UPDATE sanciones SET validez = 0, estado = 'anulada' WHERE sancionID = " .. idSancion
		)
	end
	if userID and tjail_map[tonumber(userID)] then
		tjail_map[tonumber(userID)] = nil
		save_tjail_map()
	end
	local comunitarias = getResourceFromName("crp_comunitarias")
	if comunitarias and getResourceState(comunitarias) == "running" and exports.crp_comunitarias and exports.crp_comunitarias.clearService then
		exports.crp_comunitarias:clearService(otro)
	end
	releaseLaModeloCell(otro)
	setElementPosition(otro, TJAIL_RELEASE_POS[1], TJAIL_RELEASE_POS[2], TJAIL_RELEASE_POS[3])
	setElementDimension(otro, TJAIL_RELEASE_POS[5])
	setElementInterior(otro, TJAIL_RELEASE_POS[4])

	if not isConsole then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFHas sacado de Jail OOC a #FFFF52"..getPlayerName(otro):gsub("_", " ").."#FFFFFF.", player, 255, 0, 0, true)
	end

	if getElementData(player, "enc") then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFUn staff encubierto te ha sacado de #FFFF52Jail OOC#FFFFFF.", otro, 255, 0, 0, true)
	elseif isConsole then
		outputChatBox("#FCB838[SANCIONES] #FFFFFFEl staff #FFFF52Panel Web #FFFFFFte ha sacado de Jail OOC.", otro, 255, 0, 0, true)
		DiscordLogs("**UN-JAIL**\nEl staff **Panel Web** ha liberado del JAIL a **"..getPlayerName(otro):gsub("_", " ").."**")
	else
		outputChatBox("#FCB838[SANCIONES] #FFFFFFEl staff #FFFF52"..getPlayerName(player):gsub("_", " ").." #FFFFFFte ha sacado de Jail OOC.", otro, 255, 0, 0, true)
		DiscordLogs("**UN-JAIL**\nEl staff **"..getPlayerName(player):gsub("_", " ").."** ha liberado del JAIL a **"..getPlayerName(otro):gsub("_", " ").."**")
	end

	return true, "Jugador liberado de Jail OOC"
end

function liberarJail(player, commandName, otherPlayer)
	unjailPlayer(player, otherPlayer)
end
addCommandHandler("unjail", liberarJail)




local webHook = "https://discord.com/api/webhooks/1378407125096861696/VrNcNSZ7Pjjotk2jGJ4DfZe7Cjkfd5mSCaR8WtelQVaosgc7EjRJJ8IL-W4NAcVM7hA9"
function MandarMensajeDiscord(message)
	local sendOptions = {
		formFields = {
			content = tostring(message)
		}
	}
	fetchRemote(webHook, sendOptions, webcallback)
end

function webcallback(res)
	-- No operation
end

function DiscordLogs(...)
	local mensaje = table.concat({...}, " ")
	MandarMensajeDiscord(mensaje)
end