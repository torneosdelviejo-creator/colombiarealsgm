--[[
  Refuerzo servidor: aplica ocultación del HUD nativo al conectar / al iniciar el recurso.
]]
local HIDDEN_FOR_PLAYER = {
    "ammo", "weapon", "money", "health", "armour", "clock",
    "vehicle_name", "area_name", "radio", "wanted",
    "breath",
}

local function applyForPlayer(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    for _, comp in ipairs(HIDDEN_FOR_PLAYER) do
        pcall(setPlayerHudComponentVisible, player, comp, false)
    end
end

addEventHandler("onPlayerJoin", root, function()
    applyForPlayer(source)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        applyForPlayer(player)
    end
end)


function resetPulgaState()

	triggerClientEvent(source, "radar:activar", source)
end
addEventHandler("onCharacterLogin", root, resetPulgaState)

addEventHandler("onPlayerWeaponSwitch", root, function(prev, current)

    if current == 28 then -- UZI
        setPedStat(source, 69, 1000)

    elseif current == 32 then -- TEC-9
        setPedStat(source, 70, 1000)

    elseif current == 31 then -- M4
        setPedStat(source, 78, 1000)
    end

end)

addEventHandler("onPlayerDamage", root, function(attacker, weapon)

    if attacker then
        if weapon == 28 then -- UZI
            setElementHealth(source, getElementHealth(source) - 2)

        elseif weapon == 32 then -- TEC-9
            setElementHealth(source, getElementHealth(source) - 4)

        elseif weapon == 31 then -- M4
            setElementHealth(source, getElementHealth(source) - 6)
        end
    end

end)