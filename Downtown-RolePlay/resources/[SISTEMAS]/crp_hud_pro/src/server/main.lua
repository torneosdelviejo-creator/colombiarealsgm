--[[
    crp_hud_pro — servidor
    HUD nativo oculto. Sed/hambre las baja players_auxiliar (BarrasUpdate2).
    Aquí solo hay comandos de diagnóstico.
]]

local HIDDEN_COMPONENTS = {
    "health", "armour", "breath", "money", "weapon", "ammo", "clock",
}

local function hideNativeHud(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    for i = 1, #HIDDEN_COMPONENTS do
        setPlayerHudComponentVisible(player, HIDDEN_COMPONENTS[i], false)
    end
end

local function readNeed(player, primary, secondary)
    local v = tonumber(getElementData(player, primary))
    if v == nil then
        v = tonumber(getElementData(player, secondary))
    end
    if v == nil then
        return 100
    end
    if v < 0 then
        return 0
    end
    if v > 100 then
        return 100
    end
    return v
end

local function writeNeed(player, primary, secondary, value)
    value = math.max(0, math.min(100, math.floor(value + 0.5)))
    setElementData(player, primary, value, true)
    setElementData(player, secondary, value, true)
    return value
end

local function needsSkipReason(player)
    if not isElement(player) then
        return "invalido"
    end
    local res = getResourceFromName("players")
    local logged = false
    if res and getResourceState(res) == "running" then
        local ok, v = pcall(function()
            return exports.players:isLoggedIn(player)
        end)
        logged = ok and v == true
    else
        logged = getElementData(player, "characterID") and true or false
    end
    if not logged then
        return "no logueado"
    end
    if getElementData(player, "ajail") or getElementData(player, "tjail") then
        return "jail"
    end
    if getElementData(player, "desmayoPorHambre") or getElementData(player, "muerto") then
        return "muerto/desmayo"
    end
    if getElementData(player, "account:gmduty") then
        return "gmduty"
    end
    if res and getResourceState(res) == "running" then
        local ok, duty = pcall(function()
            return exports.players:getOption(player, "staffduty")
        end)
        if ok and duty then
            return "staffduty"
        end
    end
    if getElementData(player, "crp_hud_pro:needs") ~= nil then
        return "flag legado crp_hud_pro:needs (deberia limpiarse)"
    end
    return nil
end

addEventHandler("onPlayerJoin", root, function()
    hideNativeHud(source)
end)

addEventHandler("onPlayerQuit", root, function()
    if getElementData(source, "nametag:input") then
        removeElementData(source, "nametag:input")
    end
end)

addEvent("hud:nametagInput", true)
addEventHandler("hud:nametagInput", root, function(mode)
    if client ~= source then
        return
    end
    mode = tostring(mode or "")
    if mode == "console" or mode == "chat" then
        setElementData(client, "nametag:input", mode, true)
    else
        if getElementData(client, "nametag:input") then
            removeElementData(client, "nametag:input")
        end
    end
end)

addEventHandler("onPlayerSpawn", root, function()
    hideNativeHud(source)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        hideNativeHud(player)
        if getElementData(player, "crp_hud_pro:needs") ~= nil then
            removeElementData(player, "crp_hud_pro:needs")
        end
    end
end)

-- Fuerza bajada (ignora duty): /bajarnesecesidades [cantidad]
addCommandHandler("bajarnesecesidades", function(player, _, amount)
    if not isElement(player) then
        return
    end
    local drop = tonumber(amount) or 10
    drop = math.max(1, math.min(50, math.floor(drop)))
    local sed = writeNeed(player, "sed", "sede", readNeed(player, "sed", "sede") - drop)
    local hambre = writeNeed(player, "hambre", "hunger", readNeed(player, "hambre", "hunger") - drop)
    if getElementData(player, "crp_hud_pro:needs") ~= nil then
        removeElementData(player, "crp_hud_pro:needs")
    end
    outputChatBox(
        ("[HUD] Sed=%d  Hambre=%d  (bajó %d)"):format(sed, hambre, drop),
        player, 100, 220, 255
    )
end)

addCommandHandler("vernecesidades", function(player)
    if not isElement(player) then
        return
    end
    local sed = readNeed(player, "sed", "sede")
    local hambre = readNeed(player, "hambre", "hunger")
    local skip = needsSkipReason(player)
    if skip then
        outputChatBox(
            ("[HUD] Sed=%d  Hambre=%d  | AUTO-BAJA BLOQUEADA: %s"):format(sed, hambre, skip),
            player, 255, 180, 80
        )
    else
        outputChatBox(
            ("[HUD] Sed=%d  Hambre=%d  | auto-baja: -1%% cada 5 min (players_auxiliar)"):format(sed, hambre),
            player, 100, 220, 255
        )
    end
end)
