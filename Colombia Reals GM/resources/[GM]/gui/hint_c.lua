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
local defaultWidth = 360
local width = defaultWidth
local height = 70
local x = ( screenX - width ) / 2
local y = screenY - height - 60
local line_height = 16

--

local title, text, icon, color, start, duration
local hintRenderAttached = false

local function renderHint()
	if not (start and duration) then
		if hintRenderAttached then
			removeEventHandler("onClientRender", root, renderHint)
			hintRenderAttached = false
		end
		return
	end

	local tick = getTickCount()

	-------------------------------------------------
	-- 🔥 TERMINAR
	-------------------------------------------------
	if tick > start + duration then

		title = nil
		text = nil
		icon = nil
		color = nil
		start = nil
		duration = nil
		if hintRenderAttached then
			removeEventHandler("onClientRender", root, renderHint)
			hintRenderAttached = false
		end
		return
	end

	-------------------------------------------------
	-- 🔥 ALPHA INICIAL MÁS FUERTE
	-------------------------------------------------
	local alpha = 225

	-------------------------------------------------
	-- 🔥 FADE MÁS RÁPIDO
	-------------------------------------------------
	local fadeStart = start + (duration * 0.25)

	if tick > fadeStart then

		local progress =
			(start + duration - tick) /
			(duration * 0.75)

		alpha = 225 * progress
	end

	-------------------------------------------------
	-- 🔥 LIMITAR
	-------------------------------------------------
	alpha = math.max(0, math.min(225, alpha))

	-------------------------------------------------
	-- 🔥 PANEL
	-------------------------------------------------
	dxDrawRoundedRectangle(
		x - 5,
		y - 5,
		width + 10,
		height + 10,
		tocolor(
			color[1],
			color[2],
			color[3],
			alpha
		),
		8
	)



	-------------------------------------------------
	-- 🔥 ICONO
	-------------------------------------------------
	dxDrawImage(
		x,
		y + (height - 64) / 2,
		64,
		64,
		"images/" .. icon .. ".png",
		0,
		0,
		0,
		tocolor(255,255,255,alpha),
		true
	)

	-------------------------------------------------
	-- 🔥 TITULO
	-------------------------------------------------
	dxDrawText(
		title,
		x + 65,
		y,
		x + width,
		y + 18,
		tocolor(255,255,255,alpha),
		1.5,
		"default-bold",
		"left",
		"top",
		true,
		false,
		true
	)

	-------------------------------------------------
	-- 🔥 TEXTO
	-------------------------------------------------
	dxDrawText(
		text,
		x + 60,
		y + 25,
		x + width,
		y + height,
		tocolor(255,255,255,alpha),
		1.2,
		"default-bold",
		"left",
		"top",
		true,
		true,
		true
	)
end

--

function hint( ti, te, ic, dur )
	if ic == 1 then  
		icon = "okay"
		color = { 0, 0, 0, 255 }
	elseif ic == 2 then
		icon = "warning"
		color = { 0, 0, 0, 193 }
	elseif ic == 3 then
		icon = "error"
		color = { 0, 0, 0, 255 }
	else
		icon = "info"
		color = { 0, 0, 0, 190 }   
	end
	
	start = getTickCount( )
	if type( dur ) ~= "number" or dur < 500 then
		duration = 10000
	else
		duration = dur
	end
	
	title = ti
	text = te

	if not hintRenderAttached then
		addEventHandler("onClientRender", root, renderHint)
		hintRenderAttached = true
	end
	
	return true
end

addEvent( "gui:hint", true )
addEventHandler( "gui:hint", getLocalPlayer( ), hint )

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
