-- Requisitos (servidor): ACL de la lista + characters.pstaff = 1 + /staffduty activo.
config = {
	-- Radio máximo del wall (metros). Antes 99999 = mapa entero → IPB altísimo.
	["Distance"] = 200,
	-- Esqueleto solo cerca (muy caro en CPU).
	["SkeletonDistance"] = 70,
	-- Caja ESP hasta esta distancia.
	["BoxDistance"] = 140,
	-- Línea desde el cielo hasta esta distancia.
	["SkyLineDistance"] = 200,
	-- Si true, el esqueleto real solo en peds streameados (recomendado).
	["SkeletonOnlyStreamed"] = true,
	-- Fuera de stream: solo nombre + línea (sin silueta falsa cara).
	["FakeSkeleton"] = false,

	["ElementType"] = "player",
	["Acls"] = {
		"EncargadoMOD", "EncargadoEventos", "EncargadodeCreadoresdeContenido",
		"EncargadodeStaff", "EncargadoSupremo", "SupervisordeEncargados",
		"EncargadoAYP", "Helper", "Moderador", "GameOperator", "Administrador", "Desarrollador",
	},
	-- Element data del ID en pantalla (nil = usa "playerid" y luego el ID de sesión MTA).
	["IDSystem"] = "playerid",
	["Color"] = { 255, 255, 255, 255 },
	["HexColor"] = "#ffffff",
	["Skeleton"] = true,
	["SkeletonColor"] = { 255, 40, 40, 220 },
	["SkyLine"] = true,
	["SkyHeight"] = 140,
}
