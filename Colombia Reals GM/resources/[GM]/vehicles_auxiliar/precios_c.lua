local precios = {
{m = "Freeway", p = 5000000, c = 9, vip = false},
{m = "Huntley", p = 270000000, c = 6, vip = false},
{m = "Hustler", p = 90000000, c = 2, vip = false},
{m = "Jester", p = 2000000, c = 2, vip = false},
{m = "Landstalker", p = 8000000, c = 6, vip = false},
{m = "Manana", p = 70000000, c = 1, vip = false},
{m = "Oceanic", p = 190000000, c = 4, vip = false},
{m = "Primo", p = 100000000, c = 4, vip = false},
{m = "Sanchez", p = 45000000, c = 8, vip = false},
--{m = "Savanna", p = 5630000, c = 4, vip = false},
--{m = "Sentinel", p = 1990000, c = 4, vip = false},
{m = "Solair", p = 100000000, c = 5, vip = false},
{m = "Regina", p = 120000000, c = 3, vip = true},
{m = "Sultan", p = 85000000, c = 2, vip = false},
{m = "Super GT", p = 150000000, c = 2, vip = false},
{m = "Sunrise", p = 3000000, c = 2, vip = false},
{m = "Tahoma", p = 500000, c = 4, vip = false},
--{m = "Tampa", p = 2800000, c = 1, vip = false},
{m = "Turismo", p = 500000000, c = 2, vip = true},
{m = "Infernus", p = 810000000, c = 2, vip = true},
{m = "Uranus", p = 93000000, c = 2, vip = false},
{m = "Vincent", p = 20000000, c = 4, vip = false},
{m = "ZR-350", p = 124000000, c = 2, vip = false},
{m = "Perennial", p = 230000000, c = 2, vip = false},
{m = "Comet", p = 240000000, c = 2, vip = false},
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