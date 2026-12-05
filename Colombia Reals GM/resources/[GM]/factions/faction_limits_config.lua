--[[

	Cupos de miembros (servidor) y avisos si la facción supera el cupo contable.



	- member_cap_by_faction_type: cupo por defecto según factionType en BD.

	  1 = pública (25), 2 = privada (20), 3 = mafia (20), 4 = cartel (18), 5 = ganga (15).

	- member_cap_by_faction_id: cupo fijo por factionID; sustituye el de su factionType.

	- over_cap_cleanup_hours: texto del aviso (horas máximas indicadas para regularizar).

	- over_cap_check_interval_ms: cada cuántos ms repetir el aviso mientras sigan sobre cupo (0 = solo una vez al arrancar).

]]



faction_limits_cfg = {

	-- Cupo por factionType (prioridad menor que member_cap_by_faction_id).

	member_cap_by_faction_type = {

		[1] = 25, -- pública

		[2] = 20, -- privada

		[3] = 20, -- mafia

		[4] = 18, -- cartel

		[5] = 15, -- ganga

	},



	-- Horas que se indican en el aviso para regularizar el cupo.

	over_cap_cleanup_hours = 24,



	-- Cada cuántos milisegundos se comprueba de nuevo y, si siguen sobre cupo, se reenvía el aviso (mínimo 60000).

	-- Poner 0 para no repetir: solo un aviso ~12 s después de iniciar el recurso factions.

	over_cap_check_interval_ms = 21600000,



	-- Cupo por factionID (sustituye member_cap_by_faction_type para esa facción). Solo IDs presentes aquí.

	member_cap_by_faction_id = {

		[57] = 20,

		[56] = 20,

		[52] = 25,

		[49] = 20,

		[36] = 20,
		[63] = 20,
		[65] = 40,
		
		[13] = 40,

		[1] = 50,

		-- [12] = 30,

	},

}

