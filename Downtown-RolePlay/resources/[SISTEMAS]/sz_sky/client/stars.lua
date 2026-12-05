--[[
	Estrellas 3D con coronastar (particle.txd del pack SkyBoX).
	121 puntos por defecto — densas, additive, Z-buffer (no se ven en interiores/techos).
]]

SzSkyStars = {}

local stars = {}
local drawing = false
local active = false
local frameN = 0
local starShader
local starTex

local function cfg()
	return (CONFIG and CONFIG.stars) or {}
end

local function ensureAssets()
	if starShader and isElement(starShader) and starTex and isElement(starTex) then
		return true
	end
	local path = cfg().texture or "textures/coronastar.png"
	if not starTex or not isElement(starTex) then
		starTex = dxCreateTexture(path, "argb", false, "clamp")
			or dxCreateTexture(path, "dxt3", false, "clamp")
			or dxCreateTexture(path)
	end
	if not starShader or not isElement(starShader) then
		starShader = dxCreateShader("shaders/shader_star.fx", 0, 0, false)
	end
	if starShader and starTex then
		dxSetShaderValue(starShader, "gTex", starTex)
		dxSetShaderValue(starShader, "gBright", 1.15)
	end
	return starShader and isElement(starShader) and starTex and isElement(starTex)
end

local function destroyAssets()
	if starShader and isElement(starShader) then
		destroyElement(starShader)
	end
	starShader = nil
	if starTex and isElement(starTex) then
		destroyElement(starTex)
	end
	starTex = nil
end

local function buildStars()
	stars = {}
	local n = cfg().count or 121
	math.randomseed(12107)
	for i = 1, n do
		local u, v = math.random(), math.random()
		local theta = 2 * math.pi * u
		local phi = math.acos(1 - v * 0.9)
		local x = math.sin(phi) * math.cos(theta)
		local y = math.sin(phi) * math.sin(theta)
		local z = math.cos(phi)
		if z < 0.1 then
			z = 0.1 + math.random() * 0.22
			local len = math.sqrt(x * x + y * y + z * z)
			x, y, z = x / len, y / len, z / len
		end
		stars[i] = {
			x = x, y = y, z = z,
			size = (cfg().minSize or 0.85) + math.random() * ((cfg().maxSize or 2.35) - (cfg().minSize or 0.85)),
			bright = 0.4 + math.random() * 0.6,
			twinkle = math.random() * math.pi * 2,
			speed = 0.5 + math.random() * 1.4,
		}
	end
end

local function onRender()
	if not active or #stars == 0 or not ensureAssets() then
		return
	end

	local skip = cfg().frameSkip or 1
	frameN = frameN + 1
	if frameN % skip ~= 0 then
		return
	end

	if SzSkyOutdoor and not SzSkyOutdoor.canSeeSky() then
		return
	end

	local cx, cy, cz, lx, ly, lz = getCameraMatrix()
	local dx, dy, dz = lx - cx, ly - cy, lz - cz
	local dlen = math.sqrt(dx * dx + dy * dy + dz * dz)
	if dlen < 0.001 or dz < -0.32 then
		return
	end
	dx, dy, dz = dx / dlen, dy / dlen, dz / dlen

	local dist = cfg().distance or 780
	local refDist = cfg().refDist or 70
	local refSize = cfg().refSize or 0.72
	local baseA = cfg().alpha or 230
	local zBoost = 1
	if SzSkyAltitude then
		local z = SzSkyAltitude.playerZ()
		if z > 90 then
			zBoost = math.min(1.35, 1 + (z - 90) * 0.0009)
		end
	end
	local now = getTickCount() / 1000
	local maxDraw = cfg().maxDraw or 72
	local drawn = 0

	for i = 1, #stars do
		if drawn >= maxDraw then
			break
		end
		local s = stars[i]
		local dot = s.x * dx + s.y * dy + s.z * dz
		if dot > 0.16 then
			local wx = cx + s.x * dist
			local wy = cy + s.y * dist
			local wz = cz + s.z * dist
			local tw = 0.62 + 0.38 * math.sin(now * s.speed + s.twinkle)
			local a = math.floor(baseA * s.bright * tw * zBoost * math.min(1, (dot - 0.16) / 0.38))
			if a > 28 then
				local size = refSize * (dist / refDist) * s.size
				local half = size * 0.5
				dxDrawMaterialLine3D(
					wx, wy, wz + half,
					wx, wy, wz - half,
					starShader, size,
					tocolor(255, 250, 240, a),
					cx, cy, cz
				)
				drawn = drawn + 1
			end
		end
	end
end

function SzSkyStars.setActive(on)
	on = on and true or false
	if on == active then
		return
	end
	active = on
	frameN = 0

	if on then
		if #stars == 0 then
			buildStars()
		end
		if not ensureAssets() then
			outputDebugString("[sz_sky] No se pudo cargar coronastar / shader estrellas", 2)
			active = false
			return
		end
		if not drawing then
			addEventHandler("onClientPreRender", root, onRender, false, "low-5")
			drawing = true
		end
	else
		if drawing then
			removeEventHandler("onClientPreRender", root, onRender)
			drawing = false
		end
		destroyAssets()
	end
end

function SzSkyStars.isActive()
	return active
end

function SzSkyStars.stop()
	SzSkyStars.setActive(false)
end

addEventHandler("onClientResourceStop", resourceRoot, function()
	SzSkyStars.stop()
end)
