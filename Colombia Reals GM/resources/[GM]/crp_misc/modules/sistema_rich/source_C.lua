local CLIENT = triggerServerEvent

if CLIENT then
    addEvent("addPlayerRichPresence", true)
    
    local detailsIndex = 1
    local details = {
        "• 🤿 → Staff On ",
        "• 🎑 → Somos #1 ",
        "• ❄️ → Trabajos Disponibles",
        "• 💎 → Inspirado En Colombia ",
        "• 🎠 → Facciones Disponibles ",
        "• 🚗 → Vehiculos Colombianos ",
        "• 🚉 → Lleguese Ps ",
        "• 🎯 → Eventos Diarios",
        "• 🎪 → Diversión Sin Límites",
        "• 🔥 → Acción 24/7",
        "• 🌟 → Comunidad Premium"
    }
    
    local statusMessages = {
        afk = "🛌 AFK",
        driving = "🚗 Conduciendo",
        onfoot = "🚶 Caminando",
        working = "💼 Trabajando",
        fighting = "⚔️ En Combate",
        shopping = "🛒 Comprando",
        hospital = "🏥 En Hospital",
        jail = "🔒 En Prisión"
    }
    
    local application = {}
-- Recibe el rol del servidor: developer, staff o civilian
local playerStaffRole = "civilian"


    local playerStatus = "onfoot"
    local lastActivity = getTickCount()
    local afkThreshold = 120000
    local isInitialized = false
    local presenceTimerActive = false
    
local function getStaffRole()
    return application.staffRole or playerStaffRole or "civilian"
end

local function getRoleVisual()
    local role = getStaffRole()
    local labels = application.role_labels or {}
    local assets = application.role_assets or {}

    if role == "developer" then
        return assets.developer or application.Developer, labels.developer or "Desarrollador"
    elseif role == "staff" then
        return assets.staff or application.Staff, labels.staff or "Staff"
    end

    return assets.civilian or application.Users, labels.civilian or "Jugador"
end

local function applyRoleBadge()
    local assetKey, label = getRoleVisual()
    if assetKey then
        setDiscordRichPresenceSmallAsset(assetKey, label)
    end
end

local function getFixedRoleDetails()
    return "Colombia Reals Roleplay"
end

local function refreshFixedPresence()
    setDiscordRichPresenceDetails(getFixedRoleDetails())
    applyRoleBadge()
end

    local function getPlayerStatus()
        local currentTime = getTickCount()
        if currentTime - lastActivity > afkThreshold then
            return "afk"
        end
        
        local vehicle = getPedOccupiedVehicle(localPlayer)
        if vehicle then
            return "driving"
        end
        
        local health = getElementHealth(localPlayer)
        if health < 100 then
            return "hospital"
        end
        
        local wanted = getPlayerWantedLevel(localPlayer)
        if wanted > 0 then
            return "fighting"
        end
        
        return "onfoot"
    end
    
    local function updateActivity()
        lastActivity = getTickCount()
    end
    
    local function changeDetails()
        local value = details[detailsIndex]
        detailsIndex = detailsIndex + 1
        if detailsIndex > #details then
            detailsIndex = 1
        end
        return value
    end
    
    function numerosComas(numero)
        local formateado = tostring(numero)
        while true do
            formateado, k = string.gsub(formateado, "^(-?%d+)(%d%d%d)", '%1.%2')
            if k == 0 then break end
        end
        return formateado
    end
    
    local function changeState(stateType)
        -- crp_misc no usa <oop>: API funcional (getElementData / getPlayerName)
        local playerID = getElementData(localPlayer, "playerid") or 0
        local playerName = getPlayerName(localPlayer) or "Jugador"
        
        if stateType == 0 then
            return changeDetails()
        elseif stateType == 1 then
            local playersOnline = #getElementsByType("player")
            local money = getPlayerMoney(localPlayer)
            return playersOnline .. "/" .. application.max_slots .. " | ID:" .. playerID .. " | " .. playerName .. " | " .. numerosComas(money)
            
        elseif stateType == 2 then
            local playerVehicle = getPedOccupiedVehicle(localPlayer)
            local faccData = getElementData(localPlayer, "player:FactionD")
            local playerFacc = (type(faccData) == "table" and faccData.name) or "Sin Facción"
            local x, y, z = getElementPosition(localPlayer)
            local playerZone = getZoneName(x, y, z, false)
            
            return playerVehicle and "ID: " .. playerID .. " | " .. playerName .. " | en vehículo por " .. playerZone
                   or "ID: " .. playerID .. " | " .. playerName .. " | Facción: " .. playerFacc
                   
        else
            local currentStatus = getPlayerStatus()
            local statusText = statusMessages[currentStatus] or statusMessages["onfoot"]
            local level = application.nivel or 1
            
            return "ID: " .. playerID .. " | " .. playerName .. " | Nivel " .. level .. " | " .. statusText
        end
    end
    
    local function enablePresenceTimer()
        -- MTA interpreta esto como offset desde ahora (1 = activar contador).
        -- No usar getRealTime().timestamp: eso rompe el temporizador en Discord.
        if setDiscordRichPresenceStartTime(1) then
            presenceTimerActive = true
        end
    end

    local function Initialize()
        if not application.id then return end

        local connected = setDiscordApplicationID(tostring(application.id))
        if not connected then
            outputDebugString("[Colombia Reals] Discord no acepto la aplicacion. Abre Discord de escritorio y usa MTA 1.6.", 2)
            return
        end

        if not isInitialized then
            resetDiscordRichPresenceData()
            presenceTimerActive = false
            isInitialized = true
            setDiscordApplicationID(tostring(application.id))
        end

        if application.buttons[1] and application.buttons[1].use then
            setDiscordRichPresenceButton(1, application.buttons[1].name, application.buttons[1].link)
        end
        if application.buttons[2] and application.buttons[2].use then
            setDiscordRichPresenceButton(2, application.buttons[2].name, application.buttons[2].link)
        end

        if application.logo then
            setDiscordRichPresenceAsset(application.logo, application.logo_text or "Colombia Reals")
        end

        setDiscordRichPresenceState("Roleando en San Andreas")
        enablePresenceTimer()
        refreshFixedPresence()
    end

    setTimer(function()
        if not application.id then return end

        if not isInitialized or not isDiscordRichPresenceConnected() then
            Initialize()
        elseif not presenceTimerActive then
            enablePresenceTimer()
        end
    end, 5000, 0)
    
    setTimer(function()
        if isInitialized then
            refreshFixedPresence()
        end
    end, 3000, 0)
    
    setTimer(function()
        if isInitialized then
            local stateType = math.random(0, 3)
            local state = changeState(stateType)
            setDiscordRichPresenceState(state)
            refreshFixedPresence()
        end
    end, 8000, 0)
    
    setTimer(function()
        playerStatus = getPlayerStatus()
    end, 5000, 0)
    
    addEventHandler("addPlayerRichPresence", localPlayer, function(data)
        application = data
        playerStaffRole = data.staffRole or "civilian"
        Initialize()
        refreshFixedPresence()
    end, false)
    
    addEventHandler("onClientKey", root, updateActivity)
    addEventHandler("onClientClick", root, updateActivity)
    addEventHandler("onClientCursorMove", root, updateActivity)
    
else
    -- Misma lista que admin/duda.lua (STATS_SCOPE_GROUPS)
    local STATS_SCOPE_GROUPS = {
        "Desarrollador",
        "Administrador",
        "Admin",
        "ceos",
        "GameOperator",
        "Moderador",
        "Helper",
        "EncargadoSupremo",
        "EncargadodeStaff",
        "SupervisordeEncargados",
        "EncargadodeCreadoresdeContenido",
        "EncargadoEventos",
        "EncargadoFaccLegales",
        "EncargadoFaccIlegales",
        "EncargadoGO",
        "EncargadoMOD",
        "EncargadoAYP"
    }

    local function getStaffRole(player)
        if not isElement(player) then return "civilian" end
        local account = getPlayerAccount(player)
        if not account or isGuestAccount(account) then return "civilian" end
        local accObject = "user." .. getAccountName(account)

        local devGroup = aclGetGroup("Desarrollador")
        if devGroup and isObjectInACLGroup(accObject, devGroup) then
            return "developer"
        end

        for _, groupName in ipairs(STATS_SCOPE_GROUPS) do
            if groupName ~= "Desarrollador" then
                local group = aclGetGroup(groupName)
                if group and isObjectInACLGroup(accObject, group) then
                    return "staff"
                end
            end
        end

        return "civilian"
    end

    local application = {
        id = "1562129693879042108",
        max_slots = "150",
        Developer = "developer_badge",
        Staff = "staff_badge",
        Users = "civilian_badge",
        role_assets = {
            developer = "developer_badge",
            staff = "staff_badge",
            civilian = "civilian_badge"
        },
        role_labels = {
            developer = "💻 Desarrollador",
            staff = "⚡ Staff",
            civilian = "👤 Jugador"
        },
        logo = "colombia_logo",
        logo_text = "Colombia Reals",
        buttons = {
            [1] = { use = true, name = "Jugar Colombia Reals", link = "mtasa://51.81.48.177:22003" },
            [2] = { use = true, name = "Discord oficial", link = "https://discord.gg/colombiarealsrp" }
        }
    }
    
    local serverStats = {
        totalPlayers = 0,
        activeEvents = 0,
        uptime = 0
    }
    
    local function updateServerStats()
        serverStats.totalPlayers = #getElementsByType("player")
        serverStats.uptime = serverStats.uptime + 1
    end
    
    local function getRichPresenceData(player)
        local data = {}
        for key, value in pairs(application) do
            data[key] = value
        end
        data.nivel = 1
        data.staffRole = getStaffRole(player)
        local playersRes = getResourceFromName("players")
        if playersRes and getResourceState(playersRes) == "running" and exports.players:isLoggedIn(player) then
            local characterID = exports.players:getCharacterID(player)
            if characterID and characterID > 0 then
                local gm = getResourceFromName("GMCore")
                if gm and getResourceState(gm) == "running" then
                    local ok, nivel = pcall(function()
                        return exports.GMCore:getNivel(characterID, false)
                    end)
                    if ok and nivel and nivel > 0 then
                        data.nivel = nivel
                    end
                end
            end
        end
        return data
    end
    
    setTimer(updateServerStats, 60000, 0)
    
    addEventHandler("onPlayerResourceStart", root, function(theResource)
        if theResource == resource then
            triggerClientEvent(source, "addPlayerRichPresence", source, getRichPresenceData(source))
        end
    end)
    
addEventHandler("onPlayerJoin", root, function()
    local plr = source
    setTimer(function()
        if isElement(plr) then
            triggerClientEvent(plr, "addPlayerRichPresence", plr, getRichPresenceData(plr))
        end
    end, 2000, 1)
end)

    addEventHandler("onCharacterLogin", root, function()
        local plr = source
        if isElement(plr) then
            triggerClientEvent(plr, "addPlayerRichPresence", plr, getRichPresenceData(plr))
        end
    end)

    addEventHandler("onPlayerLogin", root, function()
        local plr = source
        if isElement(plr) then
            triggerClientEvent(plr, "addPlayerRichPresence", plr, getRichPresenceData(plr))
        end
    end)

end