local sx, sy = guiGetScreenSize()
local panelW, panelH = 480, 500
local panelX, panelY = (sx - panelW)/2, (sy - panelH)/2

local panelTex = dxCreateTexture("modules/kit_bienvenida/assets/rectangle.png", "dxt5")
local btnTex = dxCreateTexture("modules/kit_bienvenida/assets/button.png", "dxt5")
local logoTex = dxCreateTexture("modules/kit_bienvenida/assets/logo.png", "dxt5")

local fontMain = dxCreateFont("modules/kit_bienvenida/assets/sfprodisplay-bold.ttf", 10)
local fontTitle = dxCreateFont("modules/kit_bienvenida/assets/sfprodisplay-bold.ttf", 12)

local logoW, logoH = 140, 140

local btnW, btnH = 160, 60

local isOpen = false
local anim = 0
local animState = "none"
local animSpeed = 0.08

local panelYStart = sy
local panelYEnd = panelY

function openStarterKitPanel()
    if isOpen then return end
    isOpen = true
    anim = 0
    animState = "fadeIn"
    showCursor(true)
    addEventHandler("onClientRender", root, drawStarterPanel)
end

function closeStarterKitPanel()
    if not isOpen then return end
    anim = 1
    animState = "fadeOut"
end

function drawStarterPanel()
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
            isOpen = false
            showCursor(false)
            removeEventHandler("onClientRender", root, drawStarterPanel)
            return
        end
    end

    local currentY = panelYStart + (panelYEnd - panelYStart) * anim
    local alpha = anim * 255

    dxDrawImage(panelX, currentY, panelW, panelH, panelTex, 0, 0, 0, tocolor(255,255,255,alpha))

    dxDrawImage(panelX + (panelW - logoW)/2, currentY + 20, logoW, logoH, logoTex, 0, 0, 0, tocolor(255,255,255,alpha))

    dxDrawText("Kit de Bienvenida", panelX, currentY + 170, panelX + panelW, 0,
        tocolor(255,255,255,alpha), 1, fontTitle, "center")

    local nombreJugador = getPlayerName(localPlayer):gsub("_", " ")
    dxDrawText(nombreJugador, panelX, currentY + 205, panelX + panelW, 0,
        tocolor(255,0,0,alpha), 1, fontMain, "center")

    dxDrawText("¡Nos alegra mucho que te hayas unido!\nRecibe tu primer vehiculo y dinero para comenzar tu aventura.",
        panelX + 40, currentY + 230, panelX + panelW - 40, currentY + 330,
        tocolor(220,220,220,alpha), 1, fontMain, "center", "top")

    local claimY = currentY + panelH - btnH - 30
    local closeY = currentY + panelH - btnH - 30

    local claimX = panelX + panelW/2 - btnW - 10
    local closeX = panelX + panelW/2 + 10

    dxDrawImage(claimX, claimY, btnW, btnH, btnTex, 0, 0, 0, tocolor(255,255,255,alpha))
    dxDrawText("Reclamar", claimX, claimY, claimX + btnW, claimY + btnH,
        tocolor(255,255,255,alpha), 1, fontMain, "center", "center")

    dxDrawImage(closeX, closeY, btnW, btnH, btnTex, 0, 0, 0, tocolor(255,255,255,alpha))
    dxDrawText("Cerrar", closeX, closeY, closeX + btnW, closeY + btnH,
        tocolor(255,255,255,alpha), 1, fontMain, "center", "center")

    _claimX, _claimY = claimX, claimY
    _closeX, _closeY = closeX, closeY
end

addEventHandler("onClientClick", root, function(b, s, cx, cy)
    if not isOpen or b ~= "left" or s ~= "down" then return end
    if cx >= _claimX and cx <= _claimX + btnW and cy >= _claimY and cy <= _claimY + btnH then
        triggerServerEvent("starterkit:claimKit", localPlayer)
        closeStarterKitPanel()
    end
    if cx >= _closeX and cx <= _closeX + btnW and cy >= _closeY and cy <= _closeY + btnH then
        closeStarterKitPanel()
    end
end)

addEvent("starterkit:openPanel", true)
addEventHandler("starterkit:openPanel", root, openStarterKitPanel)

addEvent("starterkit:closePanel", true)
addEventHandler("starterkit:closePanel", root, closeStarterKitPanel)

local kitWorldAttached = {}

local KIT_WORLD_MARKER_OPTS = {
	label = "Reclama tu kit inicial aqui",
	subLabel = "▼",
	labelScale = 1.05,
	subLabelScale = 1.45,
	labelColor = { 255, 255, 255, 255 },
	subLabelColor = { 255, 70, 70, 255 },
	subLabelGap = 6,
	subLabelBounce = 0.2,
	auraRGB = { 220, 35, 45 },
	maxDrawDist = 45,
	floorAuraDist = 30,
	showFloorAura = true,
	zOffset = 1.5,
	bounce = 0.18,
	floorRadius = 1.1,
	floorRadiusPulse = 0.3,
	rotationSpeed = 0.9,
}

function isStarterKitWorldMarker(marker)
	return isElement(marker)
		and getElementType(marker) == "marker"
		and getElementData(marker, "starterkit:worldMarker") == true
end

function attachStarterKitWorldMarker(marker, retriesLeft)
	if not isStarterKitWorldMarker(marker) or kitWorldAttached[marker] then
		return
	end

	local dxRes = getResourceFromName("dx_world_markers")
	if not dxRes or getResourceState(dxRes) ~= "running" then
		retriesLeft = retriesLeft or 5
		if retriesLeft > 0 then
			setTimer(attachStarterKitWorldMarker, 500, 1, marker, retriesLeft - 1)
		end
		return
	end

	local dxw = exports.dx_world_markers
	if not dxw or not dxw.attachWorldIcon then
		retriesLeft = retriesLeft or 5
		if retriesLeft > 0 then
			setTimer(attachStarterKitWorldMarker, 500, 1, marker, retriesLeft - 1)
		end
		return
	end

	if dxw:attachWorldIcon(marker, KIT_WORLD_MARKER_OPTS) then
		kitWorldAttached[marker] = true
	end
end

function detachStarterKitWorldMarker(marker)
	if marker == nil then
		return
	end
	local dxw = exports.dx_world_markers
	if dxw and dxw.detachWorldIcon then
		dxw:detachWorldIcon(marker)
	end
	kitWorldAttached[marker] = nil
end

function scanStarterKitMarkers()
	for _, marker in ipairs(getElementsByType("marker", root, true)) do
		if isStarterKitWorldMarker(marker) then
			attachStarterKitWorldMarker(marker)
		end
	end
end

addEventHandler("onClientElementStreamIn", root, function()
	if isStarterKitWorldMarker(source) then
		attachStarterKitWorldMarker(source)
	end
end)

addEventHandler("onClientElementStreamOut", root, function()
	if isStarterKitWorldMarker(source) then
		detachStarterKitWorldMarker(source)
	end
end)

addEventHandler("onClientElementDestroy", root, function()
	if kitWorldAttached[source] then
		detachStarterKitWorldMarker(source)
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	setTimer(scanStarterKitMarkers, 400, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for marker in pairs(kitWorldAttached) do
		detachStarterKitWorldMarker(marker)
	end
end)