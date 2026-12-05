--[[
  API de sanciones (pendientes / aplicadas / realizadas).
  Pensada para usarse desde el juego y desde una página web (SQL o exports MTA).

  Estados:
    pendiente              -> creada, aún NO se aplica jail al jugador
    en_proceso             -> pendiente de web ya aplicada; cumpliendo jail
    evidencias_pendientes  -> jail por /jail del juego; falta subir evidencias
    realizada              -> sanción completa (p.ej. terminó el jail de web)
    anulada                -> cancelada (también validez = 0)
]]

SANCION_ESTADOS = {
	pendiente = true,
	en_proceso = true,
	evidencias_pendientes = true,
	realizada = true,
	anulada = true,
}

local function normalizeEstado(estado)
	estado = tostring(estado or ""):lower():gsub("%s+", "_")
	if estado == "completada" or estado == "completa" or estado == "done" then
		estado = "realizada"
	elseif estado == "pending" then
		estado = "pendiente"
	elseif estado == "applied" or estado == "aplicada" or estado == "evidencia" or estado == "evidencias" then
		estado = "evidencias_pendientes"
	elseif estado == "proceso" or estado == "in_process" or estado == "processing" or estado == "enproceso" then
		estado = "en_proceso"
	elseif estado == "cancelled" or estado == "cancelada" then
		estado = "anulada"
	end
	if not SANCION_ESTADOS[estado] then
		return nil
	end
	return estado
end

local function columnExists(name)
	local row = exports.sql:query_assoc_single(
		"SELECT COLUMN_NAME AS c FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sanciones' AND COLUMN_NAME = '%s'",
		name
	)
	return row and row.c ~= nil
end

function ensureSancionesSchema()
	local checks = {
		{ col = "staffResponsable", sql = "ALTER TABLE sanciones ADD COLUMN staffResponsable VARCHAR(128) NULL DEFAULT NULL AFTER staffID" },
		{ col = "tiempo", sql = "ALTER TABLE sanciones ADD COLUMN tiempo INT NOT NULL DEFAULT 0 AFTER validez" },
		{ col = "estado", sql = "ALTER TABLE sanciones ADD COLUMN estado VARCHAR(32) NOT NULL DEFAULT 'realizada' AFTER validez" },
		{ col = "origen", sql = "ALTER TABLE sanciones ADD COLUMN origen VARCHAR(16) NOT NULL DEFAULT 'juego' AFTER estado" },
		{ col = "evidencias", sql = "ALTER TABLE sanciones ADD COLUMN evidencias TEXT NULL AFTER tiempo" },
		{ col = "notas", sql = "ALTER TABLE sanciones ADD COLUMN notas TEXT NULL AFTER evidencias" },
	}

	-- Si ya existía `tiempo` después de validez, insertar estado/origen en el orden correcto
	-- puede fallar el AFTER; reintentamos sin AFTER.
	for _, info in ipairs(checks) do
		if not columnExists(info.col) then
			local ok, err = exports.sql:query_free(info.sql)
			if not ok then
				local fallback = info.sql:gsub(" AFTER %w+", "")
				ok, err = exports.sql:query_free(fallback)
			end
			if not ok then
				outputDebugString("[sanciones_Reals] No se pudo agregar columna " .. info.col .. ": " .. tostring(err), 1)
			else
				outputDebugString("[sanciones_Reals] Columna " .. info.col .. " agregada a sanciones.", 3)
			end
		end
	end

	local reglaCol = exports.sql:query_assoc_single(
		"SELECT DATA_TYPE AS t FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'sanciones' AND COLUMN_NAME = 'regla'"
	)
	if reglaCol and tostring(reglaCol.t):lower() ~= "varchar" and tostring(reglaCol.t):lower() ~= "text" then
		local ok, err = exports.sql:query_free("ALTER TABLE sanciones MODIFY COLUMN regla VARCHAR(255) NOT NULL DEFAULT ''")
		if not ok then
			outputDebugString("[sanciones_Reals] No se pudo convertir regla a VARCHAR: " .. tostring(err), 1)
		end
	end
end

--[[
  data = {
    userID (required),
    staffID (optional, default -1),
    staffResponsable (optional),
    regla / motivo (required),
    tiempo (minutes, required >= 0; pendiente puede ser >0 para futuro),
    estado: pendiente | evidencias_pendientes | realizada | anulada,
    origen: juego | web,
    evidencias (optional string/urls),
    notas (optional),
    validez (optional, default 1; 0 si anulada),
  }
  returns: sancionID, errorMessage
]]
function createSancion(data)
	if type(data) ~= "table" then
		return false, "data debe ser tabla"
	end

	local userID = tonumber(data.userID)
	local motivo = tostring(data.regla or data.motivo or "")
	local tiempo = math.floor(tonumber(data.tiempo) or 0)
	local estado = normalizeEstado(data.estado or "pendiente")
	local origen = tostring(data.origen or "web"):lower()
	if origen ~= "juego" and origen ~= "web" then
		origen = "web"
	end

	if not userID or userID <= 0 then
		return false, "userID invalido"
	end
	if motivo == "" then
		return false, "motivo/regla vacio"
	end
	if not estado then
		return false, "estado invalido"
	end
	if tiempo < 0 then
		return false, "tiempo invalido"
	end
	-- Jail inmediato exige tiempo > 0; pendientes también deberían tener tiempo previsto.
	if estado ~= "anulada" and tiempo <= 0 then
		return false, "tiempo debe ser > 0"
	end

	local staffID = tonumber(data.staffID) or -1
	local staffName = tostring(data.staffResponsable or data.staffName or "Web/Sistema")
	local evidencias = data.evidencias ~= nil and tostring(data.evidencias) or nil
	local notas = data.notas ~= nil and tostring(data.notas) or nil
	local validez = tonumber(data.validez)
	if validez == nil then
		validez = (estado == "anulada") and 0 or 1
	end
	if estado == "anulada" then
		validez = 0
	end

	local cols = { "userID", "staffID", "staffResponsable", "regla", "validez", "estado", "origen", "tiempo" }
	local vals = {
		tostring(userID),
		tostring(staffID),
		"'%s'",
		"'%s'",
		tostring(validez),
		"'%s'",
		"'%s'",
		tostring(tiempo),
	}
	local args = { staffName, motivo, estado, origen }

	if evidencias ~= nil then
		cols[#cols + 1] = "evidencias"
		vals[#vals + 1] = "'%s'"
		args[#args + 1] = evidencias
	end
	if notas ~= nil then
		cols[#cols + 1] = "notas"
		vals[#vals + 1] = "'%s'"
		args[#args + 1] = notas
	end

	local sql = "INSERT INTO sanciones (" .. table.concat(cols, ", ") .. ") VALUES (" .. table.concat(vals, ", ") .. ")"
	local sancionID, err = exports.sql:query_insertid(sql, unpack(args))
	if not sancionID then
		outputDebugString("[sanciones_Reals] createSancion fallo: " .. tostring(err), 1)
		return false, err or "INSERT fallido"
	end

	-- Si quedó pendiente y el jugador está online con PJ, aplicar jail ya
	if estado == "pendiente" and type(tryApplyPendingForUserID) == "function" then
		tryApplyPendingForUserID(userID)
	end

	return sancionID
end

function getSancion(sancionID)
	sancionID = tonumber(sancionID)
	if not sancionID then
		return false, "sancionID invalido"
	end
	local row = exports.sql:query_assoc_single("SELECT * FROM sanciones WHERE sancionID = " .. sancionID)
	if not row then
		return false, "no encontrada"
	end
	return row
end

--[[
  filters = {
    userID, estado, origen, validez,
    limit (default 50, max 200),
    offset (default 0),
  }
]]
function listSanciones(filters)
	filters = type(filters) == "table" and filters or {}
	local where = {}

	if filters.userID then
		where[#where + 1] = "userID = " .. tonumber(filters.userID)
	end
	if filters.estado then
		local e = normalizeEstado(filters.estado)
		if e then
			where[#where + 1] = "estado = '" .. e .. "'"
		end
	end
	if filters.origen then
		where[#where + 1] = "origen = '" .. tostring(filters.origen):lower() .. "'"
	end
	if filters.validez ~= nil then
		where[#where + 1] = "validez = " .. tonumber(filters.validez)
	end

	local limit = math.min(math.max(tonumber(filters.limit) or 50, 1), 200)
	local offset = math.max(tonumber(filters.offset) or 0, 0)
	local sql = "SELECT * FROM sanciones"
	if #where > 0 then
		sql = sql .. " WHERE " .. table.concat(where, " AND ")
	end
	sql = sql .. " ORDER BY sancionID DESC LIMIT " .. limit .. " OFFSET " .. offset

	local rows = exports.sql:query_assoc(sql)
	if not rows then
		return {}
	end
	return rows
end

function updateSancionEstado(sancionID, estado, extras)
	sancionID = tonumber(sancionID)
	estado = normalizeEstado(estado)
	extras = type(extras) == "table" and extras or {}
	if not sancionID then
		return false, "sancionID invalido"
	end
	if not estado then
		return false, "estado invalido"
	end

	local sets = { "estado = '%s'" }
	local args = { estado }

	if estado == "anulada" then
		sets[#sets + 1] = "validez = 0"
	elseif extras.validez ~= nil then
		sets[#sets + 1] = "validez = " .. tonumber(extras.validez)
	elseif estado == "realizada" or estado == "evidencias_pendientes" or estado == "pendiente" or estado == "en_proceso" then
		sets[#sets + 1] = "validez = 1"
	end

	if extras.evidencias ~= nil then
		sets[#sets + 1] = "evidencias = '%s'"
		args[#args + 1] = tostring(extras.evidencias)
	end
	if extras.notas ~= nil then
		sets[#sets + 1] = "notas = '%s'"
		args[#args + 1] = tostring(extras.notas)
	end

	local sql = "UPDATE sanciones SET " .. table.concat(sets, ", ") .. " WHERE sancionID = " .. sancionID
	local ok, err = exports.sql:query_free(sql, unpack(args))
	if not ok then
		return false, err or "UPDATE fallido"
	end
	return true
end

-- Atajos pensados para la web / exports
function createSancionPendiente(userID, tiempo, motivo, staffID, staffName, notas)
	return createSancion({
		userID = userID,
		tiempo = tiempo,
		regla = motivo,
		staffID = staffID,
		staffResponsable = staffName or "Web",
		estado = "pendiente",
		origen = "web",
		notas = notas,
	})
end

function createSancionRealizada(userID, tiempo, motivo, staffID, staffName, evidencias, notas)
	return createSancion({
		userID = userID,
		tiempo = tiempo,
		regla = motivo,
		staffID = staffID,
		staffResponsable = staffName or "Web",
		estado = "realizada",
		origen = "web",
		evidencias = evidencias,
		notas = notas,
	})
end

function createSancionAplicadaSinEvidencia(userID, tiempo, motivo, staffID, staffName, notas)
	return createSancion({
		userID = userID,
		tiempo = tiempo,
		regla = motivo,
		staffID = staffID,
		staffResponsable = staffName or "Sistema",
		estado = "evidencias_pendientes",
		origen = "juego",
		notas = notas,
	})
end

function marcarEvidenciasSancion(sancionID, evidencias, marcarRealizada)
	local extras = { evidencias = evidencias }
	local estado = marcarRealizada and "realizada" or "evidencias_pendientes"
	if evidencias and tostring(evidencias) ~= "" and marcarRealizada ~= false then
		estado = "realizada"
	end
	return updateSancionEstado(sancionID, estado, extras)
end

addEventHandler("onResourceStart", resourceRoot, function()
	ensureSancionesSchema()
end)

-- Alias legacy para panel/web
function jailWeb(userID, tiempo, motivo, staffID, staffName, estado, evidencias, notas)
	if type(userID) == "table" then
		userID.origen = userID.origen or "web"
		return createSancion(userID)
	end
	return createSancion({
		userID = userID,
		tiempo = tiempo,
		regla = motivo,
		staffID = staffID,
		staffResponsable = staffName or "Web",
		estado = estado or "pendiente",
		origen = "web",
		evidencias = evidencias,
		notas = notas,
	})
end

function serverJail(...)
	return jailWeb(...)
end
