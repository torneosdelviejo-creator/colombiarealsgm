--
-- c_reflections.lua
--
-- Reflejos de vehiculos basados en Car Paint Reflect de Ren712/AngerMAN.
--
-- El reflejo es real: se captura la pantalla y se proyecta sobre la chapa y
-- los cristales, asi que los coches reflejan lo que tienen alrededor.
--
-- Integrado con el resto del recurso:
--   * Mismo interruptor que el SSAO (panel /antilag y prefs guardadas).
--   * Se aplica solo a las texturas de vehiculo, nunca con "*", para no
--     pisar otros shaders.
--   * La intensidad sigue la hora del dia y la lluvia, de modo que de noche
--     no queda un coche brillando como si fuera mediodia.
--
-- Orden por frame, que es lo que hace que encaje con el SSAO:
--   1. se dibuja el mundo (los coches reflejan la captura del frame anterior)
--   2. onClientHUDRender -> SSAO y FXAA se aplican encima, coches incluidos
--   3. justo despues, en el mismo pipeline, se captura la pantalla
--
-- Capturar ahi y no en onClientPreRender es lo que hace que el reflejo lleve
-- ya la oclusion del SSAO y, sobre todo, que NO lleve el HUD ni el chat
-- pegados en la chapa.
--

reflectionsEnabled = false
bReflectAllValid = false

local paintShader, glassShader, shatterShader
local noiseTexture, reflectSource
local envTimer = nil

--[[
	Ajustes. renderDistance es lo que mas pesa con el servidor lleno: el
	motor deja de dibujar el shader mas alla de esa distancia.
]]
REFLECT_LOOK = {
	renderDistance = 60,
	normal = 1,
	bumpSize = 0.7,
	bumpIntensity = 0.25,

	-- Intensidad base de dia: { chapa, cristales }
	envIntensityPaint = 0.40,
	envIntensityGlass = 0.50,

	brightpassPaint = 2.5,
	brightpassGlass = 2.0,
	brightAddPaint = 0.10,
	brightAddGlass = 0.10,
	brightMulPaint = 1.0,
	brightMulGlass = 1.0,
}

-- Resolucion de la captura del reflejo. Fija a proposito: no crece con la
-- resolucion del jugador, asi que el coste es el mismo para todos.
local CAPTURE_W, CAPTURE_H = 800, 600

local UV_MUL = { 1.5, 1.5 }
local UV_MOV = { 0, 0 }

local ENV_MS = 2000

--[[
	Texturas de carroceria de los vehiculos que no usan vehiclegrunge256.
]]
local BODY_TEXTURES = {
	"predator92body128", "monsterb92body256a", "monstera92body256a", "andromeda92wing", "fcr90092body128",
	"hotknifebody128b", "hotknifebody128a", "rcbaron92texpage64", "rcgoblin92texpage128", "rcraider92texpage128",
	"rctiger92body128", "rhino92texpage256", "petrotr92interior128", "artict1logos", "rumpo92adverts256", "dash92interior128",
	"coach92interior128", "combinetexpage128", "hotdog92body256",
	"raindance92body128", "cargobob92body256", "andromeda92body", "at400_92_256", "nevada92body256",
	"polmavbody128a", "sparrow92body128", "hunterbody8bit256a", "seasparrow92floats64",
	"dodo92body8bit256", "cropdustbody256", "beagle256", "hydrabody256", "rustler92body256",
	"shamalbody256", "skimmer92body128", "stunt256", "maverick92body128", "leviathnbody8bit256",
	-- paintjobs / bodies tipicos de mods del servidor
	"jester1body256", "jester2body256", "jester3body256",
	"sultan1body", "sultan2body256", "sultan3body256",
	"elegy1body256", "elegy2body256", "elegy3body256", "remapelegybody128",
	"flash1body256", "flash2body256", "flash3body256",
	"savanna92body256a", "savanna92body256b", "savanna92body256c",
	"slamvan8bit2561", "slamvan8bit2562", "slamvan8bit2563",
}

-- Wildcards SOLO de carroceria (NUNCA "*": eso pisa ruedas/luces/interior)
local PAINT_WILDCARDS = {
	"vehiclegrunge256",
	"?emap*",
	"*body*",
	"*grunge*",
	"*remap*",
	"*paint*",
}

local scannedModels = {}

local function isLikelyGlass(texName)
	local n = texName:lower()
	return n == "vehiclegeneric256"
		or n:find("glass", 1, true)
		or n:find("window", 1, true)
		or n:find("windscreen", 1, true)
		or n:find("windshield", 1, true)
		or n:find("shatter", 1, true)
end

local function isLikelyNonPaint(texName)
	local n = texName:lower()
	if isLikelyGlass(n) then
		return true
	end
	local skip = {
		"light", "lamp", "wheel", "tyre", "tire", "rim",
		"interior", "dash", "steer", "seat", "plate",
		"exhaust", "engine", "disc", "brake", "shadow", "lod",
	}
	for i = 1, #skip do
		if n:find(skip[i], 1, true) then
			return true
		end
	end
	return false
end

local function applyDiscoveredModelTextures(modelId)
	modelId = tonumber(modelId)
	if not modelId or scannedModels[modelId] or not paintShader then
		return
	end
	scannedModels[modelId] = true

	local names = engineGetModelTextureNames(tostring(modelId))
	if type(names) ~= "table" then
		return
	end

	for _, texName in ipairs(names) do
		if type(texName) == "string" and texName ~= "" and not isLikelyNonPaint(texName) then
			-- Solo nombres concretos descubiertos (sin "*")
			engineApplyShaderToWorldTexture(paintShader, texName)
		elseif type(texName) == "string" and isLikelyGlass(texName) then
			if texName:lower():find("shatter", 1, true) then
				if shatterShader then
					engineApplyShaderToWorldTexture(shatterShader, texName)
				end
			elseif glassShader then
				engineApplyShaderToWorldTexture(glassShader, texName)
			end
		end
	end
end

local function scanAllStreamedVehicles()
	for _, veh in ipairs(getElementsByType("vehicle", root, true)) do
		applyDiscoveredModelTextures(getElementModel(veh))
	end
end

----------------------------------------------------------------
-- Captura de pantalla para el reflejo.
-- La llama c_pipeline.lua al final del post-proceso.
----------------------------------------------------------------
function captureReflectionFrame()
	if not reflectionsEnabled then
		return
	end
	if reflectSource and isElement(reflectSource) then
		dxUpdateScreenSource(reflectSource)
	end
end

----------------------------------------------------------------
-- Adaptacion a la hora y a la lluvia
----------------------------------------------------------------
--[[
	Devuelve 0 de noche cerrada y 1 a mediodia, con transiciones suaves
	al amanecer y al anochecer. Es la misma idea que el ciclo del servidor:
	a partir de las 20:00 el reflejo se va apagando con la luz.
]]
local function dayFactor()
	local hour, minute = getTime()
	local t = (hour or 12) + (minute or 0) / 60

	if t >= 8 and t <= 18 then
		return 1
	elseif t > 18 and t < 21 then
		return 1 - (t - 18) / 3
	elseif t > 5 and t < 8 then
		return (t - 5) / 3
	end
	return 0
end

local function updateEnvironment()
	if not reflectionsEnabled then
		return
	end

	local L = REFLECT_LOOK
	local day = dayFactor()
	local rain = math.min(1, getRainLevel() or 0)

	-- De noche baja a un 35%, y la lluvia lo sube porque la chapa mojada
	-- refleja mas
	local scale = (0.35 + 0.65 * day) * (1 + rain * 0.55)

	local paintEnv = L.envIntensityPaint * scale
	local glassEnv = L.envIntensityGlass * scale

	if paintShader and isElement(paintShader) then
		dxSetShaderValue(paintShader, "envIntensity", paintEnv)
	end
	if glassShader and isElement(glassShader) then
		dxSetShaderValue(glassShader, "envIntensity", glassEnv)
	end
	if shatterShader and isElement(shatterShader) then
		dxSetShaderValue(shatterShader, "envIntensity", glassEnv)
	end
end

----------------------------------------------------------------
-- Configuracion comun de los tres shaders
----------------------------------------------------------------
local function setupShader(shader, envIntensity, power, add, mul)
	local L = REFLECT_LOOK
	dxSetShaderValue(shader, "sRandomTexture", noiseTexture)
	dxSetShaderValue(shader, "sReflectionTexture", reflectSource)
	dxSetShaderValue(shader, "sNorFac", L.normal)
	dxSetShaderValue(shader, "uvMul", UV_MUL[1], UV_MUL[2])
	dxSetShaderValue(shader, "uvMov", UV_MOV[1], UV_MOV[2])
	dxSetShaderValue(shader, "bumpSize", L.bumpSize)
	dxSetShaderValue(shader, "envIntensity", envIntensity)
	dxSetShaderValue(shader, "sPower", power)
	dxSetShaderValue(shader, "sAdd", add)
	dxSetShaderValue(shader, "sMul", mul)
end

----------------------------------------------------------------
-- enableReflections
----------------------------------------------------------------
function enableReflections()
	if reflectionsEnabled then
		return true
	end

	local psVersion = tonumber(dxGetStatus().VideoCardPSVersion) or 0
	if psVersion < 3 then
		outputDebugString("[sz_shaders] Reflejos requieren Shader Model 3", 1)
		return false
	end

	local L = REFLECT_LOOK
	local dist = L.renderDistance

	paintShader = dxCreateShader("fx/car_paint.fx", 5, dist, false, "vehicle")
	glassShader = dxCreateShader("fx/car_glass.fx", 2, dist, false, "vehicle")
	shatterShader = dxCreateShader("fx/car_shatt.fx", 2, dist, false, "vehicle")

	if not (paintShader and glassShader and shatterShader) then
		outputDebugString("[sz_shaders] No se pudieron crear los shaders de reflejo", 1)
		disableReflections()
		return false
	end

	reflectSource = dxCreateScreenSource(CAPTURE_W, CAPTURE_H)
	noiseTexture = dxCreateTexture("images/smallnoise3d.dds")

	if not reflectSource then
		outputDebugString("[sz_shaders] No se pudo crear el screen source de reflejo", 1)
		disableReflections()
		return false
	end

	setupShader(paintShader, L.envIntensityPaint, L.brightpassPaint, L.brightAddPaint, L.brightMulPaint)
	dxSetShaderValue(paintShader, "bumpIntensity", L.bumpIntensity)

	setupShader(glassShader, L.envIntensityGlass, L.brightpassGlass, L.brightAddGlass, L.brightMulGlass)

	setupShader(shatterShader, L.envIntensityGlass, L.brightpassGlass, L.brightAddGlass, L.brightMulGlass)
	dxSetShaderValue(shatterShader, "isShatter", true)

	scannedModels = {}

	-- Chapa: vanilla + wildcards de carroceria (sin "*")
	for _, pattern in ipairs(PAINT_WILDCARDS) do
		engineApplyShaderToWorldTexture(paintShader, pattern)
	end
	for _, name in ipairs(BODY_TEXTURES) do
		engineApplyShaderToWorldTexture(paintShader, name)
	end

	engineApplyShaderToWorldTexture(glassShader, "vehiclegeneric256")
	engineApplyShaderToWorldTexture(shatterShader, "vehicleshatter128")

	-- Descubrir texturas concretas de mods ya streameados
	scanAllStreamedVehicles()

	reflectionsEnabled = true
	bReflectAllValid = true

	updateEnvironment()
	envTimer = setTimer(updateEnvironment, ENV_MS, 0)

	if type(updatePostProcessPipeline) == "function" then
		updatePostProcessPipeline()
	end

	return true
end

----------------------------------------------------------------
-- disableReflections
----------------------------------------------------------------
function disableReflections()
	if envTimer and isTimer(envTimer) then
		killTimer(envTimer)
	end
	envTimer = nil

	-- Lista explicita: con ipairs un nil intermedio cortaria la limpieza
	local shaders = { paintShader, glassShader, shatterShader }
	for i = 1, 3 do
		local shader = shaders[i]
		if shader and isElement(shader) then
			engineRemoveShaderFromWorldTexture(shader, "*")
			destroyElement(shader)
		end
	end
	paintShader, glassShader, shatterShader = nil, nil, nil
	scannedModels = {}

	if noiseTexture and isElement(noiseTexture) then
		destroyElement(noiseTexture)
	end
	noiseTexture = nil

	if reflectSource and isElement(reflectSource) then
		destroyElement(reflectSource)
	end
	reflectSource = nil

	reflectionsEnabled = false
	bReflectAllValid = false

	if type(updatePostProcessPipeline) == "function" then
		updatePostProcessPipeline()
	end
	return true
end

----------------------------------------------------------------
-- Retoque en caliente
----------------------------------------------------------------
function setReflectLook(name, value)
	if REFLECT_LOOK[name] == nil then
		return false
	end
	REFLECT_LOOK[name] = value

	if not reflectionsEnabled then
		return true
	end

	-- renderDistance se fija al crear el shader: hay que rehacerlo
	if name == "renderDistance" then
		disableReflections()
		enableReflections()
		return true
	end

	local L = REFLECT_LOOK
	if paintShader and isElement(paintShader) then
		dxSetShaderValue(paintShader, "sNorFac", L.normal)
		dxSetShaderValue(paintShader, "bumpSize", L.bumpSize)
		dxSetShaderValue(paintShader, "bumpIntensity", L.bumpIntensity)
		dxSetShaderValue(paintShader, "sPower", L.brightpassPaint)
		dxSetShaderValue(paintShader, "sAdd", L.brightAddPaint)
		dxSetShaderValue(paintShader, "sMul", L.brightMulPaint)
	end
	if glassShader and isElement(glassShader) then
		dxSetShaderValue(glassShader, "sNorFac", L.normal)
		dxSetShaderValue(glassShader, "bumpSize", L.bumpSize)
		dxSetShaderValue(glassShader, "sPower", L.brightpassGlass)
		dxSetShaderValue(glassShader, "sAdd", L.brightAddGlass)
		dxSetShaderValue(glassShader, "sMul", L.brightMulGlass)
	end

	updateEnvironment()
	return true
end

function getReflectLook()
	return REFLECT_LOOK
end

----------------------------------------------------------------
-- Eventos
----------------------------------------------------------------
addEventHandler("onClientRestore", root, function()
	if reflectionsEnabled then
		setTimer(function()
			disableReflections()
			enableReflections()
		end, 150, 1)
	end
end)

addEventHandler("onClientElementStreamIn", root, function()
	if not reflectionsEnabled then
		return
	end
	if getElementType(source) == "vehicle" then
		local modelId = getElementModel(source)
		scannedModels[modelId] = nil
		applyDiscoveredModelTextures(modelId)
		setTimer(function()
			if reflectionsEnabled then
				scannedModels[modelId] = nil
				applyDiscoveredModelTextures(modelId)
			end
		end, 1200, 1)
	end
end)

addEventHandler("onClientElementModelChange", root, function(_, newModel)
	if not reflectionsEnabled then
		return
	end
	if getElementType(source) ~= "vehicle" then
		return
	end
	local modelId = tonumber(newModel) or getElementModel(source)
	scannedModels[modelId] = nil
	applyDiscoveredModelTextures(modelId)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	disableReflections()
end)
