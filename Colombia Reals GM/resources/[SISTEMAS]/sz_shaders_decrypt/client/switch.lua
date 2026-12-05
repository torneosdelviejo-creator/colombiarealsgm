--
-- c_switch.lua — lógica del panel + eventos de shaders
--

vDistance = {
	{ "Por defecto", getFarClipDistance() },
	{ "Bajo", 50 }, { "Medio", 450 }, { "Alto", 1000 }, { "Muy alto", 2000 },
}
fDistance = {
	{ "Por defecto", getFogDistance() },
	{ "Bajo", 20 }, { "Medio", 220 }, { "Alto", 500 }, { "Muy alto", 1000 },
}
rpDistance = {
	{ "Por defecto", getPedsLODDistance() },
	{ "Bajo", 15 }, { "Medio", 40 }, { "Alto", 90 }, { "Muy alto", 200 },
}
rvDistance = {
	{ "Por defecto", getVehiclesLODDistance() },
	{ "Bajo", 15 }, { "Medio", 40 }, { "Alto", 90 }, { "Muy alto", 200 },
}

function clampIdx(idx, maxIdx)
	idx = tonumber(idx) or 0
	if idx < 0 then idx = 0 end
	if idx > maxIdx then idx = maxIdx end
	return idx
end

function applyWorldFromPrefs(prefs)
	local skyOwns = false
	local r = getResourceFromName("sz_sky")
	if r and getResourceState(r) == "running" then
		skyOwns = true
	end

	if prefs.optSun then
		setSunColor(100, 92, 80, 85, 78, 68)
		setSunSize(1.5)
	else
		resetSunColor()
		resetSunSize()
	end

	if prefs.optMoon then
		setMoonSize(0.4)
	else
		resetMoonSize()
	end

	-- Con sz_sky: NUNCA pisar gradiente/nubes (causa cielo blanco al reconectar)
	if not skyOwns then
		if prefs.optSky then
			setSkyGradient(45, 52, 68, 32, 36, 48)
		else
			resetSkyGradient()
		end

		if prefs.noClouds then
			setCloudsEnabled(false)
			setBirdsEnabled(false)
		else
			setCloudsEnabled(true)
			setBirdsEnabled(true)
		end
	else
		setCloudsEnabled(false)
		setBirdsEnabled(false)
	end

	if prefs.noOccl then
		setOcclusionsEnabled(false)
	else
		setOcclusionsEnabled(true)
	end

	if prefs.noTrees then
		for modelId = 615, 904 do
			removeWorldModel(modelId, 100000000, 0, 0, 0)
		end
	else
		for modelId = 615, 904 do
			restoreWorldModel(modelId, 100000000, 0, 0, 0)
		end
	end
end

function applyDistancesFromPrefs(prefs)
	local vi = clampIdx(prefs.visionIdx, #vDistance - 1)
	local fi = clampIdx(prefs.fogIdx, #fDistance - 1)
	local pi = clampIdx(prefs.pedLodIdx, #rpDistance - 1)
	local ri = clampIdx(prefs.vehLodIdx, #rvDistance - 1)

	local skyOwns = false
	local r = getResourceFromName("sz_sky")
	if r and getResourceState(r) == "running" then
		skyOwns = true
	end

	-- Con sz_sky: no tocar farclip/fog (el skydome los gestiona)
	if not skyOwns then
		setFarClipDistance(vDistance[vi + 1][2])
		setFogDistance(fDistance[fi + 1][2])
	end
	setPedsLODDistance(rpDistance[pi + 1][2])
	setVehiclesLODDistance(rvDistance[ri + 1][2])
	return vi, fi, pi, ri
end

function collectGraphicsPrefsFromState()
	local base = (GfxPanel and GfxPanel.getPrefs and GfxPanel.getPrefs()) or getDefaultGraphicsPrefs()
	local prefs = {}
	for k, v in pairs(base) do
		prefs[k] = v
	end
	prefs.fxaa = aaEffectEnabled == true
	prefs.shadows = shadowEffectEnabled == true
	prefs.ssao = ssaoEffectEnabled == true
	prefs.pedShadows = pedShadowsEnabled == true
	prefs.reflections = reflectionsEnabled == true
	prefs.boost = type(isFpsBoostActive) == "function" and isFpsBoostActive() or false
	prefs.fpsLimit = type(getSavedFpsLimit) == "function" and getSavedFpsLimit() or prefs.fpsLimit
	return prefs
end

function persistCurrentGraphicsPrefs()
	local prefs = collectGraphicsPrefsFromState()
	prefs.configured = true
	if GfxPanel and GfxPanel.syncFromPrefs then
		GfxPanel.syncFromPrefs(prefs)
	end
	local ok = type(saveGraphicsPrefs) == "function" and saveGraphicsPrefs(prefs)
	return ok == true
end

function syncPanelFromPrefs(prefs)
	if GfxPanel and GfxPanel.syncFromPrefs then
		GfxPanel.syncFromPrefs(prefs)
	end
end

function switchFxaa(aaOn)
	aaOn = aaOn == true
	if aaOn then
		enableFxaa()
	else
		disableFxaa()
	end
	if GfxPanel and GfxPanel.syncField then GfxPanel.syncField("fxaa", aaEffectEnabled == true) end
	if not aaOn and type(forceStopPostProcessPipeline) == "function" then
		forceStopPostProcessPipeline()
	end
	if type(updatePostProcessPipeline) == "function" then
		updatePostProcessPipeline()
	end
end

function switchShadows(shadowsOn)
	shadowsOn = shadowsOn == true
	if shadowsOn then
		enableShadows()
	else
		disableShadows()
	end
	if GfxPanel and GfxPanel.syncField then GfxPanel.syncField("shadows", shadowEffectEnabled == true) end
	if not shadowsOn and type(forceStopPostProcessPipeline) == "function" then
		forceStopPostProcessPipeline()
	end
	if type(updatePostProcessPipeline) == "function" then
		updatePostProcessPipeline()
	end
end

function switchSSAO(ssaoOn)
	ssaoOn = ssaoOn == true
	if ssaoOn then
		enableSSAO()
	else
		disableSSAO()
	end
	if GfxPanel and GfxPanel.syncField then GfxPanel.syncField("ssao", ssaoEffectEnabled == true) end
	if not ssaoOn and type(forceStopPostProcessPipeline) == "function" then
		forceStopPostProcessPipeline()
	end
	if type(updatePostProcessPipeline) == "function" then
		updatePostProcessPipeline()
	end
end

function switchPedShadows(enabled)
	enabled = enabled == true
	if enabled then
		enablePedShadows(true)
	else
		disablePedShadows(true)
	end
	if GfxPanel and GfxPanel.syncField then GfxPanel.syncField("pedShadows", pedShadowsEnabled == true) end
end

function switchReflections(enabled)
	enabled = enabled == true
	if enabled then
		enableReflections()
	else
		disableReflections()
	end
	if GfxPanel and GfxPanel.syncField then GfxPanel.syncField("reflections", reflectionsEnabled == true) end
	if type(updatePostProcessPipeline) == "function" then
		updatePostProcessPipeline()
	end
end


function disableAllResourceEffects(silent)
	switchFxaa(false)
	switchShadows(false)
	switchSSAO(false)
	switchPedShadows(false)
	switchReflections(false)
	if type(optimizeFPS) == "function" then
		optimizeFPS(false, silent == true)
	end
	if type(forceStopPostProcessPipeline) == "function" then
		forceStopPostProcessPipeline()
	end
	if type(updatePostProcessPipeline) == "function" then
		updatePostProcessPipeline()
	end
end

function applyGraphicsPrefs(prefs, silent)
	if not prefs then
		prefs = getDefaultGraphicsPrefs()
	end

	local psVersion = tonumber(dxGetStatus().VideoCardPSVersion) or 0
	local shadersOk = psVersion >= 3

	if shadersOk then
		switchFxaa(prefs.fxaa == true)
		switchShadows(prefs.shadows == true)
		switchSSAO(prefs.ssao == true)
		switchPedShadows(prefs.pedShadows == true)
		switchReflections(prefs.reflections == true)
	else
		switchFxaa(false)
		switchShadows(false)
		switchSSAO(false)
		switchPedShadows(false)
		switchReflections(false)
	end

	if type(optimizeFPS) == "function" then
		optimizeFPS(prefs.boost == true, true)
	end

	if prefs.fpsLimit and type(applyClientFpsLimit) == "function" then
		applyClientFpsLimit(prefs.fpsLimit, true)
	elseif type(resetClientFpsLimit) == "function" then
		resetClientFpsLimit(true)
	end

	applyDistancesFromPrefs(prefs)
	applyWorldFromPrefs(prefs)
	syncPanelFromPrefs(prefs)

	if type(scheduleBoostReapply) == "function" then
		scheduleBoostReapply()
	end
	-- Siempre devolver look a sz_sky al final (reconectar / prefs)
	if type(scheduleSzSkyVisualRestore) == "function" then
		scheduleSzSkyVisualRestore()
	end

	if type(updatePostProcessPipeline) == "function" then
		updatePostProcessPipeline()
	end
end

function applyDefaultGraphicsState(silent)
	disableAllResourceEffects(silent)
	resetAdvancedOptimizationSettings()
	applyGraphicsPrefs(getDefaultGraphicsPrefs(), silent)
end

function applyStoredGraphicsPrefs(silent)
	local prefs = type(loadGraphicsPrefs) == "function" and loadGraphicsPrefs() or nil
	if prefs and prefs.configured then
		applyGraphicsPrefs(prefs, silent)
		return
	end
	local legacy = type(loadLegacyBoostPrefsOnly) == "function" and loadLegacyBoostPrefsOnly() or nil
	if legacy then
		legacy.configured = true
		applyGraphicsPrefs(legacy, silent)
		if type(saveGraphicsPrefs) == "function" then
			saveGraphicsPrefs(legacy)
		end
		return
	end
	applyDefaultGraphicsState(silent)
end

local function applyFpsFromPrefs(prefs, silent)
	if not prefs or not prefs.fpsLimit or type(applyClientFpsLimit) ~= "function" then return end
	applyClientFpsLimit(prefs.fpsLimit, silent)
end

function applyAdvancedSettings()
	local prefs = GfxPanel and GfxPanel.getPrefs and GfxPanel.getPrefs()
	if not prefs then
		outputChatBox("#FF6B6B[SZ Shaders] #FFFFFFNo hay ajustes para guardar.", 255, 255, 255, true)
		return
	end

	applyDistancesFromPrefs(prefs)
	applyWorldFromPrefs(prefs)
	applyFpsFromPrefs(prefs, true)

	-- Guardar el estado del panel + efectos reales
	prefs.configured = true
	if type(saveGraphicsPrefs) == "function" then
		-- Mezclar con estado vivo de shaders/boost/fps
		local live = collectGraphicsPrefsFromState()
		live.visionIdx = prefs.visionIdx
		live.fogIdx = prefs.fogIdx
		live.pedLodIdx = prefs.pedLodIdx
		live.vehLodIdx = prefs.vehLodIdx
		live.optSun = prefs.optSun
		live.optMoon = prefs.optMoon
		live.optSky = prefs.optSky
		live.noClouds = prefs.noClouds
		live.noOccl = prefs.noOccl
		live.noTrees = prefs.noTrees
		live.configured = true
		if not saveGraphicsPrefs(live) then
			outputChatBox("#FF6B6B[SZ Shaders] #FFFFFFNo se pudo guardar en disco.", 255, 255, 255, true)
			return
		end
		syncPanelFromPrefs(live)
	end

	outputChatBox("#00FF00[SZ Shaders] #FFFFFFAjustes guardados. Se restauran al entrar / reiniciar el resource.", 255, 255, 255, true)
end

function resetAdvancedOptimizationSettings()
	resetFarClipDistance()
	resetFogDistance()
	resetPedsLODDistance()
	resetVehiclesLODDistance()
	setCloudsEnabled(true)
	setOcclusionsEnabled(true)
	setBlurLevel(20)
	setWeatherBlended(1)
	setHeatHaze(50)
	resetSunColor()
	resetSunSize()
	resetMoonSize()
	resetSkyGradient()
	setBirdsEnabled(true)
	for modelId = 615, 904 do
		restoreWorldModel(modelId, 100000000, 0, 0, 0)
	end
	if type(resetClientFpsLimit) == "function" then
		resetClientFpsLimit(true)
	end
end

function onGfxPanelReset()
	local defaults = getDefaultGraphicsPrefs()
	disableAllResourceEffects(true)
	resetAdvancedOptimizationSettings()
	if type(resetOptimizationSettings) == "function" then
		resetOptimizationSettings()
	end
	syncPanelFromPrefs(defaults)
	if type(saveGraphicsPrefs) == "function" then
		defaults.configured = true
		saveGraphicsPrefs(defaults)
	end
	outputChatBox("#00FF00[Gráficos] #FFFFFFValores restaurados y guardados.", 255, 255, 255, true)
end

function showAntilagPanel(show)
	if not GfxPanel then return end
	if show then
		syncPanelFromPrefs(collectGraphicsPrefsFromState())
	end
	GfxPanel.setVisible(show == true)
end

szLicensed = false

addEvent("sz:licensed", true)
addEvent("sz:licensedLocal", false)
addEventHandler("sz:licensed", resourceRoot, function()
	szLicensed = true
	triggerEvent("sz:licensedLocal", localPlayer)
end)

addEventHandler("onClientResourceStart", getResourceRootElement(getThisResource()), function()
	local psVersion = tonumber(dxGetStatus().VideoCardPSVersion) or 0
	local shadersOk = psVersion >= 3

	if GfxPanel then
		GfxPanel.setShadersOk(shadersOk)
		if not shadersOk then
			outputChatBox("[sz_shaders] Shader Model 3 no soportado — solo optimización disponible.", 255, 120, 80)
		end
	end

	-- Durante login/selector: todo OFF (sin ScreenSource/SSAO/reflejos).
	-- Las prefs guardadas se aplican al estar en mundo con personaje.
	disableAllResourceEffects(true)

	local graphicsApplied = false
	local function canApplyHeavyGraphics()
		if not szLicensed then return false end
		if getElementData(localPlayer, "login:visible") then return false end
		if getElementData(localPlayer, "selector:visible") then return false end
		local charId = tonumber(getElementData(localPlayer, "characterID"))
		if charId and charId > 0 then return true end
		-- Fallback: ya spawneado / sin sistema de selector
		if not isPedDead(localPlayer) and getElementInterior(localPlayer) ~= nil then
			local x, y, z = getElementPosition(localPlayer)
			if x and (math.abs(x) + math.abs(y) + math.abs(z)) > 1 then
				return true
			end
		end
		return false
	end

	local function tryApplyStoredWhenInWorld()
		if graphicsApplied then return end
		if not canApplyHeavyGraphics() then return end
		graphicsApplied = true
		applyStoredGraphicsPrefs(true)
		if type(scheduleSzSkyVisualRestore) == "function" then
			scheduleSzSkyVisualRestore()
		end
	end

	addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
		if dataName == "characterID" or dataName == "login:visible" or dataName == "selector:visible" then
			tryApplyStoredWhenInWorld()
		end
	end)

	addEventHandler("sz:licensedLocal", localPlayer, function()
		tryApplyStoredWhenInWorld()
	end)

	-- Inmediato si ya estás en mundo (restart del resource), más reintentos.
	tryApplyStoredWhenInWorld()
	setTimer(tryApplyStoredWhenInWorld, 800, 1)
	setTimer(tryApplyStoredWhenInWorld, 2000, 1)
	setTimer(tryApplyStoredWhenInWorld, 5000, 1)

	local function togglePanel()
		if not szLicensed then
			outputChatBox("[sz_shaders] Esperando validación de licencia…", 255, 180, 80)
			return
		end
		if not GfxPanel then return end
		if GfxPanel.isVisible() then
			GfxPanel.setVisible(false)
		else
			syncPanelFromPrefs(collectGraphicsPrefsFromState())
			GfxPanel.setVisible(true)
		end
	end

	addCommandHandler((CONFIG and CONFIG.command) or "shaders", togglePanel)

	if CONFIG and CONFIG.commandAlias and CONFIG.commandAlias ~= CONFIG.command then
		addCommandHandler(CONFIG.commandAlias, togglePanel)
	end
	addCommandHandler("antilag", togglePanel)

	if CONFIG and CONFIG.key then
		bindKey(CONFIG.key, "down", togglePanel)
	end

	outputChatBox("#00FF00[SZ Shaders] #FFFFFF/" .. tostring((CONFIG and CONFIG.command) or "shaders") .. " — configura tus shaders (se guardan en tu cliente).", 255, 255, 255, true)

	--[[
		Ajuste fino en caliente. La intensidad de la sombra es cuestión de
		gusto, así que se puede mover en vivo en vez de reiniciar el recurso.
	]]
	local function dumpLook(titulo, tabla)
		outputChatBox("#FFC93C[" .. titulo .. "]", 255, 255, 255, true)
		for name, value in pairs(tabla) do
			local shown = type(value) == "table"
				and string.format("%.2f, %.2f, %.2f", value[1], value[2], value[3])
				or string.format("%.3f", value)
			outputChatBox("  #9AA0AC" .. name .. "  #FFFFFF" .. shown, 255, 255, 255, true)
		end
	end

	addCommandHandler("ssaolook", function(_, name, a, b, c)
		if not name then
			dumpLook("SSAO", getSSAOLook())
			outputChatBox("  #9AA0ACUso: #FFFFFF/ssaolook <parametro> <valor>", 255, 255, 255, true)
			return
		end
		local value
		if b and c then
			value = { tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0 }
		else
			value = tonumber(a)
		end
		if value == nil or not setSSAOLook(name, value) then
			outputChatBox("#FF6B6B[SSAO] #FFFFFFParámetro o valor no válido.", 255, 255, 255, true)
			return
		end
		outputChatBox("#00FF00[SSAO] #FFFFFF" .. name .. " actualizado.", 255, 255, 255, true)
	end)

	addCommandHandler("reflook", function(_, name, a)
		if not name then
			dumpLook("Reflejos", getReflectLook())
			outputChatBox("  #9AA0ACUso: #FFFFFF/reflook <parametro> <valor>", 255, 255, 255, true)
			return
		end
		local value = tonumber(a)
		if value == nil or not setReflectLook(name, value) then
			outputChatBox("#FF6B6B[Reflejos] #FFFFFFParámetro o valor no válido.", 255, 255, 255, true)
			return
		end
		outputChatBox("#00FF00[Reflejos] #FFFFFF" .. name .. " actualizado.", 255, 255, 255, true)
	end)
end)

addEvent("switchFxaa", true)
addEventHandler("switchFxaa", resourceRoot, switchFxaa)

addEvent("switchShadows", true)
addEventHandler("switchShadows", resourceRoot, switchShadows)

addEvent("switchSSAO", true)
addEventHandler("switchSSAO", resourceRoot, switchSSAO)

addEvent("switchPedShadows", true)
addEventHandler("switchPedShadows", resourceRoot, switchPedShadows)

addEvent("switchReflections", true)
addEventHandler("switchReflections", resourceRoot, switchReflections)

local WORLD_PREF_KEYS = {
	optSun = true, optMoon = true, optSky = true,
	noClouds = true, noOccl = true, noTrees = true,
}

local function ensurePanelPrefs()
	if not GfxPanel then
		return collectGraphicsPrefsFromState()
	end
	if not GfxPanel.prefs then
		GfxPanel.prefs = collectGraphicsPrefsFromState()
	end
	return GfxPanel.prefs
end

function getGraphicsPrefsForPanel()
	return collectGraphicsPrefsFromState()
end

function getGraphicsDistanceOptionLabels()
	local function labels(list)
		local out = {}
		for i = 1, #list do
			out[i] = list[i][1]
		end
		return out
	end
	return {
		visionIdx = labels(vDistance),
		fogIdx = labels(fDistance),
		pedLodIdx = labels(rpDistance),
		vehLodIdx = labels(rvDistance),
	}
end

function getGraphicsFpsOptions()
	return FPS_LIMIT_OPTIONS or {}
end

function areGraphicsShadersAvailable()
	return (tonumber(dxGetStatus().VideoCardPSVersion) or 0) >= 3
end

function applyGraphicsToggleKey(key, value)
	local prefs = ensurePanelPrefs()
	if not prefs then
		return false
	end
	value = value == true
	prefs[key] = value
	if key == "fxaa" then switchFxaa(value)
	elseif key == "shadows" then switchShadows(value)
	elseif key == "ssao" then switchSSAO(value)
	elseif key == "pedShadows" then switchPedShadows(value)
	elseif key == "reflections" then switchReflections(value)
	elseif key == "boost" and type(optimizeFPS) == "function" then optimizeFPS(value)
	elseif WORLD_PREF_KEYS[key] and type(applyWorldFromPrefs) == "function" then
		applyWorldFromPrefs(prefs)
	end
	if type(persistCurrentGraphicsPrefs) == "function" then
		persistCurrentGraphicsPrefs()
	end
	return true
end

function setGraphicsDistancePref(field, idx)
	local prefs = ensurePanelPrefs()
	if not prefs then
		return false
	end
	prefs[field] = tonumber(idx) or 0
	if type(applyDistancesFromPrefs) == "function" then
		applyDistancesFromPrefs(prefs)
	end
	if type(persistCurrentGraphicsPrefs) == "function" then
		persistCurrentGraphicsPrefs()
	end
	return true
end

function setGraphicsFpsPref(limit)
	limit = tonumber(limit)
	if not limit then
		return false
	end
	if type(applyClientFpsLimit) == "function" then
		applyClientFpsLimit(limit, false)
	end
	local prefs = ensurePanelPrefs()
	if prefs then
		prefs.fpsLimit = limit
		if type(persistCurrentGraphicsPrefs) == "function" then
			persistCurrentGraphicsPrefs()
		end
	end
	return true
end

addEventHandler("onClientResourceStop", resourceRoot, function()
	if GfxPanel and GfxPanel.forceClose then
		GfxPanel.forceClose()
	end
	disableAllResourceEffects(true)
	resetAdvancedOptimizationSettings()
end)
