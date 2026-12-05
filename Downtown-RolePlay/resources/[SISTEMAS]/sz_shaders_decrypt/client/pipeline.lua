--[[
	Post-proceso: captura compartida, pero RECAPTURA tras cada efecto
	que escribe en pantalla (si no, FXAA pisa el SSAO con la imagen vieja).
]]

local PIPELINE_PRIORITY = "low-3.0"
local pipelineAttached = false
local sharedScreenSource = nil
local frameN = 0
local REFLECT_CAPTURE_EVERY = 2

local function isPostProcessActive()
	if ssaoEffectEnabled and bSSAOAllValid then return true end
	if shadowEffectEnabled and bShadowAllValid then return true end
	if aaEffectEnabled and bAllValid then return true end
	if reflectionsEnabled and bReflectAllValid then return true end
	return false
end

local function destroySharedScreen()
	if sharedScreenSource and isElement(sharedScreenSource) then
		destroyElement(sharedScreenSource)
	end
	sharedScreenSource = nil
end

local function ensureSharedScreen()
	if sharedScreenSource and isElement(sharedScreenSource) then
		return sharedScreenSource
	end
	sharedScreenSource = dxCreateScreenSource(scx, scy)
	return sharedScreenSource
end

local function refreshShared(shared)
	if shared and isElement(shared) then
		dxUpdateScreenSource(shared, true)
		return true
	end
	return false
end

function getPipelineScreenSource()
	return sharedScreenSource
end

local function onPostProcessRender()
	if not isPostProcessActive() then
		return
	end

	frameN = frameN + 1
	RTPool.frameStart()

	local doSsao = ssaoEffectEnabled and bSSAOAllValid and renderSSAOFrame
	local doFxaa = aaEffectEnabled and bAllValid and renderFxaaFrame
	local doShadows = shadowEffectEnabled and bShadowAllValid and renderShadowsFrame
	local needCapture = doSsao or doFxaa or doShadows

	local shared = nil
	if needCapture then
		shared = ensureSharedScreen()
		refreshShared(shared)
	end

	-- 1) SSAO sobre la escena cruda
	if doSsao then
		renderSSAOFrame(shared)
	end

	-- 2) Tras SSAO hay que volver a capturar o FXAA/sombras dibujan la escena sin AO
	local fxaaOut = nil
	if doFxaa or doShadows then
		if doSsao then
			refreshShared(shared)
		end
		if doFxaa then
			fxaaOut = renderFxaaFrame(shared)
		end
	end

	-- 3) Sombras: si hubo FXAA, usar su RT (evita otra captura)
	if doShadows then
		if fxaaOut and isElement(fxaaOut) then
			renderShadowsFrame(fxaaOut)
		else
			if doFxaa then
				refreshShared(shared)
			end
			renderShadowsFrame(shared)
		end
	end

	if reflectionsEnabled and bReflectAllValid and captureReflectionFrame then
		if (frameN % REFLECT_CAPTURE_EVERY) == 0 then
			captureReflectionFrame()
		end
	end
end

function forceStopPostProcessPipeline()
	if pipelineAttached then
		removeEventHandler("onClientHUDRender", root, onPostProcessRender, true, PIPELINE_PRIORITY)
		pipelineAttached = false
	end
	destroySharedScreen()
	frameN = 0
end

function updatePostProcessPipeline()
	local want = isPostProcessActive()
	if want and not pipelineAttached then
		addEventHandler("onClientHUDRender", root, onPostProcessRender, true, PIPELINE_PRIORITY)
		pipelineAttached = true
	elseif not want and pipelineAttached then
		forceStopPostProcessPipeline()
	end
end

addEventHandler("onClientResourceStop", resourceRoot, function()
	forceStopPostProcessPipeline()
end)

addEventHandler("onClientRestore", root, function()
	destroySharedScreen()
end)
