local roadblocksarr = {}
local playerRoadblocks = {}

local maxroadblocks = 5000

-------------------------------------------------
-- 🔥 CREAR
-------------------------------------------------
function roadblockCreateWorldObject(
    objectid,
    x,
    y,
    z,
    rot
)

    local player = client

    if not isElement(player) then
        return
    end

    local allowedObjects = {
        [1228] = true,
        [1423] = true,
        [1437] = true,
        [978] = true,
        [1422] = true,
        [3578] = true,
        [1459] = true,
    }

    if not allowedObjects[objectid] then
        return
    end

    local slot = nil

    for i=1,maxroadblocks do

        if not roadblocksarr[i] then
            slot = i
            break
        end
    end

    if not slot then
        return
    end

    local obj

    if objectid == 1437 then
        obj = createObject(
            objectid,
            x,y,z,
            -25,
            0,
            rot
        )
    else
        obj = createObject(
            objectid,
            x,y,z,
            0,
            0,
            rot
        )
    end

    setElementInterior(
        obj,
        getElementInterior(player)
    )

    setElementDimension(
        obj,
        getElementDimension(player)
    )

    roadblocksarr[slot] = obj

    playerRoadblocks[player] =
        playerRoadblocks[player] or {}

    table.insert(playerRoadblocks[player], {
        id = slot,
        object = obj,
        model = objectid
    })

    triggerClientEvent(
        player,
        "roadblock:updateList",
        resourceRoot,
        playerRoadblocks[player]
    )

    outputChatBox(
        "Bloqueo creado (#"..slot..")",
        player,
        0,
        255,
        0
    )
end

addEvent("roadblockCreateWorldObject", true)
addEventHandler(
    "roadblockCreateWorldObject",
    root,
    roadblockCreateWorldObject
)

-------------------------------------------------
-- 🔥 REMOVE
-------------------------------------------------
addEvent("roadblock:delete", true)
addEventHandler("roadblock:delete", root,
function(id)

    local player = client

    if not playerRoadblocks[player] then
        return
    end

    for k,v in ipairs(playerRoadblocks[player]) do

        if v.id == id then

            if isElement(v.object) then
                destroyElement(v.object)
            end

            roadblocksarr[id] = nil

            table.remove(
                playerRoadblocks[player],
                k
            )

            triggerClientEvent(
                player,
                "roadblock:updateList",
                resourceRoot,
                playerRoadblocks[player]
            )

            outputChatBox(
                "Bloqueo eliminado.",
                player,
                255,
                80,
                80
            )

            break
        end
    end
end)

-------------------------------------------------
-- 🔥 REQUEST
-------------------------------------------------
addEvent("roadblock:requestList", true)
addEventHandler("roadblock:requestList", root,
function()

    local player = client

    triggerClientEvent(
        player,
        "roadblock:updateList",
        resourceRoot,
        playerRoadblocks[player] or {}
    )
end)

function getNearbyRoadblocks(thePlayer, commandName)
	if exports.factions:isPlayerInFaction ( thePlayer, 1 ) or exports.factions:isPlayerInFaction ( thePlayer, 2 ) or exports.factions:isPlayerInFaction ( thePlayer, 10 ) then
		local posX, posY, posZ = getElementPosition(thePlayer)
		outputChatBox("Bloqueos cercanos:", thePlayer, 255, 126, 0)
		local found = false	
		for i = 1, maxroadblocks do
			if not (roadblocksarr[i]==nil) then
				local x, y, z = getElementPosition(roadblocksarr[i])
				local distance = getDistanceBetweenPoints3D(posX, posY, posZ, x, y, z)
				if (distance<=10) then
					outputChatBox("   Bloqueo ID: " .. i .. ".", thePlayer, 255, 126, 0)
					found = true
				end
			end
		end
		if not (found) then
			outputChatBox("   Nada.", thePlayer, 255, 126, 0)
		end
	else
	outputChatBox("(( Autorizado: SFPD - SFMD - Constructora ))", thePlayer, 255, 0, 0)
	end
end
addCommandHandler("nearbybloqueos", getNearbyRoadblocks, false, false)

function removeRoadblock(thePlayer, commandName, id)
	if exports.factions:isPlayerInFaction ( thePlayer, 1 ) or  exports.factions:isPlayerInFaction ( thePlayer, 13 ) then
		if not (id) then
			outputChatBox("SYNTAX: /" .. commandName .. " [Bloqueo ID]", thePlayer, 255, 194, 15)
		else
			id = tonumber(id)
			if (roadblocksarr[id]==nil) then
				outputChatBox("Ninguna barrera fue encontrada con este ID", thePlayer, 255, 0, 0)
			else
				local object = roadblocksarr[id]
				destroyElement(object)
				roadblocksarr[id] = nil
				outputChatBox("Borraste el bloqueo con ID #" .. id .. ".", thePlayer, 0, 255, 0)
			end
		end
	else
	outputChatBox("(( Autorizado: SFPD - SFMD - Constructora ))", thePlayer, 255, 0, 0)
	end
end
addCommandHandler("quitarbloqueo", removeRoadblock, false, false)

function removeAllRoadblocks(thePlayer, commandName)
	if exports.factions:isPlayerInFaction ( thePlayer, 1 ) or exports.factions:isPlayerInFaction ( thePlayer, 13 )  then
		for i = 1, maxroadblocks do
			if not (roadblocksarr[i]==nil) then
				local object = roadblocksarr[i]
				destroyElement(object)
			end
		end
		roadblocksarr = { }
		outputChatBox("Todos los bloqueos fueron quitados.", thePlayer, 0, 255, 0)
		exports.factions:sendMessageToFaction(1, getPlayerName(thePlayer):gsub("_", " ").." ha quitado los bloqueos.")
		exports.factions:sendMessageToFaction(10, getPlayerName(thePlayer):gsub("_", " ").." ha quitado los bloqueos de la obra.")
	else
	outputChatBox("(( Autorizado: SFPD - SFMD - Constructora ))", thePlayer, 255, 0, 0)
	end
end
addCommandHandler("quitarbloqueos", removeAllRoadblocks, false, false)

function onRoadblockStart(thePlayer, commandName)
    if exports.factions:isPlayerInFaction ( thePlayer, 1 ) or exports.factions:isPlayerInFaction ( thePlayer, 2 ) or exports.factions:isPlayerInFaction ( thePlayer, 21 ) or exports.factions:isPlayerInFaction ( thePlayer, 13 ) or exports.factions:isPlayerInFaction ( thePlayer, 23 ) then
		triggerClientEvent(thePlayer, "enableRoadblockGUI", getRootElement(), true)

        outputChatBox("Dale al boton 'Usar Bloqueo' y despues a la tecla ALT.", thePlayer, 255, 126, 0)
	else
	outputChatBox("(( Autorizado: SFPD - SFMD - Constructora ))", thePlayer, 255, 0, 0)
	end
end
addCommandHandler("bloqueos", onRoadblockStart, false, false)