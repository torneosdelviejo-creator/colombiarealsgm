--[[
    Configuración del sistema de Airdrop.
    Editar aquí valores como posiciones, tiempo entre airdrops, recompensas, etc.
]]

AirdropConfig = {}

-- Tiempo entre airdrops automáticos (milisegundos). 20 minutos por defecto.
AirdropConfig.spawnIntervalMs = 20 * 60 * 1000

-- Duración de la barra de progreso (segundos) para reclamarlo.
AirdropConfig.claimSeconds = 120

-- Distancia máxima entre el jugador y el marker para validar el reclamo.
AirdropConfig.maxClaimDistance = 5

-- Modelo del objeto que cae (2919 = caja militar).
AirdropConfig.objectModel = 2919

-- Modelo del blip y radio visible (icono 2 = caja en GTA SA).
AirdropConfig.blipIcon = 2
AirdropConfig.blipVisibleDistance = 300

-- Posiciones posibles donde puede caer el airdrop.
AirdropConfig.positions = {

	{ 1195.400390625, -2332.5166015625, 14.439569473267 },
	{ 1975.3583984375, -1234.6650390625, 20.046875 },
	{ 2221.6005859375, -2682.0810546875, 13.540906906128 },
}

-- Recompensas que se entregan al reclamarlo.
-- En cada reclamo se rola una cantidad aleatoria entre minQty y maxQty para cada slot,
-- así el botín es variado pero respeta los máximos definidos.
--
--   itemID  29 = arma         → give(player, 29, weaponID, nombre, balas)
--   itemID  43 = cargador     → give(player, 43, weaponID, nombre, balas)
--   balas → munición que carga cada unidad entregada (ver balasCargador en shops/shop.lua).
--
AirdropConfig.rewardSlots = {
	{
		name      = "Colt 45",
		itemID    = 29,
		weaponID  = 22,
		balas     = 12,
		minQty    = 1,
		maxQty    = 3,
	},
	{
		name      = "Uzi",
		itemID    = 29,
		weaponID  = 28,
		balas     = 50,
		minQty    = 1,
		maxQty    = 2,
	},
	{
		name      = "Cargador Colt 45",
		itemID    = 43,
		weaponID  = 22,
		balas     = 12,
		minQty    = 2,
		maxQty    = 5,
	},
	{
		name      = "Cargador Uzi",
		itemID    = 43,
		weaponID  = 28,
		balas     = 50,
		minQty    = 1,
		maxQty    = 3,
	},
}

-- Texto de aviso al spawnear el airdrop.
AirdropConfig.spawnTitle   = "Info"
AirdropConfig.spawnMessage = "ILEGALES: diríjanse al blip para reclamar el Airdrop."

-- Opciones visuales del marker (dx_world_markers).
-- Se dibuja un texto flotante + aura circular en el suelo.
AirdropConfig.worldMarker = {
	label            = "AIRDROP",          -- Texto flotante.
	labelScale       = 1.4,
	labelColor       = { 255, 230, 90, 255 },
	auraRGB          = { 255, 200, 50 },    -- Color del aura del suelo.
	maxDrawDist      = 70,                  -- Distancia máxima para verlo.
	floorAuraDist    = 40,                  -- Distancia para que aparezca el aura del suelo.
	showFloorAura    = true,
	zOffset          = 1.4,                 -- Altura del texto sobre el marker.
	bounce           = 0.30,                -- Pequeño rebote vertical.
	floorRadius      = 1.6,
	floorRadiusPulse = 0.35,
	rotationSpeed    = 1.0,
}
