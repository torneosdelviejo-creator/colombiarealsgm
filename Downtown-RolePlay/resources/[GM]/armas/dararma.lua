-- Set to true if you want this resource to call external log providers via exports
local ENABLE_LOG_EXPORTS = false

local tryAddLog

-- Determine if a player is staff/admin by trying common checks
local function isPlayerStaff(p)
    if not isElement(p) then return false end
    -- check element data flags
    local d = getElementData(p, "account:gmduty")
    if d then return true end
    local adminFlag = getElementData(p, "admin") or getElementData(p, "isAdmin") or getElementData(p, "staff") or getElementData(p, "staffduty")
    if adminFlag then return true end
    -- try common exported helper: exports.players:getOption(player, "staffduty")
    local ok, res = pcall(function() if exports.players then return exports.players:getOption(p, "staffduty") end end)
    if ok and res then return true end
    -- other exported checks can be risky across resources; avoid calling them directly
    return false
end

addCommandHandler ( "dararma",
    function ( player, commandName, otherPlayer )
        local weapon = getPedWeapon ( player )
        local ammo = getPedTotalAmmo ( player )
        if ( otherPlayer and weapon and weapon > 1 ) then
            local other, name = exports.players:getFromName ( player, otherPlayer )
            if ( other ) then
                if ( player ~= other ) then
                    local x, y, z = getElementPosition ( player )
                    if ( getDistanceBetweenPoints3D ( x, y, z, getElementPosition ( other ) ) < 5 ) then
                        if getElementData(player, "dararma") == true then
                            outputChatBox("Inténtalo de nuevo más tarde.",player, 255, 0, 0)
                            -- only log armabug attempts if staff
                            if isPlayerStaff(player) then
                                tryAddLog("armabug", getPlayerName(player):gsub("_", " ").." ha intentado duplicar balas dandoselas a "..tostring(name)..".")
                            end
                            return
                        end
                        if takeWeapon ( player, weapon ) then
                        exports.items:give( other , 29, tostring(weapon), "Arma " .. tostring(weapon), ammo)
                        -- Determine whether to log: staff always; any player if ammo > 30
                        local shouldLog = false
                        if isPlayerStaff(player) then
                            shouldLog = true
                        else
                            local am = tonumber(ammo) or 0
                            if am > 30 then shouldLog = true end
                        end

                        if shouldLog then
                            tryAddLog("dararma", getPlayerName(player):gsub("_", " ") .. " ha dado un arma " .. tostring(weapon) .. " con "..tostring(ammo).." a " .. getPlayerName(other):gsub("_", " "))
                            -- only staff produce the /me chat message
                            if isPlayerStaff(player) then
                                exports.chat:me (player, "entrega un arma disimuladamente", "(/dararma)" )
                            end

                            local mensaje = "🔫 " .. (isPlayerStaff(player) and "El staff " or "El jugador ") .. "**" .. getPlayerName(player):gsub("_", " ") .. "** le ha dado un arma (`ID: "..weapon.."`, balas: "..ammo..") a **" .. getPlayerName(other):gsub("_", " ") .. "**."
                            sendToDiscord(mensaje, "Comando /dararma")
                        end

                        setElementData(player, "dararma", true)
                        setTimer(function() removeElementData(player, "dararma") end, 5000, 1)
                        end
                    else
                        outputChatBox ( "Estas lejos de  " .. name .. ".", player, 255, 0, 0 )
                    end
                else
                    outputChatBox ( "No puedes darte arma a ti mismo.", player, 255, 0, 0 )
                end
            end
        else
            outputChatBox ( "Syntax: /" ..commandName.. " [jugador] [arma]", player, 255, 255, 255 )
        end
    end
)

function sendToDiscord(mensaje, titulo)
    local webhook = "https://discord.com/api/webhooks/1382755393444249620/AY_Qhd57qZkeUykpTgmoFFQBrcWTYCYf4E5mAYIfIhOk0i61MWCWRELliy2p2G6vloc3"
    local json = [[
    {
        "username": "SISTEMA DE LOGS BY DIDIER",
        "embeds": [
            {
                "title": "]] .. (titulo or "Comando de staff") .. [[",
                "description": "]] .. mensaje .. [[",
                "color": 16753920
            }
        ]
    }]]

    fetchRemote(webhook, {
        method = "POST",
        headers = {
            ["Content-Type"] = "application/json"
        },
        postData = json
    },
    function(responseData, errno)
        -- helper to make small tables readable
        local function tableToString(t)
            if type(t) ~= "table" then return tostring(t) end
            local parts = {}
            for k, v in pairs(t) do
                local vk = tostring(k)
                local vv = tostring(v)
                table.insert(parts, vk .. ": " .. vv)
            end
            return "{" .. table.concat(parts, ", ") .. "}"
        end

        local function isDiscordSuccess(e)
            if e == 0 then return true end
            if type(e) == "table" then
                if e.statusCode == 204 or e.success == true then return true end
            end
            return false
        end

        if isDiscordSuccess(errno) then
            outputDebugString("✅ Mensaje enviado a Discord correctamente.")
        else
            local en = errno
            local rd = responseData
            if type(errno) == "table" then
                en = tableToString(errno)
            end
            if type(responseData) == "table" then
                rd = tableToString(responseData)
            end
            if not rd or rd == "" then rd = "(no response)" end
            outputDebugString("❌ Error al enviar a Discord: " .. tostring(en) .. " response: " .. tostring(rd), 1)
        end
    end)
end

-- Safe log helper
tryAddLog = function(cat, msg)
    if not ENABLE_LOG_EXPORTS then
        -- safe local fallback: output and (optionally) keep Discord behavior elsewhere
        outputDebugString("[tryAddLog fallback] [" .. tostring(cat) .. "] " .. tostring(msg))
        return true
    end
    local providerNames = {"GMCore"}
    for _, name in ipairs(providerNames) do
        local okProv, prov = pcall(function() return exports[name] end)
        if not okProv or not prov then
            -- provider not available, try next
        else
            -- Try calling with colon syntax: exports[name]:addLogMessage(cat, msg)
            local ok, err = pcall(function() return exports[name]:addLogMessage(cat, msg) end)
            if ok then return true end
            -- If colon-call failed, try calling the raw function if present
            local okGet, func = pcall(function() return exports[name].addLogMessage end)
            if okGet and type(func) == "function" then
                local ok2, err2 = pcall(function() return func(cat, msg) end)
                if ok2 then return true end
                -- try passing the exports table as first arg (some resources expect it)
                local ok3, err3 = pcall(function() return func(prov, cat, msg) end)
                if ok3 then return true end
                -- log the errors for debugging (don't throw)
                outputDebugString("tryAddLog: provider '" .. name .. "' call errors: " .. tostring(err) .. ", " .. tostring(err2) .. ", " .. tostring(err3), 2)
            else
                -- No exported function found; continue
            end
        end
    end
    return false
end