-- Skybox alternative v0.47 — renderizado ligero (Ren712 / Shemer)
local sphereObjScale = 100
local sphereShadScale = { 1, 1, 0.9 }
local makeAngular = true
local sphereTexScale = { 1, 1, 1 }
local FadeEffect = true
local SkyVis = 0.5
local ColorAdd = -0.15
local ColorPow = 2
local shadCloudsTexDisabled = false
local modelID = 15057

local PREF_FILE = "@cieloreal.xml"
local POS_MS = 50
local GRAD_MS = 200
local TIME_MS = 250
local WEATHER_MS = 1000

local skydome_shader, null_shader, skydome_texture = nil, nil, nil
local txd_skybox, dff_skybox, skyBoxBoxa = nil, nil, nil
local lastWeatherTick = 0
local lastAlpha, lastWeather = -1, -1
local lastBottR, lastBottG, lastBottB = -1, -1, -1
local lastCamX, lastCamY, lastCamZ = 0, 0, 0
local posTimer, lookTimer = nil, nil
salEffectEnabled = false

local function loadSkyPref()
	local xml = xmlLoadFile(PREF_FILE)
	if not xml then
		return true
	end
	local node = xmlFindChild(xml, "enabled", 0)
	local on = true
	if node then
		on = tostring(xmlNodeGetValue(node) or "1") ~= "0"
	end
	xmlUnloadFile(xml)
	return on
end

local function saveSkyPref(on)
	local xml = xmlLoadFile(PREF_FILE)
	if not xml then
		xml = xmlCreateFile(PREF_FILE, "cieloreal")
	end
	if not xml then
		return
	end
	local node = xmlFindChild(xml, "enabled", 0) or xmlCreateChild(xml, "enabled")
	xmlNodeSetValue(node, on and "1" or "0")
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
end

local function updatePosition()
	if not salEffectEnabled or not isElement(skyBoxBoxa) then
		return
	end
	local cam_x, cam_y, cam_z = getCameraMatrix()
	if math.abs(cam_x - lastCamX) < 2 and math.abs(cam_y - lastCamY) < 2 and math.abs(cam_z - lastCamZ) < 2 then
		return
	end
	lastCamX, lastCamY, lastCamZ = cam_x, cam_y, cam_z
	if cam_z <= 200 then
		setElementPosition(skyBoxBoxa, cam_x, cam_y, 80, false)
	else
		setElementPosition(skyBoxBoxa, cam_x, cam_y, 80 + cam_z - 200, false)
	end
end

local function updateLook()
	if not salEffectEnabled or not skydome_shader then
		return
	end
	local now = getTickCount()

	local _, _, _, r2, g2, b2 = getSkyGradient()
	if r2 ~= lastBottR or g2 ~= lastBottG or b2 ~= lastBottB then
		lastBottR, lastBottG, lastBottB = r2, g2, b2
		dxSetShaderValue(skydome_shader, "gSkyBott", { r2 / 255, g2 / 255, b2 / 255, 1 })
	end

	if now - lastWeatherTick >= WEATHER_MS then
		lastWeatherTick = now
		local w = getWeather()
		if w ~= lastWeather then
			lastWeather = w
			applyWeatherInfluence()
		end
	end

	local hour, minute = getTime()
	local alpha = 1
	if hour >= 20 then
		alpha = 1 - ((hour - 20) * 60 + minute) / 240
	elseif hour <= 2 then
		alpha = 0
	elseif hour > 2 and hour <= 6 then
		alpha = ((hour - 3) * 60 + minute) / 180
	end
	if alpha < 0 then alpha = 0 elseif alpha > 1 then alpha = 1 end
	if alpha ~= lastAlpha then
		lastAlpha = alpha
		dxSetShaderValue(skydome_shader, "gAlpha", alpha)
	end
end

function startShaderResource()
	if salEffectEnabled then
		return true
	end
	skydome_shader = dxCreateShader("shaders/shader_skydome.fx", 0, 0, true, "object")
	null_shader = dxCreateShader("shaders/shader_null.fx")
	skydome_texture = dxCreateTexture("textures/skydome.jpg", "dxt1", false, "wrap")
	if not skydome_shader or not null_shader or not skydome_texture then
		outputDebugString("[cieloreal] No se pudo crear shader/textura.", 1)
		stopShaderResource()
		return false
	end

	setCloudsEnabled(false)
	dxSetShaderValue(skydome_shader, "gTEX", skydome_texture)
	dxSetShaderValue(skydome_shader, "gAlpha", 1)
	dxSetShaderValue(skydome_shader, "makeAngular", makeAngular)
	dxSetShaderValue(skydome_shader, "gObjScale", sphereShadScale)
	dxSetShaderValue(skydome_shader, "gTexScale", sphereTexScale)
	dxSetShaderValue(skydome_shader, "gFadeEffect", FadeEffect)
	dxSetShaderValue(skydome_shader, "gSkyVis", SkyVis)
	dxSetShaderValue(skydome_shader, "gColorAdd", ColorAdd)
	dxSetShaderValue(skydome_shader, "gColorPow", ColorPow)

	engineApplyShaderToWorldTexture(skydome_shader, "skybox_tex")
	if shadCloudsTexDisabled then
		engineApplyShaderToWorldTexture(null_shader, "cloudmasked*")
	end

	if not txd_skybox then
		txd_skybox = engineLoadTXD("models/skybox_model.txd")
		if txd_skybox then
			engineImportTXD(txd_skybox, modelID)
		end
	end
	if not dff_skybox then
		dff_skybox = engineLoadDFF("models/skybox_model.dff", modelID)
		if dff_skybox then
			engineReplaceModel(dff_skybox, modelID)
		end
	end

	local cam_x, cam_y, cam_z = getCameraMatrix()
	skyBoxBoxa = createObject(modelID, cam_x, cam_y, 80, 0, 0, 0, true)
	if skyBoxBoxa then
		setObjectScale(skyBoxBoxa, sphereObjScale)
		setElementAlpha(skyBoxBoxa, 1)
		setElementCollisionsEnabled(skyBoxBoxa, false)
	end

	lastAlpha, lastWeather = -1, -1
	lastBottR, lastBottG, lastBottB = -1, -1, -1
	lastCamX, lastCamY, lastCamZ = 0, 0, 0
	lastWeatherTick = 0
	salEffectEnabled = true
	if posTimer and isTimer(posTimer) then killTimer(posTimer) end
	if lookTimer and isTimer(lookTimer) then killTimer(lookTimer) end
	posTimer = setTimer(updatePosition, POS_MS, 0)
	lookTimer = setTimer(updateLook, GRAD_MS, 0)
	updatePosition()
	updateLook()
	applyWeatherInfluence()
	return true
end

function stopShaderResource()
	if posTimer and isTimer(posTimer) then killTimer(posTimer) end
	if lookTimer and isTimer(lookTimer) then killTimer(lookTimer) end
	posTimer, lookTimer = nil, nil
	if null_shader then
		engineRemoveShaderFromWorldTexture(null_shader, "cloudmasked*")
		if isElement(null_shader) then
			destroyElement(null_shader)
		end
		null_shader = nil
	end
	if skydome_shader then
		engineRemoveShaderFromWorldTexture(skydome_shader, "skybox_tex")
		if isElement(skydome_shader) then
			destroyElement(skydome_shader)
		end
		skydome_shader = nil
	end
	if isElement(skydome_texture) then
		destroyElement(skydome_texture)
	end
	skydome_texture = nil
	if isElement(skyBoxBoxa) then
		destroyElement(skyBoxBoxa)
	end
	skyBoxBoxa = nil
	setCloudsEnabled(true)
	resetSunSize()
	resetSunColor()
	salEffectEnabled = false
end

function applyWeatherInfluence()
	setSunSize(0)
	setSunColor(0, 0, 0, 0, 0, 0)
end

function setSkyboxEnabled(on)
	on = on and true or false
	saveSkyPref(on)
	if on then
		startShaderResource()
	else
		stopShaderResource()
	end
	return salEffectEnabled == true
end

function isSkyboxEnabled()
	return salEffectEnabled == true
end

function getSkyboxPrefEnabled()
	return loadSkyPref()
end
