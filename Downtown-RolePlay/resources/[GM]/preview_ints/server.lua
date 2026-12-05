--[[
	Previsualiza interiores de usuarios que llevan más de 5 meses sin entrar
	con ninguno de sus personajes. lastLogin sale de characters.
	Un userID con otro personaje activo no entra en la lista.
]]

local MESES = 5
local POR_PAGINA = 10
local retorno = {}

local TIPOS = {
	[0] = "Genérico",
	[1] = "Casa",
	[2] = "Negocio",
	[3] = "Alquiler",
}

local function esStaff(player)
	return hasObjectPermissionTo(player, "command.modchat", false)
		or hasObjectPermissionTo(player, "command.restart", false)
end

local function tipoNombre(tipo)
	return TIPOS[tonumber(tipo) or -1] or tostring(tipo)
end

local function espacioDe(fila)
	local ok, name = pcall(function()
		return exports.interiors:getInteriorIDAt(fila.insideX, fila.insideY, fila.insideZ, fila.insideInterior)
	end)
	if ok and type(name) == "string" and name ~= "" then
		return name
	end
	return "desconocido"
end

local function cargarInactivos()
	local sql = [[
		SELECT i.interiorID, i.interiorName, i.interiorType, i.interiorPrice, i.characterID,
		       i.insideX, i.insideY, i.insideZ, i.insideInterior,
		       i.outsideX, i.outsideY, i.outsideZ, i.outsideInterior, i.outsideDimension,
		       i.idasociado,
		       c.userID, c.characterName, c.lastLogin AS charLogin,
		       u.lastSeen
		FROM interiors i
		INNER JOIN characters c ON c.characterID = i.characterID
		INNER JOIN (
			SELECT userID, MAX(lastLogin) AS lastSeen
			FROM characters
			GROUP BY userID
		) u ON u.userID = c.userID
		WHERE i.characterID > 0
		  AND (u.lastSeen IS NULL OR u.lastSeen < DATE_SUB(NOW(), INTERVAL ]] .. MESES .. [[ MONTH))
	]]
	local filas, err = exports.sql:query_assoc(sql)
	if not filas then
		return nil, err
	end

	local lista = {}
	local espacios = {}
	local usuarios = {}

	for i = 1, #filas do
		local fila = filas[i]
		fila.espacio = espacioDe(fila)
		lista[#lista + 1] = fila
		usuarios[tonumber(fila.userID) or fila.userID] = true

		local grupo = espacios[fila.espacio]
		if not grupo then
			grupo = { nombre = fila.espacio, cantidad = 0, ejemplo = fila.interiorID, interiores = {} }
			espacios[fila.espacio] = grupo
		end
		grupo.cantidad = grupo.cantidad + 1
		grupo.interiores[#grupo.interiores + 1] = fila
	end

	local orden = {}
	for _, grupo in pairs(espacios) do
		orden[#orden + 1] = grupo
	end
	table.sort(orden, function(a, b)
		if a.cantidad ~= b.cantidad then
			return a.cantidad > b.cantidad
		end
		return a.nombre < b.nombre
	end)

	local nUsuarios = 0
	for _ in pairs(usuarios) do
		nUsuarios = nUsuarios + 1
	end

	return {
		lista = lista,
		espacios = espacios,
		orden = orden,
		usuarios = nUsuarios,
	}
end

local function buscarPorId(datos, id)
	id = tonumber(id)
	if not id then
		return nil
	end
	for i = 1, #datos.lista do
		if tonumber(datos.lista[i].interiorID) == id then
			return datos.lista[i]
		end
	end
end

local function ultimaConexion(fila)
	if fila.lastSeen == nil or fila.lastSeen == "" then
		return "nunca"
	end
	return tostring(fila.lastSeen)
end

local function guardarRetorno(player)
	if retorno[player] then
		return
	end
	local x, y, z = getElementPosition(player)
	retorno[player] = {
		x = x, y = y, z = z,
		interior = getElementInterior(player),
		dimension = getElementDimension(player),
	}
end

local function entrar(player, fila)
	guardarRetorno(player)
	if isPedInVehicle(player) then
		removePedFromVehicle(player)
	end
	setElementPosition(player, fila.insideX, fila.insideY, fila.insideZ + 0.2)
	setElementInterior(player, tonumber(fila.insideInterior) or 0)
	setElementDimension(player, tonumber(fila.interiorID) or 0)
	outputChatBox("Dentro del interior #" .. tostring(fila.interiorID) .. " (" .. fila.espacio .. "). /previewints volver para salir.", player, 0, 255, 0)
	outputChatBox("Nombre: " .. tostring(fila.interiorName) .. " | Tipo: " .. tipoNombre(fila.interiorType) .. " | Precio: " .. tostring(fila.interiorPrice), player, 255, 255, 255)
	outputChatBox("Titular: " .. tostring(fila.characterName or "?") .. " (character " .. tostring(fila.characterID) .. ", user " .. tostring(fila.userID) .. ")", player, 255, 255, 255)
	outputChatBox("Última conexión de la cuenta: " .. ultimaConexion(fila), player, 255, 255, 255)
end

local function mostrarInfo(player, fila)
	outputChatBox("-- Datos del interior #" .. tostring(fila.interiorID) .. " --", player, 255, 255, 255)
	outputChatBox("Nombre: " .. tostring(fila.interiorName), player, 255, 255, 255)
	outputChatBox("Espacio: " .. tostring(fila.espacio), player, 255, 255, 255)
	outputChatBox("Tipo: " .. tipoNombre(fila.interiorType), player, 255, 255, 255)
	outputChatBox("Titular: " .. tostring(fila.characterName or "?") .. " | characterID " .. tostring(fila.characterID) .. " | userID " .. tostring(fila.userID), player, 255, 255, 255)
	outputChatBox("Precio: " .. tostring(fila.interiorPrice), player, 255, 255, 255)
	outputChatBox("Última conexión de la cuenta: " .. ultimaConexion(fila), player, 255, 255, 255)
	if tonumber(fila.idasociado) and tonumber(fila.idasociado) >= 1 then
		outputChatBox("ID del interior asociado: " .. tostring(fila.idasociado), player, 255, 255, 255)
	end
end

local function listarEspacios(player, datos, pagina)
	local total = #datos.orden
	local paginas = math.max(1, math.ceil(total / POR_PAGINA))
	pagina = math.max(1, math.min(tonumber(pagina) or 1, paginas))
	local desde = (pagina - 1) * POR_PAGINA + 1
	local hasta = math.min(total, desde + POR_PAGINA - 1)

	outputChatBox("Usuarios inactivos +" .. MESES .. " meses: " .. datos.usuarios .. " | Interiores: " .. #datos.lista .. " | Espacios: " .. total, player, 80, 180, 255)
	if total == 0 then
		outputChatBox("No hay interiores de cuentas sin conexión en ese plazo.", player, 255, 200, 80)
		return
	end
	outputChatBox("Espacios, página " .. pagina .. "/" .. paginas .. ". /previewints ir [id o espacio]", player, 255, 255, 255)
	for i = desde, hasta do
		local grupo = datos.orden[i]
		outputChatBox(grupo.nombre .. "  x" .. grupo.cantidad .. "  (ejemplo #" .. tostring(grupo.ejemplo) .. ")", player, 255, 255, 255)
	end
end

addCommandHandler("previewints", function(player, _, sub, arg)
	if not esStaff(player) then
		return
	end

	sub = sub and tostring(sub):lower() or nil

	if sub == "volver" then
		local pos = retorno[player]
		if not pos then
			outputChatBox("No hay una posición guardada.", player, 255, 80, 80)
			return
		end
		setElementPosition(player, pos.x, pos.y, pos.z)
		setElementInterior(player, pos.interior)
		setElementDimension(player, pos.dimension)
		retorno[player] = nil
		outputChatBox("Has vuelto al sitio anterior.", player, 0, 255, 0)
		return
	end

	local datos, err = cargarInactivos()
	if not datos then
		outputChatBox("No se pudo leer la base de interiores. " .. tostring(err or ""), player, 255, 0, 0)
		return
	end

	if sub == nil or tonumber(sub) then
		listarEspacios(player, datos, tonumber(sub) or 1)
		return
	end

	if sub == "ayuda" then
		outputChatBox("/previewints [página] — espacios de cuentas inactivas +" .. MESES .. " meses.", player, 255, 255, 255)
		outputChatBox("/previewints ir [interiorID o espacio] — entrar a mirarlo.", player, 255, 255, 255)
		outputChatBox("/previewints espacio [nombre] — interiores de ese espacio.", player, 255, 255, 255)
		outputChatBox("/previewints info — datos del interior en el que estás, si aplica.", player, 255, 255, 255)
		outputChatBox("/previewints volver — salir de la previsualización.", player, 255, 255, 255)
		return
	end

	if sub == "info" then
		local fila = buscarPorId(datos, getElementDimension(player))
		if not fila then
			outputChatBox("No estás dentro de un interior de un usuario inactivo.", player, 255, 80, 80)
			return
		end
		mostrarInfo(player, fila)
		return
	end

	if sub == "espacio" then
		local nombre = arg and tostring(arg):lower() or ""
		local grupo = datos.espacios[nombre]
		if not grupo then
			outputChatBox("Ese espacio no está entre los inactivos. Mira /previewints.", player, 255, 80, 80)
			return
		end
		outputChatBox(grupo.nombre .. ": " .. grupo.cantidad .. " interiores.", player, 80, 180, 255)
		local tope = math.min(grupo.cantidad, 15)
		for i = 1, tope do
			local fila = grupo.interiores[i]
			outputChatBox("#" .. tostring(fila.interiorID) .. " " .. tostring(fila.interiorName) .. " | " .. tostring(fila.characterName or "?") .. " | user " .. tostring(fila.userID) .. " | " .. ultimaConexion(fila), player, 255, 255, 255)
		end
		if grupo.cantidad > tope then
			outputChatBox("Hay " .. (grupo.cantidad - tope) .. " más. Entra con /previewints ir [id].", player, 255, 200, 80)
		end
		return
	end

	if sub == "ir" then
		local fila = buscarPorId(datos, arg)
		if not fila and arg then
			local grupo = datos.espacios[tostring(arg):lower()]
			fila = grupo and grupo.interiores[1]
		end
		if not fila then
			outputChatBox("Uso: /previewints ir [interiorID o espacio]", player, 255, 255, 255)
			return
		end
		entrar(player, fila)
		return
	end

	outputChatBox("Uso: /previewints [página] | ir | espacio | info | volver | ayuda", player, 255, 255, 255)
end)

addEventHandler("onPlayerQuit", root, function()
	retorno[source] = nil
end)
