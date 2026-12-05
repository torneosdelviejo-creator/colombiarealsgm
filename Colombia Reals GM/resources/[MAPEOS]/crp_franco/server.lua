--[[ /franco pone el francotirador (arma 34) en las manos. Solo staff en servicio. ]]

local WEAPON_ID = 34
local AMMO = 30

addCommandHandler("franco", function(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if not exports.players:isLoggedIn(player) then
        return
    end
    if not getElementData(player, "account:gmduty") then
        outputChatBox("No tienes permisos para ejecutar este comando.", player, 255, 0, 0)
        return
    end
    giveWeapon(player, WEAPON_ID, AMMO, true)
    local slot = getSlotFromWeapon(WEAPON_ID)
    if slot then
        setPedWeaponSlot(player, slot)
    end
    outputChatBox("Tienes el francotirador en las manos. 30 balas.", player, 0, 255, 120)
end)
