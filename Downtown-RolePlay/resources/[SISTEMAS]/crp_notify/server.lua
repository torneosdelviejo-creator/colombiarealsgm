local EVENT = "crp_notify:push"

local function resolveTargets(player)
	if player == root or player == getRootElement() then
		return getElementsByType("player")
	end
	if isElement(player) and getElementType(player) == "player" then
		return { player }
	end
	return {}
end

local function push(player, notifyType, title, message, extra)
	title = tostring(title or "")
	message = tostring(message or "")
	notifyType = tostring(notifyType or "default"):lower()

	for _, plr in ipairs(resolveTargets(player)) do
		triggerClientEvent(plr, EVENT, plr, notifyType, title, message, extra or {})
	end
end

function AddSuccess(player, title, message, extra)
	push(player, "success", title, message, extra)
end

function AddError(player, title, message, extra)
	push(player, "error", title, message, extra)
end

function AddWarning(player, title, message, extra)
	push(player, "warning", title, message, extra)
end

function AddInfo(player, title, message, extra)
	push(player, "info", title, message, extra)
end

function AddDefault(player, variant, title, message, extra)
	push(player, variant, title, message, extra)
end

function AddInteract(player, title, message, key)
	push(player, "interact", title, message, { key = key or "E" })
end

function AddObjective(player, title, message, progress)
	push(player, "objective", title, message, { progress = tonumber(progress) or 0 })
end

function AddTimer(player, title, message, seconds)
	push(player, "timer", title, message, { seconds = tonumber(seconds) or 0 })
end
