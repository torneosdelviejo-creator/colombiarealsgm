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

local engineState = nil
local localPlayer = getLocalPlayer( )
maleterosC = {}
local maleteroCacheVehicleId = nil

addEventHandler( "onClientVehicleStartEnter", resourceRoot,
	function( player, seat )
		setRadioChannel(0)
		if seat == 0 and player == localPlayer then
			if getElementData(source, "sinGasolina") then
				setVehicleEngineState(source, false)
				outputChatBox("Este vehículo está sin gasolina.", 255, 0, 0)
				engineState = { vehicle = source, state = false }
				setTimer(setVehicleEngineState, 50, 10, source, false)
			else
				setVehicleEngineState(source, false)
				engineState = { vehicle = source, state = getVehicleEngineState( source ) }
			end
		else
			engineState = nil
		end
	end
)
--[[
addEventHandler( "onClientVehicleEnter", resourceRoot,
	function( player, seat )
		-- restore the engine state
		if engineState then
			if seat == 0 and player == localPlayer and engineState.vehicle == source then
				setVehicleEngineState( source, engineState.state )
			end
			engineState = nil
		end
	end
)
]]
function clearMaleteroCache()
	for k in pairs(maleterosC) do
		maleterosC[k] = nil
	end
	maleteroCacheVehicleId = nil
end

function abrirMaletero(player, vehicleID, tipo, sql)
	-- Si el inventario moderno está abierto (o se acaba de cerrar por click fuera), no cambiar de maletero.
	if getElementData(localPlayer, "crp_inventory:visible") or getElementData(localPlayer, "crp_inventory:ignoreOpen") then
		return
	end
	clearMaleteroCache()
	if not vehicleID then
		return
	end
	maleteroCacheVehicleId = tonumber(vehicleID)
	sql = type(sql) == "table" and sql or {}
	for _, v in pairs(sql) do
		if type(v) == "table" and v.item ~= nil then
			maleterosC[#maleterosC + 1] = v
		end
	end
	if tipo == 1 then
		return
	elseif tipo == 2 then
		exports.gui:updateMaletero()
	elseif tipo == 3 then
		exports.gui:updateInventarioMaletero()
	end
end
addEvent("onAbrirMaletero", true)
addEventHandler("onAbrirMaletero", getRootElement(), abrirMaletero)

function getMaletero(expectedVehicleId)
	if expectedVehicleId ~= nil then
		local vid = tonumber(expectedVehicleId)
		if not vid or maleteroCacheVehicleId ~= vid then
			return {}
		end
	end
	return maleterosC
end

function getMaleteroCacheVehicleId()
	return maleteroCacheVehicleId
end

local function openVehicleMenuFallback(option, canUseBlindaje)
	option = tonumber(option)
	if option == nil then
		return
	end
	-- option 2 = solo capo (sin acceso a maletero): no abrir inventario.
	if option == 2 then
		return
	end
	-- Sin GUI: si puede usar maletero, abrir inventario moderno directamente.
	if option == 0 or option == 1 then
		local invRes = getResourceFromName("crp_inventory")
		if invRes and getResourceState(invRes) == "running" then
			triggerServerEvent("onRolDeAbrirMaletero", localPlayer)
			exports.crp_inventory:ShowMaleteroItems()
			return
		end
	end
	outputChatBox("No se pudo abrir el menú del vehículo (recurso GUI no disponible).", 255, 80, 80)
end

addEvent("onGUIVehiculo", true)
addEventHandler("onGUIVehiculo", root, function(option, canUseBlindaje)
	-- gui/windows/maletero.lua ya maneja este evento cuando el recurso gui está activo.
	local guiRes = getResourceFromName("gui")
	if guiRes and getResourceState(guiRes) == "running" then
		return
	end
	if getElementData(localPlayer, "crp_inventory:visible") then
		return
	end
	openVehicleMenuFallback(option, canUseBlindaje)
end)

function sonidoMando(x, y, z)
	local sound = playSound3D( "mando.mp3", x, y, z, false )
	setSoundMaxDistance( sound, 16 )
	setSoundVolume( sound, 4 )
end
addEvent("onSonidoMando", true)
addEventHandler("onSonidoMando", getRootElement(), sonidoMando)

function offRadio()
	cancelEvent()
end
addEventHandler("onClientPlayerRadioSwitch", getLocalPlayer(), offRadio)

function actualizarDanoVehiculo(attacker, weapon, loss, x, y, z, tyre)
	if attacker and isElement(attacker) then
		-- IMPORTANTE:
		-- No setear elementData en vehículos desde cliente. Eso dispara protecciones anti-exploit
		-- (source ~= client) y puede causar kick. Este dato debe setearse desde servidor si se requiere.
    end
end
addEventHandler("onClientVehicleDamage", root, actualizarDanoVehiculo)

-- Cinturón / beep: ahora lo gestiona crp_vehicle_crash (tecla C)