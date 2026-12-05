--[[
    Abuso de red (basado en ac-anticrash).
    - Spam de comandos: más de commandSpamMax por segundo se cancela y se expulsa.
    - Element data enviado por un cliente con clave de más de 128 caracteres o valor más
      largo que elementDataMaxSize (las tablas se miden por su JSON): se cancela y se expulsa.
]]

if returnClaireSetting("netAbuseGuard") then
    local commandMax = tonumber(returnClaireSetting("commandSpamMax")) or 15
    local dataMax = tonumber(returnClaireSetting("elementDataMaxSize")) or 10000
    local commandCounter = {}

    addEventHandler("onPlayerCommand", root, function()
        local now = getTickCount()
        local counter = commandCounter[source]
        if not counter or now - counter.start >= 1000 then
            counter = { start = now, total = 0 }
            commandCounter[source] = counter
        end
        counter.total = counter.total + 1
        if counter.total > commandMax then
            cancelEvent()
            if counter.total == commandMax + 1 then
                clairePunish(source, "Claire: spam de comandos")
            end
        end
    end)

    local function valueLength(value)
        local kind = type(value)
        if kind == "string" then
            return #value
        elseif kind == "table" then
            return #(toJSON(value) or "")
        end
        return 0
    end

    addEventHandler("onElementDataChange", root, function(key, oldValue, newValue)
        if not client then return end
        if #tostring(key) > 128 or valueLength(newValue) > dataMax then
            cancelEvent()
            clairePunish(client, "Claire: element data demasiado grande")
        end
    end)

    addEventHandler("onPlayerQuit", root, function()
        commandCounter[source] = nil
    end)
end
