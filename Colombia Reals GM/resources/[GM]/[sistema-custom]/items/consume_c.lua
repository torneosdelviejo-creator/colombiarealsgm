--[[ Sonido 3D al comer / tomar. Se oye alrededor del jugador. ]]

addEvent("items:consumeFX", true)
addEventHandler("items:consumeFX", root, function(kind)
	if not isElement(source) then
		return
	end
	local x, y, z = getElementPosition(source)
	local px, py, pz = getElementPosition(localPlayer)
	if getElementInterior(source) ~= getElementInterior(localPlayer) then
		return
	end
	if getElementDimension(source) ~= getElementDimension(localPlayer) then
		return
	end
	if getDistanceBetweenPoints3D(x, y, z, px, py, pz) > 22 then
		return
	end

	kind = tostring(kind or "food")
	if kind == "drink" then
		pcall(playSFX3D, "genrl", 52, 4, x, y, z, false)
	else
		pcall(playSFX3D, "genrl", 52, 3, x, y, z, false)
	end

	local file = (kind == "drink") and "sounds/drink.wav" or "sounds/eat.wav"
	if fileExists(file) then
		local snd = playSound3D(file, x, y, z, false)
		if snd then
			setSoundMaxDistance(snd, 18)
			setSoundMinDistance(snd, 1.2)
			setSoundVolume(snd, 0.9)
			attachElements(snd, source)
		end
	end
end)
