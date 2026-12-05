local INACTIVE_MONTHS = 5
local SALE_LIMIT = 220
local INACTIVE_LIMIT = 160

local SPACE_PRICE = {
	house5 = 1000000000,
	garage5 = false,
	garaje_premium = false,
	house18 = 800000000,
	house22 = 1300000000,
	sd = 1500000000,
	house8 = 1500000000,
	house11 = 5000000000,
	atrium = false,
	house6 = false,
	house14 = 1000000000,
	house15 = 800000000,
	house29 = 1500000000,
	container = false,
	house1 = 1000000000,
	house12 = 1200000000,
	garage1 = 1000000000,
	garage2 = 800000000,
	garage4 = 500000000,
	house28 = 1200000000,
	room5 = 400000000,
	house10 = 1000000000,
	house3 = 800000000,
	house4 = 800000000,
	local19 = 25000000000,
}

local function spaceKey(ix, iy, iz, iint)
	ix, iy, iz, iint = tonumber(ix), tonumber(iy), tonumber(iz), tonumber(iint)
	if not ix or not iy or not iz then
		return
	end
	local best, bestD
	for name, pos in pairs(interiorPositions) do
		if type(pos) == "table" and tonumber(pos.interior) == iint then
			local dx = (tonumber(pos.x) or 0) - ix
			local dy = (tonumber(pos.y) or 0) - iy
			local dz = (tonumber(pos.z) or 0) - iz
			local d = dx * dx + dy * dy + dz * dz
			if not bestD or d < bestD then
				best, bestD = tostring(name):lower(), d
			end
		end
	end
	return best
end

function propiedadEspacio(ix, iy, iz, iint)
	local key = spaceKey(ix, iy, iz, iint)
	if type(key) == "string" then
		key = key:lower()
	end
	if not key or SPACE_PRICE[key] == nil then
		return nil, key, "Este espacio no se vende."
	end
	if SPACE_PRICE[key] == false then
		if key == "garage5" or key == "garaje_premium" then
			return nil, key, "Los garajes VIP no se venden."
		end
		return nil, key, "Este espacio no se puede vender."
	end
	return SPACE_PRICE[key], key, nil
end

local function applySpace(row, packed)
	local price, key, why = propiedadEspacio(row.insideX or row.ix, row.insideY or row.iy, row.insideZ or row.iz, row.insideInterior or row.iint)
	packed.space = key
	packed.sellable = price ~= nil
	packed.block = why
	if price then
		packed.price = price
		packed.refund = math.floor(price * 0.8)
	end
	return packed
end

local function logged(player)
	return isElement(player) and exports.players:isLoggedIn(player)
end

local function packRow(row, status, owner, lastLogin)
	return {
		id = tonumber(row.interiorID),
		name = tostring(row.interiorName or "Interior"),
		tipo = tonumber(row.interiorType) or 1,
		price = tonumber(row.interiorPrice) or 0,
		refund = tonumber(row.interiorPriceCompra) or 0,
		ox = tonumber(row.outsideX) or 0,
		oy = tonumber(row.outsideY) or 0,
		oz = tonumber(row.outsideZ) or 0,
		ix = tonumber(row.insideX) or 0,
		iy = tonumber(row.insideY) or 0,
		iz = tonumber(row.insideZ) or 0,
		iint = tonumber(row.insideInterior) or 0,
		status = status,
		owner = owner,
		lastLogin = lastLogin,
	}
end

local function worldDoor(interiorID, depth)
	depth = (depth or 0) + 1
	if depth > 8 then
		return
	end
	local id = tonumber(interiorID)
	if not id then
		return
	end
	local sql = exports.sql:query_assoc_single("SELECT outsideX, outsideY, outsideZ, outsideDimension, interiorName FROM interiors WHERE interiorID = " .. id)
	if not sql then
		return
	end
	if tonumber(sql.outsideDimension) == 0 then
		return tonumber(sql.outsideX), tonumber(sql.outsideY), tonumber(sql.outsideZ), tostring(sql.interiorName or "Interior")
	end
	return worldDoor(sql.outsideDimension, depth)
end

local function hasLoan(interiorID)
	local sql = exports.sql:query_assoc_single("SELECT prestamoID FROM prestamos WHERE tipo = 2 AND pagado < cantidad AND objetoID = " .. tonumber(interiorID))
	return sql and sql.prestamoID
end

local function armarioAbierto(interiorID)
	interiorID = tonumber(interiorID)
	if not interiorID or interiorID <= 0 then
		return false
	end
	local mueblesRes = getResourceFromName("muebles")
	if mueblesRes and getResourceState(mueblesRes) == "running" and exports.muebles and exports.muebles.hasOpenArmarioInInterior then
		return exports.muebles:hasOpenArmarioInInterior(interiorID)
	end
	for _, p in ipairs(getElementsByType("player")) do
		if isElement(p) and exports.players:isLoggedIn(p) then
			if tonumber(getElementData(p, "muebleID")) and getElementDimension(p) == interiorID then
				return true, getPlayerName(p)
			end
		end
	end
	return false
end

local function isInactiveOwner(characterID)
	characterID = tonumber(characterID)
	if not characterID or characterID <= 0 then
		return false
	end
	local who = exports.sql:query_assoc_single("SELECT userID FROM characters WHERE characterID = " .. characterID)
	local userID = who and tonumber(who.userID)
	if not userID then
		return true
	end
	local check = exports.sql:query_assoc_single(
		"SELECT 1 AS ok FROM (SELECT MAX(lastLogin) AS lastSeen FROM characters WHERE userID = " .. userID .. ") t WHERE t.lastSeen IS NULL OR t.lastSeen = '0000-00-00 00:00:00' OR t.lastSeen < DATE_SUB(NOW(), INTERVAL " .. INACTIVE_MONTHS .. " MONTH)"
	)
	return check ~= nil
end

local function canAccessPropiedad(player, interiorID)
	interiorID = tonumber(interiorID)
	if not logged(player) or not interiorID then
		return false
	end
	local sql = exports.sql:query_assoc_single(
		"SELECT characterID, idasociado, insideX, insideY, insideZ, insideInterior FROM interiors WHERE interiorID = " .. interiorID
	)
	if not sql then
		return false
	end
	local charID = tonumber(exports.players:getCharacterID(player))
	local ownerID = tonumber(sql.characterID) or 0
	if charID and ownerID == charID then
		return true
	end
	local assoc = tonumber(sql.idasociado) or 0
	if charID and assoc > 0 then
		local parent = exports.sql:query_assoc_single("SELECT characterID FROM interiors WHERE interiorID = " .. assoc)
		if parent and tonumber(parent.characterID) == charID then
			return true
		end
	end
	local hasKey = false
	pcall(function()
		local items = exports.items:get(player)
		if type(items) ~= "table" then
			return
		end
		for _, it in ipairs(items) do
			if tonumber(it.item) == 2 and tonumber(it.value) == interiorID then
				hasKey = true
				break
			end
		end
	end)
	if hasKey then
		return true
	end
	if ownerID > 0 and isInactiveOwner(ownerID) then
		local price = propiedadEspacio(sql.insideX, sql.insideY, sql.insideZ, sql.insideInterior)
		if price then
			return true
		end
	end
	return false
end

local function playerNivel(player)
	local ok, nivel = pcall(function()
		return exports.GMCore:getNivel(exports.players:getCharacterID(player))
	end)
	if ok then
		return tonumber(nivel) or 0
	end
	return 99
end

local function moneyText(n)
	n = math.floor(tonumber(n) or 0)
	local neg = n < 0
	n = math.abs(n)
	local s = tostring(n)
	local k
	while true do
		s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return (neg and "-$" or "$") .. s:gsub(",", ".")
end

local function buyCost(player, price)
	price = tonumber(price) or 0
	if hasObjectPermissionTo(player, "command.vip", false) then
		return math.floor(price * 0.75)
	end
	return math.floor(price)
end

local function sendPanel(player)
	if not logged(player) then
		return
	end
	local charID = tonumber(exports.players:getCharacterID(player))
	if not charID then
		return
	end

	local sale = {}
	local inactive = exports.sql:query_assoc(
		"SELECT i.interiorID, i.interiorName, i.interiorPrice, i.interiorPriceCompra, i.interiorType, i.outsideX, i.outsideY, i.outsideZ, i.insideX, i.insideY, i.insideZ, i.insideInterior, i.characterID, c.characterName, u.lastSeen AS lastLogin FROM interiors i INNER JOIN characters c ON c.characterID = i.characterID INNER JOIN (SELECT userID, MAX(lastLogin) AS lastSeen FROM characters GROUP BY userID) u ON u.userID = c.userID WHERE i.characterID > 0 AND (u.lastSeen IS NULL OR u.lastSeen = '0000-00-00 00:00:00' OR u.lastSeen < DATE_SUB(NOW(), INTERVAL "
			.. INACTIVE_MONTHS
			.. " MONTH)) ORDER BY u.lastSeen ASC"
	) or {}
	for _, row in ipairs(inactive) do
		if tonumber(row.characterID) ~= charID then
			local packed = applySpace(row, packRow(row, "inactive", row.characterName, row.lastLogin))
			if packed.sellable then
				packed.pay = buyCost(player, packed.price)
				sale[#sale + 1] = packed
			end
		end
	end

	local mine = {}
	local seen = {}
	local function addMine(row, status)
		local id = tonumber(row and row.interiorID)
		if not id or seen[id] then
			return
		end
		seen[id] = true
		mine[#mine + 1] = applySpace(row, packRow(row, status or "mine"))
	end

	-- Igual que /setintowner: dueño = interiors.characterID, sin filtrar tipo.
	local own = exports.sql:query_assoc(
		"SELECT interiorID, interiorName, interiorPrice, interiorPriceCompra, interiorType, outsideX, outsideY, outsideZ, insideX, insideY, insideZ, insideInterior, idasociado FROM interiors WHERE characterID = "
			.. charID
			.. " ORDER BY interiorType ASC, interiorName ASC"
	) or {}
	for _, row in ipairs(own) do
		addMine(row, "mine")
	end

	local ownedIds = {}
	for id in pairs(seen) do
		ownedIds[#ownedIds + 1] = id
	end
	if #ownedIds > 0 then
		local linked = exports.sql:query_assoc(
			"SELECT interiorID, interiorName, interiorPrice, interiorPriceCompra, interiorType, outsideX, outsideY, outsideZ, insideX, insideY, insideZ, insideInterior FROM interiors WHERE idasociado IN ("
				.. table.concat(ownedIds, ",")
				.. ")"
		) or {}
		for _, row in ipairs(linked) do
			addMine(row, "mine")
		end
	end

	pcall(function()
		local items = exports.items:get(player)
		if type(items) ~= "table" then
			return
		end
		local keyIds = {}
		local keySet = {}
		for _, it in ipairs(items) do
			if tonumber(it.item) == 2 then
				local vid = tonumber(it.value)
				if vid and vid > 0 and not seen[vid] and not keySet[vid] then
					keySet[vid] = true
					keyIds[#keyIds + 1] = vid
				end
			end
		end
		if #keyIds == 0 then
			return
		end
		local keyed = exports.sql:query_assoc(
			"SELECT interiorID, interiorName, interiorPrice, interiorPriceCompra, interiorType, outsideX, outsideY, outsideZ, insideX, insideY, insideZ, insideInterior FROM interiors WHERE interiorID IN ("
				.. table.concat(keyIds, ",")
				.. ")"
		) or {}
		for _, row in ipairs(keyed) do
			addMine(row, "mine")
		end
	end)

	local money = 0
	local bank = 0
	pcall(function()
		money = tonumber(exports.players:getMoney(player)) or 0
	end)
	pcall(function()
		bank = tonumber(getElementData(player, "banco")) or 0
	end)

	triggerClientEvent(player, "propiedades:data", player, {
		sale = sale,
		mine = mine,
		money = money,
		bank = bank,
		inactiveMonths = INACTIVE_MONTHS,
		insideId = tonumber(getElementDimension(player)) or 0,
	})
end

addEvent("propiedades:request", true)
addEventHandler("propiedades:request", root, function()
	if client ~= source or not logged(client) then
		return
	end
	sendPanel(client)
end)

addEvent("propiedades:locate", true)
addEventHandler("propiedades:locate", root, function(interiorID)
	if client ~= source or not logged(client) then
		return
	end
	interiorID = tonumber(interiorID)
	if not interiorID or not canAccessPropiedad(client, interiorID) then
		return
	end
	local x, y, z, name = worldDoor(interiorID)
	if not x then
		outputChatBox("No se pudo localizar ese interior.", client, 255, 80, 80)
		return
	end
	triggerClientEvent(client, "propiedades:gps", client, x, y, z, name, interiorID)
	outputChatBox("GPS: " .. tostring(name) .. "  ·  ID " .. interiorID, client, 255, 90, 150)
end)

addEvent("propiedades:buy", true)
addEventHandler("propiedades:buy", root, function(interiorID)
	if client ~= source or not logged(client) then
		return
	end
	local player = client
	interiorID = tonumber(interiorID)
	if not interiorID then
		return
	end
	local sql = exports.sql:query_assoc_single("SELECT * FROM interiors WHERE interiorID = " .. interiorID)
	if not sql then
		outputChatBox("Ese interior ya no existe.", player, 255, 80, 80)
		return
	end
	if (tonumber(sql.characterID) or 0) <= 0 then
		outputChatBox("Este interior no tiene dueño y no entra en la venta.", player, 255, 80, 80)
		return
	end
	local salePrice, _, why = propiedadEspacio(sql.insideX, sql.insideY, sql.insideZ, sql.insideInterior)
	if not salePrice then
		outputChatBox(why or "Este espacio no se vende.", player, 255, 80, 80)
		return
	end
	if playerNivel(player) < 3 then
		outputChatBox("Necesitas nivel 3 para comprar interiores. Usa /objetivos.", player, 255, 80, 80)
		return
	end
	local ownerID = tonumber(sql.characterID) or 0
	if ownerID > 0 then
		if not isInactiveOwner(ownerID) then
			outputChatBox("Esa propiedad no está a la venta.", player, 255, 80, 80)
			sendPanel(player)
			return
		end
		if hasLoan(interiorID) then
			outputChatBox("Ese interior tiene un préstamo activo y no se puede reclamar.", player, 255, 80, 80)
			return
		end
		local abierto, quien = armarioAbierto(interiorID)
		if abierto then
			outputChatBox("No se puede reclamar: hay un armario abierto" .. (quien and (" (" .. quien .. ")") or "") .. ".", player, 255, 80, 80)
			return
		end
		solicitarVentaInterior(interiorID)
	elseif ownerID ~= 0 then
		outputChatBox("Esa propiedad no está a la venta.", player, 255, 80, 80)
		return
	end

	sql = exports.sql:query_assoc_single("SELECT * FROM interiors WHERE interiorID = " .. interiorID)
	if not sql or tonumber(sql.characterID) ~= 0 then
		outputChatBox("No se pudo dejar el interior en venta.", player, 255, 80, 80)
		sendPanel(player)
		return
	end

	if not getInterior(interiorID) then
		outputChatBox("El interior aún se está cargando. Inténtalo en unos segundos.", player, 255, 80, 80)
		return
	end
	local coste = buyCost(player, salePrice)
	if tonumber(sql.interiorPrice) ~= salePrice then
		exports.sql:query_free("UPDATE interiors SET interiorPrice = " .. salePrice .. " WHERE interiorID = " .. interiorID)
		local loaded = getInterior(interiorID)
		if loaded then
			loaded.price = salePrice
			if isElement(loaded.outside) and (tonumber(loaded.characterID) or 0) <= 0 then
				setElementData(loaded.outside, "price", salePrice)
			end
		end
	end
	if coste <= 0 then
		outputChatBox("Precio inválido.", player, 255, 80, 80)
		return
	end
	if not exports.players:takeMoney(player, coste) then
		outputChatBox("No tienes " .. moneyText(coste) .. " en efectivo.", player, 255, 80, 80)
		return
	end
	realizarCompra(player, interiorID, coste)
	sendPanel(player)
end)

addEvent("propiedades:sell", true)
addEventHandler("propiedades:sell", root, function(interiorID)
	if client ~= source or not logged(client) then
		return
	end
	local player = client
	interiorID = tonumber(interiorID)
	if not interiorID then
		return
	end
	local interior = getInterior(interiorID)
	if not interior then
		outputChatBox("Interior no cargado. Prueba de nuevo en un momento.", player, 255, 80, 80)
		return
	end
	local charID = tonumber(exports.players:getCharacterID(player))
	if tonumber(interior.characterID) ~= charID then
		outputChatBox("Este interior no te pertenece.", player, 255, 80, 80)
		sendPanel(player)
		return
	end
	if not isElement(interior.inside) then
		outputChatBox("Ese interior aún no está cargado.", player, 255, 80, 80)
		return
	end
	local ix, iy, iz = getElementPosition(interior.inside)
	local salePrice, _, why = propiedadEspacio(ix, iy, iz, getElementInterior(interior.inside))
	if not salePrice then
		outputChatBox(why or "Este espacio no se puede vender.", player, 255, 80, 80)
		return
	end
	local abierto, quien = armarioAbierto(interiorID)
	if abierto then
		outputChatBox("No puedes vender: " .. (quien and (quien .. " tiene un armario abierto.") or "hay un armario abierto."), player, 255, 80, 80)
		return
	end
	if hasLoan(interiorID) then
		outputChatBox("No puedes vender un interior con préstamo. Anúlalo o págalo en F1.", player, 255, 80, 80)
		return
	end

	pcall(function()
		triggerEvent("onGuardarMuebles", player, player)
	end)

	if not exports.sql:query_free("UPDATE interiors SET characterID = 0 WHERE interiorID = " .. interiorID) then
		outputChatBox("Error MySQL al poner el interior en venta.", player, 255, 80, 80)
		return
	end

	interior.characterID = 0
	if isElement(interior.outside) then
		setElementData(interior.outside, "type", interior.type)
		setElementData(interior.outside, "price", interior.price)
		setElementData(interior.outside, "characterID", 0)
		removeElementData(interior.outside, "characterName")
	end
	pcall(function()
		exports.GMCore:addLogMessage("sellint", "Interior ID " .. tostring(interiorID) .. " vendido desde panel (" .. getPlayerName(player) .. ")")
	end)

	local result = exports.sql:query_assoc("SELECT interiorID, idasociado FROM interiors WHERE idasociado = " .. interiorID) or {}
	for _, value2 in ipairs(result) do
		if tonumber(value2.idasociado) and tonumber(value2.idasociado) >= 1 and tonumber(value2.interiorID) ~= interiorID then
			outputChatBox("Se te ha quitado la llave del interior " .. value2.interiorID .. " por estar asociado al que has vendido.", player, 0, 255, 0)
			pcall(function()
				exports.items:take2(player, 2, value2.interiorID)
			end)
			pcall(function()
				exports.admin:anularLlaves(tonumber(value2.interiorID), 2)
			end)
		end
	end
	pcall(function()
		exports.items:take2(player, 2, interiorID)
	end)
	pcall(function()
		exports.admin:anularLlaves(tonumber(interiorID), 2)
	end)
	if isElement(interior.blip) then
		destroyElement(interior.blip)
		interior.blip = nil
	end
	if isElement(interior.outside) then
		local ox, oy, oz = getElementPosition(interior.outside)
		local oInt = getElementInterior(interior.outside)
		local oDim = getElementDimension(interior.outside)
		for _, value in ipairs(getElementsByType("player")) do
			if exports.players:isLoggedIn(value) and getElementDimension(value) == interiorID then
				setElementPosition(value, ox, oy, oz)
				setElementInterior(value, oInt)
				setElementDimension(value, oDim)
			end
		end
	end
	pcall(function()
		exports.shops:clearDimension(interiorID)
	end)

	local pay = math.floor(salePrice * 0.8)
	if pay > 0 then
		exports.players:giveMoney(player, pay)
	end
	outputChatBox("Has puesto en venta " .. tostring(interior.name) .. " y recibiste $" .. tostring(pay) .. ".", player, 80, 255, 140)
	sendPanel(player)
end)

local previewRestore = {}

local function endPreviewWarp(player, freezeAfter)
	local saved = previewRestore[player]
	previewRestore[player] = nil
	if isElement(player) then
		removeElementData(player, "propiedades:preview")
	end
	if not isElement(player) then
		return
	end
	if saved then
		setElementInterior(player, saved.int)
		setElementDimension(player, saved.dim)
		setElementPosition(player, saved.x, saved.y, saved.z)
		setElementRotation(player, saved.rx, saved.ry, saved.rz)
		setElementAlpha(player, saved.alpha or 255)
		setCameraInterior(player, saved.int)
		if saved.attached then
			for el, alpha in pairs(saved.attached) do
				if isElement(el) then
					setElementAlpha(el, alpha or 255)
				end
			end
		end
	else
		setElementAlpha(player, 255)
	end
	setElementFrozen(player, freezeAfter == true)
	triggerClientEvent(player, "propiedades:previewBack", player, getElementInterior(player))
end

local function startPreviewWarp(player, interiorID)
	interiorID = tonumber(interiorID)
	if not logged(player) or not interiorID then
		return
	end
	if isPedInVehicle(player) then
		outputChatBox("Sal del vehículo para ver el preview 3D.", player, 255, 180, 80)
		return
	end
	local interior = getInterior(interiorID)
	if not interior or not isElement(interior.inside) then
		outputChatBox("Ese interior aún no está cargado.", player, 255, 80, 80)
		return
	end
	if not previewRestore[player] then
		local x, y, z = getElementPosition(player)
		local rx, ry, rz = getElementRotation(player)
		previewRestore[player] = {
			x = x, y = y, z = z,
			rx = rx, ry = ry, rz = rz,
			int = getElementInterior(player),
			dim = getElementDimension(player),
			alpha = getElementAlpha(player),
			frozen = isElementFrozen(player),
		}
	end
	setElementData(player, "propiedades:preview", true)
	local ix, iy, iz = getElementPosition(interior.inside)
	local iint = getElementInterior(interior.inside)
	local idim = getElementDimension(interior.inside)
	local heading = tonumber(getElementData(interior.inside, "insideVehRZ")) or 0
	local rad = math.rad(heading)
	local ox, oy = -math.sin(rad) * 2.3, math.cos(rad) * 2.3
	if math.abs(ox) < 0.05 and math.abs(oy) < 0.05 then
		ox, oy = 1.7, 1.5
	end
	local lx, ly, lz = ix + ox, iy + oy, iz
	local saved = previewRestore[player]
	setElementFrozen(player, true)
	setElementAlpha(player, 0)
	setPedWeaponSlot(player, 0)
	saved.attached = saved.attached or {}
	local stuck = getAttachedElements(player)
	if stuck then
		for i = 1, #stuck do
			local el = stuck[i]
			if isElement(el) then
				saved.attached[el] = getElementAlpha(el)
				setElementAlpha(el, 0)
			end
		end
	end
	setElementPosition(player, lx, ly, lz)
	setElementInterior(player, iint)
	setElementDimension(player, idim)
	setCameraInterior(player, iint)
	triggerClientEvent(player, "propiedades:previewGo", player, {
		id = interiorID,
		ix = lx,
		iy = ly,
		iz = lz,
		iint = iint,
		dim = idim,
		heading = heading,
	})
end

addEvent("propiedades:preview", true)
addEventHandler("propiedades:preview", root, function(interiorID)
	if client ~= source then
		return
	end
	if not canAccessPropiedad(client, interiorID) then
		return
	end
	startPreviewWarp(client, interiorID)
end)

addEvent("propiedades:previewEnd", true)
addEventHandler("propiedades:previewEnd", root, function(freezeAfter)
	if client ~= source then
		return
	end
	if not previewRestore[client] then
		return
	end
	endPreviewWarp(client, freezeAfter == true)
end)

addEventHandler("onPlayerQuit", root, function()
	previewRestore[source] = nil
end)

