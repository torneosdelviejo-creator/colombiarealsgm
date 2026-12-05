--[[
	sz_sky en Stratum RP — mismo diseño visual del resource original.
	Del pack SkyBoX solo: coronastar (estrellas) y sin luna (evita bugs).
]]

CONFIG = {
	command = "szsky",
	tickMs = 2000,
	blendMs = 2000,
	manageWeather = true,
	defaultQuality = "hd",

	stars = {
		enabled = true,
		count = 121,
		minSize = 1,
		maxSize = 2,
		alpha = 210,
		distance = 800,
		refDist = 70,
		refSize = 0.55,
		frameSkip = 2,
		maxDraw = 48,
		texture = "textures/coronastar.png",
		additive = true,
	},

	moon = {
		glow = false,
		killSunAtNight = true,
		nightFog = 580,
	},

	vision = {
		heatHaze = 0,
		maxSkyBoost = 24,
		skyBoostPerMeter = 0.038,
	},

	hd = {
		makeAngular = true,
		fadeEffect = true,
		skyVis = 0.48,
		colorAdd = -0.04,
		colorPow = 1.45,
		objScale = 100,
		shadScale = { 1, 1, 1 },
		domeBaseZ = 80,
		domeAltThreshold = 200,
		posMs = 200,
		moveEps = 2.5,
		interiorCheckMs = 800,
		modelID = 15057,
		textureFormat = "argb",
		-- Mismo JPG día y noche (tint noche) = diseño original sz_sky
		dayTexture = "textures/skydome.jpg",
		nightTexture = "textures/skydome.jpg",
		dimNativeSun = true,
		killSunWhenVisible = true,
		useCielorealAlpha = true,
		maxDayAlpha = 1.0,
		horizonBott = { 95, 125, 155 },
		dayFog = 0.97,
		dayFarClip = 2000,
		nightAlpha = 0.5,
		nightColorAdd = -0.58,
		nightColorPow = 2.45,
		nightSkyVis = 0.42,
		nightFadeEffect = true,
	},
}
