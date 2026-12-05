--[[
  Ajusta nombres de tabla/columnas si tu esquema difiere.
  markOfflineGlobally: cada tick pone 0 a todos y 1 a los conectados (2 queries que recorren la tabla).
]]

Config = {
	tableName = "characters", --[[COLOCA EL NOMBRE DE TU TABLA DE PERSONAJES]]
	idColumn = "characterID", --[[COLOCA eL NOMBRE DE LA COLUMNA QUE MANEJA EL ID DE PERSONAJES]]
	intervalMs = 60000,

	-- +1 cada minuto solo a personajes con jugador logueado
	columnMinutes = "crp_tick_minutes",
	-- Último “latido” del tick (NOW) para jugadores en línea
	columnPulse = "crp_tick_last_pulse",

	-- Si true, añade columna TINYINT y cada minuto: todos 0, online 1
	markOfflineGlobally = true,
	columnOnlineFlag = "crp_tick_online",

	discord = {
		enabled = true,
		-- Solo se carga en servidor; nunca se envía al cliente.
		webhookUrl = "https://discord.com/api/webhooks/", --[[WEBHOOK DEL CANAL DE DISCORD]]
		updateIntervalMs = 60000,
		title = "Personajes Online | COL REALS",
		footer = "COL REALS | Actualizado automáticamente",
		color = 0xF4C430,
		username = "Colombia Reals Status",
		-- vip_insignias >= 2 se muestra como VIP+.
		vipPlusMinInsignias = 2,
		messageIdFile = "discord_message_id.txt",
	},
}
