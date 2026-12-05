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

function solicitarPhone ( key ) 
 if destroy and destroy['g:phones:numero'] then
	local numero = tostring(guiGetText( destroy['g:phones:numero'] ))
	if numero then
	triggerServerEvent("onRealizarLlamada", getLocalPlayer(), getLocalPlayer(), numero) 
	hide( ) 
	end
 end
end

windows.marcador =
{
	{
		type = "label",
		text = "Marcador",
		font = "bankgothic",
		alignX = "center",
	},
	{
		type = "label",
		text = "Introduce el número al que deseas llamar.",
		alignX = "center",
	},
	{
		type = "edit",
		text = "Número:",
		id = "g:phones:numero",
		onAccepted = solicitarPhone,
	},
	{
		type = "button",
		text = "Llamar",
		onClick = solicitarPhone,
	},
	{
		type = "button",
		text = "Cancelar",
		onClick = function( )
		hide( ) 
		end,
	}
}
