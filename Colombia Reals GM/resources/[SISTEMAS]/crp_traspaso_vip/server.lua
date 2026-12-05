local cfg = cfg_traspaso_vip

--- @type table<player, table>
local PendingByBuyer = {}

local function notify(p, msg, r, g, b)
	if isElement(p) and getElementType(p) == "player" then
		outputChatBox(msg, p, r or 255, g or 80, b or 80)
	end
end

local function isVipModel(model)
	model = tonumber(model)
	return model and cfg.vip_models[model] == true
end

local function payerSplit(mode)
	local fee = tonumber(cfg.transfer_fee) or 0
	if mode == cfg.payer_modes.seller then
		return fee, 0
	elseif mode == cfg.payer_modes.buyer then
		return 0, fee
	elseif mode == cfg.payer_modes.split then
		local half = math.floor(fee / 2)
		return half, fee - half
	end
	return 0, 0
end

local function payerDescription(mode)
	if mode == cfg.payer_modes.seller then
		return "Arancel ($" .. tostring(cfg.transfer_fee) .. "): lo paga el vendedor (conductor). El comprador no paga arancel."
	elseif mode == cfg.payer_modes.buyer then
		return "Arancel ($" .. tostring(cfg.transfer_fee) .. "): lo paga el comprador (copiloto), ademas del precio del vehiculo."
	elseif mode == cfg.payer_modes.split then
		local h = math.floor((cfg.transfer_fee or 0) / 2)
		return "Arancel mitad/mitad: vendedor $" .. tostring(h) .. " + comprador $" .. tostring((cfg.transfer_fee or 0) - h) .. "."
	end
	return ""
end

local function bankTake(player, amount, reason)
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return true
	end
	return exports.bank:quitarDinero(player, amount, reason) == true
end

local function bankGive(player, amount)
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return true
	end
	return exports.bank:darDinero(player, amount) == true
end

local function bankBalance(player)
	return tonumber(exports.bank:getDinero(player)) or 0
end

local function sellerHasPending(seller)
	for _, p in pairs(PendingByBuyer) do
		if p.seller == seller then
			return true
		end
	end
	return false
end

local function clearPending(buyer, returnDoc, msgSeller, msgBuyer)
	local p = PendingByBuyer[buyer]
	if not p then
		return
	end
	if isTimer(p.timer) then
		killTimer(p.timer)
	end
	PendingByBuyer[buyer] = nil
	if returnDoc and isElement(p.seller) then
		exports.items:give(p.seller, cfg.item_id, 1)
	end
	if msgSeller and isElement(p.seller) then
		notify(p.seller, msgSeller, 255, 180, 80)
	end
	if msgBuyer and isElement(buyer) then
		notify(buyer, msgBuyer, 255, 180, 80)
	end
end

local function tryExecuteTransfer(p)
	local seller, buyer, veh = p.seller, p.buyer, p.veh
	local sellerChar, buyerChar = p.sellerChar, p.buyerChar
	local vehiclePrice, buyerNeed, sellerNeed = p.vehiclePrice, p.buyerNeed, p.sellerNeed

	if not exports.vehicles:setVehicleCharacterOwner(veh, buyerChar) then
		exports.items:give(seller, cfg.item_id, 1)
		notify(seller, "[Traspaso VIP] No se pudo actualizar el propietario. Documento devuelto.", 255, 0, 0)
		notify(buyer, "[Traspaso VIP] Error al registrar el vehiculo. Solicitud cancelada.", 255, 0, 0)
		return false
	end

	if not bankTake(buyer, buyerNeed, "Traspaso VIP (compra + arancel)") then
		exports.vehicles:setVehicleCharacterOwner(veh, sellerChar)
		exports.items:give(seller, cfg.item_id, 1)
		notify(seller, "[Traspaso VIP] El comprador ya no tiene saldo. Documento devuelto.", 255, 0, 0)
		notify(buyer, "[Traspaso VIP] Saldo insuficiente. Operacion cancelada.", 255, 0, 0)
		return false
	end
	if not bankTake(seller, sellerNeed, "Traspaso VIP (arancel vendedor)") then
		exports.bank:darDinero(buyer, buyerNeed)
		exports.vehicles:setVehicleCharacterOwner(veh, sellerChar)
		exports.items:give(seller, cfg.item_id, 1)
		notify(seller, "[Traspaso VIP] Fondos insuficientes para tu parte del tramite. Documento devuelto.", 255, 0, 0)
		notify(buyer, "[Traspaso VIP] El vendedor no pudo completar el pago del arancel. Operacion cancelada.", 255, 0, 0)
		return false
	end
	if not bankGive(seller, vehiclePrice) then
		exports.bank:darDinero(buyer, buyerNeed)
		if sellerNeed > 0 then
			exports.bank:darDinero(seller, sellerNeed)
		end
		exports.vehicles:setVehicleCharacterOwner(veh, sellerChar)
		exports.items:give(seller, cfg.item_id, 1)
		notify(seller, "[Traspaso VIP] Error al acreditar el precio. Documento devuelto.", 255, 0, 0)
		notify(buyer, "[Traspaso VIP] Error bancario del servidor. Operacion cancelada.", 255, 0, 0)
		return false
	end

	triggerEvent("mecanico:cerradura", buyer, 0)

	notify(seller, "[Traspaso VIP] Tramite completado. Vehiculo #" .. tostring(p.vehicleID) .. " por $" .. tostring(vehiclePrice) .. ".", 0, 255, 100)
	notify(buyer, "[Traspaso VIP] Propiedad del vehiculo #" .. tostring(p.vehicleID) .. ". Se desconto $" .. tostring(vehiclePrice) .. " de tu banco.", 0, 255, 100)
	triggerClientEvent(seller, "crp_traspaso_vip:result", resourceRoot, true, "Traspaso completado.")
	triggerClientEvent(buyer, "crp_traspaso_vip:result", resourceRoot, true, "Has confirmado la compra del vehiculo.")
	return true
end

local function validateParticipants(seller, buyer, veh, slot, vehiclePrice, payerMode, requireItemSlot)
	slot = tonumber(slot)
	vehiclePrice = math.floor(tonumber(vehiclePrice) or 0)
	payerMode = tostring(payerMode or "")

	if requireItemSlot and (not slot or slot < 1) then
		return nil, "[Traspaso VIP] Slot invalido."
	end
	if vehiclePrice < (cfg.min_vehicle_price or 1) or vehiclePrice > (cfg.max_vehicle_price or 999999999999) then
		return nil, "[Traspaso VIP] Precio del vehiculo invalido."
	end
	if payerMode ~= cfg.payer_modes.seller and payerMode ~= cfg.payer_modes.buyer and payerMode ~= cfg.payer_modes.split then
		return nil, "[Traspaso VIP] Modo de pago invalido."
	end

	if requireItemSlot then
		local inv = exports.items:get(seller)
		local it = inv and inv[slot]
		if not it or tonumber(it.item) ~= tonumber(cfg.item_id) then
			return nil, "[Traspaso VIP] No tienes el documento en ese slot."
		end
	end

	if not veh or not isElement(veh) then
		return nil, "[Traspaso VIP] Debes ir de conductor en el vehiculo."
	end
	if getPedOccupiedVehicle(seller) ~= veh then
		return nil, "[Traspaso VIP] Debes ir de conductor en el vehiculo a transferir."
	end
	if getVehicleOccupant(veh, 0) ~= seller then
		return nil, "[Traspaso VIP] Debes ser el conductor (dueno) del vehiculo."
	end

	if not buyer or buyer == seller or getVehicleOccupant(veh, 1) ~= buyer then
		return nil, "[Traspaso VIP] El comprador debe ir de copiloto (asiento delantero derecho)."
	end
	if not exports.players:isLoggedIn(buyer) then
		return nil, "[Traspaso VIP] El comprador no esta logueado."
	end
	if not exports["colocar-vip"]:isPlayerVipColocado(buyer) then
		return nil, "[Traspaso VIP] El comprador debe ser VIP de personaje."
	end

	local model = getElementModel(veh)
	if not isVipModel(model) then
		return nil, "[Traspaso VIP] Este modelo no esta en la lista VIP del tramite."
	end

	local vehicleID = exports.vehicles:getIDFromVehicle(veh)
	if not vehicleID or vehicleID <= 0 then
		return nil, "[Traspaso VIP] Vehiculo no valido o temporal."
	end

	local ownerChar = exports.vehicles:getOwner(veh)
	local sellerChar = tonumber(exports.players:getCharacterID(seller))
	local buyerChar = tonumber(exports.players:getCharacterID(buyer))
	if not sellerChar or not buyerChar then
		return nil, "[Traspaso VIP] Error de personajes."
	end
	if not ownerChar or tonumber(ownerChar) ~= sellerChar then
		return nil, "[Traspaso VIP] No eres el propietario registrado de este vehiculo."
	end
	if tonumber(ownerChar) < 0 then
		return nil, "[Traspaso VIP] No se pueden traspasar vehiculos de faccion con este documento."
	end

	local sellerFee, buyerFee = payerSplit(payerMode)
	local buyerNeed = vehiclePrice + buyerFee
	local sellerNeed = sellerFee

	if bankBalance(buyer) < buyerNeed then
		return nil, "[Traspaso VIP] El comprador no tiene saldo bancario suficiente."
	end
	if bankBalance(seller) < sellerNeed then
		return nil, "[Traspaso VIP] No tienes saldo para tu parte del arancel."
	end

	return {
		slot = slot,
		vehiclePrice = vehiclePrice,
		payerMode = payerMode,
		vehicleID = vehicleID,
		vehicleName = getVehicleName(veh) or "Vehiculo",
		sellerChar = sellerChar,
		buyerChar = buyerChar,
		sellerFee = sellerFee,
		buyerFee = buyerFee,
		buyerNeed = buyerNeed,
		sellerNeed = sellerNeed,
	}, nil
end

addEvent("crp_traspaso_vip:requestTransfer", true)
addEventHandler("crp_traspaso_vip:requestTransfer", resourceRoot, function(slot, vehiclePrice, payerMode)
	local seller = client
	if not isElement(seller) or getElementType(seller) ~= "player" or not exports.players:isLoggedIn(seller) then
		return
	end

	local buyer = getVehicleOccupant(getPedOccupiedVehicle(seller), 1)
	local veh = getPedOccupiedVehicle(seller)
	local data, err = validateParticipants(seller, buyer, veh, slot, vehiclePrice, payerMode, true)
	if not data then
		notify(seller, err, 255, 0, 0)
		if buyer and err and err:find("VIP") then
			notify(buyer, "[Traspaso VIP] Solo usuarios VIP pueden recibir este traspaso.", 255, 200, 0)
		end
		return
	end

	if PendingByBuyer[buyer] then
		notify(seller, "[Traspaso VIP] El comprador ya tiene una solicitud pendiente. Espera o cancela desde su lado.", 255, 160, 0)
		return
	end
	if sellerHasPending(seller) then
		notify(seller, "[Traspaso VIP] Ya tienes una solicitud de traspaso en curso.", 255, 160, 0)
		return
	end

	if not exports.items:take(seller, data.slot) then
		notify(seller, "[Traspaso VIP] No se pudo retirar el documento del inventario.", 255, 0, 0)
		return
	end

	local timeout = tonumber(cfg.confirm_timeout_ms) or 120000
	local expireTick = getTickCount() + timeout
	local sellerName = getPlayerName(seller):gsub("_", " ")
	local payerText = payerDescription(data.payerMode)

	local timerRef = setTimer(function(b)
		local pend = PendingByBuyer[b]
		if not pend then
			return
		end
		local sel = pend.seller
		clearPending(
			b,
			true,
			"[Traspaso VIP] Tiempo agotado: el comprador no confirmo. Se devolvio el documento.",
			"[Traspaso VIP] Solicitud cancelada por tiempo."
		)
		if isElement(b) then
			triggerClientEvent(b, "crp_traspaso_vip:result", resourceRoot, false, "Tiempo agotado.")
		end
		if isElement(sel) then
			triggerClientEvent(sel, "crp_traspaso_vip:result", resourceRoot, false, "El comprador no confirmo a tiempo.")
		end
	end, timeout, 1, buyer)

	PendingByBuyer[buyer] = {
		seller = seller,
		buyer = buyer,
		veh = veh,
		vehicleID = data.vehicleID,
		vehicleName = data.vehicleName,
		vehiclePrice = data.vehiclePrice,
		payerMode = data.payerMode,
		sellerFee = data.sellerFee,
		buyerFee = data.buyerFee,
		buyerNeed = data.buyerNeed,
		sellerNeed = data.sellerNeed,
		sellerChar = data.sellerChar,
		buyerChar = data.buyerChar,
		expireTick = expireTick,
		timer = timerRef,
	}

	notify(seller, "[Traspaso VIP] Solicitud enviada al comprador. Espera su confirmacion (" .. math.floor(timeout / 1000) .. "s).", 0, 200, 255)
	triggerClientEvent(seller, "crp_traspaso_vip:sellerRequestSent", resourceRoot)

	triggerClientEvent(
		buyer,
		"crp_traspaso_vip:buyerPrompt",
		resourceRoot,
		sellerName,
		data.vehicleName,
		data.vehicleID,
		data.vehiclePrice,
		payerText,
		data.buyerNeed,
		data.sellerFee,
		data.vehiclePrice,
		cfg.transfer_fee,
		expireTick
	)
end)

addEvent("crp_traspaso_vip:buyerConfirm", true)
addEventHandler("crp_traspaso_vip:buyerConfirm", resourceRoot, function()
	local buyer = client
	if not isElement(buyer) or getElementType(buyer) ~= "player" then
		return
	end
	local p = PendingByBuyer[buyer]
	if not p then
		notify(buyer, "[Traspaso VIP] No hay ninguna solicitud pendiente.", 255, 0, 0)
		return
	end
	if getTickCount() > p.expireTick then
		clearPending(buyer, true, "[Traspaso VIP] Tiempo agotado. Documento devuelto.", "[Traspaso VIP] Solicitud expirada.")
		triggerClientEvent(buyer, "crp_traspaso_vip:result", resourceRoot, false, "Solicitud expirada.")
		return
	end

	local seller, veh = p.seller, p.veh
	if not isElement(seller) or not isElement(veh) then
		clearPending(buyer, true, "[Traspaso VIP] Solicitud invalida. Documento devuelto.", "[Traspaso VIP] Solicitud cancelada.")
		return
	end

	local data, err = validateParticipants(seller, buyer, veh, 0, p.vehiclePrice, p.payerMode, false)
	if not data then
		clearPending(buyer, true, err or "[Traspaso VIP] Validacion fallida. Documento devuelto.", err or "[Traspaso VIP] Cancelado.")
		triggerClientEvent(buyer, "crp_traspaso_vip:result", resourceRoot, false, "No se pudo confirmar.")
		if isElement(seller) then
			triggerClientEvent(seller, "crp_traspaso_vip:result", resourceRoot, false, "La solicitud fue cancelada.")
		end
		return
	end

	if isTimer(p.timer) then
		killTimer(p.timer)
	end
	PendingByBuyer[buyer] = nil

	local pack = {
		seller = seller,
		buyer = buyer,
		veh = veh,
		vehicleID = p.vehicleID,
		vehiclePrice = p.vehiclePrice,
		buyerNeed = p.buyerNeed,
		sellerNeed = p.sellerNeed,
		sellerChar = p.sellerChar,
		buyerChar = p.buyerChar,
	}
	if not tryExecuteTransfer(pack) then
		return
	end
end)

addEvent("crp_traspaso_vip:buyerReject", true)
addEventHandler("crp_traspaso_vip:buyerReject", resourceRoot, function()
	local buyer = client
	if not isElement(buyer) or getElementType(buyer) ~= "player" then
		return
	end
	if not PendingByBuyer[buyer] then
		return
	end
	local p = PendingByBuyer[buyer]
	clearPending(
		buyer,
		true,
		"[Traspaso VIP] El comprador rechazo la operacion. Se te devolvio el documento.",
		"[Traspaso VIP] Has rechazado el traspaso."
	)
	triggerClientEvent(buyer, "crp_traspaso_vip:result", resourceRoot, false, "Traspaso rechazado.")
	if isElement(p.seller) then
		triggerClientEvent(p.seller, "crp_traspaso_vip:result", resourceRoot, false, "El comprador rechazo el traspaso.")
	end
end)

addEventHandler("onPlayerQuit", root, function()
	local keys = {}
	for b in pairs(PendingByBuyer) do
		keys[#keys + 1] = b
	end
	for _, buyer in ipairs(keys) do
		local p = PendingByBuyer[buyer]
		if p then
			if buyer == source then
				clearPending(
					buyer,
					true,
					"[Traspaso VIP] El comprador se desconecto. Documento devuelto.",
					nil
				)
			elseif p.seller == source then
				clearPending(
					buyer,
					true,
					nil,
					"[Traspaso VIP] El vendedor se desconecto. Solicitud cancelada."
				)
				if isElement(buyer) then
					triggerClientEvent(buyer, "crp_traspaso_vip:result", resourceRoot, false, "El vendedor se desconecto.")
				end
			end
		end
	end
end)
