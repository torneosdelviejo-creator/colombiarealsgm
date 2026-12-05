
camillaobjeto = camillaobjeto or {}
camilla = camilla or {}
tm1 = tm1 or {}
tm2 = tm2 or {}

addCommandHandler("camilla", function(player)
    if not isElement(player) then return end

    if not exports.factions:isPlayerInFaction(player, 2) then
        outputChatBox("No tienes permisos para usar este comando.", player, 255, 0, 0)
        return
    end

    if not camillaobjeto[player] or not isElement(camillaobjeto[player]) then
        outputChatBox("Usa primero /sacarcamilla.", player, 255, 0, 0)
        return
    end

    local px, py, pz = getElementPosition(player)
    local nearest, nearestDist = nil, 9999
    for _, other in ipairs(getElementsByType("player")) do
        if other ~= player and isElement(other) then
            local ox, oy, oz = getElementPosition(other)
            local dist = getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz)
            if dist < 5 and dist < nearestDist then
                nearest = other
                nearestDist = dist
            end
        end
    end

    if not nearest then
        outputChatBox("No hay ningún jugador lo suficientemente cerca para poner en la camilla.", player, 255, 200, 0)
        return
    end

    local name = getPlayerName(nearest):gsub("_", " ")

    if not camilla[player] then
        camilla[player] = nearest
        attachElements(nearest, camillaobjeto[player], 0, 0, 1.5)
        setPedAnimation(nearest, "CRACK", "crckidle4", -1, true, false, false)
        setElementCollisionsEnabled(nearest, false)

        local rx, ry, rz = getElementRotation(player)
        setElementRotation(nearest, rx, ry, rz + 90)

        exports.chat:me(player, "pone a " .. name .. " en la camilla.")

        if isTimer(tm1[player]) then killTimer(tm1[player]) tm1[player] = nil end
        tm1[player] = setTimer(function()
            if not (isElement(player) and isElement(nearest)) then
                if isTimer(tm1[player]) then killTimer(tm1[player]) tm1[player] = nil end
                return
            end
            local rx, ry, rz = getElementRotation(player)
            setElementRotation(nearest, rx, ry, rz + 90)
            if getElementDimension(player) ~= getElementDimension(nearest) then
                detachElements(nearest)
                setPedAnimation(nearest, false)
                local nx, ny, nz = getElementPosition(player)
                setElementPosition(nearest, nx, ny, nz)
                setElementDimension(nearest, getElementDimension(player))
                setElementInterior(nearest, getElementInterior(player))
                setCameraInterior(nearest, getElementInterior(player))
                setTimer(function()
                    if isElement(nearest) and isElement(camillaobjeto[player]) then
                        attachElements(nearest, camillaobjeto[player], 0, 0, 1.5)
                        setPedAnimation(nearest, "CRACK", "crckidle4", -1, true, false, false)
                    end
                end, 1000, 1)
            end
        end, 500, 0)

    else
        local carried = camilla[player]
        detachElements(carried)
        setElementCollisionsEnabled(carried, true)
        setPedAnimation(carried, false)

        if isTimer(tm1[player]) then killTimer(tm1[player]) tm1[player] = nil end
        exports.chat:me(player, "quita a " .. name .. " de la camilla.")

        if getElementDimension(player) == 0 then
            if isElement(camillaobjeto[player]) then destroyElement(camillaobjeto[player]) end
            camillaobjeto[player] = nil
            if isTimer(tm2[player]) then killTimer(tm2[player]) tm2[player] = nil end
        end
        camilla[player] = nil
    end
end)



camillaobjeto = camillaobjeto or {}
camilla = camilla or {}
tm1 = tm1 or {}
tm2 = tm2 or {}

addCommandHandler("sacarcamilla", function(player, commandName)
    if not isElement(player) then return end

    if not exports.factions:isPlayerInFaction(player, 2) then
        outputChatBox("No tienes permisos para usar este comando.", player, 255, 0, 0)
        return
    end

    if camillaobjeto[player] and isElement(camillaobjeto[player]) then
        outputChatBox("Ya tienes una camilla sacada.", player, 255, 200, 0)
        return
    end

    local px, py, pz = getElementPosition(player)
    if not (px and py and pz) then
        outputChatBox("Error: no se pudo obtener tu posición.", player, 255, 0, 0)
        return
    end

    local nearestVeh, nearestDist = nil, math.huge
    for _, veh in ipairs(getElementsByType("vehicle")) do
        if isElement(veh) and getElementModel(veh) == 416 then
            local vx, vy, vz = getElementPosition(veh)
            if vx and vy and vz then
                local d = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
                if d < 10 and d < nearestDist then
                    nearestVeh = veh
                    nearestDist = d
                end
            end
        end
    end

    if not nearestVeh then
        outputChatBox("No hay ninguna ambulancia cerca (modelo 416). Acércate a una.", player, 255, 0, 0)
        return
    end

    local objModel = 2146
    local obj = createObject(objModel, px, py, pz)
    if not obj then
        outputChatBox("Error al crear la camilla (createObject devolvió nil).", player, 255, 0, 0)
        return
    end

    camillaobjeto[player] = obj
    setElementDimension(obj, getElementDimension(player))
    setElementInterior(obj, getElementInterior(player))

    attachElements(obj, player, 0, 1.4, -0.5)
    setElementCollisionsEnabled(obj, false)
    exports.chat:me(player, "saca una camilla de la ambulancia.")

    if isTimer(tm2[player]) then killTimer(tm2[player]) tm2[player] = nil end

    tm2[player] = setTimer(function()
        if not isElement(player) or not camillaobjeto[player] or not isElement(camillaobjeto[player]) then
            if isTimer(tm2[player]) then killTimer(tm2[player]) end
            tm2[player] = nil
            return
        end
        local pdim = getElementDimension(player)
        if pdim ~= getElementDimension(camillaobjeto[player]) then
            setElementDimension(camillaobjeto[player], pdim)
            setElementInterior(camillaobjeto[player], getElementInterior(player))
        end
    end, 1000, 0)

end)


function quitarCamillaAlSubir(thePlayer, seat)
    if not isElement(thePlayer) then return end
    if not exports.factions:isPlayerInFaction(thePlayer, 2) then return end

    local veh = source
    if not isElement(veh) or getElementModel(veh) ~= 416 then return end

    if not camillaobjeto[thePlayer] or not isElement(camillaobjeto[thePlayer]) then return end

    local nombre = nil

    if camilla[thePlayer] and isElement(camilla[thePlayer]) then
        local carried = camilla[thePlayer]

        detachElements(carried)
        setElementCollisionsEnabled(carried, true)
        setPedAnimation(carried, false)

        local seatToWarp = nil
        local maxPassengers = getVehicleMaxPassengers(veh) or 3
        for s = 1, maxPassengers do
            if not getVehicleOccupant(veh, s) then
                seatToWarp = s
                break
            end
        end
        if not seatToWarp then seatToWarp = 2 end 

        warpPedIntoVehicle(carried, veh, seatToWarp)

        if isTimer(tm1[thePlayer]) then killTimer(tm1[thePlayer]) tm1[thePlayer] = nil end

        if getPlayerName(carried) then
            nombre = getPlayerName(carried):gsub("_", " ")
        end

        camilla[thePlayer] = nil
    end

    if isElement(camillaobjeto[thePlayer]) then destroyElement(camillaobjeto[thePlayer]) end
    camillaobjeto[thePlayer] = nil
    if isTimer(tm2[thePlayer]) then killTimer(tm2[thePlayer]) tm2[thePlayer] = nil end

    if nombre then
        exports.chat:me(thePlayer, "mete a "..nombre.." en la ambulancia con la camilla.")
    else
        exports.chat:me(thePlayer, "deja la camilla en la ambulancia.")
    end
end
addEventHandler("onVehicleEnter", getRootElement(), quitarCamillaAlSubir)
