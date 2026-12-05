--[[
  Cliente: calcula punto de suelo (raycast + getGroundPosition).
  Disparado por el servidor al usar el ítem 198 en mano.
]]

local function clamp(n, a, b)
    if n < a then return a end
    if n > b then return b end
    return n
end

local function getGroundPlacePoint(player)
    player = player or localPlayer
    if not isElement(player) then
        return nil
    end

    local cfg = (PIPETA_CFG and PIPETA_CFG.Place) or {}
    local forward = tonumber(cfg.forward) or 1.15
    local zOff = tonumber(cfg.zOffset) or 0.02

    local px, py, pz = getElementPosition(player)
    local _, _, prz = getElementRotation(player)
    local rad = math.rad(prz or 0)
    local tx = px - math.sin(rad) * forward
    local ty = py + math.cos(rad) * forward

    local groundZ = nil

    if type(processLineOfSight) == "function" then
        local hit, hx, hy, hz = processLineOfSight(
            tx, ty, pz + 1.8,
            tx, ty, pz - 8.0,
            true, true, false, true, false, false, false, false, player
        )
        if hit and hz then
            groundZ = hz
            tx, ty = hx or tx, hy or ty
        end
    end

    if (not groundZ) and type(getGroundPosition) == "function" then
        local gz = getGroundPosition(tx, ty, pz + 3.0)
        if gz and gz > -9000 then
            groundZ = gz
        end
    end

    if not groundZ then
        groundZ = pz - 1.0
    end

    groundZ = clamp(groundZ, pz - 4.0, pz + 1.5)

    local placeRz = tonumber(cfg.rz)
    if placeRz == nil then
        placeRz = prz or 0
    end

    return tx, ty, groundZ + zOff, placeRz
end

local function sendPlaceToServer()
    local x, y, z, rz = getGroundPlacePoint(localPlayer)
    if not x then
        outputChatBox("No se pudo calcular el suelo.", 255, 80, 80)
        return
    end
    local cfg = (PIPETA_CFG and PIPETA_CFG.Place) or {}
    triggerServerEvent(
        "crp_pipeta:placeOnGround",
        localPlayer,
        x, y, z,
        tonumber(cfg.rx) or 0,
        tonumber(cfg.ry) or 0,
        rz
    )
end

addEvent("crp_pipeta:requestPlaceFromItem", true)
addEventHandler("crp_pipeta:requestPlaceFromItem", resourceRoot, function()
    sendPlaceToServer()
end)
