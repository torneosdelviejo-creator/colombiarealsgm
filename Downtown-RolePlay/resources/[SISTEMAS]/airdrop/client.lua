--[[
    Airdrop — Cliente.
    Dibuja la barra de progreso mientras se está dentro del marker del airdrop.
    Al completarse, envía el evento al servidor para validar y entregar la recompensa.
]]

local progressActive = false
local progress       = 0
local progressMax    = AirdropConfig.claimSeconds
local progressTimer  = nil
local currentMarker  = nil

local attachedMarkers = {}

local screenW, screenH = guiGetScreenSize()

--- Engancha icono dx_world_markers al marker del airdrop.
--- Reintenta si el dx_world_markers aún no terminó de iniciarse al recibir el evento.
local function attachAirdropVisuals(marker, retriesLeft)
	if not isElement(marker) or getElementType(marker) ~= "marker" then
		outputDebugString("[airdrop] attachAirdropVisuals: marker inválido (" .. tostring(marker) .. ")", 2)
		return
	end
	if attachedMarkers[marker] then return end

	-- Ocultar el cilindro verde original.
	setMarkerColor(marker, 0, 255, 0, 0)

	-- Verificar que el recurso dx_world_markers esté corriendo.
	local dxRes = getResourceFromName("dx_world_markers")
	if not dxRes or getResourceState(dxRes) ~= "running" then
		outputDebugString("[airdrop] dx_world_markers NO está running (state=" .. tostring(dxRes and getResourceState(dxRes) or "nil") .. ")", 1)
		retriesLeft = retriesLeft or 5
		if retriesLeft > 0 then
			setTimer(attachAirdropVisuals, 800, 1, marker, retriesLeft - 1)
		end
		return
	end

	local dxw = exports.dx_world_markers
	if not dxw or not dxw.attachWorldIcon then
		outputDebugString("[airdrop] exports.dx_world_markers no disponible aún, reintentando...", 1)
		retriesLeft = retriesLeft or 5
		if retriesLeft > 0 then
			setTimer(attachAirdropVisuals, 500, 1, marker, retriesLeft - 1)
		end
		return
	end

	local opts = AirdropConfig.worldMarker or { label = "AIRDROP" }
	local ok = dxw:attachWorldIcon(marker, opts)
	if not ok then
		outputDebugString("[airdrop] attachWorldIcon devolvió false para marker " .. tostring(marker), 2)
		return
	end
	outputDebugString("[airdrop] attachWorldIcon OK para marker " .. tostring(marker) .. " label=" .. tostring(opts.label))
	attachedMarkers[marker] = true
end

local function detachAirdropVisuals(marker)
	if not marker then return end
	local dxw = exports.dx_world_markers
	if dxw and dxw.detachWorldIcon then
		dxw:detachWorldIcon(marker)
	end
	attachedMarkers[marker] = nil
end

--- Busca y engancha cualquier marker del airdrop que esté streameado.
local function scanAndAttachAirdropMarkers()
	for _, m in ipairs(getElementsByType("marker", root, true)) do
		if getElementData(m, "isAirdrop") and not attachedMarkers[m] then
			attachAirdropVisuals(m)
		end
	end
end

addEvent("onClientAirdropMarkerSpawned", true)
addEventHandler("onClientAirdropMarkerSpawned", root, function(marker)
	if isElement(marker) then
		attachAirdropVisuals(marker)
	else
		-- El marker aún no está streameado al cliente: escaneamos en breve.
		setTimer(scanAndAttachAirdropMarkers, 500, 1)
	end
end)

addEvent("onClientAirdropMarkerRemoved", true)
addEventHandler("onClientAirdropMarkerRemoved", root, function(marker)
	detachAirdropVisuals(marker)
end)

-- Cuando un marker recibe la data isAirdrop (ya streameado), lo enganchamos.
addEventHandler("onClientElementDataChange", root, function(key, _, newVal)
	if key == "isAirdrop" and newVal and getElementType(source) == "marker" then
		attachAirdropVisuals(source)
	end
end)

-- Cuando un marker entra al stream del cliente, revisamos su data.
addEventHandler("onClientElementStreamIn", root, function()
	if getElementType(source) == "marker" and getElementData(source, "isAirdrop") then
		attachAirdropVisuals(source)
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	triggerServerEvent("onAirdropRequestSync", localPlayer)
	scanAndAttachAirdropMarkers()
end)

-- Helpers de notificación (usan crp_notify si está disponible).
-- En el lado cliente la signature es (title, message) — NO se pasa localPlayer,
-- de lo contrario se pinta "userdata: 0x..." como título.
local function notifyError(msg)
	if exports["crp_notify"] and exports["crp_notify"].AddError then
		exports["crp_notify"]:AddError("Airdrop", msg)
	else
		outputChatBox("[AIRDROP] " .. msg, 255, 80, 80)
	end
end

local function notifyInfo(msg)
	if exports["crp_notify"] and exports["crp_notify"].AddInfo then
		exports["crp_notify"]:AddInfo("Airdrop", msg)
	else
		outputChatBox("[AIRDROP] " .. msg, 200, 200, 0)
	end
end

local function notifySuccess(msg)
	if exports["crp_notify"] and exports["crp_notify"].AddSuccess then
		exports["crp_notify"]:AddSuccess("Airdrop", msg)
	else
		outputChatBox("[AIRDROP] " .. msg, 0, 255, 0)
	end
end

local function stopProgress(notifyFn, message)
	if progressTimer and isTimer(progressTimer) then
		killTimer(progressTimer)
	end
	progressTimer  = nil
	progressActive = false
	progress       = 0
	currentMarker  = nil
	removeEventHandler("onClientRender", root, drawProgressBar)
	if notifyFn and message then
		notifyFn(message)
	end
end

function drawProgressBar()
	if not progressActive then return end
	local width, height = 300, 25
	local x, y = (screenW - width) / 2, screenH - 150
	local pct  = math.min(progress / progressMax, 1)

	dxDrawRectangle(x, y, width, height, tocolor(0, 0, 0, 180))
	dxDrawRectangle(x + 2, y + 2, (width - 4) * pct, height - 4, tocolor(0, 200, 0, 220))
	dxDrawText(
		string.format("Reclamando Airdrop... %d%%", pct * 100),
		x, y, x + width, y + height,
		tocolor(255, 255, 255, 255),
		1, "default-bold", "center", "center"
	)
end

local function updateProgress()
	if not progressActive then return end
	progress = progress + 1
	if progress >= progressMax then
		local markerToSend = currentMarker
		stopProgress()
		triggerServerEvent("onAirdropClaimed", localPlayer, markerToSend)
		notifySuccess("¡Has reclamado el airdrop exitosamente!")
	end
end

addEventHandler("onClientMarkerHit", root, function(hitPlayer, matchingDimension)
	if hitPlayer ~= localPlayer or not matchingDimension then return end
	if not getElementData(source, "isAirdrop") then return end
	if progressActive then return end

	if getElementData(localPlayer, "muerto") then
		notifyError("No puedes reclamar el airdrop mientras estás muerto.")
		return
	end

	if isPedInVehicle(localPlayer) then
		notifyInfo("Bájate del vehículo para reclamar el airdrop.")
		return
	end

	progressActive = true
	progress       = 0
	currentMarker  = source
	addEventHandler("onClientRender", root, drawProgressBar)
	progressTimer = setTimer(updateProgress, 1000, progressMax)
end)

addEventHandler("onClientMarkerLeave", root, function(leavePlayer, matchingDimension)
	if leavePlayer ~= localPlayer or not matchingDimension then return end
	if not progressActive or source ~= currentMarker then return end
	stopProgress(notifyInfo, "Cancelaste la recolección del airdrop.")
end)

-- Si se sube a un vehículo durante la recolección, se cancela.
addEventHandler("onClientPlayerVehicleEnter", localPlayer, function()
	if progressActive then
		stopProgress(notifyInfo, "Cancelaste la recolección (subiste a un vehículo).")
	end
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
	if progressActive then
		stopProgress(notifyError, "Cancelaste la recolección (muerte).")
	end
end)

addEvent("onClientAirdropRemoved", true)
addEventHandler("onClientAirdropRemoved", root, function()
	if progressActive then
		stopProgress()
	end
	for m in pairs(attachedMarkers) do
		detachAirdropVisuals(m)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if progressActive then
		stopProgress()
	end
	for m in pairs(attachedMarkers) do
		detachAirdropVisuals(m)
	end
end)
