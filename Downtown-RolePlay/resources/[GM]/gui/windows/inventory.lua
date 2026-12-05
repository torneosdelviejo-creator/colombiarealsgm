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

local categoria = {
	[0] = 'camisa',
	[2] = 'pantalon',
	[3] = 'zapato',
	[13] = 'cadena',
}
windows.inventory =
{
	{
		type = "label",
		text = "Mi inventario",
		font = "default-bold",
    	scale = 1.4, -- ⭐ escala del texto
		alignX = "center",
	},
	{
		type = "vpane",
		lines = 7,
		panes = { }
	},
	{
		type = "label",
		text = function( ) return getKeyState( 's' ) and "Click en un item para borrarlo." or getKeyState( 'c' ) and "Click en un item para dárselo a otro." or "Presiona 'C', y haz click sobre un item para darlo a alguien.\nPresiona 'S', y haz click sobre un item para borrarlo." end,
		onRender = function( pos ) if getKeyState( 's' ) then dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( { 72, 0, 191, 63 } ) ) ) end end,
		font = "default-bold",
		alignX = "center",
	},
	{
		type = "button",
		text = "Cerrar",
		id = "inventarioboton",
		onClick = function( ) hide( ) triggerEvent("offCursor", getLocalPlayer()) end,
	},
}

function updateInventory( )
	windows.inventory[2].panes = { }
	local t = exports.items:get( getLocalPlayer( ) )  
	if t then                                                                                 
		for k, v in ipairs( t ) do
			local nItem = nil
			if v and v.item and v.item == 27 then 
				nItem = exports.muebles:getNombreMueble(v.value)
			else
				if v.name and tostring(v.name) and tostring(v.name) ~= "" then 
					nItem = v.name
				else 
					nItem = exports.items:getName(v.item)	
				end
			end
			local TAB = fromJSON(v.value)
			local image = (v.item == 959502 and ":items/images/"..tostring(v.item)..".png") or (v.item == 959501 and ":items/images/"..tostring(v.item)..".png") or (v.item == 5551555 and ':ropas/icons/'..categoria[TAB[3]]..'.png') or (v.item == 5552555 and ':toys/files/'..(TAB[2])..'.png') or exports.items:getImage( v.item, v.value, nItem )
			local width = dxGetTextWidth( nItem, 1, "default-bold" )
			local height = 10 * ( 5 )
			table.insert( windows.inventory[2].panes,
				{
						onHover = function( cursor, pos )
						local width2 = dxGetTextWidth( nItem, 1, "default-bold" ) + 50
						dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( getKeyState( 'c' ) and { 255, 0, 0, 63 } or { 72, 0, 191, 63 } ) ) )
						dxDrawRectangle( pos[1] + 64, pos[2] - 52, width2, height, tocolor( 0, 0, 0, 255 ), true )
						dxDrawText( "ID: "..(string.len(tostring(v.value)) < 15 and tostring(v.value) or "Pulsa para más info."), pos[1] + 180, pos[2]+20 , pos[1] + width, pos[2] - height, tocolor( 160, 94, 0, 255 ), 1, "default-bold", "center", "center", false, false, true, postGUI )
						dxDrawText( nItem, pos[1] + 180, pos[2]-25 , pos[1] + width, pos[2] - height, tocolor( 255, 255, 255, 255 ), 1, "default-bold", "center", "center", false, false, true, postGUI )
						end,
						image = image or ":players/images/skins/-1.png",
						
					onClick = function( key )
							if key == 1 then
								if getKeyState( 's' ) then
									triggerServerEvent( "items:destroy", getLocalPlayer( ), k )
								elseif getKeyState( 'c' ) then
									triggerServerEvent( "items:give", getLocalPlayer( ), k )
								else
									triggerServerEvent( "items:use", getLocalPlayer( ), k )
								end
							end
						end
				}
			)
		end
	end
end
setTimer( updateInventory, 500, 1 )

-- Cachear / Ver Inventario de Otra Persona --

windows.inventory_other =
{
	{
		type = "label",
		text = "Inventario (Otro)",
		font = "bankgothic",
		alignX = "center",
	},
	{
		type = "vpane",
		lines = 7,
		panes = { }
	},
	{
		type = "button",
		text = "Cerrar",
		id = "inventarioboton",
		onClick = function( ) hide( ) triggerEvent("offCursor", getLocalPlayer()) end,
	},
}
 
function updateInventory2(t, otherP)
	windows.inventory_other[2].panes = { }
	if t and otherP then
		for k, v in ipairs( t ) do
			local nItem = nil
			if v and v.item and v.item == 27 then 
				nItem = exports.muebles:getNombreMueble(v.value)
			else
				if v.name and tostring(v.name) and tostring(v.name) ~= "" then 
					nItem = v.name
				else 
					nItem = exports.items:getName(v.item)	
				end 
			end
			local TAB = fromJSON(v.value)
			local image = (v.item == 959502 and ":items/images/"..tostring(v.item)..".png") or (v.item == 959501 and ":items/images/"..tostring(v.item)..".png") or (v.item == 5551555 and ':ropas/icons/'..categoria[TAB[3]]..'.png') or (v.item == 5552555 and ':toys/files/'..(TAB[2])..'.png') or exports.items:getImage( v.item, v.value, nItem )
			local width = dxGetTextWidth( nItem, 1, "default-bold" )
			local height = 10 * ( 5 )
			table.insert( windows.inventory_other[2].panes,
				{
					onHover = function( cursor, pos )
					local width2 = dxGetTextWidth( nItem, 1, "default-bold" ) + 50
					dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( getKeyState( 'c' ) and { 255, 0, 0, 63 } or { 72, 0, 191, 63 } ) ) )
					dxDrawRectangle( pos[1] + 64, pos[2] - 52, width2, height, tocolor( 0, 0, 0, 255 ), true )
					dxDrawText( "ID: "..tostring(v.value), pos[1] + 180, pos[2]+20 , pos[1] + width, pos[2] - height, tocolor( 160, 94, 0, 255 ), 1, "default-bold", "center", "center", false, false, true, postGUI )
					dxDrawText( nItem, pos[1] + 180, pos[2]-25 , pos[1] + width, pos[2] - height, tocolor( 255, 255, 255, 255 ), 1, "default-bold", "center", "center", false, false, true, postGUI )
					end,
					image = image or ":players/images/skins/-1.png",
					onClick = function( key )
							if key == 1 then
								triggerServerEvent( "items:use2", getLocalPlayer( ), k, otherP)
							end
						end
				}
			)
		end
	end
	triggerEvent("onCursor", getLocalPlayer())
	show("inventory_other")
end
addEvent("onRequestAnotherInventory", true)
addEventHandler("onRequestAnotherInventory", getRootElement(), updateInventory2)


local selectedStaffItems = {}

windows.inventory_staff =
{
    {
        type = "label",
        text = "Inventario (Staff)",
        font = "bankgothic",
        alignX = "center",
    },
    {
        type = "vpane",
        lines = 7,
        panes = { }
    },
    {
        type = "button",
        text = "Cerrar",
        id = "inventarioboton",
        onClick = function()
            hide()
            triggerEvent("offCursor", getLocalPlayer())
        end,
    },
}

function updateInventoryStaff(t, otherP)
    windows.inventory_staff[2].panes = {}
    windows.inventory_staff.otherP = otherP
    if t and otherP then
        for k, v in ipairs(t) do
            local nItem = nil
            if v and v.item and v.item == 27 then 
                nItem = exports.muebles:getNombreMueble(v.value)
            else
                if v.name and tostring(v.name) and tostring(v.name) ~= "" then 
                    nItem = v.name
                else 
                    nItem = exports.items:getName(v.item)	
                end 
            end
            local TAB = fromJSON(v.value)
            local image = (v.item == 959502 and ":items/images/"..tostring(v.item)..".png") or (v.item == 959501 and ":items/images/"..tostring(v.item)..".png") or (v.item == 5551555 and ':ropas/icons/'..categoria[TAB[3]]..'.png') or (v.item == 5552555 and ':toys/files/'..(TAB[2])..'.png') or exports.items:getImage( v.item, v.value, nItem )
            local width = dxGetTextWidth( nItem, 1, "default-bold" )
            local height = 10 * ( 5 )
            table.insert( windows.inventory_staff[2].panes,
                {
                    onHover = function( cursor, pos )
                        local width2 = dxGetTextWidth( nItem, 1, "default-bold" ) + 50
                        dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( getKeyState( 's' ) and { 255, 0, 0, 63 } or { 72, 0, 191, 63 } ) ) )
                        dxDrawRectangle( pos[1] + 64, pos[2] - 52, width2, height, tocolor( 0, 0, 0, 255 ), true )
                        dxDrawText( "ID: "..tostring(v.value), pos[1] + 180, pos[2]+20 , pos[1] + width, pos[2] - height, tocolor( 160, 94, 0, 255 ), 1, "default-bold", "center", "center", false, false, true, postGUI )
                        dxDrawText( nItem, pos[1] + 180, pos[2]-25 , pos[1] + width, pos[2] - height, tocolor( 255, 255, 255, 255 ), 1, "default-bold", "center", "center", false, false, true, postGUI )
                    end,
                    image = image or ":players/images/skins/-1.png",
                    onClick = function( key )
                        if key == 1 then
                            if getKeyState( 's' ) then
                                triggerServerEvent( "items:destroyOther", getLocalPlayer(), k, otherP )
                            else
                                triggerServerEvent( "items:takeOther", getLocalPlayer(), k, otherP )
                            end
                        end
                    end
                }
            )
        end
    end
    triggerEvent("onCursor", getLocalPlayer())
    show("inventory_staff")
end

addEvent("onRequestStaffInventory", true)
addEventHandler("onRequestStaffInventory", getRootElement(), updateInventoryStaff)