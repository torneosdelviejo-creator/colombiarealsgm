--
-- Sombras dinámicas de peds (proyectadas al suelo según el sol).
-- Requiere MTA 1.6+ con setDynamicPedShadowsEnabled.

pedShadowsEnabled = false
pedShadowsApiAvailable = type(setDynamicPedShadowsEnabled) == "function"

function isPedShadowsApiAvailable()
	return pedShadowsApiAvailable
end

function enablePedShadows(silent)
	if pedShadowsEnabled then return true end
	if not pedShadowsApiAvailable then
		if not silent then
			outputChatBox("[Gráficos] Sombras de personaje requieren MTA 1.6 o superior.", 255, 120, 80)
		end
		return false
	end

	if not setDynamicPedShadowsEnabled(true) then
		if not silent then
			outputChatBox("[Gráficos] No se pudieron activar las sombras de personaje. Revisa Ajustes > Vídeo > Sombras dinámicas.", 255, 120, 80)
		end
		return false
	end

	pedShadowsEnabled = true
	return true
end

function disablePedShadows(silent)
	if pedShadowsApiAvailable then
		setDynamicPedShadowsEnabled(false)
	end
	pedShadowsEnabled = false
	return true
end

function resetPedShadowsToClientDefault()
	if type(resetDynamicPedShadows) == "function" then
		resetDynamicPedShadows()
	elseif pedShadowsApiAvailable then
		setDynamicPedShadowsEnabled(false)
	end
	pedShadowsEnabled = false
end

local function pedShadowOverrideBlocked()
	return getElementData(localPlayer, "staff.invisible") == true
		or getElementData(localPlayer, "freecam.enabled") == true
end

local function reapplyPedShadowsFromPrefs()
	if pedShadowOverrideBlocked() then return end
	if pedShadowsEnabled then
		enablePedShadows(true)
	else
		disablePedShadows(true)
	end
end

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName ~= "staff.invisible" and dataName ~= "freecam.enabled" then return end
	setTimer(reapplyPedShadowsFromPrefs, 150, 1)
end)

local PED_SHADOW_WATCH = { setskin2 = true, freecam = true, ["admin comandos"] = true }
addEventHandler("onClientResourceStart", root, function(startedRes)
	local name = startedRes and getResourceName(startedRes)
	if name and PED_SHADOW_WATCH[string.lower(name)] then
		setTimer(reapplyPedShadowsFromPrefs, 300, 1)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	resetPedShadowsToClientDefault()
end)
