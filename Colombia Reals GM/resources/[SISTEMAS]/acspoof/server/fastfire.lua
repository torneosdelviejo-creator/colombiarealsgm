if returnClaireSetting("fastfireDetection") then

    local tolerance      = tonumber(returnClaireSetting("fastfireTolerance")) or 3
    local resetDelay     = 10000
    local pingFactor     = 1.0

    local lastShots      = {}
    local violationCount = {}
    local recentShots    = {}

    local function clearPlayer(player)
        lastShots[player] = nil
        violationCount[player] = nil
        recentShots[player] = nil
    end

    addEventHandler("onPlayerQuit", root, function()
        clearPlayer(source)
    end)

    setTimer(function()

        local now = getTickCount()

        for player, timestamp in pairs(recentShots) do

            if (not isElement(player)) or (now - timestamp > resetDelay) then
                clearPlayer(player)
            end

        end

    end, 2000, 0)

    addEventHandler("onPlayerWeaponFire", root,
        function(weapon)

            if not isElement(source) then
                return
            end

            if isSerialWhitelisted(getPlayerSerial(source)) then
                return
            end

            local interval = getWeaponProperty(weapon, "pro", "firing_speed")

            if not interval or interval <= 0 then
                return
            end

            interval = interval + ((getPlayerPing(source) or 0) * pingFactor)

            local now = getTickCount()

            recentShots[source] = now

            lastShots[source] = lastShots[source] or {}
            violationCount[source] = violationCount[source] or {}

            local last = lastShots[source][weapon] or 0
            local elapsed = now - last

            lastShots[source][weapon] = now

            if last ~= 0 then

                if elapsed < interval then

                    local violations = (violationCount[source][weapon] or 0) + 1

                    if violations >= tolerance then

                        clairePunish(
                            source,
                            "Claire: Fast fire detected (Weapon "..weapon..")"
                        )

                        violations = 0

                    end

                    violationCount[source][weapon] = violations

                else

                    violationCount[source][weapon] = 0

                end

            end

        end
    )

end