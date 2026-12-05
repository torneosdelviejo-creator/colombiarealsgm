local precios = {
{m = "Admiral", p = 150000000, c = 4, vip = false},
{m = "BF-400", p = 9500000, c = 9, vip = false},
{m = "Bullet", p = 5500000, c = 2, vip = false},
{m = "Cheetah", p = 2500000, c = 2, vip = false},
{m = "Comet", p = 3500000, c = 2, vip = false},
{m = "Elegant", p = 10300000, c = 4, vip = false},
{m = "Elegy", p = 14000000, c = 2, vip = false},
{m = "FCR-900", p = 40000000, c = 9, vip = false},
{m = "Faggio", p = 870000, c = 1, vip = false},
{m = "Freeway", p = 150000, c = 9, vip = false},
{m = "Huntley", p = 49000000, c = 6, vip = false},
{m = "Hustler", p = 450000, c = 2, vip = false},
{m = "Jester", p = 2000000, c = 2, vip = false},
{m = "Landstalker", p = 95000000, c = 6, vip = false},
{m = "BF Injection", p = 95000000, c = 6, vip = false},
{m = "Manana", p = 2900000, c = 1, vip = false},
{m = "Oceanic", p = 15000000, c = 4, vip = false},
{m = "Primo", p = 3400000, c = 4, vip = false},
{m = "Sanchez", p = 9000000, c = 8, vip = false},
--{m = "Savanna", p = 5630000, c = 4, vip = false},
--{m = "Sentinel", p = 1990000, c = 4, vip = false},
{m = "Stallion", p = 6000000, c = 5, vip = false},
{m = "Solair", p = 90000000, c = 5, vip = false},
{m = "Regina", p = 95000000, c = 3, vip = false},
{m = "Sultan", p = 5990000, c = 2, vip = false},
{m = "Super GT", p = 9400000, c = 2, vip = false},
{m = "Sunrise", p = 3500000, c = 2, vip = false},
{m = "Tahoma", p = 5400000, c = 4, vip = false},
--{m = "Tampa", p = 2800000, c = 1, vip = false},
{m = "Turismo", p = 2800000, c = 2, vip = false},
{m = "Infernus", p = 3800000, c = 2, vip = true},
{m = "Uranus", p = 1300000, c = 2, vip = false},
{m = "Vincent", p = 1700000, c = 4, vip = false},
{m = "ZR-350", p = 9900000, c = 2, vip = false},
{m = 1, p = 560000000, c = 9, vip = false},
{m = 5, p = 760000000, c = 7, vip = false},
{m = 6, p = 960000000, c = 7, vip = false},
{m = 7, p = 860000000, c = 7, vip = false},
}

function getDatos()
	return precios
end	

function getPrecioFromModel(model)
	if model then
		for k, v in ipairs(precios) do
			if v.m == tostring(model) then
				return v.p
			end	
		end
	end
end

function getClaseFromModel(model)
	if model then
		for k, v in ipairs(precios) do
			if v.m == tostring(model) then
				return v.c
			end	
		end
	end
end

function isModelVIP (model)
	if model then
		for k, v in ipairs(precios) do
			if v.m == tostring(model) then
				return v.vip
			end
		end
	end
end

function getCosteRenovacionFromModel(model)
	if model then
		for k, v in ipairs(precios) do
			if v.m == tostring(model) then
				return math.floor(v.p*0.1667)
			end
		end
	end
end