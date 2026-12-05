--[[
  Stub de compatibilidad: Help/sourceS.luac (y scripts viejos) llaman exports.Logs.
  La lógica real vive en GMCore (modules/logs).
]]

local function gm()
    local res = getResourceFromName("GMCore")
    if res and getResourceState(res) == "running" and exports.GMCore then
        return exports.GMCore
    end
    return nil
end

function addLogMessage(...)
    local api = gm()
    if not api or not api.addLogMessage then
        outputDebugString("[Logs stub] GMCore:addLogMessage no disponible", 2)
        return false
    end
    return api:addLogMessage(...)
end

function discordSendAction(...)
    local api = gm()
    if not api or not api.discordSendAction then
        return addLogMessage(...)
    end
    return api:discordSendAction(...)
end

function discordSendCustomAction(...)
    local api = gm()
    if not api or not api.discordSendCustomAction then
        local a, b, c = ...
        return addLogMessage(tostring(a or "custom"), tostring(b or "") .. " " .. tostring(c or ""))
    end
    return api:discordSendCustomAction(...)
end
