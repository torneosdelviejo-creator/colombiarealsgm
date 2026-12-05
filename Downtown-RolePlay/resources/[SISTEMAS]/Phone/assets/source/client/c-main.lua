local resource = {};
local functions = {};

---- Modelo físico del celular en mano (bone attach) ----
local CELLPHONE_MODEL_ID = 3300;
local phoneObject = nil;
local remotePhoneObjects = {};
local phoneOffsetDefault = { x = 0.0, y = -0.02, z = 0.0, rx = -10, ry = -90, rz = -13 };
local phoneOffsetSelfie = { x = 0.04, y = 0.13, z = 0.20, rx = -58, ry = -88, rz = 14 };
local phoneOffset = { x = 0.0, y = -0.02, z = 0.0, rx = -10, ry = -90, rz = -13 };

local function applyPhoneAttach()
    if (not phoneObject or not isElement(phoneObject)) then return; end
    if (exports.bone_attach and exports.bone_attach.detachElementFromBone) then
        pcall(function() exports.bone_attach:detachElementFromBone(phoneObject); end);
    end
    if (exports.bone_attach and exports.bone_attach.attachElementToBone) then
        local o = phoneOffset;
        exports.bone_attach:attachElementToBone(phoneObject, localPlayer, 12, o.x, o.y, o.z, o.rx, o.ry, o.rz);
    end
end

function setPhoneHandPose(pose)
    local src = (pose == "selfie") and phoneOffsetSelfie or phoneOffsetDefault;
    phoneOffset.x, phoneOffset.y, phoneOffset.z = src.x, src.y, src.z;
    phoneOffset.rx, phoneOffset.ry, phoneOffset.rz = src.rx, src.ry, src.rz;
    applyPhoneAttach();
end

addEventHandler("onClientResourceStart", resourceRoot,
    function()
        -- No ocultar el radar aquí: interfiere con sistema-radar/maximap y rompe el minimapa al abrir el móvil.

        local txd = engineLoadTXD("assets/archives/modelPhone/cellphone.txd");
        if (txd) then
            engineImportTXD(txd, CELLPHONE_MODEL_ID);
        end

        local dff = engineLoadDFF("assets/archives/modelPhone/cellphone.dff", CELLPHONE_MODEL_ID);
        if (dff) then
            engineReplaceModel(dff, CELLPHONE_MODEL_ID);
        end
        triggerServerEvent("Phone System >> Request remote sync", resourceRoot);
    end
);

addEvent("Phone System >> Remote phone state", true);
addEventHandler("Phone System >> Remote phone state", root,
    function(player, isOpen)
        if (player == localPlayer) then return; end
        if (remotePhoneObjects[player]) then
            if (isElement(remotePhoneObjects[player])) then destroyElement(remotePhoneObjects[player]); end
            remotePhoneObjects[player] = nil;
        end
        if (isOpen and isElement(player)) then
            local o = phoneOffset;
            local obj = createObject(CELLPHONE_MODEL_ID, 0, 0, 0);
            setElementCollisionsEnabled(obj, false);
            setElementDimension(obj, getElementDimension(player));
            setElementInterior(obj, getElementInterior(player));
            if (exports.bone_attach and exports.bone_attach.attachElementToBone) then
                exports.bone_attach:attachElementToBone(obj, player, 12, o.x, o.y, o.z, o.rx, o.ry, o.rz);
            end
            remotePhoneObjects[player] = obj;
        end
    end
);

addEventHandler("onClientPlayerQuit", root,
    function()
        if (remotePhoneObjects[source]) then
            if (isElement(remotePhoneObjects[source])) then destroyElement(remotePhoneObjects[source]); end
            remotePhoneObjects[source] = nil;
        end
    end
);

setTimer(function()
    -- Sincronizar teléfono local (entrar/salir de interior)
    if (phoneObject and isElement(phoneObject)) then
        setElementDimension(phoneObject, getElementDimension(localPlayer));
        setElementInterior(phoneObject, getElementInterior(localPlayer));
    end
    -- Sincronizar teléfonos remotos
    for player, obj in pairs(remotePhoneObjects) do
        if (isElement(player) and isElement(obj)) then
            setElementDimension(obj, getElementDimension(player));
            setElementInterior(obj, getElementInterior(player));
        end
    end
end, 500, 0);

local function attachPhoneToHand()
    if (phoneObject and isElement(phoneObject)) then
        applyPhoneAttach();
        return;
    end
    phoneObject = createObject(CELLPHONE_MODEL_ID, 0, 0, 0);
    setElementCollisionsEnabled(phoneObject, false);
    setElementDimension(phoneObject, getElementDimension(localPlayer));
    setElementInterior(phoneObject, getElementInterior(localPlayer));
    applyPhoneAttach();
end

local function detachPhoneFromHand()
    if (phoneObject and isElement(phoneObject)) then
        if (exports.bone_attach and exports.bone_attach.detachElementFromBone) then
            pcall(function() exports.bone_attach:detachElementFromBone(phoneObject); end);
        end
        destroyElement(phoneObject);
        phoneObject = nil;
    end
end

function isPhoneOpen()
    return resource and resource.state == true;
end

local system, others, geral = getSettings();
local interpolateBetween, getRealTime, getCursorPosition, getTickCount, tocolor, formatNumber, unpack, round, fadeButton, getSystemLanguage, min, max = interpolateBetween, getRealTime, getCursorPosition, getTickCount, tocolor, formatNumber, unpack, math.round, fadeButton, getSystemLanguage, math.min, math.max;

----                    ---- ----                    ---- ----                    ----
---- Cálculos do Render ---- ---- Cálculos do Render ---- ---- Cálculos do Render ----
----                    ---- ----                    ---- ----                    ----

local screenW, screenH = guiGetScreenSize();
-- Escala unificada (base 1920x1080) + tamaño de phone un poco menor
local screenScale = min(max(min(screenW / 1920, screenH / 1080), 0.55), 1.25);
local PHONE_SIZE = 0.80;
local PHONE_GAP_SPEEDO = 1; -- separación respecto al bloque Kilometraje

local parentW, parentH = (325 * screenScale * PHONE_SIZE), (575 * screenScale * PHONE_SIZE);
local parentX, parentY = 0, 0;

local function refreshPhoneLayout()
    screenW, screenH = guiGetScreenSize();
    screenScale = min(max(min(screenW / 1920, screenH / 1080), 0.55), 1.25);
    parentW = (325 * screenScale * PHONE_SIZE);
    parentH = (575 * screenScale * PHONE_SIZE);

    local gap = PHONE_GAP_SPEEDO * (screenH / 1080);
    local targetX, targetY;

    local hudRes = getResourceFromName("crp_hud_pro");
    if (hudRes and getResourceState(hudRes) == "running") then
        local ok, x, y = pcall(function()
            return exports.crp_hud_pro:getVelocimetroPhoneSlot(parentW, parentH, gap);
        end);
        if (ok and type(x) == "number" and type(y) == "number") then
            targetX, targetY = x, y;
        end
    end

    local cameraLive = (resource.window == "[home] camera" or resource.window == "[load] camera")
        or (PhoneMedia and PhoneMedia.isLiveView and PhoneMedia.isLiveView());
    if (cameraLive) then
        targetX = math.floor((screenW - parentW) * 0.5);
        targetY = math.floor(screenH - parentH - (18 * (screenH / 1080)));
    elseif (not targetX) then
        -- Fallback: a pie = derecha; en vehículo = izquierda del bloque speedo
        local marginR = 16 * (screenH / 1080);
        local marginB = math.max(2, 10 * (screenH / 1080) * 0.35);
        local inVeh = isPedInVehicle(localPlayer);
        local rightEdge;
        if (inVeh) then
            local uni = min(screenW / 1920, screenH / 1080) * 0.72;
            uni = max(0.48, min(1.05, uni));
            local designW = (1911 - 1500) * uni;
            rightEdge = screenW - marginR - designW;
        else
            rightEdge = screenW - marginR;
        end
        targetX = max(8, rightEdge - gap - parentW);
        targetY = max(8, screenH - marginB - parentH);
    end

    parentY = targetY;
    return targetX, targetY;
end

-- Layout inicial
do
    local tx, ty = refreshPhoneLayout();
    parentX, parentY = tx, ty;
end

--- Rectángulo en pantalla del Phone (para anclar UI vecina, p.ej. radio /frecuencia).
--- Devuelve x, y, w, h o nil si está cerrado.
function getPhoneScreenRect()
    if not isPhoneOpen() then
        return nil;
    end
    return parentX, parentY, parentW, parentH;
end

----                         ---- ----                         ---- ----                         ----
---- Funções Úteis do Render ---- ---- Funções Úteis do Render ---- ---- Funções Úteis do Render ----
----                         ---- ----                         ---- ----                         ----

functions.isCursorOnElement = function(x, y, width, height)
    x, y, width, height = functions.respX(x), functions.respY(y), functions.respC(width), functions.respC(height);
    if (not isCursorShowing()) then
        return false;
    end

    local cX, cY = getCursorPosition();
    local cX, cY = (cX * screenW), (cY * screenH);
    local cursorX, cursorY = cX, cY;
    return (
        (cX >= x and cX <= x + width) and 
        (cY >= y and cY <= y + height)
    );
end

functions.checkerButtons = function()
    resource.activeButton = false;
    for k, v in pairs(resource.buttons) do
        if (functions.isCursorOnElement(v[1], v[2], v[3], v[4])) then
            resource.activeButton = k;
            break
        end
    end
end

functions.isEditBoxActive = function()
    if (DarkWebUI and DarkWebUI.isEditActive and DarkWebUI.isEditActive()) then
        return true;
    end
    if (not resource['libs'] or not resource['libs'].edits) then
        return false;
    end
    for k = 1, #resource['libs'].edits do
        if (resource['libs']['edits'][k][1]) then
            return true;
        end
    end
    return false;
end

-- Bloquea binds del rol (chat OOC con B, etc.) mientras se escribe en un input del teléfono.
-- Se usa "no_binds" (no "no_binds_when_editing") porque los edit están fuera de pantalla (0x0).
functions.syncPhoneInputMode = function()
    if (functions.isEditBoxActive()) then
        guiSetInputMode("no_binds");
    else
        guiSetInputMode("allow_binds");
    end
end

functions.focusPhoneEdit = function(index, maxLength)
    if (not resource['libs'] or not resource['libs'].edits or not resource['libs']['edits'][index]) then
        return false;
    end
    local edit = resource['libs']['edits'][index];
    if (not edit[2] or not isElement(edit[2])) then
        return false;
    end
    if (maxLength) then
        guiEditSetMaxLength(edit[2], maxLength);
    end
    guiEditSetCaretIndex(edit[2], string.len(guiGetText(edit[2]) or ""));
    guiBringToFront(edit[2]);
    edit[1] = true;
    functions.syncPhoneInputMode();
    return true;
end

functions.blurPhoneEdits = function(...)
    if (not resource['libs'] or not resource['libs'].edits) then
        guiSetInputMode("allow_binds");
        return;
    end
    local indices = {...};
    if (#indices == 0) then
        for i = 1, #resource['libs'].edits do
            resource['libs']['edits'][i][1] = false;
        end
    else
        for _, i in ipairs(indices) do
            if (resource['libs']['edits'][i]) then
                resource['libs']['edits'][i][1] = false;
            end
        end
    end
    functions.syncPhoneInputMode();
end

local _dxDrawImageSection = dxDrawImageSection;
local function dxDrawImageSection(x, y, width, height, u, v, uSize, vSize, image, ...)
    return _dxDrawImageSection(functions.respX(x), functions.respY(y), functions.respC(width), functions.respC(height), 0, 0, uSize, vSize, image, ...);
end

local _dxDrawText = dxDrawText;
local function dxDrawText(text, x, y, width, height, ...)
    return _dxDrawText(text, functions.respX(x), functions.respY(y), (functions.respX(x) + functions.respC(width)), (functions.respY(y) + functions.respC(height)), ...);
end

local _dxDrawRectangle = dxDrawRectangle;
local function dxDrawRectangle(x, y, width, height, ...)
    return _dxDrawRectangle(functions.respX(x), functions.respY(y), functions.respC(width), functions.respC(height), ...);
end

local _dxDrawImage = dxDrawImage;
local function dxDrawImage(x, y, width, height, image, ...)
    return _dxDrawImage(functions.respX(x), functions.respY(y), functions.respC(width), functions.respC(height), image, ...);
end

PhoneUI = {
    drawImage = dxDrawImage,
    drawText = dxDrawText,
    drawRectangle = dxDrawRectangle,
    drawImageSection = function(x, y, width, height, u, v, uSize, vSize, image, ...)
        return _dxDrawImageSection(functions.respX(x), functions.respY(y), functions.respC(width), functions.respC(height), u, v, uSize, vSize, image, ...);
    end,
    respX = function(x) return functions.respX(x) end,
    respY = function(y) return functions.respY(y) end,
    respC = function(c) return functions.respC(c) end,
}

local _dxCreateFont = dxCreateFont;
local function dxCreateFont(file, size)
    -- Escalar con el phone; sin piso alto (antes max(9,...) recortaba nombres al reducir PHONE_SIZE)
    local fontSize = max(6, round(size * screenScale * PHONE_SIZE));
    local customFont = _dxCreateFont(file, fontSize, false, "cleartype");
    if not customFont then
        return "default-bold";
    end
    return customFont;
end

functions.respX = function(x)
    return (parentX + (x * screenScale * PHONE_SIZE));
end

functions.respY = function(y)
    return (parentY + (y * screenScale * PHONE_SIZE));
end

functions.respC = function(scale)
    return (scale * screenScale * PHONE_SIZE);
end

function responsive(respType, coord)
    if (respType == "x") then
        return functions.respX(coord);

    elseif (respType == "y") then
        return functions.respY(coord);

    elseif (respType == "w/h") then
        return functions.respC(coord);
    end
end

----        ---- ----        ---- ----        ----
---- Render ---- ---- Render ---- ---- Render ----
----        ---- ----        ---- ----        ----

local weekday = {
    [0] = getSystemLanguage("panel", "days", "sunday"),
    [1] = getSystemLanguage("panel", "days", "monday"),
    [2] = getSystemLanguage("panel", "days", "tuesday"),
    [3] = getSystemLanguage("panel", "days", "wednesday"),
    [4] = getSystemLanguage("panel", "days", "thursday"),
    [5] = getSystemLanguage("panel", "days", "friday"),
    [6] = getSystemLanguage("panel", "days", "saturday"),
};

-- Nombres de vehículos GTA SA por ID (wiki multitheftauto)
local vehicleModelNames = {
    [400] = "Landstalker", [401] = "Bravura", [402] = "Buffalo", [403] = "Linerunner", [404] = "Perennial", [405] = "Sentinel",
    [406] = "Dumper", [407] = "Fire Truck", [408] = "Trashmaster", [409] = "Stretch", [410] = "Manana", [411] = "Infernus",
    [412] = "Voodoo", [413] = "Pony", [414] = "Mule", [415] = "Cheetah", [416] = "Ambulance", [417] = "Leviathan",
    [418] = "Moonbeam", [419] = "Esperanto", [420] = "Taxi", [421] = "Washington", [422] = "Bobcat", [423] = "Mr. Whoopee",
    [424] = "BF Injection", [425] = "Hunter", [426] = "Premier", [427] = "Enforcer", [428] = "Securicar", [429] = "Banshee",
    [430] = "Predator", [431] = "Bus", [432] = "Rhino", [433] = "Barracks", [434] = "Hotknife", [435] = "Trailer 1", [436] = "Previon",
    [437] = "Coach", [438] = "Cabbie", [439] = "Stallion", [440] = "Rumpo", [441] = "RC Bandit", [442] = "Romero",
    [443] = "Packer", [444] = "Monster", [445] = "Admiral", [446] = "Squalo", [447] = "Seasparrow", [448] = "Pizzaboy",
    [449] = "Tram", [450] = "Trailer 2", [451] = "Turismo", [452] = "Speeder", [453] = "Reefer", [454] = "Tropic",
    [455] = "Flatbed", [456] = "Yankee", [457] = "Caddy", [458] = "Solair", [459] = "Berkley's RC Van", [460] = "Skimmer",
    [461] = "PCJ-600", [462] = "Faggio", [463] = "Freeway", [464] = "RC Baron", [465] = "RC Raider", [466] = "Glendale",
    [467] = "Oceanic", [468] = "Sanchez", [469] = "Sparrow", [470] = "Patriot", [471] = "Quadbike", [472] = "Coastguard",
    [473] = "Dinghy", [474] = "Hermes", [475] = "Sabre", [476] = "Rustler", [477] = "ZR-350", [478] = "Walton", [479] = "Regina",
    [480] = "Comet", [481] = "BMX", [482] = "Burrito", [483] = "Camper", [484] = "Marquis", [485] = "Baggage", [486] = "Dozer",
    [487] = "Maverick", [488] = "News Chopper", [489] = "Rancher", [490] = "FBI Rancher", [491] = "Virgo", [492] = "Greenwood",
    [493] = "Jetmax", [494] = "Hotring Racer", [495] = "Sandking", [496] = "Blista Compact", [497] = "Police Maverick",
    [498] = "Boxville", [499] = "Benson", [500] = "Mesa", [501] = "RC Goblin", [502] = "Hotring Racer 2", [503] = "Hotring Racer 3",
    [504] = "Bloodring Banger", [505] = "Rancher Lure", [506] = "Super GT", [507] = "Elegant", [508] = "Journey", [509] = "Bike",
    [510] = "Mountain Bike", [511] = "Beagle", [512] = "Cropduster", [513] = "Stuntplane", [514] = "Tanker", [515] = "Roadtrain",
    [516] = "Nebula", [517] = "Majestic", [518] = "Buccaneer", [519] = "Shamal", [520] = "Hydra", [521] = "FCR-900", [522] = "NRG-500",
    [523] = "HPV1000", [524] = "Cement Truck", [525] = "Towtruck", [526] = "Fortune", [527] = "Cadrona", [528] = "FBI Truck",
    [529] = "Willard", [530] = "Forklift", [531] = "Tractor", [532] = "Combine Harvester", [533] = "Feltzer", [534] = "Remington",
    [535] = "Slamvan", [536] = "Blade", [537] = "Freight", [538] = "Brown Streak", [539] = "Vortex", [540] = "Vincent",
    [541] = "Bullet", [542] = "Clover", [543] = "Sadler", [544] = "Fire Truck Ladder", [545] = "Hustler", [546] = "Intruder",
    [547] = "Primo", [548] = "Cargobob", [549] = "Tampa", [550] = "Sunrise", [551] = "Merit", [552] = "Utility Van",
    [553] = "Nevada", [554] = "Yosemite", [555] = "Windsor", [556] = "Monster 2", [557] = "Monster 3", [558] = "Uranus",
    [559] = "Jester", [560] = "Sultan", [561] = "Stratum", [562] = "Elegy", [563] = "Raindance", [564] = "RC Tiger", [565] = "Flash",
    [566] = "Tahoma", [567] = "Savanna", [568] = "Bandito", [569] = "Freight Train Flatbed", [570] = "Streak Train Trailer",
    [571] = "Kart", [572] = "Mower", [573] = "Dune", [574] = "Sweeper", [575] = "Broadway", [576] = "Tornado", [577] = "AT-400",
    [578] = "DFT-30", [579] = "Huntley", [580] = "Stafford", [581] = "BF-400", [582] = "Newsvan", [583] = "Tug",
    [584] = "Trailer (Tanker Commando)", [585] = "Emperor", [586] = "Wayfarer", [587] = "Euros", [588] = "Hotdog",
    [589] = "Club", [590] = "Box Freight", [591] = "Trailer 3", [592] = "Andromada", [593] = "Dodo", [594] = "RC Cam",
    [595] = "Launch", [596] = "Police LS", [597] = "Police SF", [598] = "Police LV", [599] = "Police Ranger", [600] = "Picador",
    [601] = "S.W.A.T.", [602] = "Alpha", [603] = "Phoenix", [604] = "Glendale Damaged", [605] = "Sadler Damaged",
};

--- Garaje: nombre legible sin exponer ID de modelo (usa vehicleName del servidor si existe).
local function getGarageVehicleDisplayName(v)
    if not v then
        return "Vehículo"
    end
    if type(v.vehicleName) == "string" and v.vehicleName ~= "" then
        return v.vehicleName
    end
    local modelId = tonumber(v.model or v.modelid or 0) or 0
    if modelId > 0 then
        local n = vehicleModelNames[modelId]
        if type(n) == "string" and n ~= "" then
            return n
        end
        n = getVehicleNameFromModel(modelId)
        if type(n) == "string" and n ~= "" then
            return n
        end
    end
    return "Vehículo"
end

local months = {
    [0] = getSystemLanguage("panel", "months", "january"),
    [1] = getSystemLanguage("panel", "months", "february"),
    [2] = getSystemLanguage("panel", "months", "march"),
    [3] = getSystemLanguage("panel", "months", "april"),
    [4] = getSystemLanguage("panel", "months", "may"),
    [5] = getSystemLanguage("panel", "months", "june"),
    [6] = getSystemLanguage("panel", "months", "july"),
    [7] = getSystemLanguage("panel", "months", "august"),
    [8] = getSystemLanguage("panel", "months", "september"),
    [9] = getSystemLanguage("panel", "months", "october"),
    [10] = getSystemLanguage("panel", "months", "november"),
    [11] = getSystemLanguage("panel", "months", "december"),
};

local realAlpha = 0;
local realDirection = 1;
functions.onPanelRender = function()
    if (PhoneMedia and PhoneMedia.isHidingUI and PhoneMedia.isHidingUI()) then
        return;
    end
    resource.buttons = {};

    local realTime = getRealTime();
    local alpha = interpolateBetween(resource['transition']['alpha'][1], 0, 0, resource['transition']['alpha'][2], 0, 0, ((getTickCount() - resource['transition'].tickCount) / 400), "Linear");

    -- Dock dinámico: a pie pegado a la derecha; en vehículo a la izq. del velocímetro
    local targetX, targetY = refreshPhoneLayout();
    resource['animation']['position'][2] = targetX;
    parentY = targetY;
    local animT = (getTickCount() - resource['animation'].tickCount) / 600;
    if (animT >= 1) then
        parentX = targetX;
    else
        parentX = interpolateBetween(resource['animation']['position'][1], 0, 0, targetX, 0, 0, animT, "InOutBack");
    end

    if (alpha == 0 and resource['transition']['alpha'][2] == 0) then
        if (resource['phone'].sound and isElement(resource['phone'].sound)) then destroyElement(resource['phone'].sound); resource['phone'].sound = false; end
        if (resource['phone'].timer and isTimer(resource['phone'].timer)) then killTimer(resource['phone'].timer); resource['phone'].timer = false; end
        detachPhoneFromHand();
        -- No restaurar HUD default de GTA al cerrar (el custom HUD lo maneja)
        triggerServerEvent("Phone System >> Close system", resourceRoot, localPlayer);
        removeEventHandler("onClientRender", root, functions.onPanelRender);
        removeEventHandler("onClientClick", root, functions.onPlayerClick);
        removeEventHandler("onClientKey", root, functions.onPlayerKey);
        functions.onLoadLibs(false);
        resource.state = false;
        guiSetInputMode("allow_binds");
        return;
    end

    local cameraLive = (resource.window == "[home] camera");
    local modelImg = "assets/archives/imgs/model.png";
    local modelCol = tocolor(255, 255, 255, alpha);
    if (cameraLive) then
        _dxDrawImageSection(functions.respX(0), functions.respY(0), functions.respC(325), functions.respC(96), 0, 0, 325, 96, modelImg, 0, 0, 0, modelCol, true);
        _dxDrawImageSection(functions.respX(0), functions.respY(348), functions.respC(325), functions.respC(227), 0, 348, 325, 227, modelImg, 0, 0, 0, modelCol, true);
        _dxDrawImageSection(functions.respX(0), functions.respY(96), functions.respC(40), functions.respC(252), 0, 96, 40, 252, modelImg, 0, 0, 0, modelCol, true);
        _dxDrawImageSection(functions.respX(286), functions.respY(96), functions.respC(39), functions.respC(252), 286, 96, 39, 252, modelImg, 0, 0, 0, modelCol, true);
    else
        dxDrawImage(0, 0, 325, 575, modelImg, 0, 0, 0, modelCol, true);
    end
    local wpLock = (resource['data'] and resource['data']['wallpaper'] and resource['data']['wallpaper'][1]) or "01"
    local wpHome = (resource['data'] and resource['data']['wallpaper'] and resource['data']['wallpaper'][2]) or "01"
    if (resource.window == "bloqueio") then dxDrawImage(40, 28, 246, 519, "assets/archives/imgs/wallpapers/"..wpLock..".png", 0, 0, 0, tocolor(255, 255, 255, alpha), true) 
    elseif (resource.window == "[load] fortune tiger") then dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/fortune_tiger/loading/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "[home] fortune tiger") then dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/fortune_tiger/home/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "inicio") then dxDrawImage(40, 28, 246, 519, "assets/archives/imgs/wallpapers/"..wpHome..".png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "[load] calculator" or resource.window == "calculator") then dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/calculator/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "[load] bank" or resource.window == "[home] bank" or resource.window == "[extract] bank") then dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/bank/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "[load] garage" or resource.window == "[home] garage") then dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/contact/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "[load] darkweb" or resource.window == "[home] darkweb") then dxDrawImage(40, 28, 246, 519, "assets/archives/imgs/apps/dark/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "[load] camera" or resource.window == "[load] photos" or resource.window == "[home] photos" or resource.window == "[load] instagram" or resource.window == "[home] instagram") then dxDrawRectangle(40, 28, 246, 519, tocolor(0, 0, 0, alpha), true)
    elseif (resource.window == "[load] contact" or resource.window == "[home] contact" or resource.window == "[view] contact") then dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/contact/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "[load] phone" or resource.window == "[home] phone" or resource.window == "[call 01] phone" or resource.window == "[call 02] phone" or resource.window == "[call 03] phone") then dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/phone/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "[load] whatsapp" or resource.window == "[home] whatsapp" or resource.window == "[chat] whatsapp") then dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/whatsapp/wallpaper.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    elseif (resource.window == "ajustes" or resource.window == "[load] ajustes" or resource.window == "[ajustes] wallpaper 01" or resource.window == "[ajustes] wallpaper 02") then dxDrawImage(40, 28, 246, 519, "assets/archives/imgs/apps/settings/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true) end
    dxDrawImage(125, 38, 141, 22, "assets/archives/imgs/status.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

    dxDrawText((realTime.hour < 10 and "0"..(realTime.hour) or realTime.hour)..":"..(realTime.minute < 10 and "0"..(realTime.minute) or realTime.minute), 40, 38, 85, 22, tocolor(242, 242, 242, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)

    if (resource.window == "bloqueio") then
        dxDrawImage(153, 90, 20, 20, "assets/archives/imgs/icons/padlock.png", 0, 0, 0, tocolor(242, 242, 242, alpha), true)
        dxDrawText((weekday[realTime.weekday])..", "..(realTime.monthday).." de "..(months[realTime.month]), 40, 120, 246, 14, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][1], "center", "center", false, false, true, false, false)
        dxDrawText((realTime.hour < 10 and "0"..(realTime.hour) or realTime.hour)..":"..(realTime.minute < 10 and "0"..(realTime.minute) or realTime.minute), 40, 135, 246, 49, tocolor(242, 242, 242, alpha), 1.00, resource['libs']['fonts'][2], "center", "center", false, false, true, false, false)
        
        dxDrawText(getSystemLanguage("panel", "lockscreen", "slide to unlock"), 40, resource['lockscreen'].offSet, 246, 14, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][3], "center", "center", false, false, true, false, false)
        dxDrawImage(98, (resource['lockscreen'].offSet + 27), 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, ((resource['lockscreen'].moving or resource.activeButton == "lockscreen") and fadeButton("lockscreen", 400, 255, 255, 255, alpha, alpha) or fadeButton("lockscreen", 400, 255, 255, 255, (alpha * 0.3), alpha)), true)
        resource['buttons'].lockscreen = {98, (resource['lockscreen'].offSet + 27), 130, 6};

        if (resource['lockscreen'].moving) then 
            local _, cY = getCursorPosition();
            resource['lockscreen'].offSet = (((cY * screenH) - resource['lockscreen'].actual) + 493);

            if (resource['lockscreen'].offSet <= 414) then
                resource['lockscreen'].moving = false; 
                resource.window = "inicio";
                return;

            elseif (resource['lockscreen'].offSet >= 510) then 
                resource['lockscreen'].moving = false; 
                resource['lockscreen'].offSet = 493;
                return;
            end
        end

    elseif (resource.window == "inicio") then
        local location, city = getZoneName(Vector3(getElementPosition(localPlayer))), getZoneName(Vector3(getElementPosition(localPlayer)), true);
        dxDrawImage(55, 90, 216, 90, "assets/archives/imgs/icons/header_home.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

        dxDrawText(location, 63, 137, 88, 13, tocolor(255, 255, 255, (alpha * 0.6)), 1.00, resource['libs']['fonts'][4], "left", "center", true, false, true, false, false)
        dxDrawText(city, 63, 150, 88, 16, tocolor(242, 242, 242, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", true, false, true, false, false)

        dxDrawText((realTime.monthday).." de "..(months[realTime.month]), 168, 110, 103, 13, tocolor(217, 65, 90, alpha), 1.00, resource['libs']['fonts'][6], "center", "center", true, false, true, false, false)
        dxDrawText((realTime.hour < 10 and "0"..(realTime.hour) or realTime.hour)..":"..(realTime.minute < 10 and "0"..(realTime.minute) or realTime.minute), 168, 126, 102, 31, tocolor(242, 242, 242, alpha), 1.00, resource['libs']['fonts'][5], "center", "center", false, false, true, false, false)
    
        dxDrawImage(232, (resource.activeButton == "apps:ajustes" and 194 or 200), 40, 40, "assets/archives/imgs/apps/settings/icon.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "settings"), 212, (resource.activeButton == "apps:ajustes" and 238 or 242), 80, 15, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['apps:ajustes'] = {232, 200, 40, 40};

        dxDrawImage(52, (resource.activeButton == "apps:whatsapp" and 194 or 200), 40, 40, "assets/archives/imgs/apps/whatsapp/icon.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "whatsapp"), 32, (resource.activeButton == "apps:whatsapp" and 238 or 242), 80, 15, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['apps:whatsapp'] = {52, 200, 40, 40};
        
        dxDrawImage(112, (resource.activeButton == "apps:contatos" and 194 or 200), 40, 40, "assets/archives/imgs/apps/contact/icon.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "contacts"), 92, (resource.activeButton == "apps:contatos" and 238 or 242), 80, 15, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['apps:contatos'] = {112, 200, 40, 40};
        
        dxDrawImage(172, (resource.activeButton == "apps:telefone" and 194 or 200), 40, 40, "assets/archives/imgs/apps/phone/icon.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "telephone"), 152, (resource.activeButton == "apps:telefone" and 238 or 242), 80, 15, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['apps:telefone'] = {172, 200, 40, 40};

        dxDrawImage(52, (resource.activeButton == "apps:banco" and 270 or 274), 40, 40, "assets/archives/imgs/apps/bank/icon.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "bank"), 32, (resource.activeButton == "apps:banco" and 312 or 316), 80, 15, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['apps:banco'] = {52, 274, 40, 40};

        dxDrawImage(112, (resource.activeButton == "apps:calculadora" and 270 or 274), 40, 40, "assets/archives/imgs/apps/calculator/icon.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "calculator"), 87, (resource.activeButton == "apps:calculadora" and 312 or 316), 90, 15, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['apps:calculadora'] = {112, 274, 40, 40};

        dxDrawImage(172, (resource.activeButton == "apps:garaje" and 270 or 274), 40, 40, "assets/archives/imgs/apps/garaje/icons/maps.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "garage"), 152, (resource.activeButton == "apps:garaje" and 312 or 316), 80, 15, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['apps:garaje'] = {172, 274, 40, 40};

        dxDrawImage(232, (resource.activeButton == "apps:camera" and 270 or 274), 40, 40, "assets/archives/imgs/apps/icons/camera.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "camera"), 212, (resource.activeButton == "apps:camera" and 312 or 316), 80, 15, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", true, false, true, false, false)
        resource['buttons']['apps:camera'] = {232, 274, 40, 40};

        dxDrawImage(52, (resource.activeButton == "apps:fortune" and 344 or 348), 40, 40, "assets/archives/imgs/apps/fortune_tiger/icon.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "fortune tiger"), 32, (resource.activeButton == "apps:fortune" and 386 or 390), 80, 30, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "top", false, true, true, false, false)
        resource['buttons']['apps:fortune'] = {52, 348, 45, 72};

        dxDrawImage(112, (resource.activeButton == "apps:darkweb" and 344 or 348), 40, 40, "assets/archives/imgs/icons/padlock.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "darkweb"), 92, (resource.activeButton == "apps:darkweb" and 386 or 390), 80, 30, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "top", false, true, true, false, false)
        resource['buttons']['apps:darkweb'] = {112, 348, 45, 72};

        dxDrawImage(172, (resource.activeButton == "apps:galeria" and 344 or 348), 40, 40, "assets/archives/imgs/apps/icons/galeria.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "galery"), 152, (resource.activeButton == "apps:galeria" and 386 or 390), 80, 30, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "top", false, true, true, false, false)
        resource['buttons']['apps:galeria'] = {172, 348, 45, 72};

        dxDrawImage(232, (resource.activeButton == "apps:instagram" and 344 or 348), 40, 40, "assets/archives/imgs/apps/icons/instagram.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "apps", "instagram"), 212, (resource.activeButton == "apps:instagram" and 386 or 390), 80, 30, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][7], "center", "top", false, true, true, false, false)
        resource['buttons']['apps:instagram'] = {232, 348, 45, 72};

    ----             ---- ----             ---- ----             ----
    ---- Aplicativos ---- ---- Aplicativos ---- ---- Aplicativos ----
    ----             ---- ----             ---- ----             ----

    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
    ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----

    elseif (resource.window == "[load] ajustes") then
        if ((getTickCount() - resource.loadings) > 800) then
            resource.window = "ajustes";
            return;
        end

        realAlpha = (realAlpha + realDirection);
        if (realAlpha >= 100) then
            realAlpha = 100;
            realDirection = -1;

        elseif (realAlpha <= 30) then
            realDirection = 1;
            realAlpha = 30;
        end

        dxDrawImage(28, 18, 270, 540, "assets/archives/imgs/apps/settings/loading.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)

    elseif (resource.window == "ajustes") then
        dxDrawImage(28, 18, 270, 540, "assets/archives/imgs/apps/settings/home.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "settings", "title"), 55, 87, 216, 25, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)
        dxDrawText(getSystemLanguage("panel", "settings", "infos"), 55, 306, 216, 25, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)

        dxDrawText(getSystemLanguage("panel", "settings", "wallpaper title"), 110, 133, 140, 14, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][6], "left", "center", false, false, true, false, false)
        dxDrawText(getSystemLanguage("panel", "settings", "wallpaper description"), 110, 148, 150, 14, tocolor(128, 128, 128, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
        dxDrawImage(55, 122, 216, 51, "assets/archives/imgs/apps/settings/hover/01.png", 0, 0, 0, (resource.activeButton == "ajustes:wallpaper" and fadeButton("hover:01", 400, 0, 0, 0, (alpha * 0.35), alpha) or fadeButton("hover:01", 400, 0, 0, 0, 0, alpha)), true)
        resource['buttons']['ajustes:wallpaper'] = {55, 122, 216, 51};

        dxDrawText((resource['data']['apps']['settings'].strange and getSystemLanguage("panel", "settings", "on") or getSystemLanguage("panel", "settings", "off")), 110, 213, 112, 14, tocolor(128, 128, 128, alpha), 1.00, resource['libs']['fonts'][6], "left", "center", true, false, true, false, false)
        dxDrawImage(223, 192, 40, 40, "assets/archives/imgs/apps/settings/check/background.png", 0, 0, 0, (resource['data']['apps']['settings'].strange and tocolor(54, 153, 95, alpha) or tocolor(207, 77, 77, alpha)), true)
        dxDrawText(getSystemLanguage("panel", "settings", "call from strangers"), 110, 197, 112, 14, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][6], "left", "center", true, false, true, false, false)
        dxDrawImage((resource['data']['apps']['settings'].strange and 240 or 226), 202, 19, 19, "assets/archives/imgs/apps/settings/check/circle.png", 0, 0, 0, tocolor(217, 217, 217, alpha), true)
        resource['buttons']['ajustes:strange'] = {226, 202, 33, 19};

        dxDrawText((resource['data']['apps']['settings'].sound and getSystemLanguage("panel", "settings", "on") or getSystemLanguage("panel", "settings", "off")), 110, 264, 112, 14, tocolor(128, 128, 128, alpha), 1.00, resource['libs']['fonts'][6], "left", "center", true, false, true, false, false)
        dxDrawImage(223, 244, 40, 40, "assets/archives/imgs/apps/settings/check/background.png", 0, 0, 0, (resource['data']['apps']['settings'].sound and tocolor(54, 153, 95, alpha) or tocolor(207, 77, 77, alpha)), true)
        dxDrawText(getSystemLanguage("panel", "settings", "call sound"), 110, 248, 112, 14, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][6], "left", "center", true, false, true, false, false)
        dxDrawImage((resource['data']['apps']['settings'].sound and 240 or 226), 254, 19, 19, "assets/archives/imgs/apps/settings/check/circle.png", 0, 0, 0, tocolor(217, 217, 217, alpha), true)
        resource['buttons']['ajustes:sound'] = {226, 254, 33, 19};

        dxDrawText(getSystemLanguage("panel", "settings", "number"), 68, 349, 145, 14, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
        dxDrawText(resource['data']['apps']['settings'].number or "000-000", 88, 367, 125, 14, tocolor(128, 128, 128, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
        dxDrawImage(226, 349, 32, 32, "assets/archives/imgs/apps/settings/hover/02.png", 0, 0, 0, (resource.activeButton == "ajustes:copiar" and fadeButton("hover:02", 400, 0, 0, 0, (alpha * 0.35), alpha) or fadeButton("hover:02", 400, 0, 0, 0, 0, alpha)), true)
        resource['buttons']['ajustes:copiar'] = {226, 349, 32, 32};

        dxDrawText(getSystemLanguage("panel", "settings", "reset"), 68, 403, 203, 35, tocolor(242, 242, 242, alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        dxDrawImage(55, 403, 216, 35, "assets/archives/imgs/apps/settings/hover/03.png", 0, 0, 0, (resource.activeButton == "ajustes:formatar" and fadeButton("hover:03", 400, 0, 0, 0, (alpha * 0.35), alpha) or fadeButton("hover:03", 400, 0, 0, 0, 0, alpha)), true)
        resource['buttons']['ajustes:formatar'] = {55, 403, 216, 35};

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 0, 0, 0, (alpha * 0.5), alpha) or fadeButton("footer", 400, 0, 0, 0, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};

    elseif (resource.window == "[ajustes] wallpaper 01") then
        dxDrawText("< "..(getSystemLanguage("panel", "settings", "back")), 55, 90, 70, 16, (resource.activeButton == "back" and fadeButton("back", 400, 23, 126, 229, alpha, alpha) or fadeButton("back", 400, 23, 126, 229, (alpha * 0.6), alpha)), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        resource['buttons'].back = {55, 90, 70, 16};

        dxDrawText((getSystemLanguage("panel", "settings", "proceed")), 191, 90, 80, 16, (resource.activeButton == "proceed" and fadeButton("proceed", 400, 23, 126, 229, alpha, alpha) or fadeButton("proceed", 400, 23, 126, 229, (alpha * 0.6), alpha)), 1.00, resource['libs']['fonts'][4], "right", "center", false, false, true, false, false)
        resource['buttons'].proceed = {191, 90, 80, 16};

        dxDrawImage(55, 121, 216, 296, (fileExists(system['attributes']['wallpapers'][resource['windowSettings'].index]) and system['attributes']['wallpapers'][resource['windowSettings'].index] or "assets/archives/imgs/wallpapers/01.png"), 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawImage(70, 136, 32, 32, "assets/archives/imgs/apps/settings/selected.png", 0, 0, 0, (resource['windowSettings'].selected == resource['windowSettings'].index and tocolor(23, 126, 229, alpha) or tocolor(242, 242, 242, (alpha * 0.30))), true)
        resource['buttons'].wallpaper = {55, 121, 216, 296};

        dxDrawText((getSystemLanguage("panel", "settings", "previous")), 55, 432, 75, 16, (resource.activeButton == "previous" and fadeButton("previous", 400, 23, 126, 229, alpha, alpha) or fadeButton("previous", 400, 128, 128, 128, alpha, alpha)), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        resource['buttons'].previous = {55, 432, 75, 16};

        dxDrawText((getSystemLanguage("panel", "settings", "next")), 196, 432, 75, 16, (resource.activeButton == "next" and fadeButton("next", 400, 23, 126, 229, alpha, alpha) or fadeButton("next", 400, 128, 128, 128, alpha, alpha)), 1.00, resource['libs']['fonts'][4], "right", "center", false, false, true, false, false)
        resource['buttons'].next = {196, 432, 75, 16};

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 0, 0, 0, (alpha * 0.5), alpha) or fadeButton("footer", 400, 0, 0, 0, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};

    elseif (resource.window == "[ajustes] wallpaper 02") then
        dxDrawImage(28, 18, 270, 540, "assets/archives/imgs/apps/settings/wallpaper.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

        dxDrawText("< "..(getSystemLanguage("panel", "settings", "back")), 55, 90, 70, 16, (resource.activeButton == "back" and fadeButton("back", 400, 23, 126, 229, alpha, alpha) or fadeButton("back", 400, 23, 126, 229, (alpha * 0.6), alpha)), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        resource['buttons'].back = {55, 90, 70, 16};

        dxDrawText((getSystemLanguage("panel", "settings", "apply")), 191, 90, 80, 16, (resource.activeButton == "apply" and fadeButton("apply", 400, 23, 126, 229, alpha, alpha) or fadeButton("apply", 400, 23, 126, 229, (alpha * 0.6), alpha)), 1.00, resource['libs']['fonts'][4], "right", "center", false, false, true, false, false)
        resource['buttons'].apply = {191, 90, 80, 16};

        dxDrawText(getSystemLanguage("panel", "settings", "choose the screen"), 55, 126, 216, 17, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][3 ], "left", "center", false, false, true, false, false)
        dxDrawImage(88, 297, 32, 32, "assets/archives/imgs/apps/settings/selected.png", 0, 0, 0, (resource['windowSettings'].window == 1 and tocolor(23, 126, 229, alpha) or tocolor(242, 242, 242, (alpha * 0.30))), true)
        dxDrawImage(200, 297, 32, 32, "assets/archives/imgs/apps/settings/selected.png", 0, 0, 0, (resource['windowSettings'].window == 2 and tocolor(23, 126, 229, alpha) or tocolor(242, 242, 242, (alpha * 0.30))), true)
        resource['buttons']['window:01'] = {55, 155, 104, 180}; resource['buttons']['window:02'] = {167, 155, 104, 180};

        dxDrawText(getSystemLanguage("panel", "settings", "block"), 55, 345, 104, 30, tocolor(23, 126, 229, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        dxDrawText(getSystemLanguage("panel", "settings", "home"), 167, 345, 104, 30, tocolor(23, 126, 229, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
    ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----

    elseif (resource.window == "[load] calculator") then
        if ((getTickCount() - resource.loadings) > 800) then
            resource.window = "calculator";
            return;
        end

        realAlpha = (realAlpha + realDirection);
        if (realAlpha >= 100) then
            realAlpha = 100;
            realDirection = -1;

        elseif (realAlpha <= 30) then
            realDirection = 1;
            realAlpha = 30;
        end

        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/calculator/loading.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)
        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)

    elseif (resource.window == "calculator") then
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/calculator/home.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText((resource['calculator'].actualValue ~= "" and resource['calculator'].actualValue or ""), 54, 155, 216, 55, tocolor(230, 230, 230, alpha), 1.00, resource['libs']['fonts'][5], "right", "bottom", true, false, true, false, false)

        dxDrawText("AC", 54, 235, 49, 38, tocolor(10, 10, 10, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("C", 110, 235, 49, 38, tocolor(10, 10, 10, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("%", 166, 235, 49, 38, (resource['calculator'].operation == "porcentagem" and tocolor(255, 255, 255, alpha) or tocolor(10, 10, 10, alpha)), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("÷", 222, 235, 49, 38, (resource['calculator'].operation == "divisao" and tocolor(255, 255, 255, alpha) or tocolor(10, 10, 10, alpha)), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        resource['buttons']['symbol:ac'] = {54, 235, 49, 38}; resource['buttons']['symbol:c'] = {110, 235, 49, 38}; resource['buttons']['symbol:%'] = {166, 235, 49, 38}; resource['buttons']['symbol:÷'] = {222, 235, 49, 38};

        dxDrawText("x", 222, 291, 49, 38, (resource['calculator'].operation == "multiplicacao" and tocolor(255, 255, 255, alpha) or tocolor(10, 10, 10, alpha)), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("-", 222, 347, 49, 38, (resource['calculator'].operation == "subtracao" and tocolor(255, 255, 255, alpha) or tocolor(10, 10, 10, alpha)), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("+", 222, 403, 49, 38, (resource['calculator'].operation == "adicao" and tocolor(255, 255, 255, alpha) or tocolor(10, 10, 10, alpha)), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("=", 222, 459, 49, 38, tocolor(10, 10, 10, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText(".", 166, 459, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        resource['buttons']['symbol:-'] = {222, 347, 49, 38}; resource['buttons']['symbol:+'] = {222, 403, 49, 38}; resource['buttons']['symbol:='] = {222, 459, 49, 38}; resource['buttons']['symbol:.'] = {166, 459, 49, 38};
        resource['buttons']['symbol:x'] = {222, 291, 49, 38};

        dxDrawText("9", 166, 291, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("8", 110, 291, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("7", 54, 291, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("6", 166, 347, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("5", 110, 347, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("4", 54, 347, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("3", 166, 403, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("2", 110, 403, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("1", 54, 403, 49, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("0", 54, 459, 105, 38, tocolor(204, 204, 204, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        resource['buttons']['number:07'] = {54, 291, 49, 38}; resource['buttons']['number:08'] = {110, 291, 49, 38}; resource['buttons']['number:09'] = {166, 291, 49, 38};
        resource['buttons']['number:04'] = {54, 347, 49, 38}; resource['buttons']['number:05'] = {110, 347, 49, 38}; resource['buttons']['number:06'] = {166, 347, 49, 38};
        resource['buttons']['number:01'] = {54, 403, 49, 38}; resource['buttons']['number:02'] = {110, 403, 49, 38}; resource['buttons']['number:03'] = {166, 403, 49, 38};
        resource['buttons']['number:00'] = {54, 459, 105, 38};

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 255, 255, 255, (alpha * 0.5), alpha) or fadeButton("footer", 400, 255, 255, 255, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};

    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----
    ---- Banco ---- ---- Banco ---- ---- Banco ----

    elseif (resource.window == "[load] bank") then
        if ((getTickCount() - resource.loadings) > 800) then
            resource.window = "[home] bank";
            return;
        end

        realAlpha = (realAlpha + realDirection);
        if (realAlpha >= 100) then
            realAlpha = 100;
            realDirection = -1;

        elseif (realAlpha <= 30) then
            realDirection = 1;
            realAlpha = 30;
        end

        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/bank/loading.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)
        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)

    elseif (resource.window == "[home] bank") then
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/bank/home.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

        dxDrawText(getSystemLanguage("panel", "bank", "welcome"):gsub("${user}", getPlayerName(localPlayer)), 55, 112, 216, 16, tocolor(242, 242, 242, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
        dxDrawImage(248, 70, 30, 30, "assets/archives/imgs/apps/bank/icons/"..(resource['data']['apps']['bank'].view and "eye01" or "eye02")..".png", 0, 0, 0, (resource.activeButton == "eye" and fadeButton("bank:eye", 400, 255, 255, 255, alpha, alpha) or fadeButton("bank:eye", 400, 242, 242, 242, alpha, alpha)), true)
        resource['buttons'].eye = {248, 70, 30, 30};

        dxDrawText(getSystemLanguage("panel", "bank", "balance"), 55, 158, 210, 16, tocolor(64, 64, 64, alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        dxDrawText("$ "..(resource['data']['apps']['bank'].view and formatNumber(others.getPlayerBankMoney(localPlayer)) or formatNumber(others.getPlayerBankMoney(localPlayer)):gsub(".", "*")), 55, 176, 210, 16, tocolor(40, 40, 40, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)

        dxDrawImage(45, 200, 60, 60, "assets/archives/imgs/apps/bank/buttons/circle01.png", 0, 0, 0, (resource.activeButton == "transfer" and fadeButton("transfer:circle", 400, 60, 60, 60, alpha, alpha) or fadeButton("transfer:circle", 400, 26, 26, 26, alpha, alpha)), true)
        dxDrawImage(45, 200, 60, 60, "assets/archives/imgs/apps/bank/icons/send.png", 0, 0, 0, tocolor(242, 242, 242, alpha), true)
        dxDrawText(getSystemLanguage("panel", "bank", "transfer"), 45, 260, 60, 13, (resource.activeButton == "transfer" and fadeButton("transfer:text", 400, 242, 242, 242, alpha, alpha) or fadeButton("transfer:text", 400, 242, 242, 242, alpha, alpha)), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons'].transfer = {55, 210, 40, 40};

        dxDrawImage(105, 200, 60, 60, "assets/archives/imgs/apps/bank/buttons/circle01.png", 0, 0, 0, (resource.activeButton == "extract" and fadeButton("extract:circle", 400, 60, 60, 60, alpha, alpha) or fadeButton("extract:circle", 400, 26, 26, 26, alpha, alpha)), true)
        dxDrawImage(105, 200, 60, 60, "assets/archives/imgs/apps/bank/icons/papper.png", 0, 0, 0, tocolor(242, 242, 242, alpha), true)
        dxDrawText(getSystemLanguage("panel", "bank", "extract"), 105, 260, 60, 13, (resource.activeButton == "extract" and fadeButton("extract:text", 400, 242, 242, 242, alpha, alpha) or fadeButton("extract:text", 400, 242, 242, 242, alpha, alpha)), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons'].extract = {115, 210, 40, 40};

        dxDrawText(getSystemLanguage("panel", "bank", "last transaction"), 73, 431, 198, 16, tocolor(64, 64, 64, alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)

        if (#resource['data']['apps']['bank'].extract > 0) then
            local extract = resource['data']['apps']['bank'].extract;
            dxDrawImage(40, 447, 246, 55, "assets/archives/imgs/apps/bank/icons/extract.png", 0, 0, 0, tocolor(227, 227, 227, alpha), true)
            dxDrawText(extract[1].name, 65, 457, 133, 35, tocolor(64, 64, 64, alpha), 1.00, resource['libs']['fonts'][6], "left", "center", false, false, true, false, false)
            dxDrawText(extract[1].price, 198, 457, 65, 35, tocolor(130, 10, 209, alpha), 1.00, resource['libs']['fonts'][7], "right", "center", false, false, true, false, false)
        end

        if (resource['bank'].state) then
            local animSub = interpolateBetween(resource['bank']['upper']['position'][1], 0, 0, resource['bank']['upper']['position'][2], 0, 0, ((getTickCount() - resource['bank']['upper'].tickCount) / 400), "Linear");
            if (resource['bank'].window == "home") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/bank/sub-panel/01.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                
                if (animSub == 575) then
                    dxDrawText(getSystemLanguage("panel", "bank", "cancel"), 70, 252, 110, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
                    resource['buttons'].back = {55, 252, 125, 16};
                    
                    dxDrawText(getSystemLanguage("panel", "bank", "what is the value"), 55, 288, 220, 36, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)
                    dxDrawText(getSystemLanguage("panel", "bank", "balance disponible"), 55, 334, 201, 14, tocolor(89, 89, 89, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    dxDrawText("$ "..(formatNumber(others.getPlayerBankMoney(localPlayer))), 55, 350, 201, 17, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)
                    
                    if (resource['libs']['edits'][1][1] and isElement(resource['libs']['edits'][1][2])) then dxDrawText("$ "..(formatNumber(guiGetText(resource['libs']['edits'][1][2])) or "").."|", 55, 397, 185, 19, tocolor(80, 80, 80, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)
                    elseif (#guiGetText(resource['libs']['edits'][1][2]) >= 1) then dxDrawText("$ "..(formatNumber(guiGetText(resource['libs']['edits'][1][2])) or ""), 55, 397, 185, 19, tocolor(80, 80, 80, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)
                    else dxDrawText("$ 0", 55, 397, 185, 19, tocolor(80, 80, 80, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)  end
                    resource['buttons'].price = {55, 393, 216, 29};

                    dxDrawImage(50, 457, 226, 50, "assets/archives/imgs/apps/bank/buttons/button01.png", 0, 0, 0, (resource.activeButton == "next" and fadeButton("next:btn", 400, 60, 60, 60, alpha, alpha) or fadeButton("next:btn", 400, 26, 26, 26, alpha, alpha)), true)
                    dxDrawText(getSystemLanguage("panel", "bank", "next"), 50, 457, 226, 50, (resource.activeButton == "next" and fadeButton("next:txt", 400, 255, 255, 255, alpha, alpha) or fadeButton("next:txt", 400, 242, 242, 242, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "center", "center", false, false, true, false, false)
                    resource['buttons'].next = {50, 457, 226, 50};
                end

            elseif (resource['bank'].window == "id") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/bank/sub-panel/02.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
            
                if (animSub == 575) then
                    dxDrawText(getSystemLanguage("panel", "bank", "back"), 70, 252, 110, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
                    resource['buttons'].back = {55, 252, 125, 16};
                    
                    dxDrawText(getSystemLanguage("panel", "bank", "who is this for"), 55, 288, 220, 36, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)
                    dxDrawText(getSystemLanguage("panel", "bank", "player id"), 55, 332, 201, 30, tocolor(89, 89, 89, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    
                    if (resource['libs']['edits'][2][1] and isElement(resource['libs']['edits'][2][2])) then dxDrawText((guiGetText(resource['libs']['edits'][2][2]) or "").."|", 55, 378, 185, 19, tocolor(80, 80, 80, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)
                    elseif (#guiGetText(resource['libs']['edits'][2][2]) >= 1) then dxDrawText((guiGetText(resource['libs']['edits'][2][2]) or ""), 55, 378, 185, 19, tocolor(80, 80, 80, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)
                    else dxDrawText("ID", 55, 378, 185, 19, tocolor(80, 80, 80, alpha), 1.00, resource['libs']['fonts'][1], "left", "center", false, false, true, false, false)  end
                    resource['buttons'].id = {55, 378, 216, 29};

                    dxDrawImage(50, 438, 226, 50, "assets/archives/imgs/apps/bank/buttons/button01.png", 0, 0, 0, (resource.activeButton == "next" and fadeButton("next:btn", 400, 60, 60, 60, alpha, alpha) or fadeButton("next:btn", 400, 26, 26, 26, alpha, alpha)), true)
                    dxDrawText(getSystemLanguage("panel", "bank", "next"), 50, 438, 226, 50, (resource.activeButton == "next" and fadeButton("next:txt", 400, 255, 255, 255, alpha, alpha) or fadeButton("next:txt", 400, 242, 242, 242, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "center", "center", false, false, true, false, false)
                    resource['buttons'].next = {50, 438, 226, 50};
                end

            elseif (resource['bank'].window == "success") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/bank/sub-panel/03.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

                if (animSub == 575) then
                    -- dxDrawText usa (x, y, width, height) - todo dentro de 325x575
                    dxDrawText(getSystemLanguage("panel", "bank", "transfer success"), 55, 268, 216, 36, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][10], "center", "center", true, true, true, false, false)
                    dxDrawText("$ "..(formatNumber(resource['bank']['data'].price)), 55, 318, 216, 38, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][10], "center", "center", true, true, true, false, false)
                    dxDrawText(getSystemLanguage("panel", "bank", "to user"):gsub("${nick}", resource['bank']['data'].nick), 55, 365, 216, 28, tocolor(89, 89, 89, alpha), 0.95, resource['libs']['fonts'][11], "center", "center", true, true, true, false, false)

                    dxDrawImage(50, 457, 226, 50, "assets/archives/imgs/apps/bank/buttons/button01.png", 0, 0, 0, (resource.activeButton == "next" and fadeButton("next:btn", 400, 60, 60, 60, alpha, alpha) or fadeButton("next:btn", 400, 26, 26, 26, alpha, alpha)), true)
                    dxDrawText(getSystemLanguage("panel", "bank", "back to menu"), 50, 457, 226, 50, (resource.activeButton == "next" and fadeButton("next:txt", 400, 255, 255, 255, alpha, alpha) or fadeButton("next:txt", 400, 242, 242, 242, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "center", "center", true, false, true, false, false)
                    resource['buttons'].next = {50, 457, 226, 50};
                end
            end
        end

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 0, 0, 0, (alpha * 0.5), alpha) or fadeButton("footer", 400, 0, 0, 0, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};

    elseif (resource.window == "[extract] bank") then
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/bank/extract.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText(getSystemLanguage("panel", "bank", "welcome"):gsub("${user}", getPlayerName(localPlayer)), 55, 112, 216, 16, tocolor(242, 242, 242, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)

        dxDrawText(getSystemLanguage("panel", "bank", "extract"), 74, 158, 110, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
        dxDrawText(getSystemLanguage("panel", "bank", "back"), 236, 158, 45, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        resource['buttons'].back = {224, 158, 57, 16};

        for k = 1, 7 do
            local list = resource['data']['apps']['bank']['extract'][k];
            if (list) then
                local posY = 184 + (k - 1) * 51;
                dxDrawImage(49, posY, 45, 45, "assets/archives/imgs/apps/bank/icons/money.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                dxDrawText(list.price, 198, (posY + 5), 75, 35, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][7], "right", "center", false, false, true, false, false)
                dxDrawText(list.name, 95, (posY + 25), 103, 14, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][7], "left", "center", false, false, true, false, false)
                dxDrawText(getSystemLanguage("panel", "bank", "extract transfer"), 95, (posY + 9), 99, 13, tocolor(89, 89, 89, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
            end
        end

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 0, 0, 0, (alpha * 0.5), alpha) or fadeButton("footer", 400, 0, 0, 0, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};
    
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
    
    elseif (resource.window == "[load] phone") then
        if ((getTickCount() - resource.loadings) > 800) then
            resource.window = "[home] phone";
            return;
        end

        realAlpha = (realAlpha + realDirection);
        if (realAlpha >= 100) then
            realAlpha = 100;
            realDirection = -1;

        elseif (realAlpha <= 30) then
            realDirection = 1;
            realAlpha = 30;
        end

        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/phone/loading.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)
        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)
    
    elseif (resource.window == "[home] phone") then
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/phone/home.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

        dxDrawText(resource['phone'].text, 40, 126, 245, 20, tocolor(10, 10, 10, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", true, false, true, false, false)

        dxDrawText("1", 66, 171, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("2", 135, 171, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("3", 204, 171, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("4", 66, 224, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("5", 135, 224, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("6", 204, 224, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("7", 66, 277, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("8", 135, 277, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("9", 204, 277, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        resource['buttons']['number:01'] = {66, 171, 56, 40}; resource['buttons']['number:02'] = {135, 171, 56, 40}; resource['buttons']['number:03'] = {204, 171, 56, 40}; 
        resource['buttons']['number:04'] = {66, 224, 56, 40}; resource['buttons']['number:05'] = {135, 224, 56, 40}; resource['buttons']['number:06'] = {204, 224, 56, 40}; 
        resource['buttons']['number:07'] = {66, 277, 56, 40}; resource['buttons']['number:08'] = {135, 277, 56, 40}; resource['buttons']['number:09'] = {204, 277, 56, 40}; 

        dxDrawText("-", 66, 330, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("0", 135, 330, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText("#", 204, 330, 56, 40, tocolor(51, 51, 51, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        resource['buttons']['symbol:-'] = {66, 330, 56, 40}; resource['buttons']['number:00'] = {135, 330, 56, 40}; resource['buttons']['symbol:#'] = {204, 330, 56, 40};

        dxDrawImage(135, 393, 56, 40, "assets/archives/imgs/apps/phone/icons/phone.png", 0, 0, 0, (resource.activeButton == "phone" and fadeButton("phone:icon", 400, 255, 255, 255, alpha, alpha) or fadeButton("phone:icon", 400, 222, 222, 222, alpha, alpha)), true)
        resource['buttons'].phone = {135, 393, 56, 40}; 
        
        if (resource['phone'].text ~= "") then
            dxDrawImage(204, 393, 56, 40, "assets/archives/imgs/apps/phone/icons/eraser.png", 0, 0, 0, (resource.activeButton == "eraser" and fadeButton("eraser:icon", 400, 55, 55, 55, alpha, alpha) or fadeButton("eraser:icon", 400, 89, 89, 89, alpha, alpha)), true)
            resource['buttons'].eraser = {204, 393, 56, 40};
        end

        dxDrawImage(101, 464, 56, 40, "assets/archives/imgs/apps/phone/icons/contact.png", 0, 0, 0, (resource.activeButton == "contact:window" and fadeButton("contact:icon", 400, 23, 126, 229, alpha, alpha) or fadeButton("contact:icon", 400, 179, 179, 179, alpha, alpha)), true)
        dxDrawText(getSystemLanguage("panel", "telephone", "contact"), 101, 499, 56, 14, (resource.activeButton == "contact:window" and fadeButton("contact:text", 400, 23, 126, 229, alpha, alpha) or fadeButton("contact:text", 400, 179, 179, 179, alpha, alpha)), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['contact:window'] = {101, 464, 56, 49};

        dxDrawImage(172, 464, 56, 40, "assets/archives/imgs/apps/phone/icons/phone.png", 0, 0, 0, tocolor(23, 126, 229, alpha), true)
        dxDrawText(getSystemLanguage("panel", "telephone", "keyboard"), 172, 499, 56, 14, tocolor(23, 126, 229, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 0, 0, 0, (alpha * 0.5), alpha) or fadeButton("footer", 400, 0, 0, 0, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};

    elseif (resource.window == "[call 01] phone") then
        dxDrawImage(160, 38, 22, 22, "assets/archives/imgs/apps/phone/icons/top.png", 0, 0, 0, tocolor(229, 161, 69, alpha), true)

        dxDrawText(resource['phone']['data'].name, 40, 111, 246, 19, tocolor(10, 10, 10, alpha), 1.00, resource['libs']['fonts'][1], "center", "center", false, false, true, false, false)
        dxDrawText(getSystemLanguage("panel", "telephone", "calling"), 40, 133, 246, 14, tocolor(99, 99, 99, alpha), 1.00, resource['libs']['fonts'][8], "center", "center", false, false, true, false, false)

        dxDrawImage(120, 397, 86, 60, "assets/archives/imgs/apps/phone/buttons/button-01.png", 0, 0, 0, (resource.activeButton == "off:button" and fadeButton("off:button", 400, 183, 44, 44, alpha, alpha) or fadeButton("off:button", 400, 204, 51, 51, alpha, alpha)), true)
        dxDrawImage(135, 407, 56, 40, "assets/archives/imgs/apps/phone/icons/phone.png", 0, 0, 0, (resource.activeButton == "off:button" and fadeButton("off:icon", 400, 255, 255, 255, alpha, alpha) or fadeButton("off:icon", 400, 217, 217, 217, alpha, alpha)), true)
        resource['buttons']['off:button'] = {135, 407, 56, 40};

    elseif (resource.window == "[call 02] phone") then
        dxDrawImage(160, 38, 22, 22, "assets/archives/imgs/apps/phone/icons/top.png", 0, 0, 0, tocolor(229, 161, 69, alpha), true)

        dxDrawText(resource['phone']['data'].name, 40, 111, 246, 19, tocolor(10, 10, 10, alpha), 1.00, resource['libs']['fonts'][1], "center", "center", false, false, true, false, false)
        dxDrawText(getSystemLanguage("panel", "telephone", "telephone"), 40, 133, 246, 14, tocolor(99, 99, 99, alpha), 1.00, resource['libs']['fonts'][8], "center", "center", false, false, true, false, false)

        dxDrawImage(57, 397, 86, 60, "assets/archives/imgs/apps/phone/buttons/button-01.png", 0, 0, 0, (resource.activeButton == "off:button" and fadeButton("off:button", 400, 183, 44, 44, alpha, alpha) or fadeButton("off:button", 400, 204, 51, 51, alpha, alpha)), true)
        dxDrawImage(72, 407, 56, 40, "assets/archives/imgs/apps/phone/icons/phone.png", 135, 0, 0, (resource.activeButton == "off:button" and fadeButton("off:icon", 400, 255, 255, 255, alpha, alpha) or fadeButton("off:icon", 400, 217, 217, 217, alpha, alpha)), true)
        dxDrawText(getSystemLanguage("panel", "telephone", "recuse"), 57, 457, 86, 16, tocolor(48, 48, 48, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        resource['buttons']['off:button'] = {72, 407, 56, 40};

        dxDrawImage(183, 397, 86, 60, "assets/archives/imgs/apps/phone/buttons/button-01.png", 0, 0, 0, (resource.activeButton == "on:button" and fadeButton("on:button", 400, 42, 121, 75, alpha, alpha) or fadeButton("on:button", 400, 54, 153, 95, alpha, alpha)), true)
        dxDrawImage(198, 407, 56, 40, "assets/archives/imgs/apps/phone/icons/phone.png", 0, 0, 0, (resource.activeButton == "on:button" and fadeButton("on:icon", 400, 255, 255, 255, alpha, alpha) or fadeButton("on:icon", 400, 217, 217, 217, alpha, alpha)), true)
        dxDrawText(getSystemLanguage("panel", "telephone", "accept"), 183, 457, 86, 16, tocolor(48, 48, 48, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        resource['buttons']['on:button'] = {198, 407, 56, 40};

    elseif (resource.window == "[call 03] phone") then
        dxDrawImage(160, 38, 22, 22, "assets/archives/imgs/apps/phone/icons/top.png", 0, 0, 0, tocolor(119, 227, 73, alpha), true)

        local isMuted = (resource['phone'] and resource['phone'].callMute == true);
        if (isMuted) then
            dxDrawImage(135, 71, 56, 40, "assets/archives/imgs/apps/phone/icons/mute.png", 0, 0, 0, tocolor(204, 51, 51, alpha), true)
        end

        local time = ((getTickCount() - resource['phone'].tickCount) / 1000);
        local minutes, seconds = math.floor(time / 60),  math.floor(time - math.floor(time / 60) * 60);
        dxDrawText((resource['phone']['data'].name), 40, 111, 246, 19, tocolor(10, 10, 10, alpha), 1.00, resource['libs']['fonts'][1], "center", "center", false, false, true, false, false)
        dxDrawText(string.format("%02d:%02d", minutes, seconds), 40, 133, 246, 14, tocolor(99, 99, 99, alpha), 1.00, resource['libs']['fonts'][8], "center", "center", false, false, true, false, false)

        dxDrawImage(120, 258, 86, 60, "assets/archives/imgs/apps/phone/buttons/button-01.png", 0, 0, 0, (resource.activeButton == "mute:button" and fadeButton("mute:button", 400, 220, 220, 220, alpha, alpha) or fadeButton("mute:button", 400, 230, 230, 230, alpha, alpha)), true)
        dxDrawImage(135, 268, 56, 40, "assets/archives/imgs/apps/phone/icons/mute.png", 0, 0, 0, (isMuted and tocolor(204, 51, 51, alpha) or resource.activeButton == "mute:button" and fadeButton("mute:icon", 400, 45, 45, 45, alpha, alpha) or fadeButton("mute:icon", 400, 10, 10, 10, alpha, alpha)), true)
        resource['buttons']['mute:button'] = {135, 268, 56, 40};

        dxDrawImage(120, 397, 86, 60, "assets/archives/imgs/apps/phone/buttons/button-01.png", 0, 0, 0, (resource.activeButton == "off:button" and fadeButton("off:button", 400, 183, 44, 44, alpha, alpha) or fadeButton("off:button", 400, 204, 51, 51, alpha, alpha)), true)
        dxDrawImage(135, 407, 56, 40, "assets/archives/imgs/apps/phone/icons/phone.png", 0, 0, 0, (resource.activeButton == "off:button" and fadeButton("off:icon", 400, 255, 255, 255, alpha, alpha) or fadeButton("off:icon", 400, 217, 217, 217, alpha, alpha)), true)
        resource['buttons']['off:button'] = {135, 407, 56, 40};

    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----
    ---- Contatos ---- ---- Contatos ---- ---- Contatos ----

    elseif (resource.window == "[load] whatsapp") then
        if ((getTickCount() - resource.loadings) > 600) then
            resource.window = "[home] whatsapp";
            return;
        end
        realAlpha = (realAlpha + realDirection);
        if (realAlpha >= 100) then realAlpha = 100; realDirection = -1;
        elseif (realAlpha <= 30) then realDirection = 1; realAlpha = 30; end
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/whatsapp/wallpaper.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)
        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)

    elseif (resource.window == "[load] contact") then
        if ((getTickCount() - resource.loadings) > 800) then
            resource.window = "[home] contact";
            return;
        end

        realAlpha = (realAlpha + realDirection);
        if (realAlpha >= 100) then
            realAlpha = 100;
            realDirection = -1;

        elseif (realAlpha <= 30) then
            realDirection = 1;
            realAlpha = 30;
        end

        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/contact/loading.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)
        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)

    elseif (resource.window == "[load] garage") then
        if ((getTickCount() - resource.loadings) > 800) then
            guiSetText(resource['libs']['edits'][1][2], "");
            resource['phone']['scroll'].list = resource.garage and resource.garage.list or {};
            resource['phone']['scroll'].offSet = 0;
            resource['phone']['scroll'].max = 4;
            functions.onCreateScrollbar(resource['phone']['scroll'].list, 271, 198, 3, 229, "vertical", 2, {background = {240, 240, 240}, barColor = {180, 180, 180}});
            resource.window = "[home] garage";
            return;
        end

        realAlpha = (realAlpha + realDirection);
        if (realAlpha >= 100) then realAlpha = 100; realDirection = -1;
        elseif (realAlpha <= 30) then realDirection = 1; realAlpha = 30; end

        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/contact/loading.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)
        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, (alpha * (realAlpha / 100))), true)

    elseif (resource.window == "[load] darkweb") then
        local loadStatus, newAlpha, newDirection = DarkWebUI.drawLoad(alpha, resource, realAlpha, realDirection);
        if (loadStatus == "ready") then
            DarkWebUI.finishLoad(resource, functions);
            return;
        end
        if (newAlpha) then realAlpha = newAlpha; end
        if (newDirection) then realDirection = newDirection; end

    elseif (resource.window == "[home] darkweb") then
        DarkWebUI.renderHome(resource, alpha, resource['buttons']);

    elseif (resource.window == "[load] camera") then
        local loadStatus, newAlpha, newDirection = PhoneMedia.drawLoad(alpha, resource, realAlpha, realDirection, "camera");
        if (loadStatus == "ready") then PhoneMedia.finishLoad(resource, "camera"); return; end
        if (newAlpha) then realAlpha = newAlpha; end
        if (newDirection) then realDirection = newDirection; end

    elseif (resource.window == "[home] camera") then
        PhoneMedia.render(resource, alpha, resource['buttons'], resource.window);

    elseif (resource.window == "[load] photos") then
        local loadStatus, newAlpha, newDirection = PhoneMedia.drawLoad(alpha, resource, realAlpha, realDirection, "photos");
        if (loadStatus == "ready") then PhoneMedia.finishLoad(resource, "photos"); return; end
        if (newAlpha) then realAlpha = newAlpha; end
        if (newDirection) then realDirection = newDirection; end

    elseif (resource.window == "[home] photos") then
        PhoneMedia.render(resource, alpha, resource['buttons'], resource.window);

    elseif (resource.window == "[load] instagram") then
        local loadStatus, newAlpha, newDirection = PhoneMedia.drawLoad(alpha, resource, realAlpha, realDirection, "instagram");
        if (loadStatus == "ready") then PhoneMedia.finishLoad(resource, "instagram"); return; end
        if (newAlpha) then realAlpha = newAlpha; end
        if (newDirection) then realDirection = newDirection; end

    elseif (resource.window == "[home] instagram") then
        PhoneMedia.render(resource, alpha, resource['buttons'], resource.window);

    elseif (resource.window == "[home] garage") then
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/contact/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

        dxDrawText("< "..(getSystemLanguage("panel", "bank", "back")), 55, 88, 110, 16, (resource.activeButton == "garage:back" and fadeButton("garage:back", 400, 25, 97, 169, alpha, alpha) or fadeButton("garage:back", 400, 130, 10, 209, alpha, alpha)), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        resource['buttons']['garage:back'] = {55, 88, 110, 16};

        dxDrawText(getSystemLanguage("panel", "garage", "title"), 55, 112, 216, 18, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)

        dxDrawRectangle(52, 138, 221, 36, tocolor(250, 250, 250, alpha), true);
        dxDrawRectangle(52, 138, 221, 36, tocolor(0, 0, 0, alpha * 0.04), true);
        if (resource['libs']['edits'][1][1] and isElement(resource['libs']['edits'][1][2])) then
            dxDrawText((guiGetText(resource['libs']['edits'][1][2]) or "").."|", 62, 146, 201, 22, tocolor(60, 60, 60, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
        elseif (#(guiGetText(resource['libs']['edits'][1][2]) or "") >= 1) then
            dxDrawText((guiGetText(resource['libs']['edits'][1][2]) or ""), 62, 146, 201, 22, tocolor(60, 60, 60, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
        else
            dxDrawText(getSystemLanguage("panel", "garage", "search"), 62, 146, 201, 22, tocolor(150, 150, 150, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
        end
        resource['buttons']['garage:search'] = {52, 138, 221, 36};

        local list = resource['phone']['scroll'].list or {};
        local leftW = 118;
        local listY = 188;
        local itemH = 58;
        if (#list == 0) then
            dxDrawText(getSystemLanguage("panel", "garage", "no vehicles"), 55, 280, 216, 30, tocolor(120, 120, 120, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        else
            for i = (1 + resource['phone']['scroll'].offSet), min(#list, (resource['phone']['scroll'].max + resource['phone']['scroll'].offSet)) do
                local v = list[i];
                local posY = listY + (i - 1 - resource['phone']['scroll'].offSet) * (itemH + 6);
                local vehId = v.vehicleID or v.id or 0;
                local garaje = v.garaje;
                local inactivo = v.inactivo;
                local inGarage = (garaje == 1 or garaje == "1" or garaje == true or inactivo == 1 or inactivo == "1" or inactivo == true);
                local modelName = getGarageVehicleDisplayName(v);

                dxDrawRectangle(52, posY, 221, itemH, tocolor(255, 255, 255, alpha), true);
                dxDrawRectangle(52, posY, 221, itemH, tocolor(0, 0, 0, alpha * 0.03), true);
                dxDrawRectangle(52, posY, 2, itemH, tocolor(130, 10, 209, alpha * 0.6), true);
                dxDrawText(modelName, 62, posY + 6, leftW, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][4], "left", "top", false, true, true, false, false);
                dxDrawText(inGarage and getSystemLanguage("panel", "garage", "in garage") or getSystemLanguage("panel", "garage", "in use"), 62, posY + 24, leftW, 13, tocolor(90, 90, 90, alpha), 1.00, resource['libs']['fonts'][8], "left", "top", false, true, true, false, false);
                dxDrawText("ID "..tostring(vehId), 62, posY + 40, leftW, 11, tocolor(140, 140, 140, alpha), 1.00, resource['libs']['fonts'][8], "left", "top", false, true, true, false, false);

                if (inGarage) then
                    dxDrawRectangle(185, posY + 10, 82, 38, (resource.activeButton == "garage:request:"..vehId and fadeButton("garage:req:"..vehId, 400, 110, 50, 180, alpha, alpha) or fadeButton("garage:req:"..vehId, 400, 130, 10, 209, alpha, alpha)), true);
                    dxDrawText(getSystemLanguage("panel", "garage", "request"), 185, posY + 12, 82, 12, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false);
                    dxDrawText(getSystemLanguage("panel", "garage", "request cost"), 185, posY + 26, 82, 10, tocolor(255, 255, 255, alpha * 0.9), 0.95, resource['libs']['fonts'][8], "center", "center", true, false, true, false, false);
                    resource['buttons']['garage:request:'..vehId] = {185, posY + 10, 82, 38};
                else
                    dxDrawRectangle(185, posY + 14, 82, 30, (resource.activeButton == "garage:spawn:"..vehId and fadeButton("garage:spawn:"..vehId, 400, 70, 140, 70, alpha, alpha) or fadeButton("garage:spawn:"..vehId, 400, 54, 153, 95, alpha, alpha)), true);
                    dxDrawText(getSystemLanguage("panel", "garage", "spawn"), 185, posY + 14, 82, 30, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false);
                    resource['buttons']['garage:spawn:'..vehId] = {185, posY + 14, 82, 30};
                end
            end
        end

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 0, 0, 0, (alpha * 0.5), alpha) or fadeButton("footer", 400, 0, 0, 0, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};

        if (resource['phone']['scroll'].element) then
            resource['phone']['scroll']['element']:render();
        end

    elseif (resource.window == "[home] contact") then
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/contact/home.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

        dxDrawText(getSystemLanguage("panel", "telephone", "contact"), 55, 90, 216, 19, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)
        
        if (resource['libs']['edits'][1][1] and isElement(resource['libs']['edits'][1][2])) then dxDrawText((guiGetText(resource['libs']['edits'][1][2]) or "").."|", 87, 119, 184, 30, tocolor(92, 92, 92, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
        elseif (#guiGetText(resource['libs']['edits'][1][2]) >= 1) then dxDrawText((guiGetText(resource['libs']['edits'][1][2]) or ""), 87, 119, 184, 30, tocolor(92, 92, 92, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
        else dxDrawText(getSystemLanguage("panel", "telephone", "search"), 87, 119, 184, 30, tocolor(92, 92, 92, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)  end
        resource['buttons'].search = {87, 119, 184, 30};

        for i = (1 + resource['phone']['scroll'].offSet), math.min(#resource['phone']['scroll'].list, (resource['phone']['scroll'].max + resource['phone']['scroll'].offSet)) do
            local posY = 164 + (i - 1 - resource['phone']['scroll'].offSet) * 38;
            local list = resource['phone']['scroll']['list'][i];
            if (list) then
                dxDrawImage(52, posY, 36, 36, "assets/archives/imgs/apps/contact/icons/"..(list.icon)..".png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                dxDrawText(list.name, 93, posY, 165, 36, (resource.activeButton == "contact:"..(i) and fadeButton("contact:"..(i), 400, 44, 44, 44, alpha, alpha) or fadeButton("contact:"..(i), 400, 89, 89, 89, alpha, alpha)), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
                resource['buttons']['contact:'..(i)] = {52, posY, 206, 36};
            end
        end

        dxDrawImage(225, 406, 41, 41, "assets/archives/imgs/apps/contact/icons/add.png", 0, 0, 0, (resource.activeButton == "add" and fadeButton("add:img", 400, 255, 255, 255, alpha, alpha) or fadeButton("add:img", 400, 232, 232, 232, alpha, alpha)), true)
        resource['buttons'].add = {225, 406, 41, 41};

        dxDrawImage(101, 464, 56, 40, "assets/archives/imgs/apps/phone/icons/contact.png", 0, 0, 0, tocolor(23, 126, 229, alpha), true)
        dxDrawText(getSystemLanguage("panel", "telephone", "contact"), 101, 499, 56, 14, tocolor(23, 126, 229, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)

        dxDrawImage(172, 464, 56, 40, "assets/archives/imgs/apps/phone/icons/phone.png", 0, 0, 0, (resource.activeButton == "phone:window" and fadeButton("phone:icon", 400, 23, 126, 229, alpha, alpha) or fadeButton("phone:icon", 400, 179, 179, 179, alpha, alpha)), true)
        dxDrawText(getSystemLanguage("panel", "telephone", "keyboard"), 172, 499, 56, 14, (resource.activeButton == "phone:window" and fadeButton("phone:text", 400, 23, 126, 229, alpha, alpha) or fadeButton("phone:text", 400, 179, 179, 179, alpha, alpha)), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        resource['buttons']['phone:window'] = {172, 464, 56, 49};

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 0, 0, 0, (alpha * 0.5), alpha) or fadeButton("footer", 400, 0, 0, 0, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};

        if (resource['phone']['scroll'].element) then
            resource['phone']['scroll']['element']:render();
        end

        if (resource['phone']['sub_panel'].state) then
            local animSub = interpolateBetween(resource['phone']['sub_panel']['upper']['position'][1], 0, 0, resource['phone']['sub_panel']['upper']['position'][2], 0, 0, ((getTickCount() - resource['phone']['sub_panel']['upper'].tickCount) / 250), "Linear");
            if (resource['phone']['sub_panel'].window == "home") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/contact/sub-panel/01.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                
                if (animSub == 575) then
                    dxDrawText(getSystemLanguage("panel", "telephone", "new contact"), 67, 381, 192, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)

                    if (resource['libs']['edits'][2][1] and isElement(resource['libs']['edits'][2][2])) then dxDrawText((guiGetText(resource['libs']['edits'][2][2]) or "").."|", 100, 409, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    elseif (#guiGetText(resource['libs']['edits'][2][2]) >= 1) then dxDrawText((guiGetText(resource['libs']['edits'][2][2]) or ""), 100, 409, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    else dxDrawText(getSystemLanguage("panel", "telephone", "name"), 100, 409, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)  end
                    resource['buttons'].name = {100, 409, 158, 34};

                    if (resource['libs']['edits'][3][1] and isElement(resource['libs']['edits'][3][2])) then dxDrawText((guiGetText(resource['libs']['edits'][3][2]) or "").."|", 100, 449, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    elseif (#guiGetText(resource['libs']['edits'][3][2]) >= 1) then dxDrawText((guiGetText(resource['libs']['edits'][3][2]) or ""), 100, 449, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    else dxDrawText(getSystemLanguage("panel", "telephone", "number"), 100, 449, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)  end
                    resource['buttons'].number = {100, 449, 158, 34};

                    dxDrawText(getSystemLanguage("panel", "telephone", "cancel"), 67, 500, 75, 14, (resource.activeButton == "cancel" and fadeButton("cancel", 400, 19, 105, 191, alpha, alpha) or fadeButton("cancel", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
                    resource['buttons'].cancel = {67, 500, 75, 14};

                    dxDrawText(getSystemLanguage("panel", "telephone", "save"), 184, 500, 75, 14, (resource.activeButton == "save" and fadeButton("save", 400, 19, 105, 191, alpha, alpha) or fadeButton("save", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "right", "center", false, false, true, false, false)
                    resource['buttons'].save = {184, 500, 75, 14};
                end
            end
        end

    elseif (resource.window == "[view] contact") then
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/contact/view.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        
        dxDrawText(getSystemLanguage("panel", "telephone", "edit"), 176, 80, 95, 16, (resource.activeButton == "edit" and fadeButton("edit", 400, 25, 97, 169, alpha, alpha) or fadeButton("edit", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][4], "right", "center", false, false, true, false, false)
        dxDrawText("< "..(getSystemLanguage("panel", "telephone", "contact")), 55, 80, 115, 16, (resource.activeButton == "back" and fadeButton("back", 400, 25, 97, 169, alpha, alpha) or fadeButton("back", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        resource['buttons'].edit = {176, 80, 95, 16}; resource['buttons'].back = {55, 80, 115, 16};

        local contact = resource['phone']['scroll']['list'][resource['phone']['scroll'].selected];
        dxDrawText(getInitials(contact.name), 128, 111, 70, 70, tocolor(89, 89, 89, alpha), 1.00, resource['libs']['fonts'][9], "center", "center", false, false, true, false, false)
        dxDrawText(contact.name:gsub("^%l", string.upper), 40, 192, 246, 17, tocolor(89, 89, 89, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)

        dxDrawImage(133, 234, 60, 40, "assets/archives/imgs/apps/contact/icons/msg.png", 0, 0, 0, (resource.activeButton == "msg" and fadeButton("msg", 400, 255, 255, 255, alpha, alpha) or fadeButton("msg", 400, 232, 232, 232, alpha, alpha)), true)
        dxDrawImage(55, 234, 60, 40, "assets/archives/imgs/apps/contact/icons/call.png", 0, 0, 0, (resource.activeButton == "call" and fadeButton("call", 400, 255, 255, 255, alpha, alpha) or fadeButton("call", 400, 232, 232, 232, alpha, alpha)), true)
        dxDrawImage(211, 234, 60, 40, "assets/archives/imgs/apps/contact/icons/trash.png", 0, 0, 0, (resource.activeButton == "trash" and fadeButton("trash", 400, 255, 255, 255, alpha, alpha) or fadeButton("trash", 400, 232, 232, 232, alpha, alpha)), true)
        resource['buttons'].msg = {133, 234, 60, 40}; resource['buttons'].call = {55, 234, 60, 40}; resource['buttons'].trash = {211, 234, 60, 40};

        dxDrawText(getSystemLanguage("panel", "telephone", "name"), 68, 306, 195, 14, tocolor(128, 128, 128, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
        dxDrawText(contact.name:match("%S+"):gsub("^%l", string.upper), 88, 323, 175, 14, tocolor(179, 179, 179, alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)

        dxDrawText(getSystemLanguage("panel", "telephone", "number"), 68, 369, 195, 14, tocolor(128, 128, 128, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
        dxDrawText(contact.number, 88, 386, 130, 14, tocolor(179, 179, 179, alpha), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)

        dxDrawImage(225, 368, 33, 33, "assets/archives/imgs/apps/contact/icons/copy.png", 0, 0, 0, (resource.activeButton == "copy" and fadeButton("copy", 400, 66, 66, 66, alpha, alpha) or fadeButton("copy", 400, 102, 102, 102, alpha, alpha)), true)
        resource['buttons'].copy = {225, 368, 33, 33};

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 0, 0, 0, (alpha * 0.5), alpha) or fadeButton("footer", 400, 0, 0, 0, (alpha * 0.3), alpha)), true)
        resource['buttons'].footer = {98, 527, 130, 6};

        if (resource['phone']['sub_panel'].state) then
            local animSub = interpolateBetween(resource['phone']['sub_panel']['upper']['position'][1], 0, 0, resource['phone']['sub_panel']['upper']['position'][2], 0, 0, ((getTickCount() - resource['phone']['sub_panel']['upper'].tickCount) / 250), "Linear");
            
            if (resource['phone']['sub_panel'].window == "edit") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/contact/sub-panel/01.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                
                if (animSub == 575) then
                    dxDrawText(getSystemLanguage("panel", "telephone", "edit contact"), 67, 381, 192, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)

                    if (resource['libs']['edits'][2][1] and isElement(resource['libs']['edits'][2][2])) then dxDrawText((guiGetText(resource['libs']['edits'][2][2]) or "").."|", 100, 409, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    elseif (#guiGetText(resource['libs']['edits'][2][2]) >= 1) then dxDrawText((guiGetText(resource['libs']['edits'][2][2]) or ""), 100, 409, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    else dxDrawText(getSystemLanguage("panel", "telephone", "name"), 100, 409, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)  end
                    resource['buttons'].name = {100, 409, 158, 34};

                    if (resource['libs']['edits'][3][1] and isElement(resource['libs']['edits'][3][2])) then dxDrawText((guiGetText(resource['libs']['edits'][3][2]) or "").."|", 100, 449, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    elseif (#guiGetText(resource['libs']['edits'][3][2]) >= 1) then dxDrawText((guiGetText(resource['libs']['edits'][3][2]) or ""), 100, 449, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)
                    else dxDrawText(getSystemLanguage("panel", "telephone", "number"), 100, 449, 158, 34, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, false, true, false, false)  end
                    resource['buttons'].number = {100, 449, 158, 34};

                    dxDrawText(getSystemLanguage("panel", "telephone", "cancel"), 67, 500, 75, 14, (resource.activeButton == "cancel" and fadeButton("cancel", 400, 19, 105, 191, alpha, alpha) or fadeButton("cancel", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
                    resource['buttons'].cancel = {67, 500, 75, 14};

                    dxDrawText(getSystemLanguage("panel", "telephone", "save"), 184, 500, 75, 14, (resource.activeButton == "save" and fadeButton("save", 400, 19, 105, 191, alpha, alpha) or fadeButton("save", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "right", "center", false, false, true, false, false)
                    resource['buttons'].save = {184, 500, 75, 14};
                end

            elseif (resource['phone']['sub_panel'].window == "delete") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/contact/sub-panel/02.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                
                if (animSub == 575) then
                    dxDrawText(getSystemLanguage("panel", "telephone", "delete contact"), 67, 433, 185, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
                    dxDrawText(getSystemLanguage("panel", "telephone", "you want to delete the contact"):gsub("${name}", contact.name), 67, 452, 185, 40, tocolor(77, 77, 77, alpha), 1.00, resource['libs']['fonts'][8], "left", "center", false, true, true, false, false)

                    dxDrawText(getSystemLanguage("panel", "telephone", "cancel"), 67, 500, 75, 14, (resource.activeButton == "cancel" and fadeButton("cancel", 400, 19, 105, 191, alpha, alpha) or fadeButton("cancel", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
                    resource['buttons'].cancel = {67, 500, 75, 14};

                    dxDrawText(getSystemLanguage("panel", "telephone", "delete"), 184, 500, 75, 14, (resource.activeButton == "delete" and fadeButton("delete", 400, 19, 105, 191, alpha, alpha) or fadeButton("delete", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "right", "center", false, false, true, false, false)
                    resource['buttons'].delete = {184, 500, 75, 14};
                end

            elseif (resource['phone']['sub_panel'].window == "chamado") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/contact/sub-panel/03.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)

                if (animSub == 575) then
                    dxDrawText(getSystemLanguage("panel", "telephone", "send call"), 67, 381, 192, 16, tocolor(26, 26, 26, alpha), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)

                    if (resource['libs']['edits'][2][1] and isElement(resource['libs']['edits'][2][2])) then dxDrawText((guiGetText(resource['libs']['edits'][2][2]) or "").."|", 72, 414, 182, 75, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "top", false, true, true, false, false)
                    elseif (#guiGetText(resource['libs']['edits'][2][2]) >= 1) then dxDrawText((guiGetText(resource['libs']['edits'][2][2]) or ""), 72, 414, 182, 75, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "top", false, true, true, false, false)
                    else dxDrawText(getSystemLanguage("panel", "telephone", "name"), 72, 414, 182, 75, tocolor(153, 153, 153, alpha), 1.00, resource['libs']['fonts'][8], "left", "top", false, true, true, false, false)  end
                    resource['buttons'].name = {72, 414, 182, 75};

                    dxDrawText(getSystemLanguage("panel", "telephone", "cancel"), 67, 500, 75, 14, (resource.activeButton == "cancel" and fadeButton("cancel", 400, 19, 105, 191, alpha, alpha) or fadeButton("cancel", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "left", "center", false, false, true, false, false)
                    resource['buttons'].cancel = {67, 500, 75, 14};

                    dxDrawText(getSystemLanguage("panel", "telephone", "send"), 184, 500, 75, 14, (resource.activeButton == "save" and fadeButton("save", 400, 19, 105, 191, alpha, alpha) or fadeButton("save", 400, 23, 126, 229, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "right", "center", false, false, true, false, false)
                    resource['buttons'].save = {184, 500, 75, 14};
                end
            end
        end
    
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
    ---- Fortune Tiger ---- ---- Fortune Tiger ---- ---- Fortune Tiger ----
   
    elseif (resource.window == "[load] fortune tiger") then
        local loading = interpolateBetween(0, 0, 0, 220, 0, 0, ((getTickCount() - resource.loadings) / (5 * 1000)), "Linear");

        if (loading < 220) then
            dxDrawImage(44, 478, 220, 20, "assets/archives/imgs/apps/fortune_tiger/loading/loading.png", 0, 0, 0, tocolor(0, 0, 0, (alpha * 0.3)), true)
            dxDrawImageSection(44, 478, loading, 20, 0, 0, loading, 20, "assets/archives/imgs/apps/fortune_tiger/loading/loading.png", 0, 0, 0, tocolor(212, 96, 203, alpha), true)
            dxDrawText(getSystemLanguage("panel", "fortune", "loading game"), 40, 501, 246, 15, tocolor(255, 255, 255, (alpha * 0.9)), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        else
            dxDrawImage(40, 443, 246, 76, "assets/archives/imgs/apps/fortune_tiger/loading/button.png", 0, 0, 0, (resource.activeButton == "button" and fadeButton("button", 400, 255, 255, 255, alpha, alpha) or fadeButton("button", 400, 255, 255, 255, (alpha * 0.8), alpha)), true)
            dxDrawText(getSystemLanguage("panel", "fortune", "start game"), 73, 461, 180, 40, (resource.activeButton == "button" and fadeButton("text", 400, 255, 255, 255, alpha, alpha) or fadeButton("text", 400, 230, 230, 230, alpha, alpha)), 1.00, resource['libs']['fonts'][3], "center", "center", false, false, true, false, false)
            resource['buttons'].button = {73, 461, 180, 40};

            dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 255, 255, 255, (alpha * 0.5), alpha) or fadeButton("footer", 400, 255, 255, 255, (alpha * 0.3), alpha)), true)
            resource['buttons'].footer = {98, 527, 130, 6};
        end

    elseif (resource.window == "[home] fortune tiger") then
        dxDrawRectangle(128, 129, 70, 216, tocolor(205, 167, 138, alpha), true) dxDrawImage(198, 126, 3, 222, "assets/archives/imgs/apps/fortune_tiger/home/details.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawRectangle(55, 129, 70, 216, tocolor(205, 167, 138, alpha), true) dxDrawImage(125, 126, 3, 222, "assets/archives/imgs/apps/fortune_tiger/home/details.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawRectangle(201, 129, 70, 216, tocolor(205, 167, 138, alpha), true)
        
        resource['fortune']['roullete'][1]:render(alpha, parentX);
        resource['fortune']['roullete'][2]:render(alpha, parentX);
        resource['fortune']['roullete'][3]:render(alpha, parentX);

        dxDrawRectangle(40, 349, 246, 120, tocolor(184, 23, 31, alpha), true)
        dxDrawImage(0, 0, 325, 575, "assets/archives/imgs/apps/fortune_tiger/home/layer.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        dxDrawText((getSystemLanguage("panel", "fortune", "balance")).." $ "..(formatNumber(others.getPlayerBankMoney(localPlayer)))..",00", 48, 359, 230, 25, tocolor(103, 208, 229, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        dxDrawText(getSystemLanguage("panel", "fortune", "footer text"), 40, 396.5, 246, 27, tocolor(229, 183, 46, alpha), 1.00, resource['libs']['fonts'][12], "center", "center", false, false, true, false, false)
        dxDrawText("$ "..(formatNumber(resource['fortune'].aposta)), 48, 442, 110, 25, tocolor(103, 208, 229, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        dxDrawText("$ "..(formatNumber(resource['fortune'].last_win)), 168, 442, 110, 25, tocolor(103, 208, 229, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)

        dxDrawImage(98, 537, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 255, 255, 255, (alpha * 0.5), alpha) or fadeButton("footer", 400, 255, 255, 255, (alpha * 0.3), alpha)), true)

        if (resource['fortune'].state) then
            local animSub = interpolateBetween(resource['fortune']['upper']['position'][1], 0, 0, resource['fortune']['upper']['position'][2], 0, 0, ((getTickCount() - resource['fortune']['upper'].tickCount) / 300), "Linear");
            if (resource['fortune'].window == "home") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/fortune_tiger/sub-panel/background.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                
                if (animSub == 575) then
                    dxDrawText(getSystemLanguage("panel", "fortune", "cancel"), 74, 202, 195, 40, (resource.activeButton == "back" and fadeButton("cancel", 400, 255, 255, 255, (alpha * 0.4), alpha) or fadeButton("cancel", 400, 255, 255, 255, (alpha * 0.2), alpha)), 1.00, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
                    resource['buttons'].back = {39, 202, 246, 40}; resource['buttons'].footer = {97, 527, 130, 6};

                    for i = (1 + resource['fortune']['scroll'].offSet), math.min(#resource['fortune']['scroll'].list, (resource['fortune']['scroll'].max + resource['fortune']['scroll'].offSet)) do
                        local posY = 247 + (i - 1 - resource['fortune']['scroll'].offSet) * 34;
                        local list = resource['fortune']['scroll']['list'][i];
                        if (list) then
                            dxDrawText("$ "..(formatNumber(list)), 54, posY, 216, 31, (resource['fortune']['scroll'].selected == i and tocolor(229, 183, 46, alpha) or tocolor(229, 183, 46, (alpha * 0.6))), 1.00, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
                            resource['buttons']['scroll:'..(i)] = {54, posY, 216, 31};
                        end
                    end

                    dxDrawText(getSystemLanguage("panel", "fortune", "max bet"), 54, 435, 151, 35, (resource.activeButton == "maxbet" and fadeButton("max-bet", 400, 229, 183, 46, alpha, alpha) or fadeButton("max-bet", 400, 229, 183, 46, (alpha * 0.8), alpha)), 1.00, resource['libs']['fonts'][3], "center", "center", false, false, true, false, false)
                    resource['buttons'].maxbet = {54, 435, 151, 35};

                    dxDrawImage(217, 435, 53, 35, "assets/archives/imgs/apps/fortune_tiger/sub-panel/icons/correct.png", 0, 0, 0, (resource.activeButton == "confirm" and fadeButton("confirm", 400, 40, 40, 51, alpha, alpha) or fadeButton("confirm", 400, 40, 40, 51, (alpha * 0.8), alpha)), true)
                    resource['buttons'].confirm = {217, 435, 53, 35};

                    dxDrawText("$ "..(formatNumber(resource['fortune']['scroll']['list'][resource['fortune']['scroll'].selected] or 0)), 54, 487, 103, 25, tocolor(103, 208, 229, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
                    dxDrawText("$ "..(formatNumber(resource['fortune'].last_win)), 167, 487, 103, 25, tocolor(103, 208, 229, alpha), 1.00, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
                end

            elseif (resource['fortune'].window == "reward") then
                dxDrawImageSection(0, 0, 325, animSub, 0, 0, 325, animSub, "assets/archives/imgs/apps/fortune_tiger/home/reward.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                
                if (animSub == 575) then
                    dxDrawText("$ "..(formatNumber(resource['fortune'].last_win)), 40, 370, 246, 42, tocolor(229, 183, 46, alpha), 1.00, resource['libs']['fonts'][14], "center", "center", false, false, true, false, false)
                    dxDrawText(getSystemLanguage("panel", "fortune", "mega gain"), 40, 345, 246, 20, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][13], "center", "center", false, false, true, false, false)
                    dxDrawText(getSystemLanguage("panel", "fortune", "information"), 40, 444, 246, 36, tocolor(255, 255, 255, alpha), 1.00, resource['libs']['fonts'][12], "center", "center", false, false, true, true, false)
                end
            end
        else
            resource['buttons'].buttonRoullete = {141, 481, 45, 45};
            resource['buttons'].aposta = {48, 442, 110, 25};
            resource['buttons'].footer = {98, 537, 130, 6};
        end

    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----
    ---- WhatsApp ---- ---- WhatsApp ---- ---- WhatsApp ----

    elseif (resource.window == "[home] whatsapp") then
        resource['whatsapp'] = resource['whatsapp'] or { scrollReady = false };
        -- Reconstruir siempre la lista de chats desde SMS (sms más recientes primero)
        local myNum = tonumber(resource['data']['apps'].settings.number) or 0;
        local contacts = resource['data']['apps'].contact or {};
        local smsList = resource['data']['apps'].sms or {};
        local chatsByNum = {};
        for _, s in ipairs(smsList) do
            local other = (tonumber(s.tlf_receptor) == myNum) and tonumber(s.tlf_emisor) or tonumber(s.tlf_receptor);
            if other and other ~= myNum then
                local numStr = tostring(other);
                if (not chatsByNum[numStr]) then
                    local name = numStr;
                    for _, c in ipairs(contacts) do
                        if tonumber(c.number) == other then name = c.name; break; end
                    end
                    local msgPreview = (tostring(s.msg) or ""):sub(1, 35);
                    local fromMe = (tonumber(s.tlf_emisor) == myNum);
                    if (fromMe) then msgPreview = "Tú: " .. msgPreview; end
                    chatsByNum[numStr] = { name = name, number = numStr, lastMsg = msgPreview, lastDate = tostring(s.fecha or "") };
                end
            end
        end
        resource['whatsapp'].chats = {};
        for _, ch in pairs(chatsByNum) do table.insert(resource['whatsapp'].chats, ch); end
        table.sort(resource['whatsapp'].chats, function(a, b) return (a.lastDate or "") > (b.lastDate or ""); end);
        local selectingNew = resource['whatsapp'].selectingNew;
        if (selectingNew) then
            local userContacts = {};
            for _, c in ipairs(resource['data']['apps'].contact or {}) do
                if (c.name and c.number) then table.insert(userContacts, c); end
            end
            resource['phone']['scroll'].list = userContacts;
        else
            resource['phone']['scroll'].list = resource['whatsapp'].chats or {};
        end
        resource['phone']['scroll'].max = 8;

        local titleText = selectingNew and getSystemLanguage("panel", "whatsapp", "select contact") or getSystemLanguage("panel", "whatsapp", "chats");
        dxDrawText(titleText, 55, 90, 140, 19, tocolor(37, 211, 102, alpha), 1.00, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false);
        if (not selectingNew) then
            dxDrawImage(255, 88, 36, 36, "assets/archives/imgs/apps/contact/icons/add.png", 0, 0, 0, (resource.activeButton == "whatsapp:newChat" and fadeButton("whatsapp:newChat", 400, 255, 255, 255, alpha, alpha) or fadeButton("whatsapp:newChat", 400, 200, 230, 200, alpha, alpha)), true);
            resource['buttons']['whatsapp:newChat'] = {255, 88, 36, 36};
        else
            dxDrawText("←", 55, 88, 25, 20, (resource.activeButton == "whatsapp:backSelect" and fadeButton("whatsapp:backSelect", 400, 37, 211, 102, alpha, alpha) or fadeButton("whatsapp:backSelect", 400, 100, 140, 100, alpha, alpha)), 0.9, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false);
            resource['buttons']['whatsapp:backSelect'] = {55, 86, 30, 24};
        end
        if (#resource['phone']['scroll'].list == 0) then
            dxDrawText(selectingNew and getSystemLanguage("panel", "whatsapp", "no contacts") or getSystemLanguage("panel", "whatsapp", "no chats"), 55, 200, 216, 50, tocolor(128, 128, 128, alpha), 1.00, resource['libs']['fonts'][4], "center", "center", true, false, true, false, false);
        else
            for i = (1 + resource['phone']['scroll'].offSet), math.min(#resource['phone']['scroll'].list, (resource['phone']['scroll'].max + resource['phone']['scroll'].offSet)) do
                local posY = 130 + (i - 1 - resource['phone']['scroll'].offSet) * 52;
                local item = resource['phone']['scroll']['list'][i];
                if item then
                    dxDrawImage(52, posY, 44, 44, "assets/archives/imgs/apps/whatsapp/icon.png", 0, 0, 0, tocolor(255, 255, 255, alpha * 0.9), true);
                    dxDrawText(item.name or item.number, 105, posY + 2, 180, 22, (resource.activeButton == "whatsapp:"..i and fadeButton("whatsapp:"..i, 400, 37, 211, 102, alpha, alpha) or fadeButton("whatsapp:"..i, 400, 60, 60, 60, alpha, alpha)), 1.00, resource['libs']['fonts'][4], "left", "top", false, false, true, false, false);
                    if (not selectingNew) then
                        dxDrawText(item.lastMsg or "", 105, posY + 24, 200, 18, tocolor(128, 128, 128, alpha), 0.95, resource['libs']['fonts'][8], "left", "top", true, false, true, false, false);
                    end
                    resource['buttons']['whatsapp:'..i] = {52, posY, 220, 50};
                end
            end
        end

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 37, 211, 102, (alpha * 0.8), alpha) or fadeButton("footer", 400, 37, 211, 102, (alpha * 0.5), alpha)), true);
        resource['buttons'].footer = {98, 527, 130, 6};

        if (not resource['whatsapp'].scrollReady or resource['whatsapp'].lastSelectingNew ~= selectingNew) then
            resource['whatsapp'].scrollReady = true;
            resource['whatsapp'].lastSelectingNew = selectingNew;
            functions.onCreateScrollbar(resource['phone']['scroll'].list, 271, 130, 3, 395, "vertical", 0, {background = {229, 229, 229}, barColor = {191, 191, 191}});
        end
        if (resource['phone']['scroll'].element) then
            resource['phone']['scroll']['element']:render();
        end

    elseif (resource.window == "[chat] whatsapp") then
        local chat = resource['whatsapp'] and resource['whatsapp'].currentChat;
        if (not chat) then resource.window = "[home] whatsapp"; return; end
        local msgs = chat.messages or {};
        local L, R = 58, 268;
        local W = R - L;
        local msgAreaY = 90;
        local msgAreaH = 390;
        local inputY = 485;
        local inputH = 24;
        local maxBubbleW = 130;
        local bubbleInset = 6;
        local padding = 8;
        local gap = 4;
        local font = resource['libs']['fonts'][8];
        local fontScale = 0.82;
        local textW = maxBubbleW - (padding * 2);

        local function fmtFecha(f)
            if (not f or #f < 1) then return ""; end
            local y, mo, d, h, mi = f:match("^(%d+)-(%d+)-(%d+)%s+(%d+):(%d+)");
            if (y and mo and d and h and mi) then return d.."/"..mo.." "..h..":"..mi; end
            local h, mi = f:match("(%d+):(%d+)");
            if (h and mi) then return h..":"..mi; end
            return f:sub(1, 16);
        end
        local scaleFact = screenScale * PHONE_SIZE;
        if (not chat.msgHeights or #chat.msgHeights ~= #msgs) then
            chat.msgHeights = {};
            for i = 1, #msgs do
                local m = msgs[i];
                if (m and m.msg and #m.msg > 0) then
                    local tw, th = dxGetTextSize(m.msg, functions.respC(textW), fontScale, fontScale, font, true, false);
                    local extra = (#fmtFecha(m.fecha) > 0) and 12 or 0;
                    chat.msgHeights[i] = (type(th) == "number") and math.max(18, (th + 10 + extra) / scaleFact) or 24;
                else
                    chat.msgHeights[i] = 0;
                end
            end
        end

        local totalH = 0;
        for i = 1, #msgs do totalH = totalH + (chat.msgHeights[i] or 24) + gap; end
        local maxScrollPx = math.max(0, totalH - msgAreaH);
        local scrollPx = math.min(maxScrollPx, resource['whatsapp'].chatScrollPx or 0);

        -- Header (debajo del status bar: hora/batería en y 28-60)
        dxDrawRectangle(L, 62, W, 24, tocolor(233, 237, 239, alpha * 0.98), true);
        dxDrawRectangle(L, 85, W, 1, tocolor(200, 208, 214, alpha), true);
        dxDrawImage(L + 2, 64, 11, 11, "assets/archives/imgs/apps/whatsapp/icon.png", 0, 0, 0, tocolor(37, 211, 102, alpha * 0.9), true);
        dxDrawText("← "..(chat.name or chat.number), L + 16, 62, R - 4, 85, tocolor(50, 55, 58, alpha), 0.9, resource['libs']['fonts'][4], "left", "top", false, false, true, false, false);
        resource['buttons']['chat:back'] = {L, 62, W, 24};

        -- Burbujas
        local accY = msgAreaY - scrollPx;
        for i = 1, #msgs do
            local m = msgs[i];
            local bh = chat.msgHeights[i] or 24;
            if (m and m.msg and bh > 0 and accY + bh > msgAreaY and accY < msgAreaY + msgAreaH) then
                local isMe = m.fromMe;
                local bw = maxBubbleW;
                local bx = isMe and (R - bubbleInset - bw) or (L + bubbleInset);
                local col = isMe and tocolor(213, 253, 212, alpha) or tocolor(255, 255, 255, alpha);
                dxDrawRectangle(bx, accY, bw, bh, col, true);
                dxDrawRectangle(bx, accY, bw, 1, tocolor(230, 235, 238, alpha), true);
                dxDrawText(m.msg, bx + padding, accY + 5, bw - padding * 2, bh - 14, tocolor(30, 36, 41, alpha), fontScale, font, "left", "top", true, true, true, false, false);
                local fstr = fmtFecha(m.fecha);
                if (#fstr > 0) then
                    local tsCol = isMe and tocolor(65, 130, 70, alpha) or tocolor(80, 90, 100, alpha);
                    dxDrawText(fstr, bx + padding, accY + bh - 16, bw - padding * 2, 14, tsCol, 0.85, font, "right", "top", false, false, true, false, false);
                end
            end
            accY = accY + bh + gap;
        end

        -- Input (width/height para dxDrawText)
        local inpW = W - 36;
        local inpTextW = inpW - 36;
        local inpScale = 0.85;
        dxDrawRectangle(L, inputY, inpW, inputH, tocolor(255, 255, 255, alpha), true);
        dxDrawRectangle(L, inputY, inpW, 1, tocolor(220, 224, 228, alpha), true);
        local txt = guiGetText(resource['libs']['edits'][1][2]) or "";
        local focused = (resource['libs']['edits'][1][1] and isElement(resource['libs']['edits'][1][2]));
        local displayTxt = (txt == "" and getSystemLanguage("panel", "whatsapp", "type message") or txt);
        if (focused) then
            displayTxt = displayTxt.."|";
        end
        -- Si el texto no cabe, alinear a la derecha para que el cursor/final queden visibles
        local alignX = "left";
        if (txt ~= "" and dxGetTextWidth(displayTxt, inpScale, font) > functions.respC(inpTextW)) then
            alignX = "right";
        end
        dxDrawText(displayTxt, L + 6, inputY, inpTextW, inputH, tocolor(50, 55, 58, alpha), inpScale, font, alignX, "center", true, false, true, false, false);
        resource['buttons']['chat:input'] = {L, inputY, inpW - 24, inputH};

        local sendCol = (resource.activeButton == "chat:send" and fadeButton("chat:send", 400, 0, 175, 80, alpha, alpha) or fadeButton("chat:send", 400, 37, 211, 102, alpha, alpha));
        dxDrawRectangle(R - 30, inputY, 28, inputH, sendCol, true);
        dxDrawImage(R - 28, inputY + 4, 20, 16, "assets/archives/imgs/apps/whatsapp/icons/enviar.png", 0, 0, 0, tocolor(255, 255, 255, alpha), true);
        resource['buttons']['chat:send'] = {R - 30, inputY, 28, inputH};

        dxDrawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, (resource.activeButton == "footer" and fadeButton("footer", 400, 37, 211, 102, (alpha * 0.8), alpha) or fadeButton("footer", 400, 37, 211, 102, (alpha * 0.5), alpha)), true);
        resource['buttons'].footer = {98, 527, 130, 6};
    end

    functions.checkerButtons();
end

----                  ---- ----                  ---- ----                  ----
---- Resource Manager ---- ---- Resource Manager ---- ---- Resource Manager ----
----                  ---- ----                  ---- ----                  ----

functions.onCreateScrollbar = function(list, x, y, w, h, orientation, radius, color)
    resource['phone']['scroll'].list = list;
    if (#resource['phone']['scroll'].list > resource['phone']['scroll'].max) then
        resource['phone']['scroll'].element = Scrollbar:new({x = functions.respX(x), y = functions.respY(y), width = functions.respC(w), height = functions.respC(h), maxValue = #resource['phone']['scroll'].list, minValue = resource['phone']['scroll'].max, orientation = orientation, bgRadius = radius, barRadius = radius}, true);
        resource['phone']['scroll']['element']:setProperty("barColorHover", {unpack(color.barColor)});
        resource['phone']['scroll']['element']:setProperty("bgBarColor", {unpack(color.background)});
        resource['phone']['scroll']['element']:setProperty("barColor", {unpack(color.barColor)});
        resource['phone']['scroll']['element']:setProperty("smooth", true);

        resource['phone']['scroll']['element']:onScroll(
            function(value)
                resource['phone']['scroll'].offSet = value;
            end
        );
    end
end

functions.searchEditBox = function()
    resource['phone']['scroll'].list = {};
    resource['phone']['scroll'].element = false;
    if (#guiGetText(resource['libs']['edits'][1][2]) > 0) then
        for k, v in ipairs(resource['data']['apps'].contact) do
            if (string.lower(v.name):find(guiGetText(resource['libs']['edits'][1][2]):lower())) then
                table.insert(resource['phone']['scroll'].list, v);
                resource['phone']['scroll'].selected = 0;
                resource['phone']['scroll'].offSet = 0;
            end
        end
    else
        resource['phone']['scroll'].list = resource['data']['apps'].contact;
        resource['phone']['scroll'].selected = 0;
        resource['phone']['scroll'].offSet = 0;
    end

    functions.onCreateScrollbar(resource['phone']['scroll'].list, 271, 164, 3, 271, "vertical", 0, {background = {229, 229, 229}, barColor = {191, 191, 191}});
    return;
end

functions.searchGarageBox = function()
    if not resource.garage or not resource.garage.list then return end
    local q = (guiGetText(resource['libs']['edits'][1][2]) or ""):lower():gsub("^%s+", ""):gsub("%s+$", "");
    resource['phone']['scroll'].list = {};
    resource['phone']['scroll'].element = false;
    resource['phone']['scroll'].offSet = 0;
    if (#q > 0) then
        for _, v in ipairs(resource.garage.list) do
            local vehId = v.vehicleID or v.id or 0;
            local label = string.lower(getGarageVehicleDisplayName(v));
            local plate = string.lower(tostring(v.numberplate or ""));
            if label:find(q, 1, true) or tostring(vehId):find(q, 1, true) or plate:find(q, 1, true) then
                table.insert(resource['phone']['scroll'].list, v);
            end
        end
    else
        for _, v in ipairs(resource.garage.list) do
            table.insert(resource['phone']['scroll'].list, v);
        end
    end
    resource['phone']['scroll'].max = 4;
    functions.onCreateScrollbar(resource['phone']['scroll'].list, 271, 198, 3, 229, "vertical", 2, {background = {240, 240, 240}, barColor = {180, 180, 180}});
end

functions.onLoadInfos = function()
    resource = 
    {
        ['libs'] = {},
        ['data'] = {
            ['wallpaper'] = {"01", "01"},
            ['apps'] = {
                ['settings'] = { strange = true, number = "000-000", sound = true },
                ['bank'] = { view = true, extract = {} },
                ['contact'] = {},
                ['sms'] = {},
            },
        },
        
        ['buttons'] = {},
        ['windowSettings'] = {},
        
        ['state'] = true,
        ['window'] = "bloqueio",
        ['loadings'] = getTickCount(),
        ['activeButton'] = false,

        ['calculator'] =
        {
            actualValue = "",
            operation = false,
            lastValue = false
        },

        ['lockscreen'] = 
        {
            actual = 0,
            offSet = 493,
            moving = false
        },

        ['fortune'] = {
            roullete = {false, false, false},
            last_win = 0,
            aposta = 0,
            
            sound = {},
            state = false,
            window = "home",

            upper = 
            {
                position = {0, 575},
                tickCount = getTickCount()
            },

            scroll =
            {
                max = 5,
                list = {},
                offSet = 0,
                selected = 0,
            }
        },

        ['bank'] =
        {
            data = {},
            state = false,
            window = "home",

            upper = 
            {
                position = {0, 575},
                tickCount = getTickCount()
            }
        },

        ['phone'] =
        {
            text = "",
            data = {},
            sound = {},
            timer = {},
            tickCount = {},

            sub_panel = 
            {
                state = false,
                window = "home",

                upper = 
                {
                    position = {0, 575},
                    tickCount = getTickCount()
                }
            },

            scroll = 
            {
                max = 8,
                list = {},
                offSet = 0,
                selected = 0,
                element = false
            }
        },

        ['transition'] =
        {
            alpha = {0, 255},
            tickCount = getTickCount()
        },

        ['animation'] = 
        {
            position = {(screenW + 400), select(1, refreshPhoneLayout())},
            tickCount = getTickCount(),
        }
    };
end

functions.onLoadLibs = function(state)
    if (state) then
        resource.libs =
        {
            ['fonts'] = 
            {
                [1] = dxCreateFont("assets/archives/fonts/sfprodisplay-semibold.ttf", 12),
                [2] = dxCreateFont("assets/archives/fonts/sfprodisplay-bold.ttf", 32),
                [3] = dxCreateFont("assets/archives/fonts/sfprodisplay-semibold.ttf", 11),
                [4] = dxCreateFont("assets/archives/fonts/sfprodisplay-medium.ttf", 11),
                [5] = dxCreateFont("assets/archives/fonts/sfprodisplay-bold.ttf", 22),
                [6] = dxCreateFont("assets/archives/fonts/sfprodisplay-semibold.ttf", 9),
                [7] = dxCreateFont("assets/archives/fonts/sfprodisplay-medium.ttf", 9),
                [8] = dxCreateFont("assets/archives/fonts/sfprodisplay-regular.ttf", 10),
                [9] = dxCreateFont("assets/archives/fonts/sfprodisplay-bold.ttf", 14),
                [10] = dxCreateFont("assets/archives/fonts/sfprodisplay-semibold.ttf", 13),
                [11] = dxCreateFont("assets/archives/fonts/sfprodisplay-regular.ttf", 12),
                [12] = dxCreateFont("assets/archives/fonts/mogra-regular.ttf", 9),
                [13] = dxCreateFont("assets/archives/fonts/mogra-regular.ttf", 14),
                [14] = dxCreateFont("assets/archives/fonts/mogra-regular.ttf", 26)
            },

            ['edits'] =
            {
                {false, guiCreateEdit(9999, 9999, 0, 0, "", false)},
                {false, guiCreateEdit(9999, 9999, 0, 0, "", false)},
                {false, guiCreateEdit(9999, 9999, 0, 0, "", false)},
            }
        };
    else
        for index, array in pairs(resource.libs) do
            for k, v in ipairs(array) do
                if (type(v) == "table") then
                    destroyElement(v[2]);
                else
                    destroyElement(v);
                end
            end
        end
        resource.libs = {};
    end
end

----         ---- ----         ---- ----         ----
---- Contact ---- ---- Contact ---- ---- Contact ----
----         ---- ----         ---- ----         ----

addEvent("Phone System >> Contact >> Save contact", true);
addEventHandler("Phone System >> Contact >> Save contact", resourceRoot, 
    function(action, data)
        resource['phone']['sub_panel'].upper = {position = {575, 0}, tickCount = getTickCount()};
        setTimer(function() resource['phone']['sub_panel'].state = false; end, 250, 1);

        if (action == "add") then
            table.insert(resource['data']['apps'].contact, {icon = "contact", name = data.name, number = data.number, deleted = true});
            resource['phone']['scroll'].list = resource['data']['apps'].contact;
            guiSetText(resource['libs']['edits'][1][2], "");
            resource['phone']['scroll'].offSet = 0;

        elseif (action == "edit") then
            if (resource['phone']['scroll'].selected == 0) then
                return;
            end

            local index = 0;
            local contact = resource['phone']['scroll']['list'][resource['phone']['scroll'].selected]
            for k, v in ipairs(resource['data']['apps'].contact) do
                if (v.name == contact.name) then
                    index = k;
                    break;
                end
            end

            resource['data']['apps']['contact'][index].number = data.number;
            resource['data']['apps']['contact'][index].name = data.name;
            return;
        end
    end
);

----          ---- ----          ---- ----          ----
---- Telefone ---- ---- Telefone ---- ---- Telefone ----
----          ---- ----          ---- ----          ----

addEvent("Phone System >> Received call from player", true);
addEventHandler("Phone System >> Received call from player", resourceRoot, 
    function(data, settings)
        if (not resource.state) then
            triggerEvent("Phone System >> Manager render", resourceRoot, true);
            triggerEvent("Phone System >> Manager data", resourceRoot, settings);
        end

        resource.window = "[call 02] phone";
        resource['phone'].data = data;
        
        if (resource['phone'].timer and isTimer(resource['phone'].timer)) then 
            killTimer(resource['phone'].timer); 
            resource['phone'].timer = false; 
        end

        resource['phone'].timer = setTimer(
            function() 
                if (resource['phone'].sound and isElement(resource['phone'].sound)) then 
                    destroyElement(resource['phone'].sound); 
                end 
                
                triggerServerEvent("Phone System >> Hang up call", resourceRoot, localPlayer, resource['phone'].data); 
                local som = playSound("assets/archives/sounds/hang_up.mp3", false);
                resource['phone'].timer = false; 
                resource['phone'].data = {}; 
                resource.window = "inicio"; 
                setSoundVolume(som, 0.3);
            end
        , 30 * 1000, 1);

        -- Sonido de llamada: usar settings (si viene) o resource.data; por defecto activado
        local soundEnabled = true;
        if (settings and settings.apps and settings.apps.settings and settings.apps.settings.sound == false) then
            soundEnabled = false;
        elseif (resource['data'] and resource['data']['apps'] and resource['data']['apps']['settings'] and resource['data']['apps']['settings'].sound == false) then
            soundEnabled = false;
        end
        if (soundEnabled) then
            if (resource['phone'].sound and isElement(resource['phone'].sound)) then
                destroyElement(resource['phone'].sound);
                resource['phone'].sound = false;
            end
            resource['phone'].sound = playSound("assets/archives/sounds/ring.mp3", true);
            if (resource['phone'].sound and isElement(resource['phone'].sound)) then
                setSoundVolume(resource['phone'].sound, 0.5);
            end
        end
    end
);

addEvent("Phone System >> Sending call to player", true);
addEventHandler("Phone System >> Sending call to player", resourceRoot, 
    function(data)
        resource.window = "[call 01] phone";
        resource['phone'].data = data;

        if (resource['phone'].timer and isTimer(resource['phone'].timer)) then 
            killTimer(resource['phone'].timer); 
            resource['phone'].timer = false; 
        end

        if (resource['phone'].sound and isElement(resource['phone'].sound)) then 
            destroyElement(resource['phone'].sound); 
            resource['phone'].sound = false; 
        end

        resource['phone'].timer = setTimer(
            function() 
                if (resource['phone'].sound and isElement(resource['phone'].sound)) then 
                    destroyElement(resource['phone'].sound); 
                end 
                
                triggerServerEvent("Phone System >> Hang up call", resourceRoot, localPlayer, resource['phone'].data); 
                local som = playSound("assets/archives/sounds/hang_up.mp3", false);
                resource['phone'].timer = false;
                resource['phone'].data = {}; 
                resource.window = "inicio"; 
                setSoundVolume(som, 0.3);
            end
        , 30 * 1000, 1);

        resource['phone'].sound = playSound("assets/archives/sounds/calling.mp3", true);
        setSoundVolume(resource['phone'].sound, 0.3);
        return;
    end
);

addEvent("Phone System >> Accept player call", true);
addEventHandler("Phone System >> Accept player call", resourceRoot,
    function()
        resource['phone'].tickCount = getTickCount();
        resource.window = "[call 03] phone";

        if (resource['phone'].timer and isTimer(resource['phone'].timer)) then 
            killTimer(resource['phone'].timer); 
            resource['phone'].timer = false; 
        end

        if (resource['phone'].sound and isElement(resource['phone'].sound)) then 
            destroyElement(resource['phone'].sound); 
            resource['phone'].sound = false; 
        end

        -- Integración con sistema de voz: modo Llamada
        setElementData(localPlayer, "voice:Estado", { nombre = "Llamada", distancia = 5, color = {100, 200, 255} });
        setElementData(localPlayer, "phone:callMute", false);
        resource['phone'].callMute = false;
    end
);

-- Mute en llamada: si phone:callMute está activo, no transmitir voz al servidor
addEventHandler("onClientPlayerVoiceStart", root, function()
    if source == localPlayer and getElementData(localPlayer, "phone:callMute") == true then
        cancelEvent();
    end
end);

---- Nuevo SMS recibido (backend adapter) ----
addEvent("DGPhone:newSMS", true);
addEventHandler("DGPhone:newSMS", resourceRoot, function(senderNumber, senderName, message)
    local displayName = (senderName and #tostring(senderName) > 0) and tostring(senderName) or tostring(senderNumber or "Desconocido");
    local notifText = "Te llegó un nuevo mensaje de " .. displayName;
    triggerEvent("add:notification", localPlayer, notifText, "info", false);

    if (resource and resource.data and resource.data.apps and resource.data.apps.sms) then
        local myNum = tonumber(resource.data.apps.settings and resource.data.apps.settings.number or 0) or 0;
        table.insert(resource.data.apps.sms, 1, {
            tlf_receptor = myNum,
            tlf_emisor = tonumber(senderNumber) or senderNumber,
            msg = tostring(message or ""),
            fecha = os.date("%Y-%m-%d %H:%M:%S")
        });
        if (resource['whatsapp']) then
            resource['whatsapp'].chats = nil;
            resource['whatsapp'].scrollReady = false;
            if (resource['whatsapp'].currentChat and tostring(resource['whatsapp'].currentChat.number) == tostring(senderNumber)) then
                table.insert(resource['whatsapp'].currentChat.messages, { msg = tostring(message or ""), fromMe = false, fecha = os.date("%H:%M") });
                resource['whatsapp'].currentChat.msgHeights = nil;
                resource['whatsapp'].chatScrollPx = 99999;
            end
        end
    end

    local playMsgSound = true;
    if (resource and resource.data and resource.data.apps and resource.data.apps.settings) then
        playMsgSound = resource.data.apps.settings.sound ~= false;
    end
    if (playMsgSound) then
        local som = playSound("assets/archives/sounds/ring_message.mp3", false);
        if (som and isElement(som)) then setSoundVolume(som, 0.5); end
    end
end);

---- Call ended (backend adapter) ----
addEvent("DGPhone:receiveVehicles", true);
addEventHandler("DGPhone:receiveVehicles", resourceRoot, function(vehicles)
    if not resource then return end
    resource.garage = resource.garage or { list = {} };
    resource.garage.list = (vehicles and type(vehicles) == "table") and vehicles or {};
    if resource.window == "[home] garage" then
        resource['phone']['scroll'].list = resource.garage.list;
        resource['phone']['scroll'].offSet = 0;
        resource['phone']['scroll'].max = 4;
        functions.searchGarageBox();
    end
end);

addEvent("DGPhone:callEnded", true);
addEventHandler("DGPhone:callEnded", resourceRoot,
    function()
        if (resource['phone'].sound and isElement(resource['phone'].sound)) then destroyElement(resource['phone'].sound); resource['phone'].sound = false; end
        if (resource['phone'].timer and isTimer(resource['phone'].timer)) then killTimer(resource['phone'].timer); resource['phone'].timer = false; end
        resource['phone'].data = {};
        resource['phone'].callMute = nil;
        if (resource.window == "[call 01] phone" or resource.window == "[call 02] phone" or resource.window == "[call 03] phone") then
            resource.window = "inicio";
        end
        -- Restaurar modo Hablando al colgar
        setElementData(localPlayer, "voice:Estado", { nombre = "Hablando", distancia = 15, color = {255, 255, 255} });
        setElementData(localPlayer, "phone:callMute", false);
    end
);

----       ---- ----       ---- ----       ----
---- Banco ---- ---- Banco ---- ---- Banco ----
----       ---- ----       ---- ----       ----

addEvent("Phone System >> Bank >> Confirm transfer", true);
addEventHandler("Phone System >> Bank >> Confirm transfer", resourceRoot, 
    function(data, extract)
        resource['data']['apps']['bank'].extract = extract;
        resource['bank'].window = "success";
        resource['bank'].state = true;
        resource['bank'].data = data;
    end
);

----         ---- ----         ---- ----         ----
---- Fortune ---- ---- Fortune ---- ---- Fortune ----
----         ---- ----         ---- ----         ----

addEvent("Phone System >> Fortune Tiger >> Start roulette", true);
addEventHandler("Phone System >> Fortune Tiger >> Start roulette", resourceRoot,
    function()
        resource['fortune']['roullete'][1]:start(); 
        resource['fortune']['roullete'][2]:start(); 
        resource['fortune']['roullete'][3]:start();

        setTimer(
            function()
                triggerServerEvent("Phone System >> Fortune Tiger >> Verify result", resourceRoot, localPlayer, {resource['fortune']['roullete'][1]:getResult(), resource['fortune']['roullete'][2]:getResult(), resource['fortune']['roullete'][3]:getResult(), resource['fortune']['scroll']['list'][resource['fortune']['scroll'].selected]});
                killTimer(sourceTimer);
            end,
        1000, 1);
        return;
    end
);

addEvent("Phone System >> Fortune Tiger >> Send result", true);
addEventHandler("Phone System >> Fortune Tiger >> Send result", resourceRoot,
    function(cache)
        resource['fortune'].upper = {position = {0, 575}, tickCount = getTickCount()};
        resource['fortune'].last_win = cache.reward;
        resource['fortune'].window = "reward";
        resource['fortune'].state = true;
        return;
    end
);

----                 ---- ----                 ---- ----                 ----
---- Resource Events ---- ---- Resource Events ---- ---- Resource Events ----
----                 ---- ----                 ---- ----                 ----

functions.onPlayerClick = function(button, state, abX, abY)
    if (button == "left" and state == "down") then
        if (resource['transition']['alpha'][2] == 255) then
            if (resource.window == "bloqueio") then
                if (resource.activeButton == "lockscreen") then
                    local _, cY = getCursorPosition();
                    resource['lockscreen'].actual = (cY * screenH);
                    resource['lockscreen'].moving = true;
                end

            elseif (resource.window == "inicio") then
                if (resource.activeButton == "apps:ajustes") then
                    resource.loadings = getTickCount();
                    resource.window = "[load] ajustes";

                elseif (resource.activeButton == "apps:calculadora") then
                    resource.loadings = getTickCount();
                    resource.window = "[load] calculator";

                elseif (resource.activeButton == "apps:banco") then
                    resource.loadings = getTickCount();
                    resource.window = "[load] bank";

                elseif (resource.activeButton == "apps:telefone") then
                    resource.loadings = getTickCount();
                    resource.window = "[load] phone";

                elseif (resource.activeButton == "apps:contatos") then
                    resource['phone']['scroll'].list = resource['data']['apps'].contact;
                    functions.onCreateScrollbar(resource['phone']['scroll'].list, 271, 164, 3, 271, "vertical", 0, {background = {229, 229, 229}, barColor = {191, 191, 191}});
                    guiSetText(resource['libs']['edits'][1][2], "");
                    resource.loadings = getTickCount();
                    resource.window = "[load] contact";

                elseif (resource.activeButton == "apps:whatsapp") then
                    resource['whatsapp'] = nil;
                    resource['phone']['scroll'].offSet = 0;
                    resource['phone']['scroll'].element = false;
                    resource.loadings = getTickCount();
                    resource.window = "[load] whatsapp";

                elseif (resource.activeButton == "apps:fortune") then
                    resource.window = "[load] fortune tiger";
                    resource.loadings = getTickCount();

                elseif (resource.activeButton == "apps:garaje") then
                    resource.garage = resource.garage or { list = {} };
                    triggerServerEvent("DGPhone:requestVehicles", resourceRoot);
                    resource.loadings = getTickCount();
                    resource.window = "[load] garage";

                elseif (resource.activeButton == "apps:darkweb") then
                    DarkWebUI.openPhone(resource);

                elseif (resource.activeButton == "apps:camera") then
                    PhoneMedia.open(resource, "camera");

                elseif (resource.activeButton == "apps:galeria") then
                    PhoneMedia.open(resource, "photos");

                elseif (resource.activeButton == "apps:instagram") then
                    PhoneMedia.open(resource, "instagram");
                end

            ----             ---- ----             ---- ----             ----
            ---- Aplicativos ---- ---- Aplicativos ---- ---- Aplicativos ----
            ----             ---- ----             ---- ----             ----

            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----
            ---- Ajustes ---- ---- Ajustes ---- ---- Ajustes ----

            elseif (resource.window == "ajustes") then
                if (resource.activeButton == "footer") then
                    resource.windowSettings = {};
                    resource.window = "inicio";

                elseif (resource.activeButton == "ajustes:formatar") then
                    triggerServerEvent("Phone System >> Reset phone", resourceRoot, localPlayer);

                elseif (resource.activeButton == "ajustes:copiar") then
                    geral.cNotify(localPlayer, getSystemLanguage("messages", "settings", "copy number"), "info");
                    setClipboard(resource['data']['apps']['settings'].number);

                elseif (resource.activeButton == "ajustes:strange") then
                    resource['data']['apps']['settings'].strange = (not resource['data']['apps']['settings'].strange);

                elseif (resource.activeButton == "ajustes:sound") then
                    resource['data']['apps']['settings'].sound = (not resource['data']['apps']['settings'].sound);
                
                elseif (resource.activeButton == "ajustes:wallpaper") then
                    resource.windowSettings = {index = 1, window = 1, selected = 0};
                    resource.window = "[ajustes] wallpaper 01";
                end

            elseif (resource.window == "[ajustes] wallpaper 01") then
                if (resource.activeButton == "footer") then
                    resource.windowSettings = {};
                    resource.window = "inicio";
                
                elseif (resource.activeButton == "back") then
                    resource.window = "ajustes";

                elseif (resource.activeButton == "proceed") then
                    if (resource['windowSettings'].selected == 0) then
                        geral.cNotify(localPlayer, getSystemLanguage("messages", "settings", "wallpaper not selected"), "warning");
                        return;
                    end

                    resource.window = "[ajustes] wallpaper 02";
                    return;

                elseif (resource.activeButton == "previous") then
                    if (resource['windowSettings'].index <= 1) then
                        resource['windowSettings'].index = #system['attributes'].wallpapers;
                        return;
                    end

                    resource['windowSettings'].index = (resource['windowSettings'].index - 1);
                    return;

                elseif (resource.activeButton == "next") then
                    if (resource['windowSettings'].index >= #system['attributes'].wallpapers) then
                        resource['windowSettings'].index = 1;
                        return;
                    end

                    resource['windowSettings'].index = (resource['windowSettings'].index + 1);
                    return;

                elseif (resource.activeButton == "wallpaper") then
                    resource['windowSettings'].selected = resource['windowSettings'].index;
                end

            elseif (resource.window == "[ajustes] wallpaper 02") then
                if (resource.activeButton == "footer") then
                    resource.windowSettings = {};
                    resource.window = "inicio";
                
                elseif (resource.activeButton == "back") then
                    resource.windowSettings = {index = 1, window = 1, selected = 0};
                    resource.window = "[ajustes] wallpaper 01";

                elseif (resource.activeButton == "apply") then
                    resource['data']['wallpaper'][resource['windowSettings'].window] = (resource['windowSettings'].selected < 10 and "0"..(resource['windowSettings'].selected) or tostring(resource['windowSettings'].selected));
                    geral.cNotify(localPlayer, getSystemLanguage("messages", "settings", "applied wallpaper"), "success");
                    resource.window = "ajustes";

                elseif (resource.activeButton == "window:01") then
                    resource['windowSettings'].window = 1;

                elseif (resource.activeButton == "window:02") then
                    resource['windowSettings'].window = 2;
                end
            

            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----
            ---- Calculadora ---- ---- Calculadora ---- ---- Calculadora ----

            elseif (resource.window == "calculator") then
                if (resource.activeButton == "footer") then
                    resource.calculator = {actualValue = "", operation = false, lastValue = false};
                    resource.windowSettings = {};
                    resource.window = "inicio";

                elseif (resource.activeButton == "symbol:ac") then
                    resource.calculator = {actualValue = "", operation = false, lastValue = false};

                elseif (resource.activeButton == "symbol:c") then
                    resource['calculator'].actualValue = "";

                elseif (resource.activeButton == "symbol:%") then
                    resource['calculator'].operation = "porcentagem";

                elseif (resource.activeButton == "symbol:÷") then
                    resource['calculator'].operation = "divisao";

                elseif (resource.activeButton == "symbol:x") then
                    resource['calculator'].operation = "multiplicacao";

                elseif (resource.activeButton == "symbol:-") then
                    resource['calculator'].operation = "subtracao";

                elseif (resource.activeButton == "symbol:+") then
                    resource['calculator'].operation = "adicao";

                elseif (resource.activeButton == "symbol:.") then
                    if (string.sub(resource['calculator'].actualValue, string.len(resource['calculator'].actualValue)) == ".") then
                        return;
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue)..".";

                elseif (resource.activeButton == "number:09") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."9";
                    return;
                
                elseif (resource.activeButton == "number:08") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."8";
                    return;
                
                elseif (resource.activeButton == "number:07") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."7";
                    return;
                
                elseif (resource.activeButton == "number:06") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."6";
                    return;
                
                elseif (resource.activeButton == "number:05") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."5";
                    return;
                
                elseif (resource.activeButton == "number:04") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."4";
                    return;
                
                elseif (resource.activeButton == "number:03") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."3";
                    return;
                
                elseif (resource.activeButton == "number:02") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end

                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."2";
                    return;

                elseif (resource.activeButton == "number:01") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end
                
                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."1";
                    return;

                elseif (resource.activeButton == "number:00") then
                    if (not resource['calculator'].lastValue and resource['calculator'].operation) then
                        resource['calculator'].lastValue = resource['calculator'].actualValue;
                        resource['calculator'].actualValue = "";
                    end
                
                    resource['calculator'].actualValue = (resource['calculator'].actualValue).."0";
                    return;

                elseif (resource.activeButton == "symbol:=") then
                    if (resource['calculator'].lastValue and resource['calculator'].operation and resource['calculator'].actualValue) then
                        resource['calculator'].actualValue = tonumber(resource['calculator'].actualValue); resource['calculator'].lastValue = tonumber(resource['calculator'].lastValue);
                        if (resource['calculator'].operation == "porcentagem") then
                            resource['calculator'].actualValue = (resource['calculator'].lastValue * (resource['calculator'].actualValue / 100));
                            resource['calculator'].operation = false;
                            resource['calculator'].lastValue = false;

                        elseif (resource['calculator'].operation == "divisao") then
                            resource['calculator'].actualValue = (resource['calculator'].lastValue / resource['calculator'].actualValue);
                            resource['calculator'].operation = false;
                            resource['calculator'].lastValue = false;

                        elseif (resource['calculator'].operation == "multiplicacao") then
                            resource['calculator'].actualValue = (resource['calculator'].lastValue * resource['calculator'].actualValue);
                            resource['calculator'].operation = false;
                            resource['calculator'].lastValue = false;

                        elseif (resource['calculator'].operation == "subtracao") then
                            resource['calculator'].actualValue = (resource['calculator'].lastValue - resource['calculator'].actualValue);
                            resource['calculator'].operation = false;
                            resource['calculator'].lastValue = false;

                        elseif (resource['calculator'].operation == "adicao") then
                            resource['calculator'].actualValue = (resource['calculator'].lastValue + resource['calculator'].actualValue);
                            resource['calculator'].operation = false;
                            resource['calculator'].lastValue = false;
                        end
                    end
                end
           
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            ---- Banco ---- ---- Banco ---- ---- Banco ----
            
            elseif (resource.window == "[home] bank") then   
                functions.blurPhoneEdits(1, 2);

                if (not resource['bank'].state) then
                    if (resource.activeButton == "footer") then
                        resource.windowSettings = {};
                        resource.window = "inicio";

                    elseif (resource.activeButton == "eye") then
                        resource['data']['apps']['bank'].view = (not resource['data']['apps']['bank'].view);

                    elseif (resource.activeButton == "transfer") then
                        if (resource['bank'].state) then
                            return;
                        end

                        resource['bank'].upper = {position = {0, 575}, tickCount = getTickCount()};
                        resource['bank'].window = "home";
                        resource['bank'].state = true;
                        resource['bank'].data = {};

                    elseif (resource.activeButton == "extract") then
                        if (resource['bank'].state) then
                            return;
                        end

                        resource.window = "[extract] bank";
                    end
                else
                    if (resource['bank'].window == "home") then
                        if (resource.activeButton == "back") then
                            resource['bank'].upper = {position = {575, 0}, tickCount = getTickCount()};
                            setTimer(function() resource['bank'].state = false; end, 400, 1);

                        elseif (resource.activeButton == "price") then
                            functions.focusPhoneEdit(1, 9);

                        elseif (resource.activeButton == "next") then
                            if (guiGetText(resource['libs']['edits'][1][2]):len() <= 2) then
                                geral.cNotify(localPlayer, getSystemLanguage("messages", "bank", "price not entered"), "warning");
                                return;
                            end

                            if (not tonumber(guiGetText(resource['libs']['edits'][1][2])) or tonumber(guiGetText(resource['libs']['edits'][1][2])) < 100) then
                                geral.cNotify(localPlayer, getSystemLanguage("messages", "bank", "price not entered"), "warning");
                                return;
                            end

                            resource['bank'].window = "id";
                            return;
                        end

                    elseif (resource['bank'].window == "id") then
                        if (resource.activeButton == "back") then
                            resource['bank'].window = "home";

                        elseif (resource.activeButton == "id") then
                            functions.focusPhoneEdit(2, 9);

                        elseif (resource.activeButton == "next") then
                            if (guiGetText(resource['libs']['edits'][2][2]):len() <= 0) then
                                geral.cNotify(localPlayer, getSystemLanguage("messages", "bank", "id not entered"), "warning");
                                return;
                            end

                            if (not tonumber(guiGetText(resource['libs']['edits'][2][2]))) then
                                geral.cNotify(localPlayer, getSystemLanguage("messages", "bank", "id not entered"), "warning");
                                return;
                            end

                            triggerServerEvent("Phone System >> Bank >> Transfer", resourceRoot, localPlayer, {price = tonumber(guiGetText(resource['libs']['edits'][1][2])), id = tonumber(guiGetText(resource['libs']['edits'][2][2]))});
                            guiSetText(resource['libs']['edits'][1][2], ""); guiSetText(resource['libs']['edits'][2][2], "");
                            resource['bank'].window = "home";
                            return;
                        end

                    elseif (resource['bank'].window == "success") then
                        if (resource.activeButton == "next") then
                            resource['bank'].upper = {position = {575, 0}, tickCount = getTickCount()};
                            setTimer(function() resource['bank'].state = false; end, 400, 1);
                        end
                    end
                end 

            elseif (resource.window == "[extract] bank") then
                if (resource.activeButton == "footer") then
                    resource.windowSettings = {};
                    resource.window = "inicio";

                elseif (resource.activeButton == "back") then
                    resource.window = "[home] bank";
                end

            elseif (resource.window == "[home] whatsapp") then
                if (resource.activeButton == "footer") then
                    resource.windowSettings = {};
                    resource.window = "inicio";

                elseif (resource.activeButton == "whatsapp:newChat") then
                    resource['whatsapp'].selectingNew = true;
                    resource['whatsapp'].scrollReady = false;
                    resource['phone']['scroll'].offSet = 0;

                elseif (resource.activeButton == "whatsapp:backSelect") then
                    resource['whatsapp'].selectingNew = false;
                    resource['whatsapp'].scrollReady = false;
                    resource['phone']['scroll'].offSet = 0;

                elseif (resource.activeButton and type(resource.activeButton) == "string" and resource.activeButton:match("^whatsapp:(%d+)$")) then
                    local idx = tonumber(resource.activeButton:match("^whatsapp:(%d+)$"));
                    if (idx and resource['phone']['scroll']['list'] and resource['phone']['scroll']['list'][idx]) then
                        local chat = resource['phone']['scroll']['list'][idx];
                        if (resource['whatsapp'].selectingNew) then
                            resource['whatsapp'].selectingNew = false;
                            resource['whatsapp'].scrollReady = false;
                            resource['whatsapp'].currentChat = { name = chat.name, number = chat.number, messages = {}, msgHeights = nil };
                            resource['whatsapp'].chatScrollPx = 0;
                            guiSetText(resource['libs']['edits'][1][2], "");
                            resource.window = "[chat] whatsapp";
                        else
                        local myNum = tonumber(resource['data']['apps'].settings.number) or 0;
                        local otherNum = tonumber(chat.number) or 0;
                        local msgs = {};
                        for _, s in ipairs(resource['data']['apps'].sms or {}) do
                            local em = tonumber(s.tlf_emisor);
                            local re = tonumber(s.tlf_receptor);
                            if ((em == myNum and re == otherNum) or (em == otherNum and re == myNum)) then
                                table.insert(msgs, { msg = tostring(s.msg or ""), fromMe = (em == myNum), fecha = tostring(s.fecha or "") });
                            end
                        end
                        for i = 1, math.floor(#msgs / 2) do
                            msgs[i], msgs[#msgs - i + 1] = msgs[#msgs - i + 1], msgs[i];
                        end
                        local font = resource['libs']['fonts'][8];
                        local function fmtF(f)
                            if (not f or #f < 1) then return ""; end
                            local y, mo, d, h, mi = f:match("^(%d+)-(%d+)-(%d+)%s+(%d+):(%d+)");
                            if (y and mo and d and h and mi) then return d.."/"..mo.." "..h..":"..mi; end
                            local h, mi = f:match("(%d+):(%d+)");
                            return (h and mi) and (h..":"..mi) or f:sub(1, 16);
                        end
                        local textW = 114;
                        local scaleFact = screenScale * PHONE_SIZE;
                        local msgHeights = {};
                        local totalH = 0;
                        for i = 1, #msgs do
                            local m = msgs[i];
                            if (m and m.msg and #m.msg > 0) then
                                local tw, th = dxGetTextSize(m.msg, functions.respC(textW), 0.82, 0.82, font, true, false);
                                local extra = (#fmtF(m.fecha) > 0) and 12 or 0;
                                local h = (type(th) == "number") and math.max(18, (th + 10 + extra) / scaleFact) or 24;
                                msgHeights[i] = h;
                                totalH = totalH + h + 4;
                            else
                                msgHeights[i] = 0;
                            end
                        end
                        resource['whatsapp'].currentChat = { name = chat.name, number = chat.number, messages = msgs, msgHeights = msgHeights };
                        resource['whatsapp'].chatScrollPx = math.max(0, totalH - 390);
                        guiSetText(resource['libs']['edits'][1][2], "");
                        resource.window = "[chat] whatsapp";
                        end
                    end
                end

            elseif (resource.window == "[chat] whatsapp") then
                if (resource.activeButton == "footer") then
                    functions.blurPhoneEdits(1);
                    resource.windowSettings = {};
                    resource.window = "inicio";

                elseif (resource.activeButton == "chat:back") then
                    functions.blurPhoneEdits(1);
                    resource.window = "[home] whatsapp";

                elseif (resource.activeButton == "chat:input") then
                    functions.focusPhoneEdit(1, 500);

                elseif (resource.activeButton == "chat:send") then
                    local msg = (guiGetText(resource['libs']['edits'][1][2]) or ""):gsub("^%s+", ""):gsub("%s+$", "");
                    if (#msg > 0 and resource['whatsapp'] and resource['whatsapp'].currentChat) then
                        local myNum = resource['data']['apps'].settings.number;
                        local targetNum = resource['whatsapp'].currentChat.number;
                        if (myNum and targetNum) then
                            triggerServerEvent("DGPhone:sendSMS", resourceRoot, tostring(myNum), tostring(targetNum), msg);
                            table.insert(resource['whatsapp'].currentChat.messages, { msg = msg, fromMe = true, fecha = os.date("%Y-%m-%d %H:%M:%S") });
                            resource['whatsapp'].currentChat.msgHeights = nil;
                            resource['whatsapp'].chatScrollPx = 99999;
                            if (resource.data and resource.data.apps and resource.data.apps.sms) then
                                table.insert(resource.data.apps.sms, 1, { tlf_receptor = tonumber(targetNum), tlf_emisor = tonumber(myNum), msg = msg, fecha = os.date("%Y-%m-%d %H:%M:%S") });
                            end
                            guiSetText(resource['libs']['edits'][1][2], "");
                            functions.blurPhoneEdits(1);
                        end
                    end
                end
           
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----
            ---- Telefone ---- ---- Telefone ---- ---- Telefone ----

            elseif (resource.window == "[home] phone") then
                if (resource.activeButton == "footer") then
                    resource.windowSettings = {};
                    resource.window = "inicio";

                elseif (resource.activeButton == "number:00") then
                    resource['phone'].text = (resource['phone'].text).."0";

                elseif (resource.activeButton == "number:01") then
                    resource['phone'].text = (resource['phone'].text).."1";

                elseif (resource.activeButton == "number:02") then
                    resource['phone'].text = (resource['phone'].text).."2";

                elseif (resource.activeButton == "number:03") then
                    resource['phone'].text = (resource['phone'].text).."3";

                elseif (resource.activeButton == "number:04") then
                    resource['phone'].text = (resource['phone'].text).."4";

                elseif (resource.activeButton == "number:05") then
                    resource['phone'].text = (resource['phone'].text).."5";

                elseif (resource.activeButton == "number:06") then
                    resource['phone'].text = (resource['phone'].text).."6";

                elseif (resource.activeButton == "number:07") then
                    resource['phone'].text = (resource['phone'].text).."7";

                elseif (resource.activeButton == "number:08") then
                    resource['phone'].text = (resource['phone'].text).."8";

                elseif (resource.activeButton == "number:09") then
                    resource['phone'].text = (resource['phone'].text).."9";

                elseif (resource.activeButton == "symbol:-") then
                    if (string.sub(resource['phone'].text, string.len(resource['phone'].text)) == "-") then
                        return;
                    end

                    resource['phone'].text = (resource['phone'].text).."-";

                elseif (resource.activeButton == "symbol:#") then
                    if (string.sub(resource['phone'].text, string.len(resource['phone'].text)) == "#") then
                        return;
                    end

                    resource['phone'].text = (resource['phone'].text).."#";

                elseif (resource.activeButton == "eraser") then
                    resource['phone'].text = resource['phone'].text:sub(1, -2);

                elseif (resource.activeButton == "contact:window") then
                    resource['phone']['scroll'].list = resource['data']['apps'].contact;
                    functions.onCreateScrollbar(resource['phone']['scroll'].list, 271, 164, 3, 271, "vertical", 0, {background = {229, 229, 229}, barColor = {191, 191, 191}});
                    guiSetText(resource['libs']['edits'][1][2], "");
                    resource.window = "[home] contact";

                elseif (resource.activeButton == "phone") then
                    if (resource['phone'].text:len() < 6) then
                        geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "this phone number not inserted"), "warning");
                        return;
                    end

                    triggerServerEvent("Phone System >> Call to player", resourceRoot, localPlayer, {name = false, number = resource['phone'].text});
                    return;
                end    

            elseif (resource.window == "[call 01] phone") then
                if (resource.activeButton == "off:button") then
                    if (resource['phone'].sound and isElement(resource['phone'].sound)) then destroyElement(resource['phone'].sound); end
                    if (resource['phone'].timer and isTimer(resource['phone'].timer)) then killTimer(resource['phone'].timer); end
                    triggerServerEvent("Phone System >> Hang up call", resourceRoot, localPlayer, resource['phone'].data);
                    local som = playSound("assets/archives/sounds/hang_up.mp3", false);
                    resource['phone'].data = {};
                    resource.window = "inicio";
                    setSoundVolume(som, 0.3);
                end

            elseif (resource.window == "[call 02] phone") then
                if (resource.activeButton == "off:button") then
                    if (resource['phone'].timer and isElement(resource['phone'].sound)) then destroyElement(resource['phone'].sound); end
                    if (resource['phone'].timer and isTimer(resource['phone'].timer)) then killTimer(resource['phone'].timer); end
                    triggerServerEvent("Phone System >> Recuse call", resourceRoot, localPlayer, resource['phone'].data);
                    local som = playSound("assets/archives/sounds/hang_up.mp3", false);
                    resource['phone'].data = {};
                    resource.window = "inicio";
                    setSoundVolume(som, 0.3);

                elseif (resource.activeButton == "on:button") then
                    if (resource['phone'].timer and isElement(resource['phone'].sound)) then destroyElement(resource['phone'].sound); end
                    if (resource['phone'].timer and isTimer(resource['phone'].timer)) then killTimer(resource['phone'].timer); end
                    triggerServerEvent("Phone System >> Accept call", resourceRoot, localPlayer, resource['phone'].data);
                    resource['phone'].tickCount = getTickCount();
                    resource.window = "[call 03] phone";
                end

            elseif (resource.window == "[call 03] phone") then
                if (resource.activeButton == "off:button") then
                    if (resource['phone'].sound and isElement(resource['phone'].sound)) then destroyElement(resource['phone'].sound); end
                    if (resource['phone'].timer and isTimer(resource['phone'].timer)) then killTimer(resource['phone'].timer); end
                    triggerServerEvent("Phone System >> Hang up call", resourceRoot, localPlayer, resource['phone'].data);
                    local som = playSound("assets/archives/sounds/hang_up.mp3", false);
                    resource['phone'].data = {};
                    resource.window = "inicio";
                    setSoundVolume(som, 0.3);

                elseif (resource.activeButton == "mute:button") then
                    resource['phone'].callMute = not (resource['phone'].callMute == true);
                    setElementData(localPlayer, "phone:callMute", resource['phone'].callMute);
                    triggerServerEvent("Phone System >> Mute call", resourceRoot, localPlayer, resource['phone'].callMute);
                end

            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----
            ---- Contato ---- ---- Contato ---- ---- Contato ----

            elseif (resource.window == "[home] contact") then
                functions.blurPhoneEdits(1, 2, 3);
                if (isEventHandlerAdded("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchEditBox)) then 
                    removeEventHandler("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchEditBox); 
                end

                if (not resource['phone']['sub_panel'].state) then
                    if (resource.activeButton == "footer") then
                        resource.windowSettings = {};
                        resource.window = "inicio";
                    
                    elseif (resource.activeButton == "phone:window") then
                        resource.window = "[home] phone";

                    elseif (resource.activeButton == "search") then
                        if (functions.focusPhoneEdit(1, 7)) then
                            if (not isEventHandlerAdded("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchEditBox)) then 
                                addEventHandler("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchEditBox); 
                            end
                        end

                    elseif (resource.activeButton == "add") then
                        resource['phone']['sub_panel'].upper = {position = {0, 575}, tickCount = getTickCount()};
                        resource['phone']['sub_panel'].window = "home";
                        resource['phone']['sub_panel'].state = true;
                        return;
                    else
                        for i = (1 + resource['phone']['scroll'].offSet), math.min(#resource['phone']['scroll'].list, (resource['phone']['scroll'].max + resource['phone']['scroll'].offSet)) do
                            if (resource.activeButton == "contact:"..(i)) then
                                resource['phone']['scroll'].selected = i;
                                resource.window = "[view] contact";
                                break;
                            end
                        end
                    end
                else
                    if (resource.activeButton == "cancel") then
                        resource['phone']['sub_panel'].upper = {position = {575, 0}, tickCount = getTickCount()};

                        setTimer(
                            function()
                                resource['phone']['sub_panel'].state = false;
                            end
                        , 250, 1);

                    elseif (resource.activeButton == "save") then
                        if (guiGetText(resource['libs']['edits'][2][2]):len() == 0) then
                            geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "name not entered"), "warning");
                            return;
                        end

                        if (guiGetText(resource['libs']['edits'][3][2]):len() == 0) then
                            geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "number not entered"), "warning");
                            return;
                        end

                        triggerServerEvent("Phone System >> Contact >> Verify contact", resourceRoot, localPlayer, "add", {['name'] = guiGetText(resource['libs']['edits'][2][2]), ['number'] = guiGetText(resource['libs']['edits'][3][2])}, resource.data);
                        guiSetText(resource['libs']['edits'][2][2], ""); guiSetText(resource['libs']['edits'][3][2], "");
                        return;

                    elseif (resource.activeButton == "name") then
                        functions.focusPhoneEdit(2, 18);

                    elseif (resource.activeButton == "number") then
                        functions.focusPhoneEdit(3, 7);
                    end
                end

            elseif (resource.window == "[view] contact") then
                local contact = resource['phone']['scroll']['list'][resource['phone']['scroll'].selected];

                if (not resource['phone']['sub_panel'].state) then
                    if (resource.activeButton == "copy") then
                        geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "number coppied"), "info");
                        setClipboard(contact.number);

                    elseif (resource.activeButton == "footer") then
                        resource.windowSettings = {};
                        resource.window = "inicio";

                    elseif (resource.activeButton == "back") then
                        resource['phone']['scroll'].selected = 0;
                        resource.window = "[home] contact";

                    elseif (resource.activeButton == "call") then
                        -- Solo mostrar modal "Enviar Llamado" para servicios (médico, policía, mecánico, staff)
                        local serviceIcons = { medic = true, police = true, mechanic = true, staff = true };
                        if (serviceIcons[contact.icon]) then
                            resource['phone']['sub_panel'].upper = {position = {0, 575}, tickCount = getTickCount()};
                            resource['phone']['sub_panel'].window = "chamado";
                            guiSetText(resource['libs']['edits'][2][2], ""); 
                            resource['phone']['sub_panel'].state = true;
                            return;
                        end

                        -- Contactos normales: iniciar llamada directamente
                        triggerServerEvent("Phone System >> Call to player", resourceRoot, localPlayer, resource['phone']['scroll']['list'][resource['phone']['scroll'].selected]);

                    elseif (resource.activeButton == "msg") then
                        resource['whatsapp'] = resource['whatsapp'] or { chats = {}, scrollReady = false };
                        resource['whatsapp'].currentChat = { name = contact.name, number = contact.number, messages = {}, msgHeights = nil };
                        resource['whatsapp'].chatScrollPx = 0;
                        guiSetText(resource['libs']['edits'][1][2], "");
                        resource.window = "[chat] whatsapp";

                    elseif (resource.activeButton == "trash") then
                        if (not contact.deleted) then
                            geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "this contact cannot be modified"), "warning");
                            return;
                        end

                        resource['phone']['sub_panel'].upper = {position = {0, 575}, tickCount = getTickCount()};
                        resource['phone']['sub_panel'].window = "delete";
                        resource['phone']['sub_panel'].state = true;

                    elseif (resource.activeButton == "edit") then
                        if (not contact.deleted) then
                            geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "this contact cannot be modified"), "warning");
                            return;
                        end

                        resource['phone']['sub_panel'].upper = {position = {0, 575}, tickCount = getTickCount()};
                        guiSetText(resource['libs']['edits'][3][2], contact.number);
                        guiSetText(resource['libs']['edits'][2][2], contact.name); 
                        resource['phone']['sub_panel'].window = "edit";
                        resource['phone']['sub_panel'].state = true;
                    end
                else
                    if (resource['phone']['sub_panel'].window == "edit") then
                        if (resource.activeButton == "cancel") then
                            resource['phone']['sub_panel'].upper = {position = {575, 0}, tickCount = getTickCount()};
                            setTimer(function() resource['phone']['sub_panel'].state = false; end, 250, 1);

                        elseif (resource.activeButton == "save") then
                            if (guiGetText(resource['libs']['edits'][2][2]):len() == 0) then
                                geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "name not entered"), "warning");
                                return;
                            end

                            if (guiGetText(resource['libs']['edits'][3][2]):len() == 0) then
                                geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "number not entered"), "warning");
                                return;
                            end

                            triggerServerEvent("Phone System >> Contact >> Verify contact", resourceRoot, localPlayer, "edit", {['name'] = guiGetText(resource['libs']['edits'][2][2]), ['number'] = guiGetText(resource['libs']['edits'][3][2])}, resource.data);
                            return;

                        elseif (resource.activeButton == "name") then
                            functions.focusPhoneEdit(2, 18);

                        elseif (resource.activeButton == "number") then
                            functions.focusPhoneEdit(3, 7);
                        end

                    elseif (resource['phone']['sub_panel'].window == "delete") then
                        if (resource.activeButton == "cancel") then
                            resource['phone']['sub_panel'].upper = {position = {575, 0}, tickCount = getTickCount()};
                            setTimer(function() resource['phone']['sub_panel'].state = false; end, 250, 1);

                        elseif (resource.activeButton == "delete") then
                            local index = 0;
                            for k, v in ipairs(resource['data']['apps'].contact) do
                                if (v.name == contact.name) then
                                    table.remove(resource['data']['apps'].contact, k);
                                    break;
                                end
                            end

                            resource['phone']['scroll'].list = resource['data']['apps'].contact;
                            guiSetText(resource['libs']['edits'][1][2], "");
                            resource['phone']['sub_panel'].state = false;
                            resource['phone']['scroll'].selected = 0;
                            resource['phone']['scroll'].offSet = 0;
                            resource.window = "[home] contact";
                            return;
                        end

                    elseif (resource['phone']['sub_panel'].window == "chamado") then
                        functions.blurPhoneEdits(2);
                        if (resource.activeButton == "cancel") then
                            resource['phone']['sub_panel'].upper = {position = {575, 0}, tickCount = getTickCount()};
                            setTimer(function() resource['phone']['sub_panel'].state = false; end, 250, 1);

                        elseif (resource.activeButton == "save") then
                            if (guiGetText(resource['libs']['edits'][2][2]):len() < 5) then
                                geral.cNotify(localPlayer, getSystemLanguage("messages", "telephone", "the reason not inserted"), "info");
                                return;
                            end

                            triggerServerEvent("Phone System >> Call to service", resourceRoot, localPlayer, resource['phone']['scroll']['list'][resource['phone']['scroll'].selected], guiGetText(resource['libs']['edits'][2][2]));
                            resource['phone']['sub_panel'].upper = {position = {575, 0}, tickCount = getTickCount()};
                            setTimer(function() resource['phone']['sub_panel'].state = false; end, 250, 1);
                            
                        elseif (resource.activeButton == "name") then
                            functions.focusPhoneEdit(2, 85);
                        end
                    end
                end
            
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            ---- Garaje ---- ---- Garaje ---- ---- Garaje ----
            elseif (resource.window == "[home] darkweb") then
                if (DarkWebUI.handleClick(resource.activeButton, resource, functions)) then
                    return;
                end

            elseif (resource.window == "[home] camera" or resource.window == "[home] photos" or resource.window == "[home] instagram") then
                if (PhoneMedia.handleClick(resource.activeButton, resource)) then
                    return;
                end

            elseif (resource.window == "[load] camera" or resource.window == "[load] photos" or resource.window == "[load] instagram") then
                if (resource.activeButton == "footer") then
                    if (PhoneMedia and PhoneMedia.shutdown) then PhoneMedia.shutdown(); end
                    resource.window = "inicio";
                    return;
                end

            elseif (resource.window == "[home] garage") then
                if (resource.activeButton == "garage:back" or resource.activeButton == "footer") then
                    if (isEventHandlerAdded("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchGarageBox)) then
                        removeEventHandler("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchGarageBox);
                    end
                    guiSetText(resource['libs']['edits'][1][2], "");
                    functions.blurPhoneEdits(1);
                    resource['phone']['scroll'].max = 8;
                    resource.window = "inicio";
                elseif (resource.activeButton == "garage:search") then
                    if (functions.focusPhoneEdit(1, 20)) then
                        if (not isEventHandlerAdded("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchGarageBox)) then
                            addEventHandler("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchGarageBox);
                        end
                    end
                else
                    functions.blurPhoneEdits(1);
                    local glist = resource.garage and resource.garage.list or {};
                    for idx = 1, #glist do
                        local v = glist[idx];
                        local vehId = v.vehicleID or v.id or 0;
                        local garaje = v.garaje;
                        local inactivo = v.inactivo;
                        local inGarage = (garaje == 1 or garaje == "1" or garaje == true or inactivo == 1 or inactivo == "1" or inactivo == true);
                        if resource.activeButton == "garage:request:"..vehId then
                            triggerServerEvent("DGPhone:requestVehicleFromGarage", resourceRoot, vehId);
                            break;
                        elseif resource.activeButton == "garage:spawn:"..vehId then
                            triggerServerEvent("DGPhone:spawnVehicle", resourceRoot, vehId);
                            break;
                        end
                    end
                end

            ---- Fortune ---- ---- Fortune ---- ---- Fortune ----
            elseif (resource.window == "[load] fortune tiger") then
                if (resource.activeButton == "footer") then
                    resource.windowSettings = {};
                    resource.window = "inicio";

                elseif (resource.activeButton == "button") then
                    local list = {};
                    for k, v in pairs(system['attributes']['fortune_tiger'].percentages) do
                        list[#list + 1] = {name = k, percent = v};
                    end

                    resource['fortune']['roullete'][3] = Roulette(list, functions.respC(203), functions.respY(207), 60, 60, 2000, 20);
                    resource['fortune']['roullete'][2] = Roulette(list, functions.respC(130), functions.respY(207), 60, 60, 1500, 20);
                    resource['fortune']['roullete'][1] = Roulette(list, functions.respC(57), functions.respY(207), 60, 60, 1000, 20);
                    resource['fortune'].sound = playSound("assets/archives/sounds/fortune/background.mp3", true);
                    setSoundVolume(resource['fortune'].sound, 0.4);
                    resource.window = "[home] fortune tiger";
                    return;
                end

            elseif (resource.window == "[home] fortune tiger") then
                if (not resource['fortune'].state) then
                    if (resource.activeButton == "footer") then
                        if (resource['fortune']['roullete'][1] and resource['fortune']['roullete'][1]:isStarted() or resource['fortune']['roullete'][2] and resource['fortune']['roullete'][2]:isStarted() or resource['fortune']['roullete'][3] and resource['fortune']['roullete'][3]:isStarted()) then
                            return;
                        end

                        if (resource['fortune'].sound and isElement(resource['fortune'].sound)) then 
                            destroyElement(resource['fortune'].sound); 
                        end
                        
                        resource.windowSettings = {};
                        resource.window = "inicio";
                        
                    elseif (resource.activeButton == "aposta") then
                        resource['fortune']['scroll'].list = system['attributes']['fortune_tiger'].bets;
                        resource['fortune'].upper = {position = {0, 575}, tickCount = getTickCount()};
                        resource['fortune']['scroll'].selected = 0;
                        resource['fortune']['scroll'].offSet = 0;
                        resource['fortune'].window = "home";
                        resource['fortune'].state = true;

                    elseif (resource.activeButton == "buttonRoullete") then
                        if (resource['fortune']['scroll'].selected == 0) then
                            geral.cNotify(localPlayer, getSystemLanguage("messages", "fortune", "bet not selected"), "warning");
                            return;
                        end

                        if (resource['fortune']['roullete'][1]:isStarted() or resource['fortune']['roullete'][2]:isStarted() or resource['fortune']['roullete'][3]:isStarted()) then
                            geral.cNotify(localPlayer, getSystemLanguage("messages", "fortune", "wait for the spin to finish before you start another one"), "info");
                            return;
                        end
                        
                        triggerServerEvent("Phone System >> Fortune Tiger >> Verify roulette", resourceRoot, localPlayer, resource['fortune']['scroll']['list'][resource['fortune']['scroll'].selected]);
                        return;
                    end
                else
                    if (resource.activeButton == "back") then
                        resource['fortune'].upper = {position = {575, 0}, tickCount = getTickCount()};
                        setTimer(function() resource['fortune'].state = false; end, 300, 1);

                    elseif (resource.activeButton == "footer") then
                        resource['fortune'].upper = {position = {575, 0}, tickCount = getTickCount()};
                        setTimer(function() resource['fortune'].state = false; end, 300, 1);  

                    elseif (resource.activeButton == "maxbet") then
                        resource['fortune']['scroll'].selected = #resource['fortune']['scroll'].list;

                    elseif (resource.activeButton == "confirm") then
                        if (resource['fortune']['scroll'].selected == 0) then
                            geral.cNotify(localPlayer, getSystemLanguage("messages", "fortune", "bet not selected"), "warning");
                            return;
                        end

                        resource['fortune'].aposta = resource['fortune']['scroll']['list'][resource['fortune']['scroll'].selected];
                        resource['fortune'].upper = {position = {575, 0}, tickCount = getTickCount()};
                        setTimer(function() resource['fortune'].state = false; end, 300, 1);  
                        return;
                    else
                        for i = (1 + resource['fortune']['scroll'].offSet), math.min(#resource['fortune']['scroll'].list, (resource['fortune']['scroll'].max + resource['fortune']['scroll'].offSet)) do
                            if (resource.activeButton == "scroll:"..(i)) then
                                resource['fortune']['scroll'].selected = i;
                                break;
                            end
                        end
                    end
                end
            end
        end

    elseif (button == "left" and state == "up") then
        if (resource['lockscreen'].moving) then
            resource['lockscreen'].moving = false;
            resource['lockscreen'].offSet = 493;
            return;
        end
    end
end

functions.onPlayerKey = function(button, state)
    if (resource['transition']['alpha'][2] == 255) then
        if (button == "backspace" and state) then
            if (resource.window == "[call 01] phone" or resource.window == "[call 02] phone" or resource.window == "[call 03] phone") then
                return;
            end

            if (functions.isEditBoxActive()) then
                return;
            end

            triggerEvent("Phone System >> Manager render", resourceRoot, false);
            return;

        elseif (button == system['attributes']['open'].key and state) then
            if (resource.window == "[call 01] phone" or resource.window == "[call 02] phone" or resource.window == "[call 03] phone") then
                return;
            end

            if (functions.isEditBoxActive()) then
                return;
            end

            triggerEvent("Phone System >> Manager render", resourceRoot, false);
            return;
        end

        if (resource.window == "[home] camera" and PhoneMedia and PhoneMedia.cycleZoom) then
            if (button == "mouse_wheel_up" and state) then
                PhoneMedia.cycleZoom(1);
                return;
            elseif (button == "mouse_wheel_down" and state) then
                PhoneMedia.cycleZoom(-1);
                return;
            end
        end

        if (resource.window == "[home] whatsapp") then
            if (button == "mouse_wheel_up" and state) then
                if (resource['phone']['scroll'].element) then
                    if (resource['phone']['scroll'].offSet > 0) then
                        resource['phone']['scroll'].offSet = (resource['phone']['scroll'].offSet - 1);
                    end
                    resource['phone']['scroll']['element']:setScrollOffset(resource['phone']['scroll'].offSet);
                end
            elseif (button == "mouse_wheel_down" and state) then
                if (resource['phone']['scroll'].element) then
                    if ((#resource['phone']['scroll'].list - resource['phone']['scroll'].max) > 0) then
                        resource['phone']['scroll'].offSet = (resource['phone']['scroll'].offSet + 1);
                        if (resource['phone']['scroll'].offSet > (#resource['phone']['scroll'].list - resource['phone']['scroll'].max)) then
                            resource['phone']['scroll'].offSet = (#resource['phone']['scroll'].list - resource['phone']['scroll'].max);
                        end
                        resource['phone']['scroll']['element']:setScrollOffset(resource['phone']['scroll'].offSet);
                    end
                end
            end
        end

        if (resource.window == "[chat] whatsapp" and resource['whatsapp'] and resource['whatsapp'].currentChat and not functions.isEditBoxActive()) then
            local chat = resource['whatsapp'].currentChat;
            local msgs = chat.messages or {};
            local msgAreaH = 390;
            local gap = 8;
            local totalH = 0;
            for i = 1, #msgs do totalH = totalH + (chat.msgHeights and chat.msgHeights[i] or 32) + gap; end
            local maxScrollPx = math.max(0, totalH - msgAreaH);
            local step = 40;
            if (button == "mouse_wheel_up" and state and (resource['whatsapp'].chatScrollPx or 0) < maxScrollPx) then
                resource['whatsapp'].chatScrollPx = math.min(maxScrollPx, (resource['whatsapp'].chatScrollPx or 0) + step);
            elseif (button == "mouse_wheel_down" and state and (resource['whatsapp'].chatScrollPx or 0) > 0) then
                resource['whatsapp'].chatScrollPx = math.max(0, (resource['whatsapp'].chatScrollPx or 0) - step);
            end
        end

        if (resource.window == "[home] garage") then
            if (button == "mouse_wheel_up" and state) then
                if (resource['phone']['scroll'].element) then
                    if (resource['phone']['scroll'].offSet > 0) then
                        resource['phone']['scroll'].offSet = (resource['phone']['scroll'].offSet - 1);
                    end
                    resource['phone']['scroll']['element']:setScrollOffset(resource['phone']['scroll'].offSet);
                end
            elseif (button == "mouse_wheel_down" and state) then
                if (resource['phone']['scroll'].element) then
                    if ((#resource['phone']['scroll'].list - resource['phone']['scroll'].max) > 0) then
                        resource['phone']['scroll'].offSet = (resource['phone']['scroll'].offSet + 1);
                        if (resource['phone']['scroll'].offSet > (#resource['phone']['scroll'].list - resource['phone']['scroll'].max)) then
                            resource['phone']['scroll'].offSet = (#resource['phone']['scroll'].list - resource['phone']['scroll'].max);
                        end
                        resource['phone']['scroll']['element']:setScrollOffset(resource['phone']['scroll'].offSet);
                    end
                end
            end
        end

        if (resource.window == "[home] darkweb") then
            DarkWebUI.handleScroll(button, state, resource);
        end

        if (resource.window == "[home] contact") then
            if (resource['phone']['sub_panel'].state) then
                return;
            end

            if (button == "mouse_wheel_up" and state) then
                if (resource['phone']['scroll'].element) then
                    if (resource['phone']['scroll'].offSet > 0) then
                        resource['phone']['scroll'].offSet = (resource['phone']['scroll'].offSet - 1);
                    end
            
                    resource['phone']['scroll']['element']:setScrollOffset(resource['phone']['scroll'].offSet);
                end
                
            elseif (button == "mouse_wheel_down" and state) then
                if (resource['phone']['scroll'].element) then
                    if ((#resource['phone']['scroll'].list - resource['phone']['scroll'].max) > 0) then
                        resource['phone']['scroll'].offSet = (resource['phone']['scroll'].offSet + 1); 
                        if (resource['phone']['scroll'].offSet > (#resource['phone']['scroll'].list - resource['phone']['scroll'].max)) then
                            resource['phone']['scroll'].offSet = (#resource['phone']['scroll'].list - resource['phone']['scroll'].max);
                        end
    
                        resource['phone']['scroll']['element']:setScrollOffset(resource['phone']['scroll'].offSet);
                    end
                end
            end

        elseif (resource.window == "[home] fortune tiger") then
            if (not resource['fortune'].state) then
                return;
            end

            if (resource['fortune'].window == "home") then
                if (button == "mouse_wheel_up" and state) then
                    if (resource['fortune']['scroll'].offSet > 0) then
                        resource['fortune']['scroll'].offSet = (resource['fortune']['scroll'].offSet - 1);
                    end
                    
                elseif (button == "mouse_wheel_down" and state) then
                    if ((#resource['fortune']['scroll'].list - resource['fortune']['scroll'].max) > 0) then
                        resource['fortune']['scroll'].offSet = (resource['fortune']['scroll'].offSet + 1); 
                        if (resource['fortune']['scroll'].offSet > (#resource['fortune']['scroll'].list - resource['fortune']['scroll'].max)) then
                            resource['fortune']['scroll'].offSet = (#resource['fortune']['scroll'].list - resource['fortune']['scroll'].max);
                        end
                    end
                end

            elseif (resource['fortune'].window == "reward") then
                if (button == "enter" and state) then
                    resource['fortune'].upper = {position = {575, 0}, tickCount = getTickCount()};
                    setTimer(function() resource['fortune'].state = false; end, 300, 1);  
                end
            end
        end
    end
end

addEvent("Phone System >> Manager data", true);
addEventHandler("Phone System >> Manager data", resourceRoot,
    function(data)
        resource.data = data;
    end
);

---- Abrir desde tecla (,) o click en item ----
addEvent("phone:openFromItem", true);
addEventHandler("phone:openFromItem", root,
    function()
        triggerServerEvent("Phone System >> Open from item", localPlayer);
    end
);
addEvent("onAbrirTelefono", true);
addEventHandler("onAbrirTelefono", root,
    function()
        triggerServerEvent("Phone System >> Open from item", localPlayer);
    end
);

---- Tecla coma (,) - toggle: abrir o cerrar ----
addEventHandler("onClientResourceStart", resourceRoot,
    function()
        if (system['attributes']['open'].key == ",") then
            bindKey(",", "down", function()
                if (getElementData(localPlayer, "muerto") == true or isPedDead(localPlayer)) then
                    return;
                end

                if (resource.state) then
                    triggerEvent("Phone System >> Manager render", resourceRoot, false);
                else
                    triggerServerEvent("phone:abrirDesdeTecla", localPlayer);
                end
            end);
        end
    end
);

addEvent("Phone System >> Manager render", true);
addEventHandler("Phone System >> Manager render", resourceRoot,
    function(state)
        if (state) then
            if (getElementData(localPlayer, "muerto") == true or isPedDead(localPlayer)) then
                return;
            end

            if (resource.state or isEventHandlerAdded("onClientRender", root, functions.onPanelRender)) then
                return;
            end

            refreshPhoneLayout();
            functions.onLoadInfos();
            attachPhoneToHand();
            if (PhoneMedia and PhoneMedia.playOpen) then PhoneMedia.playOpen(resource); end
            if (system['attributes']['hud'].use) then system['attributes']['hud'].showHud(localPlayer, false); end
            addEventHandler("onClientRender", root, functions.onPanelRender);
            addEventHandler("onClientClick", root, functions.onPlayerClick);
            addEventHandler("onClientKey", root, functions.onPlayerKey);
            functions.onLoadLibs(true);
        else
            if (not resource.state) then
                return;
            end
            
            if (resource['fortune']['roullete'][1] and resource['fortune']['roullete'][1]:isStarted() or resource['fortune']['roullete'][2] and resource['fortune']['roullete'][2]:isStarted() or resource['fortune']['roullete'][3] and resource['fortune']['roullete'][3]:isStarted()) then
                return;
            end

            if (resource['transition']['alpha'][1] == 0) then
                resource['transition'].tickCount = getTickCount();
                resource['transition'].alpha = {255, 0};
            end

            if (PhoneMedia and PhoneMedia.playClose) then PhoneMedia.playClose(resource); end

            if (isEventHandlerAdded("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchEditBox)) then removeEventHandler("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchEditBox); end
            if (isEventHandlerAdded("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchGarageBox)) then removeEventHandler("onClientGUIChanged", resource['libs']['edits'][1][2], functions.searchGarageBox); end
            if (DarkWebUI and DarkWebUI.commitQtyEdit) then DarkWebUI.commitQtyEdit(); end
            if (PhoneMedia and PhoneMedia.shutdown) then PhoneMedia.shutdown(); end
            functions.blurPhoneEdits();
            if (resource['fortune'].sound and isElement(resource['fortune'].sound)) then destroyElement(resource['fortune'].sound); end
            resource['animation'].position = {resource['animation']['position'][2], resource['animation']['position'][1]};
            triggerServerEvent("Phone System >> Actualize system", resourceRoot, localPlayer, resource.data);
            if (resource['phone']['scroll'].element) then resource['phone']['scroll'].element = false; end
            resource['animation'].tickCount = getTickCount();
            return;
        end
    end
);

addEventHandler("onClientResourceStop", resourceRoot, 
    function()
        detachPhoneFromHand();
        triggerServerEvent("Phone System >> Stop system", resourceRoot, localPlayer, resource.data);
    end
);

addEventHandler("onClientRestore", root,
    function()
        local targetX = select(1, refreshPhoneLayout());
        if (resource and resource.animation and resource.animation.position) then
            -- Mantener ancla al velocímetro tras cambio de resolución
            if (resource.state) then
                resource.animation.position[2] = targetX;
            else
                resource.animation.position = {screenW + 400, targetX};
            end
        end
    end
);

---- Comandos debug: posición/rotación del celular en mano ----
addCommandHandler("phoneoffset", function()
    local o = phoneOffset;
    outputChatBox("Celular - x=" .. o.x .. " y=" .. o.y .. " z=" .. o.z .. " rx=" .. o.rx .. " ry=" .. o.ry .. " rz=" .. o.rz, 255, 200, 100);
end, false, false);

addCommandHandler("phonemove", function(_, x, y, z, rx, ry, rz)
    local o = phoneOffset;
    if (x and x ~= "") then o.x = tonumber(x) or o.x; end
    if (y and y ~= "") then o.y = tonumber(y) or o.y; end
    if (z and z ~= "") then o.z = tonumber(z) or o.z; end
    if (rx and rx ~= "") then o.rx = tonumber(rx) or o.rx; end
    if (ry and ry ~= "") then o.ry = tonumber(ry) or o.ry; end
    if (rz and rz ~= "") then o.rz = tonumber(rz) or o.rz; end

    if (phoneObject and isElement(phoneObject)) then
        applyPhoneAttach();
        outputChatBox("Aplicado: x=" .. o.x .. " y=" .. o.y .. " z=" .. o.z .. " rx=" .. o.rx .. " ry=" .. o.ry .. " rz=" .. o.rz, 100, 255, 100);
    else
        outputChatBox("Abre el teléfono para ver los cambios. Valores guardados.", 255, 200, 100);
    end
end, false, false);
