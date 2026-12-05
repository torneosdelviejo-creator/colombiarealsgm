settings = {
	-- Tiempo (segundos) que tarda en conquistar un area
	time_to_capture = (MiscV2 and MiscV2.conquistas and MiscV2.conquistas.time_to_capture) or 185,
	-- Miembros de la faccion conectados para iniciar conquista
	members_to_capture = (MiscV2 and MiscV2.conquistas and MiscV2.conquistas.members_to_capture) or 3,
	-- Segundos manteniendo el spray para pintar (sprite colocacion fac)
	spray_hold_time = 10,
	-- Segundos manteniendo el spray para destruir/limpiar graffiti
	spray_erase_time = 15,
	-- Espera (segundos) tras pulsar BORRAR antes de poder sprayear
	spray_clean_wait_time = 3,
	-- Distancia (metros) para mostrar el pin 3D del graffiti
	graffiti_pin_distance = 10,
	-- Escala base del graffiti al pintar
	graffiti_scale_default = 1.0,
	graffiti_scale_min = 0.6,
	graffiti_scale_max = 2.5,
	-- Armas permitidas dentro de zonas de conquista (melee + spray)
	-- 0 fists, 1 brass, 2 golf, 3 nightstick, 4 knife, 5 bat, 6 shovel,
	-- 7 pool cue, 8 katana, 9 chainsaw, 10-12 melee toys, 14 flowers, 15 cane, 41 spray
	-- Todas las armas permitidas (IDs 0–46)
allowed_zone_weapons = {
    0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12,
    14, 15,
    16, 17, 18,
    22, 23, 24,
    25, 26, 27,
    28, 29, 30, 31, 32,
    33, 34,
    35, 36, 37, 38,
    39,
    40,
    41, 42, 43,
    44, 45, 46
},
	colors = {
		default_capturing = { 255, 0, 157 },
		default_captured = { 0, 0, 255 },
		default_available = { 0, 255, 0 },
	},

	factions = {
		{ faction_id = 40, name = "Clan Del Golfo" },
		{ faction_id = 64, name = "Tren De Aragua" },
		{ faction_id = 35, name = "Familia Villa" },
		{ faction_id = 12, name = "Los Zetas" },
		{ faction_id = 36, name = "Clan Del Golfo" },
		{ faction_id = 28, name = "Las Farc" },
		{ faction_id = 42, name = "ELN" },
		{ faction_id = 45, name = "Cartel Del Valle" },
		{ faction_id = 41, name = "Peaky Blinders" },
		{ faction_id = 43, name = "Los JS" },
		{ faction_id = 49, name = "clan villa aurea" },
		{ faction_id = 46, name = "Santa Mafia" },
		{ faction_id = 52, name = "Los Yakuza" },
		{ faction_id = 57, name = "Los Crips" },
		{ faction_id = 56, name = "Comuna 13" },
		{ faction_id = 61, name = "Los Extraditablessd" },
		{ faction_id = 1, name = "Policia Nacional" },
		{ faction_id = 13, name = "Ejercito Nacional" },
		{ faction_id = 63, name = "Cartel De Medellin" },
		{ faction_id = 68, name = "Cartel Cosa Nostra" },
		-- Cartel Cosa Nostra
		{ faction_id = 62, name = "Cartel Del Noreste" },
	},
}
