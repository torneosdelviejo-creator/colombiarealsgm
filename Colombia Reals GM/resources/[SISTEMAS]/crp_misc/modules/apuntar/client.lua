-- Apuntar: zoom de UZI con modelo invisible. Nunca deja el arma/modelo default en la mano.

local AIM_WEAPON = 28
local UZI_MODEL = 352
local TEX_HIDE = { "micro_uzi", "9mm", "tec9", "gunuzi", "uzi" }

local hideShader = nil
local invisTxd, invisDff = nil, nil
local uziReplaced = false
local pointing = {}
local pointingCount = 0
local aimSeq = 0
local mouseHeld = false
local watchTimer = nil

local function loadInvisibleFiles()
	invisTxd = engineLoadTXD("modules/apuntar/files/invisible.txd", true)
	invisDff = engineLoadDFF("modules/apuntar/files/invisible.dff", UZI_MODEL)
	return invisTxd and invisDff
end

local function applyInvisibleUzi()
	if uziReplaced or not invisTxd or not invisDff then
		return
	end
	engineImportTXD(invisTxd, UZI_MODEL)
	engineReplaceModel(invisDff, UZI_MODEL, true)
	uziReplaced = true
end

local function restoreGtaUzi()
	if not uziReplaced then
		return
	end
	engineRestoreModel(UZI_MODEL)
	uziReplaced = false
end

local function localDummyOut()
	if getElementData(localPlayer, "apuntar:dedo") then
		return false
	end
	if getElementData(localPlayer, "apuntar:tempUzi") then
		return false
	end
	return (getPedWeapon(localPlayer) or 0) ~= AIM_WEAPON
end

local function refreshUziModel()
	local keepHidden = pointingCount > 0
		or getElementData(localPlayer, "apuntar:dedo")
		or getElementData(localPlayer, "apuntar:tempUzi")
	if keepHidden then
		applyInvisibleUzi()
	elseif localDummyOut() then
		restoreGtaUzi()
	else
		applyInvisibleUzi()
	end
end

local function hideTextures(player, on)
	if not hideShader or not isElement(player) then
		return
	end
	for i = 1, #TEX_HIDE do
		if on then
			engineApplyShaderToWorldTexture(hideShader, TEX_HIDE[i], player, false)
		else
			engineRemoveShaderFromWorldTexture(hideShader, TEX_HIDE[i], player)
		end
	end
end

local function setLocalFistHud(on)
	if on then
		toggleControl("fire", false)
		toggleControl("action", false)
		toggleControl("next_weapon", false)
		toggleControl("previous_weapon", false)
		setPedControlState("fire", false)
		setPedControlState("aim_weapon", true)
	else
		setPedControlState("aim_weapon", false)
		setPedControlState("fire", false)
		toggleControl("fire", true)
		toggleControl("action", true)
		toggleControl("next_weapon", true)
		toggleControl("previous_weapon", true)
	end
end

local function setPlayerPointing(player, on)
	if on then
		if not pointing[player] then
			pointing[player] = true
			pointingCount = pointingCount + 1
			hideTextures(player, true)
		end
	else
		if pointing[player] then
			pointing[player] = nil
			pointingCount = math.max(0, pointingCount - 1)
			hideTextures(player, false)
		end
	end
	refreshUziModel()
end

local function requestStop()
	triggerServerEvent("removerApontar", localPlayer, aimSeq)
end

local function requestStart()
	toggleControl("fire", false)
	setPedControlState("fire", false)
	aimSeq = aimSeq + 1
	triggerServerEvent("addApontar", localPlayer, aimSeq)
end

local function puedeApuntarLocal()
	if getPedOccupiedVehicle(localPlayer) then return false end
	if isPedDucked(localPlayer) then return false end
	if isPedDead(localPlayer) then return false end
	if getElementData(localPlayer, "apuntar:dedo") then return false end
	if getElementData(localPlayer, "apuntar:tempUzi") then return false end
	if (getPedWeapon(localPlayer) or 0) > 0 then return false end
	return true
end

bindKey("mouse2", "down", function()
	mouseHeld = true
	if not puedeApuntarLocal() then
		return
	end
	requestStart()
end)

bindKey("mouse2", "up", function()
	mouseHeld = false
	requestStop()
end)

local function watchdog()
	local pointingNow = getElementData(localPlayer, "apuntar:dedo") and true or false
	local dummy = getElementData(localPlayer, "apuntar:tempUzi") and true or false
	local held = getKeyState("mouse2")
	mouseHeld = held and true or false

	if pointingNow then
		toggleControl("fire", false)
		toggleControl("action", false)
		if getPedControlState("fire") then
			setPedControlState("fire", false)
		end
		if not getPedControlState("aim_weapon") then
			setPedControlState("aim_weapon", true)
		end
	end
	if pointingNow and not held then
		requestStop()
	end
	if dummy and not pointingNow then
		requestStop()
	end
	if dummy and (getPedWeapon(localPlayer) or 0) == AIM_WEAPON and not pointingNow then
		requestStop()
	end
	refreshUziModel()
end

addEventHandler("onClientElementDataChange", root, function(dataName)
	if getElementType(source) ~= "player" then
		return
	end
	if dataName ~= "apuntar:dedo" and dataName ~= "apuntar:tempUzi" then
		return
	end

	if dataName == "apuntar:dedo" then
		local on = getElementData(source, "apuntar:dedo") and true or false
		setPlayerPointing(source, on)
		if source == localPlayer then
			setLocalFistHud(on)
			if on then
				if not getKeyState("mouse2") then
					requestStop()
				else
					setTimer(function()
						if getElementData(localPlayer, "apuntar:dedo") then
							setPedControlState("aim_weapon", true)
						end
					end, 50, 1)
				end
			end
		end
	end
	refreshUziModel()
end)

addEventHandler("onClientElementStreamIn", root, function()
	if getElementType(source) == "player" and getElementData(source, "apuntar:dedo") then
		setPlayerPointing(source, true)
	end
end)

addEventHandler("onClientElementStreamOut", root, function()
	if pointing[source] then
		setPlayerPointing(source, false)
	end
end)

addEventHandler("onClientPlayerQuit", root, function()
	setPlayerPointing(source, false)
end)

addEventHandler("onClientPlayerVehicleEnter", localPlayer, function()
	mouseHeld = false
	requestStop()
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
	mouseHeld = false
	requestStop()
end)

addEventHandler("onClientPreRender", root, function()
	if not getElementData(localPlayer, "apuntar:dedo") and not getElementData(localPlayer, "apuntar:tempUzi") then
		return
	end
	toggleControl("fire", false)
	toggleControl("action", false)
	if getPedControlState("fire") then
		setPedControlState("fire", false)
	end
end)

bindKey("mouse1", "down", function()
	if getElementData(localPlayer, "apuntar:dedo") or getElementData(localPlayer, "apuntar:tempUzi") then
		toggleControl("fire", false)
		setPedControlState("fire", false)
	end
end)

bindKey("mouse1", "up", function()
	if getElementData(localPlayer, "apuntar:dedo") or getElementData(localPlayer, "apuntar:tempUzi") then
		setPedControlState("fire", false)
	end
end)

addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function(_, current)
	if not getElementData(localPlayer, "apuntar:dedo") then
		return
	end
	if current == AIM_WEAPON then
		setPedControlState("aim_weapon", true)
		toggleControl("fire", false)
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	hideShader = dxCreateShader("modules/apuntar/invisible.fx")
	loadInvisibleFiles()
	for _, player in ipairs(getElementsByType("player", root, true)) do
		if getElementData(player, "apuntar:dedo") then
			setPlayerPointing(player, true)
			if player == localPlayer then
				setLocalFistHud(true)
			end
		end
	end
	if watchTimer and isTimer(watchTimer) then
		killTimer(watchTimer)
	end
	watchTimer = setTimer(watchdog, 80, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if watchTimer and isTimer(watchTimer) then
		killTimer(watchTimer)
	end
	watchTimer = nil
	requestStop()
	setLocalFistHud(false)
	pointing = {}
	pointingCount = 0
	restoreGtaUzi()
	if isElement(hideShader) then
		destroyElement(hideShader)
	end
	hideShader = nil
	invisTxd, invisDff = nil, nil
end)
