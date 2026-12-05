--[[
	Un solo resource para los vehículos de bloques (reemplazo de ID GTA).
	Los custom de newmodels (80000+) siguen en crp_vehicle_models /mods.

	Para agregar un carro:
	  1. Pon ID.dff y ID.txd en bloques/<categoria>/
	  2. Decláralos en meta.xml con download="false"
	  3. Suma el ID en el bloque de abajo
	Para apagar una categoría entera: enabled = false
]]

VehBloques = {
	-- Distancia de dibujo. Más alto se ve más lejos y gasta más.
	lod = 280,
	-- Pausa entre un carro y el siguiente, y entre una categoría y la otra.
	modelGapMs = 220,
	blockGapMs = 800,
	-- Espera a que el jugador entre antes de empezar a bajar modelos.
	startDelayMs = 1500,
	-- Carga en segundo plano. No usa el modo forzado del motor.
	async = true,
	autoload = true,

	blocks = {
		{
			id = "concesionario",
			enabled = true,
			models = {
				400, 401, 402, 404, 419, 422, 442, 467, 479, 480, 491, 516,
				529, 540, 543, 551, 554, 555, 558, 560, 566, 573, 580, 587, 589, 600, 603,
			},
		},
		{
			id = "vip",
			enabled = true,
			models = { 409, 410, 411, 415, 424, 429, 457, 458, 494, 496, 517, 561 },
		},
		{
			id = "motos",
			enabled = true,
			models = { 461, 462, 463, 468, 521, 522, 581, 586 },
		},
		{
			id = "aereos",
			enabled = true,
			models = { 487 },
		},
		{
			id = "facciones",
			enabled = true,
			-- Algunos DFF de facción traen el header corrido. Solo se repara el header.
			-- Si aun así no entra, se omite. Nunca se fuerza el replace.
			patch = true,
			models = { 412, 413, 420, 428, 431, 456, 482, 498, 499, 508 },
		},
		{
			id = "pd",
			enabled = true,
			models = { 427, 497, 528, 596, 598 },
		},
		{
			id = "militares",
			enabled = true,
			models = { 470, 490 },
		},
		{
			id = "ems",
			enabled = true,
			models = { 416 },
		},
		{
			id = "mecanico",
			enabled = true,
			models = { 525 },
		},
		{
			id = "trabajos",
			enabled = true,
			models = { 408 },
		},
		{
			id = "exclusivos",
			enabled = true,
			models = { 451, 478, 492, 495, 505, 507, 546, 550, 565 },
		},
	},
}
