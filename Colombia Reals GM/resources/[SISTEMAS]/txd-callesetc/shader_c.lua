--[[
  txd-callesetc — replace de texturas de calles/terreno (optimizado)
  - DDS (DXT, carga por lotes)
  - 1 textura → 1 shader (sin reutilizar mal gTexture)
  - maxDistance: no aplica en todo el mapa
  - Carga por lotes: evita spike de CPU al conectar
]]

local MAX_DISTANCE = 160
local BATCH_SIZE = 2
local BATCH_MS = 60
local SHADER_FILE = "shader.fx"

local active = {} -- { tex=, shader=, worlds= }
local worldOwner = {} -- worldName → shader aplicado
local loadTimer = nil
local queueIndex = 1

-- Cada entrada: DDS + world texture names
local REPLACEMENTS = {
	-- ANDENES primero: adoquín (38).
	{
		file = "dds/38.dds",
		worlds = {
			"plaintarmac1", "dockpave_256", "ws_nicepave", "sidelatino1_LAe", "LAroad_offroad1",
			"kbpavement_test", "vegaspavement2_256", "blendpavement2b_256", "vegasdirtypave2_256",
			"pavebsand256", "sidewalk4_LAe", "sidewgrass2", "sidewgrass_fuked",
			"sidewgrass5", "sidewgrass3", "sidewgrass1", "starpave_law", "starpaveb_law",
			"sf_pave2", "sf_pave6", "sf_pave3", "sf_pave4", "sf_pave5", "craproad5_LAe",
			"craproad6_LAe", "LAroad_centre1", "vegasdirtypave1_256", "nicepavegras_LA",
			"brickred2", "indund_64", "kbpavementblend", "Newpavement", "backalley1_LAe",
			-- Franjas junto al andén (antes iban a 36 = césped)
			"sjmhoodlawn41", "sjmhoodlawn42",
		},
	},
	{
		file = "dds/1.dds",
		worlds = {
			"des_ripplsand", "des_dirt1", "des_rocky1_dirt1", "des_scrub1_dirt1", "des_scrub1",
			"desstones_dirt1", "des_dirt2dedgrass", "des_dirt2", "des_dirtgravel", "des_dirt2blend",
			"des_rocky1", "des_roadedge1", "des_roadedge2", "des_oldrunwayblend",
			"desertstones256", "grasstype5", "grasstype5_dirt", "grasslong256", "desgreengrass",
			"sw_grass01", "sw_grass01a", "yardgrass1", "grasstype7", "grassdeadbrn256",
			"desgreengrassmix", "desertgryard256", "desgrassbrn", "des_grass2scrub",
			"des_scrub1_dirt1b", "des_scrub1_dirt1a", "bow_church_grass_gen", "grassdead1",
			"forestfloor256", "forestfloorblendded", "forestfloor256_blenddirt", "grasstype10",
			"grass10_stones256", "grass10des_dirt2", "grasstype510", "grasstype510_10", "grass10dirt",
			"forestfloor256mudblend", "ws_patchygravel", "grasstype4", "ws_traingravelblend",
			"forestfloorgrass", "des_dirt1grass", "grasstype5_desdirt", "des_grass2dirt1",
			"blendrock2grgrass", "sfn_rocktbrn128", "sfn_rockhole", "sfn_grass1", "grass_128hv",
			"grassdead1blnd", "desertgravelgrass256", "grassbrn2rockbrn", "greyground2sand",
			"grassgrnbrn256", "desertgryard256grs2", "grasstype5_4", "brngrss2stones",
			"desgrassbrn_grn", "desgrasandblend", "hiwayinside4_256", "redcliffroof_LA", "grasstype3",
		},
	},
	{
		file = "dds/2.dds",
		worlds = {
			"des_dirttrack1", "des_dirttrack1r", "tar_1line256hvtodirt", "des_dirttrackl",
			"des_dirt2track", "des_dirt2 trackl",
		},
	},
	{
		file = "dds/36.dds",
		worlds = { "macpath_lae" },
	},
	{
		file = "dds/redclifftop256.dds",
		worlds = { "redclifftop256" },
	},
	{
		file = "dds/macbrij2_LAe.dds",
		worlds = {
			"macbrij2_LAe", "comptwall30", "BLOCK", "macbrij1_LAe", "pierdoor02_law",
			"pierdoor01_law", "BLOCK2", "concreteblock_256", "ws_sub_pen_conc",
		},
	},
	{
		file = "dds/20.dds",
		worlds = { "sw_stonesgrass", "stones256" },
	},
	{
		file = "dds/21.dds",
		worlds = { "desertgravelgrassroad" },
	},
	{
		file = "dds/24.dds",
		worlds = { "rocktbrn128", "cs_rockdetail2", "cw2_mountrock" },
	},
	{
		file = "dds/dt_road_stoplinea.dds",
		worlds = { "dt_road_stoplinea" },
	},
	{
		file = "dds/72.dds",
		worlds = { "sw_sandgrass" },
	},
	{
		file = "dds/49.dds",
		worlds = { "grassdirtblend", "roadblendcunt", "greyground256", "forest_rocks" },
	},
	{
		file = "dds/58.dds",
		worlds = { "sfncn_rockgrass3" },
	},
	{
		file = "dds/29.dds",
		worlds = {
			"vgs_rockmid1a", "vgs_rockbot1a", "rocktq128_forestblend", "rocktq128",
			"rock_country128", "rocktq128_dirt", "rocktq128blender", "rocktq128_grass4blend",
			"sw_stones", "des_redrockmid", "des_redrockbot", "des_yelrock", "des_dirt2gygrass",
		},
	},
	{
		file = "dds/vegasdirtyroad3_256.dds",
		worlds = { "vegasdirtyroad3_256" },
	},
	{
		file = "dds/32.dds",
		worlds = { "dirttracksgrass256", "sw_farmroad01" },
	},
	{
		file = "dds/565.dds",
		worlds = { "des_dirttrackx" },
	},
	{
		file = "dds/64.dds",
		worlds = { "sam_camo", "bonyrd_skin2" },
	},
	{
		file = "dds/73.dds",
		worlds = { "waterclear256" },
	},
	{
		file = "dds/iron.dds",
		worlds = { "iron" },
	},
	{
		-- Solo el nombre nativo: este DDS es césped con bordes, no sirve para andenes.
		file = "dds/pavemiddirt_law.dds",
		worlds = { "pavemiddirt_law" },
	},
	{
		file = "dds/LAcreamwall1.dds",
		worlds = { "LAcreamwall1" },
	},
	{
		file = "dds/Tar_1line256HVblend2.dds",
		worlds = {
			"Tar_1line256HVblend2", "Tar_1line256HVblenddrt", "Tar_1line256HVblenddrtdot",
			"Tar_1line256HVgtravel", "Tar_1line256HVlightsand", "Tar_lineslipway",
			"Tar_venturasjoin", "conc_slabgrey_256128", "Tar_1line256HVblend",
		},
	},
	{
		file = "dds/snpedtest1BLND.dds",
		worlds = { "ws_freeway3blend", "snpedtest1BLND" },
	},
	{
		file = "dds/desert_1line256.dds",
		worlds = { "desert_1line256", "desert_1linetar", "roaddgrassblnd" },
	},
	{
		file = "dds/crossing2_law.dds",
		worlds = { "crossing2_law", "lasunion994", "motocross_256" },
	},
	{
		file = "dds/crossing_law.dds",
		worlds = { "crossing_law", "crossing_law2", "crossing_law3", "sf_junction5" },
	},
	{
		file = "dds/Tar_freewyleft.dds",
		worlds = { "Tar_freewyleft" },
	},
	{
		file = "dds/Tar_freewyright.dds",
		worlds = { "Tar_freewyright" },
	},
	{
		file = "dds/Tar_1line256HV.dds",
		worlds = { "Tar_1line256HV", "Tar_1linefreewy", "des_1line256", "des_1lineend", "des_1linetar" },
	},
	{
		file = "dds/sf_junction2.dds",
		worlds = { "sf_junction2" },
	},
	{
		file = "dds/vegastriproad1_256.dds",
		worlds = {
			"vegastriproad1_256", "ws_freeway3", "cuntroad01_law", "roadnew4blend_256",
			"sf_road5", "sl_roadbutt1", "snpedtest1",
		},
	},
	{
		file = "dds/sl_freew2road1.dds",
		worlds = { "sl_freew2road1", "snpedtest1blend", "ws_carpark3" },
	},
	{
		file = "dds/cos_hiwaymid_256.dds",
		worlds = { "cos_hiwaymid_256", "craproad1_LAe", "cos_hiwayout_256" },
	},
	{
		file = "dds/hiwayend_256.dds",
		worlds = { "hiwayend_256", "hiwaymidlle_256", "vegasroad2_256" },
	},
	{
		file = "dds/roadnew4_256.dds",
		worlds = {
			"roadnew4_256", "roadnew4_512", "vegasroad1_256", "dt_road", "vgsN_road2sand01",
			"hiwayoutside_256", "vegasdirtyroad1_256", "vegasdirtyroad2_256", "vegasroad3_256",
		},
	},
	{
		file = "dds/sf_junction1.dds",
		worlds = { "sf_junction1", "sf_junction3" },
	},
	{
		file = "dds/des_oldrunway.dds",
		worlds = { "des_oldrunway", "des_panelconc" },
	},
	{
		file = "dds/sf_tramline2.dds",
		worlds = { "sf_tramline2", "sf_tramline", "tramline2" },
	},
}

local function destroyAll()
	if isTimer(loadTimer) then
		killTimer(loadTimer)
	end
	loadTimer = nil
	for i = 1, #active do
		local e = active[i]
		if e then
			if isElement(e.shader) then
				destroyElement(e.shader)
			end
			if isElement(e.tex) then
				destroyElement(e.tex)
			end
		end
	end
	active = {}
	worldOwner = {}
	queueIndex = 1
end

local function loadTexture(path, fallback)
	local tex = nil
	if type(path) == "string" and fileExists(path) then
		tex = dxCreateTexture(path)
	end
	if isElement(tex) then
		return tex, path
	end
	if type(fallback) == "string" and fileExists(fallback) then
		tex = dxCreateTexture(fallback)
		if isElement(tex) then
			outputDebugString("[txd-callesetc] Fallback textura: " .. tostring(path) .. " → " .. fallback, 2)
			return tex, fallback
		end
	end
	return nil, nil
end

local function applyOne(entry)
	if type(entry) ~= "table" or type(entry.file) ~= "string" then
		return false
	end

	local tex = loadTexture(entry.file, entry.fallback)
	if not isElement(tex) then
		outputDebugString("[txd-callesetc] No se pudo cargar: " .. tostring(entry.file), 2)
		return false
	end

	-- priority 0, maxDistance, layered false, solo world
	local shader = dxCreateShader(SHADER_FILE, 0, MAX_DISTANCE, false, "world")
	if not isElement(shader) then
		destroyElement(tex)
		outputDebugString("[txd-callesetc] No se pudo crear shader para: " .. entry.file, 2)
		return false
	end

	dxSetShaderValue(shader, "gTexture", tex)
	local worlds = entry.worlds or {}
	for i = 1, #worlds do
		local name = worlds[i]
		local prev = worldOwner[name]
		if isElement(prev) then
			engineRemoveShaderFromWorldTexture(prev, name)
		end
		-- appendLayers=false: reemplaza, no apila césped encima del adoquín
		engineApplyShaderToWorldTexture(shader, name, nil, false)
		worldOwner[name] = shader
	end

	active[#active + 1] = { tex = tex, shader = shader, worlds = worlds }
	return true
end

local function processBatch()
	-- Pausar si volvió al login/selector (p. ej. cambio de PJ)
	if getElementData(localPlayer, "login:visible") or getElementData(localPlayer, "selector:visible") then
		return
	end
	local n = 0
	while queueIndex <= #REPLACEMENTS and n < BATCH_SIZE do
		applyOne(REPLACEMENTS[queueIndex])
		queueIndex = queueIndex + 1
		n = n + 1
	end
	if queueIndex > #REPLACEMENTS then
		if isTimer(loadTimer) then
			killTimer(loadTimer)
		end
		loadTimer = nil
	end
end

local function startLoading()
	if #active > 0 or (loadTimer and isTimer(loadTimer)) then
		return
	end
	if not fileExists(SHADER_FILE) then
		outputDebugString("[txd-callesetc] Falta shader.fx", 1)
		return
	end
	queueIndex = 1
	processBatch()
	if queueIndex <= #REPLACEMENTS then
		loadTimer = setTimer(processBatch, BATCH_MS, 0)
	end
end

-- No cargar en login/selector: pelea CPU/RAM y causa parpadeo/delay al entrar.
local function canLoadWorldTextures()
	if getElementData(localPlayer, "login:visible") then
		return false
	end
	if getElementData(localPlayer, "selector:visible") then
		return false
	end
	local charId = tonumber(getElementData(localPlayer, "characterID"))
	return charId and charId > 0
end

local function tryStartWhenReady()
	if canLoadWorldTextures() then
		startLoading()
	end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	-- Si ya tiene PJ (reconnect raro), cargar; si no, esperar spawn.
	tryStartWhenReady()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName == "characterID" or dataName == "login:visible" or dataName == "selector:visible" then
		tryStartWhenReady()
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, destroyAll)
