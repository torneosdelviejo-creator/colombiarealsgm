--[[

Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
Copyright (C) 2016  DownTown County Roleplay

This program is free software; you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation; either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <http://www.gnu.org/licenses/>.

]]
-- Función para abrir el teléfono desde la tecla
function abrirTelefonoDesdeTecla(player)
    if getElementData(player, "muerto") == true then
        outputChatBox("No puedes usar el telefono mientras estas inconsciente.", player, 255, 0, 0)
        return
    end

    if getElementData(player, "jugando") == true or getElementData(player, "inPaintball") == true then
        outputChatBox("No puedes usar el teléfono mientras estás en paintball.", player, 255, 0, 0)
        return
    end

    -- Buscar el ítem teléfono en el inventario
    local items = get(player)
    if not items then
        outputChatBox("No tienes inventario cargado.", player, 255, 0, 0)
        return
    end
    local telefonoSlot, telefonoItem, telefonoValue
    for slot, itemData in pairs(items) do
        if tonumber(itemData.item) == 7 then
            telefonoSlot = slot
            telefonoItem = itemData.item
            telefonoValue = itemData.value
            break
        end
    end
    if not telefonoItem then
        outputChatBox("No tienes un teléfono en tu inventario.", player, 255, 0, 0)
        return
    end
    local imei = string.format("%15.0f", telefonoValue)
    if string.len(imei) ~= 15 then
        outputChatBox("Este teléfono no está registrado. Compra uno nuevo.", player, 255, 0, 0)
        return
    end
    local con = exports.sql:query_assoc_single("SELECT numero FROM tlf_data WHERE imei = "..imei)
    if not con then
        outputChatBox("Este teléfono no está registrado. Compra uno nuevo.", player, 255, 0, 0)
        return
    end
    local numero = tonumber(con.numero)
    setElementData(player, "numeroTelefono", numero)
    setElementData(player, "imeiTelefono", imei)
    if not isTelefonoEncendido(numero) then
        outputChatBox("Este teléfono estaba apagado, se ha encendido al abrirlo.", player, 0, 255, 0)
        triggerEvent("onEncenderTelefono", player)
    end
    -- Abrir interfaz del teléfono (Phone DX): evento directo servidor->servidor
    triggerEvent("phone:openForPlayer", root, player)
    triggerClientEvent(player, "phone:openFromItem", player, numero, imei)
    exports.chat:me(player, "saca su celular y lo desbloquea")
    outputChatBox("#FFFFFFEl número de su teléfono es: #00FFFF".. tostring(numero) .."#FFFFFF.\nIMEI: "..tostring(imei)..".", player, 255, 255, 255, true)

end

addEvent("phone:abrirDesdeTecla", true)
addEventHandler("phone:abrirDesdeTecla", root, function()
    abrirTelefonoDesdeTecla(source)
end)

local data = { }
local dormirT = { }
local dormirC = { }

local purgaVar = false

local function purgeServerRadioObjects(player)
	local attachRes = getResourceFromName("crp_attach")
	if not attachRes or getResourceState(attachRes) ~= "running" then
		return
	end
	if not exports.crp_attach or not exports.crp_attach.getAttacheds then
		return
	end
	local attached = exports.crp_attach:getAttacheds(player)
	if type(attached) ~= "table" then
		return
	end
	for _, obj in ipairs(attached) do
		if isElement(obj) and getElementType(obj) == "object" and getElementModel(obj) == 1943 then
			pcall(function() exports.crp_attach:detach(obj) end)
			destroyElement(obj)
		end
	end
end

local function setPlayerRadioVisualState(player, active)
	setElementData(player, "radio:Estado", active == true, true)
	purgeServerRadioObjects(player)
	local accRes = getResourceFromName("crp_accesorios")
	if accRes and getResourceState(accRes) == "running" and exports.crp_accesorios and exports.crp_accesorios.setPlayerSyncedAccessory then
		if active == true then
			exports.crp_accesorios:setPlayerSyncedAccessory(player, "walkie_radio", "radio")
		else
			exports.crp_accesorios:setPlayerSyncedAccessory(player, "quitar", "radio")
		end
	end
end

local function normalizeRadioFrequency(freq)
	local n = tonumber(freq)
	if not n or n < 1 or n > 9999 then
		return nil
	end
	return n
end

local function isPlayerOnRadioFrequency(player, freq)
	if not isElement(player) or getElementData(player, "radio:Estado") ~= true then
		return false
	end
	local playerFreq = normalizeRadioFrequency(getElementData(player, "radio:FrecuenciaActiva"))
	local targetFreq = normalizeRadioFrequency(freq)
	return playerFreq ~= nil and targetFreq ~= nil and playerFreq == targetFreq
end

local function refreshRadioRosterForFrequency(freq)
	local target = normalizeRadioFrequency(freq)
	if not target then return end
	for _, p in ipairs(getElementsByType("player")) do
		if isPlayerOnRadioFrequency(p, target) then
			triggerClientEvent(p, "voice:radioRosterChanged", p)
		end
	end
end

local function notifyRadioFrequencyJoin(joiner, freq)
	local target = normalizeRadioFrequency(freq)
	if not target or not isElement(joiner) then return end

	local listeners = {}
	for _, p in ipairs(getElementsByType("player")) do
		if p ~= joiner and isPlayerOnRadioFrequency(p, target) then
			listeners[#listeners + 1] = p
		end
	end
	if #listeners == 0 then return end

	local res = getResourceFromName("crp_notify")
	if not res or getResourceState(res) ~= "running" or not exports.crp_notify then
		return
	end

	for _, p in ipairs(listeners) do
		exports.crp_notify:AddInfo(p, "Radio", "Alguien se conecto a tu frecuencia de radio.")
	end
end

local function onPlayerJoinRadioFrequency(player, freq)
	local normalized = normalizeRadioFrequency(freq)
	if not normalized or not isElement(player) then return false end

	setElementData(player, "radio:FrecuenciaActiva", normalized, true)
	setPlayerRadioVisualState(player, true)
	notifyRadioFrequencyJoin(player, normalized)
	refreshRadioRosterForFrequency(normalized)
	return true
end


function resetPulgaState()
	purgaVar = false
end
addEventHandler("onCharacterLogin", getRootElement(), resetPulgaState)
addEventHandler("onPlayerJoin", getRootElement(), resetPulgaState)

function getNearestVehicle(player, maxDist)
    local x, y, z = getElementPosition(player)
    local nearest, minDist = nil, maxDist or 5
    for _, veh in ipairs(getElementsByType("vehicle")) do
        local vx, vy, vz = getElementPosition(veh)
        local dist = getDistanceBetweenPoints3D(x, y, z, vx, vy, vz)
        if dist < minDist then
            nearest = veh
            minDist = dist
        end
    end
    return nearest
end


local isArmaPolicia =
{
    [ 3 ] = true,
	[ 24 ] = true,
	[ 25 ] = true,
	[ 29 ] = true,
	[ 31 ] = true,
}

local TAVOR_ITEM_ID = 197
local TAVOR_WEAPON_ID = 31
local TAVOR_ITEM_NAME = "IWI Tavor TAR-21"

local function playerHasTavorFlag(player)
	local v = getElementData(player, "arma:tavor")
	return v == true or v == "true" or v == 1
end

local function stripWeaponFully(player, weapon)
	weapon = tonumber(weapon)
	if not isElement(player) or not weapon or weapon < 1 then
		return
	end
	local slot = getSlotFromWeapon(weapon)
	takeWeapon(player, weapon)
	if slot then
		local left = getPedWeapon(player, slot)
		local leftAmmo = getPedTotalAmmo(player, slot) or 0
		if left == weapon and leftAmmo > 0 then
			takeWeapon(player, weapon, leftAmmo)
		end
		if getPedWeapon(player, slot) == weapon then
			takeWeapon(player, weapon)
		end
	end
	if getPedWeapon(player) == weapon then
		setPedWeaponSlot(player, 0)
	end
end

local function isGlassesWeapon(weapon)
	weapon = tonumber(weapon)
	return weapon == 44 or weapon == 45
end

local function snapshotGlasses(player)
	if not isElement(player) then
		return nil
	end
	local slot = getSlotFromWeapon(44) or 9
	local w = getPedWeapon(player, slot) or 0
	if not isGlassesWeapon(w) then
		w = getPedWeapon(player, 9) or 0
		slot = 9
	end
	if not isGlassesWeapon(w) then
		return nil
	end
	return { id = w, ammo = math.max(getPedTotalAmmo(player, slot) or 50, 50) }
end

local function restoreGlasses(player, snap)
	if not snap or not isElement(player) then
		return
	end
	local slot = getSlotFromWeapon(snap.id) or 9
	if getPedWeapon(player, slot) == snap.id then
		return
	end
	giveWeapon(player, snap.id, snap.ammo, false)
end

local function getHandsWeapon(player)
	if not isElement(player) then
		return nil
	end
	local slot5 = getSlotFromWeapon(TAVOR_WEAPON_ID)
	local w5 = (slot5 and getPedWeapon(player, slot5)) or 0
	local ammo5 = (slot5 and getPedTotalAmmo(player, slot5)) or 0
	local current = getPedWeapon(player) or 0
	local currentAmmo = getPedTotalAmmo(player) or 0
	local isTavor = playerHasTavorFlag(player)

	if isTavor and w5 == TAVOR_WEAPON_ID then
		return TAVOR_WEAPON_ID, math.max(ammo5, 1), true
	end
	if current >= 1 and not isGlassesWeapon(current) and current ~= 43 then
		return current, math.max(currentAmmo, 1), (isTavor and current == TAVOR_WEAPON_ID)
	end
	if w5 == TAVOR_WEAPON_ID and ammo5 > 0 then
		return TAVOR_WEAPON_ID, ammo5, isTavor
	end
	for slot = 1, 12 do
		local w = getPedWeapon(player, slot) or 0
		local ammo = getPedTotalAmmo(player, slot) or 0
		if w >= 1 and w ~= 43 and not isGlassesWeapon(w) then
			return w, math.max(ammo, 1), (isTavor and w == TAVOR_WEAPON_ID)
		end
	end
	if isGlassesWeapon(current) then
		return current, math.max(currentAmmo, 1), false
	end
	return nil
end

local notify

local function findOwnedWeaponItem(player, weaponId)
	if not load(player) then
		return nil
	end
	weaponId = tonumber(weaponId)
	local items = data[player].items
	for i = 1, #items do
		local it = items[i]
		if tonumber(it.item) == 29 and tonumber(it.value) == weaponId then
			return it
		end
	end
	return nil
end

local function writeItemValue2(item, ammo)
	ammo = math.max(1, math.floor(tonumber(ammo) or 1))
	item.value2 = ammo
	local index = tonumber(item.index)
	if index then
		exports.sql:query_free("UPDATE items SET value2 = " .. ammo .. " WHERE `index` = " .. index)
	end
end

local function ensurePedWeapon(player, weaponId, ammo)
	weaponId = tonumber(weaponId)
	local slot = getSlotFromWeapon(weaponId)
	if not slot then
		return nil
	end
	if getPedWeapon(player, slot) ~= weaponId then
		giveWeapon(player, weaponId, math.max(1, tonumber(ammo) or 1), false)
	end
	return slot
end

local weaponTransferred = {}

local function markWeaponGiven(player, weaponId)
	weaponId = tonumber(weaponId)
	if not isElement(player) or not weaponId then
		return
	end
	weaponTransferred[player] = weaponTransferred[player] or {}
	weaponTransferred[player][weaponId] = getTickCount()
end

local function wasWeaponJustGiven(player, weaponId)
	local bag = weaponTransferred[player]
	weaponId = tonumber(weaponId)
	local stamp = bag and weaponId and bag[weaponId]
	if not stamp then
		return false
	end
	if getTickCount() - stamp > 8000 then
		bag[weaponId] = nil
		return false
	end
	return true
end

-- Armas que el servidor dio desde la barra rápida (el objeto sigue en el inventario mientras están montadas).
local hotbarArmed = {}

local function ownsWeaponItem(player, weaponId)
	weaponId = tonumber(weaponId)
	if not weaponId or not load(player) then
		return false
	end
	for _, it in ipairs(data[player].items) do
		local itemId = tonumber(it.item)
		if itemId == 29 and tonumber(it.value) == weaponId then
			return true
		end
		if itemId == TAVOR_ITEM_ID and weaponId == TAVOR_WEAPON_ID then
			return true
		end
	end
	return false
end

-- Si el objeto del arma salió del inventario (maletero, suelo, dar...) el arma montada no puede quedarse en el ped:
-- si no, /guardararmas la vuelve a crear y queda duplicada.
local function dropOrphanHotbarWeapons(player)
	local armed = hotbarArmed[player]
	if not armed or not isElement(player) then
		return
	end
	for weaponId in pairs(armed) do
		if not ownsWeaponItem(player, weaponId) then
			armed[weaponId] = nil
			stripWeaponFully(player, weaponId)
			triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, weaponId)
		end
	end
end

local function storePedWeaponToInventory(player, weapon, ammo, forceTavor)
	weapon = tonumber(weapon)
	ammo = tonumber(ammo)
	if not isElement(player) or not weapon or weapon < 1 then
		return false
	end
	if hotbarArmed[player] then
		hotbarArmed[player][weapon] = nil
	end
	if not ammo or ammo < 1 then
		ammo = 1
	end
	if wasWeaponJustGiven(player, weapon) then
		stripWeaponFully(player, weapon)
		return false
	end
	local isTavor = forceTavor == true or (playerHasTavorFlag(player) and weapon == TAVOR_WEAPON_ID)
	local existing = (not isTavor) and findOwnedWeaponItem(player, weapon) or nil
	stripWeaponFully(player, weapon)
	if existing then
		writeItemValue2(existing, ammo)
		notify(player)
	elseif isTavor then
		give(player, TAVOR_ITEM_ID, TAVOR_WEAPON_ID, TAVOR_ITEM_NAME, ammo)
	else
		give(player, 29, weapon, "Arma " .. tostring(weapon), ammo)
	end
	if not isGlassesWeapon(weapon) then
		setElementData(player, "arma:tavor", false)
	end
	return true
end

local function onHotbarWeapon(action, weaponId, ammo)
	local player = client or source
	if client and source ~= client then
		return
	end
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if getElementData(player, "jugando") then
		return
	end
	weaponId = tonumber(weaponId)
	if not weaponId or weaponId < 1 or isGlassesWeapon(weaponId) then
		return
	end
	action = tostring(action or "")
	if wasWeaponJustGiven(player, weaponId) then
		stripWeaponFully(player, weaponId)
		return
	end
	if (action == "mount" or action == "toggle") and not ownsWeaponItem(player, weaponId) then
		stripWeaponFully(player, weaponId)
		triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, weaponId)
		return
	end
	if action == "mount" or action == "toggle" then
		local owned = findOwnedWeaponItem(player, weaponId)
		if owned then
			ammo = tonumber(owned.value2) or 1
		end
		hotbarArmed[player] = hotbarArmed[player] or {}
		hotbarArmed[player][weaponId] = true
	end
	if action == "mount" then
		ensurePedWeapon(player, weaponId, ammo)
		setPedWeaponSlot(player, 0)
	elseif action == "toggle" then
		local slot = ensurePedWeapon(player, weaponId, ammo)
		if not slot then
			return
		end
		if getPedWeapon(player) == weaponId then
			setPedWeaponSlot(player, 0)
		else
			setPedWeaponSlot(player, slot)
		end
	elseif action == "clear" then
		if hotbarArmed[player] then
			hotbarArmed[player][weaponId] = nil
		end
		local slot = getSlotFromWeapon(weaponId)
		local pedAmmo = (slot and getPedTotalAmmo(player, slot)) or 0
		local item = findOwnedWeaponItem(player, weaponId)
		if slot and getPedWeapon(player, slot) == weaponId then
			if item and pedAmmo > 0 then
				writeItemValue2(item, pedAmmo)
			end
			stripWeaponFully(player, weaponId)
			setPedWeaponSlot(player, 0)
			if item then
				notify(player)
			end
		end
	end
end

local function onHotbarDeathStash(list)
	local player = client or source
	if client and source ~= client then
		return
	end
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if getElementData(player, "jugando") then
		return
	end
	if type(list) ~= "table" then
		return
	end
	local seen = {}
	local count = 0
	for i = 1, #list do
		if count >= 8 then
			break
		end
		local entry = list[i]
		if type(entry) == "table" then
			local weaponId = tonumber(entry.weapon)
			local ammo = math.floor(tonumber(entry.ammo) or 1)
			if ammo < 1 then
				ammo = 1
			elseif ammo > 5000 then
				ammo = 5000
			end
			if weaponId and weaponId >= 1 and not seen[weaponId] and getSlotFromWeapon(weaponId) and not isGlassesWeapon(weaponId) then
				seen[weaponId] = true
				count = count + 1
				storePedWeaponToInventory(player, weaponId, ammo, entry.tavor == true and weaponId == TAVOR_WEAPON_ID)
			end
		end
	end
end

local function bindHotbarServerEvents()
	addEvent("crp_inventory:hotbarWeapon", true)
	addEvent("crp_inventory:hotbarDeathStash", true)
	removeEventHandler("crp_inventory:hotbarWeapon", root, onHotbarWeapon)
	removeEventHandler("crp_inventory:hotbarDeathStash", root, onHotbarDeathStash)
	addEventHandler("crp_inventory:hotbarWeapon", root, onHotbarWeapon)
	addEventHandler("crp_inventory:hotbarDeathStash", root, onHotbarDeathStash)
end

bindHotbarServerEvents()

addEventHandler("onResourceStart", root, function(res)
	if res and getResourceName(res) == "crp_inventory" then
		bindHotbarServerEvents()
	end
end)

function consumeHeldWeapon(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	local weapon = getPedWeapon(player)
	local ammo = tonumber(getPedTotalAmmo(player)) or 0
	if not weapon or weapon < 1 or isGlassesWeapon(weapon) then
		return false
	end
	local preferTavor = playerHasTavorFlag(player) and weapon == TAVOR_WEAPON_ID
	local tookTavor = false
	if load(player) then
		local items = data[player].items
		local fallback = nil
		for i = 1, #items do
			local it = items[i]
			local itemId = tonumber(it.item)
			if preferTavor and itemId == TAVOR_ITEM_ID then
				if not take(player, i) then
					return false
				end
				tookTavor = true
				break
			end
			if not fallback and itemId == 29 and tonumber(it.value) == weapon then
				fallback = i
			end
		end
		if not tookTavor and fallback then
			if not take(player, fallback) then
				return false
			end
		end
	end
	stripWeaponFully(player, weapon)
	markWeaponGiven(player, weapon)
	if tookTavor then
		setElementData(player, "arma:tavor", false)
	end
	removeElementData(player, "wid")
	triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, weapon)
	return true, weapon, ammo, tookTavor
end

local repairingVehicles = {}
local isArmaBalas =
{
    [ 22 ] = true,
    [ 23 ] = true,
	[ 24 ] = true,
	[ 25 ] = true,
	[ 26 ] = true,
	[ 27 ] = true,
	[ 28 ] = true,
	[ 29 ] = true,
	[ 32 ] = true,
	[ 30 ] = true,
	[ 31 ] = true,
	[ 33 ] = true,
	[ 34 ] = true,
}

local balasCargador =
{
    [ 22 ] = 12,
    [ 23 ] = 12,
	[ 24 ] = 7,
	[ 25 ] = 1,
	[ 26 ] = 2,
	[ 27 ] = 4,
	[ 28 ] = 50,
	[ 29 ] = 45,
	[ 32 ] = 50,
	[ 30 ] = 30,
	[ 31 ] = 30,
	[ 33 ] = 1,
	[ 34 ] = 1,
}

local ultimaArmaDisparada = {}
local ultimoAutoRecTick = {}
local AUTO_REC_COOLDOWN_MS = 2500

addEventHandler("onPlayerWeaponFire", root, function(weapon)
	if isArmaBalas[weapon] then
		ultimaArmaDisparada[source] = weapon
	end
end)

addEventHandler("onPlayerQuit", root, function()
	ultimaArmaDisparada[source] = nil
	weaponTransferred[source] = nil
end)

-- Rescate si el cliente detecta 0 balas (no debería ocurrir con el bloqueo a ≤1 en cliente).
function devolverArmaCon1Bala(weapon)
	local player = client
	if (not player or not isElement(player)) and source and getElementType(source) == "player" then
		player = source
	end
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	local w = tonumber(weapon)
	if not w or w < 1 or wasWeaponJustGiven(player, w) then
		return
	end
	local slot = getSlotFromWeapon(w)
	giveWeapon(player, w, 1)
	if slot then
		setPedWeaponSlot(player, slot)
	end
end
addEvent("devolverArma1Bala", true)
addEventHandler("devolverArma1Bala", getRootElement(), devolverArmaCon1Bala)

-- Auto-recarga al quedar en 1 bala (misma lógica que /rec).
addEvent("items:autoRecargar", true)
addEventHandler("items:autoRecargar", root, function(weaponID)
	local player = client
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end

	local w = tonumber(weaponID) or getPedWeapon(player)
	if not w or w == 0 or not isArmaBalas[w] then
		return
	end

	local now = getTickCount()
	if ultimoAutoRecTick[player] and (now - ultimoAutoRecTick[player]) < AUTO_REC_COOLDOWN_MS then
		return
	end

	local slot = getSlotFromWeapon(w)
	local total = (slot and getPedTotalAmmo(player, slot)) or 0
	if total > 1 then
		return
	end

	-- Evitar spam: solo auto-recargar si el jugador tiene el cargador correspondiente.
	-- Si no lo tiene, no mostramos mensajes (a diferencia de /rec).
	local _, cargadorSlot = has(player, 43, w)
	if not cargadorSlot then
		ultimoAutoRecTick[player] = now
		return
	end

	ultimoAutoRecTick[player] = now

	-- Ejecuta la recarga estándar (consume cargador si existe).
	utilizarCargador(player)
end)

function isTelefonoEncendido(numero)
	if numero then
		local consulta = exports.sql:query_assoc_single("SELECT `apagado` FROM `tlf_data` WHERE `numero` = "..tostring(numero).." AND `estado` = 0")
		if consulta then
			if tonumber(consulta.apagado) == 0 then
				return true
			else
				return false
			end
		else
			return false
		end
	end
end

local notifyHold = {}
local MAX_NORMAL_SLOTS = 100
local MAX_KEY_SLOTS = 250

local function playerItemCapacity(element)
	if isElement(element) and getElementType(element) == "player" then
		local res = getResourceFromName("crp_inventory")
		if res and getResourceState(res) == "running" then
			local ok, cap = pcall(function()
				return exports.crp_inventory:getPlayerInventoryItemCap(element)
			end)
			if ok and tonumber(cap) then
				return tonumber(cap)
			end
		end
		if getElementData(element, "vip_tier1") then
			return 60
		end
		return 40
	end
	return MAX_NORMAL_SLOTS
end

function countNormalInventorySlots(element)
	local cap = playerItemCapacity(element)
	if not load(element) then
		return 0, cap
	end
	local normalCount = 0
	for _, it in ipairs(data[element].items) do
		local itemId = tonumber(it.item)
		if itemId and itemId ~= 1 and itemId ~= 2 then
			normalCount = normalCount + 1
		end
	end
	return normalCount, cap
end

function countKeyInventorySlots(element)
	if not load(element) then
		return 0, MAX_KEY_SLOTS
	end
	local keyCount = 0
	for _, it in ipairs(data[element].items) do
		local itemId = tonumber(it.item)
		if itemId == 1 or itemId == 2 then
			keyCount = keyCount + 1
		end
	end
	return keyCount, MAX_KEY_SLOTS
end

local limitTakeCount

local function getFreeSlotsForItem(element, itemId, value)
	itemId = tonumber(itemId)
	if not itemId then
		return 0
	end
	if itemId == 1 or itemId == 2 then
		local used, maxKeys = countKeyInventorySlots(element)
		return math.max(0, maxKeys - used)
	end
	local used, maxSlots = countNormalInventorySlots(element)
	local free = math.max(0, maxSlots - used)
	if limitTakeCount then
		return limitTakeCount(element, itemId, value, free)
	end
	return free
end

local function notifyTakeFull(player, used, cap, kind)
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" then
		local msg = kind == "slots"
			and ("No tienes slots libres (" .. tostring(used) .. "/" .. tostring(cap) .. ").")
			or ("No tienes espacio (" .. tostring(used) .. "/" .. tostring(cap) .. ").")
		exports.crp_notify:AddDefault(player, "error", "Inventario", msg)
	end
end

local function takeBlockNotice(player, itemId, value)
	local used, cap = countNormalInventorySlots(player)
	if used >= cap then
		notifyTakeFull(player, used, cap, "items")
		return
	end
	local res = getResourceFromName("crp_inventory")
	if res and getResourceState(res) == "running" then
		local okCap, slotCap = pcall(function()
			return exports.crp_inventory:getPlayerInventorySlotCap(player)
		end)
		local okFree, slotFree = pcall(function()
			return exports.crp_inventory:getPlayerInventorySlotsFree(player)
		end)
		if okCap and okFree and tonumber(slotCap) and tonumber(slotFree) then
			notifyTakeFull(player, tonumber(slotCap) - tonumber(slotFree), tonumber(slotCap), "slots")
			return
		end
	end
	notifyTakeFull(player, used, cap, "items")
end

local function trimTakeBatch(player, batch, indices)
	local itemId = batch[1] and tonumber(batch[1].item)
	local sample = batch[1]
	local free = getFreeSlotsForItem(player, itemId, sample and (sample.val or sample.value))
	if free < 1 then
		takeBlockNotice(player, itemId, sample and (sample.val or sample.value))
		return nil
	end
	if free < #batch then
		local trimmed, trimmedIdx = {}, {}
		for i = 1, free do
			trimmed[i] = batch[i]
			trimmedIdx[i] = indices[i]
		end
		return trimmed, trimmedIdx
	end
	return batch, indices
end

function notify( element, to )
	if notifyHold[element] then
		notifyHold[element].pending = true
		return
	end
	if data[ element ] then
		dropOrphanHotbarWeapons(element)
		if to then
			to = { [ to ] = true }
		else
			to = data[ element ].subscribers
		end
		local items = data[ element ].items
		for value in pairs( to ) do
			triggerClientEvent( value, "syncItems", value, items )
		end
	else
		triggerClientEvent( to, "syncItems", to )
	end
end

function beginInventoryBatch(element)
	if not isElement(element) then
		return
	end
	local hold = notifyHold[element]
	if not hold then
		hold = { depth = 0, pending = false }
		notifyHold[element] = hold
	end
	hold.depth = hold.depth + 1
end

function endInventoryBatch(element)
	if not isElement(element) then
		return
	end
	local hold = notifyHold[element]
	if not hold then
		return
	end
	hold.depth = hold.depth - 1
	if hold.depth <= 0 then
		local pending = hold.pending
		notifyHold[element] = nil
		if pending then
			notify(element)
		end
	end
end

local function itemsMatch(a, b)
	if not a or not b then
		return false
	end
	if tonumber(a.item) ~= tonumber(b.item) then
		return false
	end
	if tostring(a.value) ~= tostring(b.value) then
		return false
	end
	if tostring(a.value2 or "") ~= tostring(b.value2 or "") then
		return false
	end
	if tostring(a.name or "") ~= tostring(b.name or "") then
		return false
	end
	return true
end

-- Debe coincidir con ITEMS_AGRUPABLES del cliente (crp_inventory).
local ITEMS_AGRUPABLES = {
	[3] = true, [4] = true, [10] = true, [18] = true, [19] = true, [20] = true, [21] = true,
	[22] = true, [29] = true, [43] = true, [40] = true, [59] = true, [62] = true,
	[74] = true, [75] = true, [82] = true, [86] = true, [87] = true, [117] = true,
	[119] = true, [127] = true, [155] = true, [169] = true, [179] = true, [180] = true,
	[183] = true, [184] = true, [185] = true, [186] = true, [187] = true, [188] = true,
	[44] = true, [201] = true, [202] = true, [203] = true, [204] = true,
	[205] = true, [206] = true, [207] = true,
}

local function normalizeGroupedItemValue(itemId, value)
	itemId = tonumber(itemId)
	if itemId == 29 or itemId == 43 or itemId == 40 or itemId == 59 or itemId == 62 or itemId == 119
		or itemId == 183 or itemId == 184 or itemId == 185 or itemId == 186 or itemId == 187 or itemId == 188
		or itemId == 44 or itemId == 201 or itemId == 202 or itemId == 203 or itemId == 204
		or itemId == 205 or itemId == 206 or itemId == 207 then
		return tonumber(value)
	end
	return value
end

local function playerNeedsNewSlot(element, itemId, value)
	itemId = tonumber(itemId)
	if not itemId or itemId == 1 or itemId == 2 then
		return false
	end
	if not ITEMS_AGRUPABLES[itemId] then
		return true
	end
	if not load(element) then
		return true
	end
	local want = tostring(normalizeGroupedItemValue(itemId, value) or "")
	for _, it in ipairs(data[element].items) do
		if tonumber(it.item) == itemId then
			local have = tostring(normalizeGroupedItemValue(itemId, it.value) or "")
			if have == want then
				return false
			end
		end
	end
	return true
end

function countGroupedInventorySlots(element)
	if not load(element) then
		return 0
	end
	local seen = {}
	local n = 0
	for _, it in ipairs(data[element].items) do
		local id = tonumber(it.item)
		if id and id ~= 1 and id ~= 2 then
			if ITEMS_AGRUPABLES[id] then
				local sig = tostring(id) .. ":" .. tostring(normalizeGroupedItemValue(id, it.value))
				if not seen[sig] then
					seen[sig] = true
					n = n + 1
				end
			else
				n = n + 1
			end
		end
	end
	return n
end

function roomForItem(element, itemId, value)
	return getFreeSlotsForItem(element, itemId, value)
end

limitTakeCount = function(element, itemId, value, freeRows)
	freeRows = math.max(0, tonumber(freeRows) or 0)
	if freeRows < 1 then
		return 0
	end
	if not isElement(element) or getElementType(element) ~= "player" then
		return freeRows
	end
	if not playerNeedsNewSlot(element, itemId, value) then
		return freeRows
	end
	local res = getResourceFromName("crp_inventory")
	if not res or getResourceState(res) ~= "running" then
		return freeRows
	end
	local ok, slotFree = pcall(function()
		return exports.crp_inventory:getPlayerInventorySlotsFree(element)
	end)
	slotFree = ok and tonumber(slotFree) or freeRows
	if slotFree < 1 then
		return 0
	end
	if ITEMS_AGRUPABLES[tonumber(itemId)] then
		return freeRows
	end
	return math.min(freeRows, slotFree)
end

local function itemsMatchGrouped(a, b)
	if not a or not b then
		return false
	end
	local itemId = tonumber(a.item)
	if itemId ~= tonumber(b.item) then
		return false
	end
	if ITEMS_AGRUPABLES[itemId] then
		return normalizeGroupedItemValue(itemId, a.value) == normalizeGroupedItemValue(itemId, b.value)
	end
	return itemsMatch(a, b)
end

function itemsMatchForQuantity(a, b)
	return itemsMatchGrouped(a, b)
end

function groupStorageRows(rows)
	rows = normalizeSqlRows(rows)
	if type(rows) ~= "table" then
		return {}
	end

	local grouped = {}
	local order = {}
	for i = 1, #rows do
		local row = rows[i]
		if not row then
			break
		end
		local itemId = tonumber(row.item)
		local dbIndex = tonumber(row.index) or tonumber(row["index"])
		local key
		if ITEMS_AGRUPABLES[itemId] then
			key = tostring(itemId) .. "|" .. tostring(normalizeGroupedItemValue(itemId, row.value))
		else
			key = tostring(itemId)
				.. "|" .. tostring(row.value or "")
				.. "|" .. tostring(row.value2 or "")
				.. "|" .. tostring(row.name or "")
		end

		local entry = grouped[key]
		if entry then
			entry.quantity = (entry.quantity or 1) + 1
		else
			grouped[key] = {
				index = dbIndex,
				item = itemId,
				value = row.value,
				value2 = row.value2,
				name = row.name,
				quantity = 1,
			}
			order[#order + 1] = key
		end
	end

	local result = {}
	for i = 1, #order do
		result[#result + 1] = grouped[order[i]]
	end
	return result
end

function normalizeSqlRows(sql)
	local rows = {}
	if type(sql) ~= "table" then
		return rows
	end
	for _, v in pairs(sql) do
		if type(v) == "table" and v.item ~= nil then
			rows[#rows + 1] = v
		end
	end
	table.sort(rows, function(a, b)
		return (tonumber(a.index) or tonumber(a["index"]) or 0) < (tonumber(b.index) or tonumber(b["index"]) or 0)
	end)
	return rows
end

local MAX_MOCHILA_ITEMS = 500
local MAX_MALETERO_ITEMS = 1000
local MAX_MUEBLE_ITEMS = 1000

local function countStorageRows(tableName, storageKey, storageId)
	storageId = tonumber(storageId)
	if not storageId then
		return 0
	end
	local row = exports.sql:query_assoc_single(
		"SELECT COUNT(*) AS total FROM " .. tableName .. " WHERE " .. storageKey .. " = " .. storageId
	)
	return math.max(0, tonumber(row and (row.total or row["total"])) or 0)
end

function getMochilaItemCount(mochilaID)
	return countStorageRows("items_mochilas", "mochilaID", mochilaID)
end

function getMochilaFreeSpace(mochilaID)
	return math.max(0, MAX_MOCHILA_ITEMS - getMochilaItemCount(mochilaID))
end

function getMaleteroItemCount(vehicleID)
	return countStorageRows("maleteros", "vehicleID", vehicleID)
end

function getMaleteroFreeSpace(vehicleID)
	return math.max(0, MAX_MALETERO_ITEMS - getMaleteroItemCount(vehicleID))
end

function getMuebleItemCount(muebleID)
	return countStorageRows("items_muebles", "muebleID", muebleID)
end

function getMuebleFreeSpace(muebleID)
	return math.max(0, MAX_MUEBLE_ITEMS - getMuebleItemCount(muebleID))
end

local function buildStorageMatchWhere(storageKey, storageId, ref)
	local nameCond = ref.name and ("name = '" .. exports.sql:escape_string(tostring(ref.name)) .. "'") or "name IS NULL"
	local valueCond = "value = '" .. exports.sql:escape_string(tostring(ref.value)) .. "'"
	local value2Cond = ref.value2 and ("value2 = " .. tonumber(ref.value2)) or "value2 IS NULL"
	return string.format(
		"%s = %d AND item = %d AND %s AND %s AND %s",
		storageKey, storageId, ref.item, valueCond, value2Cond, nameCond
	)
end

function buildStorageMatchWhereGrouped(storageKey, storageId, ref)
	local itemId = tonumber(ref.item)
	if ITEMS_AGRUPABLES[itemId] then
		local valueCond = "value = '" .. exports.sql:escape_string(tostring(ref.value)) .. "'"
		return string.format("%s = %d AND item = %d AND %s", storageKey, storageId, itemId, valueCond)
	end
	return buildStorageMatchWhere(storageKey, storageId, ref)
end

local function fetchGroupedMochilaRows(mochilaID)
	local sql = exports.sql:query_assoc(
		"SELECT `index`, item, value, value2, name FROM items_mochilas WHERE mochilaID = " .. tonumber(mochilaID)
	)
	return groupStorageRows(sql or {})
end

local function fetchGroupedMuebleRows(muebleID)
	local sql = exports.sql:query_assoc(
		"SELECT `index`, item, value, value2, name FROM items_muebles WHERE muebleID = " .. tonumber(muebleID)
	)
	return groupStorageRows(sql or {})
end

local function refreshMochilaUI(source, mochilaID, tipo)
	triggerClientEvent(source, "onAbrirMochila", source, mochilaID, tipo, fetchGroupedMochilaRows(mochilaID))
end

local function refreshMuebleUI(source, muebleID, tipo)
	triggerClientEvent(source, "onAbrirMueble", source, source, muebleID, tipo, fetchGroupedMuebleRows(muebleID))
end

local function getItemDbIndex(row)
	if not row then
		return nil
	end
	return tonumber(row.index) or tonumber(row["index"])
end

local function collectMatchingInventorySlots(element, refItem, amount, matchFn)
	matchFn = matchFn or itemsMatchGrouped
	if not load(element) or not refItem then
		return {}, {}
	end
	local inv = data[element].items
	local pickedSlots = {}
	local pickedItems = {}
	amount = math.max(1, math.floor(tonumber(amount) or 1))
	for slot = #inv, 1, -1 do
		local it = inv[slot]
		if matchFn(it, refItem) then
			pickedSlots[#pickedSlots + 1] = slot
			pickedItems[#pickedItems + 1] = it
			if #pickedSlots >= amount then
				break
			end
		end
	end
	return pickedSlots, pickedItems
end

local function buildInsertRowsForTakenItems(pickedSlots, pickedItems, takenPairs)
	local slotItems = {}
	for i = 1, #pickedSlots do
		slotItems[pickedSlots[i]] = pickedItems[i]
	end

	local insertRows = {}
	local affectedIds = {}
	local removedItems = {}
	for i = 1, #takenPairs do
		local item = slotItems[takenPairs[i].slot]
		if item then
			local id = item.item
			local value = item.value
			local value2 = item.value2
			local name = item.name or exports.items:getName(id)
			local name2 = "NULL"
			if name then
				name2 = "'" .. exports.sql:escape_string(tostring(name)) .. "'"
			end
			if id == 7 then
				value = string.format("%13.0f", value)
			end
			insertRows[#insertRows + 1] = {
				id = id,
				value = value,
				value2 = value2,
				name2 = name2,
			}
			removedItems[#removedItems + 1] = item
			affectedIds[id] = true
		end
	end
	return insertRows, affectedIds, removedItems
end

function transferMatchingItems(from, to, refItem, amount)
	amount = math.max(1, math.floor(tonumber(amount) or 1))
	if not isElement(from) or not isElement(to) or not refItem then
		return 0, "invalid"
	end
	if not load(from) or not load(to) then
		return 0, "load_failed"
	end

	local inv = data[from].items
	local pickedSlots = {}
	local toGive = {}

	for slot = #inv, 1, -1 do
		local it = inv[slot]
		if itemsMatchGrouped(it, refItem) then
			pickedSlots[#pickedSlots + 1] = slot
			toGive[#toGive + 1] = it
			if #pickedSlots >= amount then
				break
			end
		end
	end

	if #pickedSlots == 0 then
		return 0, "none"
	end

	if #pickedSlots < amount then
		amount = #pickedSlots
	end

	local free = getFreeSlotsForItem(to, refItem.item, refItem.value)
	local transferCount = math.min(#pickedSlots, free)
	if transferCount <= 0 then
		return 0, "space"
	end
	if transferCount < #pickedSlots then
		while #pickedSlots > transferCount do
			table.remove(pickedSlots)
			table.remove(toGive)
		end
	end

	local template = toGive[1]
	local function formatTransferValue(it)
		if it.item == 7 then
			return string.format("%13.0f", it.value)
		elseif tonumber(it.value) ~= nil then
			return tonumber(it.value)
		end
		return tostring(it.value)
	end

	beginInventoryBatch(from)
	beginInventoryBatch(to)

	local taken, takenPairs = takeManyBySlots(from, pickedSlots)
	if taken <= 0 then
		endInventoryBatch(to)
		endInventoryBatch(from)
		return 0, "take_failed"
	end

	local slotItems = {}
	for i = 1, #pickedSlots do
		slotItems[pickedSlots[i]] = toGive[i]
	end
	local actualGive = {}
	for i = 1, #takenPairs do
		actualGive[#actualGive + 1] = slotItems[takenPairs[i].slot]
	end

	local template = actualGive[1]
	local ok
	if template.item == 178 or tonumber(template.item) == 200 then
		local batch = {}
		for i = 1, #actualGive do
			local it = actualGive[i]
			batch[#batch + 1] = {
				item = it.item,
				val = formatTransferValue(it),
				name = it.name,
				value2 = it.value2,
				transferFromItemIndex = it.index,
				count = 1,
			}
		end
		ok = giveMany(to, batch)
	else
		ok = giveMany(to, {
			{
				item = template.item,
				val = formatTransferValue(template),
				name = template.name,
				value2 = template.value2,
				transferFromItemIndex = template.index,
				count = #actualGive,
			},
		})
	end

	if not ok then
		local rollbackBatch = {}
		for i = 1, #actualGive do
			local it = actualGive[i]
			rollbackBatch[#rollbackBatch + 1] = {
				item = it.item,
				val = formatTransferValue(it),
				name = it.name,
				value2 = it.value2,
			}
		end
		giveMany(from, rollbackBatch)
		endInventoryBatch(to)
		endInventoryBatch(from)
		return 0, "give_failed"
	end

	endInventoryBatch(to)
	endInventoryBatch(from)

	if isDineroSucioItemId(template.item) then
		setTimer(function(p)
			if isElement(p) then
				mergeAllDineroSucioForPlayer(p, true)
			end
		end, 80, 1, to)
	end

	return taken
end

local function clampNeedValue(value)
	value = tonumber(value) or 100
	if value < 0 then return 0 end
	if value > 100 then return 100 end
	return value
end

local function syncVestState(player, equipped)
	if not isElement(player) then
		return
	end
	local on = equipped == true
	setElementData(player, "Chaleco", on)
	setElementData(player, "bulletproof", on)
end

local function clearVestState(player)
	syncVestState(player, false)
end

local function adjustNeedPair(player, primaryKey, legacyKey, delta)
	if not isElement(player) then return end
	local current = tonumber(getElementData(player, primaryKey))
		or tonumber(getElementData(player, legacyKey))
		or 100
	local newValue = clampNeedValue(current + (tonumber(delta) or 0))
	setElementData(player, primaryKey, newValue)
	setElementData(player, legacyKey, newValue)
	return newValue
end

addEvent("items:adjustCansancio", true)
addEventHandler("items:adjustCansancio", root, function(delta)
	if not client or not isElement(client) or client ~= source then return end
	delta = tonumber(delta) or 0
	if delta > 20 or delta < -80 then
		outputDebugString("[items] adjustCansancio delta sospechoso de " .. getPlayerName(client) .. ": " .. tostring(delta), 2)
		return
	end
	local current = tonumber(getElementData(client, "cansancio")) or 100
	setElementData(client, "cansancio", clampNeedValue(current + delta))
end)

addEvent("shield:finishCharging", true)
addEventHandler("shield:finishCharging", root, function(targetArmor)
	if not client or not isElement(client) or client ~= source then
		return
	end
	if not getElementData(client, "using_shield") then
		return
	end

	local current = getPedArmor(client)
	local wanted = math.floor(math.min(100, math.max(0, tonumber(targetArmor) or current)))
	if wanted > current + 55 then
		outputDebugString("[items] shield:finishCharging sospechoso de " .. getPlayerName(client), 2)
		setElementData(client, "using_shield", false)
		return
	end

	setPedArmor(client, wanted)
	setElementData(client, "using_shield", false)
	if wanted >= 1 then
		syncVestState(client, true)
	else
		clearVestState(client)
	end
end)

local rayaNextAt = {}
local RAYA_COOLDOWN_MS = 2 * 60 * 1000
local RAYA_SHIELD = 20
local RAYA_CHARGE_MS = 30000

local function notifyRaya(player, kind, title, msg)
	if exports.crp_notify then
		pcall(function()
			if kind == "error" and exports.crp_notify.AddError then
				exports.crp_notify:AddError(player, title, msg)
			elseif kind == "warn" and exports.crp_notify.AddWarning then
				exports.crp_notify:AddWarning(player, title, msg)
			elseif exports.crp_notify.AddSuccess then
				exports.crp_notify:AddSuccess(player, title, msg)
			end
		end)
	end
	outputChatBox(msg, player, kind == "error" and 255 or 200, kind == "error" and 60 or 200, 80)
end

local function useRaya(player, slot, leftoverLines)
	if not isElement(player) then return false end
	if getElementData(player, "muerto") then
		notifyRaya(player, "error", "Raya", "No puedes usar eso ahora.")
		return false
	end
	local now = getTickCount()
	local waitUntil = rayaNextAt[player] or 0
	if now < waitUntil then
		local left = math.ceil((waitUntil - now) / 1000)
		notifyRaya(player, "warn", "Raya", "Espera " .. left .. "s para echar otra raya.")
		return false
	end
	if getElementData(player, "using_shield") then
		notifyRaya(player, "warn", "Raya", "Ya estás cargando escudo. Espera a que termine.")
		return false
	end

	take(player, slot)
	if leftoverLines and leftoverLines > 0 then
		for _ = 1, leftoverLines do
			give(player, 21, 1)
		end
	end

	rayaNextAt[player] = now + RAYA_COOLDOWN_MS
	adjustNeedPair(player, "hambre", "hunger", -3)
	adjustNeedPair(player, "sed", "sede", -3)
	local hp = getElementHealth(player) or 100
	if hp > 20 then
		setElementHealth(player, math.max(20, hp - 3))
	end
	exports.chat:me(player, "echa una raya.")

	if not getElementData(player, "muerto") then
		setPedAnimation(player, "gangs", "smkcig_prtl", 5000, true, true, false, false)
		setTimer(function(p)
			if isElement(p) and not getElementData(p, "muerto") then
				setPedAnimation(p, false)
			end
		end, 5000, 1, player)
	end

	setElementData(player, "droga", "raya")
	triggerClientEvent(player, "droga.raya", player)

	local armor = getPedArmor(player) or 0
	local add = math.min(RAYA_SHIELD, math.max(0, 100 - armor))
	if add > 0 then
		setElementData(player, "using_shield", true)
		triggerClientEvent(player, "shield:startCharging", player, armor, add, RAYA_CHARGE_MS / 1000, {
			label = "Echando una raya...",
			subtitle = "Escudo +" .. tostring(add),
			icon = ":items/images/23.png",
		})
	end
	return true
end

addEventHandler("onPlayerQuit", root, function()
	rayaNextAt[source] = nil
end)

local function getID( element )
	if getElementType( element ) == "player" then
		return exports.players:getCharacterID( element )
	end
end

function load( element, force )
	if isElement( element ) then
		local elementID = getID( element )
		if elementID then
			if force or not data[ element ] or data[ element ].id ~= elementID then
				data[ element ] = {
					['items'] = { },
					['subscribers'] = { },
					id = elementID
				}
				local i = exports.sql:query_assoc( "SELECT `index`, item, value, value2, name FROM items WHERE owner = " .. elementID .. " ORDER BY `index` ASC" )
				for key, value in ipairs( i ) do
					table.insert( data[ element ].items, value )
				end
				if getElementType( element ) == "player" then
					data[ element ].subscribers[ element ] = true
					notify( element, element )
					triggerEvent("onCheckRelojYMochila", element)
				end
				return true
			end
			return true
		end
		return false, "Element has no unique ID"
	end
	return false, tostring( element ) .. " is no element"
end

local function subscribe( element, to )
	if load( to ) then
		data[ to ].subscribers[ element ] = true
		return true
	end
	return false, "Unable to load element"
end

function get( element )
	if load( element ) then
		return data[ element ].items
	end
end
 
local function formatGiveValue(item, val)
	if tonumber(item) == 7 then
		return string.format("%13.0f", val)
	end
	return val
end

local function appendGiveRow(element, item, value, name, value2, transferFromItemIndex)
	if item == 12 and not value2 then
		value2 = value.index or value
	end

	local row = {
		index = value.index,
		item = item,
		value = value.storedValue,
		value2 = value2,
		name = name,
	}
	table.insert(data[element].items, row)

	if value2 then
		exports.sql:query_free("UPDATE items SET value2 = " .. tonumber(value2) .. " WHERE `index` = " .. row.index)
	end

	if item == 178 then
		local albumRes = getResourceFromName("album_clrs")
		if albumRes and getResourceState(albumRes) == "running" then
			local characterId = exports.players:getCharacterID(element)
			local fromIndex = tonumber(transferFromItemIndex)
			if fromIndex and characterId then
				exports.album_clrs:transferAlbumItem(fromIndex, row.index, characterId)
			else
				exports.album_clrs:registerAlbum(element, row.index)
			end
		end
	end

	if item == 200 then
		local fromIndex = tonumber(transferFromItemIndex)
		if fromIndex and fromIndex ~= tonumber(row.index) and exports.sql and exports.sql.query_free then
			exports.sql:query_free("UPDATE crp_evidence SET tray_index = " .. tonumber(row.index) .. " WHERE tray_index = " .. fromIndex)
		end
	end

	return true
end

local function insertGiveRows(element, item, val, name, value2, transferFromItemIndex, count)
	count = math.max(1, tonumber(count) or 1)
	if not load(element) then
		return false, "Unable to load element"
	end
	if type(item) ~= "number" or (type(val) ~= "number" and type(val) ~= "string") then
		return false, "Invalid Parameters"
	end

	local name2 = "NULL"
	if name then
		name2 = "'" .. exports.sql:escape_string(tostring(name)) .. "'"
	else
		name = tostring(exports.items:getName(item))
	end

	local storedValue = formatGiveValue(item, val)
	local ownerId = getID(element)

	if count == 1 then
		local index, error = exports.sql:query_insertid(
			"INSERT INTO items (owner, item, value, name) VALUES (" .. ownerId .. ", " .. item .. ", '%s', " .. name2 .. ")",
			storedValue
		)
		if error then
			outputDebugString(error)
		end
		if not index then
			return false, "MySQL Query failed"
		end
		appendGiveRow(element, item, { index = index, storedValue = storedValue }, name, value2, transferFromItemIndex)
		return true
	end

	local valueSql = exports.sql:escape_string(tostring(storedValue))
	local parts = {}
	for _ = 1, count do
		table.insert(parts, string.format("(%d, %d, '%s', %s)", ownerId, item, valueSql, name2))
	end

	local firstIndex, error = exports.sql:query_insertid(
		"INSERT INTO items (owner, item, value, name) VALUES " .. table.concat(parts, ", ")
	)
	if error then
		outputDebugString(error)
	end
	if not firstIndex then
		return false, "MySQL Query failed"
	end

	for offset = 0, count - 1 do
		local rowValue2 = value2
		if item == 12 and not rowValue2 then
			rowValue2 = firstIndex + offset
		end
		appendGiveRow(
			element,
			item,
			{ index = firstIndex + offset, storedValue = storedValue },
			name,
			rowValue2,
			transferFromItemIndex
		)
	end

	return true
end

function give(element, item, val, name, value2, transferFromItemIndex)
	local ok, err = insertGiveRows(element, item, val, name, value2, transferFromItemIndex, 1)
	if not ok then
		return false, err
	end

	notify(element)
	if isDineroSucioItemId(item) then
		setTimer(function(p)
			if isElement(p) then
				mergeAllDineroSucioForPlayer(p, true)
			end
		end, 80, 1, element)
	end
	return true
end

local function giveBatchSignature(entry)
	local item = tonumber(entry.item or entry.itemID)
	local val = entry.val
	if val == nil then
		val = entry.value
	end
	if val == nil and entry.weaponID ~= nil then
		val = entry.weaponID
	end
	if val == nil then
		val = 1
	end
	if item == 7 then
		val = string.format("%13.0f", tonumber(val) or val)
	else
		val = tostring(val)
	end
	local value2 = entry.value2 or entry.ammo or entry.balas
	return string.format(
		"%d|%s|%s|%s",
		item,
		val,
		tostring(entry.name or ""),
		tostring(value2 or "")
	)
end

local function consolidateGiveBatch(batch)
	local groups, order = {}, {}
	for _, entry in ipairs(batch) do
		local item = tonumber(entry.item or entry.itemID)
		if item == 178 or item == 200 then
			order[#order + 1] = { single = entry }
		else
			local sig = giveBatchSignature(entry)
			if not groups[sig] then
				groups[sig] = {
					item = item,
					val = entry.val or entry.value or (entry.weaponID ~= nil and entry.weaponID or 1),
					name = entry.name,
					value2 = entry.value2 or entry.ammo or entry.balas,
					transferFromItemIndex = entry.transferFromItemIndex,
					count = 0,
				}
				order[#order + 1] = { group = sig }
			end
			local count = math.max(1, tonumber(entry.count or entry.qty) or 1)
			groups[sig].count = groups[sig].count + count
		end
	end
	return groups, order
end

-- Entrega varios stacks sin sincronizar el inventario en cada unidad (evita lag).
function giveMany(element, batch)
	if type(batch) ~= "table" or #batch == 0 then
		return false, "Batch vacio"
	end
	if not load(element) then
		return false, "Unable to load element"
	end

	local mergeDinero = false
	local groups, order = consolidateGiveBatch(batch)
	for _, step in ipairs(order) do
		if step.single then
			local entry = step.single
			local item = tonumber(entry.item or entry.itemID)
			local val = entry.val or entry.value or (entry.weaponID ~= nil and entry.weaponID or 1)
			local ok, err = insertGiveRows(
				element,
				item,
				val,
				entry.name,
				entry.value2 or entry.ammo or entry.balas,
				entry.transferFromItemIndex,
				math.max(1, tonumber(entry.count or entry.qty) or 1)
			)
			if not ok then
				notify(element)
				return false, err
			end
			if isDineroSucioItemId(item) then
				mergeDinero = true
			end
		else
			local group = groups[step.group]
			local ok, err = insertGiveRows(
				element,
				group.item,
				group.val,
				group.name,
				group.value2,
				group.transferFromItemIndex,
				group.count
			)
			if not ok then
				notify(element)
				return false, err
			end
			if isDineroSucioItemId(group.item) then
				mergeDinero = true
			end
		end
	end

	notify(element)
	if mergeDinero then
		setTimer(function(p)
			if isElement(p) then
				mergeAllDineroSucioForPlayer(p, true)
			end
		end, 80, 1, element)
	end
	return true
end

function take( element, slot )
	if load( element ) then
		if data[ element ].items[ slot ] then
			local success, error = exports.sql:query_free( "DELETE FROM items WHERE `index` = " .. data[ element ].items[ slot ].index )
			if success then
				table.remove( data[ element ].items, slot )
				notify( element )
				return true
			end
			return false, "MySQL Query failed"
		end
		return false, "No such slot exists"
	end
	return false, "Unable to load element"
end

function takeManyBySlots(element, slots)
	if not load(element) or type(slots) ~= "table" or #slots == 0 then
		return 0, {}
	end

	local seenSlots = {}
	local sorted = {}
	for i = 1, #slots do
		local slot = tonumber(slots[i])
		if slot and not seenSlots[slot] then
			seenSlots[slot] = true
			sorted[#sorted + 1] = slot
		end
	end
	if #sorted == 0 then
		return 0, {}
	end
	table.sort(sorted, function(a, b) return a > b end)

	local slotDbPairs = {}
	local seenDb = {}
	for i = 1, #sorted do
		local slot = sorted[i]
		local dbIndex = getItemDbIndex(data[element].items[slot])
		if dbIndex and not seenDb[dbIndex] then
			seenDb[dbIndex] = true
			slotDbPairs[#slotDbPairs + 1] = { slot = slot, dbIndex = dbIndex }
		end
	end
	if #slotDbPairs == 0 then
		return 0, {}
	end

	local dbIndices = {}
	for i = 1, #slotDbPairs do
		dbIndices[i] = slotDbPairs[i].dbIndex
	end

	local ok = exports.sql:query_free("DELETE FROM items WHERE `index` IN (" .. table.concat(dbIndices, ",") .. ")")
	if not ok then
		return 0, {}
	end

	table.sort(slotDbPairs, function(a, b)
		return a.slot > b.slot
	end)
	for i = 1, #slotDbPairs do
		local slot = slotDbPairs[i].slot
		if data[element].items[slot] then
			table.remove(data[element].items, slot)
		end
	end

	notify(element)
	return #slotDbPairs, slotDbPairs
end


function take2( element, item, value, onlyOne )
	if load( element ) then
		local success = false
		local want = tonumber(value)
		for key, v in ipairs( get(element) ) do
			if v.item == item and tonumber(v.value) == want then
				if onlyOne and success then
					    iprint('this case')
					return success

				else
					take(element, key) 
					success = true
					iprint('NO this case')
				end
			end
		end
		return success
	end	
end


function count(element, itemID)
    if not load(element) then return 0 end

    local cantidad = 0
    for _, v in ipairs(get(element)) do
        if v.item == itemID then
            cantidad = cantidad + 1
        end
    end
    return cantidad
end


function take3(element, item)
	if load( element ) then
		for key, v in ipairs( get(element) ) do
			if v.item == item then
				take(element, key)
				take3(element, item)
			end
		end
	end	
end

function hasPhone( element, item, value, name )
	-- we need a base to work on
	if load( element ) then
		-- at least the item is needed
		if type( item ) == 'number' then
			-- check if he has it
			for key, v in ipairs( data[ element ].items ) do
				if v.item == item and ( not value or string.format("%13.0f",v.value) == string.format("%13.0f",value) ) and ( not name or v.name == name ) then
					return true, key, v
				end
			end
			return false -- nope, no error either
		end
		return false, "Invalid Parameters"
	end
	return false, "Unable to load element"
end

function has( element, item, value, name )
	-- we need a base to work on
	if load( element ) then
		-- at least the item is needed
		if type( item ) == 'number' then
			-- check if he has it
			for key, v in ipairs( data[ element ].items ) do
				if v.item == item and ( not value or v.value == value ) and ( not name or v.name == name ) then
					return true, key, v
				end
			end
			return false -- nope, no error either
		end
		return false, "Invalid Parameters"
	end
	return false, "Unable to load element"
end


function HasItem(element, item, value, name, amount)
	if not load(element) then
		return false, "Unable to load element"
	end
	local count = 0
	for key, v in ipairs(data[element].items) do
		if v.item == item and (not value or v.value == value) and (not name or v.name == name) then
			count = count + 1
		end
	end
	if count < amount then
		return false, amount - count
	end
	return true, count
end

function has2( element, item, value, amount )
	if load( element ) then
		local count = 0
		for key, v in ipairs( data[ element ].items ) do
			if v.item == item and ( not value or v.value == value ) then
				count = count + 1
			end
		end
		if count >= amount then
			return true, count
		end
		return false, count
	end
	return false, "Unable to load element"
end

function unload( element )
	if data[ element ] then
		data[ element ].items = nil
		notify( element )
		data[ element ] = nil
		return true
	end
	return false, "Element has no loaded items"
end

local function unsubscribe( element, from )
	if from then
		if load( from ) then
			data[ from ].subscribers[ element ] = nil
		end
		return true
	else
		for key, value in pairs( data ) do
			if value.subscribers[ element ] then
				value.subscribers[ element ] = nil
			end
		end
	end
end

addEventHandler( "onElementDestroy", root,
	function( )
		unload( source )
	end
)

addEventHandler( "onPlayerQuit", root,
	function( )
		unload( source )
		unsubscribe( source )
	end
)
local SPEED_ITEM_ID = 140
local SPEED_DURATION = 15000 -- 15 segundos
local SPEED_COOLDOWN = 300000 -- 5 minutos
local SPEED_MULTIPLIER = 1.5

addEventHandler( "onCharacterLogin", root,
	function( )
		removeElementData(source, "mascara")
		load( source, true )
	end
)

addEventHandler( "onCharacterLogout", root,
	function( )
		unload( source )
		unsubscribe( source )
	end
)

addEvent( "loadItems", true )
addEventHandler( "loadItems", root,
	function( )
		if source == client then
			if exports.players:isLoggedIn( source ) then
				load( source, true )
			end
		end
	end
)


addEventHandler( "onResourceStart", resourceRoot,
	function( )
		-- Realizar ajustes --
		for k, v in pairs(balasCargador) do
			setWeaponProperty(k, "pro", "maximum_clip_ammo", v+1)
			setWeaponProperty(k, "std", "maximum_clip_ammo", v+1)
			setWeaponProperty(k, "poor", "maximum_clip_ammo", v+1)
		end
	end
)


timer = {}
mochila = {}

timer2 = {}
casco = {}
_toys = {}
local PARSE_NAMES = {
	basic = "básico",
	medium = "medio",
	pro = "profesional",
}

-- NOTA: había un setTimer(100ms) que recorría todos los _toys de todos los
-- jugadores pero con setElementDimension/Interior comentados → CPU regalada.
-- bone_attach ya mantiene el objeto; no hace falta ese barrido.

addEventHandler('onCharacterLogout', root,
	function()
		for i,v in pairs(_toys) do
			for player, av in pairs(v) do
				if isElement(av[1]) then
					if player == source then
						destroyElement( av[1] )
					end
				end
			end
		end
	end
)



function scaleGummyDamage(player, amount)
    return tonumber(amount) or 0
end

local ITEM_PACK_DON_GUMMY = 183
local ITEM_GOMITA_DON_GUMMY = 184

local function extractGummyPack(player, slot, amount)
	if not isElement(player) or not exports.players:isLoggedIn(player) then
		return false
	end
	slot = tonumber(slot)
	amount = math.floor(tonumber(amount) or 0)
	if not slot or amount < 1 then
		return false
	end

	local inv = get(player)
	if not inv or not inv[slot] or inv[slot].item ~= ITEM_PACK_DON_GUMMY then
		return false
	end

	local units = tonumber(inv[slot].value) or 0
	if units < 1 then
		outputChatBox("Este pack no tiene gomitas.", player, 255, 120, 80)
		return false
	end

	amount = math.min(amount, units)
	local ok = giveMany(player, {
		{ item = ITEM_GOMITA_DON_GUMMY, val = 1, count = amount },
	})
	if not ok then
		outputChatBox("No tienes espacio para más gomitas.", player, 255, 80, 80)
		return false
	end

	take(player, slot)
	local remaining = units - amount
	if remaining > 0 then
		give(player, ITEM_PACK_DON_GUMMY, remaining)
	end

	exports.chat:me(player, "saca " .. amount .. " Gomita(s) Don Gummy del pack.")
	outputChatBox("Sacaste " .. amount .. " Gomita(s) Don Gummy del pack.", player, 120, 255, 160)
	return true
end

addEvent("items:gummyExtractPack", true)
addEventHandler("items:gummyExtractPack", root, function(slot, amount)
	if client ~= source then
		return
	end
	extractGummyPack(source, slot, amount)
end)

-- Joyas del inventario -> variantes persistentes de crp_accesorios.
-- Al volver a usar la misma joya se limpia únicamente su slot; una variante
-- distinta del mismo slot (por ejemplo otro reloj) reemplaza la anterior.
local ITEM_ACCESSORIES = {
	[189] = { variant = "anillo", slot = "ring", label = "Anillo de Diamantes" },
	[190] = { variant = "ap_1", slot = "wrist", label = "Reloj AP" },
	[191] = { variant = "aretas_w", slot = "ears", label = "Aretas de Plata" },
	[192] = { variant = "aretas", slot = "ears", label = "Aretas Naranjas" },
	[193] = { variant = "cubana_manilla", slot = "wrist_r", label = "Manilla Cubana" },
	[194] = { variant = "patek_1", slot = "wrist", label = "Reloj Patek" },
	[195] = { variant = "rm_1", slot = "wrist", label = "Reloj RM" },
}

local function toggleItemAccessory(player, definition)
	local accessoryResource = getResourceFromName("crp_accesorios")
	if not accessoryResource or getResourceState(accessoryResource) ~= "running" then
		outputChatBox("El sistema de accesorios no está disponible.", player, 255, 80, 80)
		return false
	end

	local dataKey = "accesorio:slot:" .. definition.slot
	local equipped = tostring(getElementData(player, dataKey) or "")
	local removing = equipped == definition.variant
	local variant = removing and "quitar" or definition.variant
	local ok = exports.crp_accesorios:setPlayerSyncedAccessory(player, variant, definition.slot)

	if not ok then
		outputChatBox("No se pudo cambiar este accesorio.", player, 255, 80, 80)
		return false
	end

	outputChatBox(
		removing and ("Te quitaste: " .. definition.label) or ("Te pusiste: " .. definition.label),
		player, 120, 255, 160
	)
	return true
end

local consumeProp = {}

local function clearConsumeProp(player)
	local obj = consumeProp[player]
	if obj and isElement(obj) then
		pcall(function()
			local bone = getResourceFromName("bone_attach")
			if bone and getResourceState(bone) == "running" then
				exports.bone_attach:detachElementFromBone(obj)
			end
		end)
		if isElement(obj) then
			destroyElement(obj)
		end
	end
	consumeProp[player] = nil
end

local function playConsumeFX(player, kind)
	if not isElement(player) then
		return
	end
	triggerClientEvent(root, "items:consumeFX", player, kind == "can" and "drink" or kind)
	if getElementData(player, "muerto") then
		return
	end
	clearConsumeProp(player)
	local isDrink = (kind == "drink" or kind == "can")
	local model = isDrink and 1486 or 2703
	local obj = createObject(model, 0, 0, 0)
	if not obj then
		if isDrink then
			setPedAnimation(player, "BAR", "dnk_stndm_loop", 3000, false, false, false)
		else
			setPedAnimation(player, "food", "eat_burger", 3000, false, false, false)
		end
		return
	end
	setElementCollisionsEnabled(obj, false)
	setObjectScale(obj, isDrink and 0.78 or 0.62)
	setElementInterior(obj, getElementInterior(player))
	setElementDimension(obj, getElementDimension(player))
	consumeProp[player] = obj
	local bone = getResourceFromName("bone_attach")
	if bone and getResourceState(bone) == "running" then
		if isDrink then
			exports.bone_attach:attachElementToBone(obj, player, 12, 0.05, 0.02, 0.05, 0, -90, 0)
		else
			exports.bone_attach:attachElementToBone(obj, player, 12, 0.08, 0.04, 0.06, 0, -90, 20)
		end
	else
		attachElements(obj, player, 0.12, 0.28, 0.02)
	end
	if isDrink then
		setPedAnimation(player, "BAR", "dnk_stndm_loop", 3000, false, false, false)
	else
		setPedAnimation(player, "food", "eat_burger", 3000, false, false, false)
	end
	setTimer(function()
		clearConsumeProp(player)
		if isElement(player) and not getElementData(player, "muerto") then
			setPedAnimation(player, false)
		end
	end, 3200, 1)
end

addEventHandler("onPlayerQuit", root, function()
	clearConsumeProp(source)
end)

addEvent( "items:use", true )
addEventHandler( "items:use", root,
	function( slot )
		-- source == client falla en algunos builds (client nil); el evento ya es trusted desde cliente.
		if isElement(source) and getElementType(source) == "player" then
			outputDebugString("[items] items:use called by "..tostring(getPlayerName(source)).." (slot:"..tostring(slot)..")")
			if exports.players:isLoggedIn( source ) then
				local item = get( source )[ slot ]
				if item then
					local id = item.item
					local index = item.index
					local value = item.value
					local value2 = item.value2
					local name = item.name or getName( id )
					local stormRes = getResourceFromName("crp_tormenta")
					if stormRes and getResourceState(stormRes) == "running" and exports.crp_tormenta:isPlayerInStorm(source) then
						if id == 29 or id == 43 then
							outputChatBox("En la tormenta solo puedes usar la Colt y el machete de la partida.", source, 255, 0, 0)
							return
						end
					end
					if getElementData(source, "jailed") then
						if not string.find(name, "Prision") then
							outputChatBox("No puedes usar este item ahora.", source, 255, 0, 0)
							return
						end
					else
						if string.find(name, "Prision") then
							outputChatBox("Este item es de prisión. No puedes usarlo.", source, 255, 0, 0)
							take( source, slot )
							return
						end
					end
					if id == 1 then
						local vehicle = exports.vehicles:getVehicle( tonumber(value) )
						if vehicle then
							if getPedOccupiedVehicle(source) and getPedOccupiedVehicle(source) == vehicle and getVehicleType(vehicle) == "Bike" then
								outputChatBox("Has intentado bugear el sistema de cierre, intentando cerrar una moto estando subido a ella. Incidente reportado.", source, 255, 0, 0)
								exports.logsic:addLogMessage("bugs", "El jugador " .. getPlayerName(source) .. " ha intentado bugear el sistema de cierre de vehículos #3 Cerrar una moto estando subida a ella desde el inventario.")
								return
							end
							local x, y, z = getElementPosition( source )
							if getElementDimension( source ) == getElementDimension( vehicle ) and getDistanceBetweenPoints3D( x, y, z, getElementPosition( vehicle ) ) < 20 then
							    setPedAnimation( source, "ghands", "gsign3lh" )
								exports.vehicles:toggleLock( source, vehicle )
								triggerClientEvent("onSonidoMando", source, x, y, z)
								setVehicleOverrideLights(vehicle, 2)
							else
								outputChatBox( "(( Este vehiculo está muy lejos. ))", source, 255, 0, 0 )
							end
						else
							outputChatBox( "(( Este vehiculo no existe o está inactivo. Usa /misvehs para más info. ))", source, 255, 0, 0 )
						end
					elseif id == 2 then
						local interior = exports.interiors:getInterior( value )
						if interior then
							local dimension = getElementDimension( source )
							local x, y, z = getElementPosition( source )
							if dimension == getElementDimension( interior.inside ) and getDistanceBetweenPoints3D( x, y, z, getElementPosition( interior.inside ) ) < 5 then
								exports.interiors:toggleLock( source, interior.inside )
							elseif dimension == getElementDimension( interior.outside ) and getDistanceBetweenPoints3D( x, y, z, getElementPosition( interior.outside ) ) < 5 then
								exports.interiors:toggleLock( source, interior.outside )
							else
								outputChatBox( "(( Este interior está muy lejos. ))", source, 255, 0, 0 )
							end
						else
							outputChatBox( "(( Este interior no existe. ))", source, 255, 0, 0 )
						end
					elseif id == 3 then
						take( source, slot ) 
						exports.chat:me( source, "se come un/a "..name..".")
						if getElementData(source, "hambre") < 100 then
							setElementData( source, "hambre", getElementData( source, "hambre" ) + math.random(5, 10) )
						end
					    local gordura = getPedStat(source, 21)
						if gordura < 1000 then
							triggerEvent ("onGestionarPeso",source,21,gordura+1) 
						end
						playConsumeFX(source, "food")
					elseif id == 134 then
						take( source, slot ) 
						exports.chat:me( source, "se come un/a "..name..".")
						if getElementData(source, "hambre") < 100 then
							setElementData( source, "hambre", getElementData( source, "hambre" ) + math.random(5, 10) )
						end
					    local gordura = getPedStat(source, 21)
						if gordura < 1000 then
							triggerEvent ("onGestionarPeso",source,21,gordura+1) 
						end
						playConsumeFX(source, "food")
					elseif id == 135 then
						take( source, slot ) 
						exports.chat:me( source, "se come un/a "..name..".")
						if getElementData(source, "hambre") < 100 then
							setElementData( source, "hambre", getElementData( source, "hambre" ) + math.random(5, 10) )
						end
					    local gordura = getPedStat(source, 21)
						if gordura < 1000 then
							triggerEvent ("onGestionarPeso",source,21,gordura+1) 
						end
						playConsumeFX(source, "food")
					elseif id == 4 then
						take( source, slot )
						exports.chat:me( source, "coge un/a " .. name .. " y se lo bebe." )
						if getElementData(source, "sed") < 100 then
							setElementData( source, "sed", getElementData( source, "sed" ) + math.random(5, 10) )
						end
						if value == 1001 then
							outputChatBox("Al ser café, has recuperado parte de tu cansancio.", source, 0, 255, 0)
							if getElementData(source, "cansancio") < 60 then
								setElementData( source, "cansancio", getElementData( source, "cansancio" ) + math.random(5, 10) )
							end
						else
							local n = string.lower(tostring(name or ""))
							if string.find(n, "speed", 1, true) or string.find(n, "amper", 1, true) then
								outputChatBox("El energizante te quita un poco el sueño.", source, 0, 255, 0)
								if getElementData(source, "cansancio") < 60 then
									setElementData( source, "cansancio", getElementData( source, "cansancio" ) + math.random(4, 8) )
								end
							end
						end
						playConsumeFX(source, "drink")
					elseif id == 5 then -- Skin, ropa
						outputChatBox("En el nuevo sistema, las SKIN están desactivadas. Disculpe las molestias.", source, 255, 0, 0)
						take( source, slot )
					elseif id == 6 then -- Tarjeta antigua
						take ( source, slot )
						outputChatBox("Este item está obsoleto.", source, 255, 0, 0)
					elseif id == 7 then
						if getElementData(source, "jugando") == true or getElementData(source, "inPaintball") == true then
							outputChatBox("No puedes usar el teléfono mientras estás en paintball.", source, 255, 0, 0)
							return
						end
						local imei = string.format("%13.0f",value)
						if string.len(imei) ~= 15 then outputChatBox("Este teléfono no está registrado. Compra uno nuevo.", source, 255, 0, 0) return end
						local con = exports.sql:query_assoc_single("SELECT `numero` FROM `tlf_data` WHERE `imei` = "..imei)
						if not con then outputChatBox("Este teléfono no está registrado. Compra uno nuevo.", source, 255, 0, 0) return end
						setElementData( source, "numeroTelefono", tonumber(con.numero) )
						setElementData( source, "imeiTelefono", imei )
						if not isTelefonoEncendido(tonumber(con.numero)) then
							outputChatBox("Este teléfono estaba apagado, se ha encendido al darle click.", source, 0, 255, 0)
							triggerEvent("onEncenderTelefono", source)
						end

						local phoneRes = getResourceFromName("Phone")
						if phoneRes and getResourceState(phoneRes) == "running" then
							local phoneOpen = false
							pcall(function()
								phoneOpen = exports.Phone:isPhoneOpen(source) == true
							end)
							if phoneOpen then
								pcall(function()
									exports.Phone:closePhone(source)
								end)
								return
							end
						end
						triggerEvent("phone:openForPlayer", root, source)
						triggerClientEvent(source, "phone:openFromItem", source, tonumber(con.numero), imei)
						exports.chat:me(source, "saca su celular y lo desbloquea")
						outputChatBox( "Nº de teléfono: " .. tostring(con.numero) .. ". IMEI: "..tostring(imei)..".", source, 255, 255, 255 )
					elseif id == 8 then
						if exports.players:isValidLanguage( value ) then
							local learned, error = exports.players:learnLanguage( source, value )
							if learned then
								take( source, slot )
								outputChatBox( "Has aprendido lo basico de " .. exports.players:getLanguageName( value ) .. ".", source, 0, 255, 0 )
							elseif error == 1 then
								outputChatBox( "Idioma invalido - " .. value .. ".", source, 255, 0, 0 )
							elseif error == 2 then
								outputChatBox( "Ya estas hablando " .. exports.players:getLanguageName( value ) .. ".", source, 255, 0, 0 )
							elseif error == 3 then
								outputChatBox( "No puedes aprender mas idiomas.", source, 255, 0, 0 )
							else
								outputChatBox( "MySQL-Error.", source, 255, 0, 0 )
							end
						else
							outputChatBox( "Invalid Language code - " .. value .. ".", source, 255, 0, 0 )
						end
					elseif id == 123 then
						local t = fromJSON(value)
						_toys[t[2]] = _toys[t[2]] or {}
						_toys[t[2]][source] = _toys[t[2]][source] or {}

						local check = true

						if isElement(_toys[t[2]][source][1]) then
							exports.bone_attach:detachElementFromBone(_toys[t[2]][source][1])
							destroyElement(_toys[t[2]][source][1])

							if _toys[t[2]][source][2] == t[1] then
								check = false
								exports.chat:me(source, 'se quita su '..name:sub(1, #name-2))
							end
						end

						if check then
							_toys[t[2]][source][1] = createObject(t[1], getElementPosition( source ))
							_toys[t[2]][source][2] = t[1]
							setObjectScale(_toys[t[2]][source][1], (t[9] or 1))
							setElementCollisionsEnabled( _toys[t[2]][source][1], false )

							setTimer(
								function(t, player)
									exports.bone_attach:attachElementToBone(_toys[t[2]][player][1], player, 1, t[3], t[4], t[5], t[6], t[7], t[8])
								end,
							100,1, t, source)

							exports.chat:me(source, 'se coloca un/a '..name:sub(1, #name-2))
						end
					elseif id == 9 then
					    local h, m = getTime()
						exports.chat:me( source, "mira la hora en su reloj." )
						exports.chat:ame( source, "Reloj", "El reloj marca las "..h..":"..m.."")
					elseif id == 10 then
						take( source, slot )
						if getElementData(source, "sed") < 100 then
							setElementData( source, "sed", getElementData( source, "sed" ) + 10 )
						end
						exports.chat:me( source, "coge un/a " .. name .. " y se lo bebe." )
						playConsumeFX(source, "drink")
						if not getElementData( source, "alcohol" ) then setElementData(source, "alcohol", 0) end
						local alcohol = tonumber(getElementData( source, "alcohol" ))
						if value == 15 then
							if alcohol > 12 then
								setElementData ( source, "alcohol", alcohol + 5 )
								exports.chat:me( source, "se tambalea de un lado a otro por la borrachera." )
							elseif alcohol > 0 then
								setElementData ( source, "alcohol", alcohol + 5 )
							else 
								setElementData ( source, "alcohol", 5 )
							end
						elseif value == 20 then
							if alcohol > 12 then
								setElementData ( source, "alcohol", alcohol + 7 )
								exports.chat:me( source, "se tambalea de un lado a otro por la borrachera." )
							elseif alcohol > 0 then
								setElementData ( source, "alcohol", alcohol + 7 )
							else 
								setElementData ( source, "alcohol", 7 )
							end
						elseif value == 30 then
							if alcohol > 12 then
								setElementData ( source, "alcohol", alcohol + 8 )
								exports.chat:me( source, "se tambalea de un lado a otro por la borrachera." )
							elseif alcohol > 0 then
								setElementData ( source, "alcohol", alcohol + 8 )
							else 
								setElementData ( source, "alcohol", 8 )
							end
						elseif value == 80 or value == 90 or value == 50 then
							if alcohol > 12 then
								setElementData ( source, "alcohol", alcohol + 10 )
								exports.chat:me( source, "se tambalea de un lado a otro por la borrachera." )
							elseif alcohol > 0 then
								setElementData ( source, "alcohol", alcohol + 10 )
							else 
								setElementData ( source, "alcohol", 10 )
							end
						end
					elseif id == 11 then
						if type( value ) == "number" and value ~= 1008 then
							if isElement (casco [source]) or getElementData ( source, "Cascos" ) == 1 then		
								exports.chat:me( source, "se quita el casco." )
								removeElementData ( source, "Cascos" )
								if isElement(casco [source]) then destroyElement (casco [source]) end
								cascoRestoreHair(source)
							else				
								createHelmet(source,value)
							end
                        end
					elseif id == 12 then 
						outputDebugString(string.format("[items] items:use mochila: source=%s slot=%s id=%s value=%s value2=%s index=%s",
							tostring(isElement(source) and getPlayerName(source) or source),
							tostring(slot),
							tostring(id),
							tostring(value),
							tostring(value2),
							tostring(index)
						))
						if not value2 or tonumber(value) < 5 then
							outputChatBox("¡Ups! Esta mochila es antigua. Ya te la hemos cambiado por una nueva; haz click en ella para usarla.", source, 255, 0, 0)
							if tonumber(value) < 5 then
								give(source, 12, tonumber(value)+2080, name, index)
							else
								give(source, 12, value, name, index)
							end
							take(source, slot)
							return
						end
						local count = 0
						for k, v in ipairs(get(source)) do
							if v.item == 12 then
								count = count + 1
							end
						end
						if count > 1 then outputChatBox("¡Ups! Sólo puedes tener 1 mochila en tu inventario. Borra todas menos 1.", source, 255, 0, 0) return end
						local sql = fetchGroupedMochilaRows(value2)
						setElementData(source, "mochilaID", value2)
						setElementData(source, "mochilaModel", value)
						triggerClientEvent(source, "onAbrirMochila", source, value2, 1, sql)
						if not getElementData ( source, "Bags" ) then
							setElementData ( source, "Bags", true )
							setElementData ( source, "BagsModel", tonumber(value))
							local x,y,z = getElementPosition (source)
							local dim = getElementDimension (source)
							local int = getElementInterior (source)
							if isElement (mochila [source]) then destroyElement (mochila [source]) end						 
							mochila [source] = createObject ( value, x, y, z )
							setElementDimension ( mochila [source], dim )
							setElementInterior ( mochila [source], int )
							if tonumber(value) == 2081 then
								exports.bone_attach:attachElementToBone(mochila [source],source,3,0,-0.2,0,90,0,0)
							elseif tonumber(value) == 2082 then
								exports.bone_attach:attachElementToBone(mochila [source],source,3,0,0,-0.15,0,0,180)
							elseif tonumber(value) == 2083 then
								exports.bone_attach:attachElementToBone(mochila [source],source,3,0,0,-0.2,0,0,180)
							elseif tonumber(value) == 2084 then
								exports.bone_attach:attachElementToBone(mochila [source],source,3,0,-0.005,-0.18,0,0,90) 
							end
						end
					elseif id == 13 then
						take(source, slot)
						triggerClientEvent ( "items:copy", source )
					elseif id == 14 then
					    exports.chat:me( source, "abre su caja de cigarrillos." )
				     	take( source, slot )
					    give(source, 15, 20 )
                        outputChatBox("Tienes 20 cigarrillos, cada vez que clickees en el se gastará uno.", source, 0, 255, 0)
					elseif id == 15 then
						if has(source, 26) then
							if getElementData(source, "mechero") == true then
								local value = tonumber(value)
								if value >= 1 then
									local value2 = value-1
									local value2 = tonumber(value2)
									outputChatBox("Estás fumando un cigarrillo, te quedan "..value2..".", source, 0, 255, 0)
									triggerEvent("onFumarCigarro", source, source)
									setElementData(source, "mechero", false)
									take(source, slot)
									give(source, 15, value2)
								else
									outputChatBox("Has gastado tus cigarrillos.", source, 255, 0, 0)
									take(source, slot)
								end
							else
								outputChatBox("Primero saca el mechero y enciendelo", source, 255, 0, 0)
							end
						else
							exports.chat:me(source, "rebusca en su bolsillo pero no encuentra un mechero.")
							outputChatBox("No tienes un mechero con el que encender el cigarro.", source, 255, 0, 0)
						end
					elseif id == 58 then
						-- Cigarrillo Electronico: equipar/desequipar vape en mano (toggle)
						triggerEvent("vape:toggleEquip", root, source)
						return
					elseif id == 145 then
						-- Gorra Blessed W Merch (caps_wmerch) — id 145 en item_list (no confundir con 142 Silvadora)
						triggerClientEvent(source, "caps_wmerch:useItemEquip", source, "cap2_alt")
						return
					elseif id == 146 then
						triggerClientEvent(source, "caps_wmerch:useItemEquip", source, "cap1_alt")
						return
					elseif id == 147 then
						triggerClientEvent(source, "caps_wmerch:useItemEquip", source, "cap_420")
						return
					elseif id == 158 then
						-- Cadenas (item 158): value 1 = normal, value 2 = bandido
						local chainValue = tonumber(value) or 1
						local chainKey = (chainValue == 2) and "cadena_bandido" or "cadena"
						triggerClientEvent(source, "accesorios:equipFromItem", source, chainKey)
						return
					elseif id == 159 then
						triggerClientEvent(source, "accesorios:equipFromItem", source, "reloj_richar")
						return
					elseif id == 160 then
						triggerClientEvent(source, "accesorios:equipFromItem", source, "gorro_vans")
						return
					elseif id == 161 then
						triggerClientEvent(source, "accesorios:equipFromItem", source, "gorro_nike")
						return
					elseif id == 162 then
						triggerClientEvent(source, "accesorios:equipFromItem", source, "javivi_mascara")
						return
					elseif id == 163 then
						triggerClientEvent(source, "accesorios:equipFromItem", source, "lentes_cross")
						return
					elseif id == 164 then
						triggerClientEvent(source, "accesorios:equipFromItem", source, "chaleco_supreme")
						return
					elseif id == 165 then
						triggerClientEvent(source, "accesorios:equipFromItem", source, "versace")
						return
					elseif ITEM_ACCESSORIES[id] then
						toggleItemAccessory(source, ITEM_ACCESSORIES[id])
						return
					elseif id == 16 then
						local dni = 20000000 + tonumber(exports.players:getCharacterID(source))
						local dni = tonumber(dni)
						exports.chat:me(source, "saca el DNI de su cartera y lo observa")
						outputChatBox( "Tu DNI es ".. tostring(dni) .. ".", source, 0, 255, 0)
					elseif id == 170 then
						triggerClientEvent(source, "crp_traspaso_vip:openPanel", source, slot)
						return
					elseif id == 177 then
						local mundialRes = getResourceFromName("skin-marigu")
						if not mundialRes or getResourceState(mundialRes) ~= "running" then
							outputChatBox("El sistema mundial no está disponible.", source, 255, 0, 0)
							return
						end
						triggerClientEvent(source, "mundial:usarCorneta", source)
					elseif id == 178 then
						local albumRes = getResourceFromName("album_clrs")
						if not albumRes or getResourceState(albumRes) ~= "running" then
							outputChatBox("El album no está disponible.", source, 255, 0, 0)
							return
						end
						exports.album_clrs:registerAlbum(source, index)
						exports.album_clrs:openAlbumForPlayer(source, index)
					elseif id == 179 then
						local albumRes = getResourceFromName("album_clrs")
						if not albumRes or getResourceState(albumRes) ~= "running" then
							outputChatBox("El sistema de figuritas no está disponible.", source, 255, 0, 0)
							return
						end
						exports.album_clrs:openPackForPlayer(source, slot)
					elseif id == 180 then
						local albumRes = getResourceFromName("album_clrs")
						if not albumRes or getResourceState(albumRes) ~= "running" then
							outputChatBox("El sistema de figuritas no está disponible.", source, 255, 0, 0)
							return
						end
						exports.album_clrs:openPackForPlayer(source, slot)
					elseif id == 183 then
						outputChatBox("Doble clic en el pack y elige cuántas gomitas quieres sacar.", source, 180, 220, 255)
					elseif id == 184 then
						take(source, slot)
						exports.chat:me(source, "se come una Gomita Don Gummy.")
						if getElementData(source, "hambre") < 100 then
							setElementData(source, "hambre", getElementData(source, "hambre") + math.random(3, 6))
						end
						GummyBuff.start(source)
						playConsumeFX(source, "food")
					elseif id == 188 then
						outputChatBox("Bolsa vacía para empacar gomitas. Arrástrala a la mesa de producción Don Gummy.", source, 180, 220, 255)
					elseif id == 197 then
						local wSlot = getSlotFromWeapon(TAVOR_WEAPON_ID)
						local armaFromSlot = getPedWeapon(source, wSlot)
						local balasFromArma = getPedTotalAmmo(source, wSlot) or 0
						if armaFromSlot == TAVOR_WEAPON_ID and balasFromArma <= 1 then
							stripWeaponFully(source, TAVOR_WEAPON_ID)
							armaFromSlot = getPedWeapon(source, wSlot)
							balasFromArma = getPedTotalAmmo(source, wSlot) or 0
						end
						if armaFromSlot and armaFromSlot ~= 0 and balasFromArma ~= 0 then
							outputChatBox("Ya tienes un fusil en las manos. Usa /guardararma primero.", source, 255, 0, 0)
							return
						end
						take(source, slot)
						local ammo = tonumber(value2)
						if not ammo or ammo < 1 then
							ammo = tonumber(value) or 31
						end
						exports.chat:me(source, "saca su IWI Tavor TAR-21 y le quita el seguro.", "(Arma)")
						local glasses = snapshotGlasses(source)
						if ammo <= 1 then
							outputChatBox("Has sacado tu IWI Tavor TAR-21 sin balas. Pulsa R para recargarla. /guardararma para guardarla.", source, 0, 255, 0)
							giveWeapon(source, TAVOR_WEAPON_ID, 1)
						else
							outputChatBox("Has sacado tu IWI Tavor TAR-21 con "..tostring(ammo - 1).." balas. /guardararma para guardarla.", source, 0, 255, 0)
							giveWeapon(source, TAVOR_WEAPON_ID, ammo)
						end
						restoreGlasses(source, glasses)
						setElementData(source, "arma:tavor", true)
						if wSlot then
							setPedWeaponSlot(source, wSlot)
						end
					elseif id == 196 then
						local droneRes = getResourceFromName("pd_drone")
						if not droneRes or getResourceState(droneRes) ~= "running" then
							droneRes = getResourceFromName("drone")
						end
						if not droneRes or getResourceState(droneRes) ~= "running" then
							outputChatBox("El sistema de drone no está disponible.", source, 255, 0, 0)
							return
						end
						local droneName = getResourceName(droneRes)
						exports[droneName]:useDrone(source, slot)
					elseif id == 17 then
					    outputChatBox ("Usa esta tarjeta de peajes para pasar por los peajes gratis.", source, 255, 255, 255 )
					elseif id == 18 then
						if not getElementData(source, "muerto") then
							setPedAnimation(source, "gangs", "smkcig_prtl", 8000, true, true, false, false)
							setTimer(function(p)
								if isElement(p) and not getElementData(p, "muerto") then
									setPedAnimation(p, false)
								end
							end, 8000, 1, source)
						end
					    exports.chat:me( source, "se lía un porro y fuma." )
					    take( source, slot )
						adjustNeedPair(source, "sed", "sede", -30)
						adjustNeedPair(source, "hambre", "hunger", -15)
						local cansancio = clampNeedValue((tonumber(getElementData(source, "cansancio")) or 100) - 70)
						setElementData(source, "cansancio", cansancio)
						setElementHealth(source, math.max(0, getElementHealth(source) - 10))
						triggerClientEvent ( source, "droga.marihuana", source )
						setElementData(source, "droga", "marihuana")
					elseif id == 19 then
				     	exports.chat:me( source, "toma una seta psicodelica." )
				    	take( source, slot )
						setElementHealth(source, math.max(0, getElementHealth(source) - 10))
					    triggerClientEvent ( source, "droga.seta", source )
						setElementData(source, "droga", "seta")
					elseif id == 20 then
				     	exports.chat:me( source, "toma unas pastillas." )
				    	take( source, slot )
					    triggerClientEvent ( source, "droga.extasis", source )
						setElementData(source, "droga", "extasis")
					elseif id == 21 then
						if not useRaya(source, slot, 0) then
							return
						end
					elseif id == 22 then
    local player = source
    local armorActual = getPedArmor(player)

    if armorActual >= 100 then
        outputChatBox("Ya tienes el escudo al máximo. No necesitas usar esto.", player, 255, 255, 0)
        return
    end

    if getElementData(player, "using_shield") then
        outputChatBox("Ya estás cargando escudo. Espera a que termine.", player, 255, 200, 0)
        return
    end

    setElementData(player, "using_shield", true)
    exports.chat:me(player, "se coloca una placa de escudo.")
    exports.items:take(player, slot)

    -- Mandar el escudo actual y cuánto queremos aumentar (ej. 50 puntos en 15 seg)
    triggerClientEvent(player, "shield:startCharging", player, armorActual, 50)


					elseif id == 51 then
						local sql = exports.sql:query_assoc_single("SELECT color FROM characters WHERE characterID = "..tostring(exports.players:getCharacterID(source)))
						local color = tonumber(sql.color)
						local t = fromJSON(value)
						addPedClothes(source,t[1],t[2],t[3])
						if color == 1 then -- Blanco
							triggerClientEvent("onSolicitarRopaBlanco", source)
						end
						exports.chat:me(source, 'se cambia de prenda')
						exports.ropas:saveClothes(source) 
					elseif id == 23 then
						if not useRaya(source, slot, 4) then
							return
						end
					elseif id == 24 then
						local meshRes = getResourceFromName("crp_mesh_character")
						if meshRes and getResourceState(meshRes) == "running" then
							local ok, useMesh = pcall(function()
								return exports.crp_mesh_character:shouldUseMeshForPlayer(source)
							end)
							if ok and useMesh and exports.crp_mesh_character.toggleMeshBalaclava then
								if exports.crp_mesh_character:toggleMeshBalaclava(source) then
									if getElementData(source, "mascara") then
										exports.chat:me(source, "se pone una bandana.")
									else
										exports.chat:me(source, "se quita su bandana.")
									end
								end
							else
								local mascara = getElementData(source, "mascara")
								if not mascara then
									bandanaGorraToggle(source, true)
									setElementData(source, "mascara", true)
									exports.chat:me(source, "se pone una bandana.")
								else
									removeElementData(source, "mascara")
									bandanaGorraToggle(source, false)
									exports.chat:me(source, "se quita su bandana.")
								end
							end
						else
							local mascara = getElementData(source, "mascara")
							if not mascara then
								bandanaGorraToggle(source, true)
								setElementData(source, "mascara", true)
								exports.chat:me(source, "se pone una bandana.")
							else
								removeElementData(source, "mascara")
								bandanaGorraToggle(source, false)
								exports.chat:me(source, "se quita su bandana.")
							end
						end
				    elseif id == 25 then
                        if not getElementData( source, "linterna" ) == true then
                        local x, y, z = getElementPosition ( source )
						local dimension = getElementDimension ( source )
						local interior = getElementInterior ( source )
					    exports.chat:me( source, "coge una linterna del bolsillo." )
                        luz = createMarker ( x + 2, y + 2, z, "corona", 0.29, 255, 255, 255, 170 )
						setElementDimension( luz, dimension )
						setElementInterior( luz, dimension )
                        exports.bone_attach:attachElementToBone(luz,source,12,-0.93,-0.01,0.121,0,45,0)
                        setElementData( source, "linterna", true )
                        else
					    exports.chat:me( source, "guarda su linterna en el bolsillo." )
                        destroyElement( luz )
                        setElementData( source,"linterna", false )
					    end 
                    elseif id == 26 then
					   local value = tonumber(value)
					   setElementData(source, "porcentajeactual", value)
					   exports.chat:me(source, "coge un mechero de su bolsillo.")
					   setElementData(source, "mechero", true)
					   local value2 = getElementData(source, "porcentajeactual")
					   local value2 = tonumber(value2)
					   if value2 >= 1 then
					   local value3 = value2-1
					   local value3 = tonumber(value3)
					   take(source, slot)
					   give(source, 26, value3)
					   porcentaje = value3*2
                       outputChatBox("Te queda de gas un "..porcentaje.."%.", source, 0, 255, 0)
                       else
					   take(source, slot)
					   outputChatBox("Se ha gastado tu mechero.", source, 255, 0, 0)
					   end
					elseif id == 27 then
						outputChatBox("Utiliza /emuebles para poder colocar o vender este mueble.", source, 255, 0, 0)
					elseif id == 28 then -- Caja de teléfono
						local imei = "35"
						for i = 1, 13 do
							local c = tostring(math.random(0, 9))
							imei = imei..c
						end
						local n = "6"
						for i = 1, 6 do
							local c = tostring(math.random(0, 9))
							n = n..c
						end
							local sql = exports.sql:query_assoc_single("SELECT 'registro_ID' FROM 'tlf_data' WHERE 'numero' = '"..tostring(n).."' OR 'imei' = '"..tostring(imei).."'")
							if sql then
								outputChatBox("Ups, ha ocurrido un error. Inténtalo de nuevo.", source, 255, 0, 0)
								return
							else
								take ( source, slot )
								give ( source, 7, imei, "Telefono Movil")
								exports.sql:query_insertid("INSERT INTO `tlf_data` (`registro_ID`, `numero`, `imei`, `titular`, `estado`, `agenda`) VALUES (NULL, '"..tostring(n).."', '"..tostring(imei).."', '"..tostring(exports.players:getCharacterID(source)).."', '0', '');")
								outputChatBox("Has dado de alta tu teléfono móvil. Nº de la línea: "..tostring(n)..".", source, 0, 255, 0)
								outputChatBox("Titular: "..tostring(getPlayerName(source)):gsub("_", " ")..". IMEI del teléfono: "..tostring(imei)..".", source, 0, 255, 0)
								exports.objetivos:addObjetivo(8, exports.players:getCharacterID(source), source)
							end
					elseif id == 29 then -- Armas: solo se sacan desde la barra rápida
						outputChatBox("Pon el arma en la barra rápida. La tecla del hueco la pasa a la mano o a la espalda.", source, 255, 200, 80)
					elseif id == 30 then -- Kit buceo
						if isElementInWater(source) then outputChatBox("(( No puedes quitarte o ponerte el kit en el agua )).", source, 255, 0, 0) return end
						buzo = getElementData(source, "buzo")
							if buzo == false or nil then
								setElementData(source, "buzo", true)
								exports.chat:me( source, "abre una caja y se coloca el kit de buceo abrochandose todo." )
								setElementModel(source,279)
							else
								removeElementData(source, "buzo")
								exports.chat:me( source, "se quita el kit de buceo y lo mete en una caja." )
								if getElementModel(source) > 0 then setElementModel(source, 0) end
								local s = exports.sql:query_assoc_single("SELECT genero, color, musculatura, gordura FROM characters WHERE characterID = "..exports.players:getCharacterID(source))
								removePedClothes(source, 17)
								if tonumber(s.genero) == 1 and tonumber(s.color) == 1 then
									triggerClientEvent("onSolicitarRopaBlanco", source)
								end
							    setPedStat(source,23,tostring(s.musculatura))
								setPedStat(source,21,tostring(s.gordura))
							end	
					elseif id == 31 then
						exports.chat:me( source, "mira su ingrediente y no pasa nada." )						
					elseif id == 148 or id == 149 or id == 150 then
						outputChatBox("Estos son quimicos muy fuertes para cocinar algo...", source, 255, 200, 120)
					elseif id == 151 then
						triggerClientEvent(source, "droga.metanfetamina", source)
						setElementData(source, "droga", "metanfetamina.")
						exports.chat:me(source, "consume metanfetamina.")
						take(source, slot)
					elseif id == 152 then 
						outputChatBox("Parece agua preparada para procesos quimicos.", source, 180, 220, 255)
					elseif id == 153 then 
						outputChatBox("Un filtro util para separar residuos durante la coccion.", source, 180, 220, 255)
					elseif id == 154 then 
						outputChatBox("Estas bolsas sirven para empaquetar el producto final.", source, 180, 220, 255)
					elseif id == 155 then
						exports.chat:me(source, "revisa su martillo y lo guarda de nuevo.")
						outputChatBox("Parece una herramienta resistente para trabajos pesados.", source, 200, 200, 200)
					elseif id == 156 then
						exports.chat:me(source, "revisa un maletin con equipo tactico y material de trabajo.")
						outputChatBox("Kit de elaboracion de la organizacion (chaleco, armas y suministros).", source, 200, 200, 200)
					elseif id == 32 then -- Walkie talkie
						local frecuenciaActiva = normalizeRadioFrequency(value)
						if frecuenciaActiva then
							local estado = getElementData(source, "radio:Estado") or false

							if (estado == true) then
								local oldFreq = normalizeRadioFrequency(getElementData(source, "radio:FrecuenciaActiva"))
								outputChatBox("#2C52B3[RADIO] #FFFFFFHas #EFC120desactivado #FFFFFFtu Radio.", source, 0, 0, 0, true)
								setPlayerRadioVisualState(source, false)
								if oldFreq then
									refreshRadioRosterForFrequency(oldFreq)
								end
								triggerClientEvent(source, "voice:ConfigurarVozAlEntrar", source, source, true)
							else
								outputChatBox("#2C52B3[RADIO] #FFFFFFHas activado tu Radio con la frecuencia #EFC120"..tostring(frecuenciaActiva).."#FFFFFF.", source, 0, 0, 0, true)
                				exports["crp_notify"]:AddSuccess(source, "Exito", "Para ver los miembros que estan en la misma frecuencia, utiliza el comando /frecuencia.")
								onPlayerJoinRadioFrequency(source, frecuenciaActiva)
							end
						else
							outputChatBox("#FF1919Error: #FF4B4BDebes seleccionar una frecuencia para utilizar tu Radio, usa: #FFFFFF/cambiarfrecuencia [Frecuencia]", source, 0, 0, 0, true)
						end
					elseif id == 33 then -- Loteria
						local sql = exports.sql:query_assoc_single("SELECT loteria FROM characters WHERE characterID = "..exports.players:getCharacterID(source))
						if sql.loteria and sql.loteria >= 1 then
							exports["crp_notify"]:AddWarning(source, "Loteria", "Ya tienes un cupon de loteria, debes esperar al proximo PayDay (Nº "..tostring(sql.loteria)..").")
							return
						end
						local boleto = math.random(1, 5)
						if exports.sql:query_free("UPDATE characters SET loteria = " .. boleto .. " WHERE characterID = "..exports.players:getCharacterID(source)) then
							exports.factions:giveFactionPresupuesto(5, 40)
							exports["crp_notify"]:AddSuccess(source, "Loteria", "El numero de tu cupon de loteria es el "..tostring(boleto)..". Espera al PayDay para ver si te toca.")
							take(source, slot)
						end
					elseif id == 34 then -- Pieza
						outputChatBox("Tienes un total de "..tostring(value).. " piezas. Pulsa F5 para usarlas en el panel.", source, 0, 255, 0)	
					elseif id == 44 then -- Pieza
						    local p = source or playerSource
						    if not isElement(p) then return end

						    local veh = getPedOccupiedVehicle(p)
						    if not veh then
						        outputChatBox("Debes estar dentro de un vehículo para usar el bidón.", p, 255, 120, 0)
						        return
						    end

						    -- (Opcional) exigir que sea el conductor:
						    -- if getPedOccupiedVehicleSeat(p) ~= 0 then
						    --     outputChatBox("Debes estar en el asiento del conductor.", p, 255, 120, 0)
						    --     return
						    -- end

						    local maxFuel = tonumber(getElementData(veh, "fuel:max")) or 100
						    local curFuel = tonumber(getElementData(veh, "fuel")) or 0

						    -- +20% de la capacidad máxima
						    local add = math.max(1, math.floor(maxFuel * 0.20 + 0.5))
						    local newFuel = math.min(curFuel + add, maxFuel)

						    if newFuel <= curFuel then
						        -- ya está lleno
						        outputChatBox("El tanque ya está lleno.", p, 200, 200, 200)
						        return
						    end

						    setElementData(veh, "fuel", newFuel)


						    exports.items:take(p, slot)




						    local ganado = newFuel - curFuel
						    outputChatBox(("⛽ Repostaste +%d (ahora %d/%d)."):format(ganado, newFuel, maxFuel), p, 0, 255, 0)
    			
					elseif id == 42 then
						local interiorID = getElementDimension(source)
						if interiorID == 0 then outputChatBox("Debes de estar dentro del interior para usar la cerradura.", source, 255, 0, 0) return end
						local sql = exports.sql:query_assoc_single("SELECT characterID, idasociado FROM interiors WHERE interiorID = "..tostring(interiorID))
						if not sql then 
							outputChatBox("Error grave abre incidencia en el F1 indicando este ID: "..tostring(interiorID), source, 255, 0, 0)
						else
							if tonumber(exports.players:getCharacterID(source)) == tonumber(sql.characterID) then
								exports.admin:anularLlaves(tonumber(interiorID), 2)
								exports.items:give(source, 2, interiorID, "Llaves de propiedad")
								if tonumber(sql.idasociado) > 0 then
									exports.admin:anularLlaves(tonumber(sql.idasociado), 2)
									exports.items:give(source, 2, sql.idasociado, "Llaves de propiedad")
								end
								outputChatBox("Has cambiado correctamente la cerradura de tu interior.", source, 0, 255, 0)
								take(source, slot)
							else
								outputChatBox("No eres el dueño de este interior.", source, 255, 0, 0)
							end
						end
					elseif id == 43 then
						outputChatBox("Saca el arma a recargar y pulsa la tecla R.", source, 255, 0, 0)
					elseif id == 45 then
						if tonumber(value) == 1002 then
							outputChatBox("Esta invitación ha dejado de ser válida.", source, 255, 0, 0)
							return
						end
						outputChatBox("¡Enhorabuena, has encontrado una invitación especial!", source, 0, 255, 0)
						outputChatBox("¿Por qué no vas a los baños del Bar 'General Store'?", source, 0, 255, 0)
						outputChatBox("Se ha marcado su ubicación con las letras 'BS' en el mapa (F11)", source, 0, 255, 0)
						createBlip( 1257.09, 274.75, 19.55, 8, 2, 255, 0, 0, 255, 0, 1000, source)
									------------------------------ VENDAS MEDICO BY XEYZ ----------------------------
elseif id == 56 then
    local function getMedicos()
        local p = {}
        for index, value in ipairs(getElementsByType("player")) do 
            if exports.factions:isPlayerInFaction(value, 2) then 
                table.insert(p, value)
            end 
        end 
        return p
    end

    local medicos = getMedicos()
    if getElementHealth(source) > 70 then
        outputChatBox("Tienes más del 70% de tu vida, recurre a un médico para curarte vago.", source, 255, 0, 0)
    else
        if #medicos >= 100 then
            outputChatBox("Hay médicos conectados, ve al hospital o llama a un médico para curar tus heridas.", source, 255, 0, 0)
        else
            if source and isElement(source) then
                take(source, slot)
                triggerClientEvent(source, "progressBar", source, 3000, "Inyección de adrenalina")
                setPedAnimation(source, "COP_AMBIENT", "copbrowse_in", -1, true)
                exports.chat:me(source, "Coge una venda y se la coloca.")
                setElementHealth(source, getElementHealth(source) + 20)
                outputChatBox("Recuerda rolear las heridas y ponerte las inyecciones adecuadamente", source, 255, 0, 0)
            else
                outputChatBox("Hubo un error con el jugador. Intenta nuevamente.", source, 255, 0, 0)
            end
        end
end
	

	------------------ VENDAS MEDICO BY XEYZ --------------------------------- 
					elseif id == 46 then
						if getPedArmor(source) >= 1 then
							outputChatBox("No puedes ponerte un chaleco si ya tienes uno, usa /gchaleco.", source, 255, 0, 0)
						else
							take(source, slot)
							if type( value ) == "number" and value ~= 334 then	
								--createHelmet2(source,value)
								syncVestState(source, true)
							end
							exports.chat:me( source, "se pone su chaleco antibalas.")
							setPedArmor(source, tonumber(value))
							outputChatBox("Podrás usar /gchaleco para guardarlo.", source, 0, 255, 0)
						end
					elseif id == 102 then	

							--setElementData(source, "pickaxe", "basic")
						exports.chat:me(source, "saca su palanca.")

					elseif id == 103 then
						local pickaxe = getElementData(source, "pickaxe")
						if not pickaxe then
							local is_inside = exports.mrp_miner:isPlayerInsideMiningZone(source)
							if not is_inside then
								outputChatBox("Debes de estar en una mina para utilizar el pico.", source, 255, 0, 0)
								return
							end
							setElementData(source, "pickaxe", "medium")
							exports.chat:me(source, "saca su pico nivel medio.")
						else
							removeElementData(source, "pickaxe")
							exports.chat:me(source, "guarda su pico nivel " .. PARSE_NAMES[pickaxe] .. ".")
						end
					elseif id == 137 then
							triggerClientEvent(source, "firework:execute", source, 1)
							take(source, slot)			
					elseif id == 140 then
					    local now = getTickCount()
					    local lastUse = getElementData(source, "speed:lastUse") or 0

					    if (now - lastUse) < SPEED_COOLDOWN then
					        local remaining = math.ceil((SPEED_COOLDOWN - (now - lastUse)) / 1000)
					        outputChatBox(
					            "Debes esperar "..remaining.." segundos para volver a usar este item.",
					            source, 255, 0, 0
					        )
					        return
					    end

					    -- ⛔ Evitar doble uso
					    if getElementData(source, "speed:active") then
					        outputChatBox("Ya tienes una jeringa de velocidad activa.", source, 255, 0, 0)
					        return
					    end

					    -- ✅ Consumir ítem
					    take(source, slot)

					    -- ⚡ Activar velocidad
					    setElementData(source, "speed:active", true)
					    setElementData(source, "speed:lastUse", now)

					    local originalSpeed = getPedMoveSpeed(source)
					    setElementData(source, "speed:original", originalSpeed)

					    setPedMoveSpeed(source, originalSpeed * SPEED_MULTIPLIER)

					    exports.chat:me(source, "consume una sustancia y se mueve más rápido.")

					    -- ⏱️ Quitar boost
					    setTimer(function(player)
					        if not isElement(player) then return end

					        local speed = getElementData(player, "speed:original")
					        if speed then
					            setPedMoveSpeed(player, speed)
					        end

					        removeElementData(player, "speed:active")
					        removeElementData(player, "speed:original")

					        outputChatBox("El efecto de la jeringa ha terminado.", player, 255, 255, 0)
					    end, SPEED_DURATION, 1, source)
					elseif id == 138 then
							triggerClientEvent(source, "firework:execute", source, 2)
							take(source, slot)
					elseif id == 139 then
							triggerClientEvent(source, "firework:execute", source, 9)
							take(source, slot)
					elseif id == 104 then
						local pickaxe = getElementData(source, "pickaxe")
						if not pickaxe then
							local is_inside = exports.mrp_miner:isPlayerInsideMiningZone(source)
							if not is_inside then
								outputChatBox("Debes de estar en una mina para utilizar el pico.", source, 255, 0, 0)
								return
							end
							setElementData(source, "pickaxe", "pro")
							exports.chat:me(source, "saca su pico nivel profesional.")
						else
							removeElementData(source, "pickaxe")
							exports.chat:me(source, "guarda su pico nivel " .. PARSE_NAMES[pickaxe] .. ".")
						end
					elseif id == 108 then
						local fishing_rod = getElementData(source, "fishing_rod")
						if not fishing_rod then
							local is_inside = exports.mrp_fisher:isPlayerInsideFishingZone(source)
							if not is_inside then
								outputChatBox("Debes de estar en una zona de pesca para utilizar la caña.", source, 255, 0, 0)
								return
							end
							setElementData(source, "fishing_rod", true)
							exports.chat:me(source, "saca su caña de pescar.")
						else
							setElementData(source, "fishing_rod", false)
							exports.chat:me(source, "guarda su caña de pescar.")
						end
					elseif id == 109 then
						local axe = getElementData(source, "axe")
						if not axe then
							local is_inside = exports.mrp_lumberjack:isPlayerInsideLumberZone(source)
							if not is_inside then
								outputChatBox("Debes de estar en una zona de tala para utilizar el hacha.", source, 255, 0, 0)
								return
							end
							setElementData(source, "axe", true)
							exports.chat:me(source, "saca su hacha.")
						else
							removeElementData(source, "axe")
							exports.chat:me(source, "guarda su hacha.")
						end
-- id 126: kit de reparación
elseif id == 126 then

    if isPedInVehicle(source) then

        local veh = getPedOccupiedVehicle(source)

        if repairingVehicles[veh] then
            outputChatBox(
                "El vehículo ya está en proceso de reparación.",
                source,
                255,
                200,
                0
            )
            return
        end

        -------------------------------------------------
        -- 🔥 VELOCIDAD
        -------------------------------------------------
        local vx, vy, vz = getElementVelocity(veh)

        local speed =
            (vx ^ 2 + vy ^ 2 + vz ^ 2) ^ 0.5 * 161.0

        if speed > 1 then
            outputChatBox(
                "El vehículo debe estar detenido para iniciar la reparación.",
                source,
                255,
                255,
                0
            )
            return
        end

        -------------------------------------------------
        -- 🔥 VIDA
        -------------------------------------------------
        if getElementHealth(veh) >= 1000 then
            outputChatBox(
                "Tu vehículo no necesita reparación.",
                source,
                255,
                255,
                0
            )
            return
        end

        -------------------------------------------------
        -- 🔥 BLOQUEAR
        -------------------------------------------------
        repairingVehicles[veh] = true

        setElementFrozen(veh, true)

        toggleAllControls(source, false, true, false)

        -------------------------------------------------
        -- 🔥 ANIMACIÓN
        -------------------------------------------------
        setPedAnimation(
            source,
            "BOMBER",
            "BOM_Plant",
            -1,
            true,
            false,
            false
        )

        -------------------------------------------------
        -- 🔥 ROLEPLAY
        -------------------------------------------------
        exports.chat:me(
            source,
            "usa un kit de reparación para arreglar su vehículo."
        )

        -------------------------------------------------
        -- 🔥 PROGRESS BAR
        -------------------------------------------------
        triggerClientEvent(
            source,
            "progressBar",
            source,
            90000,
            "Reparando vehículo..."
        )

        outputChatBox(
            "Reparando vehículo...",
            source,
            255,
            165,
            0
        )

        -------------------------------------------------
        -- 🔥 TIMER
        -------------------------------------------------
        setTimer(function(player, vehicle)

            if isElement(vehicle) then

                fixVehicle(vehicle)

                setElementFrozen(vehicle, false)
            end

            if isElement(player) then

                -------------------------------------------------
                -- 🔥 DESBLOQUEAR
                -------------------------------------------------
                toggleAllControls(player, true)

                setPedAnimation(player)

                outputChatBox(
                    "¡Reparación completa!",
                    player,
                    0,
                    255,
                    0
                )
            end

            repairingVehicles[vehicle] = nil

        end, 90000, 1, source, veh)

        -------------------------------------------------
        -- 🔥 QUITAR ITEM
        -------------------------------------------------
        take(source, slot)

    else

        outputChatBox(
            "¡Debes estar dentro de un vehículo para usar el kit de reparación!",
            source,
            255,
            0,
            0
        )
    end
					elseif id == 127 then
    					local player = source
    					local vidaActual = getElementHealth(player)

    					    if getElementData(player, "muerto") == true then
    					        outputChatBox("Estas muerto. No puedes usarlo", player, 255, 0, 0)
    					        return
    					    end						

    					if vidaActual >= 100 then
        					outputChatBox("Ya tienes la vida al máximo. No necesitas tomar pastillas.", player, 255, 255, 0)
        					return
    					end

    					if getElementData(player, "using_pills") then
        					outputChatBox("Ya estás tomando pastillas. Espera a que termine.", player, 255, 200, 0)
        					return
    					end

    					setElementData(player, "using_pills", true)
    					exports.chat:me(player, "se toma unas pastillas.")
    					outputChatBox("Comenzaste a tomar pastillas. Curación progresiva iniciada.", player, 0, 255, 0)
    					exports.items:take(player, slot)

    					-- Aquí en vez de hacer todo el heal, avisamos al cliente que empiece su barra
    					triggerClientEvent(player, "pills:startHealing", player, getElementHealth(player), 16) -- vida inicial y vida a curar



					elseif id == 128 then
                        local cooldown = getElementData(source, "cooldownAlicate") or 0
                        local now = getTickCount()

                        if now < cooldown then
                            outputChatBox("Debes esperar antes de volver a usar el alicate raton.", source, 255, 165, 0)
                            return
                        end

                        setElementData(source, "cooldownAlicate", now + 20000)

                        if isPedInVehicle(source) then
                            local veh = getPedOccupiedVehicle(source)

                            if getVehicleController(veh) ~= source then
                               outputChatBox("Debes estar en el asiento del conductor.", source, 255, 0, 0)
                               return
                            end

                            if getVehicleEngineState(veh) then
                               outputChatBox("Este vehículo ya está encendido.", source, 255, 255, 0)
                               return
                            end

                            if math.random(1, 100) <= 75 then
                                  outputChatBox("Fallaste al puentear el vehículo.", source, 255, 0, 0)
                               exports.chat:me(source, "intenta puentear el vehículo, pero falla.")
                            else
                                setVehicleEngineState(veh, true)
                                exports.chat:me(source, "puentea el vehículo y logra encenderlo.")
                                outputChatBox("¡Has encendido el vehículo con el alicate!", source, 0, 255, 0)
                            end
                        else
                            outputChatBox("Debes estar dentro de un vehículo para usar el alicate.", source, 255, 0, 0)
                        end
				elseif id == 129 then

    -------------------------------------------------
    -- 🔥 VEHÍCULO CERCANO
    -------------------------------------------------
    local veh =
        getNearestVehicle(
            source,
            3
        )

    if not veh then

        outputChatBox(
            "No hay ningún vehículo cerca.",
            source,
            255,
            0,
            0
        )

        return
    end

    -------------------------------------------------
    -- 🔥 CERRADO
    -------------------------------------------------
    if not isVehicleLocked(veh) then

        outputChatBox(
            "Este vehículo ya está abierto.",
            source,
            255,
            255,
            0
        )

        return
    end

    -------------------------------------------------
    -- 🔥 CONGELAR
    -------------------------------------------------
    toggleAllControls(
        source,
        false,
        true,
        false
    )

    setElementFrozen(
        source,
        true
    )

    -------------------------------------------------
    -- 🔥 ANIMACIÓN
    -------------------------------------------------
    setPedAnimation(
        source,
        "bd_fire",
        "wash_up",
        20000,
        true,
        false,
        false,
        false
    )

    -------------------------------------------------
    -- 🔥 BARRA
    -------------------------------------------------
    triggerClientEvent(
        source,
        "progressBar",
        source,
        20000,
        "Forzando cerradura..."
    )

    -------------------------------------------------
    -- 🔥 ROLEPLAY
    -------------------------------------------------
    exports.chat:me(
        source,
        "empieza a forzar la cerradura del vehículo con una ganzúa."
    )

    -------------------------------------------------
    -- 🔥 FINALIZAR
    -------------------------------------------------
    setTimer(function(plr, vehicle, itemSlot)

        if not isElement(plr)
        or not isElement(vehicle) then
            return
        end

        -------------------------------------------------
        -- 🔥 DESCONGELAR
        -------------------------------------------------
        toggleAllControls(
            plr,
            true
        )

        setElementFrozen(
            plr,
            false
        )

        setPedAnimation(plr)

        -------------------------------------------------
        -- 🔥 SIGUE CERCA
        -------------------------------------------------
        local px, py, pz =
            getElementPosition(plr)

        local vx, vy, vz =
            getElementPosition(vehicle)

        if getDistanceBetweenPoints3D(
            px, py, pz,
            vx, vy, vz
        ) > 5 then

            outputChatBox(
                "Te alejaste del vehículo.",
                plr,
                255,
                0,
                0
            )

            return
        end

        -------------------------------------------------
        -- 🔥 SIGUE CERRADO
        -------------------------------------------------
        if not isVehicleLocked(vehicle) then

            outputChatBox(
                "El vehículo ya fue abierto.",
                plr,
                255,
                255,
                0
            )

            return
        end

				        if math.random(1,100) <= 50 then

				            setVehicleLocked(
				                vehicle,
				                false
				            )

				            exports.chat:me(
				                plr,
				                "logra forzar la cerradura del vehículo con una ganzúa."
				            )

				            outputChatBox(
 				               "¡Lograste forzar el vehículo!",
				                plr,
				                0,
				                255,
				                0
				            )

				            take(plr, itemSlot)

				        else

				            outputChatBox(
				                "No lograste forzar la cerradura y la ganzúa se rompió.",
				                plr,
				                255,
				                0,
				                0
				            )

				            exports.chat:me(
				                plr,
				                "intenta forzar la cerradura, pero no logra abrirla."
				            )

				            take(plr, itemSlot)
				        end

				    end, 20000, 1, source, veh, slot)
				end
				end
			end
		end
	end
)


local robberyCooldown = 60 -- 1 minuto
local lastRobbery = {} -- lastRobbery[robber][victim] = timestamp
local robbedCount = {} -- robbedCount[robber][victim] = #items already stolen

local robbableItems = {
    [24] = true,
    [29] = {4,6,5,22,23,32,28,27,30},
    [43] = {22,23,32,28,27,30},
}

local function isRobbable(id, value)
    if not robbableItems[id] then return false end
    if robbableItems[id] == true then return true end
    for _, v in ipairs(robbableItems[id]) do
        if v == tonumber(value) then return true end
    end
    return false
end

local function safeTakeItem(otherP, item)
    local success = false
    local ok
    pcall(function() ok = take2(otherP, item.item, item.value, item.index) end)
    if ok then success = true end
    if not success then
        pcall(function() ok = take2(otherP, item.item, item.value) end)
        if ok then success = true end
    end
    return success
end

addEvent( "items:use2", true )
addEventHandler( "items:use2", root,
	function( slot, otherP )
		if source == client or otherP then
			if exports.players:isLoggedIn( source ) and exports.players:isLoggedIn( otherP ) then
				local item = get( otherP )[ slot ]
				if item then
					local id = item.item
					local index = item.index
					local value = item.value
					local value2 = item.value2
					local name = item.name or getName( id )
					if id == 12 then 
						if not value2 or tonumber(value) < 5 then
							outputChatBox("¡Ups! Esta mochila es antigua, no puede tener nada dentro.", source, 255, 0, 0)
							return
						end
						local sql = groupStorageRows(exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM items_mochilas WHERE mochilaID = "..value2) or {})
						triggerClientEvent(source, "onRequestAnotherMochila", source, sql)
					else
						outputChatBox("No puedes interactuar con este objeto del cacheado.", source, 255, 0, 0)
					end
				end
			end
		end
	end
)

function utilizarCargador (player)
	local stormRes = getResourceFromName("crp_tormenta")
	if stormRes and getResourceState(stormRes) == "running" and exports.crp_tormenta:isPlayerInStorm(player) then
		outputChatBox("En la tormenta no puedes recargar. Solo tienes 30 balas de Colt.", player, 255, 0, 0)
		return
	end
	-- Forzamos recarga 
	load(player, true)
	local arma = getPedWeapon(player)
	if (not arma or arma == 0) and ultimaArmaDisparada[player] and isArmaBalas[ultimaArmaDisparada[player]] then
		arma = ultimaArmaDisparada[player]
	end

	local wSlot = arma and getSlotFromWeapon(arma) or nil
	local balasFromArma = (wSlot and getPedTotalAmmo(player, wSlot)) or 0

	if arma and arma ~= 0 then
		if balasFromArma <= 1 then
			local i1, slot, t = has(player, 43, tonumber(arma))
			if slot and t then
			--
			value = tonumber(t.value)

			--
				if giveWeapon(player, tonumber(t.value), tonumber(t.value2)) then
					reloadPedWeapon(player)
					setPedWeaponSlot(player, getSlotFromWeapon(tonumber(t.value)))
					ultimaArmaDisparada[player] = tonumber(t.value)
					exports.chat:me(player, "recarga su arma.", "(Cargador)")
					take(player, slot)
					toggleControl (player, "fire", true)
					toggleControl (player, "vehicle_fire", true)
				end
			else
				outputChatBox("No tienes un cargador del arma que llevas equipada.", player, 255, 0, 0)
			end
		else
			outputChatBox("Debes de haber agotado el cargador para recargar el arma.", player, 255, 0 ,0)
		end
	else
		outputChatBox("Debes disparar o equipar un arma para poder recargarla.", player, 255, 0, 0)
	end
end
addCommandHandler("rec", utilizarCargador)

function checkRelojYMochila()
	if has(source, 9) then
		setPlayerHudComponentVisible(source, "clock", true)
		setElementData(source, "tieneReloj", true)
	else
		setPlayerHudComponentVisible(source, "clock", false)
		removeElementData(source, "tieneReloj")	
	end
	if has(source, 12) then
		local i1, i2, t = has(source, 12)
		if tonumber(t.value) > 5 then
			if getElementData ( source, "Bags" ) then
				removeElementData ( source, "Bags" )
				removeElementData ( source, "BagsModel" )
				if mochila [source] and isElement(mochila [source]) then
					destroyElement (mochila [source])
				end
			end
			setElementData ( source, "Bags", true )
			setElementData ( source, "BagsModel", tonumber(t.value))
			local x,y,z = getElementPosition (source)
			local dim = getElementDimension (source)
			local int = getElementInterior (source)
			if isElement (mochila [source]) then destroyElement (mochila [source]) end						 
			mochila [source] = createObject ( t.value, x, y, z )
			setElementDimension ( mochila [source], dim )
			setElementInterior ( mochila [source], int )
			if tonumber(t.value) == 2081 then
				exports.bone_attach:attachElementToBone(mochila [source],source,3,0,-0.10,-0.13,0,270,0)
			elseif tonumber(t.value) == 2082 then
				exports.bone_attach:attachElementToBone(mochila [source],source,3,0,0,-0.15,0,0,180) 
				--exports.bone_attach:attachElementToBone(mochila [source],source,3,0,-0.14,0,180,0,0)
			elseif tonumber(t.value) == 2083 then
				exports.bone_attach:attachElementToBone(mochila [source],source,3,0,0,-0.2,0,0,180)
			elseif tonumber(t.value) == 2084 then
				exports.bone_attach:attachElementToBone(mochila [source],source,3,0,-0.16,-0.09,0,270,0)
			end
		else
			outputChatBox("Por favor, usa las mochila/s de tu inventario para actualizarlas al nuevo sistema.", source, 255, 0, 0)
		end
	else
		if getElementData ( source, "Bags" ) then
			removeElementData ( source, "Bags" )
			removeElementData ( source, "BagsModel" )
			destroyElement (mochila [source])
		end
	end
end
addEvent("onCheckRelojYMochila", true)
addEventHandler("onCheckRelojYMochila", getRootElement(), checkRelojYMochila)

function cambiarFrecuencia(player,c,frec)
	if exports.items:has(player, 32) then
		local freqNum = normalizeRadioFrequency(frec)
		if freqNum then
			take3(player, 32)
			exports.items:give(player, 32, freqNum, "Walkie")
			outputChatBox("Has cambiado la frecuencia de tu Walkie-Talkie a la frecuencia "..tostring(freqNum)..".", player, 0, 255, 0)

			if getElementData(player, "radio:Estado") == true then
				local oldFreq = normalizeRadioFrequency(getElementData(player, "radio:FrecuenciaActiva"))
				setElementData(player, "radio:FrecuenciaActiva", freqNum, true)
				if oldFreq and oldFreq ~= freqNum then
					refreshRadioRosterForFrequency(oldFreq)
					notifyRadioFrequencyJoin(player, freqNum)
				end
				refreshRadioRosterForFrequency(freqNum)
			end
		else
		outputChatBox("Error. /cambiarfrecuencia [1-9999] Ejemplo: /cambiarfrecuencia 2", player, 255, 0, 0)
		end
	else
		outputChatBox("No tienes un Walkie-Talkie.", player, 255, 0, 0)
	end
end 
addCommandHandler("cambiarfrecuencia", cambiarFrecuencia)


function guardarChaleco (player)
	if getPedArmor(player) >= 1 then
		exports.chat:me( source, "guarda su chaleco antibalas.")
		give(player, 46, tonumber(getPedArmor(player)), "Chaleco Antibalas")
		setPedArmor(player, 0)
		clearVestState(player)
	else
		outputChatBox("No tienes un chaleco puesto que guardar.", player, 255, 0, 0)
	end
end
addCommandHandler("gchaleco", guardarChaleco)
function guardarArma(player)
    if not isElement(player) or getElementType(player) ~= "player" then return end

    if getElementData(player, "jugando") then
        outputChatBox("No puedes guardar armas mientras estás en paintball.", player, 255, 0, 0)
        return
    end

    local weapon, ammo, isTavor = getHandsWeapon(player)
    if weapon and weapon >= 1 then
        local weaponName = isTavor and TAVOR_ITEM_NAME or getWeaponNameFromID(weapon)
        exports.chat:me(player, "guarda su "..weaponName..".", "(/guardararma)")
        outputChatBox("✅ Has guardado tu "..weaponName.." con "..ammo.." balas.", player, 0, 255, 0)
        storePedWeaponToInventory(player, weapon, ammo, isTavor)
    else
        outputChatBox("❌ No tienes un arma equipada.", player, 255, 100, 100)
    end
end
addCommandHandler("guardararma", guardarArma)

local function findPlayerBySlotId(id)
	id = tonumber(id)
	if not id then
		return nil
	end
	for _, other in ipairs(getElementsByType("player")) do
		if tonumber(getElementData(other, "playerid")) == id then
			return other
		end
	end
	return nil
end

local function takeEquippedWeaponItem(player, weaponId, isTavor)
	if not load(player) then
		return nil
	end
	local items = data[player].items
	for i = #items, 1, -1 do
		local it = items[i]
		local itemId = tonumber(it.item)
		if isTavor and itemId == TAVOR_ITEM_ID then
			local ammo = math.max(1, tonumber(it.value2) or 1)
			local name = it.name
			if take(player, i) then
				return ammo, name
			end
		elseif not isTavor and itemId == 29 and tonumber(it.value) == tonumber(weaponId) then
			local ammo = math.max(1, tonumber(it.value2) or 1)
			local name = it.name
			if take(player, i) then
				return ammo, name
			end
		end
	end
	return nil
end

function darArma(player, cmd, id)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if getElementData(player, "jugando") then
		outputChatBox("No puedes dar armas mientras estás en paintball.", player, 255, 0, 0)
		return
	end
	local other = findPlayerBySlotId(id)
	if not isElement(other) or other == player then
		outputChatBox("Uso: /dararma [ID]", player, 255, 0, 0)
		return
	end
	if not exports.players:isLoggedIn(player) or not exports.players:isLoggedIn(other) then
		return
	end
	local px, py, pz = getElementPosition(player)
	local ox, oy, oz = getElementPosition(other)
	local veh, veh2 = getPedOccupiedVehicle(player), getPedOccupiedVehicle(other)
	if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > 3 and not (veh and veh == veh2) then
		outputChatBox("Estás demasiado lejos.", player, 255, 0, 0)
		return
	end
	local weapon, ammo, isTavor = getHandsWeapon(player)
	weapon = tonumber(weapon)
	if not weapon or weapon < 1 or isGlassesWeapon(weapon) or weapon == 43 then
		outputChatBox("Ten el arma en la mano para darla.", player, 255, 0, 0)
		return
	end
	ammo = math.max(1, tonumber(ammo) or 1)
	local hadItem = false
	if load(player) then
		for _, it in ipairs(data[player].items) do
			local itemId = tonumber(it.item)
			if (isTavor and itemId == TAVOR_ITEM_ID) or (not isTavor and itemId == 29 and tonumber(it.value) == weapon) then
				hadItem = true
				break
			end
		end
	end
	local itemAmmo, itemName = takeEquippedWeaponItem(player, weapon, isTavor)
	if hadItem and not itemAmmo then
		outputChatBox("No se pudo quitar el arma de tu inventario.", player, 255, 0, 0)
		return
	end
	if itemAmmo and itemAmmo > ammo then
		ammo = itemAmmo
	end
	stripWeaponFully(player, weapon)
	setElementData(player, "arma:tavor", false)
	markWeaponGiven(player, weapon)
	local weaponName = (isTavor and TAVOR_ITEM_NAME) or itemName or getWeaponNameFromID(weapon) or ("Arma " .. weapon)
	local given
	if isTavor then
		given = give(other, TAVOR_ITEM_ID, TAVOR_WEAPON_ID, TAVOR_ITEM_NAME, ammo)
	else
		given = give(other, 29, weapon, weaponName, ammo)
	end
	if not given then
		if isTavor then
			give(player, TAVOR_ITEM_ID, TAVOR_WEAPON_ID, TAVOR_ITEM_NAME, ammo)
		else
			give(player, 29, weapon, weaponName, ammo)
		end
		weaponTransferred[player][weapon] = nil
		outputChatBox("No se pudo entregar el arma. Revisa el espacio del otro jugador.", player, 255, 0, 0)
		return
	end
	triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, weapon)
	if exports.chat and exports.chat.me then
		exports.chat:me(player, "entrega su " .. weaponName .. " a " .. getPlayerName(other):gsub("_", " ") .. ".", "(/dararma)")
	end
	outputChatBox("Has dado tu " .. weaponName .. ".", player, 0, 255, 0)
	outputChatBox(getPlayerName(player):gsub("_", " ") .. " te ha dado su " .. weaponName .. ".", other, 0, 255, 0)
end

addEvent("items:darArma", true)
addEventHandler("items:darArma", root, function(id)
	if client ~= source then
		return
	end
	darArma(client, "dararma", id)
end)

addEventHandler("onPlayerCommand", root, function(cmd)
	if cmd == "dararma" then
		cancelEvent()
	end
end, true, "high")


function guardarArmas (player)
    if getElementData(player, "jugando") then
        outputChatBox("No puedes guardar armas mientras estás en paintball.", player, 255, 0, 0)
        return
    end
	for i=1,12 do
		local weapon = getPedWeapon(player,i)
		local ammo = getPedTotalAmmo(player, i)
		if weapon == 28 and (getElementData(player, "apuntar:borrarUzi") or getElementData(player, "apuntar:tempUzi")) then
			local snapId = tonumber(getElementData(player, "apuntar:snapId")) or 0
			local snapAmmo = tonumber(getElementData(player, "apuntar:snapAmmo")) or 0
			if snapId == 28 and snapAmmo > 0 and getElementData(player, "apuntar:snapHecho") ~= true then
				setElementData(player, "apuntar:snapHecho", true, false)
				storePedWeaponToInventory(player, 28, snapAmmo, false)
				triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, 28)
			end
		elseif weapon and weapon >= 1 and not isGlassesWeapon(weapon) then
			local isTavor = playerHasTavorFlag(player) and tonumber(weapon) == TAVOR_WEAPON_ID
			storePedWeaponToInventory(player, weapon, ammo, isTavor)
			triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, weapon)
		end
	end
	outputChatBox("Se han mandado tus armas al inventario.", player, 255, 0, 0)
end
addEvent("onSolicitarGuardarArmas", true)
addEventHandler("onSolicitarGuardarArmas", getRootElement(), guardarArmas)

function guardarArmas2 (player)
    if getElementData(player, "jugando") then
        outputChatBox("No puedes guardar armas mientras estás en paintball.", player, 255, 0, 0)
        return
    end
	for i=1,12 do
		local weapon = getPedWeapon(player,i)
		local ammo = getPedTotalAmmo(player, i)
		if weapon == 28 and (getElementData(player, "apuntar:borrarUzi") or getElementData(player, "apuntar:tempUzi")) then
			local snapId = tonumber(getElementData(player, "apuntar:snapId")) or 0
			local snapAmmo = tonumber(getElementData(player, "apuntar:snapAmmo")) or 0
			if snapId == 28 and snapAmmo > 0 and getElementData(player, "apuntar:snapHecho") ~= true then
				setElementData(player, "apuntar:snapHecho", true, false)
				local weaponName = getWeaponNameFromID(28)
				exports.chat:me(player, "guarda su "..weaponName..".", "(/guardararmas)")
				storePedWeaponToInventory(player, 28, snapAmmo, false)
				triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, 28)
			end
		elseif weapon and weapon >= 1 and not isGlassesWeapon(weapon) then
			local isTavor = playerHasTavorFlag(player) and tonumber(weapon) == TAVOR_WEAPON_ID
			local weaponName = isTavor and TAVOR_ITEM_NAME or getWeaponNameFromID(weapon)
			exports.chat:me(player, "guarda su "..weaponName..".", "(/guardararmas)")
			if tonumber(ammo) > 1 then
				outputChatBox("Has guardado tu "..weaponName.." con "..(ammo-1).." balas.", player, 0, 255, 0)
			else
				outputChatBox("Has guardado tu "..weaponName.." sin balas.", player, 0, 255, 0)
			end
			storePedWeaponToInventory(player, weapon, ammo, isTavor)
			triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, weapon)
		end
	end
end
addCommandHandler("guardararmas", guardarArmas2)

addEventHandler("onPlayerQuit", root, function()
	hotbarArmed[source] = nil
end)


function guardarArmas6(armas)
    local player = source
    if getElementData(player, "jugando") then
        outputChatBox("No puedes guardar armas mientras estás en paintball.", player, 255, 0, 0)
        return
    end
    if not isElement(player) or getElementType(player) ~= "player" then
        iprint("[ERROR] El source no es un jugador válido.")
        return
    end

    if type(armas) ~= "table" or #armas == 0 then
        iprint("[ERROR] Se recibió una tabla vacía o inválida de armas de", getPlayerName(player))
        return
    end

    iprint("[DEBUG] Recibiendo armas desde el cliente:", armas)

    local total = 0

    for _, info in ipairs(armas) do
        local weapon = tonumber(info.weapon)
        local ammo = tonumber(info.ammo)

        if weapon == 28 and (getElementData(player, "apuntar:borrarUzi") or getElementData(player, "apuntar:tempUzi")) then
            local snapId = tonumber(getElementData(player, "apuntar:snapId")) or 0
            local snapAmmo = tonumber(getElementData(player, "apuntar:snapAmmo")) or 0
            if snapId == 28 and snapAmmo > 0 and getElementData(player, "apuntar:snapHecho") ~= true then
                setElementData(player, "apuntar:snapHecho", true, false)
                stripWeaponFully(player, 28)
                give(player, 29, 28, "Arma 28", snapAmmo)
                triggerClientEvent(player, "crp_inventory:hotbarForgetWeapon", player, 28)
                total = total + 1
            end
        elseif weapon and ammo and weapon > 0 and ammo > 0 and not isGlassesWeapon(weapon) then
            local isTavor = playerHasTavorFlag(player) and weapon == TAVOR_WEAPON_ID
            stripWeaponFully(player, weapon)
            if isTavor then
                give(player, TAVOR_ITEM_ID, TAVOR_WEAPON_ID, TAVOR_ITEM_NAME, ammo)
            else
                give(player, 29, weapon, "Arma " .. weapon, ammo)
            end
            setElementData(player, "arma:tavor", false)
            total = total + 1
        else
            iprint("[WARNING] Arma inválida recibida:", info)
        end
    end

    if total > 0 then
        outputChatBox("🔫 Tus armas fueron guardadas en el inventario.", player, 0, 255, 0)
        iprint("[DEBUG] Se guardaron", total, "armas para", getPlayerName(player))
    else
        outputChatBox("❌ No se pudieron guardar tus armas.", player, 255, 0, 0)
    end
end
addEvent("onSolicitarGuardarArmastr", true)
addEventHandler("onSolicitarGuardarArmastr", root, guardarArmas6)













tabaco = {}
caladas = {}
maxCaladas = 15

function fumar (source)
	if not getElementData(source, "fumandoCigarro") then
		caladas [source] = 0
		startSmoking (source)
		if not getElementData(source, "muerto") then
			setPedAnimation ( source, "SMOKING", "M_smk_in", -1, false, false, false, false)
		end
		exports.chat:me (source, " se enciende un cigarro y empieza a fumar.")
		outputChatBox("Con /tirarc tiras el cigarro y al boton izquierdo del ratón das una calada.", source, 0, 255, 0)
		--outputChatBox("También puedes usar /cambiarmano para cambiar el cigarro de mano.", source, 0, 255, 0)
	end
end
addEvent("onFumarCigarro", true)
addEventHandler("onFumarCigarro", root, fumar)

function startSmoking (source)
	toggleControl (source,"fire",false)
	if isElement (tabaco [source]) then destroyElement (tabaco [source]) end
	tabaco [source] = createObject ( 3044, 0, 0, -1000 )
	setElementData ( source, "fumandoCigarro", true )
	actualizarPosicion ( source )
	exports.bone_attach:attachElementToBone(tabaco [source],source,12,-0.1,-0.01,0.121,0,0,80)
	bindKey (source, "mouse1", "down", calada)
end

function calada (source)
	if getElementData(source, "fumandoCigarro") then
		if caladas [source] ~= maxCaladas then
			caladas [source] = caladas [source] + 1
			if not getElementData(source, "muerto") then
				setPedAnimation ( source, "SMOKING", "M_smk_drag", 3000, false, false, false, false)
			end
		elseif caladas [source] == maxCaladas then
			caladas [source] = nil
			removeElementData ( source, "fumandoCigarro" )
			removeElementData ( source, "realism:smoking" )
			if not getElementData(source, "muerto") then
				setPedAnimation ( source, "SMOKING", "M_smk_out", 3500, false, false, false, false)
			end
			destroyElement( tabaco [source] )
			unbindKey (source, "mouse1", "down", calada)
			unbindKey (source, "space", "down", tirarCigarro)
			exports.chat:me (source, " tira su cigarro consumido al suelo.")
			toggleControl (source,"fire",true)
		end
	end
end

function tirarCigarro (thePlayer)
	if getElementData(thePlayer, "fumandoCigarro") then
		toggleControl (thePlayer,"fire",true)
		if not getElementData(thePlayer, "muerto") then
			setPedAnimation ( thePlayer, "SMOKING", "M_smk_out", 3500, false, false, false, false)
		end
		destroyElement( tabaco [thePlayer] )
		unbindKey (thePlayer, "mouse1", "down", calada)
		exports.chat:me (thePlayer, " tira su cigarro a medias al suelo.")
		removeElementData ( thePlayer, "fumandoCigarro" )
		--stopSmoking(thePlayer)
	end
end
addCommandHandler("tirarc", tirarCigarro)
addCommandHandler("tirarcigarro", tirarCigarro)

-- addEvent("realism:startsmoking", true)
-- addEventHandler("realism:startsmoking", getRootElement(),
	-- function(hand)
		-- if not (hand) then
			-- hand = 0
		-- else
			-- hand = tonumber(hand)
		-- end
		-- triggerClientEvent("realism:smokingsync", source, true, hand)
	-- end
-- )

-- function stopSmoking(thePlayer)
	-- if not thePlayer then
		-- thePlayer = source
	-- end
	-- if (isElement(thePlayer)) then	
		-- local isSmoking = getElementData(thePlayer, "realism:smoking")
		-- if (isSmoking) then
			-- triggerClientEvent("realism:smokingsync", thePlayer, false, 0)
		-- end
	-- end
-- end
-- addEvent("realism:stopsmoking", true)
-- addEventHandler("realism:stopsmoking", getRootElement(), stopSmoking)

-- function changeSmokehand(thePlayer)
	-- local isSmoking = getElementData(thePlayer, "realism:smoking")
	-- if (isSmoking) then
		-- local smokingHand = getElementData(thePlayer, "realism:smoking:hand")
		-- triggerClientEvent("realism:smokingsync", thePlayer, true, 1-smokingHand)
	-- end
-- end
-- addCommandHandler("cambiarmano", changeSmokehand)

-- Sync to new players
-- addEvent("realism:smoking.request", true)
-- addEventHandler("realism:smoking.request", getRootElement(), 
	-- function ()
		-- local players = getElementsByType("player")
		-- for key, thePlayer in ipairs(players) do
			-- local isSmoking = getElementData(thePlayer, "realism:smoking")
			-- if (isSmoking) then
				-- local smokingHand = getElementData(thePlayer, "realism:smoking:hand")
				-- triggerClientEvent(source, "realism:smokingsync", thePlayer, isSmoking, smokingHand)
			-- end
		-- end
	-- end
-- );

function cascoRunningExport(resName)
	local res = getResourceFromName(resName)
	if res and getResourceState(res) == "running" then
		return exports[resName]
	end
	return nil
end

-- Al ponerse un casco: quita balaclava, guarda/oculta lo de la cabeza
-- (sombrero/palha o cabello mesh), quita sombrero/casco de accesorios y
-- oculta el cabello de barber.
function cascoClearHeadWear(player)
	local mesh = cascoRunningExport("crp_mesh_character")
	if mesh then
		if getElementData(player, "mascara") == true and mesh.setMeshBalaclava then
			pcall(function() mesh:setMeshBalaclava(player, false) end)
		end
		if mesh.stashMeshHat then
			pcall(function() mesh:stashMeshHat(player, true) end)
		end
	end
	local acc = cascoRunningExport("crp_accesorios")
	if acc then
		pcall(function() acc:setPlayerSyncedAccessory(player, "quitar", "head", { skipExclusion = true }) end)
		pcall(function() acc:setPlayerSyncedAccessory(player, "quitar", "casco", { skipExclusion = true }) end)
	end
	local barber = cascoRunningExport("crp_barber")
	if barber then
		pcall(function() barber:hideHair(player) end)
	end
end

-- Al quitarse el casco, restaura lo de la cabeza (cabello mesh) y el cabello barber
function cascoRestoreHair(player)
	local mesh = cascoRunningExport("crp_mesh_character")
	if mesh and mesh.restoreMeshHat then
		pcall(function() mesh:restoreMeshHat(player) end)
	end
	local barber = cascoRunningExport("crp_barber")
	if barber then
		pcall(function() barber:showHair(player) end)
	end
end

function bandanaGorraToggle(player, puttingOn)
	local acc = cascoRunningExport("crp_accesorios")
	if not acc then return end
	if puttingOn then
		pcall(function() acc:stashGorraPlanaForBandana(player) end)
	else
		pcall(function() acc:restoreGorraPlanaFromBandana(player) end)
	end
end

function createHelmet (s,m)
	local x,y,z = getElementPosition (s)
	local dim = getElementDimension (s)
	local int = getElementInterior (s)
	if isElement (casco [s]) then destroyElement (casco [s]) end
	casco [s] = createObject ( m, x, y, z )
	setObjectScale ( casco [s], 1.3 )
	setElementData ( s, "Cascos", true )
	setElementDimension ( casco [s], dim )
	setElementInterior ( casco [s], int )
	exports.bone_attach:attachElementToBone(casco [s],s,1,0,-0.015,-0.82,0,0,90)
	cascoClearHeadWear(s)
	exports.chat:me (s, "se pone el casco.")
end

function actualizarPosicion (player)
	if isElement (tabaco [player]) then
		setElementDimension ( tabaco [player], getElementDimension(player) )
		setElementInterior ( tabaco [player], getElementInterior(player) )
	end
	if isElement (casco [player]) then
		setElementDimension ( casco [player], getElementDimension(player) )
		setElementInterior ( casco [player], getElementInterior(player) )
	end
	if isElement (mochila [player]) then
		setElementDimension ( mochila [player], getElementDimension(player) )
		setElementInterior ( mochila [player], getElementInterior(player) )
	end


	local mundialRes = getResourceFromName("skin-marigu")
	if mundialRes and getResourceState(mundialRes) == "running" then
		exports["skin-marigu"]:actualizarPosicionMundial(player)
	end
end

function onLogout ()
	if isElement (mochila [source]) then destroyElement (mochila [source]) end
	if isElement (casco [source]) then removeElementData(source, "Cascos") destroyElement (casco [source]) end
	if isElement (tabaco [source]) then destroyElement (tabaco [source]) end
	removeElementData(source, "mascara")
end
addEventHandler ("onCharacterLogout", getRootElement(),onLogout) 
addEventHandler ("onPlayerQuit", getRootElement(),onLogout) 
							
addEvent( "items:copy", true )
addEventHandler( "items:copy", root,
	function( slot, copias )
		if source == client then
			if exports.players:isLoggedIn( source ) then
				local c = get( source )[ slot ]
				if c then
					local id = c.item
					local value = c.value
					local name = c.name or getName( id )
					if copias == 1 then
						if id == 2 and exports.interiors:isInteriorAlquiler(value) then
							outputChatBox("No puedes copiar llaves de alquileres.", source, 255, 0, 0)
							return
						end
						give( source, id, value, name )
						exports.chat:me( source, "hace una copia de las llaves." )
					else
						outputChatBox( "El ticket solo vale para una copia.", source, 255, 0, 0 )
					end
				end
			end
		end
	end
)

addEvent( "items:give", true )
addEventHandler( "items:give", root,
	function( slot )
		if source == client then
			if exports.players:isLoggedIn( source ) then
				local c = get( source )[ slot ]
				if c then
					local id = c.item
					local value = c.value
					local value2 = c.value2
					local name = c.name or getName( id )
					if getElementData(source, "daritem.id") then outputChatBox("¡Da o guarda el item antes de dar otro!",source, 255, 0, 0) return end
					setElementData(source, "daritem.id", id)
					setElementData(source, "daritem.value", value)
					setElementData(source, "daritem.name", tostring(name))
					setElementData(source, "daritem.slot", tonumber(slot))
					setElementData(source, "daritem.index", tonumber(c.index) or tonumber(c.value2))
					if value2 then
						setElementData(source, "daritem.value2", tonumber(value2))
					end
					if tonumber(id) == 29 or tonumber(id) == 197 then
						outputChatBox("Para dar un arma debes de sacarla y usar /dararma [jugador].",source, 255, 0, 0)
						removeElementData(source, "daritem.id")
						removeElementData(source, "daritem.value")
						removeElementData(source, "daritem.name")
						removeElementData(source, "daritem.value2")
						removeElementData(source, "daritem.index")
						removeElementData(source, "daritem.slot")
						return			
					end
					outputChatBox("Pon /daritem [id] para dar un/a "..tostring(name)..".",source, 0, 255, 0)
				end
			end
		end
	end
)

function darItemAUsuario(player,cmd,id)
	local otro, nombre = exports.players:getFromName(player, id)
	if not otro then outputChatBox("Jugador no encontrado.",player, 255, 0, 0) return end
	if player == otro then
		outputChatBox("¿Por qué ibas a querer darte un item a ti mismo?", player, 255, 0, 0)
		exports.logsic:addLogMessage("bug-daritem", tostring(getPlayerName(player)))
		return
	end
	local x, y, z = getElementPosition(player)
	local x2, y2, z2 = getElementPosition(otro)
	local distance = getDistanceBetweenPoints3D(x, y, z, x2, y2, z2)
	if distance > 3 then outputChatBox("El jugador seleccionado está demasiado lejos.", player, 255, 0, 0) return end
	if not getElementData(player, "daritem.id") then outputChatBox("Selecciona primero un item desde el inventario", player, 255, 0, 0) return end
	local transferFromItemIndex = getElementData(player, "daritem.index")
	local daritemSlot = getElementData(player, "daritem.slot")
	local removedItem = daritemSlot and get(player)[daritemSlot]
	if removedItem and tonumber(removedItem.index) then
		transferFromItemIndex = tonumber(removedItem.index)
	end
	local itemRemoved = false
	if daritemSlot and take(player, daritemSlot) then
		itemRemoved = true
	elseif take2(player, getElementData(player, "daritem.id"), getElementData(player, "daritem.value"), true) then
		itemRemoved = true
	end
	if itemRemoved then
		if getElementData(player, "daritem.value2") then
			give(
				otro,
				getElementData(player, "daritem.id"),
				getElementData(player, "daritem.value"),
				tostring(getElementData(player, "daritem.name")),
				tonumber(getElementData(player, "daritem.value2")),
				transferFromItemIndex
			)
		else
			if tonumber(getElementData(player, "daritem.id")) == 7 then
				local val = string.format("%13.0f", getElementData(player, "daritem.value"))
				give(
					otro,
					getElementData(player, "daritem.id"),
					val,
					tostring(getElementData(player, "daritem.name")),
					nil,
					transferFromItemIndex
				)
			else
				give(
					otro,
					getElementData(player, "daritem.id"),
					getElementData(player, "daritem.value"),
					tostring(getElementData(player, "daritem.name")),
					nil,
					transferFromItemIndex
				)
			end
		end
		exports.chat:me( player, "entrega un/a "..tostring(getElementData(player, "daritem.name")).." a "..getPlayerName(otro):gsub("_", " "), "(Dar Item)" )
		exports.chat:me( otro, "coge el/la "..tostring(getElementData(player, "daritem.name")).." que le ha dado "..getPlayerName(player):gsub("_", " "), "(Dar Item)")
		-- Now, we should check if player has clock and bag to render it or not.
		if has(player, 9) then
			setPlayerHudComponentVisible(player, "clock", true)
			setElementData(player, "tieneReloj", true)
		else
			setPlayerHudComponentVisible(player, "clock", false)
			removeElementData(player, "tieneReloj")	
		end
		if (getElementData(player, "daritem.id") == 32) and (has(player, 32) == false) then
			if getElementData(player, "radio:Estado") == true then
				setPlayerRadioVisualState(player, false)

				triggerClientEvent(player, "voice:ConfigurarVozAlEntrar", player, player, true)
			end
		end

		if has(player, 12) then
			local i1, i2, t = has(player, 12)
			if getElementData ( player, "Bags" ) then
				removeElementData ( player, "Bags" )
				removeElementData ( player, "BagsModel" )
				destroyElement (mochila [player])
			end
			setElementData ( player, "Bags", true )
			setElementData ( player, "BagsModel", tonumber(t.value))
			local x,y,z = getElementPosition (player)
			local dim = getElementDimension (player)
			local int = getElementInterior (player)
			if isElement (mochila [player]) then destroyElement (mochila [player]) end						 
			mochila [player] = createObject ( t.value, x, y, z )
			setElementDimension ( mochila [player], dim )
			setElementInterior ( mochila [player], int )
			if tonumber(t.value) == 2081 then
				exports.bone_attach:attachElementToBone(mochila [player],player,3,0,-0.2,0,90,0,0)
			elseif tonumber(t.value) == 2082 then
				exports.bone_attach:attachElementToBone(mochila [player],player,3,0,0,-0.15,0,0,180)
			elseif tonumber(t.value) == 2083 then
				exports.bone_attach:attachElementToBone(mochila [player],player,3,0,0,-0.2,0,0,180)
			elseif tonumber(t.value) == 2084 then
				exports.bone_attach:attachElementToBone(mochila [player],player,3,0,-0.14,0, 90,0,0)
			end
		else	
			if getElementData ( player, "Bags" ) or isElement (mochila [player]) then
				removeElementData ( player, "Bags" )
				removeElementData ( player, "BagsModel" )
				destroyElement (mochila [player])
			end
		end
		-- End check
		removeElementData(player, "daritem.id")
		removeElementData(player, "daritem.value")
		removeElementData(player, "daritem.name")
		removeElementData(player, "daritem.value2")
		removeElementData(player, "daritem.index")
		removeElementData(player, "daritem.slot")
	else
		outputChatBox("No puedes dar un item que no tienes.", player, 255, 0, 0)
	end
end
addCommandHandler("daritem",darItemAUsuario)

-- function alDesconectarse ()
	-- if source and getElementData(source, "daritem.id") then
		-- guardarItemUsuario(source)
	-- end
-- end
-- addEventHandler("onCharacterLogout", getRootElement(), alDesconectarse)
-- addEventHandler("onPlayerQuit", getRootElement(), alDesconectarse)

-- function guardarItemUsuario(player)
	-- if not getElementData(player, "daritem.id") then outputChatBox("Selecciona primero un item desde el inventario.", player, 255, 0, 0) return end
	-- if getElementData(player, "daritem.value2") then
		-- give( player, getElementData(player, "daritem.id"), getElementData(player, "daritem.value"), tostring(getElementData(player, "daritem.name")), tonumber(getElementData(player, "daritem.value2")) )
	-- else
		-- give( player, getElementData(player, "daritem.id"), getElementData(player, "daritem.value"), tostring(getElementData(player, "daritem.name")) )
	-- end
	-- outputChatBox("Has guardado tu item correctamente.", player, 0, 255, 0)
	-- removeElementData(player, "daritem.id")
	-- removeElementData(player, "daritem.value")
	-- removeElementData(player, "daritem.name")
	-- removeElementData(player, "daritem.value2")
-- end
--addCommandHandler("guardaritem",guardarItemUsuario)
 
function quitarCasco(source)
	if isElement (casco [source]) or getElementData ( source, "Cascos" ) == 1 then		
		exports.chat:me( source, "se quita el casco." )
		removeElementData ( source, "Cascos" )
		if isElement(casco [source]) then destroyElement (casco [source]) end
		cascoRestoreHair(source)
    end
end 
 
local maleteroCooldown = {}
local MALETERO_COOLDOWN_MS = 600
local MALETERO_MAX_DISTANCE = 8

addEventHandler("onPlayerQuit", root, function()
	maleteroCooldown[source] = nil
end)

local function maleteroOnCooldown(player)
	local now = getTickCount()
	local last = maleteroCooldown[player] or 0
	if (now - last) < MALETERO_COOLDOWN_MS then
		return true
	end
	maleteroCooldown[player] = now
	return false
end

--- Acceso a maletero: llave, vehiculo especial, faccion dueña o staff en duty.
function canPlayerAccessMaletero(player, vehicleID)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not exports.players:isLoggedIn(player) then
		return false
	end
	vehicleID = tonumber(vehicleID)
	if not vehicleID then
		return false
	end
	if getElementData(player, "account:gmduty") == true then
		return true
	end
	if vehicleID < 0 then
		return true
	end
	if has(player, 1, vehicleID) then
		return true
	end
	local vehicle = false
	if exports.vehicles and exports.vehicles.getVehicle then
		vehicle = exports.vehicles:getVehicle(vehicleID)
	end
	local characterID = nil
	if vehicle and isElement(vehicle) then
		characterID = tonumber(getElementData(vehicle, "idowner"))
		if not characterID and exports.vehicles.getOwner then
			characterID = tonumber(exports.vehicles:getOwner(vehicle)) or nil
		end
	end
	if characterID and characterID < 0 and exports.factions and exports.factions.isPlayerInFaction then
		if exports.factions:isPlayerInFaction(player, -characterID) then
			return true
		end
	end
	return false
end

--- Valida acceso + mid + distancia + vehiculo abierto. Devuelve ok, vehicle|errCode.
function assertMaleteroAction(player, vehicleID, opts)
	opts = opts or {}
	vehicleID = tonumber(vehicleID)
	if not isElement(player) or not vehicleID then
		return false, "invalid"
	end
	if not canPlayerAccessMaletero(player, vehicleID) then
		return false, "access"
	end
	if opts.requireMid ~= false then
		local mid = tonumber(getElementData(player, "mid"))
		if mid ~= vehicleID then
			return false, "mid"
		end
	end
	local vehicle = false
	if exports.vehicles and exports.vehicles.getVehicle then
		vehicle = exports.vehicles:getVehicle(vehicleID)
	end
	if not vehicle or not isElement(vehicle) then
		return false, "noveh"
	end
	if isVehicleLocked(vehicle) then
		return false, "locked"
	end
	local x, y, z = getElementPosition(player)
	local ox, oy, oz = getElementPosition(vehicle)
	if getDistanceBetweenPoints3D(x, y, z, ox, oy, oz) > MALETERO_MAX_DISTANCE then
		return false, "far"
	end
	if getElementDimension(player) ~= getElementDimension(vehicle) then
		return false, "far"
	end
	if getElementInterior(player) ~= getElementInterior(vehicle) then
		return false, "far"
	end
	return true, vehicle
end

local function notifyMaleteroDenied(player, err)
	if err == "access" or err == "mid" then
		outputChatBox("No tienes llaves de este vehículo.", player, 255, 80, 80)
	elseif err == "locked" then
		outputChatBox("El vehículo está cerrado.", player, 255, 0, 0)
	elseif err == "far" or err == "noveh" then
		outputChatBox("Estás demasiado lejos del vehículo.", player, 255, 80, 80)
	else
		outputChatBox("No se pudo usar el maletero.", player, 255, 80, 80)
	end
end

local function buildMaleteroMatchWhere(vehicleID, ref)
	return buildStorageMatchWhere("vehicleID", vehicleID, ref)
end

local function refreshMaleteroUI(source, vehicleID, tipo)
	if not canPlayerAccessMaletero(source, vehicleID) then
		return
	end
	local sql2 = exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM maleteros WHERE vehicleID = " .. vehicleID)
	triggerClientEvent(source, "onAbrirMaletero", source, source, vehicleID, tipo, groupStorageRows(sql2 or {}))
end

addEvent("crp_inventory:requestMaleteroSync", true)
addEventHandler("crp_inventory:requestMaleteroSync", root, function(clientVehicleId)
	local player = client or source
	if not isElement(player) then
		return
	end
	local vehicleID = tonumber(clientVehicleId) or tonumber(getElementData(player, "mid"))
	if not vehicleID then
		return
	end
	local ok, err = assertMaleteroAction(player, vehicleID)
	if not ok then
		notifyMaleteroDenied(player, err)
		return
	end
	refreshMaleteroUI(player, vehicleID, 1)
end)

local function applyMaleteroTakeSideEffects(player, itemIds)
	if not isElement(player) or type(itemIds) ~= "table" then
		return
	end
	if itemIds[9] then
		if has(player, 9) then
			setPlayerHudComponentVisible(player, "clock", true)
			setElementData(player, "tieneReloj", true)
		else
			setPlayerHudComponentVisible(player, "clock", false)
			removeElementData(player, "tieneReloj")
		end
	end
	if itemIds[32] and getElementData(player, "radio:Estado") == true then
		setPlayerRadioVisualState(player, false)
		triggerClientEvent(player, "voice:ConfigurarVozAlEntrar", player, player, true)
	end
	if itemIds[12] then
		if has(player, 12) then
			local i1, i2, t = has(player, 12)
			if tonumber(t.value) > 5 then
				if getElementData(player, "Bags") then
					removeElementData(player, "Bags")
					removeElementData(player, "BagsModel")
					if isElement(mochila[player]) then destroyElement(mochila[player]) end
				end
				setElementData(player, "Bags", true)
				setElementData(player, "BagsModel", tonumber(t.value))
				local x, y, z = getElementPosition(player)
				local dim = getElementDimension(player)
				local int = getElementInterior(player)
				if isElement(mochila[player]) then destroyElement(mochila[player]) end
				mochila[player] = createObject(t.value, x, y, z)
				setElementDimension(mochila[player], dim)
				setElementInterior(mochila[player], int)
				if tonumber(t.value) == 2081 then
					exports.bone_attach:attachElementToBone(mochila[player], player, 3, 0, -0.2, 0, 90, 0, 0)
				elseif tonumber(t.value) == 2082 then
					exports.bone_attach:attachElementToBone(mochila[player], player, 3, 0, 0, -0.15, 0, 0, 180)
				elseif tonumber(t.value) == 2083 then
					exports.bone_attach:attachElementToBone(mochila[player], player, 3, 0, 0, -0.2, 0, 0, 180)
				elseif tonumber(t.value) == 2084 then
					exports.bone_attach:attachElementToBone(mochila[player], player, 3, 0, -0.14, 0, 90, 0, 0)
				end
			else
				outputChatBox("Por favor, usa las mochila/s de tu inventario para actualizarlas al nuevo sistema.", player, 255, 0, 0)
			end
		else
			if getElementData(player, "Bags") then
				removeElementData(player, "Bags")
				removeElementData(player, "BagsModel")
				if isElement(mochila[player]) then destroyElement(mochila[player]) end
			end
		end
	end
end

addEvent( "items:getFromMaletero", true )
addEventHandler( "items:getFromMaletero", root,
	function( slot, amount, vehicleID )
		if not (source and exports.players:isLoggedIn( source ) and client == source and slot) then return end
		if maleteroOnCooldown(source) then return end
		vehicleID = tonumber(vehicleID) or tonumber(getElementData(source, "mid"))
		if not vehicleID then
			outputChatBox("No se detectó el vehículo del maletero. Cierra y vuelve a abrirlo.", source, 255, 80, 80)
			return
		end
		local allowed, err = assertMaleteroAction(source, vehicleID)
		if not allowed then
			notifyMaleteroDenied(source, err)
			return
		end
		amount = math.max(1, math.floor(tonumber(amount) or 1))

		local refRows = exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM maleteros WHERE `index` = "..tonumber(slot).." AND vehicleID = "..vehicleID.." LIMIT 1")
		if not refRows or not refRows[1] then return end
		local ref = refRows[1]
		local where = buildStorageMatchWhereGrouped("vehicleID", vehicleID, ref)
		local rows = exports.sql:query_assoc(
			"SELECT `index`, item, value, value2, name FROM maleteros WHERE " .. where .. " LIMIT " .. amount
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
				name = tostring(row.name) or exports.items:getName(row.item),
				value2 = tonumber(row.value2),
			}
			indices[#indices + 1] = tonumber(row.index)
		end

		local takeBatch, takeIdx = trimTakeBatch(source, batch, indices)
		if not takeBatch then
			refreshMaleteroUI(source, vehicleID, 2)
			return
		end
		batch, indices = takeBatch, takeIdx

		beginInventoryBatch(source)
		local ok = giveMany(source, batch)
		local taken = 0
		if ok and #indices > 0 then
			exports.sql:query_free("DELETE FROM maleteros WHERE `index` IN (" .. table.concat(indices, ",") .. ")")
			taken = #indices
		elseif not ok then
			notifyTakeFull(source, countNormalInventorySlots(source))
		end
		endInventoryBatch(source)

		if taken > 0 then
			local itemName = ref.name or exports.items:getName(ref.item)
			local msg = taken == 1 and ("saca un/a " .. itemName .. " del maletero.") or ("saca " .. taken .. " " .. itemName .. " del maletero.")
			exports.chat:me(source, msg)
		end

		refreshMaleteroUI(source, vehicleID, 2)
	end
)

addEvent( "items:giveToMaletero", true )
addEventHandler( "items:giveToMaletero", root,
	function( slot, amount, vehicleID )
		if source ~= client or not slot then return end
		if not exports.players:isLoggedIn( source ) then return end
		if maleteroOnCooldown(source) then return end
		amount = math.max(1, math.floor(tonumber(amount) or 1))
		vehicleID = tonumber(vehicleID) or tonumber(getElementData(source, "mid"))
		if not vehicleID then
			outputChatBox("No se detectó el vehículo del maletero. Cierra el inventario y vuelve a abrir el maletero.", source, 255, 80, 80)
			return
		end
		local allowed, err = assertMaleteroAction(source, vehicleID)
		if not allowed then
			notifyMaleteroDenied(source, err)
			return
		end

		local inv = get(source)
		if not inv then return end
		local ref = inv[slot]
		if not ref then return end

		local freeSpace = getMaleteroFreeSpace(vehicleID)
		if freeSpace <= 0 then
			outputChatBox("El maletero está lleno (máximo " .. MAX_MALETERO_ITEMS .. " objetos).", source, 255, 80, 80)
			return
		end
		if amount > freeSpace then
			outputChatBox("Solo caben " .. freeSpace .. " objetos más en el maletero (máximo " .. MAX_MALETERO_ITEMS .. ").", source, 255, 200, 80)
			amount = freeSpace
		end

		local pickedSlots, pickedItems = collectMatchingInventorySlots(source, ref, amount, itemsMatchGrouped)
		local inserted = 0
		if #pickedSlots > 0 then
			beginInventoryBatch(source)
			local removed, takenPairs = takeManyBySlots(source, pickedSlots)
			if removed > 0 then
				local insertRows, affectedIds, removedItems = buildInsertRowsForTakenItems(pickedSlots, pickedItems, takenPairs)
				local rowsToStore = #insertRows
				if rowsToStore > 0 then
					local parts = {}
					for i = 1, rowsToStore do
						local row = insertRows[i]
						parts[#parts + 1] = string.format("(%d, %d, '%s', %s)", vehicleID, row.id, exports.sql:escape_string(tostring(row.value)), row.name2)
					end

					local firstIndex, error = exports.sql:query_insertid(
						"INSERT INTO maleteros (vehicleID, item, value, name) VALUES " .. table.concat(parts, ", ")
					)
					if firstIndex and not error then
						for i = 1, rowsToStore do
							local row = insertRows[i]
							if row.value2 then
								exports.sql:query_free("UPDATE maleteros SET value2 = " .. tonumber(row.value2) .. " WHERE `index` = " .. (firstIndex + i - 1))
							end
						end
						inserted = rowsToStore
						applyMaleteroTakeSideEffects(source, affectedIds)
					else
						outputDebugString(tostring(error))
						local rollbackBatch = {}
						for i = 1, #removedItems do
							local item = removedItems[i]
							rollbackBatch[#rollbackBatch + 1] = {
								item = item.item,
								val = item.value,
								name = item.name,
								value2 = item.value2,
							}
						end
						giveMany(source, rollbackBatch)
					end
				end
			end
			endInventoryBatch(source)
		end

		if inserted > 0 then
			local itemName = ref.name or exports.items:getName(ref.item)
			local msg = inserted == 1 and ("guarda un/a " .. itemName .. " en el maletero.") or ("guarda " .. inserted .. " " .. itemName .. " en el maletero.")
			exports.chat:me(source, msg)
			if inserted < amount then
				outputChatBox("Solo se guardaron " .. inserted .. " de " .. amount .. " en el maletero.", source, 255, 200, 80)
			end
		end

		refreshMaleteroUI(source, vehicleID, 3)
	end
)

-- Compara dos valores para un item (usa normalización)
local function valuesMatch(itemId, v1, v2)
	if itemId == 7 then
		return string.format("%13.0f", tonumber(v1) or 0) == string.format("%13.0f", tonumber(v2) or 0)
	end
	if itemId == 29 or itemId == 43 or itemId == 40 or itemId == 59 or itemId == 62 then
		return tonumber(v1) == tonumber(v2)
	end
	return tostring(v1 or "") == tostring(v2 or "")
end

local ITEMS_IGNORE_VALUE2_TRANSFER = {
	[22]=true, [23]=true, [24]=true, [25]=true, [26]=true, [27]=true, [28]=true,
	[29]=true, [30]=true, [31]=true, [32]=true, [33]=true, [34]=true,
	[40]=true, [43]=true, [59]=true, [62]=true,
}
local function itemMatchesForTransfer(id, a, b)
	if not a or not b or a.item ~= id or b.item ~= id then return false end
	if not valuesMatch(id, a.value, b.value) then return false end
	if (a.name or "") ~= (b.name or "") then return false end
	if ITEMS_IGNORE_VALUE2_TRANSFER[id] then return true end
	return tostring(a.value2 or "") == tostring(b.value2 or "")
end

addEvent( "items:getFromMueble", true )
addEventHandler( "items:getFromMueble", root,
	function( slot, amount )
		if not (source and exports.players:isLoggedIn( source ) and client == source and slot) then return end
		amount = math.max(1, math.floor(tonumber(amount) or 1))
		local sql = exports.sql:query_assoc("SELECT * FROM items_muebles WHERE `index` = "..tonumber(slot))
		local muebleID = tonumber(getElementData(source, "muebleID"))
		if not muebleID or not sql then return end
		local refRows = normalizeSqlRows(sql)
		if #refRows == 0 then return end
		local ref = refRows[1]
		if ref.item == 7 or ref.item == 47 then amount = 1 end

		local where = buildStorageMatchWhereGrouped("muebleID", muebleID, ref)
		local rows = exports.sql:query_assoc(
			"SELECT `index`, item, value, value2, name FROM items_muebles WHERE " .. where .. " LIMIT " .. amount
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
				name = tostring(row.name) or exports.items:getName(row.item),
				value2 = tonumber(row.value2),
			}
			indices[#indices + 1] = tonumber(row.index)
		end

		local takeBatch, takeIdx = trimTakeBatch(source, batch, indices)
		if not takeBatch then
			refreshMuebleUI(source, muebleID, 2)
			return
		end
		batch, indices = takeBatch, takeIdx

		beginInventoryBatch(source)
		local ok = giveMany(source, batch)
		local taken = 0
		if ok and #indices > 0 then
			exports.sql:query_free("DELETE FROM items_muebles WHERE `index` IN (" .. table.concat(indices, ",") .. ")")
			taken = #indices
		elseif not ok then
			notifyTakeFull(source, countNormalInventorySlots(source))
		end
		endInventoryBatch(source)

		if taken > 0 then
			local itemName = ref.name or exports.items:getName(ref.item)
			local msg = taken == 1 and ("coge un/a "..itemName.." del mueble.") or ("coge "..taken.." "..itemName.." del mueble.")
			exports.chat:me(source, msg)
		end
		refreshMuebleUI(source, muebleID, 2)
	end
)
 
addEvent( "items:giveToMueble", true )
addEventHandler( "items:giveToMueble", root,
	function( slot, amount )
		if source ~= client or not slot then return end
		if not exports.players:isLoggedIn( source ) then return end
		amount = math.max(1, math.floor(tonumber(amount) or 1))
		local inv = get(source)
		if not inv then return end
		local ref = inv[slot]
		if not ref then return end
		local id = ref.item
		local muebleID = tonumber(getElementData(source, "muebleID"))
		if not muebleID then return end
		if ref.value == "Objeto Robado" then
			outputChatBox("No esta permitido hacer esto.", source, 234, 90, 33)
			return
		end
		if id == 12 or id == 47 then amount = 1 end

		local freeSpace = getMuebleFreeSpace(muebleID)
		if freeSpace <= 0 then
			outputChatBox("El armario está lleno (máximo " .. MAX_MUEBLE_ITEMS .. " objetos).", source, 255, 80, 80)
			return
		end
		if amount > freeSpace then
			outputChatBox("Solo caben " .. freeSpace .. " objetos más en el armario (máximo " .. MAX_MUEBLE_ITEMS .. ").", source, 255, 200, 80)
			amount = freeSpace
		end

		local pickedSlots, pickedItems = collectMatchingInventorySlots(source, ref, amount, itemsMatchGrouped)
		local stored = 0
		local affectedIds = {}
		if #pickedSlots > 0 then
			beginInventoryBatch(source)
			local removed, takenPairs = takeManyBySlots(source, pickedSlots)
			if removed > 0 then
				local insertRows, affectedIdsLocal, removedItems = buildInsertRowsForTakenItems(pickedSlots, pickedItems, takenPairs)
				affectedIds = affectedIdsLocal
				local rowsToStore = #insertRows
				if rowsToStore > 0 then
					local parts = {}
					for i = 1, rowsToStore do
						local row = insertRows[i]
						parts[#parts + 1] = string.format("(%d, %d, '%s', %s)", muebleID, row.id, exports.sql:escape_string(tostring(row.value)), row.name2)
					end

					local firstIndex, error = exports.sql:query_insertid(
						"INSERT INTO items_muebles (muebleID, item, value, name) VALUES " .. table.concat(parts, ", ")
					)
					if firstIndex and not error then
						for i = 1, rowsToStore do
							local row = insertRows[i]
							if row.value2 then
								exports.sql:query_free("UPDATE items_muebles SET value2 = " .. tonumber(row.value2) .. " WHERE `index` = " .. (firstIndex + i - 1))
							end
						end
						stored = rowsToStore
					else
						outputDebugString(tostring(error))
						local rollbackBatch = {}
						for i = 1, #removedItems do
							local item = removedItems[i]
							rollbackBatch[#rollbackBatch + 1] = {
								item = item.item,
								val = item.value,
								name = item.name,
								value2 = item.value2,
							}
						end
						giveMany(source, rollbackBatch)
					end
				end
			end
			endInventoryBatch(source)
		end

		if stored > 0 then
			local name = ref.name or exports.items:getName(id)
			local msg = stored == 1 and ("guarda un/a " .. name .. " en el mueble.") or ("guarda " .. stored .. " objetos en el mueble.")
			exports.chat:me(source, msg)
			if stored < amount then
				outputChatBox("Solo se guardaron " .. stored .. " de " .. amount .. " en el armario.", source, 255, 200, 80)
			end
			if affectedIds[9] then
				if has(source, 9) then
					setPlayerHudComponentVisible(source, "clock", true)
					setElementData(source, "tieneReloj", true)
				else
					setPlayerHudComponentVisible(source, "clock", false)
					removeElementData(source, "tieneReloj")
				end
			end
			if affectedIds[32] and getElementData(source, "radio:Estado") == true then
				setPlayerRadioVisualState(source, false)
				triggerClientEvent(source, "voice:ConfigurarVozAlEntrar", source, source, true)
			end
			if affectedIds[12] then
				applyMaleteroTakeSideEffects(source, { [12] = true })
			end
			if affectedIds[47] then
				local i1, i2, t = has(source, 47)
				if t and has(source, 47) and tonumber(t.value) > 5 then
					if getElementData(source, "Boxes") then
						removeElementData(source, "Boxes")
						removeElementData(source, "BoxesModel")
						destroyElement(caja[source])
					end
					setElementData(source, "Boxes", true)
					setElementData(source, "BoxesModel", tonumber(t.value))
					local x, y, z = getElementPosition(source)
					local dim, int = getElementDimension(source), getElementInterior(source)
					if isElement(caja[source]) then destroyElement(caja[source]) end
					caja[source] = createObject(t.value, x, y, z)
					setElementDimension(caja[source], dim)
					setElementInterior(caja[source], int)
					setPedAnimation(source, "CARRY", "crry_prtial", 0, true, false, true, true)
					triggerClientEvent(source, "toggleActions", source, false)
					if tonumber(t.value) == 1271 then
						exports.bone_attach:attachElementToBone(caja[source], source, 3, 0, 0.5, 0.35, 0, 0, 0)
					end
				else
					if getElementData(source, "Boxes") then
						removeElementData(source, "Boxes")
						removeElementData(source, "BoxesModel")
						destroyElement(caja[source])
					end
				end
			end
			refreshMuebleUI(source, muebleID, 3)
		end
	end
)


addEvent( "items:getFromMochila", true )
addEventHandler( "items:getFromMochila", root,
	function( slot, amount )
		if not (source and exports.players:isLoggedIn( source ) and client == source and slot) then return end
		if getElementData(source, "crp_fabricV2:crafting") then
			outputChatBox("No puedes mover objetos mientras fabricas.", source, 255, 0, 0)
			return
		end
		local mochilaID = tonumber(getElementData(source, "mochilaID"))
		if not mochilaID then return end
		amount = math.max(1, math.floor(tonumber(amount) or 1))

		local refRows = exports.sql:query_assoc("SELECT `index`, item, value, value2, name FROM items_mochilas WHERE `index` = "..tonumber(slot).." AND mochilaID = "..mochilaID.." LIMIT 1")
		if not refRows or not refRows[1] then return end
		local ref = refRows[1]
		local where = buildStorageMatchWhereGrouped("mochilaID", mochilaID, ref)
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
				name = tostring(row.name) or exports.items:getName(row.item),
				value2 = tonumber(row.value2),
			}
			indices[#indices + 1] = tonumber(row.index)
		end

		local takeBatch, takeIdx = trimTakeBatch(source, batch, indices)
		if not takeBatch then
			refreshMochilaUI(source, mochilaID, 2)
			return
		end
		batch, indices = takeBatch, takeIdx

		beginInventoryBatch(source)
		local ok = giveMany(source, batch)
		local taken = 0
		if ok and #indices > 0 then
			exports.sql:query_free("DELETE FROM items_mochilas WHERE `index` IN (" .. table.concat(indices, ",") .. ")")
			taken = #indices
		elseif not ok then
			notifyTakeFull(source, countNormalInventorySlots(source))
		end
		endInventoryBatch(source)

		if taken > 0 then
			local itemName = ref.name or exports.items:getName(ref.item)
			local msg = taken == 1 and ("saca un/a "..itemName.." de la mochila.") or ("saca "..taken.." "..itemName.." de la mochila.")
			exports.chat:me(source, msg)
		end
		refreshMochilaUI(source, mochilaID, 2)
	end
)
 
 
addEvent( "items:giveToMochila", true )
addEventHandler( "items:giveToMochila", root,
	function( slot, amount )
		if source ~= client or not slot then return end
		if not exports.players:isLoggedIn( source ) then return end
		if getElementData(source, "crp_fabricV2:crafting") then
			outputChatBox("No puedes mover objetos mientras fabricas.", source, 255, 0, 0)
			return
		end
		amount = math.max(1, math.floor(tonumber(amount) or 1))
		local mochilaID = tonumber(getElementData(source, "mochilaID"))
		if not mochilaID then return end
		local inv = get(source)
		if not inv then return end
		local ref = inv[slot]
		if not ref then return end
		if ref.item == 12 then return end

		local freeSpace = getMochilaFreeSpace(mochilaID)
		if freeSpace <= 0 then
			outputChatBox("La mochila está llena (máximo " .. MAX_MOCHILA_ITEMS .. " objetos).", source, 255, 80, 80)
			return
		end
		if amount > freeSpace then
			outputChatBox("Solo caben " .. freeSpace .. " objetos más en la mochila (máximo " .. MAX_MOCHILA_ITEMS .. ").", source, 255, 200, 80)
			amount = freeSpace
		end

		local pickedSlots, pickedItems = collectMatchingInventorySlots(source, ref, amount, itemsMatchGrouped)
		local inserted = 0
		if #pickedSlots > 0 then
			beginInventoryBatch(source)
			local removed, takenPairs = takeManyBySlots(source, pickedSlots)
			if removed > 0 then
				local insertRows, affectedIds, removedItems = buildInsertRowsForTakenItems(pickedSlots, pickedItems, takenPairs)
				local rowsToStore = #insertRows
				if rowsToStore > 0 then
					local parts = {}
					for i = 1, rowsToStore do
						local row = insertRows[i]
						parts[#parts + 1] = string.format("(%d, %d, '%s', %s)", mochilaID, row.id, exports.sql:escape_string(tostring(row.value)), row.name2)
					end

					local firstIndex, error = exports.sql:query_insertid(
						"INSERT INTO items_mochilas (mochilaID, item, value, name) VALUES " .. table.concat(parts, ", ")
					)
					if firstIndex and not error then
						for i = 1, rowsToStore do
							local row = insertRows[i]
							if row.value2 then
								exports.sql:query_free("UPDATE items_mochilas SET value2 = " .. tonumber(row.value2) .. " WHERE `index` = " .. (firstIndex + i - 1))
							end
						end
						inserted = rowsToStore
						applyMaleteroTakeSideEffects(source, affectedIds)
					else
						outputDebugString(tostring(error))
						local rollbackBatch = {}
						for i = 1, #removedItems do
							local item = removedItems[i]
							rollbackBatch[#rollbackBatch + 1] = {
								item = item.item,
								val = item.value,
								name = item.name,
								value2 = item.value2,
							}
						end
						giveMany(source, rollbackBatch)
					end
				end
			end
			endInventoryBatch(source)
		end

		if inserted > 0 then
			local itemName = ref.name or exports.items:getName(ref.item)
			local msg = inserted == 1 and ("guarda un/a "..itemName.." en la mochila.") or ("guarda "..inserted.." "..itemName.." en la mochila.")
			exports.chat:me(source, msg)
			if inserted < amount then
				outputChatBox("Solo se guardaron " .. inserted .. " de " .. amount .. " en la mochila.", source, 255, 200, 80)
			end
		end
		refreshMochilaUI(source, mochilaID, 3)
	end
)


function cerrarMochila()
	exports.chat:me(source, "cierra la mochila.", "(Mochila)")
	removeElementData(source, "nogui")
	removeElementData(source, "mochilaID")
end 
addEvent("onCerrarMochila", true)
addEventHandler("onCerrarMochila", getRootElement(), cerrarMochila)


addEvent( "items:destroy", true )
addEventHandler( "items:destroy", root,
	function( slot )
		if source == client then
			if exports.players:isLoggedIn( source ) then
				local item = get( source )[ slot ]
				if item then
					local id = item.item
					local value = item.value
					local name = item.name or getName( id )
					take( source, slot )
					if id == 27 then
						exports.chat:me( source, "se deshizo de un/a " .. exports.muebles:getNombreMueble(value) .. "." )
					else

						if id == 9 then
							if has(source, 9) then
								setPlayerHudComponentVisible(source, "clock", true)
								setElementData(source, "tieneReloj", true)
							else
								setPlayerHudComponentVisible(source, "clock", false)
								removeElementData(source, "tieneReloj")
							end
						elseif id == 123 then
							local t = fromJSON(value)
							_toys[t[2]] = _toys[t[2]] or {}
							_toys[t[2]][source] = _toys[t[2]][source] or {}

							if isElement(_toys[t[2]][source][1]) and _toys[t[2]][source][2] == t[1] then
								exports.bone_attach:detachElementFromBone(_toys[t[2]][source][1])
								destroyElement(_toys[t[2]][source][1])
							end
						elseif id == 32 then
							if getElementData(source, "radio:Estado") == true then
								setPlayerRadioVisualState(source, false)

								triggerClientEvent(source, "voice:ConfigurarVozAlEntrar", source, source, true)
							end
						elseif id == 12 then
							if has(source, 12) then
								local i1, i2, t = has(source, 12)
								if tonumber(t.value) > 5 then
									if getElementData ( source, "Bags" ) then
										removeElementData ( source, "Bags" )
										removeElementData ( source, "BagsModel" )
										destroyElement (mochila [source])
									end
									setElementData ( source, "Bags", true )
									setElementData ( source, "BagsModel", tonumber(t.value))
									local x,y,z = getElementPosition (source)
									local dim = getElementDimension (source)
									local int = getElementInterior (source)
									if isElement (mochila [source]) then destroyElement (mochila [source]) end						 
									mochila [source] = createObject ( t.value, x, y, z )
									setElementDimension ( mochila [source], dim )
									setElementInterior ( mochila [source], int )
									if tonumber(t.value) == 2081 then
										exports.bone_attach:attachElementToBone(mochila [source],source,3,0,-0.2,0,90,0,0)
									elseif tonumber(t.value) == 2082 then
										exports.bone_attach:attachElementToBone(mochila [source],source,3,0,0,-0.15,0,0,180)
									elseif tonumber(t.value) == 2083 then
										exports.bone_attach:attachElementToBone(mochila [source],source,3,0,0,-0.2,0,0,180)
									elseif tonumber(t.value) == 2084 then
										exports.bone_attach:attachElementToBone(mochila [source],source,3,0,-0.14,0, 90,0,0)
									end
								else
									outputChatBox("Por favor, usa las mochila/s de tu inventario para actualizarlas al nuevo sistema.", source, 255, 0, 0)
								end
							else
								if getElementData ( source, "Bags" ) then
									removeElementData ( source, "Bags" )
									removeElementData ( source, "BagsModel" )
									destroyElement (mochila [source])
								end
							end
						end
						exports.chat:me( source, "se deshizo de un/a " .. name .. "." )
					end
				end
			end
		end
	end
)

addCommandHandler( "giveitem",
	function( player, commandName, other, id, ... )
		local id = tonumber( id )
		if other and id and ( ... ) then
			local other, pname = exports.players:getFromName( player, other )
			if other then
				-- check if it's a valid item id
				if id >= 0 and id <= #item_list then
					-- we need to split our name and value apart
					local arguments = { ... }
					local value = { }
					local name
					for k, v in ipairs( arguments ) do
						if not name then
							if v == "--" then
								name = { }
							else
								table.insert( value, v )
							end
						else
							table.insert( name, v )
						end
					end
					
					-- get nicer values
					value = table.concat( value, " " )
					value = tonumber( value ) or value
					if name then
						name = table.concat( name, " " )
						if #name == 0 then
							name = nil
						end
					end
					
					-- phone workaround: we need at this point make sure we have a unique phone with a non-arbitrary number
					if id == 7 then
						outputChatBox("Error. Usa /giveitem [id] 28 2 para dar un teléfono.", player, 255, 0, 0)
						return false
					elseif id == 29 then
						outputChatBox("Error. No puedes dar armas usando /giveitem.", player, 255, 0, 0)
					    outputChatBox("Tu acción ha sido reportada al sistema.", player, 255, 0, 0)
						return false
					elseif id == 34 then
						outputChatBox("Error. No puedes dar piezas usando /giveitem.", player, 255, 0, 0)
						outputChatBox("Tu acción ha sido reportada al sistema.", player, 255, 0, 0)
						return false

					elseif id == 45 then
						outputChatBox("Error. No puedes dar invitaciones especiales usando /giveitem.", player, 255, 0, 0)
						outputChatBox("Tu acción ha sido reportada al sistema.", player, 255, 0, 0)
					end
					-- give the item
					if give( other, id, value, name ) then
						outputChatBox( "Has dado a " .. pname .. " el item con " .. id .. " con el value = " .. value .. ( name and ( " (nombre = " .. name .. ")" ) or "" ) .. ".", player, 0, 255, 153 )
					    exports.logsic:addLogMessage("giveitemstaff", "El Staff "..getPlayerName(player).." ha seteado a "..getPlayerName(other).." el item con id - " .. id .. " con el valor " .. value .. ( name and ( " (nombre = " .. name .. ")" ) or "" ) .. ".")
					else
						outputChatBox( "(( Fallo al dar el item ))", player, 255, 0, 0 )
					end
				else
					outputChatBox( "(( Item Invalido ))", player, 255, 0, 0 )
				end
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [player] [id] [value]", player, 255, 255, 255 )
		end
	end,
	true
)

-- Dinero sucio: id 36 (lavado/ventas) y 133 (legacy). value = cantidad en $.
local ITEM_DINERO_SUCI_ID = 36
local DINERO_SUCI_IDS = { [36] = true, [133] = true }

function isDineroSucioItemId(itemId)
	return DINERO_SUCI_IDS[tonumber(itemId)] == true
end

function parseDineroSucioAmount(val)
	local n = tonumber(val)
	if n then
		return math.floor(math.abs(n))
	end
	return math.floor(tonumber((tostring(val or ""):gsub("[^0-9]", ""))) or 0)
end

function comandoDineroSucio(player, _, cantidadStr)
	if not hasObjectPermissionTo(player, "command.modchat", false) then
		outputChatBox("No tienes permiso para usar /dinerosucio.", player, 255, 0, 0)
		return
	end
	local cantidad = tonumber(cantidadStr) or 5000
	if cantidad < 1 or cantidad > 999999999 then
		outputChatBox("Uso: /dinerosucio [cantidad opcional, por defecto 5000].", player, 255, 200, 0)
		return
	end
	if give(player, ITEM_DINERO_SUCI_ID, cantidad, "Dinero Sucio") then
		outputChatBox("Dinero sucio: $" .. cantidad .. " añadido al inventario.", player, 0, 255, 120)
	else
		outputChatBox("No se pudo crear el ítem.", player, 255, 0, 0)
	end
end
addCommandHandler("dinerosucio", comandoDineroSucio)

local function updatePlayerItemValueByDbIndex(player, dbIndex, newValue)
	if not load(player) then
		return false
	end
	local ownerId = getID(player)
	if not ownerId then
		return false
	end
	local esc = exports.sql:escape_string(tostring(newValue))
	local ok = exports.sql:query_free(
		"UPDATE items SET value = '"
			.. esc
			.. "' WHERE `index` = "
			.. tonumber(dbIndex)
			.. " AND owner = "
			.. tonumber(ownerId)
	)
	if not ok then
		return false
	end
	for _, v in ipairs(data[player].items) do
		if tonumber(v.index) == tonumber(dbIndex) then
			v.value = newValue
			notify(player)
			return true
		end
	end
	return false
end

function mergeAllDineroSucioForPlayer(player, silent)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not load(player) then
		return false
	end
	local stacks = {}
	for slot, v in ipairs(get(player) or {}) do
		if isDineroSucioItemId(v.item) then
			table.insert(stacks, { slot = slot, amount = parseDineroSucioAmount(v.value) })
		end
	end
	if #stacks < 2 then
		if not silent then
			outputChatBox("Necesitas al menos dos billetes de dinero sucio para unirlos.", player, 255, 200, 0)
		end
		return false
	end
	local total = 0
	for _, s in ipairs(stacks) do
		total = total + s.amount
	end
	table.sort(stacks, function(a, b) return a.slot > b.slot end)
	for _, s in ipairs(stacks) do
		take(player, s.slot)
	end
	local name = getName(ITEM_DINERO_SUCI_ID)
	if not give(player, ITEM_DINERO_SUCI_ID, total, name) then
		outputChatBox("Error al guardar el dinero unido.", player, 255, 0, 0)
		return false
	end
	if not silent then
		outputChatBox("Uniste todo el dinero sucio en un solo billete: $" .. total .. ".", player, 0, 255, 120)
	end
	return true
end

function transferDineroSucio(fromPlayer, slot, toPlayer, amount)
	if not isElement(fromPlayer) or not isElement(toPlayer) then
		return false, "invalid"
	end
	if getElementType(fromPlayer) ~= "player" or getElementType(toPlayer) ~= "player" then
		return false, "invalid"
	end
	if fromPlayer == toPlayer then
		return false, "self"
	end
	slot = tonumber(slot)
	amount = math.floor(tonumber(amount) or 0)
	if not slot or amount < 1 then
		return false, "amount"
	end
	local inv = get(fromPlayer)
	if not inv or not inv[slot] then
		return false, "slot"
	end
	local it = inv[slot]
	if not isDineroSucioItemId(it.item) then
		return false, "type"
	end
	local total = parseDineroSucioAmount(it.value)
	if amount > total then
		return false, "exceed"
	end
	local name = (it.name and tostring(it.name) ~= "") and it.name or getName(ITEM_DINERO_SUCI_ID)
	if amount == total then
		if not give(toPlayer, ITEM_DINERO_SUCI_ID, amount, name) then
			return false, "space"
		end
		if not take(fromPlayer, slot) then
			return false, "take"
		end
	else
		if not give(toPlayer, ITEM_DINERO_SUCI_ID, amount, name) then
			return false, "space"
		end
		local rest = total - amount
		if not updatePlayerItemValueByDbIndex(fromPlayer, it.index, rest) then
			return false, "update"
		end
	end
	mergeAllDineroSucioForPlayer(toPlayer, true)
	return true
end

addEvent("items:splitDineroSucio", true)
addEventHandler(
	"items:splitDineroSucio",
	root,
	function(slot, takeAmount)
		if not client or client ~= source then
			return
		end
		if not exports.players:isLoggedIn(source) then
			return
		end
		slot = tonumber(slot)
		takeAmount = math.floor(tonumber(takeAmount) or 0)
		if not slot or slot < 1 or takeAmount < 1 then
			return
		end
		local inv = get(source)
		if not inv or not inv[slot] then
			return
		end
		local it = inv[slot]
		if not isDineroSucioItemId(it.item) then
			return
		end
		local total = parseDineroSucioAmount(it.value)
		if takeAmount >= total then
			outputChatBox(
				"La cantidad a separar debe ser menor al total ($" .. total .. ").",
				source,
				255,
				200,
				0
			)
			return
		end
		local name = (it.name and tostring(it.name) ~= "") and it.name or getName(ITEM_DINERO_SUCI_ID)
		local rest = total - takeAmount
		if not give(source, ITEM_DINERO_SUCI_ID, takeAmount, name) then
			outputChatBox("No tienes espacio en el inventario.", source, 255, 0, 0)
			return
		end
		if not updatePlayerItemValueByDbIndex(source, it.index, rest) then
			local inv2 = get(source)
			if inv2 then
				take(source, #inv2)
			end
			outputChatBox("No se pudo actualizar el billete. Inténtalo de nuevo.", source, 255, 0, 0)
			return
		end
		outputChatBox(
			"Separaste $" .. takeAmount .. " en un billete nuevo. Te quedan $" .. rest .. " en el original.",
			source,
			0,
			255,
			120
		)
		mergeAllDineroSucioForPlayer(source, true)
	end
)

addEvent("items:mergeAllDineroSucio", true)
addEventHandler("items:mergeAllDineroSucio", root, function()
	if not client or client ~= source then
		return
	end
	if not exports.players:isLoggedIn(source) then
		return
	end
	mergeAllDineroSucioForPlayer(source, false)
end)

addEvent("items:mergeAllDineroSucioSilent", true)
addEventHandler("items:mergeAllDineroSucioSilent", root, function()
	if not client or client ~= source then
		return
	end
	if not exports.players:isLoggedIn(source) then
		return
	end
	mergeAllDineroSucioForPlayer(source, true)
end)

function darCargadorStaff (player, cmd, otherPlayer, idArma)
	if not hasObjectPermissionTo( player, "command.modchat", false ) then return end
	if otherPlayer and idArma then
		local balas = balasCargador[tonumber(idArma)]
		if not balas then 
			outputChatBox("Error grave avisa a un desarrollador.", player, 255, 0, 0)
		end
		local other, name = exports.players:getFromName(player, otherPlayer)
		if other then
			if give( other, 43, tonumber(idArma), "Cargador Arma", tonumber(balas) ) then
				outputChatBox("Has dado un cargador a "..name.. " con "..tostring(balas).." balas de un arma ID "..tostring(idArma)..".", player, 0, 255, 0)
			else
				return outputChatBox("Error grave avisa a un desarrollador.", player, 255, 0, 0)
			end
		end
	else
		outputChatBox("Sintaxis: /givecargador [jugador] [ID arma]", player, 255, 255, 255)
	end
end
--[[ addCommandHandler("givecargadorx", darCargadorStaff)]]
         
function dormirCoche (player)
	if getPedOccupiedVehicle(player) and getVehicleType(getPedOccupiedVehicle(player)) == "Automobile" then
		if getVehicleController(getPedOccupiedVehicle(player)) == player then outputChatBox("No puedes dormir si eres el conductor.", player, 255, 0, 0) return end
		setVehicleLocked(player, true)
		dormirT[player] = setTimer(
		function(player)
			if player and isElement(player) and getPedOccupiedVehicle(player) then
				local model = getElementModel(getPedOccupiedVehicle(player))
				if model == 508 then
					if getElementData(player, "cansancio") <= 85 then
						setElementData(player, "cansancio", getElementData(player, "cansancio")+15)
					else
						setElementData(player, "cansancio", 100)
					end
				else
					if getElementData(player, "cansancio") <= 95 then
						setElementData(player, "cansancio", getElementData(player, "cansancio")+5)
					else
						setElementData(player, "cansancio", 100)
					end
				end
			else
				standUpCoche(player)
			end
		end, 30000, 0, player)
		exports.chat:me(player, "echa el asiento para atrás y se duerme.")
		setElementData(player, "tumbado", true)
		bindKey(player, "space", "down", standUpCoche)
	elseif getElementDimension(player) == 1251 then
		dormirC[player] = setTimer(
		function(player)
			if player and isElement(player) and getPedOccupiedVehicle(player) then
				if getElementData(player, "cansancio") <= 95 then
					setElementData(player, "cansancio", getElementData(player, "cansancio")+5)
				else
					setElementData(player, "cansancio", 100)
				end
			else
				standUpCoche(player)
			end
		end, 15000, 0, player)
		exports.chat:me(player, "se tumba en la cama de su celda.")
		setPedAnimation(player, "int_house", "bed_loop_l", -1, true, false, true)
		outputChatBox("Usa 'espacio' para despertarte.", player, 255, 0, 0)
		bindKey(player, "space", "down", standUpCoche)
	else
		outputChatBox("Sólo puedes usar /dormir si estás en un coche o camión.", player, 255, 0, 0)
	end
end
addCommandHandler("dormir", dormirCoche)  

function standUpCoche(player)
	if dormirT[player] then
		killTimer(dormirT[player])
		dormirT[player] = nil
		exports.chat:me(player, "pone el asiento para delante y se despierta.")
	elseif dormirC[player] then
		killTimer(dormirC[player])
		dormirC[player] = nil
		exports.chat:me(player, "se despierta y se levanta de su cama.")
	end
end
addEventHandler("onVehicleExit", root, standUpCoche)

function showDNI(player, target)
	if not player or not isElement(player) or getElementType(player) ~= "player" then
		return false
	end

	if not target or not isElement(target) or getElementType(target) ~= "player" then
		return false
	end

	local tieneDNI = exports.items:has(player, 16, 1)
	if not tieneDNI then
		tieneDNI = exports.items:has(player, 16)
	end

	if not tieneDNI then
		outputChatBox("(( No llevas tu DNI encima ))", player, 255, 0, 0)
		return false
	end

	if player == target then target = player end

	local px,py,pz = getElementPosition(player)
	local tx,ty,tz = getElementPosition(target)
	if target ~= player and getDistanceBetweenPoints3D(px,py,pz,tx,ty,tz) > 4 then
		outputChatBox("(( Estas muy lejos para enseñarle tu DNI ))", player, 255, 50, 0)
		return false
	end

    local job = exports.players:getJob(player)
    local dni = 20000000 + tonumber(exports.players:getCharacterID(player))
	local sql = exports.sql:query_assoc_single("SELECT edad, genero, casadocon, horas, DATE_FORMAT(created, '%d/%m/%Y') AS fechaCreacion FROM characters WHERE characterID = " .. exports.players:getCharacterID(player))
    local nameEsposo = (tonumber(sql.casadocon) > 3) and exports.players:getCharacterName(sql.casadocon) or "Nadie"
    local factions = exports.factions:getPlayerFactions(player)

    local factionNames = {}
    if #factions > 0 then
        for _, facID in ipairs(factions) do
            if tonumber(facID) < 100 then
                table.insert(factionNames, exports.factions:getFactionName(facID))
            end
        end
    end
    if #factionNames == 0 then
        factionNames = {"Ninguna"}
    end

    exports.chat:me(player, "le enseña su D.N.I a " .. getPlayerName(target))

    triggerClientEvent(target, "mostrarPanelDNI", target, {
        nombre = getPlayerName(player):gsub("_", " "),
        edad = sql.edad,
        genero = (sql.genero == 1) and "Hombre" or "Mujer",
        estadoCivil =
            tonumber(sql.casadocon) == 0 and "Soltero" or
            tonumber(sql.casadocon) == 1 and "Divorciado" or
            tonumber(sql.casadocon) > 3 and ("Casado con " .. nameEsposo) or
            "N/A",
		fechaCreacion = sql.fechaCreacion or "N/A",
		horasJugadas = tonumber(sql.horas) or 0,
        job = job or "Desempleado",
        facciones = factionNames,
        dni = dni
    })
	return true
end

function mostrarDNI(player, commandName, otherPlayer)
	if not player then return end

	if not otherPlayer then
		outputChatBox("Sintaxis: /dni [id]", player, 255, 255, 255)
		return
	end

	local target = exports.players:getFromName(player, otherPlayer)
	if not target then return end

	showDNI(player, target)
end
addCommandHandler("dni", mostrarDNI)





addEvent("pills:finishHealing", true)
addEventHandler("pills:finishHealing", root, function(finalHealth)
    if isElement(source) then
        -- Vida actual
        local currentHealth = getElementHealth(source)
        local newHealth = currentHealth + 10

        -- Limitar máximo a 100
        if newHealth > 100 then
            newHealth = 100
        end

        -- Establecer nueva vida
        setElementHealth(source, newHealth)

        -- Mensaje de depuración (opcional)
        outputChatBox(
            string.format("💊 Vida: %d → %d", currentHealth, newHealth),
            source, 0, 255, 0
        )

        -- Marcar que ya no está usando las pastillas
        setElementData(source, "using_pills", false)
    end
end)

