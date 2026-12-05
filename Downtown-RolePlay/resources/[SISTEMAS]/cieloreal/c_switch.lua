addEvent("switchSkyAlt", true)

addEventHandler("switchSkyAlt", resourceRoot, function(sbaOn)
	setSkyboxEnabled(sbaOn and true or false)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	-- sz_sky es el cielo oficial: no arrancar skydome duplicado
	local sky = getResourceFromName("sz_sky")
	if sky and getResourceState(sky) == "running" then
		outputDebugString("[cieloreal] Desactivado — usa sz_sky", 3)
		return
	end
	addCommandHandler("sSkyAlt", function()
		setSkyboxEnabled(not salEffectEnabled)
	end)
	if getSkyboxPrefEnabled() then
		startShaderResource()
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, stopShaderResource)
