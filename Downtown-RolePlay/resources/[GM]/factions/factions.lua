--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay

This program is free software; you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation; either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <http://www.gnu.org/licenses/>.
]]

local blipF = {{}}
local p = { }
local factions = { }
local factionTypes = { publica = 1, privada = 2, mafia = 3, cartel = 4, ganga = 5 }
local maxRanks = 20
local maxPlayerFactions = 2

-- Fallback si faction_limits_config.lua no define member_cap_by_faction_type
local FACTION_MEMBER_CAP_BY_TYPE_FALLBACK = {
	[1] = 25, [2] = 20, [3] = 20, [4] = 18, [5] = 15,
}

-- groupID de staff (players/main.lua `groups` ~30-43): sirven para **eximir al unirse** si el cupo esta lleno (isPlayerExemptFromFactionMemberCap).
-- Al entrar en una faccion se inserta wcf1_user_to_groups con el groupID del foro de esa faccion; nunca usar esa lista para el **conteo** del cupo
-- o las cuentas staff quedan en 0 aunque el pj no sea pstaff=1.
local FACTION_STAFF_EXEMPT_GROUP_IDS = { 1, 2, 3, 12, 45, 46, 47, 48, 49, 50, 51, 52 }
-- Solo characters.pstaff = 1 deja de contar para el numerador del cupo / panel.

local FACTION_STAFF_EXEMPT_SQL_IN = table.concat(FACTION_STAFF_EXEMPT_GROUP_IDS, ",")

local function getFactionLimitsCfg()
	return type(_G.faction_limits_cfg) == "table" and _G.faction_limits_cfg or {}
end

local function getMemberCapByTypeTable()
	local cfg = getFactionLimitsCfg()
	if type(cfg.member_cap_by_faction_type) == "table" then
		return cfg.member_cap_by_faction_type
	end
	return FACTION_MEMBER_CAP_BY_TYPE_FALLBACK
end

local lastOverCapFactionWarningTick = {}

local function getFactionMemberSlotCap(factionID)
	factionID = tonumber(factionID)
	if not factionID or not factions[factionID] then
		return false
	end
	local cfg = getFactionLimitsCfg()
	local byId = cfg.member_cap_by_faction_id or {}
	if byId[factionID] ~= nil then
		local cap = tonumber(byId[factionID])
		if cap and cap >= 0 then
			return cap
		end
	end
	local t = tonumber(factions[factionID].type)
	local capByType = getMemberCapByTypeTable()
	return tonumber(capByType[t]) or false
end

local function rosterCapCountFromSqlRow(row)
	if not row or type(row) ~= "table" then
		return 0
	end
	local n = row.number or row.Number
	if n ~= nil then
		return tonumber(n) or 0
	end
	for _, v in pairs(row) do
		local t = tonumber(v)
		if t ~= nil then
			return t
		end
	end
	return 0
end

-- Miembros que **ocupan cupo**: todos los de la faccion salvo pstaff=1 (CAST agrega VARCHAR/BIT raros).
-- Los grupos staff del foro **no** restan aqui (solo afectan isPlayerExemptFromFactionMemberCap al unirse lleno).
local function getFactionRosterCountForCap(factionID)
	factionID = tonumber(factionID)
	if not factionID then
		return 0
	end
	local row = exports.sql:query_assoc_single(
		"SELECT COUNT(*) AS number FROM character_to_factions cf " ..
		"INNER JOIN characters c ON c.characterID = cf.characterID " ..
		"WHERE cf.factionID = " .. factionID ..
		" AND NOT (IFNULL(CAST(c.pstaff AS SIGNED), 0) = 1)"
	)
	return rosterCapCountFromSqlRow(row)
end

local function isPlayerExemptFromFactionMemberCap(player, factionID)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not exports.players:isLoggedIn(player) then
		return false
	end
	local uid = exports.players:getUserID(player)
	if not uid then
		return false
	end
	local facG = nil
	factionID = tonumber(factionID)
	if factionID and factions[factionID] then
		facG = tonumber(factions[factionID].group)
	end
	local staffSql = "SELECT 1 AS ok FROM wcf1_user_to_groups ug WHERE ug.userID = " .. tonumber(uid) ..
		" AND ug.groupID IN (" .. FACTION_STAFF_EXEMPT_SQL_IN .. ")"
	if facG then
		staffSql = staffSql .. " AND ug.groupID <> " .. facG
	end
	staffSql = staffSql .. " LIMIT 1"
	local row = exports.sql:query_assoc_single(staffSql)
	-- query_assoc_single puede devolver false ante error SQL; false ~= nil en Lua → no usar row ~= nil
	if type(row) == "table" and row.ok ~= nil then
		return true
	end
	local cid = exports.players:getCharacterID(player)
	if cid then
		local pr = exports.sql:query_assoc_single(
			"SELECT 1 AS ok FROM characters WHERE characterID = " .. tonumber(cid) ..
			" AND pstaff <=> 1 LIMIT 1"
		)
		if type(pr) == "table" and pr.ok ~= nil then
			return true
		end
	end
	return false
end

-- True = el jugador NO puede unirse por cupo (staff de grupo o pstaff=1: nunca bloquea por cupo)
local function factionCapBlocksPlayerJoin(factionID, player)
	factionID = tonumber(factionID)
	if not factionID or not factions[factionID] then
		return false
	end
	if isPlayerExemptFromFactionMemberCap(player, factionID) then
		return false
	end
	local cap = getFactionMemberSlotCap(factionID)
	if not cap then
		return false
	end
	return getFactionRosterCountForCap(factionID) >= cap
end

local function canPlayerJoinMoreFactions( player )
	if not p[ player ] or not p[ player ].factions then
		return false, 0
	end

	local currentFactions = #p[ player ].factions
	return currentFactions < maxPlayerFactions, currentFactions
end

--

local function loadFaction( factionID, name, type, tag, groupID, presupuesto )
	if not tag or #tag == 0 then
		tag = ""
		-- create a tag from the first letter of each word
		local i = 0
		repeat
			i = i + 1
			local token = gettok( name, i, string.byte( ' ' ) )
			
			if not token then
				break
			else
				tag = tag .. token:sub( 1, 1 )
			end
		until false
	end
	
	-- load all ranks
	local ranks = { }
	local result = exports.sql:query_assoc( "SELECT factionRankName FROM faction_ranks WHERE factionID = " .. factionID .. " ORDER BY factionRankID ASC" )
	if result then
		for key, value in ipairs( result ) do
			table.insert( ranks, value.factionRankName )
		end
	end
	factions[ factionID ] = { name = name, type = type, tag = tag, group = groupID, ranks = ranks, presupuesto = tonumber(presupuesto) or 0, factionID = factionID }
end



function loadPlayer( player )
	local characterID = exports.players:getCharacterID( player )
	if characterID then
		p[ player ] = { factions = { }, rfactions = { }, types = { } }
		local result = exports.sql:query_assoc( "SELECT factionID, factionLeader, factionSueldo FROM character_to_factions WHERE characterID = " .. characterID )
		for key, value in ipairs( result ) do
			local factionID = value.factionID
			if factions[ factionID ] then
				table.insert( p[ player ].factions, factionID )
				p[ player ].rfactions[ factionID ] = { leader = value.factionLeader, id = factionID, sueldo = value.factionSueldo }
				p[ player ].types[ factions[ factionID ].type ] = true
			else
				outputDebugString( "Faction " .. factionID .. " does not exist, removing players from it." )
			end
		end
	end
end

addEventHandler( "onResourceStart", resourceRoot,
	function( )
		local result = exports.sql:query_assoc( "SELECT f.*, g.groupName FROM factions f LEFT JOIN wcf1_group g ON f.groupID = g.groupID" )
		for key, value in ipairs( result ) do
			if value.groupName then
				loadFaction( value.factionID, value.groupName, value.factionType, value.factionTag, value.groupID, value.factionPresupuesto )
			else
				outputDebugString( "Faction " .. value.factionID .. " has no valid group. Ignoring..." )
			end
		end
		
		--
		
		for key, value in ipairs( getElementsByType( "player" ) ) do
			if exports.players:isLoggedIn( value ) then
				loadPlayer( value )
			end
		end

		setTimer(notifyFactionsOverMemberCap, 12000, 1)
		local gcfg = getFactionLimitsCfg()
		local rep = tonumber(gcfg.over_cap_check_interval_ms)
		if rep and rep > 0 then
			setTimer(notifyFactionsOverMemberCap, rep, 0)
		end
	end
)

addEventHandler( "onCharacterLogin", root,
	function( )
		loadPlayer( source )
	end
)

addEventHandler( "onCharacterLogout", root,
	function( )
		p[ source ] = nil
	end
)

addEventHandler( "onPlayerQuit", root,
	function( )
		p[ source ] = nil
	end
)

--

function getFactionName( factionID )
	return factions[ factionID ] and factions[ factionID ].name
end

function getFactionTag( factionID )
	return factions[ factionID ] and factions[ factionID ].tag
end

function getFactionPresupuesto ( factionID )
	factionID = tonumber(factionID)
	if not factionID or not factions[factionID] then
		return 0
	end
	return tonumber(factions[factionID].presupuesto) or 0
end

-- Relee presupuesto desde MySQL (evita memoria desfasada / strings)
function refreshFactionPresupuesto(factionID)
	factionID = tonumber(factionID)
	if not factionID or not factions[factionID] then
		return 0
	end
	local row = exports.sql:query_assoc_single(
		"SELECT factionPresupuesto FROM factions WHERE factionID = " .. factionID .. " LIMIT 1"
	)
	local value = 0
	if row then
		value = tonumber(row.factionPresupuesto) or 0
	end
	factions[factionID].presupuesto = value
	return value
end

-- Export en meta.xml; devuelve tipo numérico (1 pública, 2 privada, 3 mafia/ilegal) o false.
function getFactionTipe( factionID )
	factionID = tonumber( factionID )
	if not factionID or not factions[ factionID ] then
		return false
	end
	return factions[ factionID ].type
end

-- Alias: algunos recursos/MTA llaman getFactiontipe (t minúscula en "tipe").
getFactiontipe = getFactionTipe

-- Cupo por factionType (ver faction_limits_config.lua). Para el **numero** del cupo solo no cuentan personajes con pstaff=1. Cuenta staff del foro como cualquier miembro.
-- Staff (FACTION_STAFF_EXEMPT_GROUP_IDS) y pstaff=1 siguen pudiendo **entrar** con faccion llena (isPlayerExemptFromFactionMemberCap).
function getFactionMemberSlotCapForFaction(factionID)
	return getFactionMemberSlotCap(tonumber(factionID))
end

function getFactionRosterCountTowardCap(factionID)
	return getFactionRosterCountForCap(tonumber(factionID))
end

function isFactionMemberCapReachedForPlayer(factionID, player)
	return factionCapBlocksPlayerJoin(tonumber(factionID), player)
end

function getFactionOwners ( factionID )
	if factionID then
		local sql = exports.sql:query_assoc("SELECT characterID FROM character_to_factions WHERE factionLeader >= 1 and factionID = "..tostring(factionID))
		return sql
	end   
end

function isFactionOwner ( player, factionID )
	if player and factionID then
		for k, v in ipairs (exports.sql:query_assoc("SELECT characterID FROM character_to_factions WHERE factionLeader >= 1 and factionID = "..tostring(factionID))) do
			if v.characterID == exports.players:getCharacterID(player) then
				return true
			end
		end
	end
end	

function isFactionOwner2 ( userID )
	if userID then
		local sql_characters = exports.sql:query_assoc("SELECT characterID FROM characters WHERE userID = "..tostring(userID))
		for k, v in ipairs (sql_characters) do
			local sql_aux = exports.sql:query_assoc_single("SELECT characterID FROM character_to_factions WHERE factionLeader = 2 and characterID = "..tostring(v.characterID))
			if sql_aux and tonumber(sql_aux.characterID) == tonumber(v.characterID) then
				return true
			end
		end
		return false
	end
end	

function getPlayerSueldo ( player, factionID )
	for key, value in ipairs( getPlayerFactions(player) ) do
		if factions[ factionID ] and value == factionID then
			local sql = exports.sql:query_assoc_single("SELECT factionSueldo FROM character_to_factions WHERE factionID = " .. value .. " AND characterID = " .. exports.players:getCharacterID(player) .. " LIMIT 1")
			return sql.factionSueldo
		end
	end
end

function giveFactionPresupuesto ( factionID, cantidad )
	factionID = tonumber(factionID)
	cantidad = tonumber(cantidad)
	if not factionID or not cantidad or not factions[factionID] then
		return false
	end
	local actual = refreshFactionPresupuesto(factionID)
	local nuevo = actual + cantidad
	if exports.sql:query_free("UPDATE factions SET factionPresupuesto = " .. nuevo .. " WHERE factionID = " .. factionID) then
		factions[factionID].presupuesto = nuevo
		return true
	end
	return false
end


function takeFactionPresupuesto ( factionID, cantidad )
	factionID = tonumber(factionID)
	cantidad = tonumber(cantidad)
	if not factionID or not cantidad or not factions[factionID] then
		return false
	end
	local actual = refreshFactionPresupuesto(factionID)
	local nuevo = actual - cantidad
	if nuevo < 0 then
		return false
	end
	if exports.sql:query_free("UPDATE factions SET factionPresupuesto = " .. nuevo .. " WHERE factionID = " .. factionID) then
		factions[factionID].presupuesto = nuevo
		return true
	end
	return false
end

function limpiarAvisos (player)
	for k, v in ipairs(getElementsByType("blip")) do
		if getElementData(v, "p") and getElementData(v, "p") == getPlayerName(player) then
			destroyElement(v)
		end
	end
	outputChatBox("Se han limpiado los avisos correctamente.", player, 0, 255, 0)
end
addCommandHandler("limpiaravisos", limpiarAvisos)

function getPlayerFactions( player )
	return p[ player ] and p[ player ].factions or false
end
 
function createFactionBlip2( x, y, z, factionID, dimension, tipo )
	if factions[ factionID ] then
		for key, value in pairs( getElementsByType("player") ) do
			if isPlayerInFaction(value, factionID) or getElementData(value, "enc"..tostring(factionID)) then
				if factionID == 1 then
					if not tipo then
						blipID = 7
					elseif tipo == 2 then -- Robo coche
						blipID = 27
					elseif tipo == 3 then -- Robo tienda
						blipID = 28
					end
				elseif factionID == 2 then
					blipID = 0
				else
					blipID = 1
				end
				if dimension and dimension > 0 then
					x, y, z = exports.interiors:getPos(dimension)
				end
				local blip = createBlip( x, y, z, blipID, 2, 0, 0, 255, 255, 0, 99999.0, value )
				setElementData(blip, "p", getPlayerName(value))
			end
		end
		return true
	end
	return false
end

function createFactionBlip( creador, x, y, z, factionID )
	if factions[ factionID ] then
		if getElementDimension(creador) > 0 then return createFactionBlip2(x, y, z, factionID, getElementDimension(creador)) end
		for key, value in pairs( getElementsByType("player") ) do
			if isPlayerInFaction(value, factionID) or getElementData(value, "enc"..tostring(factionID)) then
				if factionID == 1 then
					blipID = 58
				elseif factionID == 2 then
					blipID = 59
					if isPedDead(creador) then
						blipID = 21
					end
				else
					blipID = 60
				end
				local blip = createBlipAttachedTo(creador, blipID, 2, 0, 0, 255, 255, 0, 99999.0, value )
				setElementData(blip, "p", getPlayerName(value))
			end
		end
		return true
	end
	return false
end

function sendMessageToFaction( factionID, message, ... )
	if factions[ factionID ] then
		for key, value in pairs( p ) do
			if value.rfactions[ factionID ] then
				outputChatBox( message, key, ...  )
			end
		end
		if tonumber(factionID) == 1 then
			for key2, value2 in ipairs(getElementsByType("player")) do
				if getElementData(value2, "enc1") then
					outputChatBox( message, value2, ...  )
				end
			end
		end
		return true
	end
	return false
end

function notifyFactionsOverMemberCap()
	local now = getTickCount()
	local cfg = getFactionLimitsCfg()
	local hours = tonumber(cfg.over_cap_cleanup_hours)
	if not hours or hours < 1 then
		hours = 24
	end
	local repeatGap = tonumber(cfg.over_cap_check_interval_ms)
	if not repeatGap or repeatGap < 60000 then
		repeatGap = 21600000
	end
	for fid, fac in pairs(factions) do
		fid = tonumber(fid)
		local cap = getFactionMemberSlotCap(fid)
		if cap and cap > 0 and fac then
			local cnt = getFactionRosterCountForCap(fid)
			if cnt > cap then
				local last = lastOverCapFactionWarningTick[fid] or 0
				if last == 0 or now - last >= repeatGap then
					lastOverCapFactionWarningTick[fid] = now
					local name = fac.name or ("Faccion " .. tostring(fid))
					local msg = "[Facciones] " .. name .. ": estais SOBRE CUPO (" .. cnt .. " miembros que cuentan para el limite, maximo " .. cap .. "). Teneis un maximo de " .. hours .. " horas para regularizar (reducir miembros hasta el cupo)."
					sendMessageToFaction(fid, msg, 255, 160, 0)
				end
			else
				lastOverCapFactionWarningTick[fid] = nil
			end
		end
	end
end

function isPlayerInFaction( player, faction, leader )
	if faction == nil then
		return false
	end
	local fac = tonumber( faction ) or faction
	local rf = p[ player ] and p[ player ].rfactions
	if not ( factions[ fac ] and rf ) then
		return false
	end
	local row = rf[ fac ] or rf[ tostring( fac ) ]
	if not row then
		return false
	end
	if type( leader ) == "number" and row.leader < leader then
		return false
	end
	return true
end

function isPlayerInFactionType( player, type_ )
	type_ = factionTypes[ type_ ] or type_
	if not type_ then
		return false
	end
	
	local f = p[ player ] and p[ player ].factions
	if f then
		for _, value in pairs( f ) do
			local vid = tonumber( value ) or value
			if factions[ vid ] and tonumber( factions[ vid ].type ) == tonumber( type_ ) then
				return true, vid, factions[ vid ].name, factions[ vid ].tag
			end
		end
	end
	return false
end

--

addEvent( "faction:show", true )
addEventHandler("faction:show", root,
    function(fnum)
        if client and source ~= client then return end
        
        local faction
        if type(fnum) == "number" and fnum > 5 then
            faction = fnum
        else
            faction = fnum and fnum < 0 and p[source].rfactions[-fnum] and p[source].rfactions[-fnum].id or p[source].factions[fnum or 1]
        end

        if faction then
                -- REVERTED query for debugging: removed c.hoursplayed
                local result = exports.sql:query_assoc("SELECT c.characterName, cf.factionLeader, cf.factionRank, cf.factionSueldo, DATEDIFF(NOW(),c.lastLogin) AS days FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. faction .. " ORDER BY cf.factionRank DESC, c.characterName ASC")
                if result then
                    local members = {}
                    for key, value in ipairs(result) do
                        if value.characterName and tostring(value.characterName) ~= "Ryan Harrish" then
                            local targetComp = getPlayerFromName(value.characterName:gsub(" ", "_"))
                            local isOnline = targetComp and exports.players:isLoggedIn(targetComp)
                            local pID = -1
                            if isOnline then
                                pID = getElementData(targetComp, "playerid") or -1
                            end
                            -- Defaulting hoursplayed to 0 for now since column might be missing
                            table.insert(members, {tostring(value.characterName), value.factionLeader, value.factionRank, value.factionSueldo, isOnline and -1 or value.days, pID, 0})
                        end
                    end
                    
                    local dbRanks = {}
                    local rankResult = exports.sql:query_assoc("SELECT factionRankName FROM faction_ranks WHERE factionID = " .. faction .. " ORDER BY factionRankID ASC")
                    if rankResult then
                        for _, v in ipairs(rankResult) do
                            table.insert(dbRanks, v.factionRankName)
                        end
                        factions[faction].ranks = dbRanks
                    else
                        dbRanks = factions[faction].ranks
                    end
                    
                    local warnings = 0
                    local warnResult = exports.sql:query_assoc_single("SELECT count FROM faction_warnings WHERE factionID = " .. faction)
                    if warnResult then warnings = tonumber(warnResult.count) or 0 end
                    
                    local pr = getFactionPresupuesto(faction)
                    local isAdmin = exports.players:getOption(source, "staffduty")
                    triggerClientEvent(source, "faction:show", source, faction, members, pr, factions[faction].name, dbRanks, isAdmin, warnings)
                end
            end
        end

)

--

local function joinFaction( inviter, player, faction )
	if exports.players:isLoggedIn( player ) and p[ player ] then
		if not p[ player ].rfactions[ faction ] then
			local canJoin = canPlayerJoinMoreFactions( player )
			if not canJoin then
				local playerName = getPlayerName( player ):gsub( "_", " " )
				outputChatBox( "(( " .. playerName .. " ya pertenece al maximo de " .. maxPlayerFactions .. " facciones. ))", inviter, 255, 0, 0 )
				outputChatBox( "No puedes pertenecer a mas de " .. maxPlayerFactions .. " facciones.", player, 255, 0, 0 )
				return false
			end

			-- let's add him into the faction
			-- Comprobación nivel 2 y dar objetivo (logica en GMCore, no resource objetivos).
			local characterID = exports.players:getCharacterID(player)
			local nivel = nil
			local gm = getResourceFromName("GMCore")
			if gm and getResourceState(gm) == "running" then
				nivel = exports.GMCore:getNivel(characterID)
			end
			if type(nivel) ~= "number" then
				outputChatBox("No se pudo verificar el nivel del jugador (GMCore).", inviter, 255, 0, 0)
				return
			end
			if nivel < 2 then
				outputChatBox("No puedes invitar a este jugador porque necesita al menos nivel 2.", inviter, 255, 0, 0)
				return
			end
			if nivel == 2 and not exports.GMCore:isObjetivoCompletado(12, characterID) then
				exports.GMCore:addObjetivo(12, characterID, player)
			end
			-- Fin comprobación nivel 2 y dar objetivo.
			if factionCapBlocksPlayerJoin(faction, player) then
				local cap = getFactionMemberSlotCap(faction) or 0
				outputChatBox("Esta faccion ya tiene el maximo de " .. cap .. " miembros (sin contar personajes con pstaff=1).", inviter, 255, 0, 0)
				outputChatBox("Esta faccion ya no admite mas miembros (" .. cap .. " maximo).", player, 255, 0, 0)
				return false
			end
			-- Fix
			if exports.sql:query_free( "INSERT INTO character_to_factions (characterID, factionID) VALUES (" .. exports.players:getCharacterID( player ) .. ", " .. faction .. ")" ) then
				-- if he is the first user of this char, set him to the usergroup
				local result = exports.sql:query_assoc_single( "SELECT COUNT(*) AS number FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. faction .. " AND c.userID = " .. exports.players:getUserID( player ) )
				if result.number == 1 then
					if not exports.sql:query_free( "INSERT INTO wcf1_user_to_groups (userID, groupID) VALUES (" .. exports.players:getUserID( player ) .. ", " .. factions[ faction ].group .. ")" ) then
						exports.sql:query_free( "DELETE FROM wcf1_user_to_groups WHERE userID = " .. exports.players:getUserID( player ) .. " AND groupID = " .. factions[ faction ].group )
						
						exports.sql:query_free( "DELETE FROM character_to_factions WHERE characterID = " .. exports.players:getCharacterID( player ) .. " AND factionID = " .. faction .. " LIMIT 1" )
						
						outputChatBox( "Se ha producido un error, inténtalo de nuevo.", inviter, 255, 0, 0 )
						
						return false
					end
				end
				-- Recargamos permisos en foro
				exports.GMCore:actualizarPermisosEnForo(exports.players:getUserID(player))
				-- successful
				table.insert( p[ player ].factions, faction )
				p[ player ].rfactions[ faction ] = { leader = 0, id = faction, sueldo = 0 }
				p[ player ].types[ factions[ faction ].type ] = true
				return true
			end
		else
			outputChatBox( "(( " .. getPlayerName( player ):gsub( "_", " " ) .. " ya está en dicha facción. ))", inviter, 255, 0, 0 )
		end
	end
	return false
end


function joinFactionForcex(player, faction)

	if not isElement(player) then return false end
	if not exports.players:isLoggedIn(player) then return false end
	if not p[player] then return false end

	faction = tonumber(faction)
	if not faction then return false end

	-- Si ya está en la facción, no hacer nada
	if p[player].rfactions[faction] then
		return false
	end

	local canJoin = canPlayerJoinMoreFactions(player)
	if not canJoin then
		outputChatBox("No puedes pertenecer a mas de " .. maxPlayerFactions .. " facciones.", player, 255, 0, 0)
		return false
	end

	if factionCapBlocksPlayerJoin(faction, player) then
		local cap = getFactionMemberSlotCap(faction) or 0
		outputChatBox("Esta faccion ya tiene el maximo de " .. cap .. " miembros (sin contar personajes con pstaff=1).", player, 255, 0, 0)
		return false
	end

	-- Insertar en base de datos
	if exports.sql:query_free(
		"INSERT INTO character_to_factions (characterID, factionID) VALUES (" ..
		exports.players:getCharacterID(player) .. ", " .. faction .. ")"
	) then

		-- Comprobar si es el primer personaje del user en esa facción
		local result = exports.sql:query_assoc_single(
			"SELECT COUNT(*) AS number FROM character_to_factions cf " ..
			"LEFT JOIN characters c ON c.characterID = cf.characterID " ..
			"WHERE cf.factionID = " .. faction ..
			" AND c.userID = " .. exports.players:getUserID(player)
		)

		if result and tonumber(result.number) == 1 then
			exports.sql:query_free(
				"INSERT INTO wcf1_user_to_groups (userID, groupID) VALUES (" ..
				exports.players:getUserID(player) .. ", " ..
				factions[faction].group .. ")"
			)
		end

		-- Actualizar foro
		exports.GMCore:actualizarPermisosEnForo(exports.players:getUserID(player))

		-- Actualizar tablas internas
		table.insert(p[player].factions, faction)
		p[player].rfactions[faction] = { leader = 0, id = faction, sueldo = 0 }
		p[player].types[factions[faction].type] = true

		return true
	end

	return false
end

addEvent( "faction:join", true )
addEventHandler( "faction:join", root,
	function( faction )
		-- check for faction leader
		if client and client ~= source and p[ client ] and p[ client ].rfactions[ faction ] and p[ client ].rfactions[ faction ].leader >= 1 or client and getElementData(client, "account:gmduty") == true and client ~= source then
			if joinFaction( client, source, faction ) then
				outputChatBox( "(( " .. getPlayerName( client ):gsub( "_", " " ) .. " te asigno a la faccion " .. factions[ faction ].name .. ". ))", source, 0, 255, 0 )
				outputChatBox( "(( Asignaste a " .. getPlayerName( source ):gsub( "_", " " ) .. " a la faccion " .. factions[ faction ].name .. ". ))", client, 0, 255, 0 )
			end
		end
	end
)

addCommandHandler( "setfaction",
	function( player, commandName, other, faction )
		local faction = tonumber( faction )
		if other and faction then
			if factions[ faction ] then
				local other, name = exports.players:getFromName( player, other )
				if other then
					if joinFaction( player, other, faction ) then
						outputChatBox( "(( " .. getPlayerName( player ):gsub( "_", " " ) .. " te asignó a la facción " .. factions[ faction ].name .. ". ))", other, 0, 255, 153 )
						if player ~= other then
							outputChatBox( "(( Asignaste a " .. getPlayerName( other ):gsub( "_", " " ) .. " a la facción " .. factions[ faction ].name .. ". ))", player, 0, 255, 153 )
						end
					end
				end
			else
			 outputChatBox( "Esta facción no existe.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [player] [faction]", player, 255, 255, 255 )
		end
	end,
	true
)

--

addEvent( "faction:leave", true )
addEventHandler( "faction:leave", root,
	function( faction )
		if source == client then
			if factions[ faction ] and p[ source ].rfactions[ faction ] then
				if not hasObjectPermissionTo(source, 'command.modchat', false) and not getElementData(source, "account:gmduty") then
					outputChatBox("No puedes dejar la empresa por tu cuenta. Pide tu despido al jefe.", source, 255, 0, 0)
				else	
					if exports.sql:query_free( "DELETE FROM character_to_factions WHERE characterID = " .. exports.players:getCharacterID( source ) .. " AND factionID = " .. faction .. " LIMIT 1" ) then
						sendMessageToFaction( faction, "(( " .. getPlayerName( source ):gsub( "_", " " ) .. " abandonó la faccion " .. factions[ faction ].name .. ". ))", 255, 127, 0 )
						
						-- remove him from the tables
						p[ source ].types = { }
						for i = #p[ source ].factions, 1, -1 do
							if p[ source ].factions[ i ] == faction then
								table.remove( p[ source ].factions, i )
							else
								p[ source ].types[ factions[ i ].type ] = true
							end
						end
						p[ source ].rfactions[ faction ] = nil
						
						-- count other chars of this player in the same faction
						local result = exports.sql:query_assoc_single( "SELECT COUNT(*) AS number FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. faction .. " AND c.userID = " .. exports.players:getUserID( source ) )
						if result.number == 0 then
							-- delete from the usergroup
							exports.sql:query_free( "DELETE FROM wcf1_user_to_groups WHERE userID = " .. exports.players:getUserID( source ) .. " AND groupID = " .. factions[ faction ].group )
						end
						-- Recargamos permisos en foro
						exports.GMCore:actualizarPermisosEnForo(exports.players:getUserID(source))
					end
				end
			end
		end
	end
)


function leaveFactionForcex(player, faction)
	if exports.players:isLoggedIn(player) and p[player] and factions[faction] and p[player].rfactions[faction] then
		
		if exports.sql:query_free("DELETE FROM character_to_factions WHERE characterID = " .. exports.players:getCharacterID(player) .. " AND factionID = " .. faction .. " LIMIT 1") then
			
			-- Aviso a la facción
			sendMessageToFaction(faction, "(( " .. getPlayerName(player):gsub("_", " ") .. " fue expulsado de la facción " .. factions[faction].name .. ". ))", 255, 127, 0)
			
			-- Limpiar tablas internas
			p[player].types = {}
			for i = #p[player].factions, 1, -1 do
				if p[player].factions[i] == faction then
					table.remove(p[player].factions, i)
				else
					p[player].types[factions[p[player].factions[i]].type] = true
				end
			end
			
			p[player].rfactions[faction] = nil
			
			-- Verificar si tiene otros personajes en la misma facción
			local result = exports.sql:query_assoc_single(
				"SELECT COUNT(*) AS number FROM character_to_factions cf " ..
				"LEFT JOIN characters c ON c.characterID = cf.characterID " ..
				"WHERE cf.factionID = " .. faction .. " AND c.userID = " .. exports.players:getUserID(player)
			)
			
			if result and result.number == 0 then
				exports.sql:query_free("DELETE FROM wcf1_user_to_groups WHERE userID = " .. exports.players:getUserID(player) .. " AND groupID = " .. factions[faction].group)
			end
			
			-- Recargar permisos del foro
			exports.GMCore:actualizarPermisosEnForo(exports.players:getUserID(player))
			
			return true
		end
	end
	
	return false
end

--

local rightNames = { "Lider", "Directivo" }

addEvent( "faction:demoterights", true )
addEventHandler( "faction:demoterights", root,
	function( faction, name, new )
		-- Sanity Check
		if source == client and faction == factions[ faction ].factionID and p[ source ].rfactions[ faction ] and type( name ) == "string" and (getElementData(client, "account:gmduty") or p[ source ].rfactions[ faction ].leader == 2) then
			local player = getPlayerFromName( name:gsub( " ", "_" ) )
			if (player ~= source) or (player == source and (getElementData(client, "account:gmduty"))) then -- You can't change your own rights.
				if player and p[ player ] and not p[ player ].rfactions[ faction ] then
					-- player exists, but is not a member of the faction
					return
				end
				local user = exports.sql:query_assoc_single("SELECT userID FROM characters WHERE characterName = '%s'", tostring(name))
				if exports.sql:query_affected_rows( "UPDATE character_to_factions cf, characters c SET cf.factionLeader = cf.factionLeader - 1 WHERE c.characterID = cf.characterID AND c.characterName = '%s' AND cf.factionLeader >= 0 AND cf.factionID = "..tostring(faction), name ) == 1 then
					sendMessageToFaction( faction, "(( " .. factions[ faction ].tag .. " - " .. getPlayerName( source ):gsub( "_", " " ) .. " degradó a " .. name .. " a " .. ( rightNames[ new ] or "Miembro" ) .. ". ))", 255, 127, 0 )
					-- Recargamos permisos en foro
					exports.GMCore:actualizarPermisosEnForo(user.userID)
					if player then
						p[ player ].rfactions[ faction ].leader = p[ player ].rfactions[ faction ].leader - 1
					end
				else
					outputChatBox( "(( MySQL-Error. ))", source, 255, 0, 0 )
				end
			end
		end
	end
)

addEvent( "faction:promoterights", true )
addEventHandler( "faction:promoterights", root,
	function( faction, name, new )
		-- Sanity Check
		if source == client and faction == factions[ faction ].factionID and p[ source ].rfactions[ faction ] and type( name ) == "string" and (getElementData(client, "account:gmduty") or p[ source ].rfactions[ faction ].leader == 2) then
			local player = getPlayerFromName( name:gsub( " ", "_" ) )
			if (player ~= source) or (player == source and (getElementData(client, "account:gmduty"))) then -- You can't change your own rights.
				if player and p[ player ] and not p[ player ].rfactions[ faction ] then
					-- player exists, but is not a member of the faction
					return
				end
				local user = exports.sql:query_assoc_single("SELECT userID FROM characters WHERE characterName = '%s'", tostring(name))
				if exports.sql:query_affected_rows( "UPDATE character_to_factions cf, characters c SET cf.factionLeader = cf.factionLeader + 1 WHERE c.characterID = cf.characterID AND c.characterName = '%s' AND cf.factionLeader < 2 AND cf.factionID = "..tostring(faction), name ) == 1 then
					sendMessageToFaction( faction, "(( " .. factions[ faction ].tag .. " - " .. getPlayerName( source ):gsub( "_", " " ) .. " ascendio a  " .. name .. " a " .. ( rightNames[ new ] or "Member" ) .. ". ))", 255, 127, 0 )
					-- Recargamos permisos en foro
					exports.GMCore:actualizarPermisosEnForo(user.userID)
					if player then
						p[ player ].rfactions[ faction ].leader = p[ player ].rfactions[ faction ].leader + 1
					end
				else
					outputChatBox( "(( MySQL-Error. ))", source, 255, 0, 0 )
				end
			end
		end
	end
)

addEvent("faction:demote", true)
addEventHandler("faction:demote", root,
    function(faction, name, new)
        if source == client and faction == factions[faction].factionID and p[source].rfactions[faction] and type(name) == "string" and (getElementData(client, "account:gmduty") or p[source].rfactions[faction].leader > 0) then
            local cleanName = name:gsub(" ", "_")
            local player = getPlayerFromName(cleanName)
            if player and p[player] and not p[player].rfactions[faction] then
                return
            end
            
            if factions[faction].ranks[new] then
                if exports.sql:query_affected_rows("UPDATE character_to_factions cf, characters c SET cf.factionRank = " .. tonumber(new) .. " WHERE c.characterID = cf.characterID AND c.characterName = '%s' AND cf.factionID = "..tostring(faction), name) == 1 then
                    sendMessageToFaction(faction, "(( " .. factions[faction].tag .. " - " .. getPlayerName(source):gsub("_", " ") .. " degradó a " .. cleanName .. " a " .. (factions[faction].ranks[new] or "?") .. ". ))", 255, 127, 0)
                    
                    local result = exports.sql:query_assoc("SELECT c.characterName, cf.factionLeader, cf.factionRank, cf.factionSueldo, DATEDIFF(NOW(),c.lastLogin) AS days FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. faction .. " ORDER BY cf.factionRank DESC, c.characterName ASC")
                    if result then
                        local members = {}
                        for key, value in ipairs(result) do
                            if value.characterName and tostring(value.characterName) ~= "Ryan Harrish" then
                                table.insert(members, {tostring(value.characterName), value.factionLeader, value.factionRank, value.factionSueldo, exports.players:isLoggedIn(getPlayerFromName(value.characterName:gsub(" ", "_"))) and -1 or value.days})
                            end
                        end
                        local pr = getFactionPresupuesto(faction)
                        triggerClientEvent("faction:updatePanel", root, faction, members, pr, factions[faction].name, factions[faction].ranks, 0, 0)
                    end
                else
                    outputChatBox("Error al actualizar la base de datos.", source, 255, 0, 0)
                end
            end
        end
    end
)

addEvent("faction:promote", true)
addEventHandler("faction:promote", root,
    function(faction, name, new)
        if source == client and faction == factions[faction].factionID and p[source].rfactions[faction] and type(name) == "string" and (getElementData(client, "account:gmduty") or p[source].rfactions[faction].leader > 0) then
            local cleanName = name:gsub(" ", "_")
            local player = getPlayerFromName(cleanName)
            if player and p[player] and not p[player].rfactions[faction] then
                return
            end
            
            if factions[faction].ranks[new] then
                if exports.sql:query_affected_rows("UPDATE character_to_factions cf, characters c SET cf.factionRank = " .. tonumber(new) .. " WHERE c.characterID = cf.characterID AND c.characterName = '%s' AND cf.factionID = "..tostring(faction), name) == 1 then
                    sendMessageToFaction(faction, "(( " .. factions[faction].tag .. " - " .. getPlayerName(source):gsub("_", " ") .. " ascendió a " .. cleanName .. " a " .. (factions[faction].ranks[new] or "?") .. ". ))", 255, 127, 0)
                    
                    local result = exports.sql:query_assoc("SELECT c.characterName, cf.factionLeader, cf.factionRank, cf.factionSueldo, DATEDIFF(NOW(),c.lastLogin) AS days FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. faction .. " ORDER BY cf.factionRank DESC, c.characterName ASC")
                    if result then
                        local members = {}
                        for key, value in ipairs(result) do
                            if value.characterName and tostring(value.characterName) ~= "Ryan Harrish" then
                                table.insert(members, {tostring(value.characterName), value.factionLeader, value.factionRank, value.factionSueldo, exports.players:isLoggedIn(getPlayerFromName(value.characterName:gsub(" ", "_"))) and -1 or value.days})
                            end
                        end
                        local pr = getFactionPresupuesto(faction)
                        triggerClientEvent("faction:updatePanel", root, faction, members, pr, factions[faction].name, factions[faction].ranks, 0, 0)
                    end
                else
                    outputChatBox("Error al actualizar la base de datos.", source, 255, 0, 0)
                end
            end
        end
    end
)

addEvent( "faction:kick", true )
addEventHandler( "faction:kick", root,
	function( faction, name )
		-- Sanity Check
		if source == client and p[ source ].rfactions[ faction ] and type( name ) == "string" and (p[ source ].rfactions[ faction ].leader >= 1 or getElementData(client, "account:gmduty")) then
			local player = getPlayerFromName( name:gsub( " ", "_" ) )
			if player ~= source then -- You can't change your own rights.
				if player and p[ player ] and not p[ player ].rfactions[ faction ] then
					-- player exists, but is not a member of the faction
					return
				elseif player and p[ source ].rfactions[ faction ].leader < p[ player ].rfactions[ faction ].leader then
					-- we don't have enough rights to kick the player
					return
				end
				local consulta, error = exports.sql:query_assoc_single("SELECT characterID FROM characters WHERE characterName = '" .. tostring(name) .. "'" )
				if error then outputChatBox("Se ha producido un error. Inténtalo de nuevo más tarde.", source, 255, 0, 0) outputDebugString(error) return end
				local characterID = tonumber(consulta.characterID)
				if not characterID then outputChatBox("Se ha producido un error. Inténtalo de nuevo más tarde.", source, 255, 0, 0) return end
				if exports.sql:query_free("DELETE FROM `character_to_factions` WHERE `factionID` = "..faction.." AND `characterID` = "..characterID ) then
				--if exports.sql:query_affected_rows( "DELETE cf FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. faction .. " AND c.characterName = '%s' AND cf.factionLeader < " .. p[ source ].rfactions[ faction ].leader, name ) == 1 then
					sendMessageToFaction( faction, "(( " .. factions[ faction ].tag .. " - " .. getPlayerName( source ):gsub( "_", " " ) .. " expulsó a  " .. name .. ". ))", 255, 127, 0 )
					if player then
						-- remove him from the tables
						p[ player ].types = { }
						for i = #p[ player ].factions, 1, -1 do
							if p[ player ].factions[ i ] == faction then
								table.remove( p[ player ].factions, i )
							else
								p[ player ].types[ factions[ i ].type ] = true
							end
						end
						p[ player ].rfactions[ faction ] = nil
					end
					
					-- count other chars of this player in the same faction
					local user = exports.sql:query_assoc_single( "SELECT userID FROM characters WHERE characterName = '%s'", name )
					if user then
						local result = exports.sql:query_assoc_single( "SELECT COUNT(*) AS number FROM character_to_factions cf LEFT JOIN characters c ON c.characterID = cf.characterID WHERE cf.factionID = " .. faction .. " AND c.userID = " .. user.userID )
						if result.number == 0 then
							-- delete from the usergroup
							exports.sql:query_free( "DELETE FROM wcf1_user_to_groups WHERE userID = " .. user.userID .. " AND groupID = " .. factions[ faction ].group )
						end
					end
					-- Recargamos permisos en foro
					exports.GMCore:actualizarPermisosEnForo(user.userID)
				else
					outputChatBox( "(( MySQL-Error. ))", source, 255, 0, 0 )
				end
			end
		end
	end
)


addEvent( "faction:updateranks", true )
addEventHandler( "faction:updateranks", root,
	function( faction, ranks )
		-- Sanity Check
		if source == client and faction == factions[ faction ].factionID and p[ source ].rfactions[ faction ] and p[ source ].rfactions[ faction ].leader == 2 and type( ranks ) == "table" and #ranks <= maxRanks or source == client and faction == factions[ faction ].factionID and getElementData(client, "account:gmduty") == true and type( ranks ) == "table" and #ranks <= maxRanks then
			-- we enforce 1 rank minimum either way.
			if #ranks > 0 then
				-- check if all names are <= 64 chars (not that it makes remotely sense to have so long names) --- TODO: Check to what to reduce this. See table definition above and client's maxlength field for ranks.
				for i = 1, #ranks do
					if type( ranks[i] ) ~= "string" or #ranks[i] > 64 then
						return
					end
				end
				
				local endCount = #ranks
				if #factions[ faction ].ranks > #ranks then -- too much ranks
					-- delete all ranks that do not exist anymore, set user to the highest existing rank
					exports.sql:query_free( "DELETE FROM faction_ranks WHERE factionID = " .. faction .. " AND factionRankID > " .. #ranks )
					exports.sql:query_free( "UPDATE character_to_factions SET factionRankID = " .. #ranks .. " WHERE factionID = " .. faction .. " AND factionRank > " .. #ranks )
				elseif #factions[ faction ].ranks < #ranks then -- not enough ranks
					-- we only save those ranks we didn't add later
					endCount = #factions[ faction ].ranks
					
					-- fill our new ranks in
					for i = endCount + 1, #ranks do
						exports.sql:query_free( "INSERT INTO faction_ranks (factionID, factionRankID, factionRankName) VALUES (" .. faction .. ", " .. i .. ", '%s')", ranks[i] )
					end
				end
				
				-- update all existing ranks
				for i = 1, endCount do
					if factions[ faction ].ranks[i] ~= ranks[i] then
						exports.sql:query_free( "UPDATE faction_ranks SET factionRankName = '%s' WHERE factionID = " .. faction .. " AND factionRankID = " .. i, ranks[i] )
					end
				end
				
				-- save our ranks
				factions[ faction ].ranks = ranks
				
				-- message
				sendMessageToFaction( faction, "(( " .. factions[ faction ].tag .. " - " .. getPlayerName( source ):gsub( "_", " " ) .. " actualizo los cargos. ))", 255, 127, 0 )
			end
		end
	end
)

addEvent( "faction:cambiarsueldo", true )
addEventHandler( "faction:cambiarsueldo", root,
	function( faction, name, sueldo )
		-- Sanity Check
		if source == client and faction == factions[ faction ].factionID and p[ source ].rfactions[ faction ] and type( name ) == "string" and (getElementData(client, "account:gmduty") or p[ source ].rfactions[ faction ].leader == 2) then
			local player = getPlayerFromName( name:gsub( " ", "_" ) )
				if player and p[ player ] and not p[ player ].rfactions[ faction ] then
					-- player exists, but is not a member of the faction
					return
				end
				local character = exports.sql:query_assoc_single( "SELECT characterID FROM characters WHERE characterName = '%s'", name )
				if exports.sql:query_free( "UPDATE character_to_factions SET factionSueldo = " .. tonumber(sueldo) .. " WHERE factionID = " .. faction .. " AND characterID = " .. character.characterID ) then
					sendMessageToFaction( faction, "(( " .. factions[ faction ].tag .. " - " .. getPlayerName( source ):gsub( "_", " " ) .. " cambió el sueldo a " .. name .. " a " .. tostring(sueldo) .. ". ))", 255, 127, 0 )
				else
					outputChatBox( "(( MySQL-Error. ))", source, 255, 0, 0 )
				end
		end
	end
)

addCommandHandler( "setfactionrights",
	function( player, commandName, other, faction, level )
		local faction = tonumber( faction )
		local level = math.ceil( tonumber( level ) or -1 )
		if level and level >= 0 and level <= 2 and other and faction then
			if factions[ faction ] then
				local other, name = exports.players:getFromName( player, other )
				if other then
					if p[ other ] and p[ other ].rfactions[ faction ] then
						if exports.sql:query_free( "UPDATE character_to_factions SET factionLeader = " .. level .. " WHERE factionID = " .. faction .. " AND characterID = " .. exports.players:getCharacterID( other ) ) then
							p[ other ].rfactions[ faction ].leader = level
							
							outputChatBox( "(( You set " .. getPlayerName( other ):gsub( "_", " " ) .. " to " .. ( rightNames[ level ] or "Member" ) .. " of " .. factions[ faction ].name .. ". ))", player, 0, 255, 153 )
						else
							outputChatBox( "MySQL-Error.", player, 255, 0, 0 )
						end
					else
						outputChatBox( "Player is not in that faction.", player, 255, 0, 0 )
					end
				end
			else
				outputChatBox( "This faction does not exist.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [player] [faction] [level: 0=member, 1=leader, 2=owner]", player, 255, 255, 255 )
		end
	end,
	true
)
addCommandHandler( "setfactionrank",
	function( player, commandName, other, faction, rank )
		local faction = tonumber( faction )
		local rank = math.ceil( tonumber( rank ) or -1 )
		if rank and rank >= 1 and other and faction then
			if factions[ faction ] then
				local other, name = exports.players:getFromName( player, other )
				if other then
					if p[ other ] and p[ other ].rfactions[ faction ] then
						if rank <= #factions[ faction ].ranks then
							if exports.sql:query_free( "UPDATE character_to_factions SET factionRank = " .. rank .. " WHERE factionID = " .. faction .. " AND characterID = " .. exports.players:getCharacterID( other ) ) then
								outputChatBox( "(( You set " .. getPlayerName( other ):gsub( "_", " " ) .. " to " .. factions[ faction ].ranks[ rank ] .. " of " .. factions[ faction ].name .. ". ))", player, 0, 255, 153 )
							else
								outputChatBox( "MySQL-Error.", player, 255, 0, 0 )
							end
						else
							outputChatBox( "This faction does not have " .. rank .. " ranks.", player, 255, 0, 0 )
						end
					else
						outputChatBox( "Player is not in that faction.", player, 255, 0, 0 )
					end
				end
			else
				outputChatBox( "This faction does not exist.", player, 255, 0, 0 )
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [player] [faction] [rank]", player, 255, 255, 255 )
		end
	end,
	true
)


--[[function fixUserIDConGroupID ()
	local sqlF = exports.sql:query_assoc("SELECT * FROM `character_to_factions`")
	for k, v in ipairs(sqlF) do
		local sql2 = exports.sql:query_assoc_single("SELECT `userID` FROM `characters` WHERE `characterID` = "..tonumber(v.characterID))
		if sql2 then
			local sql3 = exports.sql:query_assoc_single("SELECT `groupID` FROM `factions` WHERE `factionID` = "..tonumber(v.factionID))
			if sql3 then
				local sql4 = exports.sql:query_assoc_single("SELECT * FROM wcf1_user_to_groups WHERE userID = "..tonumber(sql2.userID).. " AND groupID = "..tonumber(sql3.groupID))
				if not sql4 then
					exports.sql:query_free( "INSERT INTO wcf1_user_to_groups (userID, groupID) VALUES (" .. tonumber(sql2.userID) .. ", " .. tonumber(sql3.groupID) .. ")" )
				end
			else
			outputDebugString("ATENCIÓN: cID "..tostring(v.characterID).." fID "..tostring(v.factionID))
			end
		else
			outputDebugString(tostring(v.characterID))
		end
	end
end
addCommandHandler("fixgu", fixUserIDConGroupID)]]

-- A veces se bugea con el addPedClothes revisar (es un bug leve no tiene mucha prioridad)

-- =====================================================================
-- 🔥 BACKUP UNIFICADO DE SKIN/ROPA CIVIL (compatible con crp_custom / crp_clotheshop / uniformes)
--   El comando /ropatrabajo cambiaba la skin con setElementModel directo, lo
--   que pisaba el backup `oldClothes`/`oldModel` que dejan los demás sistemas.
--   Ahora antes de cambiar modelo guardamos snapshot SOLO si no había uno
--   activo (no pisa backup de uniforme / clotheshop).
-- =====================================================================
local function ropaTrabajoSnapshotCivilSiHaceFalta(player)
	if not isElement(player) then return end
	if getElementData(player, "oldModel", false) then
		return -- ya hay backup vivo (uniforme o clotheshop), no sobreescribimos
	end
	local civilSkin = tonumber(getElementModel(player)) or 0
	local civilJson = "{}"
	local cc = getResourceFromName("crp_custom")
	if cc and getResourceState(cc) == "running" and exports.crp_custom and exports.crp_custom.getClothes then
		local ok, t = pcall(function() return exports.crp_custom:getClothes(player) end)
		if ok and type(t) == "table" then
			civilJson = toJSON(t)
		end
	end
	setElementData(player, "oldModel", civilSkin, false)
	setElementData(player, "oldClothes", civilJson, false)
	setElementData(player, "clotheshop:civilSkin", civilSkin, false)
	setElementData(player, "clotheshop:civilRoupasJSON", civilJson, false)
end

-- 🔥 Helpers de cabello: usan el flujo oficial de crp_barber (`/remover` y
--   `/poner`) vía sus exports. hideHair captura snapshot server-side y aplica
--   default; showHair restaura desde ese snapshot. Llamarlo en
--   /ropatrabajo, /ropatortura y /qrt da una experiencia consistente con
--   /uniformes (sin cabello con uniforme, cabello civil al quitárselo).
local function ropaTrabajoOcultarCabello(player)
	local cb = getResourceFromName("crp_barber")
	if cb and getResourceState(cb) == "running"
		and exports.crp_barber and exports.crp_barber.hideHair then
		pcall(function() exports.crp_barber:hideHair(player) end)
	end
end

local function ropaTrabajoRestaurarCabello(player)
	local cb = getResourceFromName("crp_barber")
	if cb and getResourceState(cb) == "running"
		and exports.crp_barber and exports.crp_barber.showHair then
		pcall(function() exports.crp_barber:showHair(player) end)
	end
end

-- Skins que crp_custom trata como "uniforme especial" (su switchModel
-- las aplica como uniforme en vez de restaurar civil). NUNCA llamar a
-- switchModel pasándolas como destino.
local QRT_UNIFORM_RESERVED = { [50] = true, [21] = true, [14] = true, [16] = true, [23] = true }

local function ropaTrabajoRestaurarCivil(player, fallbackSkinDB)
	if not isElement(player) then return false end
	local backupSkin = tonumber(getElementData(player, "oldModel", false))
	local cc = getResourceFromName("crp_custom")

	-- 1) Intento principal: crp_custom:switchModel con la skin guardada.
	--    Solo si la skin destino NO está en la lista reservada (50/21/14/16/23).
	local restored = false
	if backupSkin and backupSkin > 0 and not QRT_UNIFORM_RESERVED[backupSkin]
		and cc and getResourceState(cc) == "running"
		and exports.crp_custom and exports.crp_custom.switchModel
	then
		local ok = pcall(function() exports.crp_custom:switchModel(player, backupSkin) end)
		if ok then
			restored = true
		end
	end

	-- 2) Fallback de modelo: si no restauró o quedó con el modelo anterior,
	--    aplicar la skin manualmente (backupSkin > characters.skin > 0)
	--    saneando para que nunca sea una skin reservada.
	if not restored then
		local target = backupSkin
		if not target or target <= 0 or QRT_UNIFORM_RESERVED[target] then
			target = tonumber(fallbackSkinDB) or 0
			if QRT_UNIFORM_RESERVED[target] then target = 0 end
		end
		if getElementModel(player) ~= target then
			setElementModel(player, target)
		end
		-- Estos fueron seteados por el snapshot; al fallar el restore los limpiamos
		-- a mano para no dejar el estado a medias.
		setElementData(player, "oldClothes", false)
		setElementData(player, "oldModel", false, false)
	end

	-- 3) Refrescar ropa civil desde la BD: dispara el evento que crp_custom
	--    usa internamente para cargar `crp_custom_clothes` y aplicar visualmente
	--    los slots (braco/peito/cabelo/etc). Esto arregla el caso donde el
	--    snapshot `oldClothes` estaba vacío o desactualizado y switchModel
	--    dejó al jugador sin ropa visual.
	--
	--    OJO: `loadClothesNUMIDIA` internamente puede llamar a
	--    `setElementModel(player, crp_custom_players.skin)`, lo que podría
	--    revertirnos a una skin antigua. Por eso preservamos el modelo
	--    actual y, si cambió, lo restauramos.
	if cc and getResourceState(cc) == "running" then
		local skinPreRefresh = tonumber(getElementModel(player))
		pcall(function() triggerEvent("loadClothesNUMIDIA", player) end)
		if isElement(player) and skinPreRefresh and tonumber(getElementModel(player)) ~= skinPreRefresh then
			setElementModel(player, skinPreRefresh)
		end
	end

	-- 4) Limpiar espejos de clotheshop si quedaron.
	if getElementData(player, "clotheshop:civilSkin") then
		removeElementData(player, "clotheshop:civilSkin")
	end
	if getElementData(player, "clotheshop:civilRoupasJSON") then
		removeElementData(player, "clotheshop:civilRoupasJSON")
	end

	return restored
end

function darRopaTrabajo (player, cmd, tip)
	if isElementInWater(player) then outputChatBox("No puedes usar este comando en el agua.", player, 255, 0, 0) return end
	local tipo = tonumber(tip)
	local s = exports.sql:query_assoc_single("SELECT genero, color FROM characters WHERE characterID = "..exports.players:getCharacterID(player))
	-- Snapshot civil ANTES de cambiar el modelo (no pisa backup de uniformes/clotheshop)
	ropaTrabajoSnapshotCivilSiHaceFalta(player)
	-- 🔥 Ocultar cabello: equivale a /remover. Captura snapshot server-side
	--   del cabello custom para que /qrt lo restaure con showHair.
	ropaTrabajoOcultarCabello(player)
	if isPlayerInFaction(player, 1) then --IDS: 265, 266, 267, 280-288
		if tonumber(s.genero) == 2 then
			if not tip then
				outputChatBox("Tienes varios uniformes a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Uniforme Agente Negra", player, 255, 255, 255)
				outputChatBox("[2] Uniforme Agente Blanco", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 10)
			elseif tipo == 2 then
				setElementModel(player, 9)
			end
		else
			if not tip then 
				outputChatBox("Tienes varios uniformes a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Uniforme Aplicado a Ropa del PJ. (solo color negro)", player, 255, 255, 255)
				outputChatBox("[2] Agente Negro (Tenpenny)", player, 255, 255, 255)
				outputChatBox("[3] Traje Buzo (Agua)", player, 255, 255, 255)
				--outputChatBox("[3] Agente Blanco (Pulaski)", player, 255, 255, 255)
				--outputChatBox("[4] Agente Latino (Jimmy)", player, 255, 255, 255)
				outputChatBox("[5] Uniforme 1 (Sin Bigote)", player, 255, 255, 255)
				outputChatBox("[6] Uniforme 2 (Con Bigote)", player, 255, 255, 255)
				outputChatBox("[7] Uniforme 3 (Alto Cargo)", player, 255, 255, 255)
				outputChatBox("[8] Uniforme Motorista", player, 255, 255, 255)
				outputChatBox("[9] Uniforme S.W.A.T", player, 255, 255, 255)
				outputChatBox("[10] Uniforme 4 (Alto Cargo 2)", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 0)
				addPedClothes(player, "policetr", "policetr", 17)
			elseif tipo == 2 then
				setElementModel(player, 265)
			elseif tipo == 3 then
				setElementModel(player, 279)
				--setElementModel(player, 266)
			elseif tipo == 4 then
				--setElementModel(player, 267)
			elseif tipo == 5 then
				setElementModel(player, 280)
			elseif tipo == 6 then
				setElementModel(player, 281)
			elseif tipo == 7 then
				setElementModel(player, 282)
			elseif tipo == 8 then
				setElementModel(player, 284)  
			elseif tipo == 9 then
				setElementModel(player, 285)
			elseif tipo == 10 then
				setElementModel(player, 283)
			else
				outputChatBox("¡Tipo incorrecto! Usa /ropatrabajo para ver los tipos disponibles.", player, 255, 0, 0)
				return
			end
		end
	elseif isPlayerInFaction(player, 2) then -- IDS: 274 a 279
		if tonumber(s.genero) == 2 then
			if not tip then 
	 			outputChatBox("Tienes varios uniformes a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Doctora.", player, 255, 255, 255)
				outputChatBox("[2] Uniforme Bombero (Tierra)", player, 255, 255, 255)
				outputChatBox("[3] Uniforme Bombero (Agua)", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 278)
			elseif tipo == 2 then
				setElementModel(player, 277)
			elseif tipo == 3 then
				setElementModel(player, 279)
			else
				outputChatBox("¡Tipo incorrecto! Usa /ropatrabajo para ver los tipos disponibles.", player, 255, 0, 0)
				return
			end
		else
			if not tip then 
	 			outputChatBox("Tienes varios uniformes a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Uniforme Aplicado a Ropa del PJ. (solo color negro)", player, 255, 255, 255)
				outputChatBox("[2] Doctor Negro (Camisa Blanca)", player, 255, 255, 255)
				outputChatBox("[3] Doctor Latino (Camisa Azul)", player, 255, 255, 255)
				outputChatBox("[4] Doctor Blanco (Camisa Verde)", player, 255, 255, 255)
				outputChatBox("[5] Uniforme Bombero (Tierra)", player, 255, 255, 255)
				outputChatBox("[6] Uniforme Bombero (Agua)", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 0)
				addPedClothes(player, "medictr", "medictr", 17)
			elseif tipo == 2 then
				setElementModel(player, 274)
			elseif tipo == 3 then
				setElementModel(player, 275)
			elseif tipo == 4 then
				setElementModel(player, 276)
			elseif tipo == 5 then
				setElementModel(player, 277)
			elseif tipo == 6 then
				setElementModel(player, 279)
			else
				outputChatBox("¡Tipo incorrecto! Usa /ropatrabajo para ver los tipos disponibles.", player, 255, 0, 0)
				return
			end
		end 
	elseif isPlayerInFaction(player, 3) then -- IDS: 305, 309, 268, 50
		if tonumber(s.genero) == 2 then
			setElementModel(player, 69)
		else
			if not tip then 
	 			outputChatBox("Tienes varios monos de trabajo a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Mono Aplicado a Ropa del PJ. (solo color negro)", player, 255, 255, 255)
				outputChatBox("[2] Mono Mecánico (Latino)", player, 255, 255, 255)
				--outputChatBox("[3] Mono Mecánico (Rubio)", player, 255, 255, 255)
				outputChatBox("[4] Mono Mecánico (Gorro USA)", player, 255, 255, 255)
				outputChatBox("[5] Mono Mecánico (Anciano)", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 0)
				addPedClothes(player, "garageleg", "garagetr", 17)
			elseif tipo == 2 then
				setElementModel(player, 50)
			elseif tipo == 3 then
				--setElementModel(player, 268)
			elseif tipo == 4 then
				setElementModel(player, 305)
			elseif tipo == 5 then
				setElementModel(player, 309)
			else
				outputChatBox("¡Tipo incorrecto! Usa /ropatrabajo para ver los tipos disponibles.", player, 255, 0, 0)
				return
			end
		end
	elseif isPlayerInFaction(player, 5) then -- IDS: 185, 186, 187, 147, 163 - 166, 227, 228
		if tonumber(s.genero) == 2 then -- 76, 141, 148, 150, 219
			if not tip then 
	 			outputChatBox("Tienes varios trajes a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Trajeada USA 1.", player, 255, 255, 255)
				outputChatBox("[2] Trajeada USA 2", player, 255, 255, 255)
				outputChatBox("[3] Trajeada Japonesa 1", player, 255, 255, 255)
				outputChatBox("[4] Trajeada Japonesa 2", player, 255, 255, 255)
				outputChatBox("[5] Trajeada Japonesa 3", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 76)
			elseif tipo == 2 then
				setElementModel(player, 219)
			elseif tipo == 3 then
				setElementModel(player, 141)
			elseif tipo == 4 then
				setElementModel(player, 148)
			elseif tipo == 5 then
				setElementModel(player, 150)
			else
				outputChatBox("¡Tipo incorrecto! Usa /ropatrabajo para ver los tipos disponibles.", player, 255, 0, 0)
				return
			end
		else
			if not tip then 
	 			outputChatBox("Tienes varios trajes a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Traje aplicado a Ropa del PJ (solo color negro).", player, 255, 255, 255)
				outputChatBox("[2] Camisa rayas moradas", player, 255, 255, 255)
				outputChatBox("[3] Trajeado Japonés 1", player, 255, 255, 255)
				outputChatBox("[4] Trajeado Japonés 2", player, 255, 255, 255)
				outputChatBox("[5] Trajeado Japonés 3", player, 255, 255, 255)
				outputChatBox("[6] Trajeado Japonés 4", player, 255, 255, 255)
				outputChatBox("[7] Trajeado Blanco", player, 255, 255, 255)
				outputChatBox("[8] Seguridad 1", player, 255, 255, 255)
				outputChatBox("[9] Seguridad 2", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 0)
				addPedClothes(player, "pimptr", "pimptr", 17)
			elseif tipo == 2 then
				setElementModel(player, 185)
			elseif tipo == 3 then
				setElementModel(player, 186)
			elseif tipo == 4 then
				setElementModel(player, 187)
			elseif tipo == 5 then
				setElementModel(player, 227)
			elseif tipo == 6 then
				setElementModel(player, 228)
			elseif tipo == 7 then
				setElementModel(player, 147)
			elseif tipo == 8 then
				if tonumber(s.color) == 1 then -- Blanco
					setElementModel(player, 164)
				else
					setElementModel(player, 163)
				end
			elseif tipo == 9 then
				if tonumber(s.color) == 1 then -- Blanco
					setElementModel(player, 165)
				else
					setElementModel(player, 166)
				end
			else
				outputChatBox("¡Tipo incorrecto! Usa /ropatrabajo para ver los tipos disponibles.", player, 255, 0, 0)
				return
			end
		end
	elseif isPlayerInFaction(player, 7) then -- IDS: 27, 260, 16, 53, 218
		if tonumber(s.genero) == 2 then -- Mujer 53, 218
			if not tip then 
	 			outputChatBox("Tienes varios trajes a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Mujer Blanca.", player, 255, 255, 255)
				outputChatBox("[2] Mujer Negra", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 53)
			elseif tipo == 2 then
				setElementModel(player, 218)
			else
				outputChatBox("¡Tipo incorrecto! Usa /ropatrabajo para ver los tipos disponibles.", player, 255, 0, 0)
				return
			end
		else
			if not tip then 
	 			outputChatBox("Tienes varios trajes a tu disposición. Elige uno con /ropatrabajo [número]", player, 0, 255, 0)
				outputChatBox("[1] Hombre Negro", player, 255, 255, 255)
				outputChatBox("[2] Hombre Negro con Orejeras", player, 255, 255, 255)
				outputChatBox("[3] Hombre Blanco", player, 255, 255, 255)
				return
			elseif tipo == 1 then
				setElementModel(player, 260)
			elseif tipo == 2 then
				setElementModel(player, 16)
			elseif tipo == 3 then
				setElementModel(player, 27)
			else
				outputChatBox("¡Tipo incorrecto! Usa /ropatrabajo para ver los tipos disponibles.", player, 255, 0, 0)
				return
			end
		end		
	else
		outputChatBox("Tu facción no tiene ninguna ropa de trabajo asignada.", player, 255, 0, 0)
		outputChatBox("Si eres líder o dueño de facción, puedes solicitarlo en el CAU.", player, 255, 255, 255)
		return
	end
	if tonumber(s.genero) == 1 and tonumber(s.color) == 1 and getElementModel(player) == 0 then
		triggerClientEvent("onSolicitarRopaBlanco", player)
	end
	exports.chat:me(player, "se pone su ropa de trabajo.")
	outputChatBox("Usa /qrt para quitarte la ropa de trabajo.", player, 0, 255, 0)
end
addCommandHandler("ropatrabajo", darRopaTrabajo)

function toggleRopaTortura (player, cmd, tipo)
	if isElementInWater(player) then outputChatBox("No puedes usar este comando en el agua.", player, 255, 0, 0) return end
	local s = exports.sql:query_assoc_single("SELECT genero, color FROM characters WHERE characterID = "..exports.players:getCharacterID(player))
	-- Snapshot civil antes de cambiar el modelo (compat. con crp_custom/uniformes/clotheshop)
	ropaTrabajoSnapshotCivilSiHaceFalta(player)
	-- 🔥 Ocultar cabello (equivale a /remover). Se restaurará con /qrt.
	ropaTrabajoOcultarCabello(player)
	if tostring(tipo) == "1" then
		if tonumber(s.genero) == 2 then
			setElementModel(player, 178)
		else
			setElementModel(player, 0)
			addPedClothes(player, "gimpleg", "gimpleg", 17)
		end
		outputChatBox("Usa /qrt para quitártelo.", player, 255, 0, 0)
	elseif tostring(tipo) == "2" then
		if tonumber(s.genero) == 2 then
			setElementModel(player, 257)
		else
			setElementModel(player, 0)
			addPedClothes(player, "balaclava", "balaclava", 17)
		end
		outputChatBox("Usa /qrt para quitártelo.", player, 255, 0, 0)
	else
		outputChatBox("Sintaxis: /ropatortura [tipo, 1 o 2]", player, 255, 255, 255)
	end
	if tonumber(s.genero) == 1 and tonumber(s.color) == 1 then
		triggerClientEvent("onSolicitarRopaBlanco", player)
	end
end
addCommandHandler("ropatortura", toggleRopaTortura)	

function quitarRopaTrabajo (player)  --PARCHE YA PARA SOPORTAR SI TENIA SKIN O USABA EL SISTEMA DE ROPA
	if isElementInWater(player) then outputChatBox("No puedes usar este comando en el agua.", player, 255, 0, 0) return end
	local s = exports.sql:query_assoc_single("SELECT genero, color, musculatura, gordura, skin FROM characters WHERE characterID = "..exports.players:getCharacterID(player))
	removePedClothes(player, 17)
	exports.chat:me(player, "se quita su ropa de trabajo.")

	-- =====================================================================
	-- 🔥 RESTAURACIÓN UNIFICADA
	--   Prioridad: oldModel/oldClothes (backup vivo de uniformes/clotheshop/qrt) > characters.skin > 0
	--   Si hay backup, llama a crp_custom:switchModel para restaurar ropa civil.
	-- =====================================================================
	local backupSkin = tonumber(getElementData(player, "oldModel", false))
	local fallbackSkin = tonumber(s and s.skin) or 0
	local usedUnified = ropaTrabajoRestaurarCivil(player, fallbackSkin)

	-- 🔥 Restaurar cabello: equivale a /poner. Si /ropatrabajo o /ropatortura
	--   habían llamado a hideHair, esto reaplica el cabello custom previo.
	--   Pequeño delay para vencer el setTimer de 200ms de crp_barber que
	--   recrea el objeto tras el setElementModel/switchModel anterior.
	setTimer(function(plr)
		if isElement(plr) then ropaTrabajoRestaurarCabello(plr) end
	end, 350, 1, player)

	-- Si NO había backup, comportamiento legacy completo (stats + ropa blanca)
	if not usedUnified and (not backupSkin or backupSkin <= 0) then
		if fallbackSkin == 0 then
			if tonumber(s.genero) == 1 and tonumber(s.color) == 1 then
				triggerClientEvent("onSolicitarRopaBlanco", player)
			end
			setPedStat(player, 23, tostring(s.musculatura))
			setPedStat(player, 21, tostring(s.gordura))
		end
	end
end
addCommandHandler("qrt", quitarRopaTrabajo)

addEvent("faction:setMemberRights", true)
addEventHandler("faction:setMemberRights", root,
    function(faction, name, level)
        if source == client and faction == factions[faction].factionID and p[source].rfactions[faction] and (getElementData(client, "account:gmduty") or p[source].rfactions[faction].leader >= 1) then
            local player = getPlayerFromName(name:gsub(" ", "_"))
            if player ~= source or getElementData(client, "account:gmduty") then
                if player and p[player] and not p[player].rfactions[faction] then
                    return
                end
                
                local user = exports.sql:query_assoc_single("SELECT userID FROM characters WHERE characterName = '%s'", tostring(name))
                if exports.sql:query_free("UPDATE character_to_factions SET factionLeader = " .. tonumber(level) .. " WHERE factionID = " .. faction .. " AND characterID = (SELECT characterID FROM characters WHERE characterName = '"..tostring(name).."')") then
                    local roleName = "Miembro"
                    if level == 1 then roleName = "Lider"
                    elseif level == 2 then roleName = "Directivo" end
                    
                    sendMessageToFaction(faction, "(( " .. factions[faction].tag .. " - " .. getPlayerName(source):gsub("_", " ") .. " establecio a " .. name .. " como " .. roleName .. ". ))", 255, 127, 0)
                    exports.GMCore:actualizarPermisosEnForo(user.userID)
                    
                    if player then
                        p[player].rfactions[faction].leader = level
                    end
                end
            end
        end
    end
)



local function resolvePlayerFactionArg(player, idxOrId)
	idxOrId = tonumber(idxOrId)
	if not idxOrId then
		return nil, nil
	end
	local facciones = getPlayerFactions(player)
	if not facciones or type(facciones) ~= "table" or #facciones == 0 then
		return nil, nil
	end
	-- 1) índice de la lista del jugador (/retirarp 1000 1)
	if facciones[idxOrId] then
		return tonumber(facciones[idxOrId]), facciones
	end
	-- 2) factionID directo si pertenece (/retirarp 1000 19)
	for _, fid in ipairs(facciones) do
		if tonumber(fid) == idxOrId then
			return idxOrId, facciones
		end
	end
	return nil, facciones
end

addCommandHandler("retirarp", function(player, cmd, cantidad, idx)
    if not isElement(player) then return end

    if not exports.players:isLoggedIn(player) then
        outputChatBox("❌ Debes estar logueado.", player, 255, 0, 0)
        return
    end

    cantidad = tonumber(cantidad)
    if not cantidad or cantidad <= 0 then
        outputChatBox("Uso: /retirarp [cantidad] [#índice o factionID]", player, 255, 255, 255)
        return
    end

    if not tonumber(idx) then
        outputChatBox("Uso: /retirarp [cantidad] [#índice o factionID]", player, 255, 180, 0)
        return
    end

    local faccionID, facciones = resolvePlayerFactionArg(player, idx)
    if not facciones or #facciones == 0 then
        exports["crp_notify"]:AddInfo(player, "Información", "No perteneces a ninguna facción.")
        return
    end
    if not faccionID then
        outputChatBox("❌ No perteneces a esa facción / índice inválido. Usa el # de /facciones o el ID (ej. 19).", player, 255, 50, 50)
        return
    end

    local faccionesPermitidas = {
        [19] = true,
        [52] = true,
    }

    if not faccionesPermitidas[faccionID] then
        outputChatBox("❌ Esta facción (ID "..faccionID..") no está autorizada para retirar presupuesto.", player, 255, 0, 0)
        return
    end

    local userID = exports.players:getUserID(player)
    if not userID then return end

    if not isFactionOwner2(userID, faccionID) then
        outputChatBox("❌ Solo los directivos pueden retirar presupuesto de esta facción.", player, 255, 0, 0)
        return
    end

    -- Siempre leer de BD para no fallar con cache viejo
    local presupuesto = refreshFactionPresupuesto(faccionID)
    if presupuesto < cantidad then
        outputChatBox(
            "❌ Presupuesto insuficiente. Caja: $" .. tostring(presupuesto) .. " | Pedido: $" .. tostring(cantidad),
            player, 255, 0, 0
        )
        return
    end

    if not takeFactionPresupuesto(faccionID, cantidad) then
        outputChatBox("❌ No se pudo descontar el presupuesto. Inténtalo de nuevo.", player, 255, 0, 0)
        return
    end
    exports.players:giveMoney(player, cantidad)

    outputChatBox(
        " Has retirado $"..cantidad.." del presupuesto de la facción "..faccionID..". Caja restante: $"..tostring(getFactionPresupuesto(faccionID))..".",
        player, 0, 255, 0
    )
end)

addCommandHandler("depositarp", function(player, cmd, cantidad, idx)
    if not isElement(player) then return end

    if not exports.players:isLoggedIn(player) then
        outputChatBox("❌ Debes estar logueado.", player, 255, 0, 0)
        return
    end

    cantidad = tonumber(cantidad)
    if not cantidad or cantidad <= 0 then
        outputChatBox("Uso: /depositarp [cantidad] [#índice o factionID]", player, 255, 255, 255)
        return
    end

    if not tonumber(idx) then
        outputChatBox("Uso: /depositarp [cantidad] [#índice o factionID]", player, 255, 180, 0)
        return
    end

    local faccionID, facciones = resolvePlayerFactionArg(player, idx)
    if not facciones or #facciones == 0 then
        exports["crp_notify"]:AddInfo(player, "Información", "No perteneces a ninguna facción.")
        return
    end
    if not faccionID then
        outputChatBox("❌ No perteneces a esa facción / índice inválido.", player, 255, 50, 50)
        return
    end

    local faccionesPermitidas = {
        [52] = true,
        [19] = true,
        [55] = true,
        [5]  = true,
		[3]  = true,
    }

    if not faccionesPermitidas[faccionID] then
        outputChatBox("❌ Esta facción no está autorizada para depositar presupuesto.", player, 255, 0, 0)
        return
    end

    local userID = exports.players:getUserID(player)
    if not userID then return end

    if not isFactionOwner2(userID, faccionID) then
        outputChatBox("❌ Solo los directivos pueden depositar presupuesto en esta facción.", player, 255, 0, 0)
        return
    end

    if not exports.players:takeMoney(player, cantidad) then
        outputChatBox("❌ No tienes suficiente dinero para depositar.", player, 255, 0, 0)
        return
    end

    if not giveFactionPresupuesto(faccionID, cantidad) then
        exports.players:giveMoney(player, cantidad)
        outputChatBox("❌ No se pudo depositar. Se te devolvió el dinero.", player, 255, 0, 0)
        return
    end

    outputChatBox(
        " Has depositado $"..cantidad.." al presupuesto de la facción "..faccionID..".",
        player, 0, 255, 0
    )
end)

