--[[
    Airdrop — Servidor.
    Crea un airdrop aleatorio en una de las posiciones configuradas (config.lua),
    valida que el jugador esté cerca al reclamarlo, entrega los items, y vuelve a
    aparecer cada AirdropConfig.spawnIntervalMs.
]]

local airdropObject  = nil
local airdropMarker  = nil
local airdropBlip    = nil
local airdropActive  = false

-- Helpers para mandar notificaciones por crp_notify (con fallback a chat si el recurso no está).
local function notifyError(player, msg)
	if exports["crp_notify"] and exports["crp_notify"].AddError then
		exports["crp_notify"]:AddError(player, "Airdrop", msg)
	else
		outputChatBox("[AIRDROP] " .. msg, player, 255, 80, 80)
	end
end

local function notifyInfo(player, msg)
	if exports["crp_notify"] and exports["crp_notify"].AddInfo then
		exports["crp_notify"]:AddInfo(player, "Airdrop", msg)
	else
		outputChatBox("[AIRDROP] " .. msg, player, 200, 200, 0)
	end
end

local function notifySuccess(player, msg)
	if exports["crp_notify"] and exports["crp_notify"].AddSuccess then
		exports["crp_notify"]:AddSuccess(player, "Airdrop", msg)
	else
		outputChatBox("[AIRDROP] " .. msg, player, 0, 255, 0)
	end
end

local function destroyAirdropElements()
	if isElement(airdropMarker) then
		-- Avisar a todos los clientes que despeguen el icono dx_world_markers antes de destruirlo.
		triggerClientEvent(root, "onClientAirdropMarkerRemoved", airdropMarker)
	end
	if isElement(airdropObject) then destroyElement(airdropObject) end
	if isElement(airdropMarker) then destroyElement(airdropMarker) end
	if isElement(airdropBlip)   then destroyElement(airdropBlip)   end
	airdropObject = nil
	airdropMarker = nil
	airdropBlip   = nil
end

local function spawnAirdrop()
	destroyAirdropElements()

	local pos = AirdropConfig.positions[math.random(#AirdropConfig.positions)]
	if not pos then return end

	local x, y, z = pos[1], pos[2], pos[3]

	airdropObject = createObject(AirdropConfig.objectModel, x, y, z)
	airdropMarker = createMarker(x, y, z - 1, "cylinder", 2.0, 0, 255, 0, 120)
	airdropBlip   = createBlip(x, y, z, AirdropConfig.blipIcon)

	if airdropBlip then
		setBlipVisibleDistance(airdropBlip, AirdropConfig.blipVisibleDistance)
	end
	if airdropMarker then
		setElementData(airdropMarker, "isAirdrop", true)
	end

	airdropActive = true

	-- Avisar a todos los clientes para que enganchen el icono visual al marker.
	if airdropMarker then
		triggerClientEvent(root, "onClientAirdropMarkerSpawned", airdropMarker)
	end

	if exports["crp_notify"] and exports["crp_notify"].AddInfo then
		exports["crp_notify"]:AddInfo(root, AirdropConfig.spawnTitle, AirdropConfig.spawnMessage)
	end
end

-- onPlayerResourceStart se dispara cuando el cliente terminó de iniciar el recurso (sus addEvent ya están listos),
-- por eso lo usamos en lugar de onPlayerJoin: evita el warning "event is not added clientside".
addEventHandler("onPlayerResourceStart", root, function(startedResource)
	if startedResource ~= resource then return end
	if airdropActive and isElement(airdropMarker) then
		triggerClientEvent(source, "onClientAirdropMarkerSpawned", airdropMarker)
	end
end)

-- Si un cliente recarga sólo el client.lua (refresh), pide manualmente al server reenviar el marker.
addEvent("onAirdropRequestSync", true)
addEventHandler("onAirdropRequestSync", root, function()
	if airdropActive and isElement(airdropMarker) and client then
		triggerClientEvent(client, "onClientAirdropMarkerSpawned", airdropMarker)
	end
end)

--- Entrega recompensas variables a un jugador según AirdropConfig.rewardSlots.
--- Por cada slot rola una cantidad entre minQty y maxQty y entrega esa cantidad de items.
--- Los IDs se pasan como número (importante para que el inventario/recargas funcionen bien).
local function giveRewards(player)
	if not exports.items or not exports.items.give then
		outputDebugString("[airdrop] exports.items:give no disponible", 1)
		return
	end

	if not AirdropConfig.rewardSlots or #AirdropConfig.rewardSlots == 0 then
		outputDebugString("[airdrop] AirdropConfig.rewardSlots vacío o nil — ¿config.lua cargado?", 1)
		return
	end

	outputServerLog("[airdrop] === giveRewards inicio para " .. tostring(getPlayerName(player)) .. " ===")

	local resumen = {}

	for _, slot in ipairs(AirdropConfig.rewardSlots) do
		local minQty = math.max(0, tonumber(slot.minQty) or 0)
		local maxQty = math.max(minQty, tonumber(slot.maxQty) or minQty)
		local qty = (minQty == maxQty) and minQty or math.random(minQty, maxQty)

		if qty > 0 then
			local itemID   = tonumber(slot.itemID)
			local weaponID = tonumber(slot.weaponID)
			local balas    = tonumber(slot.balas) or 0

			outputServerLog(string.format(
				"[airdrop]   slot=%s itemID=%s weaponID=%s balas=%s qty=%d",
				tostring(slot.name), tostring(itemID), tostring(weaponID), tostring(balas), qty
			))

			for _ = 1, qty do
				local ok, err = exports.items:give(player, itemID, weaponID, slot.name, balas)
				if not ok then
					outputServerLog("[airdrop]   give FALLÓ: " .. tostring(err))
				end
			end
			table.insert(resumen, qty .. "x " .. slot.name)
		end
	end

	if #resumen > 0 then
		notifySuccess(player, "Contenido: " .. table.concat(resumen, ", "))
		outputServerLog("[airdrop] " .. getPlayerName(player) .. " reclamó: " .. table.concat(resumen, ", "))
	else
		outputServerLog("[airdrop] resumen vacío (todos los slots dieron 0)")
	end
end

addEvent("onAirdropClaimed", true)
addEventHandler("onAirdropClaimed", root, function(marker)
	if not airdropActive then return end
	if not isElement(source) or getElementType(source) ~= "player" then return end
	if not isElement(marker) or marker ~= airdropMarker then return end
	if not getElementData(marker, "isAirdrop") then return end

	local px, py, pz = getElementPosition(source)
	local mx, my, mz = getElementPosition(airdropMarker)
	local dist = getDistanceBetweenPoints3D(px, py, pz, mx, my, mz)
	if dist > AirdropConfig.maxClaimDistance then
		notifyError(source, "Estás muy lejos del airdrop para reclamarlo.")
		return
	end

	if getElementData(source, "muerto") then
		notifyError(source, "No puedes reclamar el airdrop mientras estás muerto.")
		return
	end

	-- Anti-cheat: bloquear claim si está dentro de un vehículo.
	if isPedInVehicle(source) then
		notifyError(source, "No puedes reclamar el airdrop estando dentro de un vehículo.")
		return
	end

	airdropActive = false
	destroyAirdropElements()

	giveRewards(source)

	triggerClientEvent(root, "onClientAirdropRemoved", root)
end)

addEventHandler("onResourceStart", resourceRoot, function()
	math.randomseed(getTickCount())
	-- Retraso para dar tiempo a que todos los clientes terminen de cargar este resource y
	-- registren sus addEvent (onClientAirdropMarkerSpawned). Sin esto, al hacer restart en caliente,
	-- el server lanzaría el trigger antes que el cliente haya hecho addEvent y MTA emite el warning
	-- "server triggered clientside event ... but event is not added clientside".
	setTimer(spawnAirdrop, 4000, 1)
	setTimer(spawnAirdrop, AirdropConfig.spawnIntervalMs, 0)
end)

addEventHandler("onResourceStop", resourceRoot, function()
	destroyAirdropElements()
end)
