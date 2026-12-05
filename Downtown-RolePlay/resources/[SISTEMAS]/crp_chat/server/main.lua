--[[ crp_chat — relay de mensajes hacia el sistema de chat existente ]]

local FLOOD_MS = 400
local lastSend = {}

local function trim(s)
    return tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function canSend(player)
    local now = getTickCount()
    local prev = lastSend[player] or 0
    if now - prev < FLOOD_MS then
        return false
    end
    lastSend[player] = now
    return true
end

-- /me propio: acción visible para jugadores en un radio de 7 metros
local ME_RANGE = 7

addCommandHandler("me", function(player, _, ...)
    local message = trim(table.concat({ ... }, " "))
    if message == "" then
        outputChatBox("Syntax: /me [acción]", player, 255, 255, 255)
        return
    end
    if #message > 160 then
        message = message:sub(1, 160)
    end

    local x, y, z = getElementPosition(player)
    local dim = getElementDimension(player)
    local int = getElementInterior(player)
    local text = "* " .. getPlayerName(player) .. " " .. message

    for _, p in ipairs(getElementsByType("player")) do
        if getElementDimension(p) == dim and getElementInterior(p) == int then
            local px, py, pz = getElementPosition(p)
            local dx, dy, dz = px - x, py - y, pz - z
            if (dx * dx + dy * dy + dz * dz) <= (ME_RANGE * ME_RANGE) then
                outputChatBox(text, p, 194, 125, 213, false)
            end
        end
    end
end)

addEvent("crp_chat:send", true)
addEventHandler("crp_chat:send", resourceRoot, function(text, mode)
    local player = client
    if not isElement(player) then
        return
    end
    if not canSend(player) then
        return
    end

    text = trim(text)
    if text == "" or #text > 160 then
        return
    end

    mode = tonumber(mode) or 0

    -- Comandos: /me, /b, /o, etc.
    if text:sub(1, 1) == "/" then
        local cmd, rest = text:match("^/(%S+)%s*(.*)$")
        if not cmd or cmd == "" then
            return
        end
        -- executeCommandHandler NO dispara onPlayerCommand: hay que consultar AntiAA a mano.
        local guardRes = getResourceFromName("laperdiciondelosAA")
        if guardRes and getResourceState(guardRes) == "running" then
            local okGuard, allowed = pcall(function()
                return exports.laperdiciondelosAA:handleCommandGuard(player, cmd)
            end)
            if okGuard and allowed == false then
                outputChatBox("No tienes permisos para usar este comando.", player, 255, 50, 50)
                return
            end
        end
        -- executeCommandHandler solo acepta UN string de args (no unpack por palabra)
        local ok = executeCommandHandler(cmd, player, rest or "")
        if not ok then
            outputChatBox("Comando desconocido: /" .. cmd, player, 255, 120, 120)
        end
        return
    end

    -- Mensaje normal → dispara onPlayerChat (el resource chat lo procesa IC/faccion)
    if mode ~= 0 and mode ~= 1 and mode ~= 2 then
        mode = 0
    end
    triggerEvent("onPlayerChat", player, text, mode)
end)

addEventHandler("onPlayerQuit", root, function()
    lastSend[source] = nil
end)
