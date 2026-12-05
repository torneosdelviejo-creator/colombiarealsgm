local system, others, geral = getSettings();
local functions = {};
local settings = {};

----          ---- ----          ---- ----          ----
---- Backend  ---- ---- Backend (MySQL/phone_html) ----
----          ---- ----          ---- ----          ----

----          ---- ----          ---- ----          ----
---- Proteção ---- ---- Proteção ---- ---- Proteção ----
----          ---- ----          ---- ----          ----

functions.isResourceProtected = function()
    -- return isAuthenticad[1];
    return true;
end

----         ---- ----         ---- ----         ----
---- Exports ---- ---- Exports ---- ---- Exports ----
----         ---- ----         ---- ----         ----

function setPlayerPhoneNumber(element, number)
    if (not isElementPlayer(element)) then
        return false;
    end
    if (not number or type(number) ~= "string") then
        print("[Phone System] This phone number is not a string. (param type @"..(type(number))..")");
        return false;
    end
    -- Backend MySQL: el número viene de numeroTelefono (elementData), no se puede cambiar aquí
    if (settings[element]) then
        settings[element]['apps']['settings'].number = number;
    end
    return true;
end

function isPlayerNumberExists(number)
    if (not number or type(number) ~= "string" and type(number) ~= "number") then
        return false;
    end
    return getPhoneByNumber(number) and true or false;
end

function getPlayerFromNumber(number)
    return getPlayerByPhoneNumber(number) or false;
end

function openPhone(element)
    return functions.onManagerPhone(element);
end

----         ---- ----         ---- ----         ----
---- Manager ---- ---- Manager ---- ---- Manager ----
----         ---- ----         ---- ----         ----

functions.isContactExists = function(element, number)
    if (not isElementPlayer(element)) then
        return false;
    end

    if (not number or not type(number) == "string") then
        return false;
    end

    if (not settings[element]) then
        return false;
    end
    
    local exists, yessir = false, "no";
    for k, v in ipairs(settings[element]['apps'].contact) do
        if (v.number == number) then
            exists, yessir = v, "yes";
            break;
        end
    end
    return exists, yessir;
end

functions.createPhoneSettings = function(element)
    -- Backend MySQL: datos se cargan al abrir desde loadPhoneDataFromMySQL
    if (not settings[element]) then
        settings[element] = nil;
    end
    return;
end

local phoneTimer = {};
local playersWithPhoneOpen = {};


function isPhoneOpen(element)
    return playersWithPhoneOpen[element] == true;
end
function closePhone(element)
    if (not isElement(element) or not playersWithPhoneOpen[element]) then
        return false;
    end
    triggerClientEvent(element, "Phone System >> Manager render", resourceRoot, false);
    return true;
end


local function freezePhoneHold(element)
    if (not isElement(element)) then return; end
    if (phoneTimer[element] and isTimer(phoneTimer[element])) then
        killTimer(phoneTimer[element]);
        phoneTimer[element] = false;
    end
    setPedAnimation(element, "ped", "phone_in", -1, false, false, false, true);
    phoneTimer[element] = setTimer(function()
        if (isElement(element)) then
            setPedAnimationProgress(element, "phone_in", 0.82);
            setPedAnimationSpeed(element, "phone_in", 0);
        end
        phoneTimer[element] = false;
    end, 380, 1);
end

functions.onManagerPhone = function(element)
    if (getElementData(element, "muerto") == true) then
        geral.sNotify(element, "No puedes usar el telefono mientras estas inconsciente.", "warning");
        return;
    end

    if (not system['attributes']['open'].getItem(element)) then
        geral.sNotify(element, getSystemLanguage("messages", "main", "you don't have a phone"), "warning");
        return;
    end

    local phoneData = loadPhoneDataFromMySQL(element);
    if (not phoneData) then
        geral.sNotify(element, "Error: No se encontraron datos del teléfono.", "warning");
        return;
    end
    settings[element] = phoneData;

    if (not isTimer(phoneTimer[element])) then
        setPedWeaponSlot(element, 0);
        freezePhoneHold(element);
    end

    playersWithPhoneOpen[element] = true;
    triggerClientEvent(element, "Phone System >> Manager render", resourceRoot, true);
    triggerClientEvent(element, "Phone System >> Manager data", resourceRoot, settings[element]);
    for _, p in ipairs(getElementsByType("player")) do
        triggerClientEvent(p, "Phone System >> Remote phone state", resourceRoot, element, true);
    end
    return;
end

addEvent("Phone System >> Reset phone", true);
addEventHandler("Phone System >> Reset phone", resourceRoot, 
    function(element)
        if (client ~= element) then return; end
        if (not settings[element]) then return; end
        local numero = settings[element]['apps']['settings'].number
        local defaultConfig = {
            ['wallpaper'] = {"01", "01"},
            ['apps'] = {
                ['settings'] = { ['strange'] = true, ['number'] = numero, ['sound'] = true },
                ['bank'] = { view = true, extract = {} },
                ['contact'] = {
                    {icon = "medic", name = getSystemLanguage("panel", "telephone", "medic"), number = "192", deleted = false},
                    {icon = "staff", name = getSystemLanguage("panel", "telephone", "staff"), number = "0", deleted = false},
                    {icon = "mechanic", name = getSystemLanguage("panel", "telephone", "mechanic"), number = "153", deleted = false},
                    {icon = "police", name = getSystemLanguage("panel", "telephone", "police"), number = "190", deleted = false},
                }
            }
        };
        saveWallpapersToMySQL(numero, {"01", "01"});
        geral.sNotify(element, getSystemLanguage("messages", "settings", "reset cell phone"), "success");
        settings[element] = defaultConfig;
        triggerClientEvent(element, "Phone System >> Manager render", resourceRoot, false);
        return;
    end
);

addEvent("Phone System >> Close system", true);
addEventHandler("Phone System >> Close system", resourceRoot, 
    function(element)
        if (client ~= element) then return; end
        if (phoneTimer[element] and isTimer(phoneTimer[element])) then
            killTimer(phoneTimer[element]);
            phoneTimer[element] = false;
        end
        playersWithPhoneOpen[element] = nil;
        for _, p in ipairs(getElementsByType("player")) do
            triggerClientEvent(p, "Phone System >> Remote phone state", resourceRoot, element, false);
        end
        setPedAnimation(element, "ped", "phone_out", 50, false, false, false, false);
        return;
    end
);

addEvent("Phone System >> Camera pose", true);
addEventHandler("Phone System >> Camera pose", root,
    function(pose)
        local element = client;
        if (not isElement(element) or not playersWithPhoneOpen[element]) then return; end
        if (phoneTimer[element] and isTimer(phoneTimer[element])) then
            killTimer(phoneTimer[element]);
            phoneTimer[element] = false;
        end
        if (pose == "selfie") then
            -- Misma mano del celular, brazo extendido frente a la cara
            setPedAnimation(element, "ped", "phone_in", -1, false, false, false, true);
            phoneTimer[element] = setTimer(function()
                if (isElement(element)) then
                    setPedAnimationProgress(element, "phone_in", 1);
                    setPedAnimationSpeed(element, "phone_in", 0);
                end
                phoneTimer[element] = false;
            end, 280, 1);
        else
            freezePhoneHold(element);
        end
    end
);

addEvent("Phone System >> Actualize system", true);
addEventHandler("Phone System >> Actualize system", resourceRoot, 
    function(element, data)
        if (client ~= element) then return; end
        settings[element] = data;
        return;
    end
);

----      ---- ----      ---- ----      ----
---- Bank ---- ---- Bank ---- ---- Bank ----
----      ---- ----      ---- ----      ----

addEvent("Phone System >> Bank >> Transfer", true);
addEventHandler("Phone System >> Bank >> Transfer", resourceRoot,
    function(element, data)
        if (client ~= element) then return; end
        local playerID = getPlayerByID(data.id);
        if (not playerID) then
            geral.sNotify(element, getSystemLanguage("messages", "bank", "player not found"), "warning");
            return;
        end

        if (data.price < system['attributes'].min_transfer) then
            geral.sNotify(element, getSystemLanguage("messages", "bank", "price not entered"), "warning");
            return;
        end
        local maxTransfer = system['attributes'].max_transfer or 1000000000;
        if (data.price > maxTransfer) then
            geral.sNotify(element, getSystemLanguage("messages", "bank", "the value entered is too high"), "warning");
            return;
        end

        if (others.getPlayerBankMoney(element) < data.price) then
            geral.sNotify(element, getSystemLanguage("messages", "bank", "you do not have money"), "warning");
            return;
        end

        -- Límite de transferencias diarias
        local today = string.format("%04d%02d%02d", getRealTime().year + 1900, getRealTime().month + 1, getRealTime().monthday);
        local dailyDate = getElementData(element, "phone:bank:daily_date") or "";
        local dailyCount = tonumber(getElementData(element, "phone:bank:daily_count")) or 0;
        if (dailyDate ~= today) then
            dailyDate = today;
            dailyCount = 0;
        end
        if (dailyCount >= (system['attributes'].max_daily_transfers or 10)) then
            geral.sNotify(element, getSystemLanguage("messages", "bank", "max daily transfers reached"), "warning");
            return;
        end

        if (element == playerID) then
            return;
        end

        -- 1. Primero descontar del emisor
        if (not others.takePlayerBankMoney(element, data.price)) then
            geral.sNotify(element, "Error al procesar la transferencia. Intenta de nuevo.", "warning");
            return;
        end
        -- 2. Añadir al destinatario; si falla, devolver al emisor
        if (not others.givePlayerBankMoney(playerID, data.price)) then
            others.givePlayerBankMoney(element, data.price); -- Reembolso
            geral.sNotify(element, "Error al enviar el dinero. Se ha reembolsado.", "warning");
            return;
        end

        createDiscordLogs(
            getSystemLanguage("discord", "bank", "title"),
            getSystemLanguage("discord", "bank", "description"),
            {
                {name = "", value = "", inline = false},
                {
                    name = getSystemLanguage("discord", "bank", "sent by"),
                    value = getAccountName(getPlayerAccount(element)).." ("..(others.getPlayerID(element))..")",
                    inline = false
                },
                {name = "", value = "", inline = false},
                {
                    name = getSystemLanguage("discord", "bank", "received by"),
                    value = getAccountName(getPlayerAccount(playerID)).." ("..(data.id)..")",
                    inline = false
                },
                {name = "", value = "", inline = false},
                {
                    name = getSystemLanguage("discord", "bank", "price"),
                    value = "$ "..(formatNumber(data.price)).." COP",
                    inline = false
                }
            },
            system['attributes']['webhook'].link
        );

        if (not settings[playerID]) then settings[playerID] = loadPhoneDataFromMySQL(playerID) or {['apps'] = {['bank'] = {extract = {}}}}; end
        if (not settings[playerID]['apps']) then settings[playerID]['apps'] = {}; end
        if (not settings[playerID]['apps']['bank']) then settings[playerID]['apps']['bank'] = {extract = {}}; end
        if (not settings[element]) then settings[element] = loadPhoneDataFromMySQL(element) or {['apps'] = {['bank'] = {extract = {}}}}; end
        if (not settings[element]['apps']) then settings[element]['apps'] = {}; end
        if (not settings[element]['apps']['bank']) then settings[element]['apps']['bank'] = {extract = {}}; end
        table.insert(settings[playerID]['apps']['bank'].extract, 1, {name = getPlayerName(element), price = "+$ "..(formatNumber(data.price))});
        table.insert(settings[element]['apps']['bank'].extract, 1, {name = getPlayerName(playerID), price = "-$ "..(formatNumber(data.price))});

        -- Persistir extractos en MySQL
        local senderNum = settings[element] and settings[element]['apps'] and settings[element]['apps']['settings'] and settings[element]['apps']['settings'].number;
        local recipNum = settings[playerID] and settings[playerID]['apps'] and settings[playerID]['apps']['settings'] and settings[playerID]['apps']['settings'].number;
        if (senderNum) then saveBankExtractToMySQL(tonumber(senderNum), settings[element]['apps']['bank'].extract); end
        if (recipNum) then saveBankExtractToMySQL(tonumber(recipNum), settings[playerID]['apps']['bank'].extract); end

        geral.sNotify(element, getSystemLanguage("messages", "bank", "this transfer has been completed"), "success");
        geral.sNotify(playerID, getSystemLanguage("messages", "bank", "you received a transfer"), "info");

        setElementData(element, "phone:bank:daily_date", today);
        setElementData(element, "phone:bank:daily_count", dailyCount + 1);

        triggerClientEvent(element, "Phone System >> Bank >> Confirm transfer", resourceRoot, {nick = getPlayerName(playerID), price = data.price}, settings[element]['apps']['bank'].extract);
        return;
    end
);

----         ---- ----         ---- ----         ----
---- Contact ---- ---- Contact ---- ---- Contact ----
----         ---- ----         ---- ----         ----

addEvent("Phone System >> Contact >> Verify contact", true);
addEventHandler("Phone System >> Contact >> Verify contact", resourceRoot, 
    function(element, action, data, configs)
        if (client ~= element) then return; end

        local exists = false;
        if (action == "add") then
            for k, v in ipairs(configs['apps'].contact) do
                if (data.name == v.name or data.number == v.number) then
                    exists = true;
                    break;
                end
            end

        elseif (action == "edit") then
            for k, v in ipairs(configs['apps'].contact) do
                if (data.name == v.name) then
                    exists = true;
                    break;
                end
            end
        end

        if (exists) then
            geral.sNotify(element, getSystemLanguage("messages", "telephone", "this contact already exists"), "warning");
            return;
        end

        -- Permitir números de servicio (112, 911, 555, etc) o números en tlf_data
        local num = tonumber(data.number)
        local validService = num and (num == 112 or num == 911 or num == 555 or num == 666 or num == 222 or num == 111 or num == 123 or num == 124 or num == 0 or num == 153 or num == 190 or num == 192)
        if (not validService and not isPlayerNumberExists(data.number)) then
            geral.sNotify(element, getSystemLanguage("messages", "telephone", "this phone number does not exist"), "warning");
            return;
        end

        if (settings[element]['apps']['settings'].number == data.number) then
            geral.sNotify(element, getSystemLanguage("messages", "telephone", "this phone number does not exist"), "warning");
            return;
        end

        -- Persistir en MySQL (tlf_contactos) vía adapter
        if (action == "add" and settings[element] and settings[element]['apps'] and settings[element]['apps']['settings']) then
            triggerEvent("DGPhone:addContact", element, settings[element]['apps']['settings'].number, data.name, data.number);
        end
        geral.sNotify(element, getSystemLanguage("messages", "telephone", "you saved this contact"), "success");
        triggerClientEvent(element, "Phone System >> Contact >> Save contact", resourceRoot, action, data);
        return;
    end
);

----      ---- ----      ---- ----      ----
---- Call ---- ---- Call ---- ---- Call ----
----      ---- ----      ---- ----      ----

local serviceBlips = {};

addEvent("Phone System >> Call to service", true);
addEventHandler("Phone System >> Call to service", resourceRoot, 
    function(element, contact, reason)
        if (client ~= element) then return; end

        if (serviceBlips[element] and serviceBlips[element].blip and isElement(serviceBlips[element].blip)) then
            geral.sNotify(element, getSystemLanguage("messages", "telephone", "wait to call again"), "warning");
            return;
        end

        serviceBlips[element] = {blip = {}, timer = {}};
        local service = system['attributes']['calls'][contact.number];
        Async:forEach(getElementsByType("player"),
        function(player) 
                if (isPlayerHavePermission(player, service.permissions)) then 
                    serviceBlips[element].blip = service.createPlayerBlip(element, player); 
                    service.createCall(element, player, reason); 
                end 
            end
        );      

        serviceBlips[element].timer = setTimer(
            function()
                if (serviceBlips[element].blip and isElement(serviceBlips[element].blip)) then
                    destroyElement(serviceBlips[element].blip);
                end

                serviceBlips[element].timer = false; 
                serviceBlips[element].blip = false; 
            end, 
        ((3 * 60) * 1000), 1);
        return;
    end
);

addEvent("Phone System >> Call to player", true);
addEventHandler("Phone System >> Call to player", resourceRoot, 
    function(element, contact)
        if (client ~= element) then return; end
        if (not settings[element] or not settings[element]['apps'] or not settings[element]['apps']['settings']) then return; end
        local callerNumber = tostring(settings[element]['apps']['settings'].number);
        local targetNumber = tostring(contact.number);
        if (callerNumber == targetNumber) then
            geral.sNotify(element, getSystemLanguage("messages", "telephone", "you can't call yourself"), "warning");
            return;
        end
        triggerEvent("DGPhone:makeCall", element, callerNumber, targetNumber);
        return;
    end
);

addEvent("Phone System >> Recuse call", true);
addEventHandler("Phone System >> Recuse call", resourceRoot, 
    function(element, contact)
        if (element ~= client) then return; end
        triggerEvent("DGPhone:rejectCall", element);
        return;
    end
);

addEvent("Phone System >> Hang up call", true);
addEventHandler("Phone System >> Hang up call", resourceRoot, 
    function(element, contact)
        if (element ~= client) then return; end
        triggerEvent("DGPhone:hangupCall", element);
        return;
    end
);

addEvent("Phone System >> Accept call", true);
addEventHandler("Phone System >> Accept call", resourceRoot,
    function(element, contact)
        if (element ~= client) then return; end
        triggerEvent("DGPhone:answerCall", element);
        return;
    end
);

addEvent("Phone System >> Mute call", true);
addEventHandler("Phone System >> Mute call", resourceRoot,
    function(element, muted)
        if (client ~= element) then return; end
        if (getElementData(element, "phone:inCall") ~= true) then return; end
        if (muted) then
            -- nil = broadcast a TODOS (hincha IPB); usar tabla vacía
            setPlayerVoiceBroadcastTo(element, {});
        else
            local partner = getElementData(element, "phone:callPartner");
            if (partner and isElement(partner)) then
                setPlayerVoiceBroadcastTo(element, { partner });
            else
                setPlayerVoiceBroadcastTo(element, {});
            end
            local voiceRes = getResourceFromName("voice");
            if voiceRes and getResourceState(voiceRes) == "running" and exports.voice.refreshPlayerVoiceBroadcast then
                exports.voice:refreshPlayerVoiceBroadcast(element);
            end
        end
    end
);

----               ---- ----               ---- ----               ----
---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
----               ---- ----               ---- ----               ----

local cooldown = {};
local fortunePending = {};

local function isValidFortuneBet(price)
    for _, bet in ipairs(system['attributes']['fortune_tiger'].bets) do
        if (price == bet) then return true; end
    end
    return false;
end

addEvent("Phone System >> Fortune Tiger >> Verify roulette", true);
addEventHandler("Phone System >> Fortune Tiger >> Verify roulette", resourceRoot,
    function(element, price)
        if (element ~= client) then return; end
        price = tonumber(price);
        if (not price or not isValidFortuneBet(price)) then return; end
        if (fortunePending[element] and (getTickCount() - fortunePending[element].tick) < 10000) then return; end
        if (cooldown[element] and isTimer(cooldown[element])) then return; end
        cooldown[element] = setTimer(function() cooldown[element] = false; killTimer(sourceTimer); end, 500, 1);

        if (price > others.getPlayerBankMoney(element)) then
            geral.sNotify(element, getSystemLanguage("messages", "fortune", "you dont have money"), "warning");
            return;
        end

        if (not others.takePlayerBankMoney(element, price)) then
            geral.sNotify(element, getSystemLanguage("messages", "fortune", "you dont have money"), "warning");
            return;
        end
        fortunePending[element] = {price = price, tick = getTickCount()};
        triggerClientEvent(element, "Phone System >> Fortune Tiger >> Start roulette", resourceRoot);
        return;
    end
);

addEvent("Phone System >> Fortune Tiger >> Verify result", true);
addEventHandler("Phone System >> Fortune Tiger >> Verify result", resourceRoot,
    function(element, cache)
        if (element ~= client) then return; end
        local pending = fortunePending[element];
        if (not pending) then return; end
        fortunePending[element] = nil;
        local bet = pending.price;
        if (type(cache) ~= "table") then return; end
        for i = 1, 3 do
            local column = cache[i];
            if (type(column) ~= "table") then return; end
            for j = 1, 3 do
                if (type(column[j]) ~= "table" or not system['attributes']['fortune_tiger']['multiplier'][column[j].name]) then return; end
            end
        end

        local multiply = 0;
        local column01, column02, column03 = cache[1], cache[2], cache[3];

        -- Horizontais
        if (column01[1].name == column02[1].name and column02[1].name == column03[1].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[1].name] + multiply); end
        if (column01[2].name == column02[2].name and column02[2].name == column03[2].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[2].name] + multiply); end
        if (column01[3].name == column02[3].name and column02[3].name == column03[3].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[3].name] + multiply); end
        if (column01[1].name == "wild" and column02[1].name == column03[1].name or column02[1].name == "wild" and column01[1].name == column03[1].name or column03[1].name == "wild" and column02[1].name == column01[1].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[1].name == "wild" and column02[1].name or column01[1].name] + multiply); end
        if (column01[2].name == "wild" and column02[2].name == column03[2].name or column02[2].name == "wild" and column01[2].name == column03[2].name or column03[2].name == "wild" and column02[2].name == column01[2].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[2].name == "wild" and column02[2].name or column01[2].name] + multiply); end
        if (column01[3].name == "wild" and column02[3].name == column03[3].name or column02[3].name == "wild" and column01[3].name == column03[3].name or column03[3].name == "wild" and column02[3].name == column01[3].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[3].name == "wild" and column02[3].name or column01[3].name] + multiply); end

        -- Quinas
        if (column01[1].name == column02[2].name and column02[2].name == column03[3].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[1].name] + multiply); end
        if (column01[3].name == column02[2].name and column02[2].name == column03[1].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[3].name] + multiply); end
        if (column01[1].name == "wild" and column02[2].name == column03[3].name or column02[2].name == "wild" and column01[1].name == column03[3].name or column03[3].name == "wild" and column02[2].name == column01[1].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[1].name == "wild" and column02[2].name or column01[1].name] + multiply); end
        if (column01[3].name == "wild" and column02[2].name == column03[1].name or column02[2].name == "wild" and column01[3].name == column03[1].name or column03[1].name == "wild" and column02[2].name == column01[3].name) then multiply = (system['attributes']['fortune_tiger']['multiplier'][column01[3].name == "wild" and column02[2].name or column01[3].name] + multiply); end

        -- Proteção de multiplicação
        if (multiply == 0) then return; end
        if (multiply >= system['attributes']['fortune_tiger'].max_multiply) then multiply = system['attributes']['fortune_tiger'].max_multiply; end

        -- Entregando prêmio
        local reward = (bet * multiply);
        triggerClientEvent(element, "Phone System >> Fortune Tiger >> Send result", resourceRoot, {multiply = multiply, reward = reward});
        others.givePlayerBankMoney(element, reward);
        return;
    end
);

----        ---- ----        ---- ----        ----
---- Outros ---- ---- Outros ---- ---- Outros ----
----        ---- ----        ---- ----        ----

local function onOpenKeyPress(player)
    if (getElementData(player, "muerto") == true) then
        return;
    end

    if (system['attributes']['open'].key == ",") then
        triggerEvent("phone:abrirDesdeTecla", player);
    else
        functions.onManagerPhone(player);
    end
end

addEventHandler("onPlayerLogin", root, 
    function()
        if (system['attributes']['open'].key ~= ",") then
            bindKey(source, system['attributes']['open'].key, "down", onOpenKeyPress);
        end
        functions.createPhoneSettings(source);
    end
);

addEvent("Phone System >> Open from item", true);
addEventHandler("Phone System >> Open from item", resourceRoot,
    function()
        if (client and isElement(client)) then
            functions.onManagerPhone(client);
        end
    end
);

-- Evento directo desde items/servidor: evita depender del cliente
addEvent("phone:openForPlayer", true);
addEventHandler("phone:openForPlayer", root,
    function(player)
        if (player and isElement(player) and getElementType(player) == "player") then
            functions.onManagerPhone(player);
        end
    end
);

addEvent("Phone System >> Request remote sync", true);
addEventHandler("Phone System >> Request remote sync", resourceRoot,
    function()
        for player, _ in pairs(playersWithPhoneOpen) do
            if (isElement(player) and player ~= client) then
                triggerClientEvent(client, "Phone System >> Remote phone state", resourceRoot, player, true);
            end
        end
    end
);

addEvent("Phone System >> Stop system", true);
addEventHandler("Phone System >> Stop system", resourceRoot,
    function(element, data)
        if (client ~= element) then return; end
        if (data and data['apps'] and data['apps']['settings'] and data['wallpaper']) then
            settings[element] = data;
            local numero = data['apps']['settings'].number
            if (numero) then saveWallpapersToMySQL(numero, data['wallpaper']); end
        end
    end
);

addEventHandler("onPlayerQuit", root, 
    function()
        playersWithPhoneOpen[source] = nil;
        fortunePending[source] = nil;
        if (settings[source] and settings[source]['apps'] and settings[source]['apps']['settings']) then
            local numero = settings[source]['apps']['settings'].number
            if (numero and settings[source]['wallpaper']) then
                saveWallpapersToMySQL(numero, settings[source]['wallpaper']);
            end
        end
        settings[source] = nil;
        if (phoneTimer[source] and isTimer(phoneTimer[source])) then
            killTimer(phoneTimer[source]);
            phoneTimer[source] = false;
        end
        if (serviceBlips[source] and serviceBlips[source].blip and isElement(serviceBlips[source].blip)) then
            destroyElement(serviceBlips[source].blip);
            killTimer(serviceBlips[source].timer); 
        end
    end
);

function resourceStart()
    Async:forEach(getElementsByType("player"),
        function(player)
            if (not isGuestAccount(getPlayerAccount(player))) then
                if (system['attributes']['open'].key ~= ",") then
                    bindKey(player, system['attributes']['open'].key, "down", onOpenKeyPress);
                end
                functions.createPhoneSettings(player);
            end
        end
    );
end
addEventHandler("onResourceStart", resourceRoot, resourceStart);