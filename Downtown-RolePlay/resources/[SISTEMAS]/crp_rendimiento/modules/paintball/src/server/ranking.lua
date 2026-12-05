local STATS_TABLE = "paintball_stats"

local function rankingSqlReady()
	local res = getResourceFromName("sql")
	return res and getResourceState(res) == "running" and exports.sql and exports.sql.query_free
end

local function rankingCharId(player)
	if not isElement(player) then
		return nil
	end
	if exports.players and exports.players.getCharacterID then
		local cid = tonumber(exports.players:getCharacterID(player))
		if cid and cid > 0 then
			return cid
		end
	end
	return tonumber(getElementData(player, "characterID"))
end

local function rankingSafeName(player)
	return (getPlayerName(player) or "Jugador"):gsub("'", "")
end

function paintballRankingSetup()
	if not rankingSqlReady() then
		return false
	end
	return exports.sql:query_free([[
		CREATE TABLE IF NOT EXISTS ]] .. STATS_TABLE .. [[ (
			character_id INT NOT NULL PRIMARY KEY,
			name VARCHAR(48) NOT NULL,
			wins INT NOT NULL DEFAULT 0,
			kills INT NOT NULL DEFAULT 0,
			updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
		)
	]])
end

local function rankingEnsureRow(player)
	if not rankingSqlReady() then
		return nil
	end
	local cid = rankingCharId(player)
	if not cid then
		return nil
	end
	local name = rankingSafeName(player)
	exports.sql:query_free(
		"INSERT INTO " .. STATS_TABLE .. " (character_id, name, wins, kills) VALUES ("
			.. cid .. ", '%s', 0, 0) ON DUPLICATE KEY UPDATE name = VALUES(name)",
		name
	)
	return cid
end

function paintballRankingAddKill(player)
	local cid = rankingEnsureRow(player)
	if not cid then
		return
	end
	exports.sql:query_free("UPDATE " .. STATS_TABLE .. " SET kills = kills + 1 WHERE character_id = " .. cid)
end

function paintballRankingAddWin(player)
	local cid = rankingEnsureRow(player)
	if not cid then
		return
	end
	exports.sql:query_free("UPDATE " .. STATS_TABLE .. " SET wins = wins + 1 WHERE character_id = " .. cid)
end

function paintballRankingGetTop(kind, limit)
	limit = tonumber(limit) or 8
	if limit < 1 then
		limit = 8
	end
	if not rankingSqlReady() or not exports.sql.query_assoc then
		return {}
	end
	local col = (kind == "kills") and "kills" or "wins"
	local rows = exports.sql:query_assoc(
		"SELECT name, wins, kills FROM " .. STATS_TABLE .. " ORDER BY " .. col .. " DESC, name ASC LIMIT " .. limit
	)
	return type(rows) == "table" and rows or {}
end

addEventHandler("onResourceStart", resourceRoot, function()
	setTimer(paintballRankingSetup, 800, 1)
end)
