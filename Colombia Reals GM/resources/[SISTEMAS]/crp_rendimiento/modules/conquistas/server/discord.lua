--[[
	Logs de conquista a Discord (webhook).
]]

local WEBHOOK =
	"https://discord.com/api/webhooks/1535024447432691866/Cawv7tGIVq0iTOQz-lpKzH-O6dKUijoAOCxAWLD-yj_ZMlizngu5NOIP3XY7pJGm6UDu"

local function webhookCallback(responseData, errno)
	if errno ~= 0 and errno ~= false then
		outputDebugString("[crp_conquistas] Discord webhook errno=" .. tostring(errno), 2)
	end
end

--- @param title string
--- @param description string
--- @param color number|nil  Discord embed color (decimal)
--- @param fields table|nil  { { name=, value=, inline= }, ... }
function SendConquestDiscordLog(title, description, color, fields)
	if type(fetchRemote) ~= "function" then
		outputDebugString("[crp_conquistas] fetchRemote no disponible (ACL?)", 2)
		return false
	end

	local embed = {
		title = tostring(title or "Conquista"),
		description = tostring(description or ""),
		color = tonumber(color) or 15158332,
		timestamp = nil,
		footer = { text = "Colombia Reals · Conquistas" },
	}

	if type(fields) == "table" and #fields > 0 then
		embed.fields = fields
	end

	local payload = {
		username = "Conquistas CRP",
		embeds = { embed },
	}

	local json = toJSON(payload)
	if type(json) ~= "string" then
		return false
	end
	-- toJSON envuelve en [ ... ]; Discord espera el objeto
	json = json:sub(2, -2)

	local options = {
		method = "POST",
		headers = { ["Content-Type"] = "application/json" },
		postData = json,
		connectionAttempts = 2,
		connectTimeout = 5000,
	}

	fetchRemote(WEBHOOK, options, webhookCallback)
	return true
end
