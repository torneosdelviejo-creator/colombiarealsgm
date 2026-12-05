--[[ Catálogo de mods. Los DFF/TXD siguen en sus carpetas; aquí solo se indexan. ]]

VehMods = VehMods or {}
VehMods.list = {}
VehMods.byKey = {}
VehMods.byRes = {}

VehMods.CATS = {
	{ id = "all", label = "Todos" },
	{ id = "concesionario", label = "Concesionario" },
	{ id = "facciones", label = "Facciones" },
	{ id = "publicas", label = "Públicas" },
	{ id = "trabajos", label = "Trabajos" },
	{ id = "exclusivos", label = "Exclusivos" },
	{ id = "nuevos", label = "Nuevos" },
}

VehMods.NAMES = {
	[400] = "Landstalker", [401] = "Bravura", [402] = "Buffalo", [404] = "Perennial",
	[408] = "Camión de basura", [409] = "Stretch", [410] = "Manana", [411] = "Infernus",
	[412] = "Voodoo", [413] = "Pony", [415] = "Cheetah", [416] = "Ambulancia SURA",
	[419] = "Esperanto", [420] = "Taxi", [422] = "Bobcat", [424] = "BF Injection",
	[427] = "Enforcer PD", [428] = "Securicar", [429] = "Banshee", [431] = "Bus",
	[442] = "Romero", [451] = "Turismo", [456] = "Yankee", [457] = "Caddy",
	[458] = "Solair", [461] = "PCJ-600", [462] = "Faggio", [463] = "Freeway",
	[467] = "Oceanic", [468] = "Sanchez", [470] = "Patriot militar", [478] = "Walton",
	[479] = "Regina", [480] = "Comet", [482] = "Burrito", [487] = "Helicóptero Maverick",
	[490] = "Camioneta EJC", [491] = "Virgo", [492] = "Greenwood", [494] = "Hotring",
	[495] = "Sandking", [496] = "Blista Compact", [497] = "Maverick policial",
	[498] = "Boxville", [499] = "Benson", [505] = "Rancher", [507] = "Elegant",
	[508] = "Journey", [516] = "Nebula", [517] = "Majestic", [521] = "FCR-900",
	[522] = "NRG-500", [525] = "Grúa mecánica", [528] = "FBI Truck PD", [529] = "Willard",
	[540] = "Vincent", [543] = "Sadler", [546] = "Intruder", [550] = "Sunrise",
	[551] = "Merit", [554] = "Yosemite", [555] = "Windsor", [558] = "Uranus",
	[560] = "Sultan", [561] = "Stratum", [565] = "Flash", [566] = "Tahoma",
	[573] = "Dune", [580] = "Stafford", [581] = "BF-400", [586] = "Wayfarer",
	[587] = "Euros", [589] = "Club", [596] = "Patrulla LS", [598] = "Patrulla LV",
	[600] = "Picador", [603] = "Phoenix",
}

local function add(cat, res, model, extra)
	extra = extra or {}
	local name = extra.name or VehMods.NAMES[model] or ("Modelo " .. tostring(model))
	local tags = extra.tags or ""
	local e = {
		key = res .. ":" .. tostring(model),
		cat = cat,
		res = res,
		model = model,
		name = name,
		txd = extra.txd or ("models/" .. model .. ".txd"),
		dff = extra.dff or ("models/" .. model .. ".dff"),
		patch = extra.patch == true,
		bytes = 0,
		search = string.lower(table.concat({
			name, tostring(model), cat, res, tags, extra.txd or "", extra.dff or "",
		}, " ")),
	}
	VehMods.list[#VehMods.list + 1] = e
	VehMods.byKey[e.key] = e
	VehMods.byRes[res] = VehMods.byRes[res] or {}
	VehMods.byRes[res][model] = e
end

function VehMods.formatBytes(n)
	n = tonumber(n) or 0
	if n <= 0 then
		return "—"
	end
	if n < 1024 then
		return n .. " B"
	end
	if n < 1024 * 1024 then
		return string.format("%.1f KB", n / 1024)
	end
	return string.format("%.2f MB", n / (1024 * 1024))
end

function VehMods.get(key)
	return VehMods.byKey[key]
end

-- Concesionario
do
	local cars = {
		400, 401, 402, 404, 419, 422, 442, 467, 479, 480, 491, 516,
		529, 540, 543, 551, 554, 555, 558, 560, 566, 573, 580, 587, 589, 600, 603,
	}
	for i = 1, #cars do
		add("concesionario", "carros", cars[i], { tags = "concesionario carro" })
	end
	local vip = { 409, 410, 411, 415, 424, 429, 457, 458, 494, 496, 517, 561 }
	for i = 1, #vip do
		add("concesionario", "carrosVip", vip[i], { tags = "vip concesionario" })
	end
	local motos = { 461, 462, 463, 468, 521, 522, 581, 586 }
	for i = 1, #motos do
		add("concesionario", "motos", motos[i], { tags = "moto concesionario" })
	end
	add("concesionario", "487-helicoptero-maverick", 487, {
		txd = "Heli.txd",
		dff = "Heli.dff",
		tags = "aereo helicoptero maverick",
	})
end

-- Facciones (carpeta [ FACCIONES])
do
	local legal = { 412, 413, 420, 428, 431, 456, 482, 498, 499, 508 }
	for i = 1, #legal do
		add("facciones", "carrosLegales", legal[i], { patch = true, tags = "faccion legal" })
	end
end

-- Facciones públicas
do
	local pd = { 427, 497, 528, 596, 598 }
	for i = 1, #pd do
		add("publicas", "vehPds", pd[i], { tags = "pd policia" })
	end
	add("publicas", "Patriot", 470, {
		txd = "patriot.txd",
		dff = "patriot.dff",
		tags = "militar ejercito",
	})
	add("publicas", "490-Camioneta-EJC", 490, {
		txd = "MTASAMODS.txd",
		dff = "MTASAMODS.dff",
		tags = "militar ejc camioneta",
	})
	add("publicas", "ambulancia-sura", 416, {
		txd = "ambulan.txd",
		dff = "ambulan.dff",
		tags = "ems ambulancia sura",
	})
	add("publicas", "525-Grua", 525, {
		txd = "525.txd",
		dff = "525.dff",
		tags = "mecanico grua",
	})
end

-- Trabajos
add("trabajos", "408-Basura-Fac", 408, {
	txd = "trash.txd",
	dff = "trash.dff",
	tags = "basurero trabajo",
})

-- Exclusivos
do
	local ex = { 451, 478, 492, 495, 505, 507, 546, 550, 565 }
	for i = 1, #ex do
		add("exclusivos", "vehsExclusiv", ex[i], { tags = "exclusivo" })
	end
end

-- Custom newmodels (crp_vehicle_models) — no reemplazan Elegy/Hustler/Huntley/Sanchez
add("nuevos", "crp_vehicle_models", 80026, {
	name = "Kia K5 2023",
	txd = "assets/vehicles/80026.txd",
	dff = "assets/vehicles/80026.dff",
	tags = "kia k5 elegy sedan 562 conce",
})
add("nuevos", "crp_vehicle_models", 80027, {
	name = "Volkswagen Beetle 1984",
	txd = "assets/vehicles/80027.txd",
	dff = "assets/vehicles/80027.dff",
	tags = "volkswagen beetle vocho hustler 545 conce",
})
add("nuevos", "crp_vehicle_models", 80028, {
	name = "Toyota Tundra TRD Pro 2022",
	txd = "assets/vehicles/80028.txd",
	dff = "assets/vehicles/80028.dff",
	tags = "toyota tundra trd huntley 579 camioneta conce",
})
add("nuevos", "crp_vehicle_models", 80029, {
	name = "Suzuki DR-650",
	txd = "assets/vehicles/80029.txd",
	dff = "assets/vehicles/80029.dff",
	tags = "suzuki dr650 sanchez 468 moto conce",
})
add("nuevos", "crp_vehicle_models", 80030, {
	name = "Mitsubishi Eclipse",
	txd = "assets/vehicles/80030.txd",
	dff = "assets/vehicles/80030.dff",
	tags = "mitsubishi eclipse elegy 562 coupe conce",
})
add("nuevos", "crp_vehicle_models", 80031, {
	name = "Chevrolet Aveo Tuning",
	txd = "assets/vehicles/80031.txd",
	dff = "assets/vehicles/80031.dff",
	tags = "chevrolet aveo fortune 526 sedan conce",
})
add("nuevos", "crp_vehicle_models", 80032, {
	name = "BMW X6 E71",
	txd = "assets/vehicles/80032.txd",
	dff = "assets/vehicles/80032.dff",
	tags = "bmw x6 e71 huntley 579 camioneta suv conce",
})

-- Nombres del concesionario (crp_conceV2). Se muestran junto al nombre GTA y se pueden buscar.
VehMods.CONCE = {
	[400] = "Toyota LC300",
	[402] = "Ford Mustang GT",
	[404] = "Camioneta Mercedes Brabus",
	[405] = "BMW M3",
	[442] = "Mercedes AMG",
	[461] = "Kawasaki Z1000",
	[462] = "Honda FI",
	[463] = "Moto Taxi",
	[467] = "Lamborghini Aventador",
	[468] = "Yamaha DT",
	[479] = "BMW X5",
	[480] = "Porsche Spyder",
	[482] = "Lancha",
	[516] = "Cadilac XT6",
	[521] = "BMW S1000RR",
	[522] = "Yamaha Mt-09",
	[529] = "Toyota Seqouia",
	[540] = "Jeep Cherokee",
	[551] = "Dodge Charger SRT",
	[554] = "Ford Raptor",
	[555] = "Lamborghini Centenario",
	[558] = "Lamborghini Huracan",
	[560] = "Mitsubishi Lancer",
	[566] = "Chevrolet Tahoe",
	[573] = "Brickade",
	[580] = "Cadillac Escalade",
	[581] = "Ducati Panigale",
	[586] = "Yamaha Nmax",
	[589] = "Volkswagen Golf",
	[600] = "Aston Martin Vulcan Maidrise",
	[603] = "Mercedes AMG GT Nemesis",
	[80026] = "Kia K5 2023",
	[80027] = "Volkswagen Beetle 1984",
	[80028] = "Toyota Tundra TRD Pro",
	[80029] = "Suzuki DR-650",
	[80030] = "Mitsubishi Eclipse",
	[80031] = "Chevrolet Aveo Tuning",
	[80032] = "BMW X6 E71",
}

for i = 1, #VehMods.list do
	local e = VehMods.list[i]
	local conce = VehMods.CONCE[e.model]
	if conce then
		e.conce = conce
		e.search = e.search .. " " .. string.lower(conce)
	end
end
