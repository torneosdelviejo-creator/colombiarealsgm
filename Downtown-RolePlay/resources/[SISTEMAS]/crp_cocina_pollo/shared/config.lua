CocinaPollo = {
	pago = 20000000,
	pagoSolo = 20000000,
	pagoDuo = 15000000,
	factionId = 71,
	factionName = "Frisby Company",
	exp = { 8, 16 },

	start = { x = 2415.580078125, y = -1510.3544921875, z = 24, rot = 180 },
	chopStand = { x = 2415.6640625, y = -1509.9658203125, z = 24, rot = 181.21949768066 },
	chicken = {
		x = 2415.506, y = -1510.926, z = 24.059,
		rx = 0, ry = 0, rz = 280.4, scale = 1.05,
	},
	bottles = {
		{ x = 2411.885, y = -1509.460, z = 23.886, rx = 0, ry = 0, rz = 262.8, scale = 0.85, label = "Salsa 1" },
		{ x = 2412.328, y = -1509.489, z = 23.926, rx = 0, ry = 0, rz = 240.5, scale = 0.85, label = "Salsa 2" },
	},
	drop = {
		x = 2411.97265625, y = -1508.6569824219, z = 24.726402282715,
		rx = 0, ry = 0, rz = 56.698547363281, scale = 1.0,
	},
	smoke = { x = 2413.55, y = -1510.35, z = 24.85 },
	oven = { x = 2411.169921875, y = -1511.03125, z = 24, rx = 0, ry = 0, rz = 0 },
	ovenStand = { x = 2411.55, y = -1510.42, z = 24, rot = 200 },
	npc = { x = 2414.0458984375, y = -1507.6044921875, z = 24, rot = 93.22314453125, skin = 59 },
	pickup = { x = 2411.2314453125, y = -1506.423828125, z = 25, rot = 93.080322265625 },
	tables = {
		{ x = 2415.830078125, y = -1503.9951171875, z = 24, rot = 276.67016601562 },
		{ x = 2416.978515625, y = -1497.109375, z = 24, rot = 28.216064453125 },
		{ x = 2412.3193359375, y = -1497.328125, z = 24, rot = 355.63012695312 },
		{ x = 2410.2099609375, y = -1496.9931640625, z = 24, rot = 58.297058105469 },
		{ x = 2409.39453125, y = -1498.890625, z = 24, rot = 177.68182373047 },
		{ x = 2413.765625, y = -1499.2666015625, z = 24, rot = 116.26733398438 },
		{ x = 2412.46484375, y = -1500.9072265625, z = 24, rot = 337.45846557617 },
	},
	held = { x = 0.0, y = 0.42, z = 0.32, rx = 0, ry = 90, rz = -40 },
	tablePlate = {
		x = 2415.830078125, y = -1503.9951171875, z = 26.5,
		rx = 0, ry = 0, rz = 276.67016601562, scale = 0.9,
	},

	objects = {
		chicken = 2804,
		cooked = 2355,
		bottleA = 1669,
		bottleB = 1669,
	},

	rangeStart = 2.2,
	rangeBottle = 1.55,
	rangePour = 1.7,
	rangeDrop = 1.65,
	rangeOven = 1.6,
	rangePickup = 1.7,
	rangeTable = 1.55,
	rangeNpc = 3.0,
	chopClicks = 12,
	ovenMs = 20 * 1000,
	cookNeed = 6,
	deliverNeed = 6,
	ovenMarkerSize = 0.5,
}

function CocinaPollo.pack()
	local C = CocinaPollo
	local b1, b2 = C.bottles[1], C.bottles[2]
	return {
		inicio = { x = C.start.x, y = C.start.y, z = C.start.z, rot = C.start.rot },
		picar = { x = C.chopStand.x, y = C.chopStand.y, z = C.chopStand.z, rot = C.chopStand.rot },
		pollo = {
			x = C.chicken.x, y = C.chicken.y, z = C.chicken.z,
			rx = C.chicken.rx or 0, ry = C.chicken.ry or 0, rz = C.chicken.rz or C.chicken.rot or 0,
			scale = C.chicken.scale or 1.05, model = C.objects.chicken,
		},
		salsa1 = {
			x = b1.x, y = b1.y, z = b1.z, rx = b1.rx or 0, ry = b1.ry or 0, rz = b1.rz or b1.rot or 0,
			scale = b1.scale or 0.85, model = C.objects.bottleA,
		},
		salsa2 = {
			x = b2.x, y = b2.y, z = b2.z, rx = b2.rx or 0, ry = b2.ry or 0, rz = b2.rz or b2.rot or 0,
			scale = b2.scale or 0.85, model = C.objects.bottleB,
		},
		entrega = {
			x = C.drop.x, y = C.drop.y, z = C.drop.z,
			rx = C.drop.rx or 0, ry = C.drop.ry or 0, rz = C.drop.rz or C.drop.rot or 0,
			scale = C.drop.scale or 1.0, model = C.objects.cooked,
		},
		humo = { x = C.smoke.x, y = C.smoke.y, z = C.smoke.z },
		horno = {
			x = C.oven.x, y = C.oven.y, z = C.oven.z,
			rx = C.oven.rx or 0, ry = C.oven.ry or 0, rz = C.oven.rz or 0,
		},
		hornoStand = { x = C.ovenStand.x, y = C.ovenStand.y, z = C.ovenStand.z, rot = C.ovenStand.rot },
		manos = {
			x = C.held.x, y = C.held.y, z = C.held.z,
			rx = C.held.rx or 0, ry = C.held.ry or 0, rz = C.held.rz or 0,
		},
		pedidoMesa = {
			x = C.tablePlate.x, y = C.tablePlate.y, z = C.tablePlate.z,
			rx = C.tablePlate.rx or 0, ry = C.tablePlate.ry or 0, rz = C.tablePlate.rz or C.tablePlate.rot or 0,
			scale = C.tablePlate.scale or 0.9, model = C.objects.cooked,
		},
	}
end

function CocinaPollo.apply(pack)
	if type(pack) ~= "table" then
		return
	end
	local C = CocinaPollo
	local function num(v, d)
		return tonumber(v) or d
	end
	if pack.inicio then
		C.start.x, C.start.y, C.start.z = num(pack.inicio.x, C.start.x), num(pack.inicio.y, C.start.y), num(pack.inicio.z, C.start.z)
		C.start.rot = num(pack.inicio.rot, C.start.rot)
	end
	if pack.picar then
		C.chopStand.x, C.chopStand.y, C.chopStand.z = num(pack.picar.x, C.chopStand.x), num(pack.picar.y, C.chopStand.y), num(pack.picar.z, C.chopStand.z)
		C.chopStand.rot = num(pack.picar.rot, C.chopStand.rot)
	end
	if pack.pollo then
		local p = pack.pollo
		C.chicken.x, C.chicken.y, C.chicken.z = num(p.x, C.chicken.x), num(p.y, C.chicken.y), num(p.z, C.chicken.z)
		C.chicken.rx, C.chicken.ry, C.chicken.rz = num(p.rx, 0), num(p.ry, 0), num(p.rz or p.rot, C.chicken.rz)
		C.chicken.scale = num(p.scale, C.chicken.scale or 1.05)
		if tonumber(p.model) then
			C.objects.chicken = tonumber(p.model)
		end
	end
	for i, key in ipairs({ "salsa1", "salsa2" }) do
		local s = pack[key]
		if s and C.bottles[i] then
			C.bottles[i].x, C.bottles[i].y, C.bottles[i].z = num(s.x, C.bottles[i].x), num(s.y, C.bottles[i].y), num(s.z, C.bottles[i].z)
			C.bottles[i].rx, C.bottles[i].ry, C.bottles[i].rz = num(s.rx, 0), num(s.ry, 0), num(s.rz or s.rot, C.bottles[i].rz)
			C.bottles[i].scale = num(s.scale, C.bottles[i].scale or 0.85)
			if tonumber(s.model) then
				if i == 1 then
					C.objects.bottleA = tonumber(s.model)
				else
					C.objects.bottleB = tonumber(s.model)
				end
			end
		end
	end
	if pack.entrega then
		local d = pack.entrega
		C.drop.x, C.drop.y, C.drop.z = num(d.x, C.drop.x), num(d.y, C.drop.y), num(d.z, C.drop.z)
		C.drop.rx, C.drop.ry, C.drop.rz = num(d.rx, 0), num(d.ry, 0), num(d.rz or d.rot, C.drop.rz)
		C.drop.scale = num(d.scale, C.drop.scale or 1.0)
		if tonumber(d.model) then
			C.objects.cooked = tonumber(d.model)
		end
	end
	if pack.humo then
		C.smoke.x, C.smoke.y, C.smoke.z = num(pack.humo.x, C.smoke.x), num(pack.humo.y, C.smoke.y), num(pack.humo.z, C.smoke.z)
	end
	if pack.horno then
		local o = pack.horno
		C.oven.x, C.oven.y, C.oven.z = num(o.x, C.oven.x), num(o.y, C.oven.y), num(o.z, C.oven.z)
		C.oven.rx, C.oven.ry, C.oven.rz = num(o.rx, 0), num(o.ry, 0), num(o.rz or o.rot, C.oven.rz)
	end
	if pack.hornoStand then
		local s = pack.hornoStand
		C.ovenStand.x, C.ovenStand.y, C.ovenStand.z = num(s.x, C.ovenStand.x), num(s.y, C.ovenStand.y), num(s.z, C.ovenStand.z)
		C.ovenStand.rot = num(s.rot, C.ovenStand.rot)
	end
	if pack.manos then
		local h = pack.manos
		C.held.x, C.held.y, C.held.z = num(h.x, C.held.x), num(h.y, C.held.y), num(h.z, C.held.z)
		C.held.rx, C.held.ry, C.held.rz = num(h.rx, 0), num(h.ry, 0), num(h.rz, C.held.rz)
	end
	if pack.pedidoMesa then
		local m = pack.pedidoMesa
		C.tablePlate = C.tablePlate or {}
		C.tablePlate.x, C.tablePlate.y, C.tablePlate.z = num(m.x, C.tablePlate.x), num(m.y, C.tablePlate.y), num(m.z, C.tablePlate.z)
		C.tablePlate.rx, C.tablePlate.ry, C.tablePlate.rz = num(m.rx, 0), num(m.ry, 0), num(m.rz or m.rot, C.tablePlate.rz)
		C.tablePlate.scale = num(m.scale, C.tablePlate.scale or 0.9)
	end
end
