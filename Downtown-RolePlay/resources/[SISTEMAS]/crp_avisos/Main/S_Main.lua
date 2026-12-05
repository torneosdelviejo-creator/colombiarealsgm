--[[ crp_avisos — motor unificado de colas (médico / mecánico) ]]

local engines = {}

local function getNotifyExtra(cfg)
    return {
        anchor = cfg.NotifyAnchor or "left-center",
        duration = tonumber(cfg.NotifyDurationMs) or 4000,
    }
end

local function notify(player, kind, title, text, cfg)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    if cfg.UseNotify then
        local opts = getNotifyExtra(cfg)
        local ok = pcall(function()
            if kind == "success" then
                exports.crp_notify:AddSuccess(player, title, text, opts)
            elseif kind == "error" then
                exports.crp_notify:AddError(player, title, text, opts)
            elseif kind == "warning" then
                exports.crp_notify:AddWarning(player, title, text, opts)
            else
                exports.crp_notify:AddInfo(player, title, text, opts)
            end
        end)
        if ok then return end
    end
    outputChatBox(text, player, 255, 255, 255)
end

local function formatTimeAMPM(h, m)
    local ampm = h >= 12 and "PM" or "AM"
    h = h % 12
    h = h == 0 and 12 or h
    return string.format("%02d:%02d %s", h, m, ampm)
end

local function getNowTimeStr()
    local time = getRealTime()
    return formatTimeAMPM(time.hour, time.minute)
end

local function getExpiryTimeStr(minutesToAdd)
    local time = getRealTime()
    local totalMinutes = time.minute + minutesToAdd
    local extraHours = math.floor(totalMinutes / 60)
    local newMinute = totalMinutes % 60
    local newHour = (time.hour + extraHours) % 24
    return formatTimeAMPM(newHour, newMinute)
end

local function getCleanName(player)
    return getPlayerName(player):gsub("_", " ")
end

local function patientNeedsAssistance(player)
    if not isElement(player) then return false end
    local elType = getElementType(player)
    if elType == "ped" then
        return getElementData(player, "crp_ia_npc:needsMd") == true
            or getElementData(player, "crp_avisos:needsAssist") == true
    end
    if elType ~= "player" then return false end
    return getElementData(player, "muerto") == true or getElementData(player, "desmayoPorHambre") == true
end

local function resolveRouteData(cfg, x, y, z, dim, interior)
    local routeX, routeY, routeZ = x, y, z
    local routeDim, routeInt = dim, interior
    if cfg.ResolveInteriors and ((tonumber(interior) or 0) > 0 or (tonumber(dim) or 0) > 0) then
        local ok, ex, ey, ez = pcall(function()
            return exports.interiors:getPos(dim)
        end)
        if ok and ex and ey and ez then
            routeX, routeY, routeZ = ex, ey, ez
            routeDim, routeInt = 0, 0
        end
    end
    return { routeX, routeY, routeZ }, routeDim, routeInt
end

local function createEngine(serviceId, cfg)
    local eng = {
        id = serviceId,
        cfg = cfg,
        activeCalls = {},
        completedCalls = {},
        nextCallID = 1,
        lastAviso = {},
    }

    local function isOnDuty(player)
        local key = cfg.DutyData
        if not key then
            return true
        end
        local v = getElementData(player, key)
        return v == true or v == 1 or v == "1" or v == "true"
    end

    local function isStaff(player)
        if not isElement(player) then
            return false
        end
        if not exports.factions:isPlayerInFaction(player, cfg.FactionID) then
            return false
        end
        -- Solo reciben llamados / panel quienes están en duty
        return isOnDuty(player)
    end

    local function aKey() return cfg.AssigneeKey or "staff" end
    local function aNameKey() return cfg.AssigneeNameKey or "staffName" end

    local function saveHistory()
        local saved = {}
        for _, call in ipairs(eng.completedCalls) do
            saved[#saved + 1] = {
                id = call.id,
                clientName = call.clientName,
                message = call.message,
                timeStr = call.timeStr,
                zone = call.zone,
                status = call.status,
                [aNameKey()] = call[aNameKey()],
                finishTime = call.finishTime,
            }
        end
        local file = fileCreate(cfg.HistoryFile)
        if file then
            fileWrite(file, toJSON(saved))
            fileClose(file)
        end
    end

    local function loadHistory()
        if not fileExists(cfg.HistoryFile) then return end
        local file = fileOpen(cfg.HistoryFile)
        if not file then return end
        local size = fileGetSize(file)
        if size > 0 then
            eng.completedCalls = fromJSON(fileRead(file, size)) or {}
        end
        fileClose(file)
        local maxID = 0
        for _, call in ipairs(eng.completedCalls) do
            local id = tonumber(call.id) or 0
            if id > maxID then maxID = id end
        end
        eng.nextCallID = maxID + 1
    end

    local function archiveCall(call, status, finishTime)
        if not call then return end
        call.status = status or call.status or "Finalizado"
        call.finishTime = finishTime or getNowTimeStr()
        call[aNameKey()] = call[aNameKey()] or "Sin asignar"
        table.insert(eng.completedCalls, 1, call)
        if #eng.completedCalls > cfg.MaxHistorial then
            table.remove(eng.completedCalls, cfg.MaxHistorial + 1)
        end
    end

    local function hasActiveCall(player)
        for _, call in ipairs(eng.activeCalls) do
            if call.client == player then return true end
        end
        return false
    end

    local function staffHasActiveCall(staff)
        for _, call in ipairs(eng.activeCalls) do
            if call.status == "En camino" and call[aKey()] == staff then
                return true, call
            end
        end
        return false, nil
    end

    local function getVisibleCalls(staff)
        if cfg.Visibility ~= "assignee_only" then
            return eng.activeCalls
        end
        local visible = {}
        for _, call in ipairs(eng.activeCalls) do
            local status = call.status or "Esperando"
            if status == "Esperando" then
                visible[#visible + 1] = call
            elseif status == "En camino" and call[aKey()] == staff then
                visible[#visible + 1] = call
            end
        end
        return visible
    end

    local function syncStaff()
        for _, v in ipairs(getElementsByType("player")) do
            if isStaff(v) then
                triggerClientEvent(v, "Avisos:ReceiveCalls", v, serviceId, getVisibleCalls(v), eng.completedCalls)
            end
        end
    end

    local function clearRoute(staff)
        if isElement(staff) then
            triggerClientEvent(staff, "Avisos:ClearGPSRoute", staff, serviceId)
        end
    end

    local function cleanExpiredCalls()
        local now = getTickCount()
        local changed = false
        for i = #eng.activeCalls, 1, -1 do
            local call = eng.activeCalls[i]
            if not isElement(call.client) then
                table.remove(eng.activeCalls, i)
                changed = true
            elseif cfg.RequireDowned and not patientNeedsAssistance(call.client) then
                if call.status == "En camino" and isElement(call[aKey()]) then
                    notify(call[aKey()], "success", cfg.NotifyTitle, "El paciente ya no necesita asistencia. Llamado cerrado automaticamente.", cfg)
                    clearRoute(call[aKey()])
                end
                archiveCall(call, "Resuelto")
                table.remove(eng.activeCalls, i)
                saveHistory()
                changed = true
            elseif call.status == "Esperando" and not call.noAutoExpire and (now - call.startTime) > (cfg.CooldownLLamado * 60000) then
                if isElement(call.client) and getElementType(call.client) == "player" then
                    notify(call.client, "warning", cfg.NotifyTitlePatient,
                        "Tu solicitud ha expirado. Si aun necesitas ayuda, usa /" .. cfg.CmdAviso .. " otra vez.", cfg)
                end
                archiveCall(call, "Expirado")
                table.remove(eng.activeCalls, i)
                saveHistory()
                changed = true
            end
        end
        return changed
    end

    function eng.createCall(player, ...)
        if not isElement(player) then return false end
        if cfg.RequireDowned and not patientNeedsAssistance(player) then
            notify(player, "error", cfg.NotifyTitlePatient, "Solo puedes usar este comando cuando estes herido o desmayado.", cfg)
            return false
        end
        local cooldownMs = (cfg.CooldownComandoSeg or 60) * 1000
        local now = getTickCount()
        local last = eng.lastAviso[player]
        if last and (now - last) < cooldownMs then
            local restantes = math.ceil((cooldownMs - (now - last)) / 1000)
            notify(player, "warning", cfg.NotifyTitlePatient, "Debes esperar " .. restantes .. "s para volver a avisar.", cfg)
            return false
        end
        if hasActiveCall(player) then
            notify(player, "warning", cfg.NotifyTitlePatient, "Ya tienes un reporte activo.", cfg)
            return false
        end

        local message = table.concat({ ... }, " ")
        if #message == 0 then message = cfg.DefaultMessage end

        local x, y, z = getElementPosition(player)
        local dim = getElementDimension(player)
        local interior = getElementInterior(player)
        local zone = getZoneName(x, y, z)
        local routePos, routeDim, routeInt = resolveRouteData(cfg, x, y, z, dim, interior)

        local callID = eng.nextCallID
        eng.nextCallID = eng.nextCallID + 1
        local callData = {
            id = callID,
            serviceId = serviceId,
            client = player,
            clientName = getCleanName(player),
            message = message,
            zone = zone,
            pos = { x, y, z },
            routePos = routePos,
            dim = dim,
            int = interior,
            routeDim = routeDim,
            routeInt = routeInt,
            startTime = getTickCount(),
            timeStr = getNowTimeStr(),
            expiryStr = getExpiryTimeStr(cfg.CooldownLLamado),
            status = "Esperando",
        }
        callData[aKey()] = nil
        callData[aNameKey()] = nil
        table.insert(eng.activeCalls, callData)

        local staffOnline = 0
        for _, v in ipairs(getElementsByType("player")) do
            if isStaff(v) then
                staffOnline = staffOnline + 1
                notify(v, "info", cfg.NotifyTitle, "Nuevo reporte en " .. zone .. ". Revisa /" .. cfg.CmdPanel .. ".", cfg)
                if cfg.AlertSound then
                    triggerClientEvent(v, "Avisos:PlayAlertSound", v, serviceId)
                end
            end
        end
        if staffOnline > 0 then
            notify(player, "success", cfg.NotifyTitlePatient, "Se aviso al personal. Pronto aceptaran tu reporte.", cfg)
        else
            notify(player, "warning", cfg.NotifyTitlePatient, "Reporte enviado, pero no hay personal en servicio.", cfg)
        end
        eng.lastAviso[player] = getTickCount()
        syncStaff()
        return true
    end

    --- Llamado externo (p.ej. NPC herido): mismo panel/ruta que /avisarmd
    function eng.createNpcCall(ped, clientName, message)
        if not isElement(ped) then
            return false, nil
        end
        if hasActiveCall(ped) then
            return false, nil
        end

        message = tostring(message or "")
        if #message == 0 then
            message = cfg.DefaultMessage
        end
        clientName = tostring(clientName or "Civil herido")

        local x, y, z = getElementPosition(ped)
        local dim = getElementDimension(ped)
        local interior = getElementInterior(ped)
        local zone = getZoneName(x, y, z)
        local routePos, routeDim, routeInt = resolveRouteData(cfg, x, y, z, dim, interior)

        local callID = eng.nextCallID
        eng.nextCallID = eng.nextCallID + 1
        local callData = {
            id = callID,
            serviceId = serviceId,
            client = ped,
            clientName = clientName,
            message = message,
            zone = zone,
            pos = { x, y, z },
            routePos = routePos,
            dim = dim,
            int = interior,
            routeDim = routeDim,
            routeInt = routeInt,
            startTime = getTickCount(),
            timeStr = getNowTimeStr(),
            expiryStr = getExpiryTimeStr(math.max(cfg.CooldownLLamado or 7, 10)),
            status = "Esperando",
            isNpc = true,
            noAutoExpire = true,
        }
        callData[aKey()] = nil
        callData[aNameKey()] = nil
        table.insert(eng.activeCalls, callData)

        setElementData(ped, "crp_avisos:needsAssist", true, true)

        for _, v in ipairs(getElementsByType("player")) do
            if isStaff(v) then
                notify(v, "info", cfg.NotifyTitle, "Nuevo reporte NPC en " .. zone .. ". Revisa /" .. cfg.CmdPanel .. ".", cfg)
                if cfg.AlertSound then
                    triggerClientEvent(v, "Avisos:PlayAlertSound", v, serviceId)
                end
            end
        end
        syncStaff()
        return true, callID
    end

    function eng.cancelCallsForClient(client)
        local changed = false
        for i = #eng.activeCalls, 1, -1 do
            local call = eng.activeCalls[i]
            if call.client == client then
                if call.status == "En camino" and isElement(call[aKey()]) then
                    notify(call[aKey()], "warning", cfg.NotifyTitle, "El reporte #" .. tostring(call.id) .. " se cerro automaticamente.", cfg)
                    clearRoute(call[aKey()])
                end
                archiveCall(call, "Resuelto")
                table.remove(eng.activeCalls, i)
                changed = true
            end
        end
        if changed then
            saveHistory()
            syncStaff()
        end
        return changed
    end

    function eng.openPanel(player)
        if not isStaff(player) then
            notify(player, "error", cfg.NotifyTitle, "Acceso restringido.", cfg)
            return false
        end
        cleanExpiredCalls()
        triggerClientEvent(player, "Avisos:OpenPanel", player, serviceId, getVisibleCalls(player), eng.completedCalls)
        return true
    end

    function eng.takeCall(staff, id)
        if not isStaff(staff) then return end
        local call
        for _, c in ipairs(eng.activeCalls) do
            if c.id == id then call = c break end
        end
        if not call then
            notify(staff, "warning", cfg.NotifyTitle, "Ese reporte ya no esta disponible.", cfg)
            syncStaff()
            return
        end
        if call.status ~= "Esperando" or isElement(call[aKey()]) then
            notify(staff, "warning", cfg.NotifyTitle, "Este reporte ya fue tomado.", cfg)
            syncStaff()
            return
        end
        if staffHasActiveCall(staff) then
            notify(staff, "warning", cfg.NotifyTitle, "Ya tienes un reporte en curso.", cfg)
            return
        end
        if cfg.RequireDowned and not patientNeedsAssistance(call.client) then
            notify(staff, "warning", cfg.NotifyTitle, "El paciente ya no requiere asistencia.", cfg)
            archiveCall(call, "Resuelto")
            for i = #eng.activeCalls, 1, -1 do
                if eng.activeCalls[i].id == id then table.remove(eng.activeCalls, i) break end
            end
            saveHistory()
            syncStaff()
            return
        end

        call.status = "En camino"
        call[aKey()] = staff
        call[aNameKey()] = getCleanName(staff)
        call.takenAt = getTickCount()
        if isElement(call.client) and getElementType(call.client) == "player" then
            notify(call.client, "success", cfg.NotifyTitlePatient,
                "El " .. cfg.StaffLabel .. " " .. call[aNameKey()] .. " va en camino.", cfg)
        end
        for _, v in ipairs(getElementsByType("player")) do
            if isStaff(v) and v ~= staff then
                notify(v, "warning", cfg.NotifyTitle, "Reporte #" .. tostring(call.id) .. " tomado por " .. call[aNameKey()] .. ".", cfg)
            end
        end
        syncStaff()
        triggerClientEvent(staff, "Avisos:StartRoute", staff, serviceId, call)
        local routePos = call.routePos or call.pos
        local rx, ry, rz = routePos[1], routePos[2], routePos[3] or 0
        triggerClientEvent(staff, "Avisos:SetGPSRoute", staff, serviceId, rx, ry)
        triggerClientEvent(staff, "Avisos:SetBlipPaciente", staff, serviceId, call.id, rx, ry, rz, cfg.BlipIconPaciente or 41)
    end

    function eng.finishCall(staff, id)
        local callIndex
        for i, c in ipairs(eng.activeCalls) do
            if c.id == id then callIndex = i break end
        end
        if not callIndex then return end
        local call = eng.activeCalls[callIndex]
        clearRoute(call[aKey()] or staff)
        archiveCall(call, "Finalizado")
        table.remove(eng.activeCalls, callIndex)
        saveHistory()
        syncStaff()
    end

    function eng.deleteCall(staff, id)
        if not cfg.AllowDelete or not isStaff(staff) then return end
        local callIndex
        for i, c in ipairs(eng.activeCalls) do
            if c.id == id then callIndex = i break end
        end
        if not callIndex then return end
        local call = eng.activeCalls[callIndex]
        if call[aKey()] then clearRoute(call[aKey()]) end
        if isElement(call.client) and getElementType(call.client) == "player" then
            notify(call.client, "warning", cfg.NotifyTitlePatient, "Tu solicitud fue retirada.", cfg)
        end
        archiveCall(call, "Cancelado")
        table.remove(eng.activeCalls, callIndex)
        saveHistory()
        syncStaff()
        notify(staff, "info", cfg.NotifyTitle, "Solicitud #" .. tostring(id) .. " eliminada.", cfg)
    end

    function eng.onQuit(player)
        eng.lastAviso[player] = nil
        for i = #eng.activeCalls, 1, -1 do
            local call = eng.activeCalls[i]
            if call.client == player then
                if call.status == "En camino" and isElement(call[aKey()]) then
                    notify(call[aKey()], "warning", cfg.NotifyTitle, "El cliente se ha desconectado.", cfg)
                    clearRoute(call[aKey()])
                    archiveCall(call, "Desconectado")
                    table.remove(eng.activeCalls, i)
                    saveHistory()
                else
                    table.remove(eng.activeCalls, i)
                end
            elseif call[aKey()] == player then
                clearRoute(player)
                call.status = "Esperando"
                call[aKey()] = nil
                call[aNameKey()] = nil
                call.takenAt = nil
            end
        end
        syncStaff()
    end

    eng.isStaff = isStaff
    eng.cleanExpiredCalls = cleanExpiredCalls
    eng.syncStaff = syncStaff
    eng.getVisibleCalls = getVisibleCalls
    eng.loadHistory = loadHistory
    return eng
end

for serviceId, cfg in pairs(AvisosServices) do
    engines[serviceId] = createEngine(serviceId, cfg)
end

addEventHandler("onResourceStart", resourceRoot, function()
    for _, eng in pairs(engines) do eng.loadHistory() end
end)

setTimer(function()
    for _, eng in pairs(engines) do
        if eng.cleanExpiredCalls() then eng.syncStaff() end
    end
end, 15000, 0)

addEventHandler("onPlayerQuit", root, function()
    for _, eng in pairs(engines) do eng.onQuit(source) end
end)

function avisarMD(player, ...)
    return engines.medico and engines.medico.createCall(player, ...)
end
addCommandHandler("avisarmd", function(player, _, ...) avisarMD(player, ...) end)

function avisarMeca(player, ...)
    return engines.mecanico and engines.mecanico.createCall(player, ...)
end
addCommandHandler("avisarmeca", function(player, _, ...) avisarMeca(player, ...) end)

--- Export: aviso MD para un ped/NPC (mismo panel que /avisarmd)
function createNpcMDCall(ped, clientName, message)
    local eng = engines.medico
    if not eng or not eng.createNpcCall then
        return false, nil
    end
    return eng.createNpcCall(ped, clientName, message)
end

function cancelMDCallsForClient(client)
    local eng = engines.medico
    if not eng or not eng.cancelCallsForClient then
        return false
    end
    return eng.cancelCallsForClient(client)
end

--- true si el paciente tiene un llamado MD tomado ("En camino") por un médico real
function isMDCallTaken(client)
    local eng = engines.medico
    if not eng or not eng.activeCalls then
        return false
    end
    local key = (eng.cfg and eng.cfg.AssigneeKey) or "medico"
    for _, call in ipairs(eng.activeCalls) do
        if call.client == client and call.status == "En camino" and isElement(call[key]) then
            return true
        end
    end
    return false
end

function openPanelForMedic(player)
    return engines.medico and engines.medico.openPanel(player)
end
function openPanelForMeca(player)
    return engines.mecanico and engines.mecanico.openPanel(player)
end

addCommandHandler("llamadosmd", function(player) openPanelForMedic(player) end)
addCommandHandler("llamadosmeca", function(player) openPanelForMeca(player) end)

addCommandHandler("rsolicitudesmd", function(player)
    local eng = engines.medico
    if eng and eng.isStaff(player) then
        eng.cleanExpiredCalls()
        triggerClientEvent(player, "Avisos:ReceiveCalls", player, "medico", eng.getVisibleCalls(player), eng.completedCalls)
        notify(player, "info", eng.cfg.NotifyTitle, "Lista de reportes actualizada.", eng.cfg)
    end
end)

addCommandHandler("rsolicitudes", function(player)
    local eng = engines.mecanico
    if eng and eng.isStaff(player) then
        eng.cleanExpiredCalls()
        triggerClientEvent(player, "Avisos:ReceiveCalls", player, "mecanico", eng.getVisibleCalls(player), eng.completedCalls)
        notify(player, "info", eng.cfg.NotifyTitle, "Lista de reportes actualizada.", eng.cfg)
    end
end)

addEvent("Avisos:SyncData", true)
addEventHandler("Avisos:SyncData", root, function(serviceId)
    local eng = engines[serviceId]
    if eng and eng.isStaff(client) then
        eng.cleanExpiredCalls()
        triggerClientEvent(client, "Avisos:ReceiveCalls", client, serviceId, eng.getVisibleCalls(client), eng.completedCalls)
    end
end)

addEvent("Avisos:RequestCalls", true)
addEventHandler("Avisos:RequestCalls", root, function(serviceId)
    local eng = engines[serviceId]
    if eng then eng.openPanel(client) end
end)

addEvent("Avisos:TakeCall", true)
addEventHandler("Avisos:TakeCall", root, function(serviceId, id)
    local eng = engines[serviceId]
    if eng then eng.takeCall(client, id) end
end)

addEvent("Avisos:FinishCall", true)
addEventHandler("Avisos:FinishCall", root, function(serviceId, id)
    local eng = engines[serviceId]
    if eng then eng.finishCall(client, id) end
end)

addEvent("Avisos:DeleteCall", true)
addEventHandler("Avisos:DeleteCall", root, function(serviceId, id)
    local eng = engines[serviceId]
    if eng then eng.deleteCall(client, id) end
end)

-- Compat Med: (clientes/scripts viejos)
addEvent("Med:SyncData", true)
addEventHandler("Med:SyncData", root, function()
    local eng = engines.medico
    if eng and eng.isStaff(client) then
        eng.cleanExpiredCalls()
        triggerClientEvent(client, "Avisos:ReceiveCalls", client, "medico", eng.getVisibleCalls(client), eng.completedCalls)
    end
end)
addEvent("Med:RequestCalls", true)
addEventHandler("Med:RequestCalls", root, function()
    if engines.medico then engines.medico.openPanel(client) end
end)
addEvent("Med:TakeCall", true)
addEventHandler("Med:TakeCall", root, function(id)
    if engines.medico then engines.medico.takeCall(client, id) end
end)
addEvent("Med:FinishCall", true)
addEventHandler("Med:FinishCall", root, function(id)
    if engines.medico then engines.medico.finishCall(client, id) end
end)
addEvent("Med:DeleteCall", true)
addEventHandler("Med:DeleteCall", root, function(id)
    if engines.medico then engines.medico.deleteCall(client, id) end
end)
