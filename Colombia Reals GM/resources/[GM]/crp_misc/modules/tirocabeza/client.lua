local screenW, screenH = guiGetScreenSize()
local headshots = 0
local headshotKillHandled = false

function drawHeadshot(attacker, weapon, bodypart, loss)
	if not attacker then return end


	if bodypart == 9 then
		if headshots == 0 and not (blood1 and blood2) then
			headshots = 1
			blood1 = guiCreateStaticImage(10, (screenW - 386) / 5, 196, 386, "modules/tirocabeza/blood_2.png", false)
			blood2 = guiCreateStaticImage(screenW - 631 - 10, (screenH - 425) / 2, 631, 425, "modules/tirocabeza/blood_1.png", false)
			windowFadeAnim(blood1)
			windowFadeAnim(blood2)
			setTimer(function()
				blood1 = nil
				blood2 = nil
			end, 6000, 1)
		elseif headshots == 1 and not (blood3 and blood4) then
			headshots = 0
			setTimer(function()
				blood3 = nil
				blood4 = nil
			end, 6000, 1)
		end

		local newHealth = math.floor(getElementHealth(source) - (99 - loss))
		if newHealth > 1 then
			setElementHealth(source, newHealth)
		end
	end
end

addEventHandler("onClientPlayerDamage", getLocalPlayer(), drawHeadshot)

function restoreHead()
    setPedHeadless(source, false)
end
addEventHandler("onClientPlayerSpawn", getRootElement(), restoreHead)

addEventHandler("onClientPlayerSpawn", localPlayer, function()
	headshotKillHandled = false
end)

function windowFadeAnim(window)
    guiSetAlpha(window, 0)
    setTimer(fadeWindowIn, 50, 15, window)
    setTimer(fadeWindowOutStart, 5000, 1, window)
    setTimer(destroyBlood, 6000, 1, window)
end

function fadeWindowIn(window)
    if isElement(window) then
        local alpha = guiGetAlpha(window)
        local newalpha = alpha + 0.035
        guiSetAlpha(window, newalpha)
        guiMoveToBack(window)
    end
end

function fadeWindowOutStart(window)
    setTimer(fadeWindowOut, 50, 15, window)
end

function fadeWindowOut(window)
    if isElement(window) then
        local alpha = guiGetAlpha(window)
        local newalpha = alpha - 0.035
        guiSetAlpha(window, newalpha)
    end
end

function destroyBlood(window)
    destroyElement(window)
end

function finalBlow(attacker, weapon, bodypart, loss)
    if not attacker or bodypart ~= 9 then
        return
    end

    if headshotKillHandled then
        return
    end

    if getElementData(localPlayer, "muerto") == true or isPedDead(localPlayer) then
        return
    end

    local theHealth = getElementHealth(localPlayer)
    if (theHealth - 100) > 0 then
        return
    end

    headshotKillHandled = true

    triggerServerEvent("onGameOver", localPlayer, attacker)
end
addEventHandler("onClientPlayerDamage", localPlayer, finalBlow)
