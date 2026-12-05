--[[
Copyright (C) 2020  Bone County Roleplay, DownTown RolePlay & MTA:Paradise

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>.
]]

setOcclusionsEnabled( false ) -- Parche para los mapas bugs
function dgui ( player )
	restartResource ( resource, gui )
end
--addCommandHandler ( "Dgui", dgui )

function restartAllResources ()
	local allResources = getResources()
	for index, res in ipairs(allResources) do
		restartResource(res)
	end
end
--addCommandHandler("Dtodo", restartAllResources)

function startAllResources ()
	local allResources = getResources()
	for index, res in ipairs(allResources) do
		startResource(res)
	end
end
--addCommandHandler("Dtodo2", startAllResources)

function restartPlayers ()
	local allResources = getResources()
	for index, res in ipairs(allResources) do
		if getResourceName(res) == "players" then
			restartResource(res)
		end
	end
end
--addCommandHandler("Dplayers", restartPlayers)

function anularComando ()
	if getElementData(source, "nogui") == true then
		cancelEvent()
	end	
end
addEventHandler("onPlayerCommand", getRootElement(), anularComando)

function actualizarDatosTab ()
	triggerClientEvent(source, "onActualizarDatosTab", source)
end
addEventHandler("onCharacterLogin", getRootElement(), actualizarDatosTab)

local function getPlayerByID(id)
    for _, v in ipairs(getElementsByType("player")) do
        if tonumber(getElementData(v, "playerid")) == tonumber(id) then
            return v
        end
    end
    return false
end

function verInventarioStaff(thePlayer, cmd, id)
    if not hasObjectPermissionTo(thePlayer, "command.modchat", false) then
        return outputChatBox("Acceso denegado.", thePlayer, 255, 0, 0)
    end

    if not id then
        return outputChatBox("Uso: /" .. cmd .. " id", thePlayer, 255, 255, 0)
    end

    local target = getPlayerByID(id)
    if not isElement(target) then
        return outputChatBox("No se encontró un jugador con ese id", thePlayer, 255, 0, 0)
    end

    local items = exports.items:get(target)
    triggerClientEvent(thePlayer, "onRequestStaffInventory", thePlayer, items, target)
end
addCommandHandler("verinv", verInventarioStaff)

addEvent("items:destroyOther", true)
addEventHandler("items:destroyOther", root, function(slot, target)
    if not hasObjectPermissionTo(client, "command.modchat", false) then
        return outputChatBox("acceso no permitidos", client, 255, 0, 0)
    end
    if isElement(target) then
        local items = exports.items:get(target)
        local item = items and items[slot]
        if item then
            local ok = exports.items:take(target, slot)
            if ok then
                local staffName = getPlayerName(client)
                outputChatBox("El staff " .. staffName .. " te ha borrado un item.", target, 255, 100, 0)
                local updatedItems = exports.items:get(target)
                triggerClientEvent(client, "onRequestStaffInventory", client, updatedItems, target)
            else
                outputChatBox("No se pudo borrar el item", client, 255, 0, 0)
            end
        else
            outputChatBox("item no encontradod", client, 255, 0, 0)
        end
    end
end)

addEvent("items:takeOther", true)
addEventHandler("items:takeOther", root, function(slot, target)
    if not hasObjectPermissionTo(client, "command.modchat", false) then
        return outputChatBox("acceso no permitidos", client, 255, 0, 0)
    end
    if isElement(target) then
        local items = exports.items:get(target)
        local item = items and items[slot]
        if item then
            local ok = exports.items:take(target, slot)
            if ok then
                exports.items:give(client, item.item, item.value, item.name)
                local staffName = getPlayerName(client)
                outputChatBox("El staff " .. staffName .. " te ha quitado un/a item.", target, 255, 100, 0)
                local updatedItems = exports.items:get(target)
                triggerClientEvent(client, "onRequestStaffInventory", client, updatedItems, target)
            else
                outputChatBox("no se pudo tomar el ite", client, 255, 0, 0)
            end
        else
            outputChatBox("iten no encontrado", client, 255, 0, 0)
        end
    end
end)
