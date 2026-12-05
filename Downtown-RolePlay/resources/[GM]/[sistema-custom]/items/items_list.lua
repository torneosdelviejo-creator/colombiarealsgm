-- listado de objetos oficiales del servidor

-- Lista de muebles --
local armario =
{
    [ 1741 ] = true,
	[ 2167 ] = true,
	[ 2025 ] = true,
	[ 2131 ] = true,
	[ 2336 ] = true,
}

local cajafuerte =
{
    [ 233222 ] = false,
}

local cama =
{
    [ 1700 ] = true,
	[ 1701 ] = true,
	[ 1725 ] = true,
	[ 1794 ] = true,
	[ 1798 ] = true,
	[ 2299 ] = true,
	[ 2603 ] = true,
	[ 2302 ] = true,
	[ 14866 ] = true,
	[ 2300 ] = true,
	[ 2301 ] = true,
	[ 2090 ] = true,
	[ 14446 ] = true,
	[ 2298 ] = true,
	[ 1812 ] = true,
	[ 1797 ] = true,
	[ 1745 ] = true,
	[ 1793 ] = true,
	[ 1796 ] = true,
	[ 1795 ] = true,
	[ 1799 ] = true,
	[ 1800 ] = true,
	[ 1801 ] = true,
	[ 1802 ] = true,
	[ 1803 ] = true,
	[ 14861 ] = true,
	[ 2575 ] = true,
	[ 1646 ] = true,
}

local wc =
{
    [ 2514 ] = true,
}

local lavadora =
{
    [ 1208 ] = true,
}

local radio =
{
    [ 2099 ] = true,
	[ 2100 ] = true,
}

local extintor =
{
    [ 2690 ] = true,
}

local sofa =
{
    [ 2290 ] = true,
	[ 1768 ] = true,
	[ 1766 ] = true,
	[ 1764 ] = true,
	[ 1763 ] = true,
	[ 1761 ] = true,
	[ 1760 ] = true,
	[ 1757 ] = true,
	[ 1756 ] = true,
	[ 1753 ] = true,
	[ 1713 ] = true,
	[ 1712 ] = true,
	[ 1710 ] = true,
	[ 1709 ] = true,
	[ 1707 ] = true,
	[ 1706 ] = true,
	[ 1703 ] = true,
	[ 1702 ] = true,
}

local sillon =
{
    [ 1735 ] = true,
	[ 1754 ] = true,
	[ 1755 ] = true,
	[ 1758 ] = true,
	[ 1759 ] = true,
	[ 1762 ] = true,
	[ 1765 ] = true,
	[ 1767 ] = true,
	[ 1769 ] = true,
	[ 2291 ] = true,
	[ 2292 ] = true,
	[ 1704 ] = true,
	[ 1727 ] = true,
}

local tv =
{
    [ 1518 ] = true,
	[ 1747 ] = true,
	[ 1748 ] = true,
	[ 1749 ] = true,
	[ 1750 ] = true,
	[ 1751 ] = true,
	[ 1752 ] = true,
	[ 1781 ] = true,
	[ 1786 ] = true,
	[ 2595 ] = true,
}

local estantetv =
{
    [ 2311 ] = true,
	[ 2313 ] = true,
	[ 2314 ] = true,
	[ 2315 ] = true,
	[ 2321 ] = true,
	[ 2346 ] = true,
}

local silla =
{
    [ 1720 ] = true,
	[ 1739 ] = true,
	[ 1806 ] = true,
	[ 1810 ] = true,
	[ 2125 ] = true,
	[ 2079 ] = true,
	[ 2096 ] = true,
	[ 2120 ] = true,
	[ 2121 ] = true,
	[ 2123 ] = true,
	[ 2124 ] = true,
	[ 1671 ] = true,
	[ 1714 ] = true,
	[ 1715 ] = true,
	[ 1722 ] = true,
	[ 2350 ] = true,
	[ 1663 ] = true,
	[ 2636 ] = true,
	[ 2788 ] = true,
}

local pc =
{
	[ 1998 ] = true,
    [ 1999 ] = true,
	[ 2008 ] = true,
	[ 2009 ] = true,
	[ 2165 ] = true,
	[ 2605 ] = true,
}

function cuadro (objectID)
	if objectID and objectID >= 2254 and objectID <= 2289 then
		return true
	else
		return false
	end
end
-- Fin Lista de muebles --
local function normItemName(name)
	name = tostring(name or ""):lower()
	name = name:gsub("á", "a"):gsub("é", "e"):gsub("í", "i"):gsub("ó", "o"):gsub("ú", "u"):gsub("ü", "u"):gsub("ñ", "n")
	name = name:gsub("'", ""):gsub(" ", ""):gsub("-", "")
	return name
end

local foodMap =
{
	mookidsmeal = "bs1",
	beeftowermeal = "bs2",
	meatstackmeal = "bs3",
	cluckinlittlemeal = "cluckin1",
	cluckinbigmeal = "cluckin2",
	cluckinhugemeal = "cluckin3",
	saladmeal = "salad",
	largesaladmeal = "salad",
	ramen = "ramen",
	buster = "pizza1",
	dobledluxe = "pizza2",
	doubledluxe = "pizza2",
	fullrack = "pizza3",
	pizzacombo = "pizza1",
	pizza = "pizza1",
	pizzajamonyqueso = "co1",
	pizza5quesos = "co2",
	pizzabarbacoa = "co3",
	hotdog = "hotdog",
	chocolate = "chocolate",
	fresa = "fresa",
	vainilla = "vainilla",
	pequeno = "cluckin1",
	grande = "bs2",
	extragrande = "bs3",
	trululu = "trululu",
	choclitos = "choclitos",
	detodito = "3",
	superricas = "superricas",
	chocorramo = "chocorramo",
	gansito = "gansito",
	ponky = "ponky",
	bonbonbum = "bonbonbum",
	tosh = "tosh",
	saltinnoel = "saltinnoel",
	empanada = "empanada",
	pandebono = "pandebono",
	bocadillo = "bocadillo",
}

local drinkMap =
{
	sprunk = "sprunk",
	cafe = "cafe",
	agua = "4",
	speedmax = "speedmax",
	amper = "amper",
	colombiana = "colombiana",
	ponymalta = "ponymalta",
	hitmora = "hitmora",
	postobonmanzana = "postobonmanzana",
	avenaalpina = "avenaalpina",
}

local dragMap =
{
    weed = "Weed", 
    xtc = "XTC", 
    heroin = "Heroin",
} 

local alcholMap =
{
	vino = "vino",
	cerveza = "cerveza",
	champan = "champan",
	wisky = "wisky",
	licor = "licor",
	ron = "ron",
	scocht = "scocht",
}

local helmentMap =
{
	casco1 = "casco1",
	casco2 = "casco2",
	casco3 = "casco3",
	casco4 = "casco4",
	casco5 = "casco5",
	casco6 = "casco6",
	casco7 = "casco7",
}

local bagsMap =
{
	small = "small",
	alice = "alice",
	czech = "czech",
	coyote = "coyote",
    bolsonegro = "bolso1",
    bolsoadidas = "bolso2",
    bolsonike = "bolso3",
    bolsogucci = "bolso4",
    bolsoadidasmorado = "bolso5",
}

local smokeMap =
{
	marlboro = "marlboro",
	chesterfield = "chesterfield",
	luckystrike = "luckystrike",
	winston = "winston",
	lm = "lm",
	ducadosrubio = "ducadosrubio",
	blackdevil = "blackdevil",
	fortuna = "fortuna",
	nobel = "nobel",
	ducadosazul = "ducadosazul",
}

local IngredienteMap =
{
	ingrediente1 = "ingrediente1", --Acetona
}

local PiezaMap =
{
	marlboro = "marlboro",
	chesterfield = "chesterfield",
	luckystrike = "luckystrike",
	winston = "winston",
	lm = "lm",
	ducadosrubio = "ducadosrubio",
	blackdevil = "blackdevil",
	fortuna = "fortuna",
	nobel = "nobel",
	ducadosazul = "ducadosazul",
}
--

local function img( id )
	return ":items/images/" .. id .. ".png"
end

local function getFoodImage( value, name )
	if name then
		name = normItemName(name)
		if name:find("pizza", 1, true) then
			if name:find("barbacoa", 1, true) then
				return img("co3")
			elseif name:find("jamon", 1, true) then
				return img("co1")
			elseif name:find("5queso", 1, true) then
				return img("co2")
			end
			return img("pizza1")
		end
		if name:find("todito", 1, true) then
			return img("3")
		end
		return img( foodMap[ name ] or "bs1" )
	end
	return img( "bs1" )
end

local function getPiezaImage( value, name )
	if name then
		name = name:lower( ):gsub( "'", " " ):gsub( " ", "" ):gsub( "-", "" )
		return img( PiezaMap[ name ] or 3 )
	end
	return img( 3 )
end

local function getHelmetsImage( value, name )
	if name then
		name = name:lower( ):gsub( "'", " " ):gsub( " ", "" ):gsub( "-", "" )
		return img( helmentMap[ name ] )
	end
end

local function getMueblesImage( value )
	if value then
		if armario[value] then
			return img ("armario")
		elseif cajafuerte[value] then
			return img ("cajafuerte")
		elseif cama[value] then
			return img ("cama")
		elseif wc[value] then
			return img ("wc")
		elseif lavadora[value] then
			return img ("lavadora")
		elseif radio[value] then
			return img ("radio")
		elseif extintor[value] then
			return img ("extintor")
		elseif sofa[value] then
			return img ("sofa")
		elseif sillon[value] then
			return img ("sillon")
		elseif tv[value] then
			return img ("tv")
		elseif estantetv[value] then
			return img ("estantetv")
		elseif silla[value] then
			return img ("silla")
		elseif estantetv[value] then
			return img ("pc")
		elseif cuadro (value) then
			return img ("cuadro")
		end
	end
end

local function getTabacoImage( value, name )
	if name then
		name = name:lower( ):gsub( "'", " " ):gsub( " ", "" ):gsub( "-", "" )
		return img( smokeMap[ name ] )
	end
end


local function getBagsImage( value, name )
	local modelMap = {
		[2081] = "small",
		[2082] = "alice",
		[2083] = "czech",
		[2084] = "coyote",
	}
	if name then
		name = name:lower( ):gsub( "'", " " ):gsub( " ", "" ):gsub( "-", "" )
		local mapped = bagsMap[ name ]
		if mapped then
			return img( mapped )
		end
	end
	return img( modelMap[ tonumber( value ) ] or "small" )
end

local function getDrinkImage( value, name )
	if name then
		name = normItemName(name)
		return img( drinkMap[ name ] or 4 )
	end
	return img( 4 )
end

local function getAlcholImage( value, name )
    if name then	
		name = name:lower( ):gsub( "'", " " ):gsub( " ", "" ):gsub( "-", "" )
		return img( alcholMap[ name ] or 10 )
	end
	return img( 10 )
end

local function getDragImage( value, name )
	if name then
		name = name:lower( ):gsub( "'", " " ):gsub( " ", "" ):gsub( "-", "" )
		return img( dragMap[ name ] or 20 )
	end
	return img( 20 )
end

local function getIngredienteImage( value, name )
	if name then
		name = name:lower( ):gsub( "'", " " ):gsub( " ", "" ):gsub( "-", "" )
		return img( IngredienteMap[ name ] )
	end
end

local function getCargadorImagen( value, name )
    if name then	
		name = name:lower( ):gsub( "'", " " ):gsub( " ", "" ):gsub( "-", "" )
		return img( alcholMap[ name ] or 10 )
	end
	return img( 10 )
end

local function getPackDonGummyImage(value)
	local units = tonumber(value) or 0
	if units <= 0 then
		return ":items/images/gomitas_bolsa_vacia.png"
	end
	units = math.max(1, math.min(6, units))
	return ":items/images/gomitas_bolsa_unidad_" .. units .. ".png"
end

item_list =
{
	{ name = "Llave de Coche", image = true },--1
	{ name = "Llave de Casa", image = true },--2
	{ name = "Comida", image = getFoodImage },--3
	{ name = "Bebida sin alcohol", image = getDrinkImage },--4
	{ name = "Ropa", image = function( value, name ) if value then return ":players/images/skins/" .. value .. ".png" end end },--5
	{ name = "Comida", image = function( value, name ) if value then return ":items/images/co" .. value .. ".png" end end },
	{ name = "Telefono Movil", image = true },--7
	{ name = "Diccionario", image = function( value, name ) if value then return ":players/images/flags/" .. value .. ".png" end end },
	{ name = "Reloj", image = true },--9
	{ name = "Bebidas alcoholicas", image = getAlcholImage },--10
	{ name = "Cascos", image = getHelmetsImage },--11
	{ name = "Mochilas", image = getBagsImage },--12
	{ name = "Copia de llave", image = true  },--13
	{ name = "Caja de cigarrillos", image = true },--14
	{ name = "Cigarrillo", image = true },--15
	{ name = "DNI", image = true },--16
	{ name = "Tarjeta de peajes", image = true },--17
	{ name = "Porro de marihuana", image = true },--18
	{ name = "Seta Psicodelica", image = true },--19
	{ name = "Tussi", image = true },--20
	{ name = "Metanfetamina", image = true },--21
	{ name = "Bolsa de marihuana(5g)", image = true },--22
	{ name = "Bolsa de meta(5rayas)", image = true },--23
	{ name = "Bandana", image = true },--24
	{ name = "Linterna", image = true },--25
	{ name = "Mechero", image = true },--26
	{ name = "Mueble", image = getMueblesImage },--27
	{ name = "Caja de teléfono", image = true },--28
	{ name = "Arma", image = function( value, name ) if value then return ":items/images/w" .. value .. ".png" end end },--29
	{ name = "Kit Buceo", image = true },--30
	{ name = "Ingrediente", image = getIngredienteImage },--31
	{ name = "Walkie", image = true },--32
	{ name = "Loteria", image = true },--33
	{ name = "Pieza", image = true },--34
	{ name = "Útil - LSPD", image = function( value, name ) if value then return ":items/images/pd" .. value .. ".png" end end }, -- 35
	{ name = "Dinero Sucio", image = true },--36
	{ name = "Faldo Cocaina", image = true },--37
	{ name = "Faldo Hachi", image = true },--38
	{ name = "Faldo Heroina", image = true },--39
	{ name = "Bolsa LSD", image = true },--se
	{ name = "Bote Anfetas", image = true },--41
	{ name = "Cerradura", image = true },--42
	{ name = "Cargador Arma", image = function( value, name ) if value then return ":items/images/w" .. value .. "c.png" end end },--43
	{ name = "Bidón de Gasolina", image = true },--44
	{ name = "Invitación especial", image = true },--45
	{ name = "Chaleco Antibalas", image = ":items/images/chal.png"},--46
	{ name = "Kit de Ganzuas", image = function( value, name ) if value then return ":items/images/ganzuas.png" end end },--47
	{ name = "Colt 45", image = ":items/images/w22.png" },--48
	{ name = "Silenced", image = ":items/images/w23.png" },--49
	{ name = "Uzi", image = ":items/images/w28.png" },--50
	{ name = "Ropa", image = true  },--51
	{ name = "AK-47", image = ":items/images/w30.png" },--52
	{ name = "M4", image = ":items/images/w30.png" }, -- 53
	{ name = "Cuchillo", image = ":items/images/w4.png" }, -- 54
	{ name = "Bat", image = ":items/images/w5.png" }, -- 55
	{ name = "Vendas", image = ":items/images/vendass.png" },--56
	{ name = "Empaque Del Vape", image = ":items/images/cajavape.png" },--57
	{ name = "Cigarrillo Electronico", image =  ":items/images/vaper.png" },--58
	{ name = "Cartucho", image = ":items/images/cartuchovape.png" },--59 
	{ name = "Afiliacion Majmueat Guiggur", image = ":items/images/guiggur.png" },--60
	{ name = "SOAT", image = ":items/images/tecnomecanica.png" },--61
	{ name = "Caja de Herramientas", image = ":items/images/Herramientas.png" },--62
	{ name = "Capo", image = ":items/images/Capo.png" },--63
	{ name = "Parabrisa", image = ":items/images/Parabrisa.png" },--64
	{ name = "Luces", image = ":items/images/Luces.png" },--65
	{ name = "Maletero", image = ":items/images/Maletero.png" },--66
	{ name = "Parachoques Delantero", image = ":items/images/Parachoques.png" },--67
	{ name = "Parachoques Trasero", image = ":items/images/Parachoques.png" },--68
	{ name = "Puerta Delantera Izquierda", image = ":items/images/Puerta.png" },--69
	{ name = "Puerta Delantera Derecha", image = ":items/images/Puerta.png" },--70
	{ name = "Puerta Trasera Izquierda", image = ":items/images/Puerta.png" },--71
	{ name = "Puerta Trasera Derecha", image = ":items/images/Puerta.png" },--72
	{ name = "Rueda Delantera Izquierda", image = ":items/images/Rueda.png" },--73
	{ name = "Moño de Marihuana", image = true },--74
	{ name = "Bandeja", image = ":items/images/75.png" },--75
	{ name = "Rueda Trasera Derecha", image = ":items/images/Rueda.png" },--76
	{ name = "Buñuelo", image = ":items/images/Bunuelo.png" },--77
	{ name = "Caja de Buñuelos", image = ":items/images/Bunuelo2.png" },--78
	{ name = "Caja de Natilla", image = ":items/images/Natilla2.png" },--79
	{ name = "Natilla", image = ":items/images/Natilla.png" },--80
	{ name = "Rebanada de Natilla", image = ":items/images/Natilla3.png" },--81
	{ name = "Semilla de Marihuana", image = ":items/images/semillaweed.png" },--82
	{ name = "Marihuana Empacada", image = ":items/images/ziplocweed.png" },--83
	{ name = "Hoja de Marihuana", image = ":items/images/hojaweed.png" },--84
	{ name = "Grinder", image = ":items/images/grinder.png" },--85
	{ name = "Papel Especial", image = ":items/images/papelweed.png" },--86
	{ name = "Maceta", image = ":items/images/maceta.png" },--87
	{ name = "Dolex", image = ":items/images/pastillas.png" },--88
	{ name = "cAK47", image = ":items/images/cAK47.png" },--89
	{ name = "cCOLT", image = ":items/images/cCOLT.png" },--90
	{ name = "cUZI", image = ":items/images/cUZI.png" },--91
	{ name = "cTEC", image = ":items/images/cTEC.png" },--92
	{ name = "Gatillo", image = ":items/images/Gatillo.png" },--93
	{ name = "metal", image = ":items/images/metal.png" },--94
	{ name = "Puerta", image = ":items/images/Puerta.png" },--95
	{ name = "Rueda", image = ":items/images/Rueda.png" },--96
	{ name = "BolsaNike", image = ":items/images/BolsaDinero.png" },--97
	{ name = "Polvora", image = ":items/images/Polvora.png" },--98
	{ name = "Aluminio", image = ":items/images/Aluminio.png" },--99
	{ name = "bomba de tiempo", image = ":items/images/bombatiempo.png" },--100
	{ name = "Dinamita", image = ":items/images/Dinamita.png" }, -- 101
	{ name = "Palanca", image = ":items/images/w12.png" },--102
	{ name = "Cobre", image = ":items/images/107.png" }, -- 105
	{ name = "Semilla de Marihuana", image = true },--102
	{ name = "Regadera de Plantas", image = true },--103
	{ name = "Abono para Plantas", image = true },--104
	{ name = "Oro", image = true },--105
	{ name = "Hierro", image = true },--106
	{ name = "Cobre", image = true },--107
	{ name = "Caña de Pescar", image = true },--108
	{ name = "Hacha", image = true },--109
	{ name = "Culata AK47", image = true },--110
	{ name = "Cargador AK47", image = true },--111
	{ name = "Cañon AK47", image = true },--112
	{ name = "Cañon Colt", image = true },--113
	{ name = "Culata MP5", image = true },--114
	{ name = "Empuñadura MP5", image = true },--115
	{ name = "Cargador MP5", image = true },--116
	{ name = "Botiquin", image = true },--117
	{ name = "Requerimiento Numero 1 Chaleco", image = true },--118
	{ name = "Requerimiento Numero 2 Chaleco", image = true },--119
	{ name = "Cuerpo tec9", image = true },--120
	{ name = "Cargador tec9", image = true },--121
	{ name = "Cañon tec", image = true },--122
	{ name = "Mascara", image = true  },--123
	{ name = "Maletin", image = true  },--124
	{ name = "Plomo", image = true  },--125
	{ name = "Caja De Herramientas", image = true  },--126
	{ name = "Pastilla", image = true  },--127
	{ name = "Alicate", image = true  },--128
	{ name = "Ganzua", image = true  },--129
	{ name = "Madera", image = true  },--130
	{ name = "Mercurio", image = true  },--131
	{ name = "Uranio", image = true  },--132
	{ name = "Dinero Sucio", image = ":items/images/dinerosucio.png" },--133
	{ name = "Inhibidor De Señal", image = true  },--134	
	{ name = "Buñuelo", image = true  },--134	
	{ name = "Natilla", image = true  }, -- 135
	{ name = "Palanca", image = true  },--136
	{ name = "Volcan", image = true  },--137
	{ name = "Torta", image = true  },--138
	{ name = "Silvadora", image = true  },--139
	{ name = "Jeringa", image = true  },--140
	{ name = "Tableta Hackeo", image = true  },--141	
	{ name = "Gorra Blessed W Merch", image = ":items/images/gorra_white.png" },--145
	{ name = "Gorra Red W Merch (caps)", image = ":items/images/gorra_cap1.png" },--146
	{ name = "Gorra 420 W Merch", image = ":shops-interfaz/icons/shop.png" },--147
	{ name = "Acido clorhidrico", image = true },
	{ name = "Acido tartarico", image = true },
	{ name = "Alcohol etilico", image = true },
	{ name = "Metanfetamina", image = true },
	{ name = "Agua destilada", image = true },
	{ name = "Filtro", image = true },
	{ name = "Bolsas para empaquetar", image = true },
	{ name = "Martillo", image = true },--152
	{ name = "Kit craft Yakuza", description = "Equipo y material para elaboracion (organizacion).", image = ":items/images/craftYakuza.png" },--156
	{ name = "Llave Universal", description = "Llave maestra de uso especial.", image = ":items/images/llaveUniversal.png" },--157
	{ name = "Cadena Colombia Reals", image = ":items/images/cadena_colombia_reals.png" },--158
	{ name = "Reloj Richar", description = "Accesorio VIP. Equipar desde el inventario.", image = ":items/images/relojRichar.png" },--159
	{ name = "Gorro Vans (bucket)", description = "Gorro piluso. Equipar desde el inventario o tienda de gorras.", image = ":items/images/gorro_vans.png" },--160
	{ name = "Gorro Nike (bucket)", description = "Gorro piluso Nike. Equipar desde el inventario o tienda de gorras.", image = ":items/images/gorro_nike.png" },--161
	{ name = "Mascara Arabe Javivi", description = "Mascara tipo arabe. Equipar desde el inventario o tienda de gorras.", image = ":items/images/marcaraJavivi.png" },--162
	{ name = "Gafas Cross", description = "Lentes Cross. Equipar desde el inventario o tienda de gafas.", image = ":items/images/gafasCross.png" },--163
	{ name = "Chaleco Supreme", description = "Chaleco exclusivo. Equipar desde inventario o tienda de chalecos.", image = ":items/images/chalecoSupreme.png" },--164
	{ name = "Lentes Versace", description = "Lentes Versace. Equipar desde el inventario o tienda de gafas.", image = ":items/images/versace.png" },--165
	{ name = "Jeringa", image = true },	--166
	{ name = "Taladro", image = true },	--167
	{ name = "Explosivo", image = true },	--168
	{ name = "Cableado", image = true },	--169
	{ name = "Traspaso VIP", description = "Documento para traspaso de vehículo VIP.", image = ":items/images/traspasosvip.png" },--170
	{ name = "Portátil de Hackeo", description = "Portátil especializado para hackear sistemas (asalto al barco).", image = ":items/images/laptop.png" },--171
	{ name = "USB de Hackeo", description = "USB con software de intrusión para usar junto al portátil.", image = ":items/images/hack_usb.png" },--172
	{ name = "Fosforo", image = true },	--173
	{ name = "Acido Hidroclorico", image = true },	--174
	{ name = "Vinagre", image = true },	--175
	{ name = "Sal Almedina", image = true },	--176
	{ name = "Trompeta", image = true },	--177
	{ name = "Album", image = true },	--178
	{ name = "Sobre de Figuritas", image = true },	--179
	{ name = "Black Sobre de Figuritas", image = true },	--180
	{ name = "Regadera vacía", description = "Regadera sin agua. No puedes regar plantas con ella.", image = ":items/images/181.png" }, --181
	{ name = "Regadera de plantas", description = "Regadera con agua. Sirve para regar hasta 8 plantas.", image = ":items/images/182.png" }, --182
	{ name = "Pack Don Gummy", description = "Bolsa con gomitas Don Gummy (1-6 uds). Doble clic para sacar unidades.", image = getPackDonGummyImage }, --183
	{ name = "Gomita Don Gummy", description = "Una gomita comestible de la marca Don Gummy.", image = ":items/images/unidad_gomita.png" }, --184
	{ name = "Paca de Weed", description = "Paca de marihuana para procesar en gomitas.", image = ":items/images/paca_weed.png" }, --185
	{ name = "Saborizante Gomitas", description = "Saborizante para la mezcla de gomitas.", image = ":items/images/saborizante.png" }, --186
	{ name = "Gelatina Gomitas", description = "Gelatina base para la mezcla de gomitas.", image = ":items/images/gelatina.png" }, --187
	{ name = "Bolsa vacía Don Gummy", description = "Bolsa vacía para empacar gomitas en la mesa de producción.", image = ":items/images/gomitas_bolsa_vacia.png" }, --188
	{ name = "Anillo de Diamantes", description = "Joya equipable. Úsala para ponerla o quitarla.", image = ":items/images/anillo.png" }, --189
	{ name = "Reloj Audemars Piguet", description = "Reloj equipable. Úsalo para ponerlo o quitarlo.", image = ":items/images/ap_1.png" }, --190
	{ name = "Aretas W De Diamantes", description = "Aretas equipables. Úsalas para ponerlas o quitarlas.", image = ":items/images/aretas_w.png" }, --191
	{ name = "Aretas De Zafiro", description = "Aretas equipables. Úsalas para ponerlas o quitarlas.", image = ":items/images/aretas.png" }, --192
	{ name = "Manilla Cubana VVS1", description = "Manilla equipable. Úsala para ponerla o quitarla.", image = ":items/images/cubana_manilla.png" }, --193
	{ name = "Reloj Patek Philippe", description = "Reloj equipable. Úsalo para ponerlo o quitarlo.", image = ":items/images/patek_1.png" }, --194
	{ name = "Reloj Richard Mille", description = "Reloj equipable. Úsalo para ponerlo o quitarlo.", image = ":items/images/rm_1.png" }, --195
	{ name = "Drone", description = "Drone teledirigido. Úsalo para lanzarlo. N recoger, X hover. Se puede derribar a tiros.", image = ":items/images/196.png" }, --196
	{ name = "IWI Tavor TAR-21", description = "Fusil policial. Mismas características que la M4. Úsalo para equiparlo y /guardararma para guardarlo.", image = ":items/images/197.png" }, --197
	{ name = "Pipeta", description = "Cilindro explosivo. Doble clic para cargarla en la mano; otra vez para colocarla en el suelo (mecha 10 min).", image = true }, --198
	{ name = "Bastón", description = "Arma cuerpo a cuerpo. Úsalo para sacarlo. Pega como la pala. /guardararma para guardarlo.", image = ":new_arma/icono/baston.png" }, --199
	{ name = "Bandeja de evidencia", description = "Bandeja de policía y ejército. Doble clic para ver lo incautado. Se entrega en la sala de evidencias.", image = function(value)
		if (tonumber(value) or 0) > 0 then
			return ":crp_inventory/files/assets/evidence_deposit_items.png"
		end
		return ":crp_inventory/files/assets/evidence_deposit.png"
	end }, --200
	{ name = "Acelerador", image = ":crp_basurero_new/files/items/ilegal/acetona.png" }, --201
	{ name = "Lampara", image = ":crp_basurero_new/files/items/ilegal/lampara.png" }, --202
	{ name = "Quimico", image = ":crp_basurero_new/files/items/ilegal/quimico.png" }, --203
	{ name = "Bolsa de hoja de coca", image = ":crp_basurero_new/files/items/ilegal/hojas_coca.png" }, --204
	{ name = "Destiladora", description = "Herramienta de laboratorio. El valor indica las tandas restantes.", image = true }, --205
	{ name = "Gramera", description = "Herramienta de laboratorio. El valor indica las tandas restantes.", image = true }, --206
	{ name = "Paca de coca", image = true }, --207
	{ name = "Balde vacío", description = "Balde vacío para ordeñar en la granja.", image = ":crp_trabajo_lechera/items/valde_vacio.png" }, --208
	{ name = "Botella vacía de leche", description = "Botella vacía para ordeñar en la granja.", image = ":crp_trabajo_lechera/items/botella_vacia_leche.png" }, --209
	{ name = "Balde de leche", description = "Leche de vaca. Véndela al comprador de la granja.", image = ":crp_trabajo_lechera/items/valde_leche.png" }, --210
}
  
--

function getName( id )
	id = tonumber(id) or id
	if id then
		return item_list[ id ] and item_list[ id ].name or " "
	end
end

function getDescription( id )
	id = tonumber(id) or id
	return item_list[ id ] and item_list[ id ].description or ""
end

function getImage( id, value, name )
	id = tonumber(id) or id
	local safeName = tostring(name or ""):lower()
	if id == 133 or id == 36 then return ":items/images/dinerosucio.png" end
	if id == 145 then return ":items/images/gorra_white.png" end
	if id == 146 then return ":items/images/gorra_cap1.png" end
	if id == 147 then return ":shops-interfaz/icons/shop.png" end
	if id == 160 then return ":items/images/gorro_vans.png" end
	if id == 161 then return ":items/images/gorro_nike.png" end
	if id == 162 then return ":items/images/marcaraJavivi.png" end
	if id == 163 then return ":items/images/gafasCross.png" end
	if id == 164 then return ":items/images/chalecoSupreme.png" end
	if id == 165 then return ":items/images/versace.png" end
	if id == 197 then return ":items/images/197.png" end
	if id == 199 then return ":new_arma/icono/baston.png" end
	if safeName:find("tavor") or safeName:find("tar-21") or safeName:find("tar21") then
		return ":items/images/197.png"
	end
	-- Versace antes que el filtro generico "gafas" (ej. nombre custom "Gafas Versace").
	if safeName:find("versace") or safeName:find("lentes_versace") or safeName:find("lentesversace") then
		return ":items/images/versace.png"
	end
	if safeName:find("gafas") or safeName:find("lentes_cross") or safeName:find("gafas_cross") then
		return ":items/images/gafasCross.png"
	end
	if safeName:find("chaleco") or safeName:find("chalecosupreme") or safeName:find("chaleco_supreme") then
		return ":items/images/chalecoSupreme.png"
	end
	if id == 158 and tonumber(value) == 2 then return ":items/images/cadena_bandido.png" end
	local n = normItemName(name)
	if n:find("todito", 1, true) then
		return img("3")
	end
	if n:find("pizza", 1, true) and id ~= 6 then
		return img("pizza1")
	end
	return item_list[ id ] and (
		type( item_list[ id ].image ) == "function" and item_list[ id ].image( value, name )  or
			item_list[ id ].image == true and img( id ) or
			item_list[ id ].image
	)
end