--
-- c_fxaa.lua — FXAA 1 pass (captura del pipeline; recapturada tras SSAO)
--

local maxAntialiasing = 1

Settings = {}
Settings.var = {}
aaEffectEnabled = false
bAllValid = false
effectParts = {}

function enableFxaa()
	if aaEffectEnabled then return end
	fxaaShader, tecName = dxCreateShader("fx/FXAA.fx")
	outputDebugString("fxaaShader is using technique " .. tostring(tecName))

	myScreenSource = nil
	effectParts = { fxaaShader }
	bAllValid = fxaaShader and true or false
	setEffectVariables()
	aaEffectEnabled = true
	updatePostProcessPipeline()
end

function disableFxaa()
	if effectParts then
		for _, part in ipairs(effectParts) do
			if part and isElement(part) then
				destroyElement(part)
			end
		end
	end
	effectParts = {}
	if myScreenSource and isElement(myScreenSource) then
		destroyElement(myScreenSource)
	end
	myScreenSource = nil
	if fxaaShader and isElement(fxaaShader) then
		destroyElement(fxaaShader)
	end
	fxaaShader = nil
	bAllValid = false
	aaEffectEnabled = false
	RTPool.clear()
	updatePostProcessPipeline()
end

function setEffectVariables()
	local v = Settings.var
	v.PreviewEnable = 0
	v.PreviewPosY = 0
	v.PreviewPosX = 100
	v.PreviewSize = 70
	applySettings(v)
end

function applySettings(v)
	if not fxaaShader then return end
	dxSetShaderValue(fxaaShader, "fViewportSize", scx, scy)
	dxSetShaderValue(fxaaShader, "fViewportScale", 1, 1)
	dxSetShaderValue(fxaaShader, "fViewportPos", 0, 0)
end

--- Devuelve el RT final (para que shadows lo use sin otra captura).
function renderFxaaFrame(sharedSource)
	if not bAllValid or not Settings.var or not fxaaShader then return nil end

	local src = sharedSource
	if not src or not isElement(src) then
		if not myScreenSource or not isElement(myScreenSource) then
			myScreenSource = dxCreateScreenSource(scx, scy)
		end
		src = myScreenSource
		if not src then return nil end
		dxUpdateScreenSource(src, true)
	end

	local current = src
	for _ = 1, maxAntialiasing do
		current = applyFXAA(current)
	end

	dxSetRenderTarget()
	if current then
		dxDrawImage(0, 0, scx, scy, current)
	end
	return current
end

function applyFXAA(Src)
	if not Src then return nil end
	local mx, my = dxGetMaterialSize(Src)
	local newRT = RTPool.GetUnused(mx, my)
	if not newRT then return nil end
	dxSetRenderTarget(newRT, true)
	dxSetShaderValue(fxaaShader, "sTex0", Src)
	dxDrawImage(0, 0, mx, my, fxaaShader)
	return newRT
end
