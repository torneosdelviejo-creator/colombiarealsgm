--[[ Puente a crp_notify con fallback a chat ]]

Notify = Notify or {}

local TITLE = "Objetos"

local function getNotifyExport()
    local res = getResourceFromName("crp_notify")
    if not res or getResourceState(res) ~= "running" then
        return nil
    end
    if not exports or not exports.crp_notify then
        return nil
    end
    return exports.crp_notify
end

local function fallback(msg, r, g, b, player)
    r, g, b = r or 255, g or 255, b or 255
    if player and isElement(player) then
        outputChatBox("[" .. TITLE .. "] " .. tostring(msg), player, r, g, b)
    else
        outputChatBox("[" .. TITLE .. "] " .. tostring(msg), r, g, b)
    end
end

if localPlayer then
    local function push(kind, message, extra)
        local ex = getNotifyExport()
        message = tostring(message or "")
        if ex then
            if kind == "success" and ex.AddSuccess then
                ex:AddSuccess(TITLE, message)
            elseif kind == "error" and ex.AddError then
                ex:AddError(TITLE, message)
            elseif kind == "warning" and ex.AddWarning then
                ex:AddWarning(TITLE, message)
            elseif kind == "interact" and ex.AddInteract then
                ex:AddInteract(TITLE, message, (extra and extra.key) or "E")
            elseif ex.AddInfo then
                ex:AddInfo(TITLE, message)
            else
                fallback(message, 200, 200, 200)
            end
            return
        end
        local colors = {
            success = { 100, 255, 150 },
            error = { 255, 80, 80 },
            warning = { 255, 200, 50 },
            info = { 120, 200, 255 },
            interact = { 201, 150, 46 },
        }
        local c = colors[kind] or colors.info
        fallback(message, c[1], c[2], c[3])
    end

    function Notify.success(message)
        push("success", message)
    end

    function Notify.error(message)
        push("error", message)
    end

    function Notify.warning(message)
        push("warning", message)
    end

    function Notify.info(message)
        push("info", message)
    end

    function Notify.interact(message, key)
        push("interact", message, { key = key })
    end
else
    local function push(kind, player, message, extra)
        if not player or not isElement(player) then return end
        local ex = getNotifyExport()
        message = tostring(message or "")
        if ex then
            if kind == "success" and ex.AddSuccess then
                ex:AddSuccess(player, TITLE, message)
            elseif kind == "error" and ex.AddError then
                ex:AddError(player, TITLE, message)
            elseif kind == "warning" and ex.AddWarning then
                ex:AddWarning(player, TITLE, message)
            elseif kind == "interact" and ex.AddInteract then
                ex:AddInteract(player, TITLE, message, (extra and extra.key) or "E")
            elseif ex.AddInfo then
                ex:AddInfo(player, TITLE, message)
            else
                fallback(message, 200, 200, 200, player)
            end
            return
        end
        local colors = {
            success = { 100, 255, 150 },
            error = { 255, 80, 80 },
            warning = { 255, 200, 50 },
            info = { 120, 200, 255 },
            interact = { 201, 150, 46 },
        }
        local c = colors[kind] or colors.info
        fallback(message, c[1], c[2], c[3], player)
    end

    function Notify.success(player, message)
        push("success", player, message)
    end

    function Notify.error(player, message)
        push("error", player, message)
    end

    function Notify.warning(player, message)
        push("warning", player, message)
    end

    function Notify.info(player, message)
        push("info", player, message)
    end

    function Notify.interact(player, message, key)
        push("interact", player, message, { key = key })
    end
end
