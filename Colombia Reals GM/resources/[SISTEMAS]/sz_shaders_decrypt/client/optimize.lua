-- Modo rendimiento (/fpsboost) + límite FPS del cliente
-- Compatible con sz_sky: aplica boost y luego restaura cielo/niebla/farclip del skydome.
local DATA_KEY = "sistemaoptimizar.boost"
local boostActive = false
local savedFpsLimit = nil

FPS_LIMIT_OPTIONS = {
	{ label = "30 FPS", value = 30 },
	{ label = "60 FPS", value = 60 },
	{ label = "90 FPS", value = 90 },
	{ label = "120 FPS", value = 120 },
	{ label = "240 FPS", value = 240 },
}

local function mergeSaveBoostFps()
	-- Sin persistencia en disco por ahora
end

local function findFpsOptionIndex(limit)
	if not limit then return nil end
	for i, opt in ipairs(FPS_LIMIT_OPTIONS) do
		if opt.value == limit then
			return i
		end
	end
	return nil
end

function getSavedFpsLimit()
	return savedFpsLimit
end

function applyClientFpsLimit(limit, silent)
	limit = tonumber(limit)
	if not limit then
		return false
	end

	if type(setFPSLimit) ~= "function" then
		if not silent then
			outputChatBox("[Gráficos] setFPSLimit no está disponible en tu cliente MTA.", 255, 120, 80)
		end
		return false
	end

	if not setFPSLimit(limit) then
		if not silent then
			outputChatBox("[Gráficos] No se pudo aplicar el límite de FPS: " .. tostring(limit), 255, 120, 80)
		end
		return false
	end

	savedFpsLimit = limit
	mergeSaveBoostFps()

	if not silent then
		local effective = type(getFPSLimit) == "function" and getFPSLimit() or limit
		local note = effective ~= limit and (" (efectivo: " .. effective .. ", revisa límite del servidor)") or ""
		outputChatBox("#00FF00[Gráficos] #FFFFFFLímite FPS: " .. limit .. note, 255, 255, 255, true)
	end
	return true
end

function resetClientFpsLimit(silent)
	savedFpsLimit = nil
	if type(setFPSLimit) == "function" then
		setFPSLimit(0)
	end

	if not silent then
		outputChatBox("#00FF00[Gráficos] #FFFFFFLímite FPS restaurado (configuración del cliente).", 255, 255, 255, true)
	end
end

function getFpsLimitOptionIndex(limit)
	return findFpsOptionIndex(limit) or 1
end

local PERF_FAR_CLIP = 380
local PERF_FOG = 300
local PERF_FAR_CLIP_WITH_SKY = 980
local PERF_FOG_WITH_SKY = 460
local NORM_FAR_CLIP = 1000
local NORM_FOG = 400

-- Recursos de cielo que gestionan fog/farclip/nubes (no pisar su look)
local SKY_REPLACE_RESOURCES = { "sz_sky", "cieloreal" }

local function isSkyReplaceResourceRunning()
	for _, name in ipairs(SKY_REPLACE_RESOURCES) do
		local r = getResourceFromName(name)
		if r and getResourceState(r) == "running" then
			return true
		end
	end
	return false
end

local function isSzSkyRunning()
	local r = getResourceFromName("sz_sky")
	return r and getResourceState(r) == "running"
end

local function resourceRootIsSkyReplace(resRoot)
	if not resRoot or not isElement(resRoot) then return false end
	for _, name in ipairs(SKY_REPLACE_RESOURCES) do
		local r = getResourceFromName(name)
		if r and getResourceRootElement(r) == resRoot then
			return true
		end
	end
	return false
end

--- Tras el boost: devolver control visual a sz_sky (como un restart suave).
local function restoreSzSkyVisuals()
	if not isSzSkyRunning() then
		return false
	end
	local ok, res = pcall(function()
		return exports.sz_sky:SzSky_ReapplyVisuals(true)
	end)
	if not ok then
		outputDebugString("[sz_shaders] No se pudo reaplicar sz_sky: " .. tostring(res), 2)
		return false
	end
	return res and true or false
end

--- Publico: reintentos al reconectar (sz_sky puede arrancar despues).
function scheduleSzSkyVisualRestore()
	restoreSzSkyVisuals()
	setTimer(restoreSzSkyVisuals, 300, 1)
	setTimer(restoreSzSkyVisuals, 1000, 1)
	setTimer(restoreSzSkyVisuals, 2500, 1)
	setTimer(restoreSzSkyVisuals, 5000, 1)
end

function isFpsBoostActive()
	return boostActive
end

local function applyBoostState(enable, silent)
	boostActive = not not enable
	setElementData(localPlayer, DATA_KEY, boostActive, false)

	local skyOwnsLook = isSzSkyRunning() or isSkyReplaceResourceRunning()

	-- Siempre: opts de motor que dan FPS (no rompen skydome)
	setOcclusionsEnabled(true)
	setBlurLevel(0)
	setHeatHaze(0)
	setGameSpeed(1.0)
	engineSetAsynchronousLoading(true, true)
	if type(engineStreamingSetModelCacheLimits) == "function" then
		engineStreamingSetModelCacheLimits(0, 0)
	end

	if skyOwnsLook then
		-- Con sz_sky/cieloreal: no pisar farclip/fog/nubes (ellos lo controlan).
		setBirdsEnabled(false)
		setCloudsEnabled(false)
	else
		setCloudsEnabled(not boostActive)
		setBirdsEnabled(not boostActive)
		local farClip, fogDist
		if boostActive then
			farClip, fogDist = PERF_FAR_CLIP, PERF_FOG
		else
			farClip, fogDist = NORM_FAR_CLIP, NORM_FOG
		end
		setFarClipDistance(farClip)
		setFogDistance(fogDist)
	end

	mergeSaveBoostFps()

	if isSzSkyRunning() then
		scheduleSzSkyVisualRestore()
	end

	if not silent then
		local statusText = boostActive and "Activado" or "Desactivado"
		local note = isSzSkyRunning() and " (sz_sky OK)" or ""
		outputChatBox("#00FF00[Optimización] #FFFFFFModo rendimiento: " .. statusText .. note, 255, 255, 255, true)
	end
end

function optimizeFPS(enable, silent)
	applyBoostState(enable, silent == true)
	return true
end

function resetOptimizationSettings()
	boostActive = false
	setElementData(localPlayer, DATA_KEY, false, false)
	resetFarClipDistance()
	resetFogDistance()
	setCloudsEnabled(true)
	setOcclusionsEnabled(true)
	setBlurLevel(0)
	setHeatHaze(0)
	setBirdsEnabled(true)
	savedFpsLimit = nil
	if type(setFPSLimit) == "function" then
		setFPSLimit(0)
	end

	scheduleSzSkyVisualRestore()

	outputChatBox("#00FF00[Optimización] #FFFFFFConfiguraciones restauradas.", 255, 255, 255, true)
end

local function reapplyIfBoosted()
	if boostActive then
		applyBoostState(true, true)
	else
		-- Aunque boost este off, tras spawn hay que devolver sz_sky
		scheduleSzSkyVisualRestore()
	end
end

function scheduleBoostReapply()
	setTimer(reapplyIfBoosted, 1000, 1)
end

addCommandHandler("fpsboost", function()
	optimizeFPS(not boostActive)
end)

addEventHandler("onClientPlayerSpawn", localPlayer, function()
	setTimer(reapplyIfBoosted, 500, 1)
	setTimer(scheduleSzSkyVisualRestore, 1200, 1)
	if savedFpsLimit then
		setTimer(function()
			applyClientFpsLimit(savedFpsLimit, true)
		end, 500, 1)
	end
end)

addEventHandler("onClientResourceStart", root, function(resRoot)
	if not resourceRootIsSkyReplace(resRoot) then return end
	setTimer(function()
		if boostActive then
			applyBoostState(true, true)
		else
			scheduleSzSkyVisualRestore()
		end
	end, 250, 1)
end)

addEventHandler("onClientResourceStop", root, function(resRoot)
	if not resourceRootIsSkyReplace(resRoot) then return end
	if boostActive then
		applyBoostState(true, true)
	end
end)
