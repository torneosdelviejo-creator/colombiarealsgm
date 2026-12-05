function getFactionNameByID(id)

    local factionName =
        exports.factions:getFactionName(
            tonumber(id)
        )

    if factionName and factionName ~= "" then
        return factionName
    end

    return "Desconocido (" .. tostring(id) .. ")"

end

addCommandHandler(

    "ilegaleszone",

    function(player)

        if not AreasById then

            outputDebugString(
                "ERROR: AreasById no está declarado global.",
                1
            )

            return

        end

        local counts = {}

        for _, data in pairs(AreasById) do

            local fid =
                tonumber(
                    data.faction_id
                )

            if fid and fid > 0 then

                counts[fid] =
                    (counts[fid] or 0) + 1

            end

        end

        local ranking = {}

        for factionID, zones in pairs(counts) do

            table.insert(

                ranking,

                {

                    name =
                        exports.factions:getFactionName(
                            factionID
                        )
                        or
                        ("Facción " .. factionID),

                    zones = zones,

                    factionID = factionID

                }

            )

        end

        table.sort(

            ranking,

            function(a, b)

                return a.zones > b.zones

            end

        )

        triggerClientEvent(
            player,
            "openIlegalesRanking",
            player,
            ranking
        )
    end
)

function getFactionConquestInfo(factionID)
    factionID = tonumber(factionID)
    if not factionID then return false end
    local isConquestFaction = false
    if settings and settings.factions then
        for _, f in ipairs(settings.factions) do
            if tonumber(f.faction_id) == factionID then
                isConquestFaction = true
                break
            end
        end
    end
    if not isConquestFaction then return false end
    local count = 0
    local color = { 0, 255, 0 }
    local zones = {}
    if AreasById then
        for id, data in pairs(AreasById) do
            local area = data.element or data
            if area and tonumber(area.faction_id) == factionID then
                count = count + 1
                color = { area.area_r or 0, area.area_g or 255, area.area_b or 0 }
                local x, y, z = area.x or 0, area.y or 0, area.z or 0
                local zoneName = getZoneName(x, y, z) or "Zona Desconocida"
                local cityName = getZoneName(x, y, z, true) or "San Andreas"
                table.insert(zones, {
                    id = id,
                    name = zoneName,
                    city = cityName,
                    x = math.floor(x),
                    y = math.floor(y),
                    z = math.floor(z),
                    width = area.width or 50,
                    depth = area.depth or 50
                })
            end
        end
    end
    return {
        isConquestFaction = true,
        count = count,
        color = color,
        zones = zones
    }
end