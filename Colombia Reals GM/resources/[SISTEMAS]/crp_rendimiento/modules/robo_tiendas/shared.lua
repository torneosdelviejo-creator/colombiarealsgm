--[[ Robo a tiendas — tiempos, distancias y posiciones. El nombre sale de la zona. ]]

StoreRobberyConfig = {
    robMs = 15 * 60 * 1000,
    cooldownMs = 30 * 60 * 1000,
    maxDist = 10,
    alarmDist = 10,
    startDist = 8,
    labelDist = 25,
    label = "Robo",
    factions = { 1, 13 },
    blipIcon = 41,
    blipColor = { 255, 50, 50 },
    rewardMin = 800000,
    rewardMax = 2800000,
    fireRateMs = 1200,

    shops = {
        {
            x = 2262.7993164062,
            y = -1677.3341064453,
            z = 15.517370223999,
            rot = 65,
            int = 0,
            dim = 0,
            skin = 17,
        },
        {
            x = 1323.78125,
            y = -895.62109375,
            z = 39.62943649292,
            rot = 48,
            int = 0,
            dim = 0,
            skin = 17,
        },
        {
            x = 296.49139404297,
            y = -1386.7218017578,
            z = 14.103017807007,
            rot = 82,
            int = 0,
            dim = 0,
            skin = 29,
        },
    },
}

function StoreRobberyConfig.get(key, fallback)
    local v = StoreRobberyConfig[key]
    if v == nil then
        return fallback
    end
    return v
end

function StoreRobberyConfig.zoneName(x, y, z)
    local zone = getZoneName(x, y, z, false)
    if not zone or zone == "" or zone == "Unknown" then
        zone = getZoneName(x, y, z, true)
    end
    if not zone or zone == "" or zone == "Unknown" then
        return "Zona desconocida"
    end
    return zone
end
