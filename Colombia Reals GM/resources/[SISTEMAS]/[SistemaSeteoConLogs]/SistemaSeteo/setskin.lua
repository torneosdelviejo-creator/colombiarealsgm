local iconSV = config.iconImg
local CommandSkins = config.comandoSkins
local CommandWeapons = config.comandoWeapon
local balasMaxima = config.balaMax
local comandoMoney = config.comandoMoney
local moneyMaximo = config.dineroMax
local cupulaGroups = config.cupulaGroups or { "Desarrollador", "Administrador" }

local function jsonEscape(str)
	str = tostring(str or "")
	str = str:gsub("\\", "\\\\")
	str = str:gsub('"', '\\"')
	str = str:gsub("\r", "\\r")
	str = str:gsub("\n", "\\n")
	str = str:gsub("👤", "")
	str = str:gsub("📩", "")
	str = str:gsub("[\194-\244][\128-\191]+", "")
	return str
end

-- Mismo metodo que logs_npc: fetchRemote directo (discordapp.com), sin resource discord_webhooks
local function sendSeteoLog(webhookKey, payload, player)
	if type(payload) ~= "table" then
		return false
	end

	local hooks = config.webhooks or {}
	local url = hooks[webhookKey]
	if type(url) ~= "string" or url == "" then
		outputDebugString("[SistemaSeteo] Webhook no configurado: " .. tostring(webhookKey), 1)
		if isElement(player) then
			outputChatBox("Error Discord: webhook '" .. tostring(webhookKey) .. "' no configurado.", player, 255, 80, 80)
		end
		return false
	end

	-- Preferir discordapp.com (como logs_npc); en algunos VPS discord.com falla
	url = url:gsub("https://discord.com/", "https://discordapp.com/")

	local title = jsonEscape(payload.title or "Log")
	local description = jsonEscape(payload.description or "")
	local footer = jsonEscape((payload.footer and payload.footer.text) or "Colombia Reals RP")
	local color = tonumber(payload.color) or 65280
	local logo = jsonEscape((payload.thumbnail and payload.thumbnail.url) or config.iconImg or "")
	local botName = jsonEscape(config.webhookName or "Logs Seteo")

	local thumbJson = ""
	if logo ~= "" then
		thumbJson = string.format('"thumbnail":{"url":"%s"},', logo)
	end

	local jsonData = string.format([[{
		"username": "%s",
		"embeds": [{
			"title": "%s",
			%s
			"description": "%s",
			"color": %d,
			"footer": {"text": "%s"}
		}]
	}]], botName, title, thumbJson, description, color, footer)

	local sent = fetchRemote(url, {
		method = "POST",
		headers = { ["Content-Type"] = "application/json" },
		postData = jsonData
	}, function(_, errno)
		if type(errno) == "number" and errno ~= 0 then
			outputDebugString("[SistemaSeteo] fetchRemote errno=" .. tostring(errno) .. " key=" .. tostring(webhookKey), 1)
		else
			outputDebugString("[SistemaSeteo] Discord OK key=" .. tostring(webhookKey), 3)
		end
	end)

	if not sent then
		outputDebugString("[SistemaSeteo] fetchRemote no pudo iniciar (" .. tostring(webhookKey) .. ")", 1)
		if isElement(player) then
			outputChatBox("Error Discord: fetchRemote fallo al iniciar.", player, 255, 80, 80)
		end
		return false
	end

	return true
end

function esAdminACL(player)
    local account = getPlayerAccount(player)
    if not account or isGuestAccount(account) then return false end
    local accName = getAccountName(account)

    for _, grupo in ipairs(cupulaGroups) do
        local aclGroup = aclGetGroup(grupo)
        if aclGroup and isObjectInACLGroup("user." .. accName, aclGroup) then
            return true
        end
    end
    return false
end

local function esCupulaACL(player)
    return esAdminACL(player)
end

addCommandHandler(CommandSkins, function(player, commandName, otherPlayer, skin)
    if not esAdminACL(player) then return end
    skin = tonumber(skin)
    if otherPlayer and skin then
        local other, name = exports.players:getFromName(player, otherPlayer)
        if other then
            local oldSkin = getElementModel(other)
            local characterID = exports.players:getCharacterID(other)
            if oldSkin == skin then
                outputChatBox(name .. " ya usa esta skin.", player, 255, 255, 0)
            elseif characterID and setElementModel(other, skin) then
                if exports.sql:query_free("UPDATE characters SET skin = " .. skin .. " WHERE characterID = " .. characterID) then
                    outputChatBox("Cambiada la skin de " .. name .. " a " .. skin, player, 0, 255, 153)
                    exports.players:updateCharacters(other)
                    local playerName = getPlayerName(player)
                    local accountName = exports.players:getUserName(player)
                    sendSeteoLog("seteo_skins", {
                        title = "Logs Skines",
                        thumbnail = { url = iconSV },
                        description = "Un staff cambió una skin.\n" ..
                        "\n👤 **Jugador(a):** " .. playerName .. " (" .. accountName .. ")\n" ..
                        "📩 `Se cambió la skin de` " .. name .. " `a la skin número` " .. skin,
                        color = 65280,
                        footer = { text = "Logs Skines Colombia Reals RP" },
                        timestamp = "now"
                    }, player)
                else
                    outputChatBox("Fallo al guardar la skin en la base de datos.", player, 255, 0, 0)
                    setElementModel(other, oldSkin)
                end
            else
                outputChatBox("La skin " .. skin .. " es invalida.", player, 255, 0, 0)
            end
        end
    else
        outputChatBox("Syntax: /" .. commandName .. " [player] [skin]", player, 255, 255, 255)
    end
end)

function darArma(thePlayer, commandName, otro, weaponID, ammo)
    if not esCupulaACL(thePlayer) then return end
    local other = exports.players:getFromName(thePlayer, otro)
    weaponID = tonumber(weaponID)
    ammo = tonumber(ammo)
    if not other or not weaponID or not ammo then
        outputChatBox("/" .. commandName .. " [id jugador] [id arma] [munición]", thePlayer, 255, 255, 255)
        return
    end

    if ammo > balasMaxima then
        outputChatBox("La cantidad de munición no puede ser mayor a " .. balasMaxima, thePlayer, 255, 0, 0)
        ammo = balasMaxima
    end

    giveWeapon(other, weaponID, ammo, true)

    local playerName = getPlayerName(thePlayer)
    local accountName = exports.players:getUserName(thePlayer)
    sendSeteoLog("seteo_weapons", {
        title = "Logs Armas",
        thumbnail = { url = iconSV },
        description = "Un staff seteo un arma.\n" ..
        "\n👤 **Jugador(a):** " .. playerName .. " (" .. accountName .. ")\n" ..
        "📩 `Seteo un arma tipo` " .. weaponID .. " `a` " .. getPlayerName(other):gsub("_", " ") .. " `con` " .. ammo .. " `balas.`",
        color = 65280,
        footer = { text = "Logs Armas Colombia Reals RP" },
        timestamp = "now"
    }, thePlayer)

    local logMsg = getPlayerName(thePlayer):gsub("_", " ") .. " se ha seteado un arma ID " .. tostring(weaponID) .. " con " .. tostring(ammo) .. " balas"
    local function tryAddLog(cat, msg)
        -- Comprobar resource running ANTES de tocar exports (MTA imprime ERROR si no corre)
        local providers = {"GMCore"}
        for _, name in ipairs(providers) do
            local res = getResourceFromName(name)
            if res and getResourceState(res) == "running" then
                local okCall, err = pcall(function()
                    return exports[name]:addLogMessage(cat, msg)
                end)
                if okCall then
                    return true
                end
                outputDebugString("[setskin] " .. tostring(name) .. ":addLogMessage error: " .. tostring(err), 2)
            end
        end
        return false
    end

    if not tryAddLog("setweapon", logMsg) then
        outputDebugString("[setskin] Failed to record log: " .. logMsg, 2)
    end
end
addCommandHandler(CommandWeapons, darArma)

function giveMoney(player, command, otherP, cantidad)
    if not esAdminACL(player) then return end
    if otherP and cantidad then
        local other, name = exports.players:getFromName(player, otherP)
        cantidad = tonumber(cantidad)
        if other then
            if cantidad < moneyMaximo + 1 then
                exports.players:giveMoney(other, cantidad)
                outputChatBox("Le has giveado $" .. cantidad .. " a " .. string.gsub(getPlayerName(other), "_", " "), player, 0, 255, 0)
                outputChatBox("El administrador " .. string.gsub(getPlayerName(player), "_", " ") .. " te giveó $" .. cantidad, other, 0, 170, 0)
            else
                cantidad = moneyMaximo
                outputChatBox("La cantidad de dinero no puede ser mayor a $" .. moneyMaximo, player, 255, 0, 0)
            end
            local playerName = getPlayerName(player)
            local accountName = exports.players:getUserName(player)
            sendSeteoLog("seteo_money", {
                title = "Logs Dinero",
                thumbnail = { url = iconSV },
                description = "**Un staff seteó dinero.**\n" ..
                "\n👤 **Jugador(a):** " .. playerName .. " (" .. accountName .. ")\n" ..
                "📩 `Se seteo` **$" .. cantidad .. "** `al jugador` " .. getPlayerName(other):gsub("_", " ") .. " `por el staff` " .. getPlayerName(player):gsub("_", " "),
                color = 65280,
                footer = { text = "Logs Dinero Colombia Reals RP" },
                timestamp = "now"
            }, player)
        end
    else
        outputChatBox("SYNTAX: /" .. command .. " [Jugador] [Cantidad]", player, 255, 255, 255)
    end
end
addCommandHandler(comandoMoney, giveMoney)
