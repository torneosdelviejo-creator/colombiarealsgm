--[[
	Mensaje de bienvenida de Colombia Reals.

	Todo lo editable esta aqui arriba. Para probar cambios sin reconectar:
	comando /bienvenida (reenvia el mensaje).
]]

local SERVIDOR = {
	nombre   = "COLOMBIA REALS",
	lema     = "Rol Serio",
	discord  = "discord.gg/colombiarealsrp",
	tecla    = "F1",
}

-- Retraso para que el mensaje no quede tapado al conectar.
local RETRASO = 1500

-- Separador de lineas (= ASCII, compatible con cualquier encoding del host).
local SEPARADOR = "="
local ANCHO = 36

local DEBUG_JOIN = false

local C = {
	borde    = "#8C0F1C",
	amarillo = "#FFCC00",
	azul     = "#3B6FE0",
	rojo     = "#E4283C",
	blanco   = "#FFFFFF",
	suave    = "#9AA0AC",
	discord  = "#8B7BFF",
	verde    = "#4CD97B",
}

local LINEA = C.borde .. string.rep(SEPARADOR, ANCHO)

local function enviar(player, texto)
	outputChatBox(texto, player, 255, 255, 255, true)
end

local function nombreLimpio(player)
	local nombre = getPlayerName(player) or "Jugador"
	return (nombre:gsub("#%x%x%x%x%x%x", ""))
end

local function dato(player, etiqueta, valor)
	enviar(player, C.suave .. "  " .. etiqueta .. string.rep(" ", 10 - #etiqueta) .. valor)
end

local function bienvenida(player)
	if not isElement(player) then
		return
	end

	local online = #getElementsByType("player")

	enviar(player, LINEA)
	enviar(player, "   " .. C.amarillo .. "COLOMBIA " .. C.azul .. "REALS"
		.. C.suave .. "   -   " .. SERVIDOR.lema)
	enviar(player, LINEA)
	enviar(player, C.blanco .. "  Bienvenido, " .. C.rojo .. nombreLimpio(player) .. C.blanco .. ".")

	dato(player, "Discord", C.discord .. SERVIDOR.discord)
	dato(player, "Ayuda", C.blanco .. "Pulsa " .. C.amarillo .. SERVIDOR.tecla
		.. C.blanco .. " para abrir el panel")
	dato(player, "En linea", C.verde .. online .. C.blanco
		.. (online == 1 and " jugador" or " jugadores"))

	enviar(player, LINEA)
	enviar(player, C.suave .. "  Gracias por escoger " .. C.rojo .. "Colombia Reals"
		.. C.suave .. ". Disfruta tu rol.")
end

addEventHandler("onPlayerJoin", root, function()
	local player = source

	if DEBUG_JOIN then
		outputServerLog(string.format(
			"[bienvenida] entra %s | serial %s | ip %s | online %d",
			getPlayerName(player),
			getPlayerSerial(player) or "-",
			getPlayerIP(player) or "-",
			#getElementsByType("player")
		))
	end

	setTimer(bienvenida, RETRASO, 1, player)
end)

addCommandHandler("bienvenida", function(player)
	bienvenida(player)
end)
