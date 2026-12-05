--[[
	Tarjetas de compra — mismo estilo que las de produccion-coca,
	pero con la paleta roja de la tienda.

	El servidor avisa con:
		triggerClientEvent( player, "shops:bought", resourceRoot,
			itemID, valor, nombre, precio, cantidad )
]]

----------------------------------------------------------------------
-- AJUSTES
----------------------------------------------------------------------
local DURACION   = 3000 -- ms que dura cada tarjeta en pantalla
local MAX_VISIBLE = 4   -- tarjetas a la vez; la mas vieja se cae

-- Sonido local de la compra. Una sola vez por tanda, aunque lleguen
-- varios shops:bought seguidos (un evento por unidad).
local SONIDO_COMPRA = "sound.mp3"
local SONIDO_VOLUMEN = 0.7
local ultimoSonido = 0

local sw, sh = guiGetScreenSize()

local function metrics()
	sw, sh = guiGetScreenSize()
	local s = math.min(sw / 1920, sh / 1080)
	if s < 0.01 then s = 0.01 end
	return s
end

local function px(n)
	return n * metrics()
end

local CARD_W, CARD_H, CARD_GAP = 156, 172, 10

local fontBold  = "default-bold"
local fontSmall = "default"
local fontsReady = false
local toastTex = nil

local function loadFonts()
	if fontsReady then
		return
	end
	fontsReady = true
	local s = metrics()
	local bold = dxCreateFont("fonts/sfprodisplay-bold.ttf", math.max(9, math.floor(12 * s)), false, "cleartype")
	local light = dxCreateFont("fonts/sfprodisplaylight.otf", math.max(9, math.floor(11 * s)), false, "cleartype")
	if bold and isElement(bold) then
		fontBold = bold
	end
	if light and isElement(light) then
		fontSmall = light
	end
	if not toastTex or not isElement(toastTex) then
		toastTex = dxCreateTexture("files/toast.png", "argb", false, "clamp")
	end
end

----------------------------------------------------------------------
-- ESTADO
----------------------------------------------------------------------
local compras = {}

local function formatearPrecio(n)
	n = math.floor(tonumber(n) or 0)
	local texto = tostring(n)
	local sep = texto:reverse():gsub("(%d%d%d)", "%1."):reverse()
	sep = sep:gsub("^%.", "")
	return "$" .. sep
end

local function resolverImagen(itemID, valor, nombre)
	if not exports.items then
		return nil
	end
	local ok, ruta = pcall(function()
		return exports.items:getImage(itemID, valor, nombre)
	end)
	if not ok or not ruta then
		return nil
	end
	if type(ruta) == "table" then
		ruta = ruta[1]
	end
	return (type(ruta) == "string") and ruta or nil
end

local function resolverNombre(itemID, nombre)
	if nombre and nombre ~= "" then
		return nombre
	end
	if not exports.items then
		return ""
	end
	local ok, n = pcall(function()
		return exports.items:getName(itemID)
	end)
	return (ok and n) or ""
end

local function sonarCompra()
	local ahora = getTickCount()
	if ahora - ultimoSonido < 700 then
		return
	end
	ultimoSonido = ahora
	local s = playSound(SONIDO_COMPRA)
	if s then
		setSoundVolume(s, SONIDO_VOLUMEN)
	end
end

----------------------------------------------------------------------
-- DIBUJO
----------------------------------------------------------------------
local renderHooked = false
local onRender

local function syncRender()
	local need = (#compras > 0)
	if need and not renderHooked then
		addEventHandler("onClientRender", root, onRender)
		renderHooked = true
	elseif not need and renderHooked then
		removeEventHandler("onClientRender", root, onRender)
		renderHooked = false
	end
end

local function dibujarTarjeta(x, y, w, h, alpha)
	if toastTex and isElement(toastTex) then
		dxDrawImage(x, y, w, h, toastTex, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
		return
	end
	dxDrawRectangle(x, y, w, h, tocolor(9, 11, 15, math.floor(alpha * 0.96)), true)
end

onRender = function()
	local now = getTickCount()

	for i = #compras, 1, -1 do
		if now - compras[i].inicio >= DURACION then
			table.remove(compras, i)
		end
	end

	local n = #compras
	if n == 0 then
		syncRender()
		return
	end

	local cardW, cardH, gap = px(CARD_W), px(CARD_H), px(CARD_GAP)
	local icon = px(64)
	local totalW = n * cardW + (n - 1) * gap
	local startX = (sw - totalW) / 2
	local baseY = sh - cardH - px(70)

	for i, compra in ipairs(compras) do
		local frac = (now - compra.inicio) / DURACION

		local desliz, alpha = 0, 255
		if frac < 0.15 then
			local p = frac / 0.15
			desliz = (1 - p) * px(24)
			alpha = math.floor(255 * p)
		elseif frac > 0.8 then
			local p = (frac - 0.8) / 0.2
			desliz = p * px(24)
			alpha = math.floor(255 * (1 - p))
		end

		local cx = startX + (i - 1) * (cardW + gap)
		local cy = baseY + desliz

		dibujarTarjeta(cx, cy, cardW, cardH, alpha)

		dxDrawText("COMPRADO",
			cx + px(12), cy + px(12), cx + cardW - px(12), cy + px(28),
			tocolor(239, 28, 49, alpha), 1, fontBold, "left", "center", true, false, true)

		dxDrawText("x" .. compra.cantidad,
			cx + px(12), cy + px(30), cx + cardW - px(12), cy + px(46),
			tocolor(244, 241, 236, alpha), 1, fontBold, "left", "center", true, false, true)

		if compra.precio and compra.precio > 0 then
			dxDrawText("-" .. formatearPrecio(compra.precio),
				cx + px(12), cy + px(30), cx + cardW - px(12), cy + px(46),
				tocolor(244, 241, 236, alpha), 1, fontSmall, "right", "center", true, false, true)
		end

		if compra.imagen then
			dxDrawImage(cx + (cardW - icon) / 2, cy + px(52), icon, icon, compra.imagen,
				0, 0, 0, tocolor(255, 255, 255, alpha), true)
		end

		dxDrawText(string.upper(compra.nombre),
			cx + px(8), cy + cardH - px(36), cx + cardW - px(8), cy + cardH - px(10),
			tocolor(244, 241, 236, alpha), 1, fontSmall, "center", "center", true, false, true)
	end
end

----------------------------------------------------------------------
-- ENTRADA
----------------------------------------------------------------------
local function mostrarCompra(itemID, valor, nombre, precio, cantidad)
	loadFonts()

	itemID = tonumber(itemID)
	if not itemID then
		return
	end

	local qty = math.max(1, tonumber(cantidad) or 1)
	local costo = tonumber(precio) or 0
	local nombreRes = resolverNombre(itemID, nombre)
	local clave = tostring(itemID) .. "|" .. tostring(valor or "") .. "|" .. nombreRes

	for _, compra in ipairs(compras) do
		if compra.clave == clave then
			compra.cantidad = compra.cantidad + qty
			compra.precio = compra.precio + costo
			compra.inicio = getTickCount()
			sonarCompra()
			syncRender()
			return
		end
	end

	table.insert(compras, {
		itemID = itemID,
		clave = clave,
		cantidad = qty,
		precio = costo,
		nombre = nombreRes,
		imagen = resolverImagen(itemID, valor, nombre),
		inicio = getTickCount(),
	})

	while #compras > MAX_VISIBLE do
		table.remove(compras, 1)
	end

	sonarCompra()
	syncRender()
end

addEvent("shops:bought", true)
addEventHandler("shops:bought", resourceRoot, function(itemID, valor, nombre, precio, cantidad)
	mostrarCompra(itemID, valor, nombre, precio, cantidad)
end)

-- Para probar el aspecto sin gastar dinero: /testcompra [itemID] [precio]
addCommandHandler("testcompra", function(_, id, precio)
	mostrarCompra(tonumber(id) or 6, nil, nil, tonumber(precio) or 90000, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if renderHooked then
		removeEventHandler("onClientRender", root, onRender)
		renderHooked = false
	end
end)
