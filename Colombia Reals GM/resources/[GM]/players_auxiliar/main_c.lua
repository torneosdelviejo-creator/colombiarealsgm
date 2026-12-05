--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
Copyright (c) 2017 DownTown Roleplay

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

engineSetAsynchronousLoading( true, true )
setWorldSoundEnabled(5, false)

local function onDuckedLookAt( _, _, _, _, x, y, z )
	if isPedDucked( localPlayer ) then
		setPedLookAt( localPlayer, x, y, z )
	end
end

addEventHandler( "onClientCursorMove", localPlayer, onDuckedLookAt )

local fuente = dxCreateFont ( "Oswald-Regular.ttf", 8 )
local barras = true
local yo = true
local sX, sY = guiGetScreenSize ()
local barrasData = {x = sX - 165, y = sY/2 - 50, w = 154, h = 61, state = 1, list = {{"Sed", color = tocolor(255, 75, 75, 255)}, {"Cansancio", color = tocolor(75, 255, 75, 255)}, {"Hambre", color = tocolor(75, 75, 255, 255)}, {"Musculatura", color = tocolor(198, 216, 2, 255)}, {"Gordura", color = tocolor(216, 155, 2, 255)}}}
local oY, oX = 0.68, 0.057
font2 = 'default-bold'

local function updateHungerThirstDamage()
	if not exports.players:isLoggedIn() then
		return
	end

	if getElementData( localPlayer, "desmayoPorHambre" ) == true then
		return
	end

	local hambre = math.max( 0, math.floor( getElementData( localPlayer, "hambre" ) or 0 ) )
	local sed = math.max( 0, math.floor( getElementData( localPlayer, "sed" ) or 0 ) )

	-- No matar: el servidor manda a Pizza con desmayoPorHambre. Solo avisar con daño leve.
	if hambre <= 0 or sed <= 0 then
		local hp = getElementHealth( localPlayer )
		if hp > 15 then
			setElementHealth( localPlayer, math.max( 15, hp - 1 ) )
		end
	end
end

setTimer( updateHungerThirstDamage, 1000, 0 )

addEvent( "desmayoPorHambre:empezarSecuencia", true )
addEventHandler( "desmayoPorHambre:empezarSecuencia", root, function()
	if source ~= localPlayer then
		return
	end
	setElementVelocity( localPlayer, 0, 0, 0 )
	setPedAnimation( localPlayer, "crack", "crckidle4", -1, true, false, false, true )
end )

function toggleHUDSec()
	barrasData.state = barrasData.state == 1 and 2 or 1
	if yo == true then yo = false else yo = true end
end
addCommandHandler("hud",toggleHUDSec)

function handleMinimize()
	createTrayNotification("Colombia Reals RolePlay: ¡Por favor, no tardes en volver! Te recordamos que estar A.F.K. puede ser sancionable.")
	setElementData(getLocalPlayer(), "minpa", true)
end
addEventHandler("onClientMinimize", root, handleMinimize)

function handleRestore()
	setElementData(getLocalPlayer(), "minpa", false)
end
addEventHandler("onClientRestore", root, handleRestore)

function sendNotificationPC (text)
	if text then
		createTrayNotification(tostring(text))
	end
end
addEvent("onSendNotification", true)
addEventHandler("onSendNotification", getRootElement(), sendNotificationPC)

addEventHandler( "onClientPlayerNetworkStatus", root,
	function( status, ticks )
		if status == 1 then
			if ticks > 3000 then
				outputChatBox("Hemos detectado un problema en tu conexión. Por favor, revísala o reconecta con el comando /reconnect", 255, 0, 0)
			end
		end
	end
)

--Mostrar Zona Actual
local screenWidth, screenHeight = guiGetScreenSize ( ) -- Get the screen resolution (width and height)


function createText ( )
	if getElementData(localPlayer, "nohud") then return end -- Para poder retirarlo si se pone /hud
	if not exports.players:isLoggedIn() then return end
    local playerX, playerY, playerZ = getElementPosition ( localPlayer )       -- Get our player's coordinates.
    local playerZoneName = getZoneName ( playerX, playerY, playerZ )          -- Get name of the zone the player is in.

    -- Draw zone name text's shadow.
    dxDrawText ( playerZoneName, 1204, screenHeight - 761, screenWidth, screenHeight, tocolor ( 0, 0, 0, 255 ), 1.52, "arial" )
    -- Draw zone name text.
    dxDrawText ( playerZoneName, 1204, screenHeight - 763, screenWidth, screenHeight, tocolor ( 255, 255, 255, 255 ), 1.50, "arial" )
end

function HandleTheRendering ( )
    --addEventHandler ( "onClientRender", root, createText ) -- keep the text visible with onClientRender.
end

addEventHandler ( "onClientResourceStart", resourceRoot, HandleTheRendering )


function tlag(cmd, n)
	if n and tonumber(n) then
		outputChatBox("Distancia ajustada a "..tostring(n), 0, 255, 0)
		setFarClipDistance(tonumber(n))
	end
end
--addCommandHandler("tlag", tlag)

function dxDrawText2(t,x,y,w,h,...)
	return dxDrawText(t,x,y,w+x,h+y,...)
end