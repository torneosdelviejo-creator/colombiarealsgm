--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
Copyright (c) 2018 DownTown Roleplay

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

local localPlayer = getLocalPlayer( )
local loggedIn = false
local screenX, screenY = guiGetScreenSize( )
local characters = false
local languages = false
local localIP = nil
setFarClipDistance(6000)

local function isKidnapBlockingCharSwitch()
	return getElementData(localPlayer, "crp_tomarehen:isHostage") == true
		or getElementData(localPlayer, "crp_tomarehen:isKidnapper") == true
end

local function warnRoleplayEvasion()
	outputChatBox("¡Te recordamos que NO puedes evadir rol!", 255, 0, 0)
	triggerServerEvent(
		"onMensajeStaff",
		localPlayer,
		"¡ALERTA URGENTE! POSIBLE EVASIÓN DE ROL DE ["
			.. tostring(getElementData(localPlayer, "playerid"))
			.. "] "
			.. getPlayerName(localPlayer):gsub("_", " ")
			.. "!",
		255,
		0,
		0
	)
end

addEvent( getResourceName( resource ) .. ":spawnscreen", true )
addEventHandler( getResourceName( resource ) .. ":spawnscreen", localPlayer,
	function( )
		setTimer(
			function( )
				if not characters then
					setFarClipDistance(2500)
					triggerServerEvent("onRequestLoginPanel",getLocalPlayer())
				end
			end, 300, 1
		)
		
		fadeCamera( true, 1 )
		showChat( false )
		setPlayerHudComponentVisible( "radar", false )
		setPlayerHudComponentVisible( "area_name", false )
		loggedIn = false
		characters = false
	end
)

addEventHandler( "onClientResourceStart", getResourceRootElement( ),
	function( )
		setPlayerHudComponentVisible( "area_name", false )
		-- Ocultar chat hasta que el jugador seleccione un personaje
		showChat( false )
	end
)
--

--addCommandHandler("changechar",
	--function()
		-- Prevent character selector if not logged in or dead/tazed/accident
		--if loggedIn then
			--if isKidnapBlockingCharSwitch() or getElementData(getLocalPlayer(), "muerto") == true or getElementData(getLocalPlayer(), "tazed") == true or getElementData(getLocalPlayer(), "accidente") == true then
				--warnRoleplayEvasion()
				--return
			--end
			-- Intentar abrir el selector visual, si no existe usar el sistema clásico gui
			--if exports["selector"] and exports["selector"].openCharacterSelector then
				--exports["selector"].openCharacterSelector()
			--elseif exports["gui"] and exports["gui"].show then
				--outputChatBox("Usando sistema clásico de selección de personaje.", 255, 255, 0)
				--exports.gui:show('characters', true, true, true)
			--else
				--outputChatBox("Selector de personaje no disponible.", 255, 50, 50)
			--end
		--end
	--end
--)
--bindKey("pause", "down", "changechar")

function selectCharacter( id, name )
	if loggedIn and (isKidnapBlockingCharSwitch() or getElementData(getLocalPlayer(), "muerto") == true or getElementData(getLocalPlayer(), "tazed") == true or getElementData(getLocalPlayer(), "accidente") == true) then 
		warnRoleplayEvasion()
		return
	end
	if id == -1 then
		-- new character
		if exports["gui"] and exports["gui"].show then
			exports.gui:show('create_character', true)
		else
			outputChatBox("No se puede crear personaje: sistema gui no disponible.", 255, 50, 50)
		end
	elseif id == -2 then
		-- logout
		if exports["gui"] and exports["gui"].hide then
			exports.gui:hide()
		end
		triggerServerEvent(getResourceName(resource) .. ":logout", localPlayer)
	elseif id == -3 then
		-- PJ Ckeado
		showChat(true)
		outputChatBox("Este PJ está bloqueado por un CK. Acude a foro para más información.", 255, 0, 0)
	elseif loggedIn and name == getPlayerName(localPlayer):gsub("_", " ") then
		if exports["gui"] and exports["gui"].hide then
			exports.gui:hide()
		end
	else
		if exports["gui"] and exports["gui"].hide then
			exports.gui:hide()
		end
		triggerServerEvent(getResourceName(resource) .. ":spawn", localPlayer, id)
	end
end

addEvent( getResourceName( resource ) .. ":characters", true )
addEventHandler( getResourceName( resource ) .. ":characters", localPlayer,
	function( chars, spawn, token, ip )
		triggerEvent("onDestroyLoginPanel", localPlayer)
		characters = chars
		if exports["gui"] and exports["gui"].updateCharacters then
			exports.gui:updateCharacters(chars)
		end
		isSpawnScreen = spawn
		if isSpawnScreen then
			if exports["selector"] and exports["selector"].openCharacterSelector then
				exports["selector"].openCharacterSelector()
			elseif exports["gui"] and exports["gui"].show then
				exports.gui:show('characters', true, true, true)
			end
			showChat( false )
			setPlayerHudComponentVisible( "radar", false )
			setPlayerHudComponentVisible( "area_name", false )
			loggedIn = false
		end
	end
)

addEventHandler( "onClientResourceStart", root,
	function( res )
		if getResourceName( res ) == "players" then
			setTimer(
				function( )
					if characters then
						if exports["gui"] and exports["gui"].updateCharacters then
							exports.gui:updateCharacters(characters)
						end
						if not loggedIn then
							exports.gui:show( 'characters', true, true, true )
						end
					else
						triggerServerEvent("onRequestLoginPanel",getLocalPlayer())
					end
					
					if languages then
						if exports["gui"] and exports["gui"].updateLanguages then
							exports.gui:updateLanguages(languages)
						end
					end
				end,
				150,
				1
			)             
		end
	end
)

addEventHandler( "onClientResourceStop", root,
	function( res )
		exports[ getResourceName( res ) ] = nil
	end
)

addEvent( getResourceName( resource ) .. ":onSpawn", true )
addEventHandler( getResourceName( resource ) .. ":onSpawn", localPlayer,
	function( langs )
		exports.gui:hide( )
		showChat( true )
		local radarHudPro = getResourceFromName("RadarHudPro")
		if radarHudPro and getResourceState(radarHudPro) == "running" then
			setPlayerHudComponentVisible("radar", false)
			setTimer(function()
				triggerEvent("RadarHudPro:loadUserSettings", localPlayer)
			end, 400, 1)
		else
			setPlayerHudComponentVisible("radar", true)
		end
		loggedIn = true
		setElementData(localPlayer, "hud", true)
		exports.gui:updateCharacters( characters )
		languages = langs
		if exports["gui"] and exports["gui"].updateLanguages then
			exports.gui:updateLanguages(languages)
		end
		
		outputChatBox( "Ahora estás jugando como " .. getPlayerName( localPlayer ):gsub( "_", " " ) .. ".", 0, 255, 0 )
		setFarClipDistance(1500)
		triggerEvent("onMostrarPuntosCardinales", localPlayer)
		setElementAlpha(localPlayer, 127)
		setTimer(setElementAlpha, 4000, 1, localPlayer, 255)
		
	end
)

addEvent( getResourceName( resource ) .. ":languages", true )
addEventHandler( getResourceName( resource ) .. ":languages", localPlayer,
	function( langs )
		languages = langs
		exports.gui:updateLanguages( languages )
	end
)

function isLoggedIn( )
	return loggedIn
end

addEvent( "updateCharacterName", true )
addEventHandler( "updateCharacterName", localPlayer,
	function( id, name )
		if characters then
			for key, value in ipairs( characters ) do
				if value.characterID == id then
					characters[key].characterName = name
					if exports["gui"] and exports["gui"].updateCharacters then
						exports.gui:updateCharacters(characters)
					end
					return
				end
			end
		end
	end
)

