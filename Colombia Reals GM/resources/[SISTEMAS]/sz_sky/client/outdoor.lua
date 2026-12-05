--[[
	Oclusion DX: no apaga el cielo entero.
	Por defecto no usa objects (arboles) como muro — solo edificios/vehiculos/peds.
]]

SzSkyOutdoor = {}

function SzSkyOutdoor.canSeeSky()
	if not localPlayer or not isElement(localPlayer) then
		return false
	end
	return getElementInterior(localPlayer) == 0
end

--- clearPath: true = cielo libre
--- includeObjects: true = arboles/props tambien tapan (default false: bosque no borra todo)
function SzSkyOutdoor.isSkyPointClear(cx, cy, cz, wx, wy, wz, includeObjects)
	local dx, dy, dz = wx - cx, wy - cy, wz - cz
	local len = math.sqrt(dx * dx + dy * dy + dz * dz)
	if len < 1 then
		return true
	end
	dx, dy, dz = dx / len, dy / len, dz / len

	local sx = cx + dx * 0.4
	local sy = cy + dy * 0.4
	local sz = cz + dz * 0.4
	local checkObj = includeObjects and true or false

	local function clearTo(dist)
		return isLineOfSightClear(
			sx, sy, sz,
			cx + dx * dist, cy + dy * dist, cz + dz * dist,
			true,       -- buildings / montañas
			true,       -- vehicles
			true,       -- peds / cuerpo
			checkObj,   -- objects / arboles (off = se ven entre follaje en HUD)
			false,
			false,
			false,
			nil
		)
	end

	if not clearTo(30) then
		return false
	end
	if not clearTo(150) then
		return false
	end
	if not clearTo(500) then
		return false
	end
	return true
end
