local CFG = CocinaPollo
local jobs = {}
local bottles = {}

local function notify(player, kind, msg)
	if not isElement(player) then
		return
	end
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" then
		triggerClientEvent(player, "crp_notify:push", player, kind or "info", "Cocina", msg, { anchor = "left-center" })
		return
	end
	outputChatBox("[Cocina] " .. tostring(msg), player, 255, 255, 255, true)
end

local function dist3(player, pos)
	if not isElement(player) or type(pos) ~= "table" then
		return 999
	end
	local x, y, z = getElementPosition(player)
	return getDistanceBetweenPoints3D(x, y, z, pos.x, pos.y, pos.z)
end

local function lookRot(from, to)
	return -math.deg(math.atan2(to.x - from.x, to.y - from.y))
end

local function destroyEl(el)
	if isElement(el) then
		pcall(detachElements, el)
		destroyElement(el)
	end
end

local function tableDropPose(t)
	local p = CFG.tablePlate
	local ref = CFG.tables and CFG.tables[1]
	if not t then
		return 0, 0, 0, 0, 0, 0, 0.9
	end
	if not p or not ref then
		return t.x, t.y, t.z + 2.5, 0, 0, t.rot or 0, 0.9
	end
	return t.x + (p.x - ref.x), t.y + (p.y - ref.y), t.z + (p.z - ref.z), p.rx or 0, p.ry or 0, p.rz or t.rot or 0, p.scale or 0.9
end

local function destroyHeld(st, player)
	if st and isElement(st.held) then
		pcall(detachElements, st.held)
		destroyEl(st.held)
	end
	if st then
		st.held = nil
	end
	if isElement(player) then
		setPedAnimation(player)
	end
end

local function unfreezePlayer(player)
	if isElement(player) then
		setElementFrozen(player, false)
		setPedAnimation(player)
	end
end

local function giveKnife(player, st)
	takeWeapon(player, 4)
	local melee = getPedWeapon(player, 1) or 0
	st.prevMelee = (melee ~= 4) and melee or 0
	st.prevMeleeAmmo = getPedTotalAmmo(player, 1) or 0
	giveWeapon(player, 4, 1, true)
	setPedWeaponSlot(player, 1)
	st.gaveKnife = true
end

local function takeKnife(player, st)
	if not isElement(player) then
		return
	end
	takeWeapon(player, 4)
	if st and st.gaveKnife and st.prevMelee and st.prevMelee > 0 and st.prevMelee ~= 4 then
		giveWeapon(player, st.prevMelee, math.max(1, st.prevMeleeAmmo or 1), false)
	end
	if st then
		st.gaveKnife = false
		st.prevMelee = nil
		st.prevMeleeAmmo = nil
	end
end

function CocinaPollo_getBottles()
	return bottles
end

function CocinaPollo_isBusy()
	return session ~= nil
end

local npcPed, pickupMarker, ovenMarker
local tableMarkers = {}
local session = nil
local waitingDuo = nil
local decoPlates = {}

local function wipePublicJobMarkers()
	destroyEl(pickupMarker)
	pickupMarker = nil
	destroyEl(ovenMarker)
	ovenMarker = nil
	for i = 1, #tableMarkers do
		destroyEl(tableMarkers[i])
	end
	tableMarkers = {}
	for _, m in ipairs(getElementsByType("marker", resourceRoot)) do
		local kind = getElementData(m, "crp_cocina_pollo:kind")
		if kind == "oven" or kind == "pickup" or kind == "table" or kind == "start" then
			destroyEl(m)
		end
	end
end

function CocinaPollo_refreshStartMarker()
	return npcPed
end

local function spawnNpc()
	destroyEl(npcPed)
	local n = CFG.npc
	npcPed = createPed(n.skin or 59, n.x, n.y, n.z)
	if npcPed then
		setElementRotation(npcPed, 0, 0, n.rot or 0)
		setElementFrozen(npcPed, true)
		setElementData(npcPed, "crp_cocina_pollo:kind", "npc", true)
	end
	return npcPed
end

local function clearDeco()
	for i = 1, #decoPlates do
		destroyEl(decoPlates[i])
	end
	decoPlates = {}
end

local function addDecoPlate()
	local p = CFG.pickup
	local n = #decoPlates
	local obj = createObject(
		CFG.objects.cooked,
		p.x + n * 0.34,
		p.y,
		p.z - 2.5,
		0, 0, p.rot or 0
	)
	if obj then
		setElementCollisionsEnabled(obj, false)
		setObjectScale(obj, 0.85)
		decoPlates[#decoPlates + 1] = obj
	end
end

local function popDecoPlate()
	local obj = decoPlates[#decoPlates]
	decoPlates[#decoPlates] = nil
	destroyEl(obj)
end

local function hudFor(player)
	if not session or not isElement(player) then
		return
	end
	triggerClientEvent(player, "crp_cocina_pollo:hud", resourceRoot, {
		cooked = session.cooked or 0,
		cookNeed = CFG.cookNeed or 6,
		delivered = session.delivered[player] or 0,
		deliverNeed = CFG.deliverNeed or 6,
		stock = session.stock or 0,
		targetTable = session.targetTable,
		role = session.roles[player],
		phase = session.phase,
		mode = session.mode,
	})
end

local function formatPay(n)
	n = math.floor(tonumber(n) or 0)
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	return s
end

local function inJobFaction(player)
	if not isElement(player) then
		return false
	end
	local fid = tonumber(CFG.factionId) or 71
	local ok, res = pcall(function()
		return exports.factions:isPlayerInFaction(player, fid)
	end)
	return ok and res == true
end

local function payPlayer(player, amount)
	if not isElement(player) then
		return
	end
	local pay = tonumber(amount) or tonumber(CFG.pagoSolo) or tonumber(CFG.pago) or 20000000
	pcall(function()
		exports.players:giveMoney(player, pay)
	end)
	pcall(function()
		if exports.uniformes and exports.uniformes.addExp then
			exports.uniformes:addExp(player, math.random(CFG.exp[1], CFG.exp[2]))
		end
	end)
	notify(player, "success", "Turno terminado. +$" .. formatPay(pay))
end

local function pickTargetTable()
	if not session then
		return
	end
	local list = CFG.tables or {}
	if #list < 1 then
		session.targetTable = nil
		return
	end
	local last = session.targetTable
	local idx = math.random(1, #list)
	if #list > 1 then
		local n = 0
		while idx == last and n < 10 do
			idx = math.random(1, #list)
			n = n + 1
		end
	end
	session.targetTable = idx
end

local startCookRound
local clearJob
local function endSession()
	if not session then
		return
	end
	local members = { session.cook, session.delivery }
	clearDeco()
	session = nil
	for i = 1, #members do
		local p = members[i]
		if isElement(p) and jobs[p] then
			clearJob(p, true)
		end
	end
end

local function tryFinishPay()
	if not session then
		return
	end
	local needD = CFG.deliverNeed or 6
	if session.mode == "solo" then
		local p = session.cook
		if (session.delivered[p] or 0) >= needD then
			payPlayer(p, CFG.pagoSolo or CFG.pago)
			endSession()
		end
		return
	end
	local cookDone = (session.cooked or 0) >= (CFG.cookNeed or 6)
	local a = session.cook
	local b = session.delivery
	local bOk = b and (session.delivered[b] or 0) >= needD
	if cookDone and bOk then
		payPlayer(a, CFG.pagoDuo)
		if b ~= a then
			payPlayer(b, CFG.pagoDuo)
		end
		endSession()
	end
end

function CocinaPollo_refreshOvenMarker()
	wipePublicJobMarkers()
end

function CocinaPollo_spawnBottles()
	for i = 1, #bottles do
		destroyEl(bottles[i])
	end
	bottles = {}
	local models = { CFG.objects.bottleA, CFG.objects.bottleB }
	for i, pos in ipairs(CFG.bottles) do
		local obj = createObject(
			models[i] or CFG.objects.bottleA,
			pos.x, pos.y, pos.z,
			pos.rx or 0, pos.ry or 0, pos.rz or pos.rot or 0
		)
		if obj then
			setElementCollisionsEnabled(obj, false)
			setObjectScale(obj, pos.scale or 0.85)
			bottles[i] = obj
		end
	end
	return bottles
end

local function hideBottle(index)
	destroyEl(bottles[index])
	bottles[index] = nil
end

local function killOvenTimer(st)
	if st and st.ovenTimer and isTimer(st.ovenTimer) then
		killTimer(st.ovenTimer)
	end
	if st then
		st.ovenTimer = nil
	end
end

local function spawnChickenObj(st)
	if not st then
		return
	end
	destroyEl(st.chicken)
	local ch = createObject(
		CFG.objects.chicken,
		CFG.chicken.x, CFG.chicken.y, CFG.chicken.z,
		CFG.chicken.rx or 0, CFG.chicken.ry or 0, CFG.chicken.rz or 0
	)
	if ch then
		setElementCollisionsEnabled(ch, false)
		setObjectScale(ch, CFG.chicken.scale or 1.05)
	end
	st.chicken = ch
	return ch
end

local function hideChicken(st)
	if st then
		destroyEl(st.chicken)
		st.chicken = nil
	end
end

local function playCarryAnim(player)
	if isElement(player) then
		setPedAnimation(player, "CARRY", "crry_prtial", 0, true, true, false, true)
	end
end

local function attachHeldTray(player, st)
	destroyHeld(st, player)
	local held = createObject(CFG.objects.cooked, 0, 0, 0)
	if held then
		setElementCollisionsEnabled(held, false)
		setObjectScale(held, CFG.drop.scale or 0.9)
		local h = CFG.held
		attachElements(held, player, h.x, h.y, h.z, h.rx or 0, h.ry or 0, h.rz or 0)
		st.held = held
	end
	playCarryAnim(player)
	return held
end

local function playOvenAction(player)
	if not isElement(player) then
		return
	end
	unfreezePlayer(player)
	setPedAnimation(player, "BAR", "Barserve_bottle", 2200, false, false, false, false)
	triggerClientEvent(player, "crp_cocina_pollo:playOven", resourceRoot)
end

clearJob = function(player, keepPay)
	local st = jobs[player]
	if not st then
		return
	end
	killOvenTimer(st)
	takeKnife(player, st)
	destroyEl(st.chicken)
	destroyHeld(st, player)
	destroyEl(st.dropped)
	if isElement(player) then
		unfreezePlayer(player)
		triggerClientEvent(player, "crp_cocina_pollo:ovenStop", resourceRoot)
		triggerClientEvent(player, "crp_cocina_pollo:hud", resourceRoot, false)
	end
	jobs[player] = nil
	CocinaPollo_spawnBottles()
	if isElement(player) then
		triggerClientEvent(player, "crp_cocina_pollo:stop", resourceRoot, keepPay == true)
	end
end

startCookRound = function(player)
	if not isElement(player) or not session then
		return
	end
	CocinaPollo_spawnBottles()
	destroyEl(jobs[player] and jobs[player].chicken)
	local st = jobs[player] or {}
	takeKnife(player, st)
	destroyHeld(st, player)
	st.step = "goto_chop"
	st.sauce = 0
	st.freeze = false
	jobs[player] = st
	spawnChickenObj(st)
	unfreezePlayer(player)
	hudFor(player)
	triggerClientEvent(player, "crp_cocina_pollo:setStep", resourceRoot, "goto_chop")
	notify(player, "info", "Pedido " .. ((session.cooked or 0) + 1) .. "/" .. (CFG.cookNeed or 6) .. ". Ve a la mesa y pica el pollo.")
end

local function enterDeliver(player)
	if not isElement(player) or not session then
		return
	end
	local st = jobs[player] or {}
	st.step = "deliver"
	st.freeze = false
	jobs[player] = st
	unfreezePlayer(player)
	session.phase = "deliver"
	session.targetTable = nil
	hudFor(player)
	triggerClientEvent(player, "crp_cocina_pollo:setStep", resourceRoot, "deliver")
	notify(player, "info", "Reparte los pollos. Recoge el plato y llévalo a la mesa marcada.")
end

local function beginSession(mode, cook, delivery)
	session = {
		mode = mode,
		cook = cook,
		delivery = delivery or cook,
		cooked = 0,
		stock = 0,
		delivered = {},
		roles = {},
		phase = "cook",
	}
	session.delivered[cook] = 0
	session.roles[cook] = "cook"
	if delivery and delivery ~= cook then
		session.delivered[delivery] = 0
		session.roles[delivery] = "delivery"
		jobs[delivery] = { step = "deliver", freeze = false }
		hudFor(delivery)
		triggerClientEvent(delivery, "crp_cocina_pollo:setStep", resourceRoot, "deliver")
		notify(delivery, "info", "Recoge los platos cuando el cocinero los deje y reparte " .. (CFG.deliverNeed or 6) .. ".")
	end
	startCookRound(cook)
end

addEventHandler("onResourceStart", resourceRoot, function()
	wipePublicJobMarkers()
	spawnNpc()
	CocinaPollo_spawnBottles()
end)

addEventHandler("onPlayerQuit", root, function()
	if waitingDuo == source then
		waitingDuo = nil
	end
	if session and (session.cook == source or session.delivery == source) then
		local other = session.cook == source and session.delivery or session.cook
		notify(other, "error", "Tu pareja se fue. El turno se canceló.")
		endSession()
		return
	end
	clearJob(source)
end)

addEvent("crp_cocina_pollo:requestLayout", true)
addEventHandler("crp_cocina_pollo:requestLayout", resourceRoot, function()
	if client then
		triggerClientEvent(client, "crp_cocina_pollo:applyLayout", resourceRoot, CocinaPollo.pack())
	end
end)

addEvent("crp_cocina_pollo:requestPanel", true)
addEventHandler("crp_cocina_pollo:requestPanel", resourceRoot, function()
	local player = client
	if not isElement(player) then
		return
	end
	if dist3(player, CFG.npc) > (CFG.rangeNpc or 3) then
		return
	end
	if jobs[player] or (session and (session.cook == player or session.delivery == player)) then
		triggerClientEvent(player, "crp_cocina_pollo:openPanel", resourceRoot, true)
		return
	end
	if not inJobFaction(player) then
		notify(player, "error", "Solo miembros de " .. (CFG.factionName or "Frisby Company") .. " pueden usar este trabajo.")
		return
	end
	triggerClientEvent(player, "crp_cocina_pollo:openPanel", resourceRoot, true)
end)

addEvent("crp_cocina_pollo:chooseMode", true)
addEventHandler("crp_cocina_pollo:chooseMode", resourceRoot, function(mode)
	local player = client
	if not isElement(player) then
		return
	end
	if dist3(player, CFG.npc) > (CFG.rangeNpc or 3) then
		return
	end
	if not inJobFaction(player) then
		notify(player, "error", "Solo miembros de " .. (CFG.factionName or "Frisby Company") .. " pueden usar este trabajo.")
		return
	end
	if jobs[player] or (session and (session.cook == player or session.delivery == player)) then
		notify(player, "warning", "Ya estás trabajando en la cocina.")
		return
	end
	mode = tostring(mode or "solo")
	if mode == "solo" then
		if session then
			notify(player, "error", "La cocina está ocupada.")
			return
		end
		if waitingDuo == player then
			waitingDuo = nil
		end
		beginSession("solo", player, player)
		return
	end
	if session then
		notify(player, "error", "La cocina está ocupada.")
		return
	end
	if waitingDuo and isElement(waitingDuo) and waitingDuo ~= player then
		local cook = waitingDuo
		if not inJobFaction(cook) then
			waitingDuo = nil
			notify(player, "error", "Tu pareja ya no está en " .. (CFG.factionName or "Frisby Company") .. ".")
			return
		end
		waitingDuo = nil
		beginSession("duo", cook, player)
		notify(cook, "success", "Pareja lista. Tú cocinas.")
		return
	end
	waitingDuo = player
	notify(player, "info", "Esperando pareja. El otro debe clickear al NPC y elegir En pareja.")
end)

addEvent("crp_cocina_pollo:requestStart", true)
addEventHandler("crp_cocina_pollo:requestStart", resourceRoot, function()
end)

addEvent("crp_cocina_pollo:arriveChop", true)
addEventHandler("crp_cocina_pollo:arriveChop", resourceRoot, function()
	local player = client
	local st = jobs[player]
	if not st or st.step ~= "goto_chop" then
		return
	end
	if dist3(player, CFG.chicken) > (CFG.rangeStart or 2.2) and dist3(player, CFG.chopStand) > (CFG.rangeStart or 2.2) then
		return
	end
	st.step = "chop"
	st.freeze = true
	setElementInterior(player, 0)
	setElementDimension(player, 0)
	setElementPosition(player, CFG.chopStand.x, CFG.chopStand.y, CFG.chopStand.z)
	setElementRotation(player, 0, 0, CFG.chopStand.rot or 181.21949768066)
	setElementFrozen(player, true)
	giveKnife(player, st)
	hudFor(player)
	triggerClientEvent(player, "crp_cocina_pollo:beginChop", resourceRoot)
	notify(player, "info", "Saca el mouse y pica el pollo.")
end)

addEvent("crp_cocina_pollo:chopDone", true)
addEventHandler("crp_cocina_pollo:chopDone", resourceRoot, function()
	local player = client
	local st = jobs[player]
	if not st or st.step ~= "chop" then
		return
	end
	st.step = "oven_in"
	takeKnife(player, st)
	unfreezePlayer(player)
	st.freeze = false
	triggerClientEvent(player, "crp_cocina_pollo:setStep", resourceRoot, "oven_in")
	notify(player, "success", "Lleva el pollo al horno y pulsa E.")
end)

addEvent("crp_cocina_pollo:ovenPut", true)
addEventHandler("crp_cocina_pollo:ovenPut", resourceRoot, function()
	local player = client
	local st = jobs[player]
	if not st or st.step ~= "oven_in" then
		return
	end
	if dist3(player, CFG.oven) > CFG.rangeOven then
		return
	end
	playOvenAction(player)
	hideChicken(st)
	st.freeze = false
	triggerClientEvent(player, "crp_cocina_pollo:ovenSteam", resourceRoot, true)
	setTimer(function(p)
		if isElement(p) then
			unfreezePlayer(p)
		end
		if not isElement(p) or not jobs[p] or jobs[p].step ~= "oven_in" then
			return
		end
		local s = jobs[p]
		s.freeze = false
		s.step = "oven_wait"
		local ms = tonumber(CFG.ovenMs) or 20000
		killOvenTimer(s)
		s.ovenTimer = setTimer(function(pl)
			if not isElement(pl) or not jobs[pl] or jobs[pl].step ~= "oven_wait" then
				return
			end
			jobs[pl].step = "oven_out"
			triggerClientEvent(pl, "crp_cocina_pollo:ovenReady", resourceRoot)
			triggerClientEvent(pl, "crp_cocina_pollo:setStep", resourceRoot, "oven_out")
			notify(pl, "success", "El pollo ya está listo. Sácalo del horno con E.")
		end, ms, 1, p)
		triggerClientEvent(p, "crp_cocina_pollo:setStep", resourceRoot, "oven_wait")
		triggerClientEvent(p, "crp_cocina_pollo:ovenCook", resourceRoot, ms)
		notify(p, "info", "El pollo está en el horno.")
	end, 2200, 1, player)
end)

addEvent("crp_cocina_pollo:ovenTake", true)
addEventHandler("crp_cocina_pollo:ovenTake", resourceRoot, function()
	local player = client
	local st = jobs[player]
	if not st or st.step ~= "oven_out" then
		return
	end
	if dist3(player, CFG.oven) > CFG.rangeOven then
		return
	end
	playOvenAction(player)
	st.freeze = false
	setTimer(function(p)
		if isElement(p) then
			unfreezePlayer(p)
		end
		if not isElement(p) or not jobs[p] or jobs[p].step ~= "oven_out" then
			return
		end
		local s = jobs[p]
		spawnChickenObj(s)
		s.freeze = false
		s.step = "sauce1"
		triggerClientEvent(p, "crp_cocina_pollo:ovenSteam", resourceRoot, false)
		triggerClientEvent(p, "crp_cocina_pollo:setStep", resourceRoot, "sauce1")
		notify(p, "success", "Ahora agarra la primera salsa con E.")
	end, 2200, 1, player)
end)

addEvent("crp_cocina_pollo:grabBottle", true)
addEventHandler("crp_cocina_pollo:grabBottle", resourceRoot, function(index)
	local player = client
	local st = jobs[player]
	index = tonumber(index) or 0
	if not st then
		return
	end
	if st.step == "sauce1" and index ~= 1 then
		notify(player, "warning", "Primero la salsa 1.")
		return
	end
	if st.step == "sauce2" and index ~= 2 then
		notify(player, "warning", "Ahora la salsa 2.")
		return
	end
	if st.step ~= "sauce1" and st.step ~= "sauce2" then
		return
	end
	local pos = CFG.bottles[index]
	if not pos or dist3(player, pos) > CFG.rangeBottle then
		return
	end

	hideBottle(index)
	st.holdingBottle = index
	st.step = (index == 1) and "pour1" or "pour2"
	setElementFrozen(player, false)
	st.freeze = false
	triggerClientEvent(player, "crp_cocina_pollo:setStep", resourceRoot, st.step, index)
	notify(player, "info", "Llévala al pollo y pulsa E para echarla.")
end)

addEvent("crp_cocina_pollo:pourBottle", true)
addEventHandler("crp_cocina_pollo:pourBottle", resourceRoot, function()
	local player = client
	local st = jobs[player]
	if not st or (st.step ~= "pour1" and st.step ~= "pour2") then
		return
	end
	if dist3(player, CFG.chicken) > CFG.rangePour then
		return
	end

	local rot = CFG.chopStand.rot or 181.21949768066
	setElementRotation(player, 0, 0, rot)
	setElementFrozen(player, true)
	st.freeze = true
	setPedAnimation(player, "PARK", "Tai_Chi_Loop", 2000, true, false, false, false)
	triggerClientEvent(player, "crp_cocina_pollo:playSauce", resourceRoot)

	setTimer(function(p)
		if not isElement(p) or not jobs[p] then
			return
		end
		local s = jobs[p]
		setPedAnimation(p)
		if s.step == "pour1" then
			s.step = "sauce2"
			s.holdingBottle = nil
			setElementFrozen(p, false)
			s.freeze = false
			triggerClientEvent(p, "crp_cocina_pollo:setStep", resourceRoot, "sauce2")
			notify(p, "success", "Ahora la segunda salsa, con E.")
		else
			s.step = "carry"
			s.holdingBottle = nil
			if isElement(s.chicken) then
				destroyElement(s.chicken)
				s.chicken = nil
			end
			attachHeldTray(p, s)
			s.freeze = false
			setElementFrozen(p, false)
			playCarryAnim(p)
			triggerClientEvent(p, "crp_cocina_pollo:prepared", resourceRoot)
			notify(p, "success", "Lleva el plato al mostrador y pulsa E.")
		end
	end, 2200, 1, player)
end)

addEvent("crp_cocina_pollo:dropChicken", true)
addEventHandler("crp_cocina_pollo:dropChicken", resourceRoot, function()
	local player = client
	local st = jobs[player]
	if not st or st.step ~= "carry" or not session then
		return
	end
	if dist3(player, CFG.pickup) > (CFG.rangePickup or 1.7) then
		return
	end
	destroyHeld(st, player)
	session.cooked = (session.cooked or 0) + 1
	session.stock = (session.stock or 0) + 1
	addDecoPlate()
	hudFor(session.cook)
	if session.delivery then
		hudFor(session.delivery)
	end
	local need = CFG.cookNeed or 6
	if session.cooked < need then
		startCookRound(player)
		notify(player, "success", "Pedido " .. session.cooked .. "/" .. need)
		return
	end
	notify(player, "success", "Los " .. need .. " pedidos están listos.")
	enterDeliver(player)
	tryFinishPay()
end)

addEvent("crp_cocina_pollo:pickPlate", true)
addEventHandler("crp_cocina_pollo:pickPlate", resourceRoot, function()
	local player = client
	local st = jobs[player]
	if not session or not st then
		return
	end
	if st.step ~= "deliver" then
		return
	end
	if st.held then
		return
	end
	if dist3(player, CFG.pickup) > (CFG.rangePickup or 1.7) then
		return
	end
	if (session.stock or 0) < 1 then
		notify(player, "warning", "Aún no hay platos. Espera al cocinero.")
		return
	end
	session.stock = session.stock - 1
	popDecoPlate()
	attachHeldTray(player, st)
	st.step = "deliver_hold"
	pickTargetTable()
	hudFor(session.cook)
	if session.delivery then
		hudFor(session.delivery)
	end
	hudFor(player)
	triggerClientEvent(player, "crp_cocina_pollo:setStep", resourceRoot, "deliver_hold")
	notify(player, "info", "Llévalo a la mesa marcada y pulsa E.")
end)

addEvent("crp_cocina_pollo:dropTable", true)
addEventHandler("crp_cocina_pollo:dropTable", resourceRoot, function(index)
	local player = client
	local st = jobs[player]
	index = tonumber(index) or 0
	if not session or not st or st.step ~= "deliver_hold" then
		return
	end
	if index ~= session.targetTable then
		return
	end
	local t = CFG.tables[index]
	if not t or dist3(player, t) > (CFG.rangeTable or 1.55) then
		return
	end
	destroyHeld(st, player)
	local dx, dy, dz, rx, ry, rz, sc = tableDropPose(t)
	local dropped = createObject(CFG.objects.cooked, dx, dy, dz, rx, ry, rz)
	if dropped then
		setElementCollisionsEnabled(dropped, false)
		setObjectScale(dropped, sc or 0.9)
		setTimer(destroyEl, 18000, 1, dropped)
	end
	session.delivered[player] = (session.delivered[player] or 0) + 1
	st.step = "deliver"
	session.targetTable = nil
	hudFor(player)
	if session.cook then
		hudFor(session.cook)
	end
	if session.delivery then
		hudFor(session.delivery)
	end
	triggerClientEvent(player, "crp_cocina_pollo:setStep", resourceRoot, "deliver")
	notify(player, "success", "Entrega " .. session.delivered[player] .. "/" .. (CFG.deliverNeed or 6))
	tryFinishPay()
end)

addEvent("crp_cocina_pollo:cancel", true)
addEventHandler("crp_cocina_pollo:cancel", resourceRoot, function()
	local player = client
	if not isElement(player) then
		return
	end
	if waitingDuo == player then
		waitingDuo = nil
		notify(player, "info", "Cancelaste la espera.")
		return
	end
	if session and (session.cook == player or session.delivery == player) then
		local other = session.cook == player and session.delivery or session.cook
		if isElement(other) and other ~= player then
			notify(other, "error", "Tu pareja renunció. El turno se canceló.")
		end
		notify(player, "info", "Renunciaste al trabajo.")
		endSession()
		return
	end
	clearJob(player)
end)
