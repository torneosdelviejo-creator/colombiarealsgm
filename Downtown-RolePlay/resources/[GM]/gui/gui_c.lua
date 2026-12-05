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

local screenX, screenY = guiGetScreenSize( )
local cursorX, cursorY = -1, -1
local defaultWidth = 500  
local width = defaultWidth
local height = 0
local x = ( screenX - width ) / 2
local line_height = 25
local max_lines = 18
local max_height = line_height * max_lines * 1.5
local max_panes = math.floor( max_height / 86 )
local max_vpanes = math.floor( width / 70 )
local clicked = { }
local openedResource = nil
destroy = { }
local lastPopupBounds = nil
local compactPaneItemHeight = 36
local compactPaneItemGap = 4

local function usesMaleteroTheme( )
	return windowName and GuiTheme.isMaleteroWindow( windowName )
end

local function themedCompactItemHeight( )
	return math.max( 36, math.floor( GuiTheme.S( 42 ) ) )
end

local function themedCompactItemGap( )
	return math.max( 4, math.floor( GuiTheme.S( 6 ) ) )
end

local window = nil
local windowName = nil
local basic_font = dxCreateFont( "dxGUI/fonts/main.ttf", 11 )
local basic_font1 = dxCreateFont( "dxGUI/fonts/main.ttf", 10 )

-- this needs to change all resolution dependant variables.
local function scaleWidth( newWidth )
	width = ( newWidth or 1 ) * defaultWidth
	x = ( screenX - width ) / 2
	max_vpanes = math.floor( width / 70 )
end

local function cache( window )
	local size = 0
	if window.type == "grid" then
		-- content generation either via a function or table
		local content = type( window.content ) == "function" and window.content( ) or window.content
		
		local max_lines = max_lines - 1
		if #content > max_lines then
			if not window.scrollpos then
				window.scrollpos = 1
			else
				-- use up/down scrolling
				if clicked.mouse_wheel_up then
					window.scrollpos = math.max( 1, window.scrollpos - math.ceil( max_lines / 2 ) )
				elseif clicked.mouse_wheel_down then
					window.scrollpos = math.min( #content - max_lines + 1, window.scrollpos + math.ceil( max_lines / 2 ) )
				end
			end
			
			window.cachedcontent = { }
			for i = window.scrollpos, math.min( #content, window.scrollpos + max_lines - 1 ) do
				if content[i] then
					table.insert( window.cachedcontent, content[i] )
				end
			end
		else
			window.cachedcontent = content
		end
		size = size + ( #window.cachedcontent + 1 ) * line_height
	elseif window.type == "label" or window.type == "edit" then
		window.cachedtext = type( window.text ) == "function" and window.text( ) or window.text
		window.cachedlines = type( window.lines ) == "function" and window.lines( ) or window.lines or (function( ) _, count = window.cachedtext:gsub( "\n", "\n" ) return count + 1 end)()
		size = size + dxGetFontHeight( window.scale or 1, window.font or "default" ) * math.max( window.type == "edit" and 2 or 1, window.cachedlines )
		if usesMaleteroTheme( ) and window.type == "label" then
			size = size + GuiTheme.S( 6 )
		end
	elseif window.type == "button" then
		size = size + line_height * 2
	elseif window.type == "image" then
		size = size + window.tam
	elseif window.type == "pane" then
		local panes = window.panes
		
		-- let's see how far we can go
		if #panes > max_panes then
			if not window.scrollpos then
				window.scrollpos = 1
			else
				-- use up/down scrolling
				if clicked.mouse_wheel_up then
					window.scrollpos = math.max( 1, window.scrollpos - math.ceil( max_panes / 2 ) )
				elseif clicked.mouse_wheel_down then
					window.scrollpos = math.min( #panes - max_panes + 1, window.scrollpos + math.ceil( max_panes / 2 ) )
				end
			end
			
			window.cachedpanes = { }
			for i = window.scrollpos, math.min( #panes, window.scrollpos + max_panes - 1 ) do
				if panes[i] then
					table.insert( window.cachedpanes, panes[i] )
				end
			end
		else
			window.cachedpanes = panes
		end
		
		size = size + ( #window.cachedpanes * ( usesMaleteroTheme( ) and math.floor( GuiTheme.S( 70 ) ) or 66 ) )
	elseif window.type == "compactpane" then
		local panes = window.panes or { }
		window.cachedpanes = panes
		local itemH = usesMaleteroTheme( ) and themedCompactItemHeight( ) or compactPaneItemHeight
		local itemGap = usesMaleteroTheme( ) and themedCompactItemGap( ) or compactPaneItemGap
		local pad = window.padding or ( usesMaleteroTheme( ) and math.floor( GuiTheme.S( 12 ) ) or 8 )
		window.cachedPadding = pad
		size = size + ( #panes * ( itemH + itemGap ) ) + pad * 2
		return size
	elseif window.type == "vpane" then
		local lines = window.lines or max_panes
		local panes = window.panes
		
		-- let's see how far we can go
		if #panes > lines * max_vpanes then
			if not window.scrollpos then
				window.scrollpos = 1
			else
				-- use up/down scrolling
				if clicked.mouse_wheel_up then
					window.scrollpos = math.max( 1, window.scrollpos - max_vpanes * math.ceil( lines / 2 ) )
				elseif clicked.mouse_wheel_down then
					window.scrollpos = math.min( max_vpanes * ( math.ceil( #panes / max_vpanes ) - lines ) + 1, window.scrollpos + max_vpanes * math.ceil( lines / 2 ) )
				end
			end
			
			window.cachedpanes = { }
			for i = window.scrollpos, math.min( #panes, window.scrollpos + lines * max_vpanes - 1 ) do
				if panes[i] then
					table.insert( window.cachedpanes, panes[i] )
				end
			end
		else
			window.cachedpanes = panes
		end
		window.cachedlines = math.min( lines, math.max( 1, math.ceil( #panes / max_vpanes ) ) )
		return window.cachedlines * 70
	end
	
	for k, v in pairs(window) do
		if type(v) == "table" then
			size = size + cache(v)
		end
	end

	return size
end

local function draw( window, y )
	if window.type == "grid" then
		-- get the column positions
		if window.columns[1] and not window.columns[1].pos then
			local lastwidth = 0
			for k, v in ipairs( window.columns ) do
				v.pos = { _start = x + lastwidth * width, _end = x + ( lastwidth + v.width ) * width }
				lastwidth = lastwidth + v.width
			end
		end
		
		-- draw column headers
		for k, v in ipairs( window.columns ) do
			-- actually draw the text
			dxDrawText( tostring( v.name ), v.pos._start, y, v.pos._end, y + line_height, v.color and tocolor( unpack( v.color ) ) or tocolor( 255, 255, 255, 255 ), 1, basic_font, v.alignX or "left", v.alignY or "center", true, false, true )
		end
		
		-- go to the next line
		y = y + line_height
		
		-- draw the content
		for key, value in ipairs( window.cachedcontent ) do
			-- check for hover/click
			if value.onRender then
				value.onRender( { x, y, x + width, y + line_height } )
			end
			if cursorX >= x and cursorX <= x + width and cursorY >= y and cursorY < y + line_height then
				if value.onHover then
					value.onHover( { cursorX, cursorY }, { x, y, x + width, y + line_height } )
				end
				
				if value.onClick then
					if clicked.mouse1 then
						value.onClick( 1, { cursorX, cursorY }, { x, y, x + width, y + line_height } )
					end
					if clicked.mouse2 then
						value.onClick( 2, { cursorX, cursorY }, { x, y, x + width, y + line_height } )
					end
				end
			end
			
			-- draw the single columns
			for k, text in ipairs( value ) do
				local v = window.columns[k]
				
				-- check if this is meant to have a special color
				local color = value.color
				if type( text ) == "table" then
					if text.onRender then
						text.onRender( { v.pos._start, y, v.pos._end, y + line_height } )
					end
					if cursorX >= v.pos._start and cursorX <= v.pos._end and cursorY >= y and cursorY < y + line_height then
						if text.onHover then
							text.onHover( { cursorX, cursorY }, { v.pos._start, y, v.pos._end, y + line_height } )
						end
						
						if text.onClick then
							if clicked.mouse1 then
								text.onClick( 1, { cursorX, cursorY }, { v.pos._start, y, v.pos._end, y + line_height } )
							end
							if clicked.mouse2 then
								text.onClick( 2, { cursorX, cursorY }, { v.pos._start, y, v.pos._end, y + line_height } )
							end
						end
					end
					
					color = text.color or color
					text = text.text
					if type( text ) == "function" then
						text = text( )
					end
				end
				
				-- draw it
				dxDrawText( tostring( text ), v.pos._start, y, v.pos._end, y + line_height, color and tocolor( unpack( color ) ) or v.color and tocolor( unpack( v.color ) ) or tocolor( 255, 255, 255, 255 ), 1, v.font or basic_font1, v.alignX or "left", v.alignY or "center", true, false, true )
			end
			
			-- go to the next line
			y = y + line_height
		end
	elseif window.type == "label" or window.type == "edit" then
		local line_height = dxGetFontHeight( window.scale or 1, window.font or "default" ) * math.max( window.type == "edit" and 2 or 1, window.cachedlines )
		local labelColor = window.color and tocolor( unpack( window.color ) ) or ( usesMaleteroTheme( ) and GuiTheme.c( GuiTheme.COL.textDim ) or tocolor( 255, 255, 255, 255 ) )
		dxDrawText( tostring( window.cachedtext ), x, y, x + width / ( window.type == "edit" and 2.7 or 1 ), y + line_height, labelColor, window.scale or 1, window.font or "default", window.alignX or window.type == "edit" and "right" or "left", window.alignY or "center", true, false, true )
		
		if window.onRender then
			window.onRender( { x, y, x + width, y + line_height } )
		end
		
		if window.type == "edit" then
			if not window.edit then
				window.edit = guiCreateEdit( x + width / 2.6, y + 3, width / 2 - 20, line_height - 8, "", false )
				if window.default then
					guiSetText( window.edit, window.default )
				end
				
				if window.masked then
					guiEditSetMasked( window.edit, true )
				end
				
				if window.maxlength then
					guiEditSetMaxLength( window.edit, window.maxlength )
				end
				
				addEventHandler( "onClientElementDestroy", window.edit, function( ) window.edit = nil end, false )
				if window.onAccepted then
					addEventHandler( "onClientGUIAccepted", window.edit, function( ) window.onAccepted( ) end, false )
				end
				
				if window.id then
					destroy[ window.id ] = window.edit
				else
					table.insert( destroy, window.edit )
				end
			else
				local bx, by = guiGetPosition( window.edit, false )
				if by ~= y + 3 then
					guiSetPosition( window.edit, bx, y + 3, false )
				end
			end
		end
		
		y = y + line_height
	elseif window.type == "button" then
		local line_height = line_height * 2 - 4
		if not window.button then
			window.button = dxCreateButton (x + width / 4, y + 3, width / 2, line_height - 4, tostring( window.text ), false, true)
			addEventHandler( "onClientElementDestroy", window.button, function( ) window.button = nil end, false )
			if window.onClick then
				addEventHandler( "ondxClientClick", window.button,
					function( button, state )
						if state == "up" then
							if button == "left" then
								window.onClick( 1 )
							elseif button == "right" then
								window.onClick( 2 )
							end
						end
					end,
					false
				)
			end
			
			if window.id then
				destroy[ window.id ] = window.button
			else
				table.insert( destroy, window.button )
			end
		else
			local bx, by = getDXPosition( window.button )
			if by ~= y + 3 then
				setDXPosition(window.button, bx, y + 3)
			end
		end
		y = y + line_height
	elseif window.type == "image" then
		local line_height = line_height * 2 - 4
		--if not window.button then
			--window.button = guiCreateButton( x + width / 4, y + 3, width / 2, line_height - 4, tostring( window.text ), false )
			--window.button = dxCreateButton (x + width / 4, y + 3, width / 2, line_height - 4, tostring( window.text ), false, false)
		dxDrawImage( x + width / 4, y + 3, width / 2, line_height*2.2 - 4, window.image, 0, 0, 0, tocolor( 255, 255, 255, 255 ), true )		
		y = y + line_height*2.2
	elseif window.type == "pane" then
		local panePad = usesMaleteroTheme( ) and math.floor( GuiTheme.S( 12 ) ) or 0
		local paneW = width - panePad * 2
		local paneX = x + panePad
		for key, value in ipairs( window.cachedpanes ) do
			y = y + ( usesMaleteroTheme( ) and GuiTheme.S( 4 ) or 1 )
			local rowH = usesMaleteroTheme( ) and math.floor( GuiTheme.S( 64 ) ) or 64
			local bounds = { paneX, y, paneX + paneW, y + rowH }

			if value.onRender then
				value.onRender( bounds )
			end
			local hovered = cursorX >= bounds[1] and cursorX <= bounds[3] and cursorY >= bounds[2] and cursorY <= bounds[4]
			if hovered then
				if value.onHover then
					value.onHover( { cursorX, cursorY }, bounds )
				end
				if value.onClick then
					if clicked.mouse1 then
						value.onClick( 1, { cursorX, cursorY }, bounds )
					end
					if clicked.mouse2 then
						value.onClick( 2, { cursorX, cursorY }, bounds )
					end
				end
			end

			if usesMaleteroTheme( ) then
				GuiTheme.drawPaneRow( paneX, y, paneW, value, hovered, basic_font, basic_font1, 1 )
				y = y + rowH + math.floor( GuiTheme.S( 6 ) )
			else
				dxDrawImage( x, y, 64, 64, value.image, 0, 0, 0, tocolor( 255, 255, 255, 255 ), true )
				dxDrawText( value.title, x + 65, y, x + width, y + ( value.text and 18 or 64 ), tocolor( 255, 255, 255, 255 ), 1, basic_font, "left", value.text and "top" or "center", true, false, true )
				if value.text ~= nil then
					dxDrawText( tostring( type( value.text ) == "function" and value.text( ) or value.text ), x + 70, y + 18, x + width, y + 64, tocolor( 255, 255, 255, 255 ), 1, basic_font1, "left", "top", true, value.wordBreak or false, true )
				end
				y = y + 65
			end
		end
	elseif window.type == "compactpane" then
		local imgSize = usesMaleteroTheme( ) and math.floor( GuiTheme.S( 24 ) ) or 24
		local pad = window.cachedPadding or window.padding or ( usesMaleteroTheme( ) and math.floor( GuiTheme.S( 12 ) ) or 8 )
		local itemH = usesMaleteroTheme( ) and themedCompactItemHeight( ) or compactPaneItemHeight
		local itemGap = usesMaleteroTheme( ) and themedCompactItemGap( ) or compactPaneItemGap
		local panes = window.cachedpanes or window.panes or { }
		y = y + pad
		for key, value in ipairs( panes ) do
			local itemW = width - pad * 2
			local ix = x + pad
			local iy = y
			local hovered = cursorX >= ix and cursorX <= ix + itemW and cursorY >= iy and cursorY <= iy + itemH

			if value.onRender then
				value.onRender( { ix, iy, ix + itemW, iy + itemH } )
			end
			if hovered then
				if value.onHover then
					value.onHover( { cursorX, cursorY }, { ix, iy, ix + itemW, iy + itemH } )
				end
				if value.onClick then
					if clicked.mouse1 then
						value.onClick( 1, { cursorX, cursorY }, { ix, iy, ix + itemW, iy + itemH } )
					end
					if clicked.mouse2 then
						value.onClick( 2, { cursorX, cursorY }, { ix, iy, ix + itemW, iy + itemH } )
					end
				end
			end

			if usesMaleteroTheme( ) then
				GuiTheme.drawCompactItem( ix, iy, itemW, itemH, value, hovered, basic_font, 1 )
			else
				dxDrawRoundedRectangle( ix, iy, itemW, itemH, hovered and tocolor( 55, 55, 85, 240 ) or tocolor( 35, 35, 58, 230 ), 8 )
				dxDrawText( value.title, ix + 10, iy, ix + itemW - imgSize - 12, iy + itemH, tocolor( 255, 255, 255, 255 ), 1, basic_font or "default", "left", "center", true, false, true )
				if value.image then
					dxDrawImage( ix + itemW - imgSize - 6, iy + ( itemH - imgSize ) / 2, imgSize, imgSize, value.image, 0, 0, 0, tocolor( 255, 255, 255, 255 ), true )
				end
			end
			y = y + itemH + itemGap
		end
		y = y + pad - itemGap
	elseif window.type == "vpane" then
		if not window.scrollpane then
			window.scrollpane = guiCreateButton( x, y, width, 70 * window.cachedlines, "", false )
			guiSetAlpha( window.scrollpane, 0 )
			addEventHandler( "onClientElementDestroy", window.scrollpane, function( ) window.scrollpane = nil end, false )
			
			table.insert( destroy, window.scrollpane )
		else
			local bx, by = guiGetSize( window.scrollpane, false )
			if by ~= window.cachedlines * 70 then
				guiSetSize( window.scrollpane, bx, window.cachedlines * 70, false )
			end
			
			local bx, by = guiGetPosition( window.scrollpane, false )
			if x ~= bx or y ~= by then
				guiSetPosition( window.scrollpane, x, y, false )
			end
		end
		y = y + 5
		local px = false
		local slotSize = usesMaleteroTheme( ) and math.floor( GuiTheme.S( 58 ) ) or 64
		local slotGap = usesMaleteroTheme( ) and math.floor( GuiTheme.S( 8 ) ) or 5
		for key, value in ipairs( window.cachedpanes ) do
			if not px or ( ( key - 1 ) % max_vpanes == 0 ) then
				if px then
					y = y + slotSize + slotGap
				end
				px = x + width / 2 - math.min( #window.cachedpanes - key + 1, max_vpanes ) * ( slotSize / 2 + slotGap / 2 )
			end
			
			px = px + slotGap
			local bounds = { px, y, px + slotSize, y + slotSize }
			
			if value.onRender then
				value.onRender( bounds )
			end
			local hovered = cursorX >= bounds[1] and cursorX <= bounds[3] and cursorY >= bounds[2] and cursorY <= bounds[4]
			if hovered then
				if value.onHover then
					value.onHover( { cursorX, cursorY }, bounds )
				end
				
				if value.onClick then
					if clicked.mouse1 then
						value.onClick( 1, { cursorX, cursorY }, bounds )
					end
					if clicked.mouse2 then
						value.onClick( 2, { cursorX, cursorY }, bounds )
					end
				end
			end

			if usesMaleteroTheme( ) then
				local baseCol = hovered and GuiTheme.COL.cardHov or GuiTheme.COL.card
				local borderCol = hovered and GuiTheme.c( GuiTheme.COL.accent, 90 ) or nil
				GuiTheme.drawRounded( px, y, slotSize, slotSize, GuiTheme.S( 10 ), GuiTheme.c( baseCol, 235 ), true, borderCol )
			end
			
			dxDrawImage( px + ( usesMaleteroTheme( ) and GuiTheme.S( 6 ) or 0 ), y + ( usesMaleteroTheme( ) and GuiTheme.S( 6 ) or 0 ), slotSize - ( usesMaleteroTheme( ) and GuiTheme.S( 12 ) or 0 ), slotSize - ( usesMaleteroTheme( ) and GuiTheme.S( 12 ) or 0 ), value.image, 0, 0, 0, tocolor( 255, 255, 255, 255 ), true )
			px = px + slotSize + slotGap
		end
		y = y + slotSize + 5
	end
	
	-- run all child drawings
	for k, v in ipairs( window ) do
		y = draw( v, y )
	end
	
	return y
end

-- Inventario usa crp_inventory; ya no se muestra la ventana vieja
local changeableWindows = { 'scoreboard' }
local function isChangeableWindow( windowName )
	for key, value in ipairs( changeableWindows ) do
		if value == windowName then
			return key
		end
	end
	return false
end

local guiMainRenderAttached = false
local function renderGuiMain()
		if window then
			-- save the cursor position
			cursorX, cursorY = getCursorPosition( )
			if cursorX then
				cursorX = cursorX * screenX
				cursorY = cursorY * screenY
			else
				cursorX = -1
				cursorY = -1
			end
			
			height = math.min( max_height, cache( window ) )
			if usesMaleteroTheme( ) then
				height = height + GuiTheme.getHeaderHeight( )
			end
			local y
			if window.atCursor and window.cursorX and window.cursorY then
				x = window.cursorX
				y = window.cursorY
				if x + width + 10 > screenX then
					x = screenX - width - 10
				end
				if y + height + 10 > screenY then
					y = screenY - height - 10
				end
				if x < 5 then
					x = 5
				end
				if y < 5 then
					y = 5
				end
			else
				x = ( screenX - width ) / 2
				y = ( screenY - height ) / 2
			end
			lastPopupBounds = window.atCursor and { x - 5, y - 5, x + width + 5, y + height + 5 } or nil
			
			-- if we have no gui elements, we can draw the background above all gui as well
			local backgroundPostGui = true
			for key, value in pairs( destroy ) do
				backgroundPostGui = false
				break
			end
			
			local contentY = y
			if usesMaleteroTheme( ) then
				local title = window.panelTitle or "Vehículo"
				local subtitle = window.panelSubtitle or "Selecciona una opción."
				GuiTheme.drawWindowChrome( x, y, width, height, title, subtitle, 1 )
				contentY = y + GuiTheme.getHeaderHeight( )
			elseif window.atCursor then
				dxDrawRoundedRectangle( x - 5, y - 5, width + 10, height + 10, tocolor( 20, 20, 37, 210 ), 10 )
			else
				dxDrawRoundedRectangle( x - 5, window.snapTop and 0 or ( y - 5 ), width + 10, window.snapTop and window.snapBottom and screenY or not window.snapTop and window.snapBottom and ( screenY - x + 5 ) or ( height + 10 ), tocolor( 20, 20, 37, 225 ), 12, { true, true, false, false } )
			end

			local postGUI = true
			draw( window, contentY )
			
			-- draw left/right if it's the scoreboard/char selection and is not forced
			if not forcedWindow then
				local key = isChangeableWindow( windowName )
				if key then
					dxDrawRoundedRectangle( x - 35, screenY / 2 - 15, 30, 30, tocolor( 0, 160, 255, 127 ), 12 )
					dxDrawText( "<", x - 35, screenY / 2 - 15, x - 5, screenY / 2 + 15, tocolor( 255, 255, 255, 255 ), 1, "bankgothic", "center", "center", true, false, true, postGUI )
					if clicked.mouse1 and cursorX >= x - 35 and cursorX <= x - 5 and cursorY >= screenY / 2 - 15 and cursorY <= screenY / 2 + 15 then
						if key == 1 then
							key = #changeableWindows
						else
							key = key - 1
						end
						show( changeableWindows[ key ] )
					end
					
					dxDrawRoundedRectangle( x + width + 5, screenY / 2 - 15, 30, 30, tocolor( 0, 160, 255, 127 ), 12 )
					dxDrawText( ">", x + width + 5, screenY / 2 - 15, x + width + 35, screenY / 2 + 15, tocolor( 255, 255, 255, 255 ), 1, "bankgothic", "center", "center", true, false, true, true )
					if clicked.mouse1 and cursorX >= x + width + 5 and cursorX <= x + width + 35 and cursorY >= screenY / 2 - 15 and cursorY <= screenY / 2 + 15 then
						if key == #changeableWindows then
							key = 1
						else
							key = key + 1
						end
						show( changeableWindows[ key ] )
					end
				end
			end
		end
		clicked = { }
end

local function attachGuiMainRender()
	if guiMainRenderAttached then return end
	addEventHandler( "onClientRender", root, renderGuiMain )
	guiMainRenderAttached = true
end

local function detachGuiMainRender()
	if not guiMainRenderAttached then return end
	removeEventHandler( "onClientRender", root, renderGuiMain )
	guiMainRenderAttached = false
end


-- Tecla 'i' manejada por crp_inventory (inventario nuevo)
bindKey( 'i', 'down',
	function( )
		if not forcedWindow then
			-- Si la ventana vieja de inventario está abierta por alguna razón, cerrarla
			if window == windows.inventory then
				hide( )
			end
			-- El inventario se abre con crp_inventory (bindKey en su propio recurso)
		end
	end
)

-- Comando /k manejado por crp_inventory (inventario nuevo)
addCommandHandler("k", function()
    if not forcedWindow then
        if window == windows.inventory then
            hide()
        end
        -- El inventario se abre con crp_inventory
    end
end)


addEventHandler( "onClientMouseWheel", root,
	function( direction )
		if direction > 0 then
			clicked.mouse_wheel_up = true
		else
			clicked.mouse_wheel_down = true
		end
	end
)

addEventHandler( "onClientClick", root,
	function( button, state )
		if state == 'down' and window then
			if window.atCursor and lastPopupBounds and button == 'left' then
				local ignoreOutside = window.openTick and ( getTickCount( ) - window.openTick ) < 350
				if not ignoreOutside then
					local bx1, by1, bx2, by2 = unpack( lastPopupBounds )
					local cx, cy = getCursorPosition( )
					if cx then
						cx = cx * screenX
						cy = cy * screenY
						if cx < bx1 or cx > bx2 or cy < by1 or cy > by2 then
							if window.onClickOutside then
								window.onClickOutside( )
							else
								hide( )
							end
							return
						end
					end
				end
			end
			guiSetInputEnabled( true )
			if button == 'left' then
				clicked.mouse1 = true
			elseif button == 'right' then
				clicked.mouse2 = true
			end
		end
	end
)
bindKey( 'mouse_wheel_up', 'down', function( ) clicked.mouse_wheel_up = true end )
bindKey( 'mouse_wheel_down', 'down', function( ) clicked.mouse_wheel_down = true end )

addEventHandler( "onClientPlayerRadioSwitch", root,
	function( )
		if window then
			cancelEvent( )
		end
	end
)



function getShowing( )
	return windowName, forcedWindow
end   

-- Compatibility handlers: ensure exported functions/events exist to avoid errors
addEvent("onActualizarDatosTab", true)
addEventHandler("onActualizarDatosTab", root, function(...)
	-- placeholder: other scripts can implement a specific handler
	-- keep for compatibility with server triggers
	-- args are ignored here; if windows have a handler, call it
	if windows and windows.characters and type(windows.characters.onActualizarDatosTab) == "function" then
		pcall(windows.characters.onActualizarDatosTab, ...)
	end
end)

-- Exported function used elsewhere to update the characters shown in selection
function updateCharacters( chars )
	-- store globally for other modules to read if needed
	GUI_CHARACTERS = chars
	-- if the characters window exists and has an update function, call it
	if windows and windows.characters and type(windows.characters.update) == "function" then
		pcall(windows.characters.update, chars)
	end
	-- also try common hook name
	if windows and windows.characters and type(windows.characters.onUpdate) == "function" then
		pcall(windows.characters.onUpdate, chars)
	end
end
          
function show( name, forced, dontEnableInput, mouse, ignored )
	local reopeningSame = windowName == name
	if getElementData(getLocalPlayer(), "openingGUI") == true and not reopeningSame then return end
	if not reopeningSame then
		setElementData(getLocalPlayer(), "openingGUI", true)
		setTimer(setElementData, 500, 1, getLocalPlayer(), "openingGUI", false)
	end
	if window and not reopeningSame then
		hide( )
	end
	if windows[name] then
		window = windows[name]
		windowName = name
		window.openTick = getTickCount( )
		if forced then
			forcedWindow = true
			if not dontEnableInput then
				guiSetInputEnabled( true )
				triggerEvent("onCursor", getLocalPlayer())
			elseif mouse then
				guiSetInputEnabled( true )
				triggerEvent("onCursor", getLocalPlayer())
			end
		elseif mouse or window.atCursor then
			guiSetInputEnabled( true )
			triggerEvent("onCursor", getLocalPlayer())
		end
		
		if window.widthScale then
			scaleWidth( math.min( 2, math.max( 0.1, window.widthScale ) ) )
		end

		if window.atCursor then
			local cx, cy = getCursorPosition( )
			if cx then
				window.cursorX = cx * screenX + 8
				window.cursorY = cy * screenY + 8
			else
				window.cursorX = ( screenX - width ) / 2
				window.cursorY = ( screenY - height ) / 2
			end
		else
			window.cursorX = nil
			window.cursorY = nil
		end
		
		if window.onCreate then
			window.onCreate( )
		end

		attachGuiMainRender()
		
		-- automatically close if the resource who opened it stops
		if isElement( sourceResourceRoot ) then
			openedResource = sourceResourceRoot
			addEventHandler( "onClientResourceStop", openedResource, hide )
		end
		
		return true
	end
	return false
end

function hide()
	if getElementData(getLocalPlayer(), "inTienda") then setTimer(setElementData, 1000, 1, getLocalPlayer(), "inTienda", nil) end
	lastPopupBounds = nil
	if window then
		if window.onClose then
			window.onClose( )
		end
		window = nil
		windowName = nil
		detachGuiMainRender()
		triggerEvent("offCursor", getLocalPlayer())
		if forcedWindow then
			guiSetInputEnabled( false )
		end
		forcedWindow = nil
		guiSetInputEnabled( false )
		
		-- destroy all created gui elements
		for key, value in pairs( destroy ) do
			destroyElement( value )
		end
		destroy = { }
		
		-- reset the width
		scaleWidth( )
		
		if openedResource then
			removeEventHandler( "onClientResourceStop", openedResource, hide )
			openedResource = nil
		end
	end
end

addEventHandler( "onClientResourceStop", resourceRoot,
	function( )
		hide( )
	end
)

function getWindowTable( )
	return window
end

function setWindowTable( t )
	window = t
end

local sx, sy = guiGetScreenSize()
function dxDrawRoundedRectangle(x, y, rx, ry, color, radius, corner)
    if not corner then corner = 'all' end
    radius = (radius * sy) / 1360
    rx = rx - radius * 2
    ry = ry - radius * 2
    x = x + radius
    y = y + radius
 
    if (rx >= 0) and (ry >= 0) then
       dxDrawRectangle(x, y, rx, ry, color)
       dxDrawRectangle(x, y - radius, rx, radius, color)
       dxDrawRectangle(x, y + ry, rx, radius, color)
       dxDrawRectangle(x - radius, y, radius, ry, color)
       dxDrawRectangle(x + rx, y, radius, ry, color)
 
       if corner == 'all' or corner[1] then
          dxDrawCircle(x, y, radius, 180, 270, color, color, 7)
       else 
          dxDrawRectangle(x, y, - radius, - radius, color)
       end
 
       if corner == 'all' or corner[2] then
          dxDrawCircle(x + rx, y, radius, 270, 360, color, color, 7)
       else 
          dxDrawRectangle(x + rx, y-radius,  radius, radius, color)
       end
 
       if corner == 'all' or corner[3] then
          dxDrawCircle(x + rx, y + ry, radius, 0, 90, color, color, 7)
       else 
          dxDrawRectangle(x + rx, y + ry, radius, radius, color)
       end
 
       if corner == 'all' or corner[4] then
          dxDrawCircle(x, y + ry, radius, 90, 180, color, color, 7)
       else 
          dxDrawRectangle(x, y + (ry + radius), - radius, -radius, color)
       end
    end
 end
