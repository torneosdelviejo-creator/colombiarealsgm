local starter_kit = {}

starter_kit.config = { -- 1485.6904296875, -1744.5615234375, 13.546875
    position = {x =  1485.6904296875,  y =  -1744.5615234375,  z=  13.546875},
    type = "cylinder",
    size = 1.5,
    color = {r = 3, g = 23, b = 31, a = 255},
    rewards = {
        money = 5000000,
        items = {itemID = 22},
        vehicleID = 462
    }
}

local function player_have_kit(player)
    if (not isElement(player)) or (not exports["players"]:isLoggedIn(player)) then
        return false
    end
    local characterID = exports["players"]:getCharacterID(player)
    local query, error = exports["sql"]:query_assoc_single("SELECT kitClaimed FROM StarterKit WHERE characterID = " .. characterID)
    if (not query) then
        if (error) then
            outputDebugString("Failed to check if player have kit: " .. error)
        end
        return false
    end
    return query.kitClaimed == 1 and true or false
end

local function insert_player_kit(player, claimed)
    if (not isElement(player)) or (not exports["players"]:isLoggedIn(player)) then
        return false
    end
    local characterID = exports["players"]:getCharacterID(player)
    local query, error = exports["sql"]:query_insertid("INSERT INTO StarterKit (characterID, kitClaimed) VALUES (" .. characterID .. ", " .. claimed .. ")")
    if (not query) then
        if (error) then
            outputDebugString("Failed to set player kit: " .. error)
        end
        return false
    end
    return true
end

local function give_player_kit(player)
    if (not isElement(player)) or (not exports["players"]:isLoggedIn(player)) then
        return false
    end

    if player_have_kit(player) then
        exports["crp_notify"]:AddError(player, "Error", "Ya has reclamado tu kit de inicio.")
        return
    end

    local money = starter_kit.config.rewards.money
    local item = starter_kit.config.rewards.items.itemID
    local vehicleModel = starter_kit.config.rewards.vehicleID

    insert_player_kit(player, 1)
    exports["players"]:giveMoney(player, money)

    local veh, id = exports["vehicles"]:createVehicleFromKit(player, vehicleModel)
    if veh and id then
        warpPedIntoVehicle(player, veh)
        exports["crp_notify"]:AddSuccess(player, "Exito", "Has reclamado tu kit de inicio correctamente.")
    else
        exports["crp_notify"]:AddError(player, "Error", "Error al crear el vehiculo.")
    end
end

function starter_kit.init()
    local pos = starter_kit.config.position
    local c = starter_kit.config.color

    local starter_kit_marker = createMarker(pos.x, pos.y, pos.z - 1, starter_kit.config.type, starter_kit.config.size, c.r, c.g, c.b, c.a)
    setElementData(starter_kit_marker, "starterkit:worldMarker", true)
    setElementAlpha(starter_kit_marker, 0)
    setMarkerColor(starter_kit_marker, 0, 0, 0, 0)

    addEventHandler("onMarkerHit", starter_kit_marker, function(element)
        if (not isElement(element)) or (getElementType(element) ~= "player") then return end
        if (not exports["players"]:isLoggedIn(element)) then return end
        triggerClientEvent(element, "starterkit:openPanel", element)
    end)
end
addEventHandler("onResourceStart", resourceRoot, starter_kit.init)

function starter_kit.claim(player)
    give_player_kit(player)
end

addEvent("starterkit:claimKit", true)
addEventHandler("starterkit:claimKit", root, function()
    starter_kit.claim(client)
end)

return starter_kit