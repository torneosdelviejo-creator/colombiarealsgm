--
-- c_ssao.lua — SSAO Ren712 mxAO (full-res, samples reducidos para IPB)
--

ssaoEffectEnabled = false
bSSAOAllValid = false

SSAO_LOOK = {
	fAOContrast = 1.18,
	fAOMaxDarkness = 0.88,
	fAOShadowTint = { 0.24, 0.27, 0.34 },
	fAOHighlightStart = 0.80,
	fAOHighlightEnd = 1.00,
	fAORangeCheck = 0.7,
	fAOEdgeReject = 0.13,
	fAONearFadeStart = 4.5,
	fAONearFadeEnd = 8.0,
}

local ssaoQuad = {
	{ -1,  1, 0, tocolor(255, 255, 255, 255), 0, 0 },
	{ -1, -1, 0, tocolor(255, 255, 255, 255), 0, 1 },
	{  1,  1, 0, tocolor(255, 255, 255, 255), 1, 0 },
	{  1, -1, 0, tocolor(255, 255, 255, 255), 1, 1 },
}

local function getDepthBufferDefine()
	local status = dxGetStatus() or {}
	local depthFormat = status.DepthBufferFormat or status.depthBufferFormat or ""
	if depthFormat == "rawz" or depthFormat == "intz" then
		return "IS_DEPTHBUFFER_RAWZ=1"
	end
	return "IS_DEPTHBUFFER_RAWZ=0"
end

local function drawSSAOPass()
	dxDrawMaterialPrimitive3D("trianglestrip", ssaoShader, "prefx", unpack(ssaoQuad))
end

local function rebuildSsaoScreenSource()
	if not ssaoEffectEnabled then return end
	local newSource = dxCreateScreenSource(scx, scy)
	if not newSource then return end
	if ssaoScreenSource and isElement(ssaoScreenSource) then
		destroyElement(ssaoScreenSource)
	end
	ssaoScreenSource = newSource
	if ssaoEffectParts then
		ssaoEffectParts[1] = newSource
	end
	applySSAOSettings()
end

----------------------------------------------------------------
function enableSSAO()
	if ssaoEffectEnabled then return end

	ssaoScreenSource = dxCreateScreenSource(scx, scy)
	ssaoShader, tecName = dxCreateShader(
		"fx/primitive3D_ssao.fx",
		0, 0, false,
		"world,object,vehicle,ped,other",
		getDepthBufferDefine()
	)
	outputDebugString("[sz_shaders] SSAO technique: " .. tostring(tecName))

	ssaoEffectParts = {
		ssaoScreenSource,
		ssaoShader,
	}

	bSSAOAllValid = true
	for _, part in ipairs(ssaoEffectParts) do
		bSSAOAllValid = part and bSSAOAllValid
	end

	if not bSSAOAllValid then
		outputDebugString("[sz_shaders] SSAO no pudo crearse (PS 3.0 / depth buffer?)", 1)
		return
	end

	applySSAOSettings()
	ssaoEffectEnabled = true
	updatePostProcessPipeline()
end

----------------------------------------------------------------
ssaoEffectParts = {}

function disableSSAO()
	if ssaoEffectParts then
		for _, part in ipairs(ssaoEffectParts) do
			if part and isElement(part) then
				destroyElement(part)
			end
		end
	end
	ssaoEffectParts = {}
	if ssaoScreenSource and isElement(ssaoScreenSource) then
		destroyElement(ssaoScreenSource)
	end
	ssaoScreenSource = nil
	if ssaoShader and isElement(ssaoShader) then
		destroyElement(ssaoShader)
	end
	ssaoShader = nil
	bSSAOAllValid = false
	ssaoEffectEnabled = false
	RTPool.clear()
	updatePostProcessPipeline()
end

addEventHandler("onClientResourceStop", resourceRoot, function()
	disableSSAO()
end)

addEventHandler("onClientRestore", root, function()
	if ssaoEffectEnabled then
		setTimer(rebuildSsaoScreenSource, 100, 1)
	end
end)

----------------------------------------------------------------
function applySSAOSettings()
	if not ssaoShader then return end

	dxSetShaderValue(ssaoShader, "fViewportSize", scx, scy)
	dxSetShaderValue(ssaoShader, "fViewportScale", 1, 1)
	dxSetShaderValue(ssaoShader, "fViewportPos", 0, 0)
	dxSetShaderValue(ssaoShader, "sPixelSize", 1 / scx, 1 / scy)
	dxSetShaderValue(ssaoShader, "sAspectRatio", scx / scy)
	dxSetShaderValue(ssaoShader, "fBlend", 1, 3)

	dxSetShaderValue(ssaoShader, "fMXAOAmbientOcclusionAmount", 0.45)
	dxSetShaderValue(ssaoShader, "fMXAOSampleRadius", 1.35)
	dxSetShaderValue(ssaoShader, "fMXAONormalBias", 0.28)
	dxSetShaderValue(ssaoShader, "fMXAOFadeoutStart", 0.92)
	dxSetShaderValue(ssaoShader, "fMXAOFadeoutEnd", 0.98)

	for name, value in pairs(SSAO_LOOK) do
		if type(value) == "table" then
			dxSetShaderValue(ssaoShader, name, value[1], value[2], value[3])
		else
			dxSetShaderValue(ssaoShader, name, value)
		end
	end
end

function setSSAOLook(name, value)
	if SSAO_LOOK[name] == nil then
		return false
	end
	SSAO_LOOK[name] = value
	applySSAOSettings()
	return true
end

function getSSAOLook()
	return SSAO_LOOK
end

----------------------------------------------------------------
local function applySSAO(source)
	if not source or not ssaoShader then return false end

	local mx, my = dxGetMaterialSize(source)
	if not mx or mx <= 0 then return false end

	local rtAO = RTPool.GetUnused(mx, my)
	local rtBlur = RTPool.GetUnused(mx, my)
	if not rtAO or not rtBlur then return false end

	dxSetShaderValue(ssaoShader, "sRTScene", source)

	dxSetRenderTarget(rtAO, false)
	dxSetShaderValue(ssaoShader, "sRTColor", source)
	drawSSAOPass()

	dxSetRenderTarget(rtBlur, false)
	dxSetShaderValue(ssaoShader, "sRTColor", rtAO)
	drawSSAOPass()

	dxSetRenderTarget()
	dxSetShaderValue(ssaoShader, "sRTColor", rtBlur)
	drawSSAOPass()

	return true
end

--- Usa la captura del pipeline (full-res). Si no hay, cae al ScreenSource propio.
function renderSSAOFrame(sharedFull)
	if not bSSAOAllValid or not ssaoShader then return end

	local source = sharedFull
	if not source or not isElement(source) then
		source = ssaoScreenSource
		if not source or not isElement(source) then return end
		dxUpdateScreenSource(source, true)
	end

	applySSAO(source)
end
