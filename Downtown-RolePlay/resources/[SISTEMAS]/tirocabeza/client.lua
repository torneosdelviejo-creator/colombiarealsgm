--[[
	Cliente tiro a la cabeza.

	- Efecto de sangre al recibir disparo en bodypart 9
	- El golpe es letal: cancela el daño nativo y pide muerte RP al server
	  (mismo flujo que la GM: onSufrirAtaque → muerto)
]]

local function inStormDim()
	local res = getResourceFromName("crp_tormenta")
	if not res or getResourceState(res) ~= "running" then
		return false
	end
	local rootEl = getResourceRootElement(res)
	if getElementData(rootEl, "crp_tormenta:on") ~= true then
		return false
	end
	return getElementDimension(localPlayer) == (tonumber(getElementData(rootEl, "crp_tormenta:dim")) or 77)
end

local screenW, screenH = guiGetScreenSize()
local headshots = 0
local headshotKillHandled = false
local blood1, blood2

local function destroyBlood(window)
	if isElement(window) then
		destroyElement(window)
	end
end

local function fadeWindowOut(window)
	if isElement(window) then
		guiSetAlpha(window, math.max(0, guiGetAlpha(window) - 0.035))
	end
end

local function fadeWindowOutStart(window)
	if isElement(window) then
		setTimer(fadeWindowOut, 50, 15, window)
	end
end

local function fadeWindowIn(window)
	if isElement(window) then
		guiSetAlpha(window, math.min(1, guiGetAlpha(window) + 0.035))
		guiMoveToBack(window)
	end
end

local function windowFadeAnim(window)
	if not isElement(window) then
		return
	end
	guiSetAlpha(window, 0)
	setTimer(fadeWindowIn, 50, 15, window)
	setTimer(fadeWindowOutStart, 5000, 1, window)
	setTimer(destroyBlood, 6000, 1, window)
end

local function drawBloodFx()
	if headshots == 0 and not (isElement(blood1) and isElement(blood2)) then
		headshots = 1
		blood1 = guiCreateStaticImage(10, (screenW - 386) / 5, 196, 386, "blood_2.png", false)
		blood2 = guiCreateStaticImage(screenW - 631 - 10, (screenH - 425) / 2, 631, 425, "blood_1.png", false)
		windowFadeAnim(blood1)
		windowFadeAnim(blood2)
		setTimer(function()
			blood1, blood2 = nil, nil
		end, 6000, 1)
	else
		headshots = 0
	end
end

local function alreadyDead()
	return getElementData(localPlayer, "muerto") == true
		or isPedDead(localPlayer)
end

local function reportKill(attacker, weapon)
	if headshotKillHandled then
		return
	end
	if alreadyDead() then
		return
	end
	if getElementData(localPlayer, "account:gmduty") == true then
		return
	end
	if getElementData(localPlayer, "jugando") or getElementData(localPlayer, "inPaintball") then
		return
	end
	if inStormDim() then
		return
	end

	headshotKillHandled = true
	triggerServerEvent("onGameOver", localPlayer, attacker, weapon)
end

function drawHeadshot(attacker, weapon, bodypart, loss)
	if bodypart ~= 9 then
		return
	end
	if alreadyDead() or getElementData(localPlayer, "account:gmduty") == true then
		cancelEvent()
		return
	end
	if getElementData(localPlayer, "jugando") or getElementData(localPlayer, "inPaintball") then
		return
	end
	if inStormDim() then
		drawBloodFx()
		cancelEvent()
		return
	end

	-- Letal con vida normal (<= 100). No esperar al FX por si el PNG falla.
	local health = getElementHealth(localPlayer)
	if health <= 100 then
		cancelEvent()
		reportKill(attacker, weapon)
		drawBloodFx()
		return
	end

	drawBloodFx()
	loss = tonumber(loss) or 0
	local newHealth = math.floor(health - (99 - loss))
	if newHealth <= 1 then
		cancelEvent()
		reportKill(attacker, weapon)
		return
	end
	setElementHealth(localPlayer, newHealth)
end
addEventHandler("onClientPlayerDamage", localPlayer, drawHeadshot)

-- Respaldo: sin cabeza y sin "muerto" → forzar reporte
setTimer(function()
	if headshotKillHandled then
		return
	end
	if not isPedHeadless(localPlayer) then
		return
	end
	if alreadyDead() then
		return
	end
	reportKill(nil, 0)
end, 350, 0)

addEventHandler("onClientPlayerSpawn", root, function()
	if source == localPlayer then
		headshotKillHandled = false
		headshots = 0
	end
	setPedHeadless(source, false)
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName == "muerto" then
		if getElementData(localPlayer, "muerto") ~= true then
			headshotKillHandled = false
			setPedHeadless(localPlayer, false)
		end
	end
end)
