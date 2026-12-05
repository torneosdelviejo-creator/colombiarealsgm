--[[
    Protección de ElementData.
    Si un cliente modifica una clave protegida (GuardTables.protected_keys / protected_prefixes),
    el cambio se cancela y se registra. Los cambios hechos por el servidor no tienen `client`
    y se ignoran.

    Protección nativa recomendada en 1.6 (el paquete se descarta antes de llegar a Lua):
        setElementData(element, "money", valor, "broadcast", "deny")
    o <elementdata_whitelisted>1</elementdata_whitelisted> en mtaserver.conf. En ambos casos el
    intento se notifica con onPlayerChangesProtectedData, que también se registra aquí.
]]

local protectedKeys = {}
local protectedPrefixes = {}
local allowedKeys = {}
local seenUnlisted = {}     -- [player] = { [key] = true }

local function isProtected(key)
    if protectedKeys[key] then return true end
    for i = 1, #protectedPrefixes do
        if key:sub(1, #protectedPrefixes[i]) == protectedPrefixes[i] then return true end
    end
    return false
end

local function init()
    for _, k in ipairs(GuardTables.protected_keys) do protectedKeys[k] = true end
    for _, p in ipairs(GuardTables.protected_prefixes) do protectedPrefixes[#protectedPrefixes + 1] = p end
    for _, k in ipairs(GuardTables.client_allowed_keys) do allowedKeys[k] = true end
end

addEventHandler("onElementDataChange", root, function(key, oldValue, newValue)
    if not client or not Guard.cfg.elementdata_enabled then return end
    if type(key) ~= "string" then return end

    if isProtected(key) then
        -- Cancelar restaura el valor en el servidor, no lo retransmite a los demás
        -- y reenvía el valor real solo al cliente que lo cambió (CGame::Packet_CustomData).
        cancelEvent()
        Guard.flag(client, "elementdata", "elementdata_protected", nil, {
            key = key, target = source, new = tostring(newValue), old = tostring(oldValue),
        })
        return
    end

    if source ~= client and getElementType(source) == "player" and not allowedKeys[key] then
        Guard.flag(client, "elementdata", "elementdata_other_player", nil, { key = key, target = source })
        return
    end

    if Guard.cfg.ed_log_unlisted and not allowedKeys[key] then
        local seen = seenUnlisted[client]
        if not seen then
            seen = {}
            seenUnlisted[client] = seen
        end
        if not seen[key] then
            seen[key] = true
            Guard.flag(client, "elementdata", "elementdata_unlisted", nil, { key = key, target = source })
        end
    end
end)

addEventHandler("onPlayerChangesProtectedData", root, function(element, key, value)
    if not Guard.cfg.elementdata_enabled then return end
    Guard.flag(source, "elementdata", "elementdata_protected", nil, {
        key = key, target = element, new = tostring(value), native = true,
    })
end)

addEventHandler("onPlayerQuit", root, function() seenUnlisted[source] = nil end)

Guard.registerModule({ name = "elementdata", enabledKey = "elementdata_enabled", init = init })
