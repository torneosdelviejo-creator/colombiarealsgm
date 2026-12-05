--
-- c_shadows.lua — contraste de sombras (usa screen source del pipeline)
--

local orderPriority = "-2.4"

shadowEffectEnabled = false
bShadowAllValid = false
shadowEffectParts = {}

function enableShadows()
	if shadowEffectEnabled then return end

	shadowShader, tecName = dxCreateShader("fx/shadows.fx")
	outputDebugString("shadowShader is using technique " .. tostring(tecName))

	myShadowScreenSource = nil
	shadowEffectParts = { shadowShader }

	bShadowAllValid = shadowShader and true or false
	applyShadowSettings()
	shadowEffectEnabled = true
	updatePostProcessPipeline()
end

function disableShadows()
	if shadowEffectParts then
		for _, part in ipairs(shadowEffectParts) do
			if part and isElement(part) then
				destroyElement(part)
			end
		end
	end
	shadowEffectParts = {}
	if myShadowScreenSource and isElement(myShadowScreenSource) then
		destroyElement(myShadowScreenSource)
	end
	myShadowScreenSource = nil
	if shadowShader and isElement(shadowShader) then
		destroyElement(shadowShader)
	end
	shadowShader = nil
	bShadowAllValid = false
	shadowEffectEnabled = false
	updatePostProcessPipeline()
end

function applyShadowSettings()
	if not shadowShader then return end
	dxSetShaderValue(shadowShader, "fViewportSize", scx, scy)
	dxSetShaderValue(shadowShader, "fViewportScale", 1, 1)
	dxSetShaderValue(shadowShader, "fViewportPos", 0, 0)
end

function renderShadowsFrame(sharedSource)
	if not bShadowAllValid or not shadowShader then return end

	local src = sharedSource
	if not src or not isElement(src) then
		if not myShadowScreenSource or not isElement(myShadowScreenSource) then
			myShadowScreenSource = dxCreateScreenSource(scx, scy)
		end
		src = myShadowScreenSource
		if not src then return end
		dxUpdateScreenSource(src, false)
	end

	dxSetShaderValue(shadowShader, "sTex0", src)
	dxDrawImage(0, 0, scx, scy, shadowShader)
end
