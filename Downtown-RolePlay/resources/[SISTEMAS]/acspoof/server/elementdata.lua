local staffProtectedKeys = {
    ["account:gmduty"] = true,
    ["account:gmlevel"] = true,
    ["admin_level"] = true,
    ["duty"] = true,
    ["inspec"] = true,
    ["inspecint"] = true,
    ["inspecdim"] = true,
    ["nombrestaff"] = true,
}

local protectedKeys = {
    ["bank_money"] = true,
    ["hambre"] = true,
    ["sed"] = true,
    ["cansancio"] = true,
    ["aGolpeador"] = true,
    ["playerid"] = true,
    ["ID"] = true,
    ["id"] = true,
    ["eyo"] = true,
    ["yo"] = true,
    ["bank"] = true,
    ["tjail"] = true,
    ["ajail"] = true,
    ["esposado"] = true,
    ["player.cuffed"] = true,
    ["muerto"] = true,
    ["muertoporahogamiento"] = true,
    ["characterid"] = true,
    ["userid"] = true,
    ["data.userid"] = true,
    ["license.car"] = true,
    ["license.gun"] = true,
    ["license.barco"] = true,
    ["license.camion"] = true,
    ["fuel"] = true,
    ["idowner"] = true,
    ["cepo"] = true,
    ["jugando"] = true,
    ["painelabierto"] = true,
    ["illegalRaceRaceActive"] = true,
}

local allowedGroups = {
    [1] = true,
    [2] = true,
    [3] = true,
    [12] = true,
    [45] = true,
    [46] = true,
    [47] = true,
    [48] = true,
    [49] = true,
    [50] = true,
    [51] = true,
    [52] = true,
}

local function isAllowedStaff(player)

    local userID = exports.players:getUserID(player)

    if not userID then
        return false
    end

    local groups = exports.sql:query_assoc(
        "SELECT groupID FROM wcf1_user_to_groups WHERE userID = "..tonumber(userID)
    )

    if not groups then
        return false
    end

    for _, row in ipairs(groups) do

        local groupID = tonumber(row.groupID)

        if groupID and allowedGroups[groupID] then
            return true
        end

    end

    return false
end

addEventHandler("onElementDataChange", root,
function(key, oldValue)

    if not client then
        return
    end

    if source ~= client then
        return
    end

    if getElementType(client) ~= "player" then
        return
    end

    local keyLower = tostring(key):lower()

    --------------------------------------------------
    -- DATAS STAFF
    --------------------------------------------------

    if staffProtectedKeys[keyLower] then

        if not isAllowedStaff(client) then

            if getElementData(source, key) ~= oldValue then
                setElementData(source, key, oldValue)
            end

            outputDebugString(
                "[Claire] "..getPlayerName(client)..
                " intentó modificar "..key..
                " sin pertenecer al staff.",
                2
            )
        end

        return
    end

    --------------------------------------------------
    -- DATAS NORMALES
    --------------------------------------------------

    if protectedKeys[keyLower] then

        if getElementData(source, key) ~= oldValue then
            setElementData(source, key, oldValue)
        end

        outputDebugString(
            "[Claire] "..getPlayerName(client)..
            " intentó modificar "..key,
            2
        )
    end

end)

addEventHandler("onVehicleExplode", root,
    function()
        -- Permitir voladuras scriptadas (crp_pipeta, etc.)
        if claireIsScriptedBlastAllowed and claireIsScriptedBlastAllowed() then
            return
        end
        cancelEvent()
    end
)

addEventHandler("onExplosion", root,
    function(x, y, z, explosionType)
        if claireIsScriptedBlastAllowed and claireIsScriptedBlastAllowed() then
            return
        end
        cancelEvent()
    end
)