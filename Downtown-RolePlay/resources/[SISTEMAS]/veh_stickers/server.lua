--[[ Stickers: varias capas por vehículo. ]]

local DATA_KEY = "veh:stickers"
local DATA_OLD = "veh:sticker"
local DATA_OFF = "veh:stickerOff"
local SAVE_FILE = "saved.json"
local saved = {}

local function notify(player, msg, ok)
    local r, g, b = 80, 200, 120
    if not ok then
        r, g, b = 255, 80, 80
    end
    outputChatBox("[Sticker] " .. msg, player, r, g, b)
end

local function getTargetVehicle(player)
    return getPedOccupiedVehicle(player)
end

local function loadSaved()
    saved = {}
    if not fileExists(SAVE_FILE) then
        return
    end
    local f = fileOpen(SAVE_FILE, true)
    if not f then
        return
    end
    local raw = fileRead(f, fileGetSize(f) or 0) or ""
    fileClose(f)
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" then
        saved = data
    end
end

local function writeSaved()
    local f = fileCreate(SAVE_FILE)
    if not f then
        return
    end
    fileWrite(f, toJSON(saved, true) or "{}")
    fileClose(f)
end

local function vehKey(vehicle)
    local id = tonumber(getElementData(vehicle, "idveh"))
    if id and id > 0 then
        return tostring(id)
    end
    return nil
end

local function rowToLayers(row)
    if type(row) ~= "table" then
        return {}
    end
    if row.layers then
        return VehSticker_normLayers(row.layers)
    end
    if row[1] then
        return VehSticker_normLayers(row)
    end
    if tonumber(row.id) then
        return VehSticker_normLayers({ row })
    end
    return {}
end

local function pushLayers(vehicle, layers)
    layers = VehSticker_normLayers(layers)
    if #layers == 0 then
        setElementData(vehicle, DATA_KEY, "", true)
        setElementData(vehicle, DATA_OLD, 0, true)
        setElementData(vehicle, DATA_OFF, "0,0", true)
        return true
    end
    setElementData(vehicle, DATA_KEY, toJSON(layers), true)
    setElementData(vehicle, DATA_OLD, layers[1].id, true)
    setElementData(vehicle, DATA_OFF, string.format("%.3f,%.3f", layers[1].ox, layers[1].oy), true)
    return true
end

local function applySavedTo(vehicle)
    if not isElement(vehicle) then
        return
    end
    local key = vehKey(vehicle)
    local row = key and saved[key]
    pushLayers(vehicle, rowToLayers(row))
end

function applyVehicleStickers(vehicle, layers)
    if not isElement(vehicle) then
        return false
    end
    layers = VehSticker_normLayers(layers)
    local key = vehKey(vehicle)
    if key then
        if #layers == 0 then
            saved[key] = nil
        else
            saved[key] = { layers = layers }
        end
        writeSaved()
    end
    return pushLayers(vehicle, layers)
end

function applyVehicleSticker(vehicle, id, ox, oy)
    id = tonumber(id) or 0
    if id == 0 then
        return applyVehicleStickers(vehicle, {})
    end
    return applyVehicleStickers(vehicle, { { id = id, ox = ox, oy = oy, pos = "door" } })
end

local function listStickers(player)
    notify(player, "Uso: /sticker 1-" .. tostring(VehSticker_count()) .. "  ·  /sticker 0 para quitar", true)
    for i = 1, #VEH_STICKERS do
        local s = VEH_STICKERS[i]
        outputChatBox("  " .. s.id .. "  " .. s.name, player, 220, 220, 220)
    end
end

addCommandHandler("sticker", function(player, _, idText)
    if not isElement(player) then
        return
    end
    if exports.players and exports.players.isLoggedIn and not exports.players:isLoggedIn(player) then
        return
    end
    if not idText or idText == "" or idText == "list" or idText == "ayuda" then
        listStickers(player)
        return
    end
    local veh = getTargetVehicle(player)
    if not veh then
        notify(player, "Súbete a un vehículo para poner el sticker.", false)
        return
    end
    local id = tonumber(idText)
    if not id then
        notify(player, "Usa un número. Ejemplo: /sticker 1", false)
        return
    end
    if id == 0 then
        applyVehicleStickers(veh, {})
        notify(player, "Stickers quitados.", true)
        return
    end
    local def = VehSticker_byId(id)
    if not def then
        notify(player, "Ese sticker no existe. /sticker para ver la lista.", false)
        return
    end
    applyVehicleSticker(veh, def.id, 0, 0)
    notify(player, "Sticker " .. def.id .. " — " .. def.name, true)
end, false, false)

addEvent("vehStickers:apply", true)
addEventHandler("vehStickers:apply", root, function(layers)
    local player = client
    if not isElement(player) or player ~= source then
        return
    end
    local veh = getPedOccupiedVehicle(player)
    if not isElement(veh) then
        return
    end
    if type(layers) ~= "table" then
        applyVehicleStickers(veh, {})
        return
    end
    local clean = VehSticker_normLayers(layers)
    for i = 1, #clean do
        if not VehSticker_isMeca(clean[i].id) then
            return
        end
    end
    applyVehicleStickers(veh, clean)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    loadSaved()
    setTimer(function()
        local list = getElementsByType("vehicle")
        for i = 1, #list do
            applySavedTo(list[i])
        end
    end, 1500, 1)
end)

addEventHandler("onElementDataChange", root, function(key)
    if key ~= "idveh" or getElementType(source) ~= "vehicle" then
        return
    end
    applySavedTo(source)
end)
