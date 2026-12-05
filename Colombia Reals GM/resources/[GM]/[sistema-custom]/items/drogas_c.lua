local localPlayer = getLocalPlayer()
local drugMessages = { "¡Que te follen tio!", "Tio, ¡Estas volando!", "Eh tio, ¿Quieres mas drogas?", "¡Gilipolllas!", "Tio, ¿Estas bien?, pareces un poco restrasado", "¡Es impresentable ver a tipos como tú!", "¿Que haces tio?, ¡Estas loco!", "¡Voy a llamar a la policia!" }
 
function doRandomMessage()
	local x, y, z = getElementPosition(localPlayer)
	local speaker = nil
	for _, value in ipairs(getElementsByType("player")) do
		if value ~= localPlayer then
			local px, py, pz = getElementPosition(value)
			if getDistanceBetweenPoints3D(x, y, z, px, py, pz) < 15 then
				speaker = value
				break
			end
		end
	end
	local charname
	if speaker then
		charname = string.gsub(tostring(getPlayerName(speaker)), "_", " ")
	else
		local phantoms = { "Un desconocido", "Alguien", "Una voz", "Un payaso" }
		charname = phantoms[math.random(1, #phantoms)]
	end
	outputChatBox("[Inglés] " .. charname .. " dice: " .. drugMessages[math.random(1, #drugMessages)], 255, 255, 255)
end

local colorTrip = {
	active = false,
	kind = nil,
	timers = {},
	peds = {},
	savedStamina = nil,
	sound = nil,
}

local function killTimerSafe(t)
	if t and isTimer(t) then
		killTimer(t)
	end
end

local function clearColorTripTimers()
	for _, t in pairs(colorTrip.timers) do
		killTimerSafe(t)
	end
	colorTrip.timers = {}
end

local function destroyTripPeds()
	for _, ped in pairs(colorTrip.peds) do
		if isElement(ped) then
			destroyElement(ped)
		end
	end
	colorTrip.peds = {}
end

local function spawnTripClown()
	if not colorTrip.active or #colorTrip.peds >= 8 then
		return
	end
	local x, y, z = getElementPosition(localPlayer)
	local ang = math.random() * math.pi * 2
	local dist = math.random(12, 34)
	local ped = createPed(264, x + math.cos(ang) * dist, y + math.sin(ang) * dist, z)
	if not isElement(ped) then
		return
	end
	setElementInterior(ped, getElementInterior(localPlayer))
	setElementDimension(ped, getElementDimension(localPlayer))
	colorTrip.peds[#colorTrip.peds + 1] = ped
	setTimer(function()
		if isElement(ped) then
			givePedWeapon(ped, 31, 80, true)
			setPedControlState(ped, "fire", true)
		end
	end, 1800, 1)
end

local function stopColorTrip()
	if not colorTrip.active then
		return
	end
	colorTrip.active = false
	clearColorTripTimers()
	destroyTripPeds()
	if colorTrip.sound and isElement(colorTrip.sound) then
		stopSound(colorTrip.sound)
	end
	colorTrip.sound = nil
	if colorTrip.savedStamina then
		setPedStat(localPlayer, 22, colorTrip.savedStamina)
	end
	colorTrip.savedStamina = nil
	setGameSpeed(1)
	setBlurLevel(0)
	if DrugFX and colorTrip.kind then
		DrugFX.stop(colorTrip.kind)
	end
	resetSkyGradient()
	drug3effect = false
	drug4effect = false
	colorTrip.kind = nil
end

local function startColorTrip(kind)
	if colorTrip.active then
		stopColorTrip()
	end
	colorTrip.active = true
	colorTrip.kind = kind
	colorTrip.savedStamina = getPedStat(localPlayer, 22) or 0
	setPedStat(localPlayer, 22, 1000)
	setGameSpeed(1.16)
	setBlurLevel(10)
	if DrugFX then
		DrugFX.start(kind, 60000)
	end
	colorTrip.timers.voices = setTimer(function()
		if colorTrip.active then
			doRandomMessage()
		end
	end, 4500, 0)
	doRandomMessage()
	colorTrip.timers.clowns = setTimer(spawnTripClown, 4000, 0)
	spawnTripClown()
	colorTrip.timers.endAt = setTimer(stopColorTrip, 60000, 1)
	drug3effect = (kind == "marihuana")
	drug4effect = (kind == "seta")
	outputChatBox("Efecto activo 1 minuto: corres más rápido. El cielo y las alucinaciones van con la dosis.", 80, 220, 140)
end

drug1effect = false
drug1timer = nil
local drug1PulseTimer = nil
local drug1SpeedTimer = nil
local drug1WearTimer = nil

function doDrug1Effect()
		if drug1effect then
			resetDrug1Effect()
		end

		drug1effect = true
		weather = getWeather()
		if DrugFX then DrugFX.start("extasis") end
		drug1timer = setTimer(resetDrug1Effect, 180000, 1)
		soundDrug1 = playSound("https://dl.dropbox.com/s/l5nb41i6wh506iq/Martin%20Jensen%20-%20S%C3%AD.mp3?dl=0", false)

		setGameSpeed(1.18)
		setBlurLevel(22)

		drug1PulseTimer = setTimer(function()
			if not drug1effect then return end
			if math.random(1, 100) <= 50 then
				setBlurLevel(18)
			else
				setBlurLevel(8)
			end
		end, 900, 0)


		drug1SpeedTimer = setTimer(function()
			if not drug1effect then return end
			if math.random(1, 100) <= 60 then
				setGameSpeed(1.28)
			else
				setGameSpeed(0.9)
			end
		end, 1400, 0)

		drug1WearTimer = setTimer(function()
			if not isElement(localPlayer) or not drug1effect then return end
			local hp = getElementHealth(localPlayer)
			if hp > 14 then
				setElementHealth(localPlayer, hp - 3)
			end
		end, 7000, 0)

		outputChatBox("Efecto fuerte activo durante 3 minutos. Corres peligro de muerte.", 255, 60, 60)
end

addEvent ("droga.extasis", true)
addEventHandler("droga.extasis", getRootElement(), doDrug1Effect)

function resetDrug1Effect()
	if not drug1effect then return end
	drug1effect = false
	if drug1timer and isTimer(drug1timer) then killTimer(drug1timer) end
	if drug1PulseTimer and isTimer(drug1PulseTimer) then killTimer(drug1PulseTimer) end
	if drug1SpeedTimer and isTimer(drug1SpeedTimer) then killTimer(drug1SpeedTimer) end
	if drug1WearTimer and isTimer(drug1WearTimer) then killTimer(drug1WearTimer) end
	if soundDrug1 and isElement(soundDrug1) then
		stopSound(soundDrug1)
	end
	setGameSpeed(1)
	setBlurLevel(0)
	if DrugFX then DrugFX.stop("extasis") end
	resetSkyGradient()
	setTimer(setWeather, 100, 1, weather)
	if isElement(localPlayer) then
		setElementHealth(localPlayer, getElementHealth(localPlayer) - 10)
	end
end

drug2effect = false
drug2timer = nil
local methPulseTimer = nil
local methWearTimer = nil

function doDrug2Effect()
		if drug2effect then
			resetDrug2Effect()
		end

		drug2effect = true
		if DrugFX then DrugFX.start("metanfetamina") end
		drug2timer = setTimer(resetDrug2Effect, 240000, 1)

		soundDrug2 = playSound("https://dl.dropbox.com/s/wg0qpe2c59rqply/System%20Of%20A%20Down%20-%20Chop%20Suey%21.mp3?dl=0", false)
		setGameSpeed(1.22)
		setGravity(0.0048)
		setBlurLevel(20)
		setElementHealth(localPlayer, getElementHealth(localPlayer) - 8)

		methPulseTimer = setTimer(function()
			if not drug2effect then return end
			if math.random(1, 100) <= 50 then
				setBlurLevel(28)
			else
				setBlurLevel(10)
			end
		end, 650, 0)

		methWearTimer = setTimer(function()
			if not isElement(localPlayer) or not drug2effect then return end
			local hp = getElementHealth(localPlayer)
			if hp > 15 then
				setElementHealth(localPlayer, hp - 2)
			end
		end, 12000, 0)

		outputChatBox("Metanfetamina activa: 4 minutos de efecto fuerte.", 255, 0, 0)
end
addEvent ("droga.metanfetamina", true)
addEventHandler("droga.metanfetamina", getRootElement(), doDrug2Effect)

function resetDrug2Effect()
	if not drug2effect then return end
	drug2effect = false
	killTimerSafe(color1)
	killTimerSafe(color2)
	killTimerSafe(drug2timer)
	killTimerSafe(methPulseTimer)
	killTimerSafe(methWearTimer)
	if soundDrug2 and isElement(soundDrug2) then
		stopSound(soundDrug2)
	end
	if DrugFX then DrugFX.stop("metanfetamina") end
	resetSkyGradient()
	setGameSpeed(1)
	setGravity(0.008)
	setBlurLevel(0)
	setElementHealth(getLocalPlayer(), getElementHealth(getLocalPlayer())-20)
	triggerServerEvent("items:adjustCansancio", getLocalPlayer(), -70)
end

drug3effect = false
drug3timer = nil
function doDrug3Effect()
	startColorTrip("marihuana")
	colorTrip.sound = playSound("https://dl.dropbox.com/s/6dvl7akrw0yiz1m/Ziggy%20Marley%20Video-%20Love%20is%20My%20Religion.mp3?dl=0", false)
end
addEvent("droga.marihuana", true)
addEventHandler("droga.marihuana", getRootElement(), doDrug3Effect)

function resetDrug3Effect()
	stopColorTrip()
end

drug4effect = false
drug4timer = nil
function doDrug4Effect()
	startColorTrip("seta")
	colorTrip.sound = playSound("https://dl.dropbox.com/s/6b3hlyc8tjwf8ce/Circus%20Theme%20music.mp3?dl=0")
end
addEvent("droga.seta", true)
addEventHandler("droga.seta", getRootElement(), doDrug4Effect)

function resetDrug4Effect()
	stopColorTrip()
end

local rayaTimer = nil
addEvent("droga.raya", true)
addEventHandler("droga.raya", root, function()
	if rayaTimer and isTimer(rayaTimer) then
		killTimer(rayaTimer)
	end
	if DrugFX then DrugFX.start("raya", 90000) end
	setGameSpeed(1.10)
	setBlurLevel(6)
	rayaTimer = setTimer(function()
		setGameSpeed(1)
		setBlurLevel(0)
		if DrugFX then DrugFX.stop("raya") end
	end, 90000, 1)
end)

addEventHandler("onClientRestore", root, function()
	if drug1effect or drug2effect or colorTrip.active or (DrugFX and DrugFX.isActive()) then
		return
	end
	setBlurLevel(0)
	resetSkyGradient()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	stopColorTrip()
end)