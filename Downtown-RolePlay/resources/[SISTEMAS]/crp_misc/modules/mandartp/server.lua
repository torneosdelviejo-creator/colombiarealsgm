local locations = {
    ["mandarpd"] = { x = 1552.7744140625, y = -1675.6875, z = 16.1953125, interior = 0, dimension = 0, name = "Departamento de Policía" },
    ["mandarmeca"] = { x = 2109.234375, y = -1902.6640625, z = 13.546875, interior = 0, dimension = 0, name = "Taller Mecánico" },
    ["mandarsura"] = { x = 1186.57421875, y = -1326.38671875, z = 13.559705734253, interior = 0, dimension = 0, name = "Sura EPS" },
    ["mandarejc"] = { x = 3354.3603515625, y =  -713.603515625, z = 1.46875, interior = 0, dimension = 0, name = "Ejercito Nacional CLR" },
    ["mandarpizza"] = { x = 2096.9541015625, y =  -1807.244140625, z = 13.553047180176, interior = 0, dimension = 0, name = "Pizza" },
}

local function getPlayerByID(id)
    for _, v in ipairs(getElementsByType("player")) do
        if tonumber(getElementData(v, "playerid")) == tonumber(id) then
            return v
        end
    end
    return false
end

function sendPlayer(thePlayer, cmd, id)
    if thePlayer and getElementType(thePlayer) ~= "console" and not hasObjectPermissionTo(thePlayer, "command.modchat", false) then
        outputChatBox("Acceso denegado.", thePlayer, 255, 0, 0)
        return false
    end

    if not id or id == "" then
        if thePlayer and getElementType(thePlayer) == "console" then
            outputServerLog("Uso: /" .. cmd .. " [id del jugador]")
        else
            outputChatBox("Uso: /" .. cmd .. " [id del jugador]", thePlayer, 255, 255, 0)
        end
        return false
    end

    local target = getPlayerByID(id)
    if not isElement(target) then
        if thePlayer and getElementType(thePlayer) == "console" then
            outputServerLog("No se encontró un jugador con ese ID.")
        else
            outputChatBox("No se encontró un jugador con ese ID.", thePlayer, 255, 0, 0)
        end
        return false
    end

    local loc = locations[cmd]
    if not loc then return false end

    setElementInterior(target, loc.interior)
    setElementDimension(target, loc.dimension)
    setElementPosition(target, loc.x, loc.y, loc.z)

    local name = getPlayerName(target):gsub("#%x%x%x%x%x%x", "")
    if thePlayer and getElementType(thePlayer) == "console" then
        -- sin log en consola; el panel registra el resultado
    else
        outputChatBox("Has enviado a " .. name .. " a " .. loc.name .. ".", thePlayer, 0, 255, 0)
    end
    outputChatBox("Has sido enviado a " .. loc.name .. ".", target, 0, 255, 255)
    return true
end

for cmdName, _ in pairs(locations) do
    addCommandHandler(cmdName, sendPlayer)
end
