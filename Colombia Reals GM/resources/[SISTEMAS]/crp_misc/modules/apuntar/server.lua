local AIM_WEAPON = 28
local SMG_SLOT = 4

local apuntando = {}
local savedSmg = {}
local lastSeq = {}

local function smgSlot()
	return getSlotFromWeapon(AIM_WEAPON) or SMG_SLOT
end

local function stripAimWeapon(player)
	if not isElement(player) then
		return
	end
	local slot = smgSlot()
	for _ = 1, 8 do
		local current = getPedWeapon(player) or 0
		local inSlot = getPedWeapon(player, slot) or 0
		if current ~= AIM_WEAPON and inSlot ~= AIM_WEAPON then
			break
		end
		takeWeapon(player, AIM_WEAPON)
		local ammo = getPedTotalAmmo(player, slot) or 0
		if ammo > 0 and (getPedWeapon(player, slot) or 0) == AIM_WEAPON then
			takeWeapon(player, AIM_WEAPON, ammo)
		end
	end
	if (getPedWeapon(player) or 0) == AIM_WEAPON then
		setPedWeaponSlot(player, 0)
	end
end

local function snapshotSmg(player)
	local slot = smgSlot()
	local id = getPedWeapon(player, slot) or 0
	return {
		handSlot = getPedWeaponSlot(player) or 0,
		id = id,
		ammo = getPedTotalAmmo(player, slot) or 0,
	}
end

local function restoreHands(player)
	local snap = savedSmg[player]
	savedSmg[player] = nil
	if not isElement(player) then
		return
	end

	stripAimWeapon(player)

	if snap and snap.id and snap.id > 0 then
		giveWeapon(player, snap.id, math.max(1, tonumber(snap.ammo) or 1), false)
	end

	local wantSlot = (snap and snap.handSlot) or 0
	if not snap or not snap.id or snap.id <= 0 or wantSlot == 0 then
		setPedWeaponSlot(player, 0)
	else
		setPedWeaponSlot(player, wantSlot)
	end
end

local function unlockControls(player)
	if not isElement(player) then
		return
	end
	toggleControl(player, "fire", true)
	toggleControl(player, "action", true)
	toggleControl(player, "next_weapon", true)
	toggleControl(player, "previous_weapon", true)
end

local function lockControls(player)
	toggleControl(player, "fire", false)
	toggleControl(player, "action", false)
	toggleControl(player, "next_weapon", false)
	toggleControl(player, "previous_weapon", false)
end

local function detenerApuntar(player)
	local had = apuntando[player] or savedSmg[player]
		or (isElement(player) and (getElementData(player, "apuntar:tempUzi") or getElementData(player, "apuntar:dedo")))
	if not had then
		return
	end

	apuntando[player] = nil
	if isElement(player) then
		local muerto = isPedDead(player)
		if muerto then
			setElementData(player, "apuntar:borrarUzi", true, false)
		end
		removeElementData(player, "apuntar:dedo")
		removeElementData(player, "apuntar:tempUzi")
		unlockControls(player)
		if muerto then
			savedSmg[player] = nil
		else
			removeElementData(player, "apuntar:snapId")
			removeElementData(player, "apuntar:snapAmmo")
			removeElementData(player, "apuntar:borrarUzi")
			restoreHands(player)
		end
	else
		savedSmg[player] = nil
	end
end

local function puedeApuntar(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if isPedDead(player) then
		return false
	end
	if getPedOccupiedVehicle(player) then
		return false
	end
	if isPedDucked(player) then
		return false
	end
	if apuntando[player] or getElementData(player, "apuntar:dedo") then
		return false
	end
	if (getPedWeapon(player) or 0) > 0 then
		return false
	end
	return true
end

local function iniciarApuntar(player, seq)
	seq = tonumber(seq) or 0
	local prev = lastSeq[player] or 0
	if seq <= prev then
		return
	end
	if not puedeApuntar(player) then
		return
	end

	lastSeq[player] = seq
	savedSmg[player] = snapshotSmg(player)
	local snap = savedSmg[player]
	if snap.id and snap.id > 0 then
		takeWeapon(player, snap.id)
	end

	apuntando[player] = seq
	setElementData(player, "apuntar:snapId", snap.id or 0, false)
	setElementData(player, "apuntar:snapAmmo", snap.ammo or 0, false)
	setElementData(player, "apuntar:tempUzi", true, true)
	setElementData(player, "apuntar:dedo", true, true)
	lockControls(player)

	giveWeapon(player, AIM_WEAPON, 1, true)
	setWeaponAmmo(player, AIM_WEAPON, 1, 0)
	setPedWeaponSlot(player, smgSlot())
	toggleControl(player, "fire", false)
	toggleControl(player, "action", false)
end

addEvent("addApontar", true)
addEventHandler("addApontar", root, function(seq)
	iniciarApuntar(client, seq)
end)

addEvent("removerApontar", true)
addEventHandler("removerApontar", root, function(seq)
	seq = tonumber(seq) or 0
	local prev = lastSeq[client] or 0
	if seq < prev then
		return
	end
	lastSeq[client] = math.max(prev, seq)
	if not apuntando[client] and not savedSmg[client]
		and not getElementData(client, "apuntar:tempUzi")
		and not getElementData(client, "apuntar:dedo") then
		return
	end
	detenerApuntar(client)
end)

local function clearPlayer(player)
	lastSeq[player] = nil
	detenerApuntar(player)
end

addEventHandler("onPlayerQuit", root, function()
	apuntando[source] = nil
	savedSmg[source] = nil
	lastSeq[source] = nil
end)

addEventHandler("onPlayerWasted", root, clearPlayer, true, "high")
addEventHandler("onPlayerVehicleEnter", root, clearPlayer)

addEventHandler("onPlayerSpawn", root, function()
	local player = source
	if getElementData(player, "apuntar:borrarUzi") or getElementData(player, "apuntar:tempUzi") then
		local snapId = tonumber(getElementData(player, "apuntar:snapId")) or 0
		local snapAmmo = tonumber(getElementData(player, "apuntar:snapAmmo")) or 0
		if snapId == AIM_WEAPON and snapAmmo > 0 and getElementData(player, "apuntar:snapHecho") ~= true then
			setElementData(player, "apuntar:snapHecho", true, false)
			local items = getResourceFromName("items")
			if items and getResourceState(items) == "running" then
				exports.items:give(player, 29, AIM_WEAPON, "Arma " .. AIM_WEAPON, snapAmmo)
			end
		end
		takeWeapon(player, AIM_WEAPON)
		setPedWeaponSlot(player, 0)
	end
	removeElementData(player, "apuntar:borrarUzi")
	removeElementData(player, "apuntar:snapId")
	removeElementData(player, "apuntar:snapAmmo")
	removeElementData(player, "apuntar:snapHecho")
	removeElementData(player, "apuntar:dedo")
	removeElementData(player, "apuntar:tempUzi")
	savedSmg[player] = nil
	apuntando[player] = nil
end)

addEventHandler("onPlayerWeaponFire", root, function(weapon)
	if weapon == AIM_WEAPON and (apuntando[source] or getElementData(source, "apuntar:tempUzi") or getElementData(source, "apuntar:dedo") or getElementData(source, "apuntar:borrarUzi")) then
		cancelEvent()
		setWeaponAmmo(source, AIM_WEAPON, 1, 0)
		toggleControl(source, "fire", false)
		return
	end
	if apuntando[source] or getElementData(source, "apuntar:dedo") then
		cancelEvent()
	end
end)

addEventHandler("onPlayerDamage", root, function(attacker, weapon)
	if weapon ~= AIM_WEAPON or not isElement(attacker) then
		return
	end
	if getElementData(attacker, "apuntar:tempUzi") or getElementData(attacker, "apuntar:dedo") or apuntando[attacker] then
		cancelEvent()
	end
end)

setTimer(function()
	for _, player in ipairs(getElementsByType("player")) do
		local dummy = getElementData(player, "apuntar:tempUzi")
		local pointing = getElementData(player, "apuntar:dedo")
		if dummy and not pointing then
			detenerApuntar(player)
		elseif pointing and not apuntando[player] then
			detenerApuntar(player)
		elseif (not pointing) and (getPedWeapon(player) or 0) == AIM_WEAPON and dummy then
			detenerApuntar(player)
		end
	end
end, 200, 0)
