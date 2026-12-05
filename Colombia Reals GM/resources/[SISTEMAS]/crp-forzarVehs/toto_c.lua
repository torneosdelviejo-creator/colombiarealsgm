local sx, sy = guiGetScreenSize()
local panelW, panelH = 460, 260
local panelX = sx / 2 - panelW / 2
local panelY = sy / 2 - panelH / 2

local panelYStart = -panelH
local panelYEnd = panelY

local mostrar = false
local clickCooldown = false
local cantidadCables = 0
local precioUnitario = 0

local anim = 0
local animState = "none"
local animSpeed = 0.08

local fontToto = dxCreateFont("sfprodisplay-bold.ttf", 10)

local VENTA_POS = {2467.7451171875, -944.3759765625, 80.090087890625}
local NPC_INTERACT_DIST = 5

local marker = createMarker(
	VENTA_POS[1], VENTA_POS[2], VENTA_POS[3] - 1,
	"cylinder", 2, 0, 0, 255, 0
)

local WORLD_MARKER_OPTS = {
	label = "COMPRADOR DE CABLES",
	subLabel = "Click en el NPC",
	labelScale = 1.15,
	labelColor = {120, 255, 120, 255},
	subLabelColor = {200, 255, 200, 255},
	auraRGB = {0, 200, 80},
	maxDrawDist = 55,
	floorAuraDist = 35,
	showFloorAura = true,
	zOffset = 1.35,
	bounce = 0.25,
	floorRadius = 1.15,
	floorRadiusPulse = 0.28,
	rotationSpeed = 0.9,
}

local function formatMoney(amount)
	local value = tostring(math.floor(tonumber(amount) or 0))
	local formatted = ""
	local count = 0

	for i = #value, 1, -1 do
		count = count + 1
		formatted = value:sub(i, i) .. formatted
		if count % 3 == 0 and i > 1 then
			formatted = "." .. formatted
		end
	end

	return "$" .. formatted
end

local function attachWorldMarker(retriesLeft)
	if not isElement(marker) then return end

	local dxRes = getResourceFromName("dx_world_markers")
	if not dxRes or getResourceState(dxRes) ~= "running" then
		retriesLeft = retriesLeft or 5
		if retriesLeft > 0 then
			setTimer(attachWorldMarker, 800, 1, retriesLeft - 1)
		end
		return
	end

	local dxw = exports.dx_world_markers
	if not dxw or not dxw.attachWorldIcon then
		retriesLeft = retriesLeft or 5
		if retriesLeft > 0 then
			setTimer(attachWorldMarker, 500, 1, retriesLeft - 1)
		end
		return
	end

	dxw:attachWorldIcon(marker, WORLD_MARKER_OPTS)
end

local function detachWorldMarker()
	if not isElement(marker) then return end

	local dxw = exports.dx_world_markers
	if dxw and dxw.detachWorldIcon then
		dxw:detachWorldIcon(marker)
	end
end

local function abrirPanel()
	mostrar = true
	anim = 0
	animState = "fadeIn"
	showCursor(true)
	addEventHandler("onClientRender", root, renderPanel)
end

addEventHandler("onClientClick", root, function(button, state, _, _, _, _, _, clicked)
	if button ~= "left" or state ~= "up" then return end
	if not isElement(clicked) or getElementType(clicked) ~= "ped" then return end
	if getElementData(clicked, "forzarVehs:npc") ~= true then return end
	if mostrar or isPedInVehicle(localPlayer) then return end

	local px, py, pz = getElementPosition(localPlayer)
	local nx, ny, nz = getElementPosition(clicked)
	if getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) > NPC_INTERACT_DIST then return end

	triggerServerEvent("forzarVehs:requestVentaInfo", localPlayer)
end)

bindKey("backspace", "down", function()
	if mostrar then
		closePanel()
	end
end)

function closePanel()
	if not mostrar then return end
	animState = "fadeOut"
end

addEvent("forzarVehs:ventaInfo", true)
addEventHandler("forzarVehs:ventaInfo", root, function(cantidad, precio)
	if mostrar then return end

	cantidadCables = tonumber(cantidad) or 0
	precioUnitario = tonumber(precio) or 0

	if cantidadCables <= 0 then
		outputChatBox("[FORZAR] No tienes cables para vender.", 255, 120, 120)
		return
	end

	abrirPanel()
end)

addEvent("ventaCablesCorrecta", true)
addEventHandler("ventaCablesCorrecta", root, function(cantidad, total)
	setPedAnimation(localPlayer, "GANGS", "prtial_hndshk_biz_01", 1500, false, false, false, false)
	outputChatBox(
		"[FORZAR] Venta completada: " .. tostring(cantidad or 0) .. " cable(s) por " .. formatMoney(total or 0) .. ".",
		120, 255, 120
	)
	closePanel()
end)

function renderPanel()
	if animState == "fadeIn" then
		anim = anim + animSpeed
		if anim >= 1 then
			anim = 1
			animState = "opened"
		end
	elseif animState == "fadeOut" then
		anim = anim - animSpeed
		if anim <= 0 then
			anim = 0
			animState = "none"
			mostrar = false
			showCursor(false)
			removeEventHandler("onClientRender", root, renderPanel)
			return
		end
	end

	local currentY = panelYStart + (panelYEnd - panelYStart) * anim
	local alpha = anim * 255
	local total = cantidadCables * precioUnitario

	dxDrawRoundedRectangle(panelX, currentY, panelW, panelH, tocolor(15, 15, 15, alpha), 8)

	dxDrawText("Venta de cables robados",
		panelX, currentY + 18, panelX + panelW, currentY + 52,
		tocolor(255, 255, 255, alpha), 1, fontToto, "center", "center"
	)

	dxDrawText("Cables en inventario: " .. cantidadCables,
		panelX, currentY + 58, panelX + panelW, currentY + 88,
		tocolor(200, 200, 200, alpha), 1, fontToto, "center", "center"
	)

	dxDrawText("Precio por cable: " .. formatMoney(precioUnitario),
		panelX, currentY + 92, panelX + panelW, currentY + 122,
		tocolor(200, 200, 200, alpha), 1, fontToto, "center", "center"
	)

	dxDrawText("Total a recibir: " .. formatMoney(total),
		panelX, currentY + 132, panelX + panelW, currentY + 168,
		tocolor(120, 255, 120, alpha), 1.05, fontToto, "center", "center"
	)

	local bx, by, bw, bh = panelX + 90, currentY + 190, 280, 44
	dxDrawRoundedRectangle(bx, by, bw, bh, tocolor(0, 150, 0, alpha), 10)

	dxDrawText("VENDER TODO (" .. cantidadCables .. ")",
		bx, by, bx + bw, by + bh,
		tocolor(255, 255, 255, alpha), 1, fontToto, "center", "center"
	)

	if isCursorShowing() and animState == "opened" then
		local mx, my = getCursorPosition()
		mx, my = mx * sx, my * sy

		if mx >= bx and mx <= bx + bw and my >= by and my <= by + bh then
			if getKeyState("mouse1") and not clickCooldown then
				clickCooldown = true
				triggerServerEvent("vender:cables", localPlayer)
				setTimer(function() clickCooldown = false end, 1200, 1)
			end
		end
	end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	attachWorldMarker()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	detachWorldMarker()
end)

local forzarSound = nil

addEvent("forzar:sonidoStart", true)
addEventHandler("forzar:sonidoStart", root, function()
	if forzarSound and isElement(forzarSound) then
		stopSound(forzarSound)
	end
	forzarSound = playSound("sounds/sound.mp3", true)
end)

addEvent("forzar:sonidoStop", true)
addEventHandler("forzar:sonidoStop", root, function()
	if forzarSound and isElement(forzarSound) then
		stopSound(forzarSound)
		forzarSound = nil
	end
end)

local cortarSound = nil

addEvent("cortar:sonidoStart", true)
addEventHandler("cortar:sonidoStart", root, function()
	if cortarSound and isElement(cortarSound) then
		stopSound(cortarSound)
	end
	cortarSound = playSound("sounds/sound corte.mp3", true)
	setSoundVolume(cortarSound, 0.7)
end)

addEvent("cortar:sonidoStop", true)
addEventHandler("cortar:sonidoStop", root, function()
	if cortarSound and isElement(cortarSound) then
		stopSound(cortarSound)
		cortarSound = nil
	end
end)

function dxDrawRoundedRectangle(x, y, rx, ry, color, radius, borderColor, borderSize)
	borderColor = borderColor or tocolor(0, 0, 0, 0)
	borderSize = borderSize or 0
	if borderSize > 0 then
		drawRoundedShape(x - borderSize, y - borderSize, rx + borderSize * 2, ry + borderSize * 2, borderColor, radius + borderSize)
	end
	drawRoundedShape(x, y, rx, ry, color, radius)
end

function drawRoundedShape(x, y, rx, ry, color, radius)
	rx = rx - radius * 2
	ry = ry - radius * 2
	x = x + radius
	y = y + radius

	if rx >= 0 and ry >= 0 then
		dxDrawRectangle(x, y, rx, ry, color)
		dxDrawRectangle(x, y - radius, rx, radius, color)
		dxDrawRectangle(x, y + ry, rx, radius, color)
		dxDrawRectangle(x - radius, y, radius, ry, color)
		dxDrawRectangle(x + rx, y, radius, ry, color)
		dxDrawCircle(x, y, radius, 180, 270, color, color, 7)
		dxDrawCircle(x + rx, y, radius, 270, 360, color, color, 7)
		dxDrawCircle(x + rx, y + ry, radius, 0, 90, color, color, 7)
		dxDrawCircle(x, y + ry, radius, 90, 180, color, color, 7)
	end
end
