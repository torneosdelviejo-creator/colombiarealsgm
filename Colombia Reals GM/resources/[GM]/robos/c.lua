local sw, sh = guiGetScreenSize()

local hacking = false
local hackVehicle = nil

local markerPos = 0
local markerDir = 1

local targetPos = 0.3

local hits = 0
local fails = 0

local font =
	dxCreateFont(
		"files/font.ttf",
		12
	) or "default-bold"

-------------------------------------------------
-- 🔥 ABRIR
-------------------------------------------------
addEvent(
	"vehrobo:startHack",
	true
)

addEventHandler(
	"vehrobo:startHack",
	root,

	function(vehicle)

		if hacking then
			return
		end

		hacking = true
		hackVehicle = vehicle

		markerPos = 0
		markerDir = 1

		targetPos =
			math.random(20,70) / 100

		hits = 0
		fails = 0

		showCursor(false)

		addEventHandler(
			"onClientRender",
			root,
			renderHack
		)

		bindKey(
			"space",
			"down",
			hackPress
		)
	end
)

-------------------------------------------------
-- 🔥 RENDER
-------------------------------------------------
function renderHack()

	if not hacking then
		return
	end

	dxDrawRectangle(
		0,
		0,
		sw,
		sh,
		tocolor(0,0,0,170)
	)

	local w, h =
		600,
		250

	local x =
		(sw - w) / 2

	local y =
		(sh - h) / 2

	-------------------------------------------------
	-- 🔥 PANEL
	-------------------------------------------------
	dxDrawRoundedRectangle(
		x,
		y,
		w,
		h,
		tocolor(15,15,15,245),
		12
	)

	dxDrawText(
		"CONECTANDO CABLES",
		x,
		y + 20,
		x + w,
		y + 60,
		tocolor(255,255,255),
		1.2,
		font,
		"center",
		"center"
	)

	dxDrawText(
		"ESPACIO EN ZONA ROJA",
		x,
		y + 55,
		x + w,
		y + 90,
		tocolor(200,200,200),
		1,
		font,
		"center",
		"center"
	)

	-------------------------------------------------
	-- 🔥 BARRA
	-------------------------------------------------
	local barW =
		w - 120

	local barH =
		40

	local barX =
		x + 60

	local barY =
		y + 120

	dxDrawRoundedRectangle(
		barX,
		barY,
		barW,
		barH,
		tocolor(30,30,30,255),
		8
	)

	-------------------------------------------------
	-- 🔥 ZONA ROJA
	-------------------------------------------------
	local zoneW =
		barW * 0.15

	local zoneX =
		barX
		+
		(barW - zoneW)
		*
		targetPos

	dxDrawRoundedRectangle(
		zoneX,
		barY,
		zoneW,
		barH,
		tocolor(200,40,40,220),
		8
	)

	-------------------------------------------------
	-- 🔥 MOVIMIENTO
	-------------------------------------------------
	markerPos =
		markerPos
		+
		(0.012 * markerDir)

	if markerPos >= 1 then
		markerPos = 1
		markerDir = -1
	elseif markerPos <= 0 then
		markerPos = 0
		markerDir = 1
	end

	local markerX =
		barX
		+
		(barW * markerPos)

	dxDrawRectangle(
		markerX - 2,
		barY - 10,
		4,
		barH + 20,
		tocolor(255,255,255)
	)

	-------------------------------------------------
	-- 🔥 INFO
	-------------------------------------------------
	dxDrawText(
		"Conexiones: "..hits.."/3",
		x,
		y + 185,
		x + w,
		y + 220,
		tocolor(0,255,120),
		1,
		font,
		"center",
		"center"
	)

	dxDrawText(
		"Errores: "..fails.."/3",
		x,
		y + 210,
		x + w,
		y + 240,
		tocolor(255,80,80),
		1,
		font,
		"center",
		"center"
	)
end

-------------------------------------------------
-- 🔥 PRESIONAR
-------------------------------------------------
function hackPress()

	if not hacking then
		return
	end

	local w =
		600

	local barW =
		w - 120

	local zoneStart =
		targetPos

	local zoneEnd =
		targetPos + 0.15

	if markerPos >= zoneStart
	and markerPos <= zoneEnd then

		hits = hits + 1

		playSoundFrontEnd(45)

		targetPos =
			math.random(15,75) / 100

		if hits >= 3 then

			finishHack(true)
		end

	else

		fails = fails + 1

		playSoundFrontEnd(40)

		if fails >= 3 then

			finishHack(false)
		end
	end
end

-------------------------------------------------
-- 🔥 FINALIZAR
-------------------------------------------------
function finishHack(success)

	hacking = false

	unbindKey(
		"space",
		"down",
		hackPress
	)

	removeEventHandler(
		"onClientRender",
		root,
		renderHack
	)

	triggerServerEvent(
		"vehrobo:resultado",
		localPlayer,
		hackVehicle,
		success
	)
end

-------------------------------------------------
-- 🔥 RECT REDONDEADO
-------------------------------------------------
function dxDrawRoundedRectangle(x, y, w, h, color, radius)

	dxDrawRectangle(
		x + radius,
		y,
		w - (radius * 2),
		h,
		color
	)

	dxDrawRectangle(
		x,
		y + radius,
		radius,
		h - (radius * 2),
		color
	)

	dxDrawRectangle(
		x + w - radius,
		y + radius,
		radius,
		h - (radius * 2),
		color
	)

	dxDrawCircle(
		x + radius,
		y + radius,
		radius,
		180,
		270,
		color,
		color
	)

	dxDrawCircle(
		x + w - radius,
		y + radius,
		radius,
		270,
		360,
		color,
		color
	)

	dxDrawCircle(
		x + radius,
		y + h - radius,
		radius,
		90,
		180,
		color,
		color
	)

	dxDrawCircle(
		x + w - radius,
		y + h - radius,
		radius,
		0,
		90,
		color,
		color
	)
end