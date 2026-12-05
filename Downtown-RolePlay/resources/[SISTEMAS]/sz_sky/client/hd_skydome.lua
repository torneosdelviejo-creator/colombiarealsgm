--[[
	Skydome HD dual:
	- Día: skydome.jpg
	- Noche: skydome_night.jpg (textura 121 del pack SkyBoX / graffiti_lan01)
]]

SzSkyHD = {}

local enabled = false
local shader, textureDay, textureNight, textureActive, object
local txd, dff
local posTimer
local lastCamX, lastCamY, lastCamZ
local modelReplaced = false
local lastAlpha = -1
local lastNight = nil
local lastOutdoor = true
local lastWantedAlpha = 1
local lastInteriorCheck = 0

local function cfg()
	return (CONFIG and CONFIG.hd) or {}
end

local function loadTex(path, fmt)
	fmt = fmt or "dxt1"
	return dxCreateTexture(path, fmt, true)
		or dxCreateTexture(path, "argb", true)
		or dxCreateTexture(path, "dxt1", false)
		or dxCreateTexture(path)
end

local function bindTexture(tex)
	if not shader or not tex then
		return
	end
	textureActive = tex
	dxSetShaderValue(shader, "gTEX", tex)
end

local function applyLook(night)
	if not shader then
		return
	end
	local c = cfg()
	if night then
		dxSetShaderValue(shader, "gSkyVis", (SzSkyAltitude and SzSkyAltitude.domeSkyVis(true)) or (c.nightSkyVis or 0.55))
		dxSetShaderValue(shader, "gColorAdd", c.nightColorAdd or -0.22)
		dxSetShaderValue(shader, "gColorPow", c.nightColorPow or 1.65)
		dxSetShaderValue(shader, "gFadeEffect", c.nightFadeEffect ~= false)
		if textureNight then
			bindTexture(textureNight)
		end
	else
		dxSetShaderValue(shader, "gSkyVis", c.skyVis or 0.5)
		dxSetShaderValue(shader, "gColorAdd", c.colorAdd or -0.06)
		dxSetShaderValue(shader, "gColorPow", c.colorPow or 1.4)
		dxSetShaderValue(shader, "gFadeEffect", c.fadeEffect ~= false)
		if textureDay then
			bindTexture(textureDay)
		end
	end
end

local function setDomeVisible(show)
	if not object or not isElement(object) then
		return
	end
	if show then
		setElementDimension(object, getElementDimension(localPlayer))
	else
		setElementDimension(object, 65535)
	end
end

function SzSkyHD.computeCielorealAlpha(hour, minute)
	hour = hour or 12
	minute = minute or 0
	if hour >= 20 then
		return math.max(0, 1 - (((hour - 20) * 60 + minute) / 240))
	end
	if hour <= 2 then
		return 0
	end
	if hour > 2 and hour <= 6 then
		return math.max(0, math.min(1, ((hour - 3) * 60 + minute) / 180))
	end
	return 1
end

local function updatePosition()
	if not enabled or not object or not isElement(object) then
		return
	end

	if not lastOutdoor then
		return
	end

	local now = getTickCount()
	local checkMs = cfg().interiorCheckMs or 800
	if now - lastInteriorCheck >= checkMs then
		lastInteriorCheck = now
		local inWorld = (not SzSkyOutdoor) or SzSkyOutdoor.canSeeSky()
		if inWorld ~= lastOutdoor then
			lastOutdoor = inWorld
			if not inWorld then
				if shader then
					dxSetShaderValue(shader, "gAlpha", 0)
				end
				lastAlpha = 0
				setDomeVisible(false)
				return
			end
			setDomeVisible(true)
			if shader then
				dxSetShaderValue(shader, "gAlpha", lastWantedAlpha)
			end
			lastAlpha = lastWantedAlpha
		end
	end

	if not lastOutdoor then
		return
	end

	local cam_x, cam_y, cam_z = getCameraMatrix()
	local eps = cfg().moveEps or 2.5
	local moved = not lastCamX
		or math.abs(cam_x - lastCamX) > eps
		or math.abs(cam_y - lastCamY) > eps
		or math.abs(cam_z - lastCamZ) > eps
	if not moved then
		return
	end
	lastCamX, lastCamY, lastCamZ = cam_x, cam_y, cam_z
	local domeZ = (SzSkyAltitude and SzSkyAltitude.domeZ(cam_z)) or cam_z
	setElementPosition(object, cam_x, cam_y, domeZ, false)

	if shader and SzSkyAltitude then
		local night = lastNight == true
		dxSetShaderValue(shader, "gSkyVis", SzSkyAltitude.domeSkyVis(night))
	end
end

function SzSkyHD.isEnabled()
	return enabled
end

function SzSkyHD.syncFromPreset(preset, alphaOverride)
	if not enabled or not shader then
		return
	end

	local b = preset and preset.skyBottom
	local hb = CONFIG.hd and CONFIG.hd.horizonBott
	local night = preset and preset.hdNight and true or false
	if not night and hb then
		dxSetShaderValue(shader, "gSkyBott", { hb[1] / 255, hb[2] / 255, hb[3] / 255, 1 })
	else
		local _, _, _, r2, g2, b2 = getSkyGradient()
		if r2 then
			dxSetShaderValue(shader, "gSkyBott", { r2 / 255, g2 / 255, b2 / 255, 1 })
		elseif b then
			dxSetShaderValue(shader, "gSkyBott", { b[1] / 255, b[2] / 255, b[3] / 255, 1 })
		end
	end

	if lastNight ~= night then
		lastNight = night
		applyLook(night)
	end

	local a = alphaOverride
	if a == nil then
		a = preset and preset.hdAlpha or 1
	end
	if not night and CONFIG.hd and CONFIG.hd.useCielorealAlpha then
		local h, m = getTime()
		a = math.min(a, SzSkyHD.computeCielorealAlpha(h, m))
	end
	if night and CONFIG.hd and CONFIG.hd.nightAlpha then
		a = math.min(a, CONFIG.hd.nightAlpha)
	end
	lastWantedAlpha = math.max(0, math.min(1, a))
	if SzSkyOutdoor and not SzSkyOutdoor.canSeeSky() then
		a = 0
		lastOutdoor = false
	else
		lastOutdoor = true
	end
	a = math.max(0, math.min(1, a))

	if a ~= lastAlpha then
		lastAlpha = a
		dxSetShaderValue(shader, "gAlpha", a)
		setDomeVisible(a >= 0.04)
	end
end

function SzSkyHD.start()
	if enabled then
		return true
	end

	local c = cfg()
	local modelID = c.modelID or 15057
	local dayPath = c.dayTexture or "textures/skydome.jpg"
	local nightPath = c.nightTexture or "textures/skydome_night.jpg"
	local fmt = c.textureFormat or "dxt1"

	shader = dxCreateShader("shaders/shader_skydome.fx", 0, 0, true, "object")
	textureDay = loadTex(dayPath, fmt)
	textureNight = loadTex(nightPath, fmt) or textureDay

	if not shader or not textureDay then
		outputChatBox("[sz_sky] No se pudo cargar skydome HD", 255, 80, 80)
		SzSkyHD.stop()
		return false
	end

	bindTexture(textureDay)
	dxSetShaderValue(shader, "gAlpha", 1)
	dxSetShaderValue(shader, "makeAngular", c.makeAngular ~= false)
	dxSetShaderValue(shader, "gObjScale", c.shadScale or { 1, 1, 1 })
	dxSetShaderValue(shader, "gTexScale", { 1, 1, 1 })
	dxSetShaderValue(shader, "gFadeEffect", c.fadeEffect ~= false)
	dxSetShaderValue(shader, "gSkyVis", c.skyVis or 0.5)
	dxSetShaderValue(shader, "gColorAdd", c.colorAdd or -0.06)
	dxSetShaderValue(shader, "gColorPow", c.colorPow or 1.4)

	setCloudsEnabled(false)
	engineApplyShaderToWorldTexture(shader, "skybox_tex")

	txd = engineLoadTXD("models/skybox_model.txd")
	if txd then
		engineImportTXD(txd, modelID)
	end
	dff = engineLoadDFF("models/skybox_model.dff", modelID)
	if dff then
		engineReplaceModel(dff, modelID)
		modelReplaced = true
	end

	local x, y, z = getElementPosition(localPlayer)
	object = createObject(modelID, x, y, z, 0, 0, 0, true)
	if object then
		setObjectScale(object, c.objScale or 100)
		setElementAlpha(object, 255)
		setElementCollisionsEnabled(object, false)
	end

	lastCamX, lastCamY, lastCamZ = nil, nil, nil
	lastAlpha = -1
	lastNight = nil
	if posTimer and isTimer(posTimer) then
		killTimer(posTimer)
	end
	posTimer = setTimer(updatePosition, c.posMs or 180, 0)
	updatePosition()

	enabled = true
	outputDebugString("[sz_sky] Skydome HD ON (diseño original sz_sky)", 3)
	return true
end

function SzSkyHD.stop()
	if posTimer and isTimer(posTimer) then
		killTimer(posTimer)
	end
	posTimer = nil

	if shader then
		engineRemoveShaderFromWorldTexture(shader, "skybox_tex")
		if isElement(shader) then
			destroyElement(shader)
		end
	end
	shader = nil

	if textureDay and isElement(textureDay) then
		destroyElement(textureDay)
	end
	if textureNight and isElement(textureNight) and textureNight ~= textureDay then
		destroyElement(textureNight)
	end
	textureDay, textureNight, textureActive = nil, nil, nil

	if object and isElement(object) then
		destroyElement(object)
	end
	object = nil

	if modelReplaced then
		engineRestoreModel(cfg().modelID or 15057)
		modelReplaced = false
	end
	txd, dff = nil, nil
	lastCamX, lastCamY, lastCamZ = nil, nil, nil
	lastAlpha = -1
	lastNight = nil
	enabled = false
end
