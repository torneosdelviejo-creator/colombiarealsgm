--[[
    Integración con el anticheat nativo de MTA.
    - Al arrancar revisa mtaserver.conf y avisa de ajustes que debilitan la protección.
    - Tras ac_check_delay_ms desde la conexión pide resendPlayerACInfo; si no llega
      respuesta en ac_reply_timeout_ms se registra ac_no_reply (señal débil: algunos cheats
      filtran los paquetes de reporte del cliente).
    - Registra onPlayerACInfo y onPlayerModInfo con peso bajo para revisión manual.
]]

local function auditServerConfig()
    local function setting(name)
        local value = getServerConfigSetting(name)
        return value ~= false and value or nil
    end
    local warnings = {}

    local disableac = setting("disableac")
    if disableac and disableac ~= "" then
        warnings[#warnings + 1] = "disableac contiene '" .. disableac .. "': hay detecciones nativas desactivadas"
    end
    local minVersion = setting("minclientversion")
    if (not minVersion or minVersion == "") and setting("minclientversion_auto_update") == "0" then
        warnings[#warnings + 1] = "minclientversion vacío y minclientversion_auto_update=0: se aceptan clientes antiguos"
    end
    if setting("bullet_sync") == "0" then
        warnings[#warnings + 1] = "bullet_sync=0: fire_rate, infinite_ammo, no_damage y el módulo aim no funcionarán"
    end
    if setting("check_duplicate_serials") == "0" then
        warnings[#warnings + 1] = "check_duplicate_serials=0: se permiten varias cuentas simultáneas con el mismo serial"
    end
    if setting("resource_client_file_checks") == "0" then
        warnings[#warnings + 1] = "resource_client_file_checks=0: no se validan PNG/DFF/TXD de los resources"
    end
    if setting("database_credentials_protection") == "0" then
        warnings[#warnings + 1] = "database_credentials_protection=0: otros resources pueden leer las credenciales MySQL"
    end
    if setting("auth_serial_groups") == "" then
        warnings[#warnings + 1] = "auth_serial_groups vacío: las cuentas Admin no están ligadas a serial"
    end
    local teleportAlert = tonumber(setting("player_teleport_alert"))
    if teleportAlert and teleportAlert > 150 then
        warnings[#warnings + 1] = "player_teleport_alert=" .. teleportAlert .. ": onPlayerTeleport solo verá saltos muy grandes"
    end
    local maxEvents = tonumber(setting("max_player_triggered_events_per_interval"))
    if maxEvents and maxEvents > 200 then
        warnings[#warnings + 1] = "max_player_triggered_events_per_interval=" .. maxEvents .. ": umbral de flood muy alto"
    end
    if setting("elementdata_whitelisted") ~= "1" then
        outputServerLog("[rp_guard] elementdata_whitelisted=0: usa setElementData(..., \"deny\") en las claves sensibles")
    end

    for _, w in ipairs(warnings) do outputServerLog("[rp_guard] AVISO mtaserver.conf: " .. w) end
    outputServerLog("[rp_guard] enablesd = " .. tostring(setting("enablesd")))
end

addEventHandler("onPlayerACInfo", root, function(detectedACList, d3d9Size, d3d9MD5)
    local s = Guard.getState(source)
    s.ac = s.ac or {}
    s.ac.received = true
    if not Guard.cfg.acinfo_enabled then return end

    if type(detectedACList) == "table" and #detectedACList > 0 then
        Guard.flag(source, "acinfo", "ac_detected", nil, { list = table.concat(detectedACList, ",") })
    end
    if tonumber(d3d9Size) and d3d9Size > 0 and s.ac.d3d9MD5 ~= d3d9MD5 then
        s.ac.d3d9MD5 = d3d9MD5
        Guard.flag(source, "acinfo", "ac_d3d9", nil, { size = d3d9Size, md5 = d3d9MD5 })
    end
end)

addEventHandler("onPlayerModInfo", root, function(filename, modList)
    if not Guard.cfg.acinfo_enabled or type(modList) ~= "table" then return end
    local names, blacklisted = {}, {}
    for _, mod in ipairs(modList) do
        local name = tostring(mod.name)
        names[#names + 1] = name
        if GuardTables.mod_blacklist[name] then blacklisted[#blacklisted + 1] = name end
    end
    Guard.flag(source, "acinfo", "ac_modinfo", nil, { file = filename, count = #modList, names = table.concat(names, ",", 1, math.min(#names, 15)) })
    if #blacklisted > 0 then
        Guard.flag(source, "acinfo", "ac_mod_blacklisted", nil, { file = filename, names = table.concat(blacklisted, ",") })
    end
end)

local function sample(player, s, now)
    local cfg = Guard.cfg
    s.ac = s.ac or {}
    local ac = s.ac
    if not ac.requestedAt then
        if now - s.joinTick >= cfg.ac_check_delay_ms then
            ac.requestedAt = now
            ac.received = false
            resendPlayerACInfo(player)
            resendPlayerModInfo(player)
        end
    elseif not ac.received and not ac.reported and now - ac.requestedAt >= cfg.ac_reply_timeout_ms then
        ac.reported = true
        Guard.flag(player, "acinfo", "ac_no_reply", nil, { waited_ms = now - ac.requestedAt })
    end
end

Guard.registerModule({ name = "acinfo", enabledKey = "acinfo_enabled", init = auditServerConfig, sample = sample })
