--[[
    Validación de licencia por IP.
    La lógica del inventario solo se activa si authorized == true.
]]
local API_VALIDATE = "https://backend.realsstore.shop/api/validate"
local PRODUCT_ID = "5"

-- 429/502/503: rate limit o saturación; reintentar en frío antes de parar el recurso.
local LICENSE_HTTP_RETRYABLE = { [429] = true, [502] = true, [503] = true }
local LICENSE_RETRY_DELAYS_MS = { 45000, 90000, 120000, 180000, 300000 }

local INV_SLOTS_BASE = 20
local INV_SLOTS_VIP = 30
local INV_CAP_BASE = 40
local INV_CAP_VIP = 60

local function playerHasInventoryVip(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	local res = getResourceFromName("colocar-vip")
	if res and getResourceState(res) == "running" then
		local ok, has = pcall(function()
			return exports["colocar-vip"]:playerHasVipTier(player, 1)
		end)
		if ok and has then
			return true
		end
		return false
	end
	return getElementData(player, "vip_tier1") == true
end

function getPlayerInventorySlotCap(player)
	if playerHasInventoryVip(player) then
		return INV_SLOTS_VIP
	end
	return INV_SLOTS_BASE
end

function getPlayerInventoryItemCap(player)
	if playerHasInventoryVip(player) then
		return INV_CAP_VIP
	end
	return INV_CAP_BASE
end

local function countShownWardrobe(player)
	local raw = getElementData(player, "crp_inv_wardrobe")
	if type(raw) == "string" then
		raw = fromJSON(raw)
	end
	if type(raw) ~= "table" then
		return 0
	end
	local n = 0
	for i = 1, #raw do
		local entry = raw[i]
		if type(entry) == "table" and type(entry.id) == "string" and entry.held ~= true and entry.held ~= 1 then
			n = n + 1
		end
	end
	if n == 0 then
		for key, entry in pairs(raw) do
			if type(key) == "string" and type(entry) == "table" and entry.held ~= true and entry.held ~= 1 then
				n = n + 1
			end
		end
	end
	return n
end

function getPlayerInventorySlotsFree(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return 0
	end
	local used = 0
	local res = getResourceFromName("items")
	if res and getResourceState(res) == "running" then
		local ok, n = pcall(function()
			return exports.items:countGroupedInventorySlots(player)
		end)
		if ok and tonumber(n) then
			used = tonumber(n)
		end
	end
	if (getPlayerMoney(player) or 0) > 0 then
		used = used + 1
	end
	used = used + countShownWardrobe(player)
	return math.max(0, getPlayerInventorySlotCap(player) - used)
end

local function notifyInventoryFull(player, used, cap, kind)
	used = tonumber(used) or 0
	cap = tonumber(cap) or getPlayerInventoryItemCap(player)
	local msg = kind == "slots"
		and ("No tienes slots libres (" .. used .. "/" .. cap .. ").")
		or ("No tienes espacio (" .. used .. "/" .. cap .. ").")
	exports["crp_notify"]:AddDefault(player, "error", "Inventario", msg)
end

local function httpShouldRetry(info)
    if info and info.success then
        return false
    end
    local code = info and tonumber(info.statusCode)
    return code and LICENSE_HTTP_RETRYABLE[code] == true
end

local function getPublicIP(cb, attempt)
    attempt = attempt or 1
    fetchRemote("https://api.ipify.org?format=json", {
        queueName = "crp_inventory_ipify",
        connectionAttempts = 2,
        connectTimeout = 15000,
    }, function(data, info)
        if info.success and data then
            local d = fromJSON(data)
            cb(d and d.ip and d.ip or "127.0.0.1")
            return
        end
        if httpShouldRetry(info) and attempt <= #LICENSE_RETRY_DELAYS_MS then
            local ms = LICENSE_RETRY_DELAYS_MS[attempt]
            outputDebugString(
                "[crp_inventory] IP pública: HTTP " .. tostring(info.statusCode) .. " (límite/servidor). Reintento "
                    .. tostring(attempt) .. "/" .. tostring(#LICENSE_RETRY_DELAYS_MS) .. " en " .. tostring(ms / 1000) .. "s.",
                2
            )
            setTimer(function()
                getPublicIP(cb, attempt + 1)
            end, ms, 1)
            return
        end
        outputDebugString("[crp_inventory] IP pública no disponible, usando 127.0.0.1 para validar.", 2)
        cb("127.0.0.1")
    end)
end

local function validateLicense(onSuccess)
    local cfg = LicenseConfig
    if not cfg or not cfg.license_key or not cfg.port or not cfg.user_id then
        outputDebugString("[crp_inventory] Licencia: Falta license_key, port o user_id en license_config.lua", 1)
        stopResource(getThisResource())
        return
    end
    local function postValidate(publicIP, attempt)
        attempt = attempt or 1
        -- "ip" debe enviarse como "15.204.179.39:22003" (IP:puerto)
        local ipWithPort = publicIP .. ":" .. tostring(cfg.port)
        local body = toJSON({
            license_key = cfg.license_key,
            port = cfg.port,
            ip = ipWithPort,
            product_id = PRODUCT_ID,
            user_id = cfg.user_id,
        })
        body = string.sub(body, 2, -2)
        fetchRemote(API_VALIDATE, {
            postData = body,
            method = "POST",
            headers = { ["Content-Type"] = "application/json" },
            queueName = "crp_inventory_license",
            connectionAttempts = 2,
            connectTimeout = 20000,
        }, function(data, info)
            if info.success and data then
                local d = fromJSON(data)
                if d and d.authorized == true then
                    outputDebugString("[crp_inventory] ✓ Licencia válida. Inventario activado.")
                    onSuccess()
                else
                    outputDebugString("[crp_inventory] ✗ Licencia inválida: " .. tostring(d and d.message or "no autorizado"), 1)
                    stopResource(getThisResource())
                end
                return
            end
            if httpShouldRetry(info) and attempt <= #LICENSE_RETRY_DELAYS_MS then
                local ms = LICENSE_RETRY_DELAYS_MS[attempt]
                outputDebugString(
                    "[crp_inventory] Validación licencia: HTTP " .. tostring(info.statusCode) .. ". Reintento "
                        .. tostring(attempt) .. "/" .. tostring(#LICENSE_RETRY_DELAYS_MS) .. " en " .. tostring(ms / 1000) .. "s.",
                    2
                )
                setTimer(function()
                    postValidate(publicIP, attempt + 1)
                end, ms, 1)
                return
            end
            outputDebugString("[crp_inventory] ✗ Error de conexión: " .. tostring(info and info.statusCode or "?"), 1)
            stopResource(getThisResource())
        end)
    end

    getPublicIP(function(publicIP)
        postValidate(publicIP, 1)
    end)
end

-- El cliente los pide al arrancar el recurso, antes de que termine la licencia.
-- El hotbar dispara estos al sacar un arma. Si no existen aquí, el AC patea con invalidEvent (#4)
-- aunque el handler real esté en items.
addEvent("crp_inventory:hotbarWeapon", true)
addEvent("crp_inventory:hotbarDeathStash", true)
addEvent("crp_inventory:noticeStore", true)
addEvent("crp_inventory:noticeDrop", true)
addEvent("crp_inventory:noticeClear", true)
addEvent("crp_inventory:noticeFetch", true)
addEvent("crp_inventory:evidenceOpen", true)
addEvent("crp_inventory:evidenceDeliver", true)
addEvent("crp_inventory:cacheoRoleOpen", false)

-- ========== LÓGICA DEL INVENTARIO (solo se ejecuta tras validación exitosa) ==========
local function startInventoryLogic()
local Cooldown = {}
local MAX_KEYS = 250

local function countPhysicalNormalSlots(items)
	local total = 0
	if type(items) ~= "table" then
		return 0
	end
	for _, it in ipairs(items) do
		local itemId = tonumber(it and it.item)
		if itemId and itemId ~= 1 and itemId ~= 2 then
			total = total + 1
		end
	end
	return total
end

local function hasSpaceForItem(player, itemToAdd)
	local items = exports["items"]:get(player) or {}
	local itemId = tonumber(itemToAdd and itemToAdd.item)
	if itemId == 1 or itemId == 2 then
		local used = 0
		for _, it in ipairs(items) do
			local id = tonumber(it.item)
			if id == 1 or id == 2 then
				used = used + 1
			end
		end
		return used < MAX_KEYS
	end
	return countPhysicalNormalSlots(items) < getPlayerInventoryItemCap(player)
end

local function normalizeItemValue(it)
	if not it then return nil end
	if it.item == 29 or it.item == 43 then return tonumber(it.value) end
	return it.value
end

local function matchesItemSignature(a, b)
	return exports["items"]:itemsMatchForQuantity(a, b)
end

local function isOnCooldown(player, key, ms)
    local now = getTickCount()
    Cooldown[player] = Cooldown[player] or {}
    local t = Cooldown[player][key] or 0
    if now - t < ms then return true end
    Cooldown[player][key] = now
    return false
end

addEventHandler("onPlayerQuit", root, function()
    Cooldown[source] = nil
end)

-- /cachear lo maneja policia y panel-interactivo; ellos disparan "inventory->show_target_items"
addEvent("crp_inventory:cacheoCash", true)
addEventHandler("crp_inventory:cacheoCash", resourceRoot, function(target)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not isElement(target) or getElementType(target) ~= "player" or target == client then return end
	local px, py, pz = getElementPosition(client)
	local tx, ty, tz = getElementPosition(target)
	local veh, veh2 = getPedOccupiedVehicle(client), getPedOccupiedVehicle(target)
	if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) > 4 and not (veh and veh == veh2) then
		return
	end
	triggerClientEvent(client, "crp_inventory:cacheoCash", resourceRoot, getPlayerMoney(target) or 0)
end)

addEvent("crp_inventory:cacheoKeys", true)
addEventHandler("crp_inventory:cacheoKeys", resourceRoot, function(target, kind)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not isElement(target) or getElementType(target) ~= "player" or target == client then return end
	kind = tonumber(kind) or 0
	if kind ~= 0 and kind ~= 1 and kind ~= 2 then return end
	local px, py, pz = getElementPosition(client)
	local tx, ty, tz = getElementPosition(target)
	local veh, veh2 = getPedOccupiedVehicle(client), getPedOccupiedVehicle(target)
	if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) > 8 and not (veh and veh == veh2) then
		return
	end
	local list = {}
	local items = exports.items and exports.items:get(target) or {}
	for _, row in pairs(items or {}) do
		if type(row) == "table" then
			local id = tonumber(row.item or row.itemID)
			if (id == 1 or id == 2) and (kind == 0 or id == kind) then
				list[#list + 1] = {
					item = id,
					value = row.value,
					name = row.name,
					value2 = row.value2,
					index = tonumber(row.index),
				}
			end
		end
	end
	triggerClientEvent(client, "crp_inventory:cacheoKeyBank", resourceRoot, list)
end)
addEvent("inventory->send", true)
addEventHandler("inventory->send", resourceRoot, function(slot, target)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
    if isOnCooldown(client, "send", 600) then return end
	local item = exports["items"]:get(client)[slot]
	if not item then return end
	local other, name = exports["players"]:getFromName(client, target)
	if not isElement(other) then return end
	if client == other then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No puedes enviarte un objeto a ti mismo.")
		return
	end
	local client_x, client_y, client_z = getElementPosition(client)
	local other_x, other_y, other_z = getElementPosition(other)
	if getDistanceBetweenPoints3D(client_x, client_y, client_z, other_x, other_y, other_z) > 2 then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "Estás demasiado lejos del jugador.")
		return
	end
	local given = exports["items"]:transferMatchingItems(client, other, item, 1)
	if (tonumber(given) or 0) < 1 then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "Ocurrió un error al enviar el objeto.")
		return
	end
	exports["chat"]:me(client, "envía un objeto a " .. name .. ".")
	exports["chat"]:me(other, "recibe un objeto de " .. getPlayerName(client) .. ".")
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
	triggerClientEvent(other, "inventory->update_items", resourceRoot)
end)

local ObjectsTimer = {}

local function compactGroundItem(it)
	if not it then
		return nil
	end
	local row = {
		item = it.item,
		value = it.value,
		name = it.name,
		value2 = it.value2,
	}
	if tonumber(it.item) == 200 and tonumber(it.index) then
		row.index = tonumber(it.index)
	end
	return row
end

local function groundStackCount(entry)
	return math.max(1, tonumber(entry and entry.quantity) or 1)
end

local function groundItemSignature(it)
	if not it then
		return ""
	end
	return tostring(it.item)
		.. "|" .. tostring(normalizeItemValue(it))
		.. "|" .. tostring(it.name or "")
		.. "|" .. tostring(it.value2 or "")
		.. (tonumber(it.item) == 200 and ("|" .. tostring(it.index or "")) or "")
end

local function buildGroundStacks(itemList)
	local stacks, order = {}, {}
	for i = 1, #itemList do
		local it = itemList[i]
		if it then
			local sig = groundItemSignature(it)
			if not stacks[sig] then
				stacks[sig] = {
					item = it.item,
					value = it.value,
					name = it.name,
					value2 = it.value2,
					quantity = 0,
				}
				order[#order + 1] = sig
			end
			stacks[sig].quantity = stacks[sig].quantity + 1
		end
	end
	local result = {}
	for i = 1, #order do
		result[#result + 1] = stacks[order[i]]
	end
	return result
end

local function flattenGroundStacks(object_items)
	local flat = {}
	for i = 1, #object_items do
		local entry = object_items[i]
		local count = groundStackCount(entry)
		for _ = 1, count do
			flat[#flat + 1] = compactGroundItem(entry)
		end
	end
	return flat
end

local function mergeGroundStacks(existing, addedItems)
	local flat = flattenGroundStacks(existing)
	for i = 1, #addedItems do
		flat[#flat + 1] = compactGroundItem(addedItems[i])
	end
	return buildGroundStacks(flat)
end

local function takeFromGroundStack(object_items, index, amount)
	local entry = object_items[index]
	if not entry then
		return 0
	end
	local qty = groundStackCount(entry)
	amount = math.min(math.max(1, tonumber(amount) or 1), qty)
	entry.quantity = qty - amount
	if entry.quantity <= 0 then
		table.remove(object_items, index)
	end
	return amount
end

local function giveGroundStackToPlayer(player, entry, amount)
	if not entry or amount < 1 then
		return false
	end
	local ok = exports["items"]:giveMany(player, {
		{
			item = entry.item,
			val = entry.value,
			name = entry.name,
			value2 = entry.value2,
			transferFromItemIndex = entry.index,
			count = amount,
		},
	})
	return ok == true
end

local function purgeGroundEvidence(object)
	if not isElement(object) or not exports.sql or not exports.sql.query_free then
		return
	end
	local items = getElementData(object, "items") or {}
	for i = 1, #items do
		local it = items[i]
		local tray = tonumber(it and it.item) == 200 and tonumber(it.index) or nil
		if tray then
			exports.sql:query_free("DELETE FROM crp_evidence WHERE tray_index = " .. tray)
		end
	end
end

local function scheduleGroundBoxCleanup(object)
	ObjectsTimer[object] = setTimer(function()
		if ObjectsTimer[object] and isTimer(ObjectsTimer[object]) then
			killTimer(ObjectsTimer[object])
		end
		ObjectsTimer[object] = nil
		if isElement(object) then
			purgeGroundEvidence(object)
			destroyElement(object)
		end
	end, 60000, 1)
end

local function createGroundBoxAt(player, x, y, z, stacks)
	local object = createObject(1220, x, y, z - 0.5)
	setElementFrozen(object, true)
	setElementDimension(object, getElementDimension(player))
	setElementInterior(object, getElementInterior(player))
	setElementData(object, "items", stacks)
	scheduleGroundBoxCleanup(object)
	return object
end

local function destroyGroundBoxIfEmpty(dropObject)
	if not isElement(dropObject) then
		return
	end
	local object_items = getElementData(dropObject, "items") or {}
	if #object_items == 0 then
		if ObjectsTimer[dropObject] and isTimer(ObjectsTimer[dropObject]) then
			killTimer(ObjectsTimer[dropObject])
			ObjectsTimer[dropObject] = nil
		end
		destroyElement(dropObject)
	end
end

addEvent("inventory->drop", true)
addEventHandler("inventory->drop", resourceRoot, function(slot)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
    if isOnCooldown(client, "drop", 700) then return end
	local item = exports["items"]:get(client)[slot]
	if not item then return end
	if not exports["items"]:take(client, slot) then return end
	local x, y, z = getElementPosition(client)
	createGroundBoxAt(client, x + 0.5, y, z, buildGroundStacks({ compactGroundItem(item) }))
	exports["chat"]:me(client, "deja caer un objeto.")
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
end)

addEvent("inventory->drop_quantity", true)
addEventHandler("inventory->drop_quantity", resourceRoot, function(slot, amount)
    if not isElement(client) or getElementType(client) ~= "player" then return end
    if not exports["players"]:isLoggedIn(client) then return end
    amount = math.max(1, math.floor(tonumber(amount) or 1))
    if isOnCooldown(client, "drop", 700) then return end
    local items = exports["items"]:get(client)
    local item = items[slot]
    if not item then return end

    local list = {}
    local pickedSlots = {}
    local inv = exports["items"]:get(client) or {}
    for s = #inv, 1, -1 do
        if exports["items"]:itemsMatchForQuantity(inv[s], item) then
            list[#list + 1] = inv[s]
            pickedSlots[#pickedSlots + 1] = s
            if #list >= amount then break end
        end
    end
    if #list == 0 then
        return
    end

    exports["items"]:beginInventoryBatch(client)
    local removed, takenPairs = exports["items"]:takeManyBySlots(client, pickedSlots)
    removed = tonumber(removed) or 0
    exports["items"]:endInventoryBatch(client)
    if removed <= 0 then
        return
    end

    local slotItems = {}
    for i = 1, #pickedSlots do
        slotItems[pickedSlots[i]] = list[i]
    end
    local compactList = {}
    for i = 1, #takenPairs do
        compactList[#compactList + 1] = compactGroundItem(slotItems[takenPairs[i].slot])
    end

    local x, y, z = getElementPosition(client)
    createGroundBoxAt(client, x + 0.5, y, z, buildGroundStacks(compactList))
    local msg = removed == 1 and "deja caer un objeto." or ("deja caer " .. removed .. " objetos.")
    exports["chat"]:me(client, msg)
    if removed < amount then
        exports["crp_notify"]:AddDefault(client, "info", "Inventario", "Solo se tiraron " .. removed .. " de " .. amount .. ".")
    end
    triggerClientEvent(client, "inventory->update_items", resourceRoot)
end)

addEventHandler("onPlayerClick", root, function(button, state, element)
	if button ~= "left" and button ~= "right" then return end
	if not isElement(element) or getElementModel(element) ~= 1220 then return end
	local x, y, z = getElementPosition(source)
	local ox, oy, oz = getElementPosition(element)
	if getDistanceBetweenPoints3D(x, y, z, ox, oy, oz) > 2 then
		exports["crp_notify"]:AddDefault(source, "error", "Inventario", "Estás demasiado lejos para recoger el objeto.")
		return
	end
	local object_items = getElementData(element, "items")
	if not object_items or #object_items == 0 then
		exports["crp_notify"]:AddDefault(source, "error", "Inventario", "Esta caja no contiene ningún objeto.")
		return
	end
	if not hasSpaceForItem(source, object_items[1]) then
		exports["crp_notify"]:AddDefault(source, "error", "Inventario", "No puedes llevar más objetos.")
		return
	end
	local entry = object_items[1]
	exports["items"]:beginInventoryBatch(source)
	local ok = giveGroundStackToPlayer(source, entry, 1)
	if ok then
		takeFromGroundStack(object_items, 1, 1)
		exports["chat"]:me(source, "recoge un objeto del suelo.")
		setElementData(element, "items", object_items)
		destroyGroundBoxIfEmpty(element)
	end
	exports["items"]:endInventoryBatch(source)
	if not ok then
		exports["crp_notify"]:AddDefault(source, "error", "Inventario", "Ocurrió un error al recoger el objeto.")
		return
	end
	triggerClientEvent(source, "inventory->update_items", resourceRoot)
end)

addEvent("inventory->exchange_from_player", true)
addEventHandler("inventory->exchange_from_player", resourceRoot, function(slot, target, amount)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isElement(target) or getElementType(target) ~= "player" then return end
	if not exports["players"]:isLoggedIn(target) then return end
	if isOnCooldown(client, "give", 600) then return end
	amount = math.max(1, math.floor(tonumber(amount) or 1))
	slot = tonumber(slot)
	local inv = exports["items"]:get(client)
	local item = slot and inv and inv[slot]
	if not item then return end
	local client_x, client_y, client_z = getElementPosition(client)
	local tx, ty, tz = getElementPosition(target)
	if getDistanceBetweenPoints3D(client_x, client_y, client_z, tx, ty, tz) > 3 then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "El jugador está demasiado lejos.")
		return
	end

	if exports.items and exports.items.isDineroSucioItemId and exports.items.isDineroSucioItemId(item.item) then
		local ok, err = exports.items:transferDineroSucio(client, slot, target, amount)
		if not ok then
			if err == "exceed" then
				exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No tienes tanto dinero sucio.")
			elseif err == "space" then
				exports["crp_notify"]:AddDefault(client, "error", "Inventario", "El jugador no tiene espacio en el inventario.")
			else
				exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No se pudo pasar el dinero sucio.")
			end
			return
		end
		exports["chat"]:me(client, "le pasa dinero sucio a " .. getPlayerName(target) .. ".")
		exports["chat"]:me(target, "recibe dinero sucio de " .. getPlayerName(client) .. ".")
		triggerClientEvent(client, "inventory->update_items", resourceRoot)
		triggerClientEvent(target, "inventory->update_items", resourceRoot)
		local items = exports["items"]:get(target)
		triggerClientEvent(client, "inventory->update_target_items", resourceRoot, items)
		return
	end

	local given, err = exports["items"]:transferMatchingItems(client, target, item, amount)
	if (tonumber(given) or 0) == 0 then
		if err == "space" then
			local used, cap = exports["items"]:countNormalInventorySlots(target)
			exports["crp_notify"]:AddDefault(client, "error", "Inventario", "El jugador no tiene espacio (" .. used .. "/" .. cap .. ").")
		else
			exports["crp_notify"]:AddDefault(client, "error", "Inventario", "Ocurrió un error al enviar el objeto.")
		end
		return
	end
	if given < amount then
		exports["crp_notify"]:AddDefault(client, "info", "Inventario", "Solo se transfirieron " .. given .. " de " .. amount .. " (el jugador se quedó sin espacio).")
	end
	local msgGive = given == 1 and "le da un objeto a" or ("le da " .. given .. " objetos a")
	local msgRecv = given == 1 and "recibe un objeto de" or ("recibe " .. given .. " objetos de")
	exports["chat"]:me(client, msgGive .. " " .. getPlayerName(target) .. ".")
	exports["chat"]:me(target, msgRecv .. " " .. getPlayerName(client) .. ".")
	local items = exports["items"]:get(target)
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
	triggerClientEvent(target, "inventory->update_items", resourceRoot)
	triggerClientEvent(client, "inventory->update_target_items", resourceRoot, items)
end)

addEvent("inventory->getFromDropObject", true)
addEventHandler("inventory->getFromDropObject", resourceRoot, function(dropObject, index, amount)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isElement(dropObject) or getElementType(dropObject) ~= "object" or getElementModel(dropObject) ~= 1220 then return end
	if isOnCooldown(client, "take", 600) then return end
	amount = math.max(1, math.floor(tonumber(amount) or 1))
	local x, y, z = getElementPosition(client)
	local ox, oy, oz = getElementPosition(dropObject)
	local maxDist = getElementData(dropObject, "crp_ia_npc:lootBox") and 4.5 or 3
	if getDistanceBetweenPoints3D(x, y, z, ox, oy, oz) > maxDist then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "Estás demasiado lejos de la caja.")
		return
	end
	local object_items = getElementData(dropObject, "items") or {}
	index = tonumber(index) or 1
	if index < 1 or index > #object_items then return end
	local entry = object_items[index]
	if not entry then return end

	local used, cap = exports["items"]:countNormalInventorySlots(client)
	local freeSlots = exports["items"]:roomForItem(client, tonumber(entry.item), entry.value)
	local stackQty = groundStackCount(entry)
	local takeCount = math.min(amount, stackQty, math.max(0, freeSlots))
	if takeCount <= 0 then
		local slotFree = getPlayerInventorySlotsFree(client)
		if slotFree < 1 then
			local slotCap = getPlayerInventorySlotCap(client)
			notifyInventoryFull(client, slotCap - slotFree, slotCap, "slots")
		else
			notifyInventoryFull(client, used, cap)
		end
		return
	end

	local taken = 0
	-- Cache antes de setElementData: vaciar items puede destruir la caja (crp_ia_npc)
	local isNpcLoot = isElement(dropObject) and getElementData(dropObject, "crp_ia_npc:lootBox") == true
	exports["items"]:beginInventoryBatch(client)
	if giveGroundStackToPlayer(client, entry, takeCount) then
		taken = takeFromGroundStack(object_items, index, takeCount)
	end
	exports["items"]:endInventoryBatch(client)

	if isElement(dropObject) then
		setElementData(dropObject, "items", object_items)
	end
	if taken > 0 then
		local msg = isNpcLoot
			and (taken == 1 and "saca un objeto del cuerpo." or ("saca " .. taken .. " objetos del cuerpo."))
			or (taken == 1 and "recoge un objeto del suelo." or ("recoge " .. taken .. " objetos del suelo."))
		exports["chat"]:me(client, msg)
	end
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
	triggerClientEvent(client, "inventory->update_drop_items", resourceRoot, object_items)
	if isElement(dropObject) then
		destroyGroundBoxIfEmpty(dropObject)
	end
end)

addEvent("inventory->giveToDropObject", true)
addEventHandler("inventory->giveToDropObject", resourceRoot, function(dropObject, slot, amount)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isElement(dropObject) or getElementType(dropObject) ~= "object" or getElementModel(dropObject) ~= 1220 then return end
	if getElementData(dropObject, "crp_ia_npc:lootBox") then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No puedes dejar objetos en el cuerpo.")
		return
	end
	if isOnCooldown(client, "give", 600) then return end
	amount = math.max(1, math.floor(tonumber(amount) or 1))
	local item = exports["items"]:get(client)[slot]
	if not item then return end
	local object_items = getElementData(dropObject, "items") or {}
	local storedItems = {}
	local pickedSlots = {}
	local inv = exports["items"]:get(client) or {}
	for s = #inv, 1, -1 do
		if matchesItemSignature(inv[s], item) then
			local it = inv[s]
			storedItems[#storedItems + 1] = it
			pickedSlots[#pickedSlots + 1] = s
			if #pickedSlots >= amount then break end
		end
	end

	local stored = 0
	if #pickedSlots > 0 then
		exports["items"]:beginInventoryBatch(client)
		local removed, takenPairs = exports["items"]:takeManyBySlots(client, pickedSlots)
		stored = tonumber(removed) or 0
		if stored > 0 then
			local slotItems = {}
			for i = 1, #pickedSlots do
				slotItems[pickedSlots[i]] = storedItems[i]
			end
			local compactStored = {}
			for i = 1, #takenPairs do
				compactStored[#compactStored + 1] = compactGroundItem(slotItems[takenPairs[i].slot])
			end
			object_items = mergeGroundStacks(object_items, compactStored)
		end
		exports["items"]:endInventoryBatch(client)
	end

	setElementData(dropObject, "items", object_items)
	if stored > 0 then
		local msg = stored == 1 and "deja un objeto en la caja." or ("deja " .. stored .. " objetos en la caja.")
		exports["chat"]:me(client, msg)
		if stored < amount then
			exports["crp_notify"]:AddDefault(client, "info", "Inventario", "Solo se guardaron " .. stored .. " de " .. amount .. " en la caja.")
		end
	end
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
	triggerClientEvent(client, "inventory->update_drop_items", resourceRoot, object_items)
end)

local function isAdminOnDuty(player)
	if getElementData(player, "account:gmduty") then return true end
	local ok, v = pcall(function() return exports.players and exports.players.getOption and exports.players:getOption(player, "staffduty") end)
	return ok and v == true
end

addEvent("inventory->request_target_mochila", true)
addEventHandler("inventory->request_target_mochila", resourceRoot, function(target, mochilaID)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isElement(target) or getElementType(target) ~= "player" then return end
	if not exports["players"]:isLoggedIn(target) then return end
	mochilaID = tonumber(mochilaID)
	if not mochilaID then return end
	local inv = exports["items"]:get(target) or {}
	local hasMochila = false
	for _, it in ipairs(inv) do
		if it and it.item == 12 and tonumber(it.value2) == mochilaID then
			hasMochila = true
			break
		end
	end
	if not hasMochila then return end
	if not exports.sql or not exports.sql.query_assoc then return end
	local sql = exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM items_mochilas WHERE mochilaID = " .. mochilaID)
	local items = exports["items"]:groupStorageRows(sql or {})
	triggerClientEvent(client, "inventory->show_target_mochila", resourceRoot, items, mochilaID)
end)

addEvent("inventory->take_from_target_mochila", true)
addEventHandler("inventory->take_from_target_mochila", resourceRoot, function(slot, target, mochilaID, amount)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isAdminOnDuty(client) then return end
	if not isElement(target) or getElementType(target) ~= "player" then return end
	if not exports["players"]:isLoggedIn(target) then return end
	if isOnCooldown(client, "take_mochila", 600) then return end
	amount = math.max(1, math.floor(tonumber(amount) or 1))
	mochilaID = tonumber(mochilaID)
	if not mochilaID then return end
	local inv = exports["items"]:get(target) or {}
	local hasMochila = false
	for _, it in ipairs(inv) do
		if it and it.item == 12 and tonumber(it.value2) == mochilaID then
			hasMochila = true
			break
		end
	end
	if not hasMochila then return end
	if not exports.sql or not exports.sql.query_assoc then return end
	local refRows = exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM items_mochilas WHERE `index` = " .. tonumber(slot) .. " AND mochilaID = " .. mochilaID .. " LIMIT 1")
	if not refRows or not refRows[1] then return end
	local ref = refRows[1]
	local where = exports["items"]:buildStorageMatchWhereGrouped("mochilaID", mochilaID, ref)
	local rows = exports.sql:query_assoc(
		"SELECT `index`, item, value, value2, name FROM items_mochilas WHERE " .. where .. " LIMIT " .. amount
	)
	if not rows or not rows[1] then return end

	local batch = {}
	local indices = {}
	for i = 1, #rows do
		local row = rows[i]
		local val
		if row.item == 7 then
			val = string.format("%13.0f", row.value)
		elseif tonumber(row.value) ~= nil then
			val = tonumber(row.value)
		else
			val = tostring(row.value)
		end
		batch[#batch + 1] = {
			item = row.item,
			val = val,
			name = tostring(row.name) or exports["items"]:getName(row.item),
			value2 = tonumber(row.value2),
		}
		indices[#indices + 1] = tonumber(row.index)
	end

	local used, cap = exports["items"]:countNormalInventorySlots(client)
	local free = math.max(0, (tonumber(cap) or 0) - (tonumber(used) or 0))
	if tonumber(ref.item) == 1 or tonumber(ref.item) == 2 then
		free = #batch
	end
	if free < 1 then
		notifyInventoryFull(client, used, cap)
		return
	end
	if free < #batch then
		local trimmed, trimmedIdx = {}, {}
		for i = 1, free do
			trimmed[i] = batch[i]
			trimmedIdx[i] = indices[i]
		end
		batch, indices = trimmed, trimmedIdx
	end

	local taken = 0
	local itemName = ref.name or exports["items"]:getName(ref.item)
	exports["items"]:beginInventoryBatch(client)
	if exports["items"]:giveMany(client, batch) and #indices > 0 then
		exports.sql:query_free("DELETE FROM items_mochilas WHERE `index` IN (" .. table.concat(indices, ",") .. ")")
		taken = #indices
	end
	exports["items"]:endInventoryBatch(client)
	if taken == 0 then return end
	exports["chat"]:me(client, (taken == 1 and "retira un/a " or "retira " .. taken .. " ") .. itemName .. (taken == 1 and " de la mochila." or " de la mochila."))
	exports["crp_notify"]:AddDefault(target, "info", "Cacheo", "Un administrador ha retirado " .. (taken == 1 and "un objeto" or (taken .. " objetos")) .. " de tu mochila durante el cacheo.")
	local sql2 = exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM items_mochilas WHERE mochilaID = " .. mochilaID)
	local items = exports["items"]:groupStorageRows(sql2 or {})
	triggerClientEvent(client, "inventory->update_target_items", resourceRoot, items)
end)

addEvent("inventory->exchange_from_target", true)
addEventHandler("inventory->exchange_from_target", resourceRoot, function(slot, target, amount)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isElement(target) or getElementType(target) ~= "player" then return end
	if not exports["players"]:isLoggedIn(target) then return end
	if isOnCooldown(client, "take", 600) then return end
	amount = math.max(1, math.floor(tonumber(amount) or 1))
	local item = exports["items"]:get(target)[slot]
	if not item then return end
	local taken, err = exports["items"]:transferMatchingItems(target, client, item, amount)
	if (tonumber(taken) or 0) == 0 then
		if err == "space" then
			local slotFree = getPlayerInventorySlotsFree(client)
			if slotFree < 1 then
				local slotCap = getPlayerInventorySlotCap(client)
				notifyInventoryFull(client, slotCap - slotFree, slotCap, "slots")
			else
				local used, cap = exports["items"]:countNormalInventorySlots(client)
				notifyInventoryFull(client, used, cap)
			end
		else
			exports["crp_notify"]:AddDefault(client, "error", "Inventario", "Ocurrió un error al tomar el objeto.")
		end
		return
	end
	local msgRecv = taken == 1 and "recibe un objeto de" or ("recibe " .. taken .. " objetos de")
	local msgGive = taken == 1 and "le da un objeto a" or ("le da " .. taken .. " objetos a")
	exports["chat"]:me(client, msgRecv .. " " .. getPlayerName(target) .. ".")
	if isAdminOnDuty(client) then
		exports["crp_notify"]:AddDefault(target, "info", "Cacheo", "Un administrador ha retirado " .. (taken == 1 and "un objeto" or (taken .. " objetos")) .. " de tu inventario durante el cacheo.")
	end
	exports["chat"]:me(target, msgGive .. " " .. getPlayerName(client) .. ".")
	local items = exports["items"]:get(target)
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
	triggerClientEvent(client, "inventory->update_target_items", resourceRoot, items)
end)

local CACHEO_ILEGAL = {
	["29:22"] = "Colt 45", ["29:23"] = "Colt 45 (Silenced)", ["29:27"] = "Combat Shotgun",
	["29:30"] = "AK-47", ["29:32"] = "Tec-9", ["29:28"] = "UZI",
	["29:4"] = "Cuchillo", ["29:5"] = "Bate de Beisbol", ["29:6"] = "Pala", ["29:15"] = "Palanca", ["29:41"] = "Spray",
	["43:22"] = "Cargador Colt 45", ["43:23"] = "Cargador Colt 45 (Silenced)", ["43:27"] = "Cargador Combat Shotgun",
	["43:30"] = "Cargador AK-47", ["43:32"] = "Cargador Tec-9", ["43:28"] = "Cargador UZI",
	["100:1"] = "C4", ["134:1"] = "Inhibidor de Señal", ["24:1"] = "Bandana", ["18:1"] = "Porro de marihuana",
}

local cacheoLoot = {}
local despojoLock = {}
local DESPOJO_OTHERS_MS = 15 * 60 * 1000
local DESPOJO_SAME_MS = 30 * 60 * 1000

local function cacheoCharacterId(player)
	if exports.players and exports.players.getCharacterID then
		local cid = tonumber(exports.players:getCharacterID(player))
		if cid and cid > 0 then
			return cid
		end
	end
	return tonumber(getElementData(player, "ID")) or 0
end

local function despojoMinutesLeft(ms)
	return math.max(1, math.ceil(ms / 60000))
end

local function despojoBlockReason(searcher, target)
	if isAdminOnDuty(searcher) then
		return nil
	end
	local active = cacheoLoot[searcher]
	if active and active.target == target and active.armed then
		return nil
	end
	local victimCid = cacheoCharacterId(target)
	local searcherCid = cacheoCharacterId(searcher)
	local lock = victimCid > 0 and despojoLock[victimCid] or nil
	if not lock then
		return nil
	end
	local now = getTickCount()
	local same = searcherCid > 0 and lock.by == searcherCid
	local untilTick = same and lock.sameUntil or lock.othersUntil
	if now >= (lock.sameUntil or 0) and now >= (lock.othersUntil or 0) then
		despojoLock[victimCid] = nil
		return nil
	end
	if not untilTick or now >= untilTick then
		return nil
	end
	local mins = despojoMinutesLeft(untilTick - now)
	if same then
		return "Ya despojaste a esta persona. Podrás volver a hacerlo en " .. mins .. " min."
	end
	return "Esta persona fue despojada hace poco. Podrás quitarle cosas en " .. mins .. " min."
end

local function notifyDespojo(player, kind, text)
	if isElement(player) and exports.crp_notify and exports.crp_notify.AddDefault then
		exports.crp_notify:AddDefault(player, kind, "Despojo", text)
	end
end

local function armDespojoLock(searcher, target, session)
	if not session or session.armed or isAdminOnDuty(searcher) then
		return
	end
	local victimCid = cacheoCharacterId(target)
	local searcherCid = cacheoCharacterId(searcher)
	if victimCid <= 0 then
		return
	end
	local now = getTickCount()
	despojoLock[victimCid] = {
		by = searcherCid,
		othersUntil = now + DESPOJO_OTHERS_MS,
		sameUntil = now + DESPOJO_SAME_MS,
	}
	session.armed = true
	local victimName = (getPlayerName(target) or "esa persona"):gsub("_", " ")
	notifyDespojo(searcher, "info", "Despojaste a " .. victimName .. ". No puedes volver a hacerlo en 30 minutos.")
	notifyDespojo(target, "warning", "Te despojaron. Durante 15 minutos nadie más puede quitarte cosas. Quien lo hizo tiene que esperar 30 minutos.")
end

local function cacheoIlegalKey(itemId, value)
	return tostring(tonumber(itemId) or "") .. ":" .. tostring(tonumber(value) or "")
end

local function cacheoCanReach(searcher, target)
	if not isElement(searcher) or not isElement(target) then
		return false
	end
	local px, py, pz = getElementPosition(searcher)
	local tx, ty, tz = getElementPosition(target)
	local veh, veh2 = getPedOccupiedVehicle(searcher), getPedOccupiedVehicle(target)
	if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) > 4 and not (veh and veh == veh2) then
		return false
	end
	local hands = getElementData(target, "apontar") == true
	local dead = getElementData(target, "muerto") == true or isPedDead(target)
	local duty = getElementData(searcher, "account:gmduty") == true
	return hands or dead or duty
end

local function formatCashAmount(n)
	n = math.floor(math.abs(tonumber(n) or 0))
	local s = tostring(n)
	while true do
		local nextS, count = s:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
		if count == 0 then
			break
		end
		s = nextS
	end
	return "$" .. s
end

local function cacheoQuotaList(session)
	local list = {}
	for key, row in pairs(session.quota) do
		list[#list + 1] = {
			key = key,
			allowed = row.allowed,
			taken = row.taken,
			left = math.max(0, row.allowed - row.taken),
		}
	end
	if session.cash then
		list[#list + 1] = {
			key = "cash",
			allowed = session.cash.allowed,
			taken = session.cash.taken,
			left = math.max(0, session.cash.allowed - session.cash.taken),
		}
	end
	return list
end

local function pushCacheoQuota(searcher)
	local session = cacheoLoot[searcher]
	if not session then
		return
	end
	triggerClientEvent(searcher, "crp_inventory:cacheoQuota", resourceRoot, cacheoQuotaList(session))
end

local function flushCacheoNotice(searcher)
	local session = cacheoLoot[searcher]
	cacheoLoot[searcher] = nil
	if not session or not isElement(session.target) then
		return
	end
	local parts = {}
	local total = 0
	for name, count in pairs(session.stolen) do
		count = tonumber(count) or 0
		if count > 0 then
			total = total + 1
			if name == "Dinero Sucio" then
				parts[#parts + 1] = formatCashAmount(count) .. " en dinero sucio"
			else
				parts[#parts + 1] = count .. " " .. name
			end
		end
	end
	local cashTaken = math.floor(tonumber(session.stolenCash) or 0)
	if cashTaken > 0 then
		total = total + 1
		parts[#parts + 1] = formatCashAmount(cashTaken)
	end
	if total < 1 then
		return
	end
	table.sort(parts)
	local who = getPlayerName(searcher)
	who = who and who:gsub("_", " ") or "Alguien"
	local body = who .. " te despojó de:\n" .. table.concat(parts, "\n")
	triggerClientEvent(session.target, "crp_inventory:notice", session.target, "DESPOJO", body)
end

local EVIDENCE_ITEM = 200
local EVIDENCE_MAX = 30
local EVIDENCE_DESK = { x = 246.2685546875, y = 118.2626953125, z = 1003.21875, int = 10, dim = 1286, range = 4 }
local EVIDENCE_PAY = {
	["29:4"] = 0,
	["29:5"] = 0,
	["29:6"] = 0,
	["29:15"] = 0,
	["29:41"] = 0,
	["100:1"] = 0,
	["134:1"] = 0,
	["24:1"] = 750000,
	["18:1"] = 1000000,
}

local function roleMe(player, text)
	if exports.chat and exports.chat.me then
		exports.chat:me(player, text)
	end
end

local function roleDo(player, text)
	if exports.chat and exports.chat.ame then
		exports.chat:ame(player, "Entorno", text)
	end
end

local function isEvidenceFaction(player)
	if not isElement(player) or not exports.factions or not exports.factions.isPlayerInFaction then
		return false
	end
	local function member(id)
		local ok, yes = pcall(function()
			return exports.factions:isPlayerInFaction(player, id)
		end)
		return ok and yes and yes ~= false
	end
	return member(1) or member(13)
end

local function cacheoWho(player)
	local name = isElement(player) and getPlayerName(player) or nil
	return (name and name:gsub("_", " ")) or "alguien"
end

local function cacheoDown(target)
	return isElement(target) and (getElementData(target, "muerto") == true or isPedDead(target))
end

local function cacheoSpeak(searcher, target, kind, piece)
	if not isElement(searcher) or not isElement(target) then
		return
	end
	local who = cacheoWho(target)
	local legal = isEvidenceFaction(searcher) or isAdminOnDuty(searcher)
	local down = cacheoDown(target)
	piece = piece or "un objeto"
	if kind == "open" then
		if down and legal then
			roleMe(searcher, "inicia la requisa del cuerpo inconsciente de " .. who .. ".")
			roleDo(searcher, "Se vería una requisa sobre el cuerpo inconsciente de " .. who .. ".")
		elseif down then
			roleMe(searcher, "se agacha a cachear el cuerpo inconsciente de " .. who .. ".")
			roleDo(searcher, "Se vería el cuerpo inconsciente de " .. who .. " siendo cacheado.")
		elseif legal then
			roleMe(searcher, "comienza la requisa de " .. who .. ", que colabora con las manos en la nuca.")
			roleDo(searcher, "Se vería a " .. who .. " colaborando con la requisa, manos en la nuca.")
		else
			roleMe(searcher, "empieza a cachear a " .. who .. ", que colabora con las manos en la nuca.")
			roleDo(searcher, "Se vería a " .. who .. " colaborando, con las manos en la nuca.")
		end
		return
	end
	local me
	if kind == "evidence" then
		me = "incauta " .. piece .. " y lo sella en la bandeja de evidencia."
	elseif legal then
		me = "incauta " .. piece .. "."
	else
		me = "le saca " .. piece .. "."
	end
	roleMe(searcher, me)
end

local function evidencePay(itemId, itemValue)
	local amount = EVIDENCE_PAY[cacheoIlegalKey(itemId, itemValue)]
	if amount == nil then
		return 2000000
	end
	return amount
end

local evidenceView = {}

local function evidenceTrays(player)
	local list = {}
	local items = exports["items"]:get(player) or {}
	for i = 1, #items do
		local it = items[i]
		if tonumber(it.item) == EVIDENCE_ITEM then
			list[#list + 1] = it
		end
	end
	return list
end

local function findEvidenceTray(player, trayIndex)
	trayIndex = tonumber(trayIndex)
	local trays = evidenceTrays(player)
	for i = 1, #trays do
		if not trayIndex or tonumber(trays[i].index) == trayIndex then
			return trays[i], i, #trays
		end
	end
end

local function evidenceRows(trayIndex)
	trayIndex = tonumber(trayIndex)
	if not trayIndex or not exports.sql or not exports.sql.query_assoc then
		return {}
	end
	local rows = exports.sql:query_assoc("SELECT id, item, value, name FROM crp_evidence WHERE tray_index = " .. trayIndex .. " ORDER BY id ASC")
	if type(rows) ~= "table" then
		return {}
	end
	return rows
end

local function refreshEvidenceTray(player, tray)
	if not tray or not tray.index then
		return 0
	end
	local count = #evidenceRows(tray.index)
	if count > EVIDENCE_MAX then
		count = EVIDENCE_MAX
	end
	exports.sql:query_free("UPDATE items SET value = '" .. count .. "' WHERE `index` = " .. tonumber(tray.index))
	if exports.items and exports.items.load then
		exports.items:load(player, true)
	end
	return count
end

local function atEvidenceDesk(player)
	if getElementInterior(player) ~= EVIDENCE_DESK.int or getElementDimension(player) ~= EVIDENCE_DESK.dim then
		return false
	end
	local x, y, z = getElementPosition(player)
	return getDistanceBetweenPoints3D(x, y, z, EVIDENCE_DESK.x, EVIDENCE_DESK.y, EVIDENCE_DESK.z) <= EVIDENCE_DESK.range
end

local function slotByDbIndex(player, dbIndex)
	dbIndex = tonumber(dbIndex)
	local items = exports["items"]:get(player) or {}
	for i = 1, #items do
		if tonumber(items[i].index) == dbIndex then
			return i, items[i]
		end
	end
end

local function depositIllegalEvidence(officer, target, rows, limit, label)
	if not isEvidenceFaction(officer) then
		return 0, "No puedes incautar evidencia."
	end
	local trays = evidenceTrays(officer)
	if #trays < 1 then
		return 0, "Necesitas una bandeja de evidencia en el inventario."
	end
	local rooms = {}
	local totalRoom = 0
	for i = 1, #trays do
		local room = EVIDENCE_MAX - #evidenceRows(trays[i].index)
		if room < 0 then
			room = 0
		end
		rooms[i] = room
		totalRoom = totalRoom + room
	end
	if totalRoom < 1 then
		return 0, "Todas tus bandejas están llenas (30 cada una)."
	end
	limit = math.min(limit or 1, totalRoom, #rows)
	local stored = 0
	local trayCursor = 1
	local touched = {}
	for i = 1, #rows do
		if stored >= limit then
			break
		end
		while trayCursor <= #trays and rooms[trayCursor] < 1 do
			trayCursor = trayCursor + 1
		end
		if trayCursor > #trays then
			break
		end
		local row = rows[i]
		local slot, item = slotByDbIndex(target, row.index)
		if slot and item and exports["items"]:take(target, slot) then
			local name = tostring(item.name or label or "objeto"):sub(1, 48)
			local esc = name
			if exports.sql.escape_string then
				esc = exports.sql:escape_string(name)
			else
				esc = name:gsub("['\\]", "")
			end
			local tray = trays[trayCursor]
			exports.sql:query_free("INSERT INTO crp_evidence (tray_index, item, value, name) VALUES (" .. tonumber(tray.index) .. ", " .. (tonumber(item.item) or 0) .. ", " .. (tonumber(item.value) or 0) .. ", '" .. esc .. "')")
			stored = stored + 1
			rooms[trayCursor] = rooms[trayCursor] - 1
			touched[trayCursor] = true
		end
	end
	if stored > 0 then
		for i = 1, #trays do
			if touched[i] then
				refreshEvidenceTray(officer, trays[i])
			end
		end
		if stored < #rows and totalRoom <= stored then
			notifyDespojo(officer, "info", "Se llenaron las bandejas. Quedaron piezas sin incautar.")
		end
	end
	return stored
end

local function playerCash(player)
	if exports.players and exports.players.getMoney then
		return math.floor(tonumber(exports.players:getMoney(player)) or 0)
	end
	return math.floor(getPlayerMoney(player) or 0)
end

local function takeCash(player, amount)
	amount = math.floor(tonumber(amount) or 0)
	if amount < 1 or not isElement(player) then
		return false
	end
	if playerCash(player) < amount then
		return false
	end
	if exports.players and exports.players.takeMoney then
		return exports.players:takeMoney(player, amount) and true or false
	end
	return takePlayerMoney(player, amount) and true or false
end

local function giveCash(player, amount)
	amount = math.floor(tonumber(amount) or 0)
	if amount < 1 or not isElement(player) then
		return false
	end
	if exports.players and exports.players.giveMoney then
		return exports.players:giveMoney(player, amount) and true or false
	end
	return givePlayerMoney(player, amount) and true or false
end

local function openCacheoLoot(searcher, target)
	if cacheoLoot[searcher] and cacheoLoot[searcher].target ~= target then
		flushCacheoNotice(searcher)
	end
	local quota = {}
	local counts = {}
	local names = {}
	for _, row in ipairs(exports["items"]:get(target) or {}) do
		if type(row) == "table" then
			local key = cacheoIlegalKey(row.item, row.value)
			local label = CACHEO_ILEGAL[key]
			if label then
				counts[key] = (counts[key] or 0) + 1
				if not names[key] then
					local custom = row.name and tostring(row.name) or ""
					names[key] = custom ~= "" and custom or label
				end
			end
		end
	end
	local seizeAll = isEvidenceFaction(searcher)
	for key, total in pairs(counts) do
		quota[key] = {
			allowed = seizeAll and total or math.ceil(total / 2),
			taken = 0,
			name = names[key] or CACHEO_ILEGAL[key] or "objeto ilegal",
		}
	end
	local money = playerCash(target)
	cacheoLoot[searcher] = {
		target = target,
		quota = quota,
		stolen = {},
		stolenCash = 0,
		cash = { allowed = seizeAll and 0 or math.floor(money / 2), taken = 0 },
	}
	pushCacheoQuota(searcher)
end

addEvent("crp_inventory:cacheoQuota", true)
addEventHandler("crp_inventory:cacheoQuota", resourceRoot, function(target)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not isElement(target) or getElementType(target) ~= "player" or target == client then return end
	if not cacheoCanReach(client, target) then return end
	local session = cacheoLoot[client]
	if not session or session.target ~= target then
		openCacheoLoot(client, target)
		return
	end
	pushCacheoQuota(client)
end)

addEvent("crp_inventory:cacheoCerrar", true)
addEventHandler("crp_inventory:cacheoCerrar", resourceRoot, function()
	if not isElement(client) or getElementType(client) ~= "player" then return end
	flushCacheoNotice(client)
end)

addEventHandler("onPlayerQuit", root, function()
	flushCacheoNotice(source)
	for searcher, session in pairs(cacheoLoot) do
		if session.target == source then
			cacheoLoot[searcher] = nil
		end
	end
end)

addEvent("crp_inventory:cacheoDespojar", true)
addEventHandler("crp_inventory:cacheoDespojar", resourceRoot, function(target, itemId, itemValue)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isElement(target) or getElementType(target) ~= "player" or target == client then return end
	if not exports["players"]:isLoggedIn(target) then return end
	if isOnCooldown(client, "cacheoDespojar", 400) then return end
	itemId = tonumber(itemId)
	itemValue = tonumber(itemValue)
	local key = cacheoIlegalKey(itemId, itemValue)
	local staff = isAdminOnDuty(client)
	local dirty = itemId == 36
	if not itemId or (not staff and not dirty and not CACHEO_ILEGAL[key]) then return end
	if not cacheoCanReach(client, target) then return end
	local blocked = despojoBlockReason(client, target)
	if blocked then
		notifyDespojo(client, "error", blocked)
		return
	end
	local session = cacheoLoot[client]
	if not session or session.target ~= target then
		openCacheoLoot(client, target)
		session = cacheoLoot[client]
	end
	local slot = session and session.quota[key]
	local left = slot and (slot.allowed - slot.taken) or 0
	local function dirtyAmount(val)
		local n = tonumber(val)
		if n then
			return math.floor(math.abs(n))
		end
		return math.floor(tonumber((tostring(val or ""):gsub("[^0-9]", ""))) or 0)
	end
	local rows = {}
	for _, row in ipairs(exports["items"]:get(target) or {}) do
		if type(row) == "table" and tonumber(row.item) == itemId and (dirty or tonumber(row.value) == itemValue) then
			rows[#rows + 1] = row
		end
	end
	local evidence = (not dirty) and CACHEO_ILEGAL[key] and isEvidenceFaction(client)
	if evidence or staff or dirty then
		left = #rows
	end
	if left < 1 or #rows < 1 then
		pushCacheoQuota(client)
		return
	end
	if evidence then
		local deposited, why = depositIllegalEvidence(client, target, rows, left, slot and slot.name)
		if deposited < 1 then
			if why then
				notifyDespojo(client, "error", why)
			end
			pushCacheoQuota(client)
			return
		end
		local label = slot and slot.name
		if not label or label == "" then
			label = CACHEO_ILEGAL[key] or "objeto"
		end
		if slot then
			slot.taken = slot.taken + deposited
		end
		session.stolen[label] = (session.stolen[label] or 0) + deposited
		cacheoSpeak(client, target, "evidence", deposited == 1 and label or (deposited .. " " .. label))
		armDespojoLock(client, target, session)
		pushCacheoQuota(client)
		triggerClientEvent(client, "inventory->update_items", resourceRoot)
		triggerClientEvent(client, "inventory->update_target_items", resourceRoot, exports["items"]:get(target))
		return
	end
	local moved = 0
	for i = 1, #rows do
		if moved >= left then
			break
		end
		local n, err = exports["items"]:transferMatchingItems(target, client, rows[i], left - moved)
		n = tonumber(n) or 0
		moved = moved + n
		if n < 1 and err == "space" then
			local slotFree = getPlayerInventorySlotsFree(client)
			if slotFree < 1 then
				local slotCap = getPlayerInventorySlotCap(client)
				notifyInventoryFull(client, slotCap - slotFree, slotCap, "slots")
			else
				local used, cap = exports["items"]:countNormalInventorySlots(client)
				notifyInventoryFull(client, used, cap)
			end
			break
		end
	end
	if moved > 0 then
		if dirty then
			local took = 0
			for i = 1, #rows do
				took = took + dirtyAmount(rows[i].value)
			end
			local leftDirty = 0
			for _, row in ipairs(exports["items"]:get(target) or {}) do
				if tonumber(row.item) == 36 then
					leftDirty = leftDirty + dirtyAmount(row.value)
				end
			end
			took = math.max(0, took - leftDirty)
			if took > 0 then
				session.stolen["Dinero Sucio"] = (session.stolen["Dinero Sucio"] or 0) + took
			end
			cacheoSpeak(client, target, "dirty", took > 0 and (formatCashAmount(took) .. " en dinero sucio") or "dinero sucio")
		else
			local label = slot and slot.name
			if not label or label == "" then
				local custom = rows[1] and rows[1].name and tostring(rows[1].name) or ""
				label = custom ~= "" and custom or ""
			end
			if label == "" and exports["items"] and exports["items"].getName then
				label = exports["items"]:getName(itemId) or ""
			end
			if label == "" then
				label = "objeto"
			end
			if slot then
				slot.taken = slot.taken + moved
			end
			session.stolen[label] = (session.stolen[label] or 0) + moved
			cacheoSpeak(client, target, "take", moved == 1 and label or (moved .. " " .. label))
		end
		armDespojoLock(client, target, session)
	end
	pushCacheoQuota(client)
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
	triggerClientEvent(client, "inventory->update_target_items", resourceRoot, exports["items"]:get(target))
end)

addEvent("crp_inventory:darEfectivo", true)
addEventHandler("crp_inventory:darEfectivo", resourceRoot, function(target, amount)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isElement(target) or getElementType(target) ~= "player" or target == client then return end
	if not exports["players"]:isLoggedIn(target) then return end
	if isOnCooldown(client, "darEfectivo", 400) then return end
	amount = math.floor(tonumber(amount) or 0)
	if amount < 1 then return end
	local px, py, pz = getElementPosition(client)
	local tx, ty, tz = getElementPosition(target)
	local veh, veh2 = getPedOccupiedVehicle(client), getPedOccupiedVehicle(target)
	if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) > 3 and not (veh and veh == veh2) then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "Estás demasiado lejos.")
		return
	end
	if playerCash(client) < amount then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No tienes tanto efectivo.")
		return
	end
	if not takeCash(client, amount) then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No se pudo entregar el efectivo.")
		return
	end
	if not giveCash(target, amount) then
		giveCash(client, amount)
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No se pudo entregar el efectivo.")
		return
	end
	local label = formatCashAmount(amount)
	exports["chat"]:me(client, "le entrega " .. label .. " a " .. getPlayerName(target):gsub("_", " ") .. ".")
	exports["chat"]:me(target, "recibe " .. label .. " de " .. getPlayerName(client):gsub("_", " ") .. ".")
	exports["crp_notify"]:AddDefault(client, "success", "Efectivo", "Entregaste " .. label .. ".")
	exports["crp_notify"]:AddDefault(target, "success", "Efectivo", "Recibiste " .. label .. ".")
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
	triggerClientEvent(target, "inventory->update_items", resourceRoot)
end)

addEvent("crp_inventory:cacheoEfectivo", true)
addEventHandler("crp_inventory:cacheoEfectivo", resourceRoot, function(target, amount)
	if not isElement(client) or getElementType(client) ~= "player" then return end
	if not exports["players"]:isLoggedIn(client) then return end
	if not isElement(target) or getElementType(target) ~= "player" or target == client then return end
	if not exports["players"]:isLoggedIn(target) then return end
	if isOnCooldown(client, "cacheoEfectivo", 400) then return end
	amount = math.floor(tonumber(amount) or 0)
	if amount < 1 then return end
	if not cacheoCanReach(client, target) then return end
	if isEvidenceFaction(client) then
		notifyDespojo(client, "error", "No puedes quitar el efectivo. El dinero sucio sí.")
		return
	end
	local blocked = despojoBlockReason(client, target)
	if blocked then
		notifyDespojo(client, "error", blocked)
		return
	end
	local session = cacheoLoot[client]
	if not session or session.target ~= target then
		openCacheoLoot(client, target)
		session = cacheoLoot[client]
	end
	local cash = session and session.cash
	local staff = isAdminOnDuty(client)
	local left = cash and (cash.allowed - cash.taken) or 0
	if staff then
		left = playerCash(target)
	end
	if left < 1 then
		pushCacheoQuota(client)
		return
	end
	amount = math.min(amount, left, playerCash(target))
	if amount < 1 then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No queda efectivo que puedas quitar.")
		pushCacheoQuota(client)
		return
	end
	if not takeCash(target, amount) then
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No se pudo quitar el efectivo.")
		return
	end
	if not giveCash(client, amount) then
		giveCash(target, amount)
		exports["crp_notify"]:AddDefault(client, "error", "Inventario", "No se pudo quitar el efectivo.")
		return
	end
	cash.taken = cash.taken + amount
	session.stolenCash = (session.stolenCash or 0) + amount
	cacheoSpeak(client, target, "cash", formatCashAmount(amount) .. " en efectivo")
	armDespojoLock(client, target, session)
	pushCacheoQuota(client)
	triggerClientEvent(client, "crp_inventory:cacheoCash", resourceRoot, getPlayerMoney(target) or 0)
	triggerClientEvent(client, "inventory->update_items", resourceRoot)
	triggerClientEvent(client, "inventory->update_target_items", resourceRoot, exports["items"]:get(target))
end)

local function activeEvidenceTray(player)
	local tray, order, total = findEvidenceTray(player, evidenceView[player])
	if tray then
		return tray, order, total
	end
	return findEvidenceTray(player)
end

local function pushEvidenceList(player)
	local tray, order, total = activeEvidenceTray(player)
	local list = {}
	if tray then
		for _, row in ipairs(evidenceRows(tray.index)) do
			if #list >= EVIDENCE_MAX then
				break
			end
			local itemId = tonumber(row.item or row.ITEM) or 0
			local itemValue = tonumber(row.value or row.VALUE) or 0
			local official = CACHEO_ILEGAL[cacheoIlegalKey(itemId, itemValue)]
			local kind = "PIEZA"
			if itemId == 43 then
				kind = "MUNICION"
			elseif itemId == 100 then
				kind = "EXPLOSIVO"
			elseif itemId == 134 then
				kind = "DISPOSITIVO"
			elseif itemId == 24 then
				kind = "PRENDA"
			elseif itemId == 18 then
				kind = "ESTUPEFACIENTE"
			elseif itemId == 29 then
				if itemValue == 4 or itemValue == 5 or itemValue == 6 or itemValue == 15 then
					kind = "ARMA BLANCA"
				elseif itemValue == 41 then
					kind = "AEROSOL"
				else
					kind = "ARMA DE FUEGO"
				end
			end
			list[#list + 1] = {
				code = string.format("EV-%03d", #list + 1),
				name = official or tostring(row.name or "Pieza"),
				kind = kind,
			}
		end
	end
	triggerClientEvent(player, "crp_inventory:evidenceList", player, list, atEvidenceDesk(player), order or 1, total or 1)
end

addEventHandler("crp_inventory:evidenceOpen", root, function(trayIndex)
	if client ~= source or not isElement(client) then
		return
	end
	local tray = findEvidenceTray(client, trayIndex)
	if not tray then
		notifyDespojo(client, "error", "No tienes una bandeja de evidencia.")
		return
	end
	evidenceView[client] = tonumber(tray.index)
	roleMe(client, "abre la bandeja de evidencia y revisa lo incautado.")
	roleDo(client, "Se verían los objetos ilegales ordenados dentro de la bandeja.")
	pushEvidenceList(client)
end)

addEventHandler("crp_inventory:evidenceDeliver", root, function()
	if client ~= source or not isElement(client) then
		return
	end
	if not isEvidenceFaction(client) then
		notifyDespojo(client, "error", "Solo policía o ejército puede entregar evidencia.")
		return
	end
	if not atEvidenceDesk(client) then
		notifyDespojo(client, "error", "Tienes que estar en la sala de evidencias.")
		return
	end
	local trays = evidenceTrays(client)
	if #trays < 1 then
		notifyDespojo(client, "error", "No tienes una bandeja de evidencia.")
		return
	end
	local pay = 0
	local unpaid = 0
	local count = 0
	local used = 0
	for t = 1, #trays do
		local rows = evidenceRows(trays[t].index)
		if #rows > 0 then
			used = used + 1
			for i = 1, #rows do
				local amount = evidencePay(rows[i].item or rows[i].ITEM, rows[i].value or rows[i].VALUE)
				count = count + 1
				if amount > 0 then
					pay = pay + amount
				else
					unpaid = unpaid + 1
				end
			end
			exports.sql:query_free("DELETE FROM crp_evidence WHERE tray_index = " .. tonumber(trays[t].index))
			refreshEvidenceTray(client, trays[t])
		end
	end
	if count < 1 then
		notifyDespojo(client, "error", "Las bandejas están vacías.")
		return
	end
	local paid = false
	if pay > 0 then
		paid = giveCash(client, pay) and true or false
		if not paid then
			notifyDespojo(client, "error", "La evidencia se entregó, pero no se pudo pagar.")
		end
	end
	local traysWord = used == 1 and "la bandeja" or (used .. " bandejas")
	roleMe(client, "entrega " .. traysWord .. " de evidencia en el depósito.")
	if paid then
		roleDo(client, "El depósito registraría la entrega y pagaría " .. formatCashAmount(pay) .. ".")
		notifyDespojo(client, "success", "Entregaste " .. count .. " evidencias en " .. traysWord .. ". Recibiste " .. formatCashAmount(pay) .. ".")
	else
		roleDo(client, "El depósito recibiría la evidencia. Esos objetos no generan pago.")
		notifyDespojo(client, "info", "Entregaste " .. count .. " evidencias. No tienen pago.")
	end
	if unpaid > 0 and pay > 0 then
		notifyDespojo(client, "info", unpaid .. " no tenían pago: armas blancas, spray, C4 o inhibidor.")
	end
	pushEvidenceList(client)
end)

addEventHandler("onPlayerQuit", root, function()
	evidenceView[source] = nil
end)

addEventHandler("crp_inventory:cacheoRoleOpen", root, function(target)
	if client then
		return
	end
	if not isElement(source) or getElementType(source) ~= "player" then
		return
	end
	cacheoSpeak(source, target, "open")
end)

local WARDROBE_KEY = "crp_inv_wardrobe"
local WEAR_MAP = {
	cabeza = { mesh = { "head" }, skipHair = true, acc = { "head", "casco" } },
	rostro = { mesh = { "extra2" }, acc = { "face" } },
	torso = { mesh = { "torso" } },
	piernas = { mesh = { "legs" } },
	pies = { mesh = { "feet" } },
	joya = { acc = { "neck", "ears" }, accIf = "cadena" },
	gafas = { mesh = { "extra1" }, acc = { "misc_versace" } },
	corbata = { mesh = { "extra8" }, acc = { "neck", "panuelo" }, accIf = "bufanda" },
	reloj = { mesh = { "extra6", "extra3" }, acc = { "wrist", "wrist_r" } },
	anillo = { mesh = { "extra5" }, acc = { "ring" } },
}

local ITEM_WEAR = {
	[24] = { ui = "rostro", kind = "bandana" },
	[158] = { ui = "joya", acc = "neck", variant = "cadena_reals", variant2 = "cadena_bandido" },
	[191] = { ui = "joya", acc = "ears", variant = "aretas_w" },
	[192] = { ui = "joya", acc = "ears", variant = "aretas" },
	[189] = { ui = "anillo", acc = "ring", variant = "anillo" },
	[190] = { ui = "reloj", acc = "wrist", variant = "ap_1" },
	[193] = { ui = "reloj", acc = "wrist_r", variant = "cubana_manilla" },
	[194] = { ui = "reloj", acc = "wrist", variant = "patek_1" },
	[195] = { ui = "reloj", acc = "wrist", variant = "rm_1" },
}

local function playerHasWearItem(player, variant)
	if not exports.items or not exports.items.get then
		return false
	end
	local inv = exports.items:get(player)
	if type(inv) ~= "table" then
		return false
	end
	variant = tostring(variant or "")
	for _, it in ipairs(inv) do
		local itemId = tonumber(it.item)
		local def = itemId and ITEM_WEAR[itemId]
		if def then
			local equipped = def.variant
			if itemId == 158 and tonumber(it.value) == 2 then
				equipped = def.variant2 or equipped
			end
			if equipped == variant then
				return true
			end
		end
	end
	return false
end

local function wearNotify(player, message)
	if exports.crp_notify and exports.crp_notify.AddError then
		exports.crp_notify:AddError(player, "Inventario", message)
	end
end

local function wearCharacterId(player)
	if exports.players and exports.players.getCharacterID then
		local cid = tonumber(exports.players:getCharacterID(player))
		if cid and cid > 0 then
			return cid
		end
	end
	return tonumber(getElementData(player, "ID")) or 0
end

local function wardrobeToMap(raw)
	if type(raw) == "string" then
		raw = fromJSON(raw)
	end
	if type(raw) ~= "table" then
		return {}
	end
	for _ = 1, 3 do
		if type(raw[1]) == "table" and not raw[1].id and not raw.piernas and not raw.cabeza and not raw.torso then
			raw = raw[1]
		else
			break
		end
	end
	local map = {}
	local listed = 0
	for i = 1, #raw do
		local entry = raw[i]
		if type(entry) == "table" and type(entry.id) == "string" and entry.id ~= "" then
			map[entry.id] = entry
			listed = listed + 1
		end
	end
	if listed > 0 then
		return map
	end
	for key, entry in pairs(raw) do
		if type(key) == "string" and type(entry) == "table" then
			map[key] = entry
		end
	end
	return map
end

local function readWardrobe(player)
	return wardrobeToMap(getElementData(player, WARDROBE_KEY))
end

local function mapToList(map)
	local list = {}
	for id, piece in pairs(map) do
		if type(id) == "string" and type(piece) == "table" then
			list[#list + 1] = {
				id = id,
				kind = piece.kind and tostring(piece.kind) or "",
				slot = piece.slot and tostring(piece.slot) or "",
				model = piece.model and tostring(piece.model) or "",
				tex = tonumber(piece.tex) or 0,
				key = piece.key and tostring(piece.key) or "",
			}
		end
	end
	return list
end

local function copyWearEntry(id, piece, uid)
	local entry = {
		uid = tostring(uid or (piece and piece.uid) or ""),
		id = tostring(id or ""),
		kind = piece and piece.kind and tostring(piece.kind) or "",
		slot = piece and piece.slot and tostring(piece.slot) or "",
		model = piece and piece.model and tostring(piece.model) or "",
		tex = tonumber(piece and piece.tex) or 0,
		key = piece and piece.key and tostring(piece.key) or "",
	}
	if piece and (piece.held == true or piece.held == 1) then
		entry.held = true
		entry.item = tonumber(piece.item) or 0
		entry.value = piece.value
		entry.name = piece.name and tostring(piece.name) or ""
		entry.value2 = piece.value2
	end
	return entry
end

local function parseWardrobeList(raw)
	if type(raw) == "string" then
		raw = fromJSON(raw)
	end
	if type(raw) ~= "table" then
		return {}
	end
	for _ = 1, 3 do
		if type(raw[1]) == "table" and not raw[1].id and not raw.piernas and not raw.cabeza and not raw.torso then
			raw = raw[1]
		else
			break
		end
	end
	local list = {}
	local function push(id, piece)
		if type(piece) ~= "table" or type(id) ~= "string" or id == "" then
			return
		end
		local uid = tostring(piece.uid or "")
		if uid == "" then
			uid = id .. "-" .. tostring(#list + 1)
		end
		list[#list + 1] = copyWearEntry(id, piece, uid)
	end
	local counted = 0
	for i = 1, #raw do
		local entry = raw[i]
		if type(entry) == "table" and type(entry.id) == "string" then
			push(entry.id, entry)
			counted = counted + 1
		end
	end
	if counted == 0 then
		for key, entry in pairs(raw) do
			if type(key) == "string" and type(entry) == "table" then
				push(key, entry)
			end
		end
	end
	return list
end

local function saveWardrobeList(player, list)
	local clean = {}
	for i = 1, #list do
		local entry = list[i]
		if type(entry) == "table" and type(entry.id) == "string" and entry.id ~= "" then
			local uid = tostring(entry.uid or "")
			if uid == "" then
				uid = entry.id .. "-" .. tostring(getTickCount() % 1000000) .. "-" .. tostring(i)
			end
			clean[#clean + 1] = copyWearEntry(entry.id, entry, uid)
		end
	end
	setElementData(player, WARDROBE_KEY, clean, true)
	local json = toJSON(clean) or "[]"
	local cid = wearCharacterId(player)
	if cid > 0 and exports.sql and exports.sql.query_free then
		exports.sql:query_free(
			"INSERT INTO crp_inv_wardrobe (character_id, data) VALUES (" .. cid .. ", '%s') ON DUPLICATE KEY UPDATE data = '%s'",
			json, json
		)
	end
	triggerClientEvent(player, "inventory->update_items", resourceRoot)
end

local function saveWardrobe(player, data)
	saveWardrobeList(player, mapToList(data))
end

local function loadWardrobe(player)
	if not isElement(player) then
		return
	end
	local cid = wearCharacterId(player)
	if cid <= 0 or not exports.sql or not exports.sql.query_assoc_single then
		return
	end
	local row = exports.sql:query_assoc_single("SELECT data FROM crp_inv_wardrobe WHERE character_id = " .. cid .. " LIMIT 1")
	if row and row.data and tostring(row.data) ~= "" then
		setElementData(player, WARDROBE_KEY, parseWardrobeList(tostring(row.data)), true)
	else
		setElementData(player, WARDROBE_KEY, {}, true)
	end
	setTimer(function(p)
		if isElement(p) then
			reconcileHeldItems(p)
		end
	end, 2000, 1, player)
end

local function isHairModelName(model)
	model = tostring(model or "")
	return model:sub(1, 6) == "Cabelo" or model:sub(1, 5) == "hair."
end

local function meshRunning()
	local res = getResourceFromName("crp_mesh_character")
	return res and getResourceState(res) == "running"
end

local function accRunning()
	local res = getResourceFromName("crp_accesorios")
	return res and getResourceState(res) == "running"
end

local function readMeshPiece(player, slotName, skipHair)
	if not meshRunning() then
		return nil
	end
	local data = exports.crp_mesh_character:getMeshAppearance(player)
	if type(data) ~= "table" then
		return nil
	end
	local slot = data[slotName]
	if type(slot) ~= "table" then
		return nil
	end
	local model = tostring(slot.model or slot[1] or "0")
	local tex = tonumber(slot.tex or slot[2]) or 0
	if model == "0" or model == "" or tex <= 0 then
		return nil
	end
	if model == "body.cueca" then
		return nil
	end
	if skipHair and isHairModelName(model) then
		return nil
	end
	return model, tex
end

local function readAccPiece(player, slotName)
	if not accRunning() then
		return nil
	end
	local value = getElementData(player, "accesorio:slot:" .. slotName)
	if value == nil or value == false then
		return nil
	end
	local key = tostring(value)
	if key == "" or key == "quitar" or key == "false" then
		return nil
	end
	return key
end

local function clearMeshPiece(player, slotName)
	if not meshRunning() then
		return false
	end
	local nextModel, nextTex = "0", 0
	if slotName == "legs" and getElementModel(player) == 7 then
		nextModel, nextTex = "body.cueca", 1
	end
	local ok = exports.crp_mesh_character:setMeshSlot(player, slotName, nextModel, nextTex)
	if ok and slotName == "head" then
		local backup = exports.crp_mesh_character:getMeshHeadBackup(player)
		if type(backup) == "table" and isHairModelName(backup.model) then
			exports.crp_mesh_character:restoreMeshHat(player)
		else
			exports.crp_mesh_character:clearMeshHatBackup(player)
		end
		local barber = getResourceFromName("crp_barber")
		if barber and getResourceState(barber) == "running" and exports.crp_barber and exports.crp_barber.showHair then
			pcall(function()
				exports.crp_barber:showHair(player)
			end)
		end
	end
	if ok then
		exports.crp_mesh_character:saveMeshAppearance(player)
	end
	return ok
end

local function clearAccPiece(player, slotName)
	if not accRunning() then
		return false
	end
	local ok = exports.crp_accesorios:setPlayerSyncedAccessory(player, "quitar", slotName)
	if ok then
		exports.crp_accesorios:persistPlayerAccessories(player)
	end
	return ok
end

local function isBufandaKey(key)
	key = tostring(key or ""):lower()
	return key:find("bufanda", 1, true) ~= nil or key:find("panuelo", 1, true) ~= nil
end

local function accAllowed(def, slotName, key)
	if def.accIf == "bufanda" then
		if slotName == "panuelo" then
			return true
		end
		return isBufandaKey(key)
	end
	if def.accIf == "cadena" then
		return not isBufandaKey(key)
	end
	return true
end

local function returnHeldItem(player, entry)
	local itemId = tonumber(entry and entry.item)
	if not itemId or itemId <= 0 or not exports.items or not exports.items.give then
		return false
	end
	local name = entry.name
	if name ~= nil and tostring(name) == "" then
		name = nil
	end
	local ok = exports.items:give(player, itemId, entry.value, name, entry.value2)
	return ok == true
end

local function findHeldIndex(list, uiSlot, key)
	for i = 1, #list do
		local entry = list[i]
		if entry.held and entry.id == uiSlot and (key == nil or tostring(entry.key or "") == tostring(key)) then
			return i
		end
	end
	return nil
end

local function heldVisualOn(player, entry)
	if tonumber(entry.item) == 24 or tostring(entry.key or "") == "bandana" then
		return getElementData(player, "mascara") == true
	end
	local slotName = tostring(entry.slot or "")
	if slotName ~= "" and slotName ~= "mascara" and accRunning() then
		return readAccPiece(player, slotName) == tostring(entry.key or "")
	end
	return false
end

function reconcileHeldItems(player)
	if not isElement(player) then
		return
	end
	local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
	local changed = false
	local i = 1
	while i <= #list do
		local entry = list[i]
		if entry.held and not heldVisualOn(player, entry) then
			if returnHeldItem(player, entry) then
				table.remove(list, i)
				changed = true
			else
				i = i + 1
			end
		else
			i = i + 1
		end
	end
	if changed then
		saveWardrobeList(player, list)
	end
end

local function bandanaKeepsHead(model)
	model = tostring(model or "")
	return model == "chapeu.tigas" or model == "palha.stars"
end

local function releaseHeadForBandana(player)
	local pending = {}
	for _, slotName in ipairs({ "head", "casco" }) do
		local key = readAccPiece(player, slotName)
		if key then
			pending[#pending + 1] = { kind = "acc", slot = slotName, key = key }
		end
	end
	local model, tex = readMeshPiece(player, "head", true)
	if model and not bandanaKeepsHead(model) then
		pending[#pending + 1] = { kind = "mesh", slot = "head", model = model, tex = tex }
	end
	if #pending == 0 then
		return true
	end
	local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
	local changed = false
	for i = 1, #pending do
		local piece = pending[i]
		local cleared = piece.kind == "acc" and clearAccPiece(player, piece.slot) or clearMeshPiece(player, piece.slot)
		if not cleared then
			if changed then
				saveWardrobeList(player, list)
			end
			return false
		end
		local heldIndex = piece.kind == "acc" and findHeldIndex(list, "cabeza", piece.key) or nil
		if heldIndex then
			if returnHeldItem(player, list[heldIndex]) then
				table.remove(list, heldIndex)
				changed = true
			end
		elseif piece.kind ~= "acc" or not playerHasWearItem(player, piece.key) then
			list[#list + 1] = copyWearEntry("cabeza", piece, string.format("cabeza-%d-%d", getTickCount() % 1000000, math.random(100, 999)))
			changed = true
		end
	end
	if changed then
		saveWardrobeList(player, list)
	end
	return true
end

local function setBandanaWorn(player, enabled)
	if enabled and not releaseHeadForBandana(player) then
		return false
	end
	if meshRunning() and exports.crp_mesh_character.shouldUseMeshForPlayer and exports.crp_mesh_character:shouldUseMeshForPlayer(player) then
		return exports.crp_mesh_character:setMeshBalaclava(player, enabled == true) == true
	end
	if enabled then
		if getElementData(player, "mascara") == true then
			return true
		end
		if accRunning() then
			pcall(function()
				exports.crp_accesorios:stashGorraPlanaForBandana(player)
			end)
		end
		setElementData(player, "mascara", true, true)
		return true
	end
	if getElementData(player, "mascara") ~= true then
		return true
	end
	removeElementData(player, "mascara")
	if accRunning() then
		pcall(function()
			exports.crp_accesorios:restoreGorraPlanaFromBandana(player)
		end)
	end
	return true
end

local function unequipWear(player, slotId)
	local def = WEAR_MAP[slotId]
	if not def then
		return
	end
	if slotId == "rostro" and getElementData(player, "mascara") == true then
		local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
		local index = findHeldIndex(list, "rostro", "bandana")
		local held = index and list[index]
		if held and exports.items and exports.items.roomForItem and exports.items:roomForItem(player, held.item, held.value) < 1 then
			wearNotify(player, "No tienes slots libres.")
			return
		end
		if not setBandanaWorn(player, false) then
			wearNotify(player, "No se pudo quitar.")
			return
		end
		if held and returnHeldItem(player, held) then
			table.remove(list, index)
			saveWardrobeList(player, list)
		end
		return
	end
	local piece
	if def.acc then
		for i = 1, #def.acc do
			local key = readAccPiece(player, def.acc[i])
			if key and accAllowed(def, def.acc[i], key) then
				piece = { kind = "acc", slot = def.acc[i], key = key }
				break
			end
		end
	end
	if piece and piece.kind == "acc" then
		local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
		local index = findHeldIndex(list, slotId, piece.key)
		if index then
			local held = list[index]
			if exports.items and exports.items.roomForItem and exports.items:roomForItem(player, held.item, held.value) < 1 then
				wearNotify(player, "No tienes slots libres.")
				return
			end
			if not clearAccPiece(player, piece.slot) then
				wearNotify(player, "No se pudo quitar.")
				return
			end
			if returnHeldItem(player, held) then
				table.remove(list, index)
				saveWardrobeList(player, list)
			end
			return
		end
		if playerHasWearItem(player, piece.key) then
			if not clearAccPiece(player, piece.slot) then
				wearNotify(player, "No se pudo quitar.")
			end
			return
		end
	end
	if not piece and def.mesh then
		for i = 1, #def.mesh do
			local model, tex = readMeshPiece(player, def.mesh[i], def.skipHair)
			if model then
				piece = { kind = "mesh", slot = def.mesh[i], model = model, tex = tex }
				break
			end
		end
	end
	if not piece then
		wearNotify(player, "No tienes nada puesto ahi.")
		return
	end
	if getPlayerInventorySlotsFree(player) < 1 then
		wearNotify(player, "No tienes slots libres.")
		return
	end
	local cleared = piece.kind == "acc" and clearAccPiece(player, piece.slot) or clearMeshPiece(player, piece.slot)
	if not cleared then
		wearNotify(player, "No se pudo quitar.")
		return
	end
	local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
	list[#list + 1] = copyWearEntry(slotId, piece, string.format("%s-%d-%d", slotId, getTickCount() % 1000000, math.random(100, 999)))
	saveWardrobeList(player, list)
end

local function equipWear(player, ref)
	ref = tostring(ref or "")
	local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
	local index
	for i = 1, #list do
		if list[i].uid == ref then
			index = i
			break
		end
	end
	if not index then
		for i = 1, #list do
			if list[i].id == ref then
				index = i
				break
			end
		end
	end
	local piece = index and list[index]
	if type(piece) ~= "table" then
		return
	end
	local slotId = piece.id
	local def = WEAR_MAP[slotId]
	if not def then
		return
	end
	if slotId == "rostro" and getElementData(player, "mascara") == true then
		wearNotify(player, "Ese lugar ya tiene algo puesto.")
		return
	end
	if slotId == "cabeza" and getElementData(player, "mascara") == true then
		wearNotify(player, "Quítate la bandana para usar la cabeza.")
		return
	end
	if def.acc then
		for i = 1, #def.acc do
			if readAccPiece(player, def.acc[i]) then
				wearNotify(player, "Ese lugar ya tiene algo puesto.")
				return
			end
		end
	end
	if def.mesh then
		for i = 1, #def.mesh do
			if readMeshPiece(player, def.mesh[i], def.skipHair) then
				wearNotify(player, "Ese lugar ya tiene algo puesto.")
				return
			end
		end
	end
	local ok = false
	if piece.kind == "acc" and accRunning() then
		ok = exports.crp_accesorios:setPlayerSyncedAccessory(player, piece.key, piece.slot)
		if ok then
			exports.crp_accesorios:persistPlayerAccessories(player)
		end
	elseif piece.kind == "mesh" and meshRunning() then
		ok = exports.crp_mesh_character:setMeshSlot(player, piece.slot, piece.model, tonumber(piece.tex) or 1)
		if ok then
			exports.crp_mesh_character:saveMeshAppearance(player)
		end
	end
	if not ok then
		wearNotify(player, "No se pudo poner.")
		return
	end
	table.remove(list, index)
	saveWardrobeList(player, list)
end

local function handWearTo(player, target, entry)
	local list = parseWardrobeList(getElementData(target, WARDROBE_KEY))
	local uid = string.format("%s-%d-%d", tostring(entry.id or "ropa"), getTickCount() % 1000000, math.random(100, 999))
	list[#list + 1] = copyWearEntry(entry.id, {
		kind = entry.kind,
		slot = entry.slot,
		model = entry.model,
		tex = entry.tex,
		key = entry.key,
	}, uid)
	saveWardrobeList(target, list)
	local who = (getPlayerName(target) or ""):gsub("_", " ")
	if exports.chat and exports.chat.me then
		exports.chat:me(player, "le pasa una prenda a " .. who .. ".")
	end
	triggerClientEvent(player, "inventory->update_items", resourceRoot)
end

local function canHandWear(player, target)
	if not isElement(player) or not isElement(target) or getElementType(target) ~= "player" or player == target then
		return false
	end
	if not exports.players:isLoggedIn(player) or not exports.players:isLoggedIn(target) then
		return false
	end
	if getElementInterior(player) ~= getElementInterior(target) or getElementDimension(player) ~= getElementDimension(target) then
		wearNotify(player, "Está demasiado lejos.")
		return false
	end
	local px, py, pz = getElementPosition(player)
	local tx, ty, tz = getElementPosition(target)
	if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) > 3 then
		wearNotify(player, "Está demasiado lejos.")
		return false
	end
	if getPlayerInventorySlotsFree(target) < 1 then
		wearNotify(player, "No tiene slots libres.")
		return false
	end
	return true
end

local function giveWardrobePiece(player, target, ref)
	ref = tostring(ref or "")
	local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
	local index
	for i = 1, #list do
		local entry = list[i]
		if entry.uid == ref and entry.held ~= true and entry.held ~= 1 then
			index = i
			break
		end
	end
	if not index then
		wearNotify(player, "No se pudo entregar.")
		return
	end
	local entry = list[index]
	table.remove(list, index)
	saveWardrobeList(player, list)
	handWearTo(player, target, entry)
end

local function giveWornPiece(player, target, slotId)
	slotId = tostring(slotId or "")
	local def = WEAR_MAP[slotId]
	if not def then
		wearNotify(player, "No se pudo entregar.")
		return
	end
	if slotId == "rostro" and getElementData(player, "mascara") == true then
		local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
		local index = findHeldIndex(list, "rostro", "bandana")
		local held = index and list[index]
		if held and exports.items and exports.items.roomForItem and exports.items:roomForItem(target, held.item, held.value) < 1 then
			wearNotify(player, "No tiene slots libres.")
			return
		end
		if not setBandanaWorn(player, false) then
			wearNotify(player, "No se pudo quitar.")
			return
		end
		if held and exports.items and exports.items.give and exports.items:give(target, held.item, held.value, held.name, held.value2) then
			table.remove(list, index)
			saveWardrobeList(player, list)
			local who = (getPlayerName(target) or ""):gsub("_", " ")
			if exports.chat and exports.chat.me then
				exports.chat:me(player, "le pasa una prenda a " .. who .. ".")
			end
			triggerClientEvent(target, "inventory->update_items", resourceRoot)
		end
		return
	end
	local piece
	if def.acc then
		for i = 1, #def.acc do
			local key = readAccPiece(player, def.acc[i])
			if key and accAllowed(def, def.acc[i], key) then
				piece = { kind = "acc", slot = def.acc[i], key = key }
				break
			end
		end
	end
	if piece and piece.kind == "acc" then
		local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
		local index = findHeldIndex(list, slotId, piece.key)
		if index then
			local held = list[index]
			if exports.items and exports.items.roomForItem and exports.items:roomForItem(target, held.item, held.value) < 1 then
				wearNotify(player, "No tiene slots libres.")
				return
			end
			if not clearAccPiece(player, piece.slot) then
				wearNotify(player, "No se pudo quitar.")
				return
			end
			if exports.items and exports.items.give and exports.items:give(target, held.item, held.value, held.name, held.value2) then
				table.remove(list, index)
				saveWardrobeList(player, list)
				local who = (getPlayerName(target) or ""):gsub("_", " ")
				if exports.chat and exports.chat.me then
					exports.chat:me(player, "le pasa una prenda a " .. who .. ".")
				end
				triggerClientEvent(target, "inventory->update_items", resourceRoot)
			end
			return
		end
	end
	if not piece and def.mesh then
		for i = 1, #def.mesh do
			local model, tex = readMeshPiece(player, def.mesh[i], def.skipHair)
			if model then
				piece = { kind = "mesh", slot = def.mesh[i], model = model, tex = tex }
				break
			end
		end
	end
	if not piece then
		wearNotify(player, "No tienes nada puesto ahi.")
		return
	end
	local cleared = piece.kind == "acc" and clearAccPiece(player, piece.slot) or clearMeshPiece(player, piece.slot)
	if not cleared then
		wearNotify(player, "No se pudo quitar.")
		return
	end
	handWearTo(player, target, {
		id = slotId,
		kind = piece.kind,
		slot = piece.slot,
		model = piece.model,
		tex = piece.tex,
		key = piece.key,
	})
end

local function dropWear(player, ref)
	ref = tostring(ref or "")
	local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
	local index
	for i = 1, #list do
		if list[i].uid == ref or (not index and list[i].id == ref) then
			index = i
			if list[i].uid == ref then
				break
			end
		end
	end
	if not index then
		return
	end
	table.remove(list, index)
	saveWardrobeList(player, list)
end

local function wearPlaceBusy(player, def)
	if def.kind == "bandana" then
		if getElementData(player, "mascara") == true then
			return true
		end
		if readMeshPiece(player, "extra2") then
			return true
		end
		if readAccPiece(player, "face") then
			return true
		end
		return false
	end
	if def.acc and readAccPiece(player, def.acc) then
		return true
	end
	return false
end

local function equipWearItem(player, slotIndex, uiSlot)
	slotIndex = tonumber(slotIndex)
	if not slotIndex or not exports.items or not exports.items.get or not exports.items.take then
		return
	end
	local inv = exports.items:get(player)
	local item = inv and inv[slotIndex]
	local itemId = item and tonumber(item.item)
	local def = itemId and ITEM_WEAR[itemId]
	if not def or def.ui ~= tostring(uiSlot or "") then
		wearNotify(player, "Eso no va en ese lugar.")
		return
	end
	if wearPlaceBusy(player, def) then
		wearNotify(player, "Ese lugar ya tiene algo puesto.")
		return
	end
	local variant = def.variant
	if itemId == 158 and tonumber(item.value) == 2 then
		variant = def.variant2 or variant
	end
	local applied = false
	if def.kind == "bandana" then
		applied = setBandanaWorn(player, true)
	else
		if not accRunning() then
			wearNotify(player, "Los accesorios no estan disponibles.")
			return
		end
		applied = exports.crp_accesorios:setPlayerSyncedAccessory(player, variant, def.acc) == true
		if applied then
			exports.crp_accesorios:persistPlayerAccessories(player)
		end
	end
	if not applied then
		wearNotify(player, "No se pudo poner.")
		return
	end
	if not exports.items:take(player, slotIndex) then
		if def.kind == "bandana" then
			setBandanaWorn(player, false)
		else
			clearAccPiece(player, def.acc)
		end
		wearNotify(player, "No se pudo guardar el objeto.")
		return
	end
	local list = parseWardrobeList(getElementData(player, WARDROBE_KEY))
	list[#list + 1] = copyWearEntry(def.ui, {
		kind = "item",
		slot = def.acc or "mascara",
		key = variant or "bandana",
		held = true,
		item = itemId,
		value = item.value,
		name = item.name,
		value2 = item.value2,
	}, string.format("%s-%d-%d", def.ui, getTickCount() % 1000000, math.random(100, 999)))
	saveWardrobeList(player, list)
end

addEvent("crp_inventory:notice", true)

addEvent("crp_inventory:wearEquipItem", true)
addEventHandler("crp_inventory:wearEquipItem", root, function(slotIndex, uiSlot)
	if client ~= source or not isElement(client) then
		return
	end
	equipWearItem(client, slotIndex, uiSlot)
end)

addEvent("crp_inventory:wearUnequip", true)
addEventHandler("crp_inventory:wearUnequip", root, function(slotId)
	if client ~= source or not isElement(client) then
		return
	end
	unequipWear(client, tostring(slotId or ""))
end)

addEvent("crp_inventory:wearGive", true)
addEventHandler("crp_inventory:wearGive", root, function(ref, target, worn)
	if client ~= source or not isElement(client) then
		return
	end
	if not canHandWear(client, target) then
		return
	end
	if worn == true then
		giveWornPiece(client, target, ref)
	else
		giveWardrobePiece(client, target, ref)
	end
end)

addEvent("crp_inventory:wearDrop", true)
addEventHandler("crp_inventory:wearDrop", root, function(ref)
	if client ~= source or not isElement(client) then
		return
	end
	dropWear(client, ref)
end)

addEvent("crp_inventory:wearEquip", true)
addEventHandler("crp_inventory:wearEquip", root, function(slotId)
	if client ~= source or not isElement(client) then
		return
	end
	equipWear(client, tostring(slotId or ""))
end)

local function noticeCharacterId(player)
	return wearCharacterId(player)
end

local function noticeClip(value, maxLen)
	value = tostring(value or "")
	if #value > maxLen then
		value = value:sub(1, maxLen)
	end
	return value
end

local function noticeEscape(value)
	value = tostring(value or "")
	if exports.sql and exports.sql.escape_string then
		return exports.sql:escape_string(value)
	end
	return value:gsub("['\\]", "")
end

local function noticeTrim(cid)
	local rows = exports.sql:query_assoc("SELECT id FROM crp_inv_notices WHERE character_id = " .. cid .. " ORDER BY id DESC")
	if type(rows) ~= "table" or #rows <= 5 then
		return
	end
	local drop = {}
	for i = 6, #rows do
		local id = tonumber(rows[i].id or rows[i].ID)
		if id then
			drop[#drop + 1] = id
		end
	end
	if #drop > 0 then
		exports.sql:query_free("DELETE FROM crp_inv_notices WHERE character_id = " .. cid .. " AND id IN (" .. table.concat(drop, ",") .. ")")
	end
end

local function pushStoredNotices(player)
	local cid = noticeCharacterId(player)
	if not isElement(player) or cid <= 0 or not exports.sql or not exports.sql.query_assoc then
		return
	end
	local rows = exports.sql:query_assoc("SELECT id, title, body, stamp FROM crp_inv_notices WHERE character_id = " .. cid .. " ORDER BY id DESC LIMIT 5")
	local list = {}
	if type(rows) == "table" then
		for i = 1, math.min(5, #rows) do
			local row = rows[i]
			list[#list + 1] = {
				id = tonumber(row.id or row.ID),
				title = tostring(row.title or "AVISO"),
				body = tostring(row.body or ""),
				stamp = tostring(row.stamp or ""),
			}
		end
	end
	triggerClientEvent(player, "crp_inventory:noticeList", player, list)
end

addEventHandler("crp_inventory:noticeStore", root, function(kind, dbId, token, title, body, stamp)
	if client ~= source or not isElement(client) then
		return
	end
	local cid = noticeCharacterId(client)
	if cid <= 0 or not exports.sql or not exports.sql.query_free then
		return
	end
	title = noticeEscape(noticeClip(title, 40))
	body = noticeEscape(noticeClip(body, 400))
	stamp = noticeEscape(noticeClip(stamp, 24))
	if title == "" or body == "" then
		return
	end
	dbId = tonumber(dbId) or 0
	if kind == "update" then
		if dbId <= 0 and exports.sql.query_assoc_single then
			local row = exports.sql:query_assoc_single("SELECT id FROM crp_inv_notices WHERE character_id = " .. cid .. " AND title = '" .. title .. "' ORDER BY id DESC LIMIT 1")
			dbId = tonumber(row and (row.id or row.ID)) or 0
		end
		if dbId > 0 then
			exports.sql:query_free("UPDATE crp_inv_notices SET body = '" .. body .. "', stamp = '" .. stamp .. "' WHERE id = " .. dbId .. " AND character_id = " .. cid)
			return
		end
	end
	local insertId = exports.sql:query_insertid("INSERT INTO crp_inv_notices (character_id, title, body, stamp) VALUES (" .. cid .. ", '" .. title .. "', '" .. body .. "', '" .. stamp .. "')")
	noticeTrim(cid)
	insertId = tonumber(insertId)
	if insertId and insertId > 0 then
		triggerClientEvent(client, "crp_inventory:noticeAck", client, tonumber(token) or 0, insertId)
	end
end)

addEventHandler("crp_inventory:noticeDrop", root, function(dbId, title, stamp)
	if client ~= source or not isElement(client) then
		return
	end
	local cid = noticeCharacterId(client)
	if cid <= 0 or not exports.sql or not exports.sql.query_free then
		return
	end
	dbId = tonumber(dbId) or 0
	if dbId > 0 then
		exports.sql:query_free("DELETE FROM crp_inv_notices WHERE id = " .. dbId .. " AND character_id = " .. cid)
		return
	end
	title = noticeEscape(noticeClip(title, 40))
	stamp = noticeEscape(noticeClip(stamp, 24))
	if title == "" then
		return
	end
	exports.sql:query_free("DELETE FROM crp_inv_notices WHERE character_id = " .. cid .. " AND title = '" .. title .. "' AND stamp = '" .. stamp .. "' ORDER BY id DESC LIMIT 1")
end)

addEventHandler("crp_inventory:noticeClear", root, function()
	if client ~= source or not isElement(client) then
		return
	end
	local cid = noticeCharacterId(client)
	if cid <= 0 or not exports.sql or not exports.sql.query_free then
		return
	end
	exports.sql:query_free("DELETE FROM crp_inv_notices WHERE character_id = " .. cid)
end)

addEventHandler("crp_inventory:noticeFetch", root, function()
	if client ~= source or not isElement(client) then
		return
	end
	pushStoredNotices(client)
end)

addEventHandler("onCharacterLogin", root, function()
	loadWardrobe(source)
	local player = source
	setTimer(function()
		if isElement(player) then
			pushStoredNotices(player)
		end
	end, 1200, 1)
end)

if exports.sql and exports.sql.query_free then
	exports.sql:query_free([[
		CREATE TABLE IF NOT EXISTS crp_inv_wardrobe (
			character_id INT NOT NULL PRIMARY KEY,
			data TEXT NOT NULL
		)
	]])
	exports.sql:query_free([[
		CREATE TABLE IF NOT EXISTS crp_evidence (
			id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
			tray_index INT NOT NULL,
			item INT NOT NULL,
			value INT NOT NULL,
			name VARCHAR(48) NOT NULL,
			KEY idx_evidence_tray (tray_index)
		)
	]])
	exports.sql:query_free([[
		CREATE TABLE IF NOT EXISTS crp_inv_notices (
			id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
			character_id INT NOT NULL,
			title VARCHAR(40) NOT NULL,
			body VARCHAR(400) NOT NULL,
			stamp VARCHAR(24) NOT NULL,
			KEY idx_inv_notice_char (character_id, id)
		)
	]])
end
for _, player in ipairs(getElementsByType("player")) do
	loadWardrobe(player)
	local joined = player
	setTimer(function()
		if isElement(joined) then
			pushStoredNotices(joined)
		end
	end, 2000, 1)
end

end -- startInventoryLogic

-- Iniciar: validar licencia y solo entonces cargar la lógica
addEventHandler("onResourceStart", resourceRoot, function()
    validateLicense(startInventoryLogic)
end)
