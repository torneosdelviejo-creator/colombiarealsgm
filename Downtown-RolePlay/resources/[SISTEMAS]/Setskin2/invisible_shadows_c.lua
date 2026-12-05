--[[
Sombras del ped con alpha 0 (invisible / freecam): MTA suele seguir dibujando la sombra dinámica.
Se fuerza ocultación mientras el jugador local tenga staff.invisible o freecam.enabled.
]]

local localPlayer = getLocalPlayer()

local function pedShadowNeedsHidden()
	return isElement(localPlayer)
		and (
			getElementData(localPlayer, "staff.invisible") == true
			or getElementData(localPlayer, "freecam.enabled") == true
		)
end

local function syncLocalPedShadows()
	if type(setDynamicPedShadowsEnabled) ~= "function" then
		return
	end
	if pedShadowNeedsHidden() then
		setDynamicPedShadowsEnabled(false)
	elseif type(resetDynamicPedShadows) == "function" then
		resetDynamicPedShadows()
	else
		setDynamicPedShadowsEnabled(true)
	end
end

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName ~= "staff.invisible" and dataName ~= "freecam.enabled" then
		return
	end
	syncLocalPedShadows()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	syncLocalPedShadows()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if type(resetDynamicPedShadows) ~= "function" then
		return
	end
	-- Solo restauramos si ningún modo sigue ocultando sombras (evitar pisar freecam).
	if pedShadowNeedsHidden() then
		return
	end
	resetDynamicPedShadows()
end)
