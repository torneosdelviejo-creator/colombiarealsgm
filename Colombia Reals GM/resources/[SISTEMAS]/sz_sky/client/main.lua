--[[
	Nucleo sz_sky: nativos reales + weather/nubes + estrellas DX de noche.
]]

local enabled = true
local qualityKey = "medium"
local lastPeriod = nil
local tickTimer = nil
local blendTimer = nil
local previewLocked = false
local previewIndex = 1
local savedWeather = nil

local current = nil
local blendFrom, blendTo, blendStart, blendDur

local function getHourFloat()
	local h, m = getTime()
	return (h or 12) + (m or 0) / 60
end

local function detectPeriod(t)
	if t >= 5.0 and t < 6.0 then
		return "dawn"
	elseif t >= 6.0 and t < 8.0 then
		return "morning"
	elseif t >= 8.0 and t < 16.5 then
		return "day"
	elseif t >= 16.5 and t < 18.0 then
		return "golden"
	elseif t >= 18.0 and t < 18.75 then
		return "sunset"
	elseif t >= 18.75 and t < 19.5 then
		return "bluehour"
	end
	return "night"
end

local function q()
	return SKY_QUALITY[qualityKey] or SKY_QUALITY.medium
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function lerpRGB(a, b, t)
	return { lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t) }
end

local function copyPreset(p)
	return {
		skyTop = { p.skyTop[1], p.skyTop[2], p.skyTop[3] },
		skyBottom = { p.skyBottom[1], p.skyBottom[2], p.skyBottom[3] },
		sunCore = { p.sunCore[1], p.sunCore[2], p.sunCore[3] },
		sunCorona = { p.sunCorona[1], p.sunCorona[2], p.sunCorona[3] },
		sunSize = p.sunSize or 1,
		moonSize = p.moonSize or 0,
		fog = p.fog or 300,
		farClip = p.farClip or 1200,
		clouds = p.clouds ~= false,
		stars = p.stars and true or false,
		weather = p.weather,
		hdAlpha = p.hdAlpha or 1,
		hdNight = p.hdNight and true or false,
		label = p.label,
	}
end

local function mixPresets(a, b, t)
	return {
		skyTop = lerpRGB(a.skyTop, b.skyTop, t),
		skyBottom = lerpRGB(a.skyBottom, b.skyBottom, t),
		sunCore = lerpRGB(a.sunCore, b.sunCore, t),
		sunCorona = lerpRGB(a.sunCorona, b.sunCorona, t),
		sunSize = lerp(a.sunSize, b.sunSize, t),
		moonSize = lerp(a.moonSize, b.moonSize, t),
		fog = lerp(a.fog, b.fog, t),
		farClip = lerp(a.farClip, b.farClip, t),
		clouds = t < 0.5 and a.clouds or b.clouds,
		stars = t < 0.5 and a.stars or b.stars,
		weather = t < 0.5 and a.weather or b.weather,
		hdAlpha = lerp(a.hdAlpha or 1, b.hdAlpha or 1, t),
		hdNight = t < 0.5 and a.hdNight or b.hdNight,
		label = b.label,
	}
end

local function applyVisual(state)
	local flags = q()
	current = state
	local hdOn = flags.hd and SzSkyHD and SzSkyHD.isEnabled and SzSkyHD.isEnabled()

	local isNightish = state.hdNight or state.stars == true or (state.moonSize or 0) > 0.35
	local hdAlpha = state.hdAlpha
	if hdAlpha == nil then
		hdAlpha = isNightish and ((CONFIG.hd and CONFIG.hd.nightAlpha) or 0.55) or 1
	end
	-- De noche: skydome ON (nubes JPG). De dia: curva cieloreal.
	if isNightish then
		if CONFIG.hd and CONFIG.hd.nightAlpha then
			hdAlpha = math.min(hdAlpha, CONFIG.hd.nightAlpha)
		end
		hdAlpha = math.max(hdAlpha, state.hdAlpha or 0.35)
	else
		if hdOn and CONFIG.hd and CONFIG.hd.useCielorealAlpha then
			local h, m = getTime()
			hdAlpha = math.min(hdAlpha, SzSkyHD.computeCielorealAlpha(h, m))
		end
		if CONFIG.hd and CONFIG.hd.maxDayAlpha then
			hdAlpha = math.min(hdAlpha, CONFIG.hd.maxDayAlpha)
		end
	end

	local hdVisible = hdOn and hdAlpha > 0.08

	if flags.sky then
		local a, b = state.skyTop, state.skyBottom
		setSkyGradient(a[1], a[2], a[3], b[1], b[2], b[3])
		if SzSkyVision then
			SzSkyVision.applySky(state, isNightish)
		end
	end

	if SzSkyVision then
		SzSkyVision.applyEffects(isNightish)
	end

	if flags.sun then
		if hdVisible and CONFIG.hd and CONFIG.hd.killSunWhenVisible then
			setSunSize(0)
			setSunColor(0, 0, 0, 0, 0, 0)
		elseif isNightish and CONFIG.moon and CONFIG.moon.killSunAtNight then
			setSunSize(0)
			setSunColor(0, 0, 0, 0, 0, 0)
		else
			local c, o = state.sunCore, state.sunCorona
			setSunColor(c[1], c[2], c[3], o[1], o[2], o[3])
			setSunSize(state.sunSize or 1)
		end
	end

	-- Luna nativa apagada (la custom se eliminó por bugs)
	setMoonSize(0)

	if flags.fog then
		local fog = state.fog or 300
		if isNightish and CONFIG.moon and CONFIG.moon.nightFog then
			fog = math.max(fog, CONFIG.moon.nightFog)
		end
		local fcForFog = state.farClip or 1200
		if isNightish and SzSkyAltitude then
			fcForFog = SzSkyAltitude.farClipFor(fcForFog)
			fog = SzSkyAltitude.fogFor(fog, fcForFog)
		end
		-- Dia: dayFog si es <=1 = ratio del farClip; si >1 = metros minimos.
		-- Niebla casi al far clip = sin banda en el fondo del mar/campo.
		if hdVisible and not isNightish and CONFIG.hd then
			local dayFc = state.farClip or 2000
			if CONFIG.hd.dayFarClip then
				dayFc = math.min(dayFc, CONFIG.hd.dayFarClip)
			end
			local df = CONFIG.hd.dayFog
			local minClear
			if type(df) == "number" and df > 0 and df <= 1 then
				minClear = math.floor(dayFc * df)
			else
				minClear = df or math.floor(dayFc * 0.97)
			end
			fog = math.max(fog, minClear)
			fog = math.min(fog, dayFc * 0.985)
		end
		setFogDistance(fog)
	end

	if flags.farClip and state.farClip then
		local fc = state.farClip
		if hdVisible and not isNightish and CONFIG.hd and CONFIG.hd.dayFarClip then
			fc = math.min(fc, CONFIG.hd.dayFarClip)
		end
		if isNightish and SzSkyAltitude then
			fc = SzSkyAltitude.farClipFor(fc)
		elseif SzSkyAltitude then
			local _, _, pz = getElementPosition(localPlayer)
			if pz and pz > 90 then
				fc = math.max(fc, SzSkyAltitude.farClipFor(fc))
			end
		end
		setFarClipDistance(fc)
		if flags.fog then
			if isNightish and SzSkyAltitude then
				setFogDistance(SzSkyAltitude.fogFor(state.fog or 300, fc))
			elseif not isNightish and hdVisible and CONFIG.hd then
				local df = CONFIG.hd.dayFog
				local minClear
				if type(df) == "number" and df > 0 and df <= 1 then
					minClear = math.floor(fc * df)
				else
					minClear = df or math.floor(fc * 0.97)
				end
				local fog = math.max(state.fog or 300, minClear)
				setFogDistance(math.min(fog, fc * 0.985))
			end
		end
	end

	setCloudsEnabled(false)
	setBirdsEnabled(false)

	if (CONFIG.manageWeather ~= false) and flags.weather and state.weather ~= nil then
		setWeather(state.weather)
	end

	-- Estrellas DX encima del skydome (aunque haya nubes JPG)
	local wantStars = flags.stars and state.stars and (CONFIG.stars and CONFIG.stars.enabled ~= false)
	if SzSkyStars then
		SzSkyStars.setActive(wantStars)
	end


	if hdOn then
		SzSkyHD.syncFromPreset(state, hdAlpha)
	end
end

local function stopBlend()
	if blendTimer and isTimer(blendTimer) then
		killTimer(blendTimer)
	end
	blendTimer = nil
	blendFrom, blendTo, blendStart, blendDur = nil, nil, nil, nil
end

local function startBlend(toPreset)
	local dur = (CONFIG and CONFIG.blendMs) or 0
	local target = copyPreset(toPreset)

	if dur <= 0 or not current then
		stopBlend()
		applyVisual(target)
		return
	end

	blendFrom = copyPreset(current)
	blendTo = target
	blendStart = getTickCount()
	blendDur = dur

	if blendTimer and isTimer(blendTimer) then
		killTimer(blendTimer)
	end
	blendTimer = setTimer(function()
		if not enabled or not blendFrom or not blendTo then
			stopBlend()
			return
		end
		local t = (getTickCount() - blendStart) / blendDur
		if t >= 1 then
			applyVisual(blendTo)
			stopBlend()
			return
		end
		t = t * t * (3 - 2 * t)
		applyVisual(mixPresets(blendFrom, blendTo, t))
	end, 100, 0)
end

local function applyPeriod(period, force)
	local preset = SKY_PRESETS[period]
	if not preset then
		return
	end
	if not force and period == lastPeriod then
		return
	end
	lastPeriod = period
	startBlend(preset)
	outputDebugString(("[sz_sky] %s | q=%s | weather=%s | clouds=%s | stars=%s"):format(
		preset.label or period,
		qualityKey,
		tostring(preset.weather),
		tostring(preset.clouds),
		tostring(preset.stars)
	), 3)
end

local function syncHdLayer()
	local flags = q()
	if flags.hd then
		if SzSkyHD and not SzSkyHD.isEnabled() then
			SzSkyHD.start()
		end
		if current and SzSkyHD then
			SzSkyHD.syncFromPreset(current, current.hdAlpha)
		end
	else
		if SzSkyHD and SzSkyHD.isEnabled() then
			SzSkyHD.stop()
		end
	end
end

local function tick()
	if not enabled or previewLocked then
		return
	end
	applyPeriod(detectPeriod(getHourFloat()), false)
	if current and SzSkyAltitude and CONFIG then
		local nightish = current.hdNight or current.stars
		if nightish then
			SzSkyAltitude.syncAtmosphere(true, CONFIG.moon and CONFIG.moon.nightFog, current.farClip)
		end
	end
end

local function startTicker()
	if tickTimer and isTimer(tickTimer) then
		killTimer(tickTimer)
	end
	tickTimer = setTimer(tick, (CONFIG and CONFIG.tickMs) or 1000, 0)
end

local function stopTicker()
	if tickTimer and isTimer(tickTimer) then
		killTimer(tickTimer)
	end
	tickTimer = nil
	stopBlend()
end

local function resetNatives()
	resetSkyGradient()
	resetSunColor()
	resetSunSize()
	resetMoonSize()
	resetFogDistance()
	resetFarClipDistance()
	setCloudsEnabled(true)
	setBirdsEnabled(true)
	if savedWeather ~= nil then
		setWeather(savedWeather)
		savedWeather = nil
	end
	if SzSkyStars then
		SzSkyStars.stop()
	end
	lastPeriod = nil
	current = nil
end

function SzSky_SetEnabled(on)
	enabled = on and true or false
	if enabled then
		if savedWeather == nil then
			savedWeather = getWeather()
		end
		lastPeriod = nil
		previewLocked = false
		syncHdLayer()
		applyPeriod(detectPeriod(getHourFloat()), true)
		startTicker()
		outputChatBox("[sz_sky] ON — " .. ((SKY_QUALITY[qualityKey] and SKY_QUALITY[qualityKey].label) or qualityKey), 120, 200, 255)
	else
		stopTicker()
		if SzSkyHD then
			SzSkyHD.stop()
		end
		resetNatives()
		outputChatBox("[sz_sky] OFF", 255, 180, 100)
	end
end

function SzSky_SetQuality(key)
	if not SKY_QUALITY[key] then
		return false
	end
	qualityKey = key
	lastPeriod = nil
	if enabled then
		syncHdLayer()
		applyPeriod(lastPeriod or detectPeriod(getHourFloat()), true)
	end
	outputChatBox("[sz_sky] " .. (SKY_QUALITY[key].label or key), 120, 200, 255)
	return true
end

function SzSky_GetState()
	return {
		enabled = enabled,
		quality = qualityKey,
		period = lastPeriod,
		hour = getHourFloat(),
		hd = SzSkyHD and SzSkyHD.isEnabled() or false,
		preview = previewLocked,
		stars = SzSkyStars and SzSkyStars.isActive() or false,
		weather = getWeather(),
	}
end

--- Reaplica cielo/niebla/farclip/luna/skydome (p.ej. tras /fpsboost de sz_shaders).
function SzSky_ReapplyVisuals(silent)
	if not enabled then
		return false
	end
	syncHdLayer()
	local period = lastPeriod or detectPeriod(getHourFloat())
	local preset = SKY_PRESETS[period]
	if not preset then
		return false
	end
	-- Forzar apply sin blend (inmediato, para ganar al boost)
	local oldBlend = CONFIG and CONFIG.blendMs
	if CONFIG then
		CONFIG.blendMs = 0
	end
	lastPeriod = nil
	applyPeriod(period, true)
	if CONFIG and oldBlend ~= nil then
		CONFIG.blendMs = oldBlend
	end
	if current and SzSkyAltitude then
		local nightish = current.hdNight or current.stars
		if nightish then
			SzSkyAltitude.syncAtmosphere(true, CONFIG.moon and CONFIG.moon.nightFog, current.farClip)
		end
	end
	if not silent then
		outputDebugString("[sz_sky] Visuales reaplicados (compat boost)", 3)
	end
	return true
end

function SzSky_Preview(period)
	period = period and string.lower(period) or nil
	if not period or not SKY_PRESETS[period] then
		return false
	end
	if not enabled then
		SzSky_SetEnabled(true)
	end

	previewLocked = true
	local hm = SKY_PREVIEW_HOURS and SKY_PREVIEW_HOURS[period]
	if hm then
		setTime(hm[1], hm[2] or 0)
	end

	local oldBlend = CONFIG.blendMs
	CONFIG.blendMs = 600
	lastPeriod = nil
	applyPeriod(period, true)
	CONFIG.blendMs = oldBlend

	local p = SKY_PRESETS[period]
	outputChatBox(("[sz_sky] Preview: %s | weather=%s clouds=%s stars=%s"):format(
		p.label or period, tostring(p.weather), tostring(p.clouds), tostring(p.stars)
	), 180, 220, 255)
	outputChatBox("Siguiente: /szsky next   |   Liberar: /szsky auto", 140, 160, 180)
	return true
end

function SzSky_PreviewNext()
	local order = SKY_PERIOD_ORDER
	previewIndex = (previewIndex % #order) + 1
	return SzSky_Preview(order[previewIndex])
end

function SzSky_PreviewAuto()
	previewLocked = false
	lastPeriod = nil
	if enabled then
		applyPeriod(detectPeriod(getHourFloat()), true)
	end
	outputChatBox("[sz_sky] Auto — sigue la hora del servidor", 120, 200, 160)
	return true
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	local ciel = getResourceFromName("cieloreal")
	if ciel and getResourceState(ciel) == "running" then
		pcall(function()
			exports.cieloreal:setSkyboxEnabled(false)
		end)
		outputDebugString("[sz_sky] cieloreal skydome OFF (conflicto evitado)", 3)
	end
	local q0 = (CONFIG and CONFIG.defaultQuality) or "hd"
	SzSky_SetQuality(q0)
	SzSky_SetEnabled(true)
	outputChatBox("[sz_sky] Stratum — diseño original + estrellas (sin luna)", 160, 200, 255)
	outputChatBox("/szsky day  |  /szsky night  |  /szsky next", 140, 160, 180)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	stopTicker()
	if SzSkyHD then
		SzSkyHD.stop()
	end
	resetNatives()
end)

addEventHandler("onClientMinuteChange", root, function()
	if enabled then
		tick()
	end
end)
