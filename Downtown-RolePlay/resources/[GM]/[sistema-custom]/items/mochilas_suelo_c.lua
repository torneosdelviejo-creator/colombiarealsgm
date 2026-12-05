-- Recoger mochila del suelo: tecla E (o F) ejecuta /recogermochila, o clic en el modelo
local MOCHILA_RANGE = 2.0

local function isNearMochila()
	local x, y, z = getElementPosition(localPlayer)
	local dim = getElementDimension(localPlayer)
	for _, v in ipairs(getElementsByType("object")) do
		if v and isElement(v) and getElementData(v, "sqlIDmochila") then
			if getElementDimension(v) == dim then
				local ox, oy, oz = getElementPosition(v)
				if getDistanceBetweenPoints3D(x, y, z, ox, oy, oz) <= MOCHILA_RANGE then
					return true
				end
			end
		end
	end
	return false
end

-- E y F recogen mochila cuando hay una cerca
addEventHandler("onClientKey", root, function(key, press)
	if not press then return end
	local keyLower = type(key) == "string" and string.lower(key) or ""
	if (keyLower ~= "e" and keyLower ~= "f") then return end
	if not isNearMochila() then return end
	triggerServerEvent("onRecogerMochila", localPlayer)
end)


addEventHandler("onClientClick", root, function(button, state, absX, absY, worldX, worldY, worldZ, clickedElement)
	if button ~= "left" or state ~= "down" then return end
	if not isCursorShowing() then return end
	local ok, loggedIn = pcall(function()
		local p = exports.players
		return p and p.isLoggedIn and p:isLoggedIn(localPlayer)
	end)
	if not ok or not loggedIn then return end
	if clickedElement and isElement(clickedElement) and getElementType(clickedElement) == "object" then
		if getElementData(clickedElement, "sqlIDmochila") then
			local x, y, z = getElementPosition(localPlayer)
			local ox, oy, oz = getElementPosition(clickedElement)
			if getElementDimension(localPlayer) == getElementDimension(clickedElement)
				and getDistanceBetweenPoints3D(x, y, z, ox, oy, oz) <= MOCHILA_RANGE
			then
				triggerServerEvent("onRecogerMochila", localPlayer)
			end
		end
	end
end)
