addEvent("facc:activateKey", true)
addEventHandler("facc:activateKey", root, function(fIndex, playerFactions)
    if not playerFactions or type(playerFactions) ~= "table" then playerFactions = {} end
    local idx = tonumber(fIndex) or 1
    local facID = playerFactions[idx] or 0
    _G.playerFactions = playerFactions
    _G.currentFactionIndex = idx
end)

local sx, sy = guiGetScreenSize()
local isPanelOpen = false
local animStart = 0
local animState = "closed"
local currentTab = "Menu"
local renderPanelActive = false
local renderInviteActive = false
local renderInvitePopup
local renderFactionPanel
local setPanelRenderState
local setInviteRenderState
local shutdownFactionPanelControls
local closeInvitePopup
local UI

local F3 = {
    fontBold = dxCreateFont("fonts/bold.ttf", 10) or "default-bold",
    fontMedium = dxCreateFont("fonts/medium.ttf", 10) or "default",
    fontRegular = dxCreateFont("fonts/regular.ttf", 10) or "default",
    fontSmall = dxCreateFont("fonts/regular.ttf", 8) or "default",
    fontBig = dxCreateFont("fonts/title-italic.ttf", 14) or dxCreateFont("fonts/bold.ttf", 15) or "default-bold",
    fontHuge = dxCreateFont("fonts/bold.ttf", 24) or "default-bold",
    fontTitle = dxCreateFont("fonts/title-italic.ttf", 18) or dxCreateFont("fonts/bold.ttf", 20) or "default-bold",
    fontKicker = dxCreateFont("fonts/title-italic.ttf", 11) or dxCreateFont("fonts/bold.ttf", 10) or "default-bold",
    ACCENT = { 239, 28, 49 },
    INK = { 242, 244, 245 },
    MUTED = { 125, 133, 142 },
    MUTED2 = { 130, 116, 123 },
    GREEN = { 25, 200, 107 },
    componentsReady = false,
}
_G.F3 = F3

function F3.themeCol(rgb, a)
    a = a or 1
    return tocolor(rgb[1], rgb[2], rgb[3], math.floor(255 * a))
end

--- Server manda fuel como "100%" / "85%" — tonumber falla sin limpiar
function F3.fuelPct(v)
    if type(v) == "number" then
        if v >= 0 and v <= 1 then return v * 100 end
        return math.max(0, math.min(100, v))
    end
    local s = tostring(v or ""):gsub("%%", ""):match("[%d%.]+")
    return math.max(0, math.min(100, tonumber(s) or 0))
end

function F3.ensureComponents()
    if F3.componentsReady then return end
    if type(Components_cargar) == "function" then
        Components_cargar()
        F3.componentsReady = true
    end
end

function F3.playUiClick()
    if fileExists("sound/soundclick.mp3") then
        playSound("sound/soundclick.mp3")
    end
end

function F3.drawSearchBox(x, y, w, h, text, placeholder, focused, a)
    a = a or 1
    local key = focused and "inputs/search_focus" or "inputs/search"
    if not Components_draw(key, x, y, w, h, a) then
        if type(UI_roundRect) == "function" then
            UI_roundRect(x, y, w, h, 22, 26, 32, math.floor(250 * a), math.floor(h / 2))
        else
            dxDrawRectangle(x, y, w, h, tocolor(22, 26, 32, math.floor(250 * a)))
        end
    end
    Components_draw("icons/ic_search", x + 10, y + (h - 16) / 2, 16, 16, a)
    local show = text
    local col = F3.themeCol(F3.INK, a)
    if (not show or show == "") and not focused then
        show = placeholder or "Buscar..."
        col = F3.themeCol(F3.MUTED2, a * 0.9)
    elseif focused and (getTickCount() % 1000) < 500 then
        show = (show or "") .. "|"
    end
    dxDrawText(show, x + 32, y, x + w - 10, y + h, col, 1, F3.fontRegular, "left", "center", true)
end

function F3.drawModalShell(px, py, pw, ph, title, a)
    a = a or 1
    dxDrawRectangle(0, 0, sx, sy, tocolor(0, 0, 0, math.floor(170 * a)))
    if not Components_draw("panels/modal", px, py, pw, ph, a) then
        if type(UI_roundRect) == "function" then
            UI_roundRect(px, py, pw, ph, 11, 13, 16, math.floor(250 * a), 16)
        else
            dxDrawRectangle(px, py, pw, ph, tocolor(11, 13, 16, math.floor(250 * a)))
        end
    end
    Components_draw("panels/modal_header", px, py, pw, 36, a)
    dxDrawText(title, px, py, px + pw, py + 36, F3.themeCol(F3.INK, a), 1, F3.fontBold, "center", "center")
    Components_draw("buttons/btn_close", px + pw - 40, py + 6, 28, 28, a)
    Components_draw("icons/ic_close", px + pw - 34, py + 12, 16, 16, a)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(F3.ensureComponents, 100, 1)
end)

local factionData = {
    id = 0,
    name = "",
    members = {},
    presupuesto = 0,
    ranks = {},
    isAdmin = false,
    memberSlotCap = nil,
    memberCountTowardCap = nil,
    warnings = 0,
    warningLogs = {},
    vehicles = {},
    kickLogs = {},
    myLevel = 0,
    conquest = nil,
    uniforms = nil,
    factionType = nil,
}

-- Estado UI empaquetado: 1 upvalue en vez de ~35 (limite Lua 5.1 = 60)
UI = {
    selectedMemberIndex = 0,
    scrollOffset = 0,
    selectedVehicleIndex = 0,
    memberSearchInput = "",
    vehicleSearchInput = "",
    vehicleStatusFilter = "todos",
    vehicleTypeFilter = "todos",
    memberSearchEdit = nil,
    vehicleSearchEdit = nil,
    FILTERED_MEMBERS = {},
    FILTERED_VEHICLES = {},
    FILTERED_LOGS = {},
    logsSearchInput = "",
    logsSearchEdit = nil,
    logsScrollOffset = 0,
    TILE_ANIM_DURATION = 500,
    TILE_ANIM_STAGGER = 70,
    TILE_ANIM_DISTANCE = 400,
    animTabState = nil,
    animTabStart = 0,
    expandingTile = nil,
    pendingTab = nil,
    contextMenu = { active = false, x = 0, y = 0, member = nil },
    rankScroll = 0,
    maxVisibleRanks = 11,
    uniformsScroll = 0,
    conquestScroll = 0,
    maxVisibleUniforms = 11,
    newRankInput = "",
    isEditingRank = false,
    draggingRank = nil,
    dragOffsetY = 0,
    isSalaryEditing = false,
    salaryInput = "",
    salaryEditBox = nil,
    isKickReason = false,
    kickReasonInput = "",
    kickEditBox = nil,
    isWarningReason = false,
    warningReasonAction = nil,
    warningReasonInput = "",
    warningReasonEditBox = nil,
    isDraggingScroll = false,
    dragStartY = 0,
    dragStartScroll = 0,
    rankEditBox = nil,
    inviteEditBox = nil,
}

local conquestBlip = nil
local conquestCol = nil

local function clearConquestMarker()
    if isElement(conquestBlip) then destroyElement(conquestBlip) end
    if isElement(conquestCol) then destroyElement(conquestCol) end
    conquestBlip = nil
    conquestCol = nil
    local radarRes = getResourceFromName("sistema-radarT")
    if radarRes and getResourceState(radarRes) == "running" then
        pcall(function() exports["sistema-radarT"]:clearRadarRoute() end)
    end
end

local function markConquestZoneOnMap(z)
    local zx = tonumber(z.x)
    local zy = tonumber(z.y)
    local zz = tonumber(z.z) or 0
    if not zx or not zy then
        outputChatBox("No se pudo marcar la zona: coordenadas invalidas.", 255, 80, 80)
        return false
    end

    clearConquestMarker()

    -- Blip visible siempre (minimapa custom + F11), aunque el GPS tarde.
    conquestBlip = createBlip(zx, zy, zz, 41, 2, 225, 29, 46, 255, 0, 99999)
    if isElement(conquestBlip) then
        setElementData(conquestBlip, "radarIcon", 41)
    end

    local radius = math.max(tonumber(z.width) or 50, tonumber(z.depth) or 50) / 2
    if radius < 30 then radius = 30 end
    conquestCol = createColCircle(zx, zy, radius)
    addEventHandler("onClientColShapeHit", conquestCol, function(hitElement, matchingDimension)
        if hitElement == localPlayer and matchingDimension then
            outputChatBox("Has llegado a la zona: " .. tostring(z.name) .. " (" .. tostring(z.city) .. ").", 0, 255, 0)
            clearConquestMarker()
        end
    end)

    local gpsOk = false
    local radarRes = getResourceFromName("sistema-radarT")
    if radarRes and getResourceState(radarRes) == "running" then
        local ok, res = pcall(function()
            return exports["sistema-radarT"]:createGPSRoute(localPlayer, zx, zy, zz)
        end)
        if ok and res then
            gpsOk = true
        elseif not ok then
            -- Export falló: intentar por evento local
            triggerEvent("sistema-radarT:createGPSRoute", localPlayer, zx, zy, zz)
        end
        -- Si ok==true y res==false, el GPS ya encoló el destino (cargando nodos) o no halló ruta.
    end

    if gpsOk then
        outputChatBox("Ruta GPS a " .. tostring(z.name) .. " (" .. tostring(z.city) .. ") marcada.", 0, 255, 0)
    else
        outputChatBox("Ubicacion de " .. tostring(z.name) .. " (" .. tostring(z.city) .. ") marcada en el mapa (X: " .. math.floor(zx) .. " Y: " .. math.floor(zy) .. ").", 0, 255, 0)
    end
    return true
end

function getTabListMaxRows()
    local contentH = 500
    local rowH = 37
    return math.max(1, math.floor(contentH / rowH))
end

local function searchNorm(s)
    if s == nil then return "" end
    local text = string.lower(tostring(s)):gsub("_", " ")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    return text
end

local function pullSearchEdit(edit, field)
    if not isElement(edit) then
        return
    end
    local live = guiGetText(edit) or ""
    if live == (UI[field] or "") then
        return
    end
    UI[field] = live
    UI.scrollOffset = 0
end

local function rebuildMemberFilter()
    UI.FILTERED_MEMBERS = {}
    local q = searchNorm(UI.memberSearchInput or "")
    for i, member in ipairs(factionData.members or {}) do
        if type(member) == "table" then
            local name = tostring(member[1] or "")
            local leaderLvl = tonumber(member[2]) or 0
            local rankID = tonumber(member[3]) or 1
            local rangoNombre = tostring((factionData.ranks and factionData.ranks[rankID]) or ("Rango " .. rankID))
            local permisos = "Sin Permisos"
            if leaderLvl == 1 then permisos = "Lider"
            elseif leaderLvl == 2 then permisos = "Directivo" end
            local blob = searchNorm(name) .. " " .. searchNorm(rangoNombre) .. " " .. searchNorm(permisos) .. " " .. tostring(rankID)
            if q == "" or string.find(blob, q, 1, true) then
                table.insert(UI.FILTERED_MEMBERS, i)
            end
        end
    end
end

local function rebuildVehicleFilter()
    UI.FILTERED_VEHICLES = {}
    local q = searchNorm(UI.vehicleSearchInput or "")
    local filt = UI.vehicleStatusFilter or "todos"
    local typeFilt = UI.vehicleTypeFilter or "todos"
    for i, veh in ipairs(factionData.vehicles or {}) do
        if type(veh) == "table" then
            local st = F3.vehStatusKey(veh[4])
            local okSt = (filt == "todos") or (filt == st)
            local cat = F3.classifyVehicle(veh)
            local okType = (typeFilt == "todos") or (typeFilt == cat)
            local vid = tostring(veh[1] or "")
            local model = tostring(veh[2] or "")
            local plate = tostring(veh[5] or "")
            local estado = tostring(veh[4] or "")
            local blob = searchNorm(model) .. " " .. searchNorm(plate) .. " " .. searchNorm(vid) .. " " .. searchNorm(estado) .. " " .. searchNorm(cat)
            local okQ = (q == "") or string.find(blob, q, 1, true)
            if okSt and okType and okQ then
                table.insert(UI.FILTERED_VEHICLES, i)
            end
        end
    end
end

--- Estado de flota: "libre" | "en_uso"
function F3.vehStatusKey(estado)
    local s = tostring(estado or "Libre"):lower()
    if string.find(s, "uso", 1, true) or string.find(s, "ocup", 1, true) then
        return "en_uso"
    end
    return "libre"
end

-- Categorías por model ID (mismo criterio que mrp_garage)
F3.MODEL_CAT = {
    [448] = "motos", [461] = "motos", [462] = "motos", [463] = "motos", [468] = "motos",
    [471] = "motos", [521] = "motos", [522] = "motos", [523] = "motos", [581] = "motos",
    [586] = "motos",
    [403] = "camiones", [406] = "camiones", [407] = "camiones", [408] = "camiones",
    [414] = "camiones", [416] = "camiones", [427] = "camiones", [428] = "camiones",
    [431] = "camiones", [433] = "camiones", [437] = "camiones", [443] = "camiones",
    [455] = "camiones", [456] = "camiones", [459] = "camiones", [482] = "camiones",
    [498] = "camiones", [499] = "camiones", [508] = "camiones", [514] = "camiones",
    [515] = "camiones", [524] = "camiones", [528] = "camiones", [544] = "camiones",
    [573] = "camiones", [578] = "camiones", [609] = "camiones",
    [430] = "acuaticos", [446] = "acuaticos", [452] = "acuaticos", [453] = "acuaticos",
    [454] = "acuaticos", [472] = "acuaticos", [473] = "acuaticos", [484] = "acuaticos",
    [493] = "acuaticos", [595] = "acuaticos",
    [417] = "aereos", [425] = "aereos", [447] = "aereos", [460] = "aereos",
    [469] = "aereos", [476] = "aereos", [487] = "aereos", [488] = "aereos",
    [497] = "aereos", [511] = "aereos", [512] = "aereos", [513] = "aereos",
    [519] = "aereos", [520] = "aereos", [548] = "aereos", [553] = "aereos",
    [563] = "aereos", [577] = "aereos", [592] = "aereos", [593] = "aereos",
}

F3.VEHICLE_TYPE_DEFS = {
    { id = "todos", label = "Flota" },
    { id = "autos", label = "Autos" },
    { id = "motos", label = "Motos" },
    { id = "camiones", label = "Camiones" },
    { id = "acuaticos", label = "Acuaticos" },
    { id = "aereos", label = "Aereos" },
}

function F3.classifyVehicle(veh)
    if type(veh) ~= "table" then return "autos" end
    local mid = tonumber(veh[6]) or 0
    if mid > 0 and F3.MODEL_CAT[mid] then
        return F3.MODEL_CAT[mid]
    end
    local vt = tostring(veh[7] or ""):lower()
    if vt == "bike" or vt == "bmx" or vt == "quad" then return "motos" end
    if vt == "boat" then return "acuaticos" end
    if vt == "helicopter" or vt == "plane" then return "aereos" end
    if vt == "monster truck" or vt == "trailer" or vt == "train" then return "camiones" end
    local name = searchNorm(veh[2] or "")
    if string.find(name, "bike", 1, true) or string.find(name, "moto", 1, true) or string.find(name, "sanchez", 1, true)
        or string.find(name, "nrg", 1, true) or string.find(name, "pcj", 1, true) or string.find(name, "faggio", 1, true) then
        return "motos"
    end
    if string.find(name, "boat", 1, true) or string.find(name, "lancha", 1, true) or string.find(name, "speeder", 1, true)
        or string.find(name, "jetmax", 1, true) or string.find(name, "marquis", 1, true) or string.find(name, "tropic", 1, true) then
        return "acuaticos"
    end
    if string.find(name, "heli", 1, true) or string.find(name, "maverick", 1, true) or string.find(name, "sparrow", 1, true)
        or string.find(name, "rustler", 1, true) or string.find(name, "hydra", 1, true) or string.find(name, "shamal", 1, true)
        or string.find(name, "plane", 1, true) or string.find(name, "avion", 1, true) then
        return "aereos"
    end
    if string.find(name, "truck", 1, true) or string.find(name, "camion", 1, true) or string.find(name, "packer", 1, true)
        or string.find(name, "linerunner", 1, true) or string.find(name, "benson", 1, true) or string.find(name, "yankee", 1, true)
        or string.find(name, "bus", 1, true) or string.find(name, "coach", 1, true) then
        return "camiones"
    end
    return "autos"
end

function F3.vehicleTypeLabel(cat)
    if cat == "motos" then return "MOTO" end
    if cat == "camiones" then return "CAMION" end
    if cat == "acuaticos" then return "ACUATICO" end
    if cat == "aereos" then return "AEREO" end
    return "AUTO"
end

function F3.countFactionVehicles()
    local total, libre, uso = 0, 0, 0
    local byType = { todos = 0, autos = 0, motos = 0, camiones = 0, acuaticos = 0, aereos = 0 }
    for _, veh in ipairs(factionData.vehicles or {}) do
        if type(veh) == "table" then
            total = total + 1
            byType.todos = byType.todos + 1
            if F3.vehStatusKey(veh[4]) == "en_uso" then
                uso = uso + 1
            else
                libre = libre + 1
            end
            local cat = F3.classifyVehicle(veh)
            byType[cat] = (byType[cat] or 0) + 1
        end
    end
    return total, libre, uso, byType
end

--- Layout compartido (draw + click + scroll) estilo mrp_garage
function F3.getVehiclesPanelLayout(mainX, contentY, fullW, contentH)
    local pad = 16
    local searchH = 36
    local searchY = contentY + 10
    local searchX = mainX + pad
    local searchW = math.min(380, math.floor(fullW * 0.4))
    local chipH = 30
    local chipGap = 6
    local total, libre, uso, byType = F3.countFactionVehicles()

    local statusDefs = {
        { id = "todos", label = "Todos" },
        { id = "libre", label = "Libres" },
        { id = "en_uso", label = "En uso" },
    }
    local statusCounts = { todos = total, libre = libre, en_uso = uso }
    local chipX = searchX + searchW + 10
    local statusChips = {}
    for _, c in ipairs(statusDefs) do
        local label = c.label .. " (" .. tostring(statusCounts[c.id] or 0) .. ")"
        local tw = dxGetTextWidth(label, 1, F3.fontBold) or 70
        local cw = math.max(78, math.ceil(tw + 18))
        statusChips[#statusChips + 1] = { id = c.id, label = label, x = chipX, y = searchY, w = cw, h = chipH, kind = "status" }
        chipX = chipX + cw + chipGap
    end

    local typeY = searchY + searchH + 8
    local typeChips = {}
    local tx = mainX + pad
    for _, c in ipairs(F3.VEHICLE_TYPE_DEFS) do
        local label = c.label .. " (" .. tostring(byType[c.id] or 0) .. ")"
        local tw = dxGetTextWidth(label, 1, F3.fontBold) or 60
        local cw = math.max(72, math.ceil(tw + 16))
        if tx + cw > mainX + fullW - pad then
            break
        end
        typeChips[#typeChips + 1] = { id = c.id, label = label, x = tx, y = typeY, w = cw, h = chipH, kind = "type" }
        tx = tx + cw + chipGap
    end

    local statsY = typeY + chipH + 8
    local statsH = 0
    local statsGap = 10
    local stats = {
        { label = total .. " Totales", icon = "icons/ic_car", rgb = { 226, 232, 240 } },
        { label = libre .. " Libres", icon = "icons/ic_car", rgb = { 34, 197, 94 } },
        { label = uso .. " En uso", icon = "icons/ic_key", rgb = { 245, 158, 11 } },
    }
    local statsInnerW = fullW - pad * 2
    local statW = (statsInnerW - statsGap * (#stats - 1)) / #stats

    local actionsH = 50
    local listTop = statsY + (statsH > 0 and (statsH + 10) or 0)
    local listBot = contentY + contentH - actionsH
    local cols = 3
    local gap = 10
    local cardH = 96
    local scrollW = 8
    local availH = math.max(cardH, listBot - listTop)
    local rowsVisible = math.max(1, math.floor((availH + gap) / (cardH + gap)))
    local pageSize = rowsVisible * cols
    local cardW = (fullW - pad * 2 - scrollW - gap * (cols - 1)) / cols

    -- Compat: chips = status + type para iterar hits
    local chips = {}
    for _, c in ipairs(statusChips) do chips[#chips + 1] = c end
    for _, c in ipairs(typeChips) do chips[#chips + 1] = c end

    return {
        searchX = searchX, searchY = searchY, searchW = searchW, searchH = searchH,
        chips = chips, statusChips = statusChips, typeChips = typeChips,
        statsY = statsY, statsH = statsH, stats = stats, statW = statW, statsGap = statsGap, pad = pad,
        listTop = listTop, listBot = listBot,
        cols = cols, gap = gap, cardW = cardW, cardH = cardH,
        rowsVisible = rowsVisible, pageSize = pageSize, scrollW = scrollW,
        actionsY = contentY + contentH - 44,
    }
end

function F3.factionCupoLabel()
    local cap = tonumber(factionData.memberSlotCap)
    local toward = tonumber(factionData.memberCountTowardCap)
    local listed = #(factionData.members or {})
    if not cap or cap <= 0 then
        return nil
    end
    local num = (toward ~= nil) and toward or listed
    return tostring(num) .. " / " .. tostring(cap)
end

function F3.vehicleScrollMax(total, pageSize, cols)
    cols = math.max(1, tonumber(cols) or 1)
    pageSize = math.max(1, tonumber(pageSize) or cols)
    local raw = math.max(0, (tonumber(total) or 0) - pageSize)
    if raw <= 0 then
        return 0
    end
    return math.ceil(raw / cols) * cols
end

function F3.memberScrollMax()
    local listMax = F3.memberListGeom(F3.getSubviewLayout()).listMax
    return math.max(0, #(UI.FILTERED_MEMBERS or {}) - listMax)
end

function F3.drawScrollBar(x, y, h, offset, total, page)
    if not total or not page or total <= page or h < 8 then return end
    local trackW = 4
    local maxOff = math.max(1, total - page)
    offset = math.max(0, math.min(tonumber(offset) or 0, maxOff))
    local thumbH = math.floor(math.max(16, h * (page / total)))
    if thumbH > h then thumbH = h end
    local travel = math.max(0, h - thumbH)
    local thumbY = y + travel
    if offset < maxOff then
        thumbY = y + math.floor(travel * (offset / maxOff))
    end
    dxDrawRectangle(x, y, trackW, h, tocolor(40, 24, 30, 180))
    dxDrawRectangle(x, thumbY, trackW, thumbH, tocolor(F3.ACCENT[1], F3.ACCENT[2], F3.ACCENT[3], 230))
end

function F3.drawFactionVehicleCard(veh, x, y, w, h, selected, hovered, a)
    a = a or 1
    Components_row(x, y, w, h, a, selected, hovered)
    local pad = 12
    local previewW = math.min(72, math.floor(w * 0.18))
    local previewH = h - pad * 2
    if not Components_draw("panels/content", x + pad, y + pad, previewW, previewH, a * 0.9) then
        if type(UI_roundRect) == "function" then
            UI_roundRect(x + pad, y + pad, previewW, previewH, 12, 14, 18, math.floor(200 * a), 10)
        else
            dxDrawRectangle(x + pad, y + pad, previewW, previewH, tocolor(12, 14, 18, math.floor(200 * a)))
        end
    end
    local ico = math.min(34, previewW * 0.42)
    Components_draw("icons/ic_car", x + pad + (previewW - ico) / 2, y + pad + (previewH - ico) / 2 - 6, ico, ico, a * 0.9)

    local rx = x + pad + previewW + 12
    local rw = math.max(40, x + w - pad - rx)
    local model = tostring(veh[2] or "Vehiculo")
    local vid = tostring(veh[1] or "?")
    local plate = tostring(veh[5] or "N/A")
    local estado = tostring(veh[4] or "Libre")
    local fuelPct = F3.fuelPct(veh[3])
    local cat = F3.classifyVehicle(veh)
    local typeLbl = F3.vehicleTypeLabel(cat)

    dxDrawText(model, rx, y + pad, rx + rw - 88, y + pad + 20, F3.themeCol(F3.INK, a), 1, F3.fontBold, "left", "center", true)
    dxDrawText("ID #" .. vid .. "   ·   " .. plate .. "   ·   " .. typeLbl, rx, y + pad + 20, rx + rw - 8, y + pad + 38, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center", true)

    local stKey = F3.vehStatusKey(estado)
    local dot = (stKey == "en_uso") and "widgets/dot_yellow" or "widgets/dot_green"
    local bx = x + w - pad - 78
    Components_draw(dot, bx, y + pad + 4, 12, 12, a)
    local stCol = (stKey == "en_uso") and { 245, 158, 11 } or F3.GREEN
    dxDrawText(estado, bx + 16, y + pad, x + w - pad, y + pad + 20, F3.themeCol(stCol, a), 1, F3.fontBold, "left", "center", true)

    local barY = y + h - pad - 20
    local barW = math.min(170, rw * 0.58)
    dxDrawText("Combustible", rx, barY - 12, rx + barW, barY + 2, F3.themeCol(F3.MUTED2, a), 1, F3.fontRegular, "left", "center", true)
    Components_progress(rx, barY + 6, barW, 8, fuelPct, a)
    local fuelCol = F3.GREEN
    if fuelPct < 25 then fuelCol = F3.ACCENT
    elseif fuelPct < 50 then fuelCol = { 249, 115, 22 }
    elseif fuelPct < 80 then fuelCol = { 234, 179, 8 } end
    dxDrawText(math.floor(fuelPct) .. "%", rx + barW + 8, barY, rx + rw, barY + 18, F3.themeCol(fuelCol, a), 1, F3.fontBold, "left", "center")
end

local function rebuildLogsFilter()
    UI.FILTERED_LOGS = {}
    local q = searchNorm(UI.logsSearchInput or "")
    for i, log in ipairs(factionData.kickLogs or {}) do
        if type(log) == "table" then
            local enc = tostring(log.encargado or "")
            local exp = tostring(log.expulsado or "")
            local raz = tostring(log.razon or "")
            local fec = tostring(log.fecha or "")
            local blob = searchNorm(enc) .. " " .. searchNorm(exp) .. " " .. searchNorm(raz) .. " " .. searchNorm(fec)
            if q == "" or string.find(blob, q, 1, true) then
                table.insert(UI.FILTERED_LOGS, i)
            end
        end
    end
end

local function formatMoney(amount)
    local left, center, right = string.match(math.floor(amount), "^([^%d]*%d)(%d*)(.-)$")
    return left .. (center:reverse():gsub("(%d%d%d)", "%1,"):reverse()) .. right
end

function F3.drawCashBadge(rightX, y, alpha)
    alpha = alpha or 1
    local cashH = 36
    local padL, gap, padR = 14, 10, 16
    local cashAmount = "$" .. formatMoney(tonumber(factionData.presupuesto) or 0)
    local cajaW = math.ceil(dxGetTextWidth("Caja", 1, F3.fontSmall) or 28)
    local amountW = math.ceil(dxGetTextWidth(cashAmount, 1, F3.fontBold) or 40)
    local cashW = padL + cajaW + gap + amountW + padR
    local cashX = rightX - cashW
    if not Components_draw("panels/cash", cashX, y, cashW, cashH, alpha) then
        dxDrawRectangle(cashX, y, cashW, cashH, tocolor(53, 17, 27, math.floor(245 * alpha)))
    end
    dxDrawText("Caja", cashX + padL, y, cashX + padL + cajaW, y + cashH, F3.themeCol(F3.INK, alpha * 0.85), 1, F3.fontSmall, "left", "center")
    dxDrawText(cashAmount, cashX + padL + cajaW + gap, y, cashX + cashW - padR, y + cashH, F3.themeCol(F3.GREEN, alpha), 1, F3.fontBold, "left", "center")
    return cashX, cashW
end

-- aliases locales eliminados: usar UI.* / F3.*

local invitePopup = {
    active = false,
    inviter = "",
    factionID = 0,
    factionName = "",
    expiresAt = 0,
    forceCursor = false
}

shutdownFactionPanelControls = function()
    UI.isSalaryEditing = false
    UI.isKickReason = false
    UI.isWarningReason = false
    UI.warningReasonAction = nil
    UI.warningReasonInput = ""
    UI.contextMenu.active = false
    UI.isDraggingScroll = false
    if isElement(UI.salaryEditBox) then destroyElement(UI.salaryEditBox) UI.salaryEditBox = nil end
    if isElement(UI.kickEditBox) then destroyElement(UI.kickEditBox) UI.kickEditBox = nil end
    if isElement(UI.warningReasonEditBox) then destroyElement(UI.warningReasonEditBox) UI.warningReasonEditBox = nil end
    guiSetInputEnabled(false)
    if invitePopup.active then return end
    for _ = 1, 12 do
        if not isCursorShowing() then break end
        showCursor(false)
    end
end

closeInvitePopup = function()
    if invitePopup.forceCursor and not isPanelOpen then showCursor(false) end
    invitePopup.active = false
    invitePopup.inviter = ""
    invitePopup.factionID = 0
    invitePopup.factionName = ""
    invitePopup.expiresAt = 0
    invitePopup.forceCursor = false
    setInviteRenderState(false)
end

setPanelRenderState = function(state)
    if state and not renderPanelActive then
        addEventHandler("onClientRender", root, renderFactionPanel)
        renderPanelActive = true
    elseif not state and renderPanelActive then
        removeEventHandler("onClientRender", root, renderFactionPanel)
        renderPanelActive = false
    end
end

addEvent("facc:hide", true)
addEventHandler("facc:hide", localPlayer, function()
    isPanelOpen = false
    animState = "closing"
    animStart = getTickCount()
    setPanelRenderState(true)
    if UI then
        UI.contextMenu = UI.contextMenu or { active = false, x = 0, y = 0, member = nil }
        UI.contextMenu.active = false
        if isElement(UI.rankEditBox) then destroyElement(UI.rankEditBox) UI.rankEditBox = nil end
        if isElement(UI.inviteEditBox) then destroyElement(UI.inviteEditBox) UI.inviteEditBox = nil end
        if isElement(UI.memberSearchEdit) then destroyElement(UI.memberSearchEdit) UI.memberSearchEdit = nil end
        if isElement(UI.vehicleSearchEdit) then destroyElement(UI.vehicleSearchEdit) UI.vehicleSearchEdit = nil end
        if isElement(UI.logsSearchEdit) then destroyElement(UI.logsSearchEdit) UI.logsSearchEdit = nil end
        UI.draggingRank = nil
    end
    if type(F3Rutas_close) == "function" then F3Rutas_close() end
    shutdownFactionPanelControls()
end)

setInviteRenderState = function(state)
    if state and not renderInviteActive then
        addEventHandler("onClientRender", root, renderInvitePopup)
        renderInviteActive = true
    elseif not state and renderInviteActive then
        removeEventHandler("onClientRender", root, renderInvitePopup)
        renderInviteActive = false
    end
end

addEvent("facc:receiveInvite", true)
addEventHandler("facc:receiveInvite", localPlayer, function(inviterName, factionID, factionName, timeoutSec)
    invitePopup.active = true
    invitePopup.inviter = tostring(inviterName or "Desconocido")
    invitePopup.factionID = tonumber(factionID) or 0
    invitePopup.factionName = tostring(factionName or ("Faccion " .. tostring(invitePopup.factionID or 0)))
    invitePopup.expiresAt = getTickCount() + ((tonumber(timeoutSec) or 10) * 1000)
    invitePopup.forceCursor = false
    if not isCursorShowing() then
        showCursor(true)
        invitePopup.forceCursor = true
    end
    setInviteRenderState(true)
end)

addEvent("facc:inviteExpired", true)
addEventHandler("facc:inviteExpired", localPlayer, function() closeInvitePopup() end)

addEvent("facc:clearInvite", true)
addEventHandler("facc:clearInvite", localPlayer, function() closeInvitePopup() end)

renderInvitePopup = function()
    if not invitePopup.active then return end
    F3.ensureComponents()
    local now = getTickCount()
    local leftMs = invitePopup.expiresAt - now
    if leftMs <= 0 then closeInvitePopup() return end
    local secLeft = math.ceil(leftMs / 1000)
    local w, h = 420, 220
    local px, py = (sx - w) / 2, (sy - h) / 2
    F3.drawModalShell(px, py, w, h, "INVITACION DE FACCION", 1)
    dxDrawText(invitePopup.inviter .. " te invito a: " .. invitePopup.factionName, px + 20, py + 50, px + w - 20, py + 95, F3.themeCol(F3.MUTED, 1), 1, F3.fontMedium, "center", "center", true)
    dxDrawText("Tiempo restante: " .. secLeft .. "s", px, py + 100, px + w, py + 125, F3.themeCol(F3.MUTED2, 1), 1, F3.fontRegular, "center", "center")
    local btnW, btnH = 140, 36
    local gap = 20
    local btnY = py + h - 52
    local acceptX = px + (w - (btnW * 2 + gap)) / 2
    local rejectX = acceptX + btnW + gap
    Components_button("green", acceptX, btnY, btnW, btnH, "ACEPTAR", 1, isMouseInPosition(acceptX, btnY, btnW, btnH), F3.fontBold)
    Components_button("danger", rejectX, btnY, btnW, btnH, "RECHAZAR", 1, isMouseInPosition(rejectX, btnY, btnW, btnH), F3.fontBold)
end

addEventHandler("onClientClick", root, function(button, state)
    if button ~= "left" or state ~= "down" or not invitePopup.active then return end
    local w, h = 420, 220
    local px, py = (sx - w) / 2, (sy - h) / 2
    local btnW, btnH = 140, 36
    local gap = 20
    local btnY = py + h - 52
    local acceptX = px + (w - (btnW * 2 + gap)) / 2
    local rejectX = acceptX + btnW + gap
    if isMouseInPosition(acceptX, btnY, btnW, btnH) then
        F3.playUiClick()
        triggerServerEvent("facc:respondInvite", localPlayer, true)
        closeInvitePopup()
        return
    end
    if isMouseInPosition(rejectX, btnY, btnW, btnH) then
        F3.playUiClick()
        triggerServerEvent("facc:respondInvite", localPlayer, false)
        closeInvitePopup()
        return
    end
end)

addEventHandler("onClientClick", root, function(button, state)
    if button == "left" and state == "up" then UI.isDraggingScroll = false end
end)

function F3.showsConquestLogros()
    local t = tonumber(factionData.factionType)
    if t == 1 or t == 2 then
        return false
    end
    return true
end

function F3.factionId()
    return tonumber(factionData.id) or 0
end

function F3.showsRoutes()
    local id = tonumber(factionData.id)
    local cfg = F3RutasSettings
    if not id or type(cfg) ~= "table" or type(cfg.factions) ~= "table" then
        return false
    end
    return cfg.factions[id] == true and (tonumber(factionData.myLevel) or 0) >= 1
end

function F3.getHomeLayout()
    local outerGap, framePad, gap = 14, 12, 8
    local colW, rowH = 168, 124
    local cols = 6
    local gridW = cols * colW + (cols - 1) * gap
    local gridH = 3 * rowH + 2 * gap
    local headerH, stripH, stripGap, headerGap = 74, 54, 12, 10
    local frameW = gridW + framePad * 2
    local frameH = gridH + stripGap + stripH + framePad * 2
    local shellW = frameW + outerGap * 2
    local shellH = headerH + headerGap + frameH + outerGap
    local shellX = math.floor((sx - shellW) / 2)
    local shellY = math.floor((sy - shellH) / 2)
    local frameX = shellX + outerGap
    local frameY = shellY + headerH + headerGap
    local gridX = frameX + framePad
    local gridY = frameY + framePad

    local function cell(c, r, cw, rh)
        local x = (c - 1) * (colW + gap)
        local y = (r - 1) * (rowH + gap)
        local w = cw * colW + (cw - 1) * gap
        local h = rh * rowH + (rh - 1) * gap
        return x, y, w, h
    end

    local fullSpecs = {
        { name = "MI PERFIL", tab = "Perfil", icon = "icons/ic_user", accent = false, c = 1, r = 1, cw = 2, rh = 1, interactive = false, row = 1 },
        { name = "VEHICULOS", tab = "Vehiculos", icon = "icons/ic_car", accent = true, c = 3, r = 1, cw = 2, rh = 2, interactive = true, row = 1 },
        { name = "FACCION", tab = "Editar", icon = "icons/ic_faction", accent = true, c = 5, r = 1, cw = 2, rh = 2, interactive = true, row = 1 },
        { name = "MIEMBROS", tab = "Integrantes", icon = "icons/ic_users", accent = false, c = 1, r = 2, cw = 1, rh = 1, interactive = true, row = 2 },
        { name = "LOGS", tab = "Logs", icon = "icons/ic_logs", accent = false, c = 2, r = 2, cw = 1, rh = 1, interactive = true, row = 2 },
        { name = "RANGOS", tab = "Rangos", icon = "icons/ic_ranks", accent = false, c = 1, r = 3, cw = 1, rh = 1, interactive = true, row = 3 },
        { name = "ROPA", tab = "Uniformes", icon = "icons/ic_clothes", accent = false, c = 2, r = 3, cw = 1, rh = 1, interactive = true, row = 3 },
        { name = "CONQUISTAS", tab = "Conquistas", icon = "icons/ic_map", accent = false, c = 3, r = 3, cw = 2, rh = 1, interactive = true, row = 3 },
        { name = "LOGROS", tab = "Logros", icon = "icons/ic_trophy", accent = false, c = 5, r = 3, cw = 2, rh = 1, interactive = true, row = 3 },
    }
    local compactSpecs = {
        { name = "MI PERFIL", tab = "Perfil", icon = "icons/ic_user", accent = false, c = 1, r = 1, cw = 2, rh = 1, interactive = false, row = 1 },
        { name = "VEHICULOS", tab = "Vehiculos", icon = "icons/ic_car", accent = true, c = 3, r = 1, cw = 2, rh = 2, interactive = true, row = 1 },
        { name = "FACCION", tab = "Editar", icon = "icons/ic_faction", accent = true, c = 5, r = 1, cw = 2, rh = 2, interactive = true, row = 1 },
        { name = "MIEMBROS", tab = "Integrantes", icon = "icons/ic_users", accent = false, c = 1, r = 2, cw = 2, rh = 1, interactive = true, row = 2 },
        { name = "LOGS", tab = "Logs", icon = "icons/ic_logs", accent = false, c = 1, r = 3, cw = 2, rh = 1, interactive = true, row = 3 },
        { name = "RANGOS", tab = "Rangos", icon = "icons/ic_ranks", accent = false, c = 3, r = 3, cw = 2, rh = 1, interactive = true, row = 3 },
        { name = "ROPA", tab = "Uniformes", icon = "icons/ic_clothes", accent = false, c = 5, r = 3, cw = 2, rh = 1, interactive = true, row = 3 },
    }
    local specs = F3.showsConquestLogros() and fullSpecs or compactSpecs
    if F3.showsRoutes() then
        local routed = {}
        for _, spec in ipairs(specs) do
            local copy = {}
            for key, value in pairs(spec) do
                copy[key] = value
            end
            if F3.showsConquestLogros() and spec.tab == "Conquistas" then
                copy.cw = 1
            elseif not F3.showsConquestLogros() and spec.tab == "Uniformes" then
                copy.cw = 1
            end
            routed[#routed + 1] = copy
        end
        if F3.showsConquestLogros() then
            routed[#routed + 1] = { name = "RUTAS", tab = "Rutas", icon = "icons/ic_map", accent = false, c = 4, r = 3, cw = 1, rh = 1, interactive = true, row = 3 }
        else
            routed[#routed + 1] = { name = "RUTAS", tab = "Rutas", icon = "icons/ic_map", accent = false, c = 6, r = 3, cw = 1, rh = 1, interactive = true, row = 3 }
        end
        specs = routed
    end
    local tiles = {}
    for i, spec in ipairs(specs) do
        local rx, ry, w, h = cell(spec.c, spec.r, spec.cw, spec.rh)
        tiles[i] = {
            name = spec.name, tab = spec.tab, icon = spec.icon, accent = spec.accent,
            relX = rx, relY = ry, w = w, h = h, interactive = spec.interactive, row = spec.row,
        }
    end
    return {
        shellX = shellX, shellY = shellY, shellW = shellW, shellH = shellH,
        frameX = frameX, frameY = frameY, frameW = frameW, frameH = frameH,
        gridX = gridX, gridY = gridY, gridW = gridW, gridH = gridH,
        stripX = gridX, stripY = gridY + gridH + stripGap, stripW = gridW, stripH = stripH,
        tiles = tiles,
    }
end

local function getActiveMenuTiles()
    return F3.getHomeLayout().tiles
end

local function drawHomeTileHover(x, y, w, h, alpha)
    local cut = 14
    local col = tocolor(F3.ACCENT[1], F3.ACCENT[2], F3.ACCENT[3], math.floor(235 * alpha))
    dxDrawLine(x, y, x + w - cut, y, col, 1)
    dxDrawLine(x + w - cut, y, x + w, y + cut, col, 1)
    dxDrawLine(x + w, y + cut, x + w, y + h, col, 1)
    dxDrawLine(x + w, y + h, x + cut, y + h, col, 1)
    dxDrawLine(x + cut, y + h, x, y + h - cut, col, 1)
    dxDrawLine(x, y + h - cut, x, y, col, 1)
end

local actionButtons = {
    {name = "ASCENDER", action = "promote", style = "green", reqLevel = 1},
    {name = "DESCENDER", action = "demote", style = "yellow", reqLevel = 1},
    {name = "EXPULSAR", action = "kick", style = "orange", reqLevel = 1},
    {name = "EDITAR SUELDO", action = "salary", style = "blue", reqLevel = 1},
    {name = "SALIR FACCION", action = "leaveStaff", style = "danger", reqStaffDuty = true}
}

function F3.visibleMemberActions()
    local isStaffDuty = getElementData(localPlayer, "account:gmduty") or getElementData(localPlayer, "staffduty") or factionData.isAdmin
    local out = {}
    for _, btn in ipairs(actionButtons) do
        local allow = true
        if btn.reqLevel and factionData.myLevel < btn.reqLevel then allow = false end
        if btn.reqStaffDuty and not isStaffDuty then allow = false end
        if allow then
            out[#out + 1] = btn
        end
    end
    return out
end

function F3.getSubviewLayout()
    local fullW, fullH = 1100, 620
    local mainX = math.floor((sx - fullW) / 2)
    local mainY = math.floor((sy - fullH) / 2)
    local headerH = 70
    local viewX = mainX + 14
    local viewW = fullW - 28
    local viewY = mainY + headerH
    local viewH = fullH - headerH - 14
    local headingH = 42
    local contentY = viewY + headingH
    local contentH = viewH - headingH
    local backSize = 32
    local backX = viewX + viewW - 14 - backSize
    local backY = viewY + math.floor((headingH - backSize) / 2)
    return {
        fullW = fullW, fullH = fullH, mainX = mainX, mainY = mainY,
        headerH = headerH,
        viewX = viewX, viewY = viewY, viewW = viewW, viewH = viewH,
        headingH = headingH, contentY = contentY, contentH = contentH,
        backX = backX, backY = backY, backSize = backSize,
    }
end

function F3.memberListGeom(L)
    local searchBarH = 36
    local searchBarY = L.contentY + 12
    local searchBoxX = L.viewX + 14
    local searchBoxW = 380
    local headerY = searchBarY + searchBarH + 8
    local rowH, rowGap = 34, 4
    local actionsH = 40
    local actionsY = L.viewY + L.viewH - 14 - actionsH
    local rowY0 = headerY + 26
    local avail = actionsY - 8 - rowY0
    local listMax = math.max(1, math.min(9, math.floor(avail / (rowH + rowGap))))
    local innerX = L.viewX + 12
    local innerW = L.viewW - 24
    local idW = 56
    local rest = math.max(0, innerW - idW)
    local fracs = { 1.3, 1, 1.35, 1, 1.15 }
    local sum = 1.3 + 1 + 1.35 + 1 + 1.15
    local names = { "JUGADOR", "PERMISOS", "RANGO FACCIONARIO", "SUELDO", "ESTADO" }
    local cols = { { name = "ID", w = idW } }
    local used = idW
    for i, name in ipairs(names) do
        local w = math.floor(rest * fracs[i] / sum)
        cols[#cols + 1] = { name = name, w = w }
        used = used + w
    end
    cols[#cols].w = cols[#cols].w + (innerW - used)
    return {
        searchBarY = searchBarY, searchBarH = searchBarH,
        searchBoxX = searchBoxX, searchBoxW = searchBoxW,
        headerY = headerY, rowY0 = rowY0, rowH = rowH, rowGap = rowGap,
        actionsY = actionsY, actionsH = actionsH, listMax = listMax,
        innerX = innerX, innerW = innerW, cols = cols,
    }
end

function F3.drawColumnHead(x, y, cols, lineW)
    local curr = x
    for _, col in ipairs(cols) do
        dxDrawText(col.name, curr + 8, y, curr + col.w - 4, y + 20, F3.themeCol({ 169, 156, 162 }, 1), 1, F3.fontSmall, "left", "center", true)
        curr = curr + col.w
    end
    dxDrawLine(x, y + 22, x + (lineW or (curr - x)), y + 22, tocolor(76, 29, 41, 255), 1)
    return y + 28
end

function F3.splitColumns(totalW, names, weights)
    local sum = 0
    for _, n in ipairs(weights) do sum = sum + n end
    local cols, used = {}, 0
    for i, name in ipairs(names) do
        local w = math.floor(totalW * weights[i] / sum)
        cols[i] = { name = name, w = w }
        used = used + w
    end
    cols[#cols].w = cols[#cols].w + (totalW - used)
    return cols
end

function F3.ranksGeom(sub)
    local pad = 16
    local listX = sub.viewX + pad
    local listW = math.floor(sub.viewW * 0.58)
    local createX = listX + listW + pad
    local createW = sub.viewX + sub.viewW - pad - createX
    local rankY = sub.contentY + 42
    local rankH, gap, delSize = 36, 5, 30
    local bottom = sub.viewY + sub.viewH - 16
    local maxVisible = math.max(1, math.floor((bottom - rankY) / (rankH + gap)))
    return {
        listX = listX, listW = listW, createX = createX, createY = rankY, createW = createW, createH = 200,
        rankY = rankY, rankH = rankH, gap = gap, delSize = delSize, maxVisible = maxVisible,
    }
end

function F3.factionGeom(sub)
    local pad, gap = 18, 16
    local x = sub.viewX + pad
    local y = sub.contentY + 16
    local avail = sub.viewW - pad * 2 - gap
    local leftW = math.floor(avail * 0.46)
    local rightX = x + leftW + gap
    local rightW = avail - leftW
    local h = math.min(340, sub.viewY + sub.viewH - 18 - y)
    local btnW = math.floor((rightW - 36) / 2)
    return {
        x = x, y = y, leftW = leftW, h = h,
        rightX = rightX, rightW = rightW,
        btnY = y + h - 64, btnW = btnW, btnH = 36,
    }
end

function F3.logsGeom(sub)
    local x = sub.viewX + 14
    local w = sub.viewW - 28
    local searchY, searchH, searchW = sub.contentY + 12, 36, 420
    local headerY = searchY + searchH + 8
    local rowH, gap = 34, 4
    local rowY0 = headerY + 28
    local bottom = sub.viewY + sub.viewH - 16
    local listMax = math.max(1, math.floor((bottom - rowY0) / (rowH + gap)))
    local cols = F3.splitColumns(w, { "RESPONSABLE", "EXPULSADO", "MOTIVO / RAZON", "FECHA", "HORA" }, { 200, 200, 360, 120, 100 })
    return {
        x = x, w = w, searchY = searchY, searchH = searchH, searchW = searchW,
        headerY = headerY, rowY0 = rowY0, rowH = rowH, gap = gap, listMax = listMax, cols = cols,
    }
end

function F3.conquestGeom(sub)
    local x = sub.viewX + 14
    local w = sub.viewW - 28
    local topY = sub.contentY + 10
    local headerY = topY + 28
    local rowH, gap, btnW, btnH = 36, 4, 150, 28
    local rowY0 = headerY + 28
    local bottom = sub.viewY + sub.viewH - 16
    local listMax = math.max(1, math.floor((bottom - rowY0) / (rowH + gap)))
    local cols = F3.splitColumns(w, { "ZONA / BARRIO", "CIUDAD", "COORDENADAS", "ACCION" }, { 34, 24, 28, 18 })
    return {
        x = x, w = w, topY = topY, headerY = headerY, rowY0 = rowY0,
        rowH = rowH, gap = gap, btnW = btnW, btnH = btnH, listMax = listMax, cols = cols,
    }
end

function F3.uniformGeom(sub)
    local x = sub.viewX + 14
    local w = sub.viewW - 28
    local topY = sub.contentY + 10
    local headerY = topY + 28
    local rowH, gap, btnW, btnH = 38, 4, 140, 28
    local bottom = sub.viewY + sub.viewH - 16
    local rowY0 = headerY + 28
    local listMax = math.max(1, math.floor((bottom - rowY0) / (rowH + gap)))
    local cols = F3.splitColumns(w, { "UNIFORME", "DESCRIPCION", "ESTADO", "ACCION" }, { 34, 28, 18, 20 })
    return {
        x = x, w = w, topY = topY, headerY = headerY, rowY0 = rowY0,
        rowH = rowH, gap = gap, btnW = btnW, btnH = btnH, listMax = listMax, cols = cols,
    }
end

function F3.packActionRow(mainX, fullW, y, items, pad)
    pad = pad or 20
    local gap, h = 10, 40
    local n = #items
    local boxes = {}
    if n < 1 then return boxes end
    local w = (fullW - pad * 2 - gap * (n - 1)) / n
    for i, item in ipairs(items) do
        boxes[i] = {
            item = item,
            x = mainX + pad + (i - 1) * (w + gap),
            y = y,
            w = w,
            h = h,
        }
    end
    return boxes
end

function F3.vehicleActionItems(canDelete)
    local items = {
        { name = "REGENERAR", style = "green", action = "respawn" },
        { name = "TRAER VEHICULO", style = "yellow", action = "warp" },
    }
    if canDelete then
        items[#items + 1] = { name = "ELIMINAR VEH", style = "orange", action = "delete" }
    end
    return items
end

function toggleFactionPanel(key, keyState)
    if animState == "open" or animState == "opening" then
        animState = "closing"
        animStart = getTickCount()
        UI.contextMenu.active = false
        if isElement(UI.rankEditBox) then destroyElement(UI.rankEditBox) end
        if isElement(UI.inviteEditBox) then destroyElement(UI.inviteEditBox) end
        if isElement(UI.memberSearchEdit) then destroyElement(UI.memberSearchEdit) UI.memberSearchEdit = nil end
        if isElement(UI.vehicleSearchEdit) then destroyElement(UI.vehicleSearchEdit) UI.vehicleSearchEdit = nil end
        if isElement(UI.logsSearchEdit) then destroyElement(UI.logsSearchEdit) UI.logsSearchEdit = nil end
        UI.draggingRank = nil
        if type(F3Rutas_close) == "function" then F3Rutas_close() end
        shutdownFactionPanelControls()
    elseif animState == "closed" then
        if getElementHealth(localPlayer) < 10 then
            outputChatBox("Estas demasiado herido para ver esto.", 255, 0, 0)
            return
        end
        local fIndex = 1
        if key == "F4" then fIndex = 2 end
        triggerServerEvent("facc:show", localPlayer, fIndex)
    end
end
bindKey("F3", "down", toggleFactionPanel)
bindKey("F4", "down", toggleFactionPanel)

addEvent("facc:show", true)
addEventHandler("facc:show", root, function(fid, members, money, name, ranks, isAdmin, warnings, warningLogs, vehicles, memberSlotCap, memberCountTowardCap, kickLogs, conquestData, uniformData, factionType)
    local wasOpen = isPanelOpen
    local previousTab = currentTab
    local selectedName = nil
    if wasOpen and UI.selectedMemberIndex and UI.selectedMemberIndex > 0 and factionData.members[UI.selectedMemberIndex] then
        selectedName = factionData.members[UI.selectedMemberIndex][1]
    end

    factionData.id = fid
    factionData.members = members or {}
    factionData.presupuesto = money or 0
    factionData.name = name or "Faccion"
    factionData.ranks = ranks or {}
    factionData.warnings = warnings or 0
    factionData.warningLogs = warningLogs or {}
    factionData.vehicles = vehicles or {}
    factionData.isAdmin = isAdmin and true or false
    factionData.memberSlotCap = tonumber(memberSlotCap)
    factionData.memberCountTowardCap = tonumber(memberCountTowardCap)
    factionData.kickLogs = kickLogs or {}
    factionData.conquest = conquestData
    factionData.uniforms = uniformData
    factionData.factionType = tonumber(factionType)

    factionData.myLevel = 0
    local myName = getPlayerName(localPlayer):gsub("_", " ")
    for _, m in ipairs(factionData.members) do
        if type(m) == "table" and m[1] == myName then
            factionData.myLevel = tonumber(m[2]) or 0
            break
        end
    end
    if isAdmin or getElementData(localPlayer, "account:gmduty") then factionData.myLevel = 2 end
    if F3.showsRoutes() and type(F3Rutas_request) == "function" then
        F3Rutas_request(factionData.id)
    elseif type(F3Rutas_close) == "function" then
        F3Rutas_close()
    end

    if animState == "closed" then
        animState = "opening"
        animStart = getTickCount()
        isPanelOpen = true
        setPanelRenderState(true)
        showCursor(true)
        currentTab = "Menu"
        UI.animTabState = nil
        UI.expandingTile = nil
        UI.selectedMemberIndex = 0
        UI.selectedVehicleIndex = 0
        UI.scrollOffset = 0
        UI.logsScrollOffset = 0
        UI.rankScroll = 0
        UI.uniformsScroll = 0
        UI.conquestScroll = 0
        UI.vehicleStatusFilter = "todos"
        UI.vehicleTypeFilter = "todos"
        UI.contextMenu.active = false
        UI.draggingRank = nil
        UI.newRankInput = ""
        if isElement(UI.rankEditBox) then guiSetText(UI.rankEditBox, "") end
    else
        currentTab = previousTab
        UI.selectedMemberIndex = 0
        if selectedName then
            for i, m in ipairs(factionData.members) do
                if type(m) == "table" and m[1] == selectedName then
                    UI.selectedMemberIndex = i
                    break
                end
            end
        end
        rebuildMemberFilter()
        if UI.scrollOffset > F3.memberScrollMax() then
            UI.scrollOffset = F3.memberScrollMax()
        end
        if (not F3.showsConquestLogros() and (currentTab == "Conquistas" or currentTab == "Logros")) or (currentTab == "Rutas" and not F3.showsRoutes()) then
            currentTab = "Menu"
            UI.animTabState = nil
            UI.expandingTile = nil
            if type(F3Rutas_close) == "function" then F3Rutas_close() end
        end
    end
end)

addEvent("facc:updatePanel", true)
addEventHandler("facc:updatePanel", root, function(fid, members, money, name, ranks)
    if isPanelOpen and factionData.id == fid then
        factionData.members = members or {}
        factionData.presupuesto = money or 0
        factionData.ranks = ranks or {}
        factionData.myLevel = 0
        local myName = getPlayerName(localPlayer):gsub("_", " ")
        for _, m in ipairs(factionData.members) do
            if m[1] == myName then
                factionData.myLevel = tonumber(m[2]) or 0
                break
            end
        end
        if getElementData(localPlayer, "account:gmduty") then factionData.myLevel = 2 end
        if currentTab == "Rutas" and not F3.showsRoutes() then
            currentTab = "Menu"
            UI.animTabState = nil
            UI.expandingTile = nil
            if type(F3Rutas_close) == "function" then F3Rutas_close() end
        end
    end
end)

local function getTileAnimOffset(tileIndex, tileRow, now)
    local elapsed = now - animStart
    local staggerDelay = (tileIndex - 1) * UI.TILE_ANIM_STAGGER
    local tileElapsed = elapsed - staggerDelay

    if animState == "opening" then
        if tileElapsed <= 0 then
            return (tileRow == 1) and -UI.TILE_ANIM_DISTANCE or UI.TILE_ANIM_DISTANCE, 0
        end
        local progress = math.min(1, tileElapsed / UI.TILE_ANIM_DURATION)
        local _, yOff, alphaVal = interpolateBetween(
            0, (tileRow == 1) and -UI.TILE_ANIM_DISTANCE or UI.TILE_ANIM_DISTANCE, 0,
            0, 0, 255,
            progress, "OutBack"
        )
        return yOff, alphaVal
    elseif animState == "closing" then
        if tileElapsed <= 0 then
            return 0, 255
        end
        local progress = math.min(1, tileElapsed / (UI.TILE_ANIM_DURATION * 0.6))
        local _, yOff, alphaVal = interpolateBetween(
            0, 0, 255,
            0, (tileRow == 1) and -UI.TILE_ANIM_DISTANCE or UI.TILE_ANIM_DISTANCE, 0,
            progress, "InBack"
        )
        return yOff, alphaVal
    end
    return 0, 255
end

renderFactionPanel = function()
    F3.ensureComponents()
    UI.vehicleScrollHit = nil
    local now = getTickCount()
    local globalAlpha = 1

    if animState == "opening" then
        local totalDuration = UI.TILE_ANIM_DURATION + (5 * UI.TILE_ANIM_STAGGER) + 100
        if now - animStart >= totalDuration then
            animState = "open"
            globalAlpha = 1
        end
    elseif animState == "closing" then
        local totalDuration = (UI.TILE_ANIM_DURATION * 0.6) + (5 * UI.TILE_ANIM_STAGGER) + 100
        if now - animStart >= totalDuration then
            animState = "closed"
            globalAlpha = 0
            isPanelOpen = false
            setPanelRenderState(false)
            if not invitePopup.active then
                guiSetInputEnabled(false)
                local n = 0
                while isCursorShowing() and n < 12 do
                    showCursor(false)
                    n = n + 1
                end
            end
        end
    elseif animState == "closed" then
        return
    elseif animState == "open" then
        globalAlpha = 1
    end

    dxDrawRectangle(0, 0, sx, sy, tocolor(0, 0, 0, 140 * globalAlpha))

    local home = F3.getHomeLayout()
    local x, y = home.gridX, home.gridY

    if currentTab == "Menu" and not UI.animTabState then
        local facNameUpper = string.upper(factionData.name or "Faccion")
        local titleAlpha = 255
        if animState == "opening" then
            local tProg = math.min(1, (now - animStart) / 400)
            titleAlpha = 255 * tProg
        elseif animState == "closing" then
            local tProg = math.min(1, (now - animStart) / 200)
            titleAlpha = 255 * (1 - tProg)
        end
        local titleA = titleAlpha / 255

        local shellX, shellY, shellW, shellH = home.shellX, home.shellY, home.shellW, home.shellH
        if not Components_draw("panels/menu_shell", shellX, shellY, shellW, shellH, titleA) then
            if not Components_draw("panels/bg", shellX, shellY, shellW, shellH, titleA) then
                if type(UI_roundRect) == "function" then
                    UI_roundRect(shellX, shellY, shellW, shellH, 11, 13, 16, math.floor(245 * titleA), 16)
                else
                    dxDrawRectangle(shellX, shellY, shellW, shellH, tocolor(11, 13, 16, math.floor(245 * titleA)))
                end
            end
        end
        local tickCol = tocolor(F3.ACCENT[1], F3.ACCENT[2], F3.ACCENT[3], math.floor(220 * titleA))
        dxDrawLine(shellX + 8, shellY + 8, shellX + 24, shellY + 8, tickCol, 1)
        dxDrawLine(shellX + 8, shellY + 8, shellX + 8, shellY + 24, tickCol, 1)
        dxDrawLine(shellX + shellW - 24, shellY + shellH - 8, shellX + shellW - 8, shellY + shellH - 8, tickCol, 1)
        dxDrawLine(shellX + shellW - 8, shellY + shellH - 24, shellX + shellW - 8, shellY + shellH - 8, tickCol, 1)

        local titleW = dxGetTextWidth(facNameUpper, 1, F3.fontTitle)
        local cashX = F3.drawCashBadge(home.gridX + home.gridW, shellY + 14, titleA)
        local nameRight = math.min(home.gridX + titleW + 48, cashX - 12)
        Components_draw("icons/ic_faction", home.gridX, shellY + 16, 22, 22, titleA, F3.ACCENT[1], F3.ACCENT[2], F3.ACCENT[3])
        dxDrawText(facNameUpper, home.gridX + 30, shellY + 8, nameRight, shellY + 32, F3.themeCol(F3.INK, titleA), 1, F3.fontTitle, "left", "center", true)
        dxDrawText("MENÚ FACCIONARIO", home.gridX + 30, shellY + 34, cashX - 12, shellY + 52, F3.themeCol(F3.ACCENT, titleA), 1, F3.fontKicker, "left", "center", true)

        if not Components_draw("panels/options_frame", home.frameX, home.frameY, home.frameW, home.frameH, titleA) then
            dxDrawRectangle(home.frameX, home.frameY, home.frameW, home.frameH, tocolor(20, 16, 22, math.floor(235 * titleA)))
        end

        for idx, tile in ipairs(home.tiles) do
            local tX = home.gridX + tile.relX
            local tY = home.gridY + tile.relY

            local yOff, tileAlpha = getTileAnimOffset(idx, tile.row, now)
            if animState == "open" then yOff = 0 tileAlpha = 255 end

            local alphaInt = math.floor(math.max(0, math.min(255, tileAlpha)))
            local a = alphaInt / 255
            local hovered = animState == "open" and tile.interactive and isMouseInPosition(tX, tY, tile.w, tile.h)
            local drawY = tY + yOff - (hovered and 2 or 0)
            local kind = "sm"
            if tile.w >= 300 and tile.h >= 200 then kind = "tall"
            elseif tile.w >= 300 then kind = "wide" end
            local tileKey = (tile.accent and "panels/tile_accent_" or "panels/tile_") .. kind
            if not Components_get(tileKey) then
                tileKey = tile.accent and "panels/tile_accent" or "panels/tile"
            end
            if not Components_draw(tileKey, tX, drawY, tile.w, tile.h, a) then
                if type(UI_roundRect) == "function" then
                    UI_roundRect(tX, drawY, tile.w, tile.h, 20, 24, 31, math.floor(245 * a), 12)
                else
                    dxDrawRectangle(tX, drawY, tile.w, tile.h, tocolor(20, 24, 31, math.floor(245 * a)))
                end
            end
            if tile.icon then
                Components_draw(tile.icon, tX + tile.w - 34, drawY + 12, 20, 20, a * 0.75, 184, 174, 178)
            end
            if tile.tab == "Rangos" then
                local mark = 46
                Components_draw("icons/ic_ranks", tX + tile.w - mark - 12, drawY + tile.h - mark - 8, mark, mark, a * 0.38, 210, 200, 204)
            elseif tile.tab == "Uniformes" then
                local mark = 46
                Components_draw("icons/ic_clothes", tX + tile.w - mark - 12, drawY + tile.h - mark - 8, mark, mark, a * 0.38, 210, 200, 204)
            elseif tile.tab == "Editar" then
                local infoS = 92
                Components_draw("icons/ic_info", tX + tile.w - infoS - 18, drawY + tile.h - infoS - 12, infoS, infoS, a * 0.92, 236, 236, 236)
            end

            local titleY = drawY + 12
            local subY = drawY + 34
            dxDrawText(tile.name, tX + 14, titleY, tX + tile.w - 48, titleY + 20, F3.themeCol(F3.INK, a), 1, F3.fontBig, "left", "center")

            if tile.tab == "Perfil" then
                local myName = getPlayerName(localPlayer):gsub("_", " ")
                local myRankID = 1
                local myHours = 0
                for _, m in ipairs(factionData.members) do
                    if type(m) == "table" and m[1] == myName then
                        myRankID = tonumber(m[3]) or 1
                        myHours = tonumber(m[7]) or 0
                        break
                    end
                end
                local myRankName = factionData.ranks[myRankID] or ("Rango " .. myRankID)
                local uID = tostring(getElementData(localPlayer, "data.userid") or "N/A")

                dxDrawText(myName, tX + 14, subY, tX + tile.w - 14, subY + 18, F3.themeCol(F3.INK, a), 1, F3.fontBold, "left", "center")
                dxDrawText(myRankName, tX + 14, subY + 22, tX + tile.w - 14, subY + 40, F3.themeCol(F3.ACCENT, a), 1, F3.fontBold, "left", "center")
                dxDrawText("UserID  " .. uID .. "   ·   " .. myHours .. " hrs", tX + 14, subY + 44, tX + tile.w - 14, subY + 62, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center")

            elseif tile.tab == "Integrantes" then
                local cupo = F3.factionCupoLabel()
                local count = #(factionData.members or {})
                local line = cupo and (cupo .. " cupo") or (count .. " integrantes registrados")
                dxDrawText(line, tX + 14, subY, tX + tile.w - 14, subY + 20, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center", true)
            elseif tile.tab == "Vehiculos" then
                local count = #(factionData.vehicles or {})
                dxDrawText(count .. " vehiculos en flota", tX + 14, subY, tX + tile.w - 14, subY + 20, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center")
                local flotaY = drawY + tile.h - 28
                local imgW = tile.w - 28
                local imgH = math.floor(imgW * 411 / 778)
                local maxH = flotaY - (subY + 24)
                if imgH > maxH then
                    imgH = math.max(40, maxH)
                    imgW = math.floor(imgH * 778 / 411)
                end
                local imgX = tX + math.floor((tile.w - imgW) / 2)
                local imgY = subY + 24 + math.floor((flotaY - (subY + 24) - imgH) / 2)
                dxDrawImage(imgX, imgY, imgW, imgH, "imgs/card_vehicles.png", 0, 0, 0, tocolor(255, 255, 255, math.floor(255 * a)))
                dxDrawText("FLOTA  ACTIVA", tX + 14, flotaY, tX + tile.w - 14, drawY + tile.h - 8, F3.themeCol({ 168, 153, 159 }, a * 0.9), 1, F3.fontKicker, "center", "center")
            elseif tile.tab == "Rangos" then
                local count = #(factionData.ranks or {})
                dxDrawText(count .. " rangos configurados", tX + 14, subY, tX + tile.w - 14, subY + 20, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center", true)
            elseif tile.tab == "Editar" then
                local warnCount = factionData.warnings or 0
                dxDrawText("Advertencias   " .. warnCount .. " / 3", tX + 14, subY, tX + tile.w - 14, subY + 20, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center")
                dxDrawText("$" .. formatMoney(factionData.presupuesto), tX + 14, subY + 28, tX + tile.w - 120, subY + 62, F3.themeCol(F3.GREEN, a), 1, F3.fontTitle, "left", "center", true)
            elseif tile.tab == "Logs" then
                local logCount = #(factionData.kickLogs or {})
                dxDrawText(logCount .. " registros", tX + 14, subY, tX + tile.w - 14, subY + 20, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center", true)
            elseif tile.tab == "Conquistas" then
                local cCount = (factionData.conquest and factionData.conquest.count) or 0
                dxDrawText(cCount .. " zonas conquistadas", tX + 14, subY, tX + tile.w - 14, subY + 20, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center", true)
            elseif tile.tab == "Uniformes" then
                local uCount = (factionData.uniforms and factionData.uniforms.uniforms and #factionData.uniforms.uniforms) or 0
                dxDrawText(uCount .. " uniformes disponibles", tX + 14, subY, tX + tile.w - 14, subY + 20, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center", true)
            elseif tile.tab == "Rutas" then
                local total = "Conductores"
                if type(F3RutasUI) == "table" and tonumber(F3RutasUI.factionId) == tonumber(factionData.id) and F3RutasUI.enabled then
                    total = tostring(F3RutasUI.total or 0) .. " rutas"
                end
                dxDrawText(total, tX + 14, subY, tX + tile.w - 14, subY + 20, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center", true)
            elseif tile.tab == "Logros" then
                local done, total = 0, 9
                if type(F3LogrosUI) == "table" and type(F3LogrosUI.data) == "table" then
                    done = tonumber(F3LogrosUI.data.completed) or 0
                    total = tonumber(F3LogrosUI.data.total) or total
                end
                dxDrawText(done .. " / " .. total .. " completados", tX + 14, drawY + 42, tX + tile.w - 14, drawY + 70, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "top", true, true)
            end
            if hovered then
                drawHomeTileHover(tX, drawY, tile.w, tile.h, a)
            end
        end

        local online, totalMembers = 0, #(factionData.members or {})
        for _, member in ipairs(factionData.members or {}) do
            if type(member) == "table" and tonumber(member[5]) == -1 then
                online = online + 1
            end
        end
        local stripA = titleA
        if not Components_draw("panels/strip", home.stripX, home.stripY, home.stripW, home.stripH, stripA) then
            dxDrawRectangle(home.stripX, home.stripY, home.stripW, home.stripH, tocolor(11, 11, 15, math.floor(230 * stripA)))
        end
        local stripCols = {
            { "ESTADO DEL SERVICIO", online > 0 and "OPERATIVO" or "SIN SERVICIO", true },
            { "MIEMBROS EN LINEA", online .. " / " .. totalMembers, false },
            { "ADVERTENCIAS", tostring(factionData.warnings or 0) .. " / 3", false },
            { "CUPO DE MIEMBROS", F3.factionCupoLabel() or (tostring(totalMembers) .. " miembros"), false },
        }
        local cellW = home.stripW / #stripCols
        for i, col in ipairs(stripCols) do
            local cx = home.stripX + (i - 1) * cellW
            dxDrawText(col[1], cx + 14, home.stripY + 6, cx + cellW - 8, home.stripY + 22, F3.themeCol(F3.MUTED2, stripA), 1, F3.fontSmall, "left", "center", true)
            if col[3] then
                local dotKey = online > 0 and "widgets/dot_green" or "widgets/dot_red"
                if not Components_draw(dotKey, cx + 12, home.stripY + 28, 10, 10, stripA) then
                    dxDrawRectangle(cx + 12, home.stripY + 30, 7, 7, tocolor(34, 219, 119, math.floor(255 * stripA)))
                end
                dxDrawText(col[2], cx + 26, home.stripY + 24, cx + cellW - 8, home.stripY + 46, F3.themeCol(F3.INK, stripA), 1, F3.fontBold, "left", "center", true)
            else
                dxDrawText(col[2], cx + 12, home.stripY + 24, cx + cellW - 8, home.stripY + 46, F3.themeCol(F3.INK, stripA), 1, F3.fontBold, "left", "center", true)
            end
            if i < #stripCols then
                dxDrawLine(cx + cellW, home.stripY + 8, cx + cellW, home.stripY + home.stripH - 8, tocolor(50, 21, 29, math.floor(255 * stripA)), 1)
            end
        end

    elseif UI.animTabState then
        local tW, tH = 1100, 620
        local tX, tY = (sx - tW) / 2, (sy - tH) / 2 + 30
        local tileX = UI.expandFromX or (home.gridX + (UI.expandingTile and UI.expandingTile.relX or 0))
        local tileY = UI.expandFromY or (home.gridY + (UI.expandingTile and UI.expandingTile.relY or 0))
        local tileW = UI.expandingTile and UI.expandingTile.w or 200
        local tileH = UI.expandingTile and UI.expandingTile.h or 200

        local elapsed = now - UI.animTabStart
        local duration = 320
        local progress = math.min(1, elapsed / duration)

        local curX, curY, curW, curH, alphaVal

        if UI.animTabState == "expanding" then
            curX, curY, alphaVal = interpolateBetween(tileX, tileY, 150, tX, tY, 240, progress, "OutQuad")
            curW, curH, _ = interpolateBetween(tileW, tileH, 0, tW, tH, 0, progress, "OutQuad")
            if not Components_draw("panels/bg", curX, curY, curW, curH, alphaVal / 255) then
                if type(UI_roundRect) == "function" then
                    UI_roundRect(curX, curY, curW, curH, 11, 13, 16, alphaVal, 16)
                else
                    dxDrawRectangle(curX, curY, curW, curH, tocolor(11, 13, 16, alphaVal))
                end
            end
            if progress >= 1 then
                currentTab = UI.pendingTab
                UI.animTabState = nil
                if currentTab == "Logros" and type(F3Logros_request) == "function" then
                    F3LogrosUI.scroll = 0
                    F3Logros_request(factionData.id)
                elseif currentTab == "Rutas" and type(F3Rutas_request) == "function" then
                    F3RutasUI.scroll = 0
                    F3Rutas_request(factionData.id)
                end
            end
        elseif UI.animTabState == "collapsing" then
            curX, curY, alphaVal = interpolateBetween(tX, tY, 240, tileX, tileY, 150, progress, "InQuad")
            curW, curH, _ = interpolateBetween(tW, tH, 0, tileW, tileH, 0, progress, "InQuad")
            if not Components_draw("panels/bg", curX, curY, curW, curH, alphaVal / 255) then
                if type(UI_roundRect) == "function" then
                    UI_roundRect(curX, curY, curW, curH, 11, 13, 16, alphaVal, 16)
                else
                    dxDrawRectangle(curX, curY, curW, curH, tocolor(11, 13, 16, alphaVal))
                end
            end
            if progress >= 1 then
                currentTab = "Menu"
                UI.animTabState = nil
                UI.expandingTile = nil
            end
        end

    else
        local L = F3.getSubviewLayout()
        local fullW, fullH = L.fullW, L.fullH
        local mainX, mainY = L.mainX, L.mainY
        local contentY, contentH = L.contentY, L.contentH

        if not Components_draw("panels/bg", mainX, mainY, fullW, fullH, 1) then
            if type(UI_roundRect) == "function" then
                UI_roundRect(mainX, mainY, fullW, fullH, 11, 13, 16, 245, 18)
            else
                dxDrawRectangle(mainX, mainY, fullW, fullH, tocolor(11, 13, 16, 245))
            end
        end
        local tickCol = tocolor(F3.ACCENT[1], F3.ACCENT[2], F3.ACCENT[3], 220)
        dxDrawLine(mainX + 8, mainY + 8, mainX + 24, mainY + 8, tickCol, 1)
        dxDrawLine(mainX + 8, mainY + 8, mainX + 8, mainY + 24, tickCol, 1)
        dxDrawLine(mainX + fullW - 24, mainY + fullH - 8, mainX + fullW - 8, mainY + fullH - 8, tickCol, 1)
        dxDrawLine(mainX + fullW - 8, mainY + fullH - 24, mainX + fullW - 8, mainY + fullH - 8, tickCol, 1)

        local facNameUpper = string.upper(factionData.name or "Faccion")
        local sectionNames = {Integrantes = "MIEMBROS", Vehiculos = "VEHICULOS", Rangos = "RANGOS", Editar = "FACCION", Logs = "LOGS", Conquistas = "CONQUISTAS", Uniformes = "ROPA", Logros = "LOGROS", Rutas = "RUTAS"}
        local sectionName = sectionNames[currentTab] or currentTab:upper()
        local titleW = dxGetTextWidth(facNameUpper, 1, F3.fontTitle)
        local cashX = F3.drawCashBadge(mainX + fullW - 22, mainY + 16, 1)
        local nameRight = math.min(mainX + titleW + 70, cashX - 12)
        Components_draw("icons/ic_faction", mainX + 22, mainY + 18, 22, 22, 1, F3.ACCENT[1], F3.ACCENT[2], F3.ACCENT[3])
        dxDrawText(facNameUpper, mainX + 52, mainY + 8, nameRight, mainY + 32, F3.themeCol(F3.INK, 1), 1, F3.fontTitle, "left", "center", true)
        dxDrawText("MENÚ FACCIONARIO", mainX + 52, mainY + 32, cashX - 12, mainY + 52, F3.themeCol(F3.ACCENT, 1), 1, F3.fontKicker, "left", "center", true)

        if not Components_draw("panels/content", L.viewX, L.viewY, L.viewW, L.viewH, 1) then
            dxDrawRectangle(L.viewX, L.viewY, L.viewW, L.viewH, tocolor(16, 12, 16, 240))
        end
        dxDrawText(sectionName, L.viewX + 16, L.viewY, L.backX - 8, L.viewY + L.headingH, F3.themeCol(F3.ACCENT, 1), 1, F3.fontTitle, "left", "center", true)
        local backHover = isMouseInPosition(L.backX, L.backY, L.backSize, L.backSize)
        Components_draw("buttons/btn_close", L.backX, L.backY, L.backSize, L.backSize, 1)
        Components_draw("icons/ic_back", L.backX + 8, L.backY + 8, 16, 16, backHover and 1 or 0.85)
        dxDrawLine(L.viewX + 10, L.viewY + L.headingH, L.viewX + L.viewW - 10, L.viewY + L.headingH, tocolor(61, 24, 34, 255), 1)
        if currentTab == "Integrantes" then
            if not isElement(UI.memberSearchEdit) then
                UI.memberSearchEdit = guiCreateEdit(-1000, -1000, 0, 0, UI.memberSearchInput or "", false)
                guiSetProperty(UI.memberSearchEdit, "MaxTextLength", "64")
                addEventHandler("onClientGUIChanged", UI.memberSearchEdit, function()
                    UI.memberSearchInput = guiGetText(source) or ""
                    UI.scrollOffset = 0
                end)
            end
            pullSearchEdit(UI.memberSearchEdit, "memberSearchInput")
            rebuildMemberFilter()
            local G = F3.memberListGeom(L)
            local listMaxRows = G.listMax
            local maxScrollM = math.max(0, #UI.FILTERED_MEMBERS - listMaxRows)
            if UI.scrollOffset > maxScrollM then UI.scrollOffset = maxScrollM end

            local searchBarY = G.searchBarY
            local searchBarH = G.searchBarH
            local searchBoxX = G.searchBoxX
            local searchBoxW = G.searchBoxW
            local mFocused = isElement(UI.memberSearchEdit) and guiGetInputEnabled()
            F3.drawSearchBox(searchBoxX, searchBarY, searchBoxW, searchBarH, UI.memberSearchInput, "Buscar miembro...", mFocused, 1)
            local cupoLbl = F3.factionCupoLabel()
            local resultLbl = #UI.FILTERED_MEMBERS .. " resultados"
            if cupoLbl then resultLbl = "Cupo " .. cupoLbl .. "    ·    " .. resultLbl end
            dxDrawText(resultLbl, searchBoxX + searchBoxW + 16, searchBarY, L.viewX + L.viewW - 16, searchBarY + searchBarH, F3.themeCol({ 158, 144, 150 }, 1), 1, F3.fontRegular, "left", "center", true)

            local cols = G.cols
            local headerY = G.headerY
            local currX = G.innerX
            for _, col in ipairs(cols) do
                dxDrawText(col.name, currX, headerY, currX + col.w, headerY + 20, F3.themeCol({ 169, 156, 162 }, 1), 1, F3.fontSmall, "left", "center")
                currX = currX + col.w
            end
            dxDrawLine(G.innerX, headerY + 22, G.innerX + G.innerW, headerY + 22, tocolor(76, 29, 41, 255), 1)

            local rowY = G.rowY0
            local rowH = G.rowH

            for slot = 1, listMaxRows do
                local listPos = UI.scrollOffset + slot
                local i = UI.FILTERED_MEMBERS[listPos]
                if not i then break end
                local member = factionData.members[i]
                if member then
                    local name = member[1]
                    local leaderLvl = tonumber(member[2]) or 0
                    local rankID = tonumber(member[3]) or 1
                    local sueldo = tonumber(member[4]) or 0
                    local daysOffline = tonumber(member[5]) or 0

                    local permisos = "Sin permisos"
                    if leaderLvl == 1 then
                        permisos = "Lider"
                    elseif leaderLvl == 2 then
                        permisos = "Directivo"
                    end
                    local permColor = F3.themeCol({ 169, 173, 179 }, 1)

                    local rangoNombre = factionData.ranks[rankID] or "Rango " .. rankID

                    local estado = "Inactivo (" .. daysOffline .. " d)"
                    local estadoDot = "widgets/dot_red"
                    local estadoCol = F3.themeCol(F3.MUTED, 1)
                    if daysOffline == -1 then
                        estado = "Activo"
                        estadoDot = "widgets/dot_green"
                        estadoCol = F3.themeCol(F3.GREEN, 1)
                    end

                    local hovered = isMouseInPosition(G.innerX, rowY, G.innerW, rowH)
                    Components_row(G.innerX, rowY, G.innerW, rowH, 1, UI.selectedMemberIndex == i, hovered)

                    local textY = rowY
                    local textH = rowY + rowH
                    local pID = member[6] or -1
                    local idText = "OFF"
                    if daysOffline == -1 and pID ~= -1 then idText = tostring(pID) end
                    local cells = {
                        { idText, F3.themeCol(F3.MUTED, 1), F3.fontRegular },
                        { name:gsub("_", " "), F3.themeCol(F3.INK, 1), F3.fontBold },
                        { permisos, permColor, F3.fontBold },
                        { rangoNombre, F3.themeCol(F3.MUTED, 1), F3.fontRegular },
                        { "$" .. formatMoney(sueldo), F3.themeCol(F3.GREEN, 1), F3.fontBold },
                    }
                    currX = G.innerX
                    for ci, cell in ipairs(cells) do
                        local cw = cols[ci].w
                        dxDrawText(cell[1], currX + 8, textY, currX + cw - 6, textH, cell[2], 1, cell[3], "left", "center", true)
                        currX = currX + cw
                    end
                    local estadoW = cols[6].w
                    Components_draw(estadoDot, currX + 8, rowY + 11, 10, 10, 1)
                    dxDrawText(estado, currX + 24, textY, currX + estadoW - 6, textH, estadoCol, 1, F3.fontRegular, "left", "center", true)

                    rowY = rowY + rowH + G.rowGap
                end
            end

            local listH = listMaxRows * (rowH + G.rowGap) - G.rowGap
            F3.drawScrollBar(G.innerX + G.innerW - 4, G.rowY0, listH, UI.scrollOffset, #UI.FILTERED_MEMBERS, listMaxRows)

            local memberBoxes = F3.packActionRow(L.viewX, L.viewW, G.actionsY, F3.visibleMemberActions(), 14)
            for _, box in ipairs(memberBoxes) do
                local btn = box.item
                Components_button(btn.style or "secondary", box.x, box.y, box.w, G.actionsH, btn.name, 1, isMouseInPosition(box.x, box.y, box.w, box.h), F3.fontKicker)
            end

        elseif currentTab == "Vehiculos" then
            if not isElement(UI.vehicleSearchEdit) then
                UI.vehicleSearchEdit = guiCreateEdit(-1000, -1000, 0, 0, UI.vehicleSearchInput or "", false)
                guiSetProperty(UI.vehicleSearchEdit, "MaxTextLength", "64")
                addEventHandler("onClientGUIChanged", UI.vehicleSearchEdit, function()
                    UI.vehicleSearchInput = guiGetText(source) or ""
                    UI.scrollOffset = 0
                end)
            end
            pullSearchEdit(UI.vehicleSearchEdit, "vehicleSearchInput")
            rebuildVehicleFilter()
            local sub = F3.getSubviewLayout()
            local L = F3.getVehiclesPanelLayout(sub.viewX, sub.contentY, sub.viewW, sub.contentH)
            local maxScrollV = F3.vehicleScrollMax(#UI.FILTERED_VEHICLES, L.pageSize, L.cols)
            UI.scrollOffset = math.floor((tonumber(UI.scrollOffset) or 0) / L.cols) * L.cols
            if UI.scrollOffset > maxScrollV then UI.scrollOffset = maxScrollV end
            if UI.scrollOffset < 0 then UI.scrollOffset = 0 end
            local vFocused = isElement(UI.vehicleSearchEdit) and guiGetInputEnabled()
            F3.drawSearchBox(L.searchX, L.searchY, L.searchW, L.searchH, UI.vehicleSearchInput, "Modelo, matricula o ID...", vFocused, 1)

            local statusFilt = UI.vehicleStatusFilter or "todos"
            local typeFilt = UI.vehicleTypeFilter or "todos"
            for _, chip in ipairs(L.chips) do
                local active = (chip.kind == "type") and (typeFilt == chip.id) or (chip.kind ~= "type" and statusFilt == chip.id)
                local hover = isMouseInPosition(chip.x, chip.y, chip.w, chip.h)
                local style = "secondary"
                if active then
                    style = (chip.kind == "type") and "blue" or "primary"
                end
                Components_button(style, chip.x, chip.y, chip.w, chip.h, chip.label, 1, hover and not active, F3.fontBold)
            end

            local shown = 0
            local originX = L.searchX - L.pad
            for slot = 0, L.pageSize - 1 do
                local listPos = UI.scrollOffset + slot + 1
                local i = UI.FILTERED_VEHICLES[listPos]
                if not i then break end
                local veh = factionData.vehicles[i]
                if veh then
                    local col = slot % L.cols
                    local row = math.floor(slot / L.cols)
                    local cx = originX + L.pad + col * (L.cardW + L.gap)
                    local cy = L.listTop + row * (L.cardH + L.gap)
                    local hovered = isMouseInPosition(cx, cy, L.cardW, L.cardH)
                    F3.drawFactionVehicleCard(veh, cx, cy, L.cardW, L.cardH, UI.selectedVehicleIndex == i, hovered, 1)
                    shown = shown + 1
                end
            end

            if shown == 0 then
                UI.vehicleScrollHit = nil
                dxDrawText("No hay vehiculos con este filtro.", originX, L.listTop, originX + sub.viewW, L.listBot, F3.themeCol(F3.MUTED, 1), 1, F3.fontRegular, "center", "center")
            else
                local listH = L.rowsVisible * (L.cardH + L.gap) - L.gap
                F3.drawScrollBar(originX + sub.viewW - L.pad - 4, L.listTop, listH, UI.scrollOffset, L.pageSize + maxScrollV, L.pageSize)
                UI.vehicleScrollHit = {
                    x = originX + sub.viewW - L.pad - 18,
                    y = L.listTop,
                    w = 22,
                    h = listH,
                    max = maxScrollV,
                    step = L.cols,
                }
                if #UI.FILTERED_VEHICLES > L.pageSize then
                    local from = UI.scrollOffset + 1
                    local to = math.min(#UI.FILTERED_VEHICLES, UI.scrollOffset + L.pageSize)
                    dxDrawText(from .. "-" .. to .. " / " .. #UI.FILTERED_VEHICLES, originX + L.pad, L.actionsY - 18, originX + sub.viewW - L.pad - 12, L.actionsY - 2, F3.themeCol(F3.MUTED2, 1), 1, F3.fontRegular, "right", "center")
                end
            end

            local canDeleteVeh = factionData.isAdmin or getElementData(localPlayer, "account:gmduty") and true or false
            local vehBoxes = F3.packActionRow(sub.viewX, sub.viewW, L.actionsY, F3.vehicleActionItems(canDeleteVeh), L.pad)
            for _, box in ipairs(vehBoxes) do
                Components_button(box.item.style, box.x, box.y, box.w, box.h, box.item.name, 1, isMouseInPosition(box.x, box.y, box.w, box.h), F3.fontKicker)
            end

        elseif currentTab == "Rangos" then
            if factionData.myLevel < 2 then
                dxDrawText("NO TIENES PERMISOS PARA GESTIONAR RANGOS.", mainX, contentY, mainX + fullW, contentY + contentH, tocolor(180, 60, 60, 255), 1, F3.fontBig, "center", "center")
            else
                local G = F3.ranksGeom(L)
                UI.maxVisibleRanks = G.maxVisible
                dxDrawText("GESTION DE RANGOS", G.listX, L.contentY + 8, G.listX + 220, L.contentY + 32, F3.themeCol(F3.INK, 1), 1, F3.fontKicker, "left", "center")
                dxDrawText("(Arrastra para reordenar)", G.listX + 228, L.contentY + 8, G.listX + G.listW, L.contentY + 32, F3.themeCol(F3.MUTED, 1), 1, F3.fontSmall, "left", "center")
                local rankY = G.rankY
                local rankH = G.rankH
                local delSize = G.delSize
                for i = 1 + UI.rankScroll, math.min(#factionData.ranks, UI.rankScroll + G.maxVisible) do
                    local rank = factionData.ranks[i]
                    if UI.draggingRank ~= i then
                        local hovered = isMouseInPosition(G.listX, rankY, G.listW - delSize - 10, rankH)
                        Components_row(G.listX, rankY, G.listW, rankH, 1, false, hovered)
                        dxDrawText(i .. ".  " .. rank, G.listX + 12, rankY, G.listX + G.listW - delSize - 16, rankY + rankH, F3.themeCol(F3.INK, 1), 1, F3.fontMedium, "left", "center", true)
                        local delX = G.listX + G.listW - delSize - 6
                        local delY = rankY + (rankH - delSize) / 2
                        local delHover = isMouseInPosition(delX, delY, delSize, delSize)
                        Components_deleteBtn(delX, delY, delSize, 1, delHover)
                    end
                    rankY = rankY + rankH + G.gap
                end
                local ranksH = G.maxVisible * (rankH + G.gap) - G.gap
                F3.drawScrollBar(G.listX + G.listW + 6, G.rankY, ranksH, UI.rankScroll, #factionData.ranks, G.maxVisible)
                if UI.draggingRank then
                    local mx, my = getCursorPosition()
                    if mx then
                        mx, my = mx * sx, my * sy
                        local dragY = my - UI.dragOffsetY
                        local rankName = factionData.ranks[UI.draggingRank]
                        Components_row(G.listX, dragY, G.listW, rankH, 1, true, false)
                        dxDrawText(UI.draggingRank .. ".  " .. rankName, G.listX + 12, dragY, G.listX + G.listW - 16, dragY + rankH, F3.themeCol(F3.INK, 1), 1, F3.fontMedium, "left", "center", false, false, true)
                    end
                    if not getKeyState("mouse1") then
                        local mx2, my2 = getCursorPosition()
                        if mx2 then
                            mx2, my2 = mx2 * sx, my2 * sy
                            local baseRankY = G.rankY
                            local relY = my2 - baseRankY
                            local targetIndex = math.floor(relY / (rankH + G.gap)) + 1 + UI.rankScroll
                            if targetIndex < 1 then targetIndex = 1 end
                            if targetIndex > #factionData.ranks then targetIndex = #factionData.ranks end
                            if targetIndex ~= UI.draggingRank then
                                local rankVal = factionData.ranks[UI.draggingRank]
                                table.remove(factionData.ranks, UI.draggingRank)
                                table.insert(factionData.ranks, targetIndex, rankVal)
                                triggerServerEvent("facc:updateRanks", localPlayer, factionData.id, factionData.ranks)
                            end
                        end
                        UI.draggingRank = nil
                    end
                end
                local createBoxX, createBoxY, createBoxW = G.createX, G.createY, G.createW
                if not Components_draw("panels/content", createBoxX, createBoxY, createBoxW, G.createH, 1) then
                    dxDrawRectangle(createBoxX, createBoxY, createBoxW, G.createH, tocolor(23, 17, 22, 240))
                end
                Components_draw("icons/ic_ranks", createBoxX + (createBoxW - 22) / 2, createBoxY + 14, 22, 22, 1, F3.ACCENT[1], F3.ACCENT[2], F3.ACCENT[3])
                dxDrawText("CREAR NUEVO RANGO", createBoxX + 12, createBoxY + 40, createBoxX + createBoxW - 12, createBoxY + 62, F3.themeCol(F3.INK, 1), 1, F3.fontKicker, "center", "center")
                local inputY = createBoxY + 74
                Components_draw("inputs/field", createBoxX + 15, inputY, createBoxW - 30, 36, 1)
                if not isElement(UI.rankEditBox) then
                    UI.rankEditBox = guiCreateEdit(-1000, -1000, 0, 0, "", false)
                    addEventHandler("onClientGUIChanged", UI.rankEditBox, function()
                        UI.newRankInput = guiGetText(source)
                    end)
                end
                local dispText = UI.newRankInput
                if isElement(UI.rankEditBox) and guiGetInputEnabled() then dispText = dispText .. "|" end
                local dispCol = F3.themeCol(F3.INK, 1)
                if dispText == "" then
                    dispText = "Nombre del rango..."
                    dispCol = F3.themeCol(F3.MUTED2, 0.9)
                end
                dxDrawText(dispText, createBoxX + 22, inputY, createBoxX + createBoxW - 22, inputY + 36, dispCol, 1, F3.fontMedium, "left", "center")
                local addBtnY = inputY + 50
                Components_button("primary", createBoxX + 15, addBtnY, createBoxW - 30, 36, "CREAR RANGO", 1, isMouseInPosition(createBoxX + 15, addBtnY, createBoxW - 30, 36), F3.fontKicker)
            end

        elseif currentTab == "Editar" then
            local G = F3.factionGeom(L)
            if not Components_draw("panels/content", G.x, G.y, G.leftW, G.h, 1) then
                dxDrawRectangle(G.x, G.y, G.leftW, G.h, tocolor(21, 17, 22, 235))
            end
            dxDrawText("INFORMACION DE LA FACCION", G.x + 18, G.y + 16, G.x + G.leftW - 18, G.y + 40, F3.themeCol(F3.INK, 1), 1, F3.fontKicker, "left", "center")

            local infoY = G.y + 58
            local function infoRow(label, value, valueCol, valueFont)
                dxDrawText(label, G.x + 18, infoY, G.x + G.leftW - 18, infoY + 28, F3.themeCol(F3.MUTED, 1), 1, F3.fontRegular, "left", "center")
                dxDrawText(value, G.x + 18, infoY, G.x + G.leftW - 18, infoY + 28, valueCol, 1, valueFont or F3.fontBold, "right", "center", true)
                infoY = infoY + 36
            end
            infoRow("Nombre:", factionData.name, F3.themeCol(F3.INK, 1))
            infoRow("ID Faccion:", tostring(factionData.id), F3.themeCol(F3.INK, 1))
            infoRow("Presupuesto:", "$" .. formatMoney(factionData.presupuesto), F3.themeCol(F3.GREEN, 1), F3.fontTitle)

            local cupoLbl = F3.factionCupoLabel()
            local totalListed = #(factionData.members or {})
            local slotText = cupoLbl or (tostring(totalListed) .. " miembros")
            infoRow("Cupo:", slotText, F3.themeCol(F3.INK, 1))

            local activeCount = 0
            for _, m in ipairs(factionData.members) do
                if type(m) == "table" then
                    if (m[5] == -1) or (m[5] and m[5] <= 2) then activeCount = activeCount + 1 end
                end
            end
            local isPositive = (#factionData.members > 0) and ((activeCount / #factionData.members) > 0.2)
            local actText = isPositive and "ALTA" or "BAJA"
            local actColor = isPositive and F3.themeCol(F3.GREEN, 1) or F3.themeCol(F3.ACCENT, 1)
            infoRow("Actividad:", actText, actColor)

            if not Components_draw("panels/content", G.rightX, G.y, G.rightW, G.h, 1) then
                dxDrawRectangle(G.rightX, G.y, G.rightW, G.h, tocolor(22, 14, 18, 235))
            end
            dxDrawText("ADVERTENCIAS DE FACCION", G.rightX + 16, G.y + 16, G.rightX + G.rightW - 16, G.y + 42, F3.themeCol(F3.INK, 1), 1, F3.fontKicker, "center", "center")

            local warnCount = factionData.warnings or 0
            local warnColor = (warnCount == 0) and F3.themeCol(F3.GREEN, 1) or (warnCount < 3) and tocolor(214, 168, 40, 255) or F3.themeCol(F3.ACCENT, 1)
            dxDrawText(warnCount .. " / 3", G.rightX, G.y + 70, G.rightX + G.rightW, G.y + 150, warnColor, 1, F3.fontHuge, "center", "center")

            local isStaff = (factionData.myLevel or 0) >= 1 or factionData.isAdmin or getElementData(localPlayer, "account:gmduty")
            if isStaff then
                local canAdd = warnCount < 3
                local canRem = warnCount > 0
                local leftBtnX = G.rightX + 16
                local rightBtnX = leftBtnX + G.btnW + 12
                Components_button(canAdd and "orange" or "secondary", leftBtnX, G.btnY, G.btnW, G.btnH, "+ PONER ADV", canAdd and 1 or 0.45, canAdd and isMouseInPosition(leftBtnX, G.btnY, G.btnW, G.btnH), F3.fontKicker)
                Components_button("secondary", rightBtnX, G.btnY, G.btnW, G.btnH, "- QUITAR ADV", canRem and 1 or 0.45, canRem and isMouseInPosition(rightBtnX, G.btnY, G.btnW, G.btnH), F3.fontKicker)
            end

        elseif currentTab == "Logs" then
            rebuildLogsFilter()
            local G = F3.logsGeom(L)
            local maxScrollL = math.max(0, #UI.FILTERED_LOGS - G.listMax)
            if UI.logsScrollOffset > maxScrollL then UI.logsScrollOffset = maxScrollL end

            if not isElement(UI.logsSearchEdit) then
                UI.logsSearchEdit = guiCreateEdit(-1000, -1000, 0, 0, "", false)
                guiSetProperty(UI.logsSearchEdit, "MaxTextLength", "64")
                addEventHandler("onClientGUIChanged", UI.logsSearchEdit, function()
                    UI.logsSearchInput = guiGetText(source) or ""
                end)
            end
            local lFocused = isElement(UI.logsSearchEdit) and guiGetInputEnabled()
            F3.drawSearchBox(G.x, G.searchY, G.searchW, G.searchH, UI.logsSearchInput, "Responsable, jugador, razon o fecha...", lFocused, 1)
            local rowY = F3.drawColumnHead(G.x, G.headerY, G.cols, G.w)
            local shown = 0
            for slot = 1, G.listMax do
                local listPos = UI.logsScrollOffset + slot
                local i = UI.FILTERED_LOGS[listPos]
                if not i then break end
                local log = factionData.kickLogs[i]
                if log then
                    shown = shown + 1
                    local rowHover = isMouseInPosition(G.x, rowY, G.w, G.rowH)
                    Components_row(G.x, rowY, G.w, G.rowH, 1, false, rowHover)
                    local cells = {
                        { tostring(log.encargado or "N/A"), F3.fontBold, F3.themeCol(F3.INK, 1) },
                        { tostring(log.expulsado or "N/A"), F3.fontBold, F3.themeCol(F3.INK, 1) },
                        { tostring(log.razon or "N/A"), F3.fontRegular, F3.themeCol(F3.MUTED, 1) },
                        { tostring(log.fecha or "N/A"), F3.fontRegular, F3.themeCol(F3.MUTED, 1) },
                        { tostring(log.horario or "N/A"), F3.fontRegular, F3.themeCol(F3.MUTED, 1) },
                    }
                    local currX = G.x
                    for ci, cell in ipairs(cells) do
                        local cw = G.cols[ci].w
                        dxDrawText(cell[1], currX + 8, rowY, currX + cw - 6, rowY + G.rowH, cell[3], 1, cell[2], "left", "center", true)
                        currX = currX + cw
                    end
                    rowY = rowY + G.rowH + G.gap
                end
            end
            if shown == 0 then
                dxDrawText("No hay registros disponibles.", G.x, G.rowY0 + 40, G.x + G.w, G.rowY0 + 80, F3.themeCol(F3.MUTED, 1), 1, F3.fontRegular, "center", "center")
            end
            local logsH = G.listMax * (G.rowH + G.gap) - G.gap
            F3.drawScrollBar(G.x + G.w - 4, G.rowY0, logsH, UI.logsScrollOffset, #UI.FILTERED_LOGS, G.listMax)

        elseif currentTab == "Conquistas" then
            local cq = factionData.conquest or { count = 0, color = {0, 255, 0}, zones = {} }
            local G = F3.conquestGeom(L)
            local colr = cq.color or { 0, 255, 0 }
            dxDrawText("Zonas conquistadas:  " .. tostring(cq.count or 0), G.x, G.topY, G.x + 280, G.topY + 24, F3.themeCol(F3.INK, 1), 1, F3.fontKicker, "left", "center")
            dxDrawText("Color", G.x + 300, G.topY, G.x + 360, G.topY + 24, F3.themeCol(F3.MUTED, 1), 1, F3.fontSmall, "left", "center")
            Components_circle(G.x + 368, G.topY + 2, 18, colr[1] or 0, colr[2] or 255, colr[3] or 0, 1)
            local rowY = F3.drawColumnHead(G.x, G.headerY, G.cols, G.w)
            local zonesList = cq.zones or {}
            local maxScrollC = math.max(0, #zonesList - G.listMax)
            if UI.conquestScroll > maxScrollC then UI.conquestScroll = maxScrollC end
            local startZ = 1 + UI.conquestScroll
            local endZ = math.min(#zonesList, UI.conquestScroll + G.listMax)
            for zi = startZ, endZ do
                local z = zonesList[zi]
                if z then
                    local rowHover = isMouseInPosition(G.x, rowY, G.w, G.rowH)
                    Components_row(G.x, rowY, G.w, G.rowH, 1, false, rowHover)
                    local cells = {
                        tostring(z.name or "Desconocido"),
                        tostring(z.city or "San Andreas"),
                        "X: " .. tostring(z.x) .. "   Y: " .. tostring(z.y) .. "   Z: " .. tostring(z.z),
                    }
                    local currX = G.x
                    for ci, text in ipairs(cells) do
                        local cw = G.cols[ci].w
                        local font = ci == 1 and F3.fontBold or F3.fontRegular
                        local color = ci == 1 and F3.themeCol(F3.INK, 1) or F3.themeCol(F3.MUTED, 1)
                        dxDrawText(text, currX + 8, rowY, currX + cw - 6, rowY + G.rowH, color, 1, font, "left", "center", true)
                        currX = currX + cw
                    end
                    local btnX = currX + 8
                    local btnY = rowY + math.floor((G.rowH - G.btnH) / 2)
                    Components_button("blue", btnX, btnY, G.btnW, G.btnH, "MARCAR EN MAPA", 1, isMouseInPosition(btnX, btnY, G.btnW, G.btnH), F3.fontKicker)
                    rowY = rowY + G.rowH + G.gap
                end
            end
            local zonesH = G.listMax * (G.rowH + G.gap) - G.gap
            F3.drawScrollBar(G.x + G.w - 4, G.rowY0, zonesH, UI.conquestScroll, #zonesList, G.listMax)
            if #zonesList == 0 then
                dxDrawText("Tu faccion aun no ha conquistado ninguna zona.", G.x, G.rowY0 + 36, G.x + G.w, G.rowY0 + 80, F3.themeCol(F3.MUTED, 1), 1, F3.fontRegular, "center", "center")
            end

        elseif currentTab == "Uniformes" then
            local uniData = factionData.uniforms or { title = "Uniformes", uniforms = {} }
            local G = F3.uniformGeom(L)
            UI.maxVisibleUniforms = G.listMax
            dxDrawText(tostring(uniData.title or "Uniformes"), G.x, G.topY, G.x + G.w, G.topY + 24, F3.themeCol(F3.INK, 1), 1, F3.fontKicker, "left", "center", true)
            local rowY = F3.drawColumnHead(G.x, G.headerY, G.cols, G.w)
            local uniList = uniData.uniforms or {}
            local startIdx = 1 + UI.uniformsScroll
            local endIdx = math.min(#uniList, UI.uniformsScroll + G.listMax)
            for i = startIdx, endIdx do
                local u = uniList[i]
                if u then
                    local rowHover = isMouseInPosition(G.x, rowY, G.w, G.rowH)
                    Components_row(G.x, rowY, G.w, G.rowH, 1, false, rowHover)
                    local cells = {
                        tostring(u.name or "Uniforme"),
                        "Skin  " .. tostring(u.skinID or "N/A"),
                        "Disponible",
                    }
                    local currX = G.x
                    for ci, text in ipairs(cells) do
                        local cw = G.cols[ci].w
                        local font = ci == 1 and F3.fontBold or F3.fontRegular
                        local color = ci == 3 and F3.themeCol(F3.GREEN, 1) or (ci == 1 and F3.themeCol(F3.INK, 1) or F3.themeCol(F3.MUTED, 1))
                        dxDrawText(text, currX + 8, rowY, currX + cw - 6, rowY + G.rowH, color, 1, font, "left", "center", true)
                        currX = currX + cw
                    end
                    local btnX = currX + 8
                    local btnY = rowY + math.floor((G.rowH - G.btnH) / 2)
                    Components_button("green", btnX, btnY, G.btnW, G.btnH, "EQUIPAR", 1, isMouseInPosition(btnX, btnY, G.btnW, G.btnH), F3.fontKicker)
                    rowY = rowY + G.rowH + G.gap
                end
            end
            if #uniList == 0 then
                dxDrawText("No hay registros disponibles.", G.x, G.rowY0 + 36, G.x + G.w, G.rowY0 + 80, F3.themeCol(F3.MUTED, 1), 1, F3.fontRegular, "center", "center")
            end
            local uniH = G.listMax * (G.rowH + G.gap) - G.gap
            F3.drawScrollBar(G.x + G.w - 4, G.rowY0, uniH, UI.uniformsScroll, #uniList, G.listMax)

        elseif currentTab == "Logros" then
            if type(F3Logros_draw) == "function" then
                F3Logros_draw(L.viewX, L.viewY, L.viewW, L.viewH, contentY)
            end
        elseif currentTab == "Rutas" then
            if type(F3Rutas_draw) == "function" then
                F3Rutas_draw(L.viewX, L.viewY, L.viewW, L.viewH, contentY)
            end
        end
    end

    if UI.isSalaryEditing and UI.selectedMemberIndex > 0 then
        local member = factionData.members[UI.selectedMemberIndex]
        local panelW, panelH = 400, 220
        local panelX, panelY = (sx - panelW) / 2, (sy - panelH) / 2
        F3.drawModalShell(panelX, panelY, panelW, panelH, "EDITAR SUELDO", 1)
        dxDrawText("Sueldo para " .. member[1]:gsub("_", " ") .. ":", panelX + 20, panelY + 48, panelX + panelW - 20, panelY + 78, F3.themeCol(F3.MUTED, 1), 1, F3.fontMedium, "center", "center")
        local inputW, inputH = 300, 36
        local inputX, inputY = panelX + (panelW - inputW) / 2, panelY + 88
        Components_draw("inputs/field", inputX, inputY, inputW, inputH, 1)
        if not isElement(UI.salaryEditBox) then
            UI.salaryEditBox = guiCreateEdit(-1000, -1000, 0, 0, "", false)
            guiSetText(UI.salaryEditBox, UI.salaryInput)
            addEventHandler("onClientGUIChanged", UI.salaryEditBox, function()
                local text = guiGetText(source)
                local nums = text:gsub("[^0-9]", "")
                if nums ~= "" then
                    local n = tonumber(nums)
                    if n then
                        if n > 10000000 then n = 10000000 end
                        nums = tostring(n)
                    end
                end
                if text ~= nums then guiSetText(source, nums) end
                UI.salaryInput = nums
            end)
        end
        local displayText = UI.salaryInput
        if displayText == "" then
            dxDrawText("Monto en USD...", inputX + 12, inputY, inputX + inputW - 12, inputY + inputH, F3.themeCol(F3.MUTED2, 0.85), 1, F3.fontMedium, "left", "center")
        end
        if guiGetInputEnabled() and (getTickCount() % 1000) < 500 then displayText = displayText .. "|" end
        dxDrawText(displayText, inputX + 12, inputY, inputX + inputW - 12, inputY + inputH, F3.themeCol(F3.INK, 1), 1, F3.fontMedium, "left", "center")
        local applyY = inputY + 52
        local applyW = 140
        local applyX = panelX + (panelW - applyW) / 2
        Components_button("blue", applyX, applyY, applyW, 36, "APLICAR", 1, isMouseInPosition(applyX, applyY, applyW, 36), F3.fontBold)
    else
        if isElement(UI.salaryEditBox) then destroyElement(UI.salaryEditBox) end
    end

    if UI.isKickReason and UI.selectedMemberIndex > 0 then
        local member = factionData.members[UI.selectedMemberIndex]
        local panelW, panelH = 400, 220
        local panelX, panelY = (sx - panelW) / 2, (sy - panelH) / 2
        F3.drawModalShell(panelX, panelY, panelW, panelH, "EXPULSION DE MIEMBRO", 1)
        dxDrawText("Motivo para " .. member[1]:gsub("_", " ") .. ":", panelX + 20, panelY + 48, panelX + panelW - 20, panelY + 78, F3.themeCol(F3.MUTED, 1), 1, F3.fontMedium, "center", "center")
        local inputW, inputH = 300, 36
        local inputX, inputY = panelX + (panelW - inputW) / 2, panelY + 88
        Components_draw("inputs/field", inputX, inputY, inputW, inputH, 1)
        if not isElement(UI.kickEditBox) then
            UI.kickEditBox = guiCreateEdit(-1000, -1000, 0, 0, "", false)
            addEventHandler("onClientGUIChanged", UI.kickEditBox, function()
                UI.kickReasonInput = guiGetText(source)
            end)
        end
        local displayText = UI.kickReasonInput
        if guiGetInputEnabled() and (getTickCount() % 1000) < 500 then displayText = displayText .. "|" end
        dxDrawText(displayText, inputX + 12, inputY, inputX + inputW - 12, inputY + inputH, F3.themeCol(F3.INK, 1), 1, F3.fontMedium, "left", "center")
        local applyY = inputY + 52
        local applyW = 140
        local applyX = panelX + (panelW - applyW) / 2
        Components_button("orange", applyX, applyY, applyW, 36, "EXPULSAR", 1, isMouseInPosition(applyX, applyY, applyW, 36), F3.fontBold)
    else
        if isElement(UI.kickEditBox) then destroyElement(UI.kickEditBox) end
    end

    if UI.isWarningReason then
        local panelW, panelH = 400, 220
        local panelX, panelY = (sx - panelW) / 2, (sy - panelH) / 2
        local titleText = (UI.warningReasonAction == "add") and "PONER ADVERTENCIA" or "QUITAR ADVERTENCIA"
        F3.drawModalShell(panelX, panelY, panelW, panelH, titleText, 1)
        dxDrawText("Motivo del cambio de advertencia:", panelX + 20, panelY + 48, panelX + panelW - 20, panelY + 78, F3.themeCol(F3.MUTED, 1), 1, F3.fontMedium, "center", "center")
        local inputW, inputH = 300, 36
        local inputX, inputY = panelX + (panelW - inputW) / 2, panelY + 88
        Components_draw("inputs/field", inputX, inputY, inputW, inputH, 1)
        if not isElement(UI.warningReasonEditBox) then
            UI.warningReasonEditBox = guiCreateEdit(-1000, -1000, 0, 0, "", false)
            addEventHandler("onClientGUIChanged", UI.warningReasonEditBox, function()
                UI.warningReasonInput = guiGetText(source)
            end)
        end
        local displayText = UI.warningReasonInput
        if guiGetInputEnabled() and (getTickCount() % 1000) < 500 then displayText = displayText .. "|" end
        dxDrawText(displayText, inputX + 12, inputY, inputX + inputW - 12, inputY + inputH, F3.themeCol(F3.INK, 1), 1, F3.fontMedium, "left", "center")
        local applyY = inputY + 52
        local applyW = 140
        local applyX = panelX + (panelW - applyW) / 2
        Components_button("primary", applyX, applyY, applyW, 36, "CONFIRMAR", 1, isMouseInPosition(applyX, applyY, applyW, 36), F3.fontBold)
    else
        if isElement(UI.warningReasonEditBox) then destroyElement(UI.warningReasonEditBox) end
    end

    if UI.contextMenu.active then
        local cmW, cmH = 180, 110
        Components_draw("panels/context", UI.contextMenu.x, UI.contextMenu.y, cmW, cmH, 1)
        local optY = UI.contextMenu.y + 8
        for i, opt in ipairs({"Hacer Lider", "Hacer Directivo", "Quitar Permisos"}) do
            local hovered = isMouseInPosition(UI.contextMenu.x, optY, cmW, 30)
            if hovered then
                if type(UI_roundRect) == "function" then
                    UI_roundRect(UI.contextMenu.x + 6, optY, cmW - 12, 28, 225, 29, 46, 180, 8)
                else
                    dxDrawRectangle(UI.contextMenu.x + 6, optY, cmW - 12, 28, tocolor(225, 29, 46, 180))
                end
            end
            dxDrawText(opt, UI.contextMenu.x + 14, optY, UI.contextMenu.x + cmW - 10, optY + 28, F3.themeCol(F3.INK, 1), 1, F3.fontMedium, "left", "center")
            optY = optY + 32
        end
    end
end

function onPanelClick(button, state)
    if button ~= "left" and button ~= "right" then return end
    if state ~= "down" or not isPanelOpen or animState ~= "open" or UI.animTabState ~= nil then return end

    local homeClick = F3.getHomeLayout()

    if button == "left" then
        if UI.isWarningReason then
            local panelW, panelH = 400, 220
            local panelX, panelY = (sx - panelW) / 2, (sy - panelH) / 2
            local inputW, inputH = 300, 36
            local inputX, inputY = panelX + (panelW - inputW) / 2, panelY + 85
            local applyY = inputY + 52
            local applyW = 140
            local applyX = panelX + (panelW - applyW) / 2
            if isMouseInPosition(applyX, applyY, applyW, 36) then
                if UI.warningReasonAction == "add" then
                    triggerServerEvent("facc:addWarning", localPlayer, factionData.id, UI.warningReasonInput)
                else
                    triggerServerEvent("facc:removeWarning", localPlayer, factionData.id, UI.warningReasonInput)
                end
                UI.isWarningReason = false
                guiSetInputEnabled(false)
                UI.warningReasonAction = nil
                UI.warningReasonInput = ""
                if isElement(UI.warningReasonEditBox) then guiSetText(UI.warningReasonEditBox, "") end
                return
            end
            if isMouseInPosition(panelX + panelW - 40, panelY + 6, 28, 28) then
                UI.isWarningReason = false
                guiSetInputEnabled(false)
                return
            end
            if isMouseInPosition(inputX, inputY, inputW, inputH) then
                if isElement(UI.warningReasonEditBox) then
                    guiBringToFront(UI.warningReasonEditBox)
                    guiSetInputEnabled(true)
                end
                return
            end
            return
        end

        if UI.contextMenu.active then
            local cmW = 180
            local optY = UI.contextMenu.y + 4
            for i, opt in ipairs({"Hacer Lider", "Hacer Directivo", "Quitar Permisos"}) do
                if isMouseInPosition(UI.contextMenu.x, optY, cmW, 30) then
                    local level = 0
                    if i == 1 then level = 1 elseif i == 2 then level = 2 end
                    triggerServerEvent("facc:setMemberLevel", localPlayer, factionData.id, UI.contextMenu.member, level)
                    UI.contextMenu.active = false
                    return
                end
                optY = optY + 32
            end
            UI.contextMenu.active = false
            return
        end

        if currentTab == "Menu" then
            for idx, tile in ipairs(homeClick.tiles) do
                local tX = homeClick.gridX + tile.relX
                local tY = homeClick.gridY + tile.relY
                if tile.interactive and isMouseInPosition(tX, tY, tile.w, tile.h) then
                    F3.playUiClick()
                    UI.expandingTile = tile
                    UI.expandFromX = tX
                    UI.expandFromY = tY
                    UI.pendingTab = tile.tab
                    UI.animTabState = "expanding"
                    UI.animTabStart = getTickCount()
                    UI.scrollOffset = 0
                    UI.logsScrollOffset = 0
                    UI.conquestScroll = 0
                    guiSetInputEnabled(false)
                    return
                end
            end
        else
            local L = F3.getSubviewLayout()
            local fullW, fullH = L.fullW, L.fullH
            local mainX, mainY = L.mainX, L.mainY
            local contentY, contentH = L.contentY, L.contentH

            if isMouseInPosition(L.backX, L.backY, L.backSize, L.backSize) then
                F3.playUiClick()
                UI.animTabState = "collapsing"
                UI.animTabStart = getTickCount()
                UI.scrollOffset = 0
                UI.logsScrollOffset = 0
                UI.conquestScroll = 0
                UI.selectedMemberIndex = 0
                UI.selectedVehicleIndex = 0
                guiSetInputEnabled(false)
                if isElement(UI.memberSearchEdit) then destroyElement(UI.memberSearchEdit) UI.memberSearchEdit = nil end
                if isElement(UI.vehicleSearchEdit) then destroyElement(UI.vehicleSearchEdit) UI.vehicleSearchEdit = nil end
                if isElement(UI.logsSearchEdit) then destroyElement(UI.logsSearchEdit) UI.logsSearchEdit = nil end
                UI.memberSearchInput = ""
                UI.vehicleSearchInput = ""
                UI.vehicleStatusFilter = "todos"
                UI.vehicleTypeFilter = "todos"
                UI.logsSearchInput = ""
                if type(F3Rutas_close) == "function" then F3Rutas_close() end
                return
            end

            if currentTab == "Integrantes" then
                if UI.isSalaryEditing and UI.selectedMemberIndex > 0 then
                    local panelW, panelH = 400, 220
                    local panelX, panelY = (sx - panelW) / 2, (sy - panelH) / 2
                    local inputW, inputH = 300, 36
                    local inputX, inputY = panelX + (panelW - inputW) / 2, panelY + 88
                    local applyY = inputY + 52
                    local applyW = 140
                    local applyX = panelX + (panelW - applyW) / 2
                    if isMouseInPosition(applyX, applyY, applyW, 36) then
                        triggerServerEvent("facc:updateSalary", localPlayer, factionData.id, factionData.members[UI.selectedMemberIndex][1], UI.salaryInput)
                        UI.isSalaryEditing = false
                        guiSetInputEnabled(false)
                        return
                    end
                    if isMouseInPosition(panelX + panelW - 40, panelY + 6, 28, 28) then
                        UI.isSalaryEditing = false
                        guiSetInputEnabled(false)
                        return
                    end
                    if isMouseInPosition(inputX, inputY, inputW, inputH) then
                        if isElement(UI.salaryEditBox) then guiBringToFront(UI.salaryEditBox) guiSetInputEnabled(true) end
                        return
                    end
                    return
                end
                if UI.isKickReason and UI.selectedMemberIndex > 0 then
                    local panelW, panelH = 400, 220
                    local panelX, panelY = (sx - panelW) / 2, (sy - panelH) / 2
                    local inputW, inputH = 300, 36
                    local inputX, inputY = panelX + (panelW - inputW) / 2, panelY + 88
                    local applyY = inputY + 52
                    local applyW = 140
                    local applyX = panelX + (panelW - applyW) / 2
                    if isMouseInPosition(applyX, applyY, applyW, 36) then
                        triggerServerEvent("facc:kickMember", localPlayer, factionData.id, factionData.members[UI.selectedMemberIndex][1], UI.kickReasonInput)
                        UI.isKickReason = false
                        guiSetInputEnabled(false)
                        UI.kickReasonInput = ""
                        if isElement(UI.kickEditBox) then guiSetText(UI.kickEditBox, "") end
                        UI.selectedMemberIndex = 0
                        return
                    end
                    if isMouseInPosition(panelX + panelW - 40, panelY + 6, 28, 28) then
                        UI.isKickReason = false
                        guiSetInputEnabled(false)
                        return
                    end
                    if isMouseInPosition(inputX, inputY, inputW, inputH) then
                        if isElement(UI.kickEditBox) then guiBringToFront(UI.kickEditBox) guiSetInputEnabled(true) end
                        return
                    end
                    return
                end
                rebuildMemberFilter()
                local G = F3.memberListGeom(L)
                local searchBarY = G.searchBarY
                local searchBarH = G.searchBarH
                local searchBoxX = G.searchBoxX
                local searchBoxW = G.searchBoxW
                if isMouseInPosition(searchBoxX, searchBarY, searchBoxW, searchBarH) then
                    if isElement(UI.memberSearchEdit) then
                        guiBringToFront(UI.memberSearchEdit)
                        guiSetInputEnabled(true)
                    end
                    return
                end
                local listMaxRowsClick = G.listMax
                local memberBoxes = F3.packActionRow(L.viewX, L.viewW, G.actionsY, F3.visibleMemberActions(), 14)
                for _, box in ipairs(memberBoxes) do
                    local btn = box.item
                    if isMouseInPosition(box.x, box.y, box.w, box.h) then
                        if btn.action == "leaveStaff" then
                            F3.playUiClick()
                            triggerServerEvent("facc:leaveFaction", localPlayer, factionData.id)
                            -- Cerrar ya en cliente (el server tambien manda facc:hide)
                            isPanelOpen = false
                            animState = "closing"
                            animStart = getTickCount()
                            setPanelRenderState(true)
                            shutdownFactionPanelControls()
                            guiSetInputEnabled(false)
                            return
                        elseif UI.selectedMemberIndex > 0 then
                            local member = factionData.members[UI.selectedMemberIndex]
                            if btn.action == "kick" then
                                UI.isKickReason = true
                                UI.kickReasonInput = ""
                                if isElement(UI.kickEditBox) then guiSetText(UI.kickEditBox, "") guiBringToFront(UI.kickEditBox) guiSetInputEnabled(true) end
                            elseif btn.action == "promote" then
                                triggerServerEvent("facc:promoteMember", localPlayer, factionData.id, member[1])
                            elseif btn.action == "demote" then
                                triggerServerEvent("facc:demoteMember", localPlayer, factionData.id, member[1])
                            elseif btn.action == "salary" then
                                UI.isSalaryEditing = true
                                UI.salaryInput = tostring(member[4] or 0)
                                if isElement(UI.salaryEditBox) then guiSetText(UI.salaryEditBox, UI.salaryInput) guiBringToFront(UI.salaryEditBox) guiSetInputEnabled(true) end
                            end
                        end
                        return
                    end
                end
                local rowY = G.rowY0
                local rowH = G.rowH
                for slot = 1, listMaxRowsClick do
                    local listPos = UI.scrollOffset + slot
                    local i = UI.FILTERED_MEMBERS[listPos]
                    if not i then break end
                    if isMouseInPosition(G.innerX, rowY, G.innerW, rowH) then
                        UI.selectedMemberIndex = i
                        F3.playUiClick()
                        return
                    end
                    rowY = rowY + rowH + G.rowGap
                end

            elseif currentTab == "Rangos" then
                if factionData.myLevel < 2 then return end
                local G = F3.ranksGeom(L)
                local rankY = G.rankY
                local rankH = G.rankH
                local delSize = G.delSize
                for i = 1 + UI.rankScroll, math.min(#factionData.ranks, UI.rankScroll + G.maxVisible) do
                    local delX = G.listX + G.listW - delSize - 6
                    local delY = rankY + (rankH - delSize) / 2
                    if isMouseInPosition(delX, delY, delSize, delSize) then
                        F3.playUiClick()
                        table.remove(factionData.ranks, i)
                        triggerServerEvent("facc:updateRanks", localPlayer, factionData.id, factionData.ranks)
                        return
                    elseif isMouseInPosition(G.listX, rankY, G.listW - delSize - 10, rankH) then
                        UI.draggingRank = i
                        local mx, my = getCursorPosition()
                        UI.dragOffsetY = (my * sy) - rankY
                        return
                    end
                    rankY = rankY + rankH + G.gap
                end
                local createBoxX = G.createX
                local createBoxY = G.createY
                local createBoxW = G.createW
                local inputY = createBoxY + 74
                local addBtnY = inputY + 50
                if isMouseInPosition(createBoxX + 15, addBtnY, createBoxW - 30, 36) then
                    if UI.newRankInput ~= "" then
                        table.insert(factionData.ranks, UI.newRankInput)
                        triggerServerEvent("facc:updateRanks", localPlayer, factionData.id, factionData.ranks)
                        if isElement(UI.rankEditBox) then guiSetText(UI.rankEditBox, "") end
                        UI.newRankInput = ""
                    end
                elseif isMouseInPosition(createBoxX + 15, inputY, createBoxW - 30, 36) then
                    if isElement(UI.rankEditBox) then guiBringToFront(UI.rankEditBox) guiSetInputEnabled(true) end
                end

            elseif currentTab == "Vehiculos" then
                rebuildVehicleFilter()
                local sub = L
                local L = F3.getVehiclesPanelLayout(sub.viewX, sub.contentY, sub.viewW, sub.contentH)
                local bar = UI.vehicleScrollHit
                if bar and bar.max and bar.max > 0 and isMouseInPosition(bar.x, bar.y, bar.w, bar.h) then
                    local _, my = getCursorPosition()
                    local rel = ((my * sy) - bar.y) / math.max(1, bar.h)
                    if rel < 0 then rel = 0 elseif rel > 1 then rel = 1 end
                    local step = math.max(1, bar.step or 1)
                    local off = math.floor((rel * bar.max) / step + 0.5) * step
                    if off > bar.max then off = bar.max end
                    UI.scrollOffset = off
                    return
                end
                if isMouseInPosition(L.searchX, L.searchY, L.searchW, L.searchH) then
                    if isElement(UI.vehicleSearchEdit) then guiBringToFront(UI.vehicleSearchEdit) guiSetInputEnabled(true) end
                    return
                end
                for _, chip in ipairs(L.chips) do
                    if isMouseInPosition(chip.x, chip.y, chip.w, chip.h) then
                        F3.playUiClick()
                        if chip.kind == "type" then
                            UI.vehicleTypeFilter = chip.id
                        else
                            UI.vehicleStatusFilter = chip.id
                        end
                        UI.scrollOffset = 0
                        guiSetInputEnabled(false)
                        return
                    end
                end
                local canDeleteVeh = factionData.isAdmin or getElementData(localPlayer, "account:gmduty") and true or false
                if UI.selectedVehicleIndex > 0 and factionData.vehicles[UI.selectedVehicleIndex] then
                    local vehBoxes = F3.packActionRow(F3.getSubviewLayout().viewX, F3.getSubviewLayout().viewW, L.actionsY, F3.vehicleActionItems(canDeleteVeh), L.pad)
                    for _, box in ipairs(vehBoxes) do
                        if isMouseInPosition(box.x, box.y, box.w, box.h) then
                            local act = box.item.action
                            if act ~= "delete" and getElementInterior(localPlayer) ~= 0 then
                                outputChatBox("No puedes pedir vehiculos dentro de un interior.", 255, 0, 0)
                                return
                            end
                            F3.playUiClick()
                            local vid = factionData.vehicles[UI.selectedVehicleIndex][1]
                            if act == "respawn" then
                                triggerServerEvent("facc:respawnVehicle", localPlayer, factionData.id, vid)
                            elseif act == "warp" then
                                triggerServerEvent("facc:warpVehicle", localPlayer, factionData.id, vid)
                            elseif act == "delete" then
                                triggerServerEvent("facc:deleteVehicle", localPlayer, factionData.id, vid)
                                UI.selectedVehicleIndex = 0
                            end
                            return
                        end
                    end
                end
                local originX = L.searchX - L.pad
                for slot = 0, L.pageSize - 1 do
                    local listPos = UI.scrollOffset + slot + 1
                    local i = UI.FILTERED_VEHICLES[listPos]
                    if not i then break end
                    local col = slot % L.cols
                    local row = math.floor(slot / L.cols)
                    local cx = originX + L.pad + col * (L.cardW + L.gap)
                    local cy = L.listTop + row * (L.cardH + L.gap)
                    if isMouseInPosition(cx, cy, L.cardW, L.cardH) then
                        UI.selectedVehicleIndex = i
                        F3.playUiClick()
                        return
                    end
                end

            elseif currentTab == "Editar" then
                local G = F3.factionGeom(L)
                local isStaff = (factionData.myLevel or 0) >= 1 or factionData.isAdmin or getElementData(localPlayer, "account:gmduty")
                if isStaff then
                    local leftBtnX = G.rightX + 16
                    local rightBtnX = leftBtnX + G.btnW + 12
                    local warnCount = factionData.warnings or 0
                    if isMouseInPosition(leftBtnX, G.btnY, G.btnW, G.btnH) and warnCount < 3 then
                        UI.isWarningReason = true
                        UI.warningReasonAction = "add"
                        UI.warningReasonInput = ""
                        if isElement(UI.warningReasonEditBox) then guiSetText(UI.warningReasonEditBox, "") guiBringToFront(UI.warningReasonEditBox) guiSetInputEnabled(true) end
                        return
                    end
                    if isMouseInPosition(rightBtnX, G.btnY, G.btnW, G.btnH) and warnCount > 0 then
                        UI.isWarningReason = true
                        UI.warningReasonAction = "remove"
                        UI.warningReasonInput = ""
                        if isElement(UI.warningReasonEditBox) then guiSetText(UI.warningReasonEditBox, "") guiBringToFront(UI.warningReasonEditBox) guiSetInputEnabled(true) end
                        return
                    end
                end

            elseif currentTab == "Logs" then
                local G = F3.logsGeom(L)
                if isMouseInPosition(G.x, G.searchY, G.searchW, G.searchH) then
                    if isElement(UI.logsSearchEdit) then guiBringToFront(UI.logsSearchEdit) guiSetInputEnabled(true) end
                    return
                end

            elseif currentTab == "Conquistas" then
                local cq = factionData.conquest or { zones = {} }
                local zonesList = cq.zones or {}
                local G = F3.conquestGeom(L)
                local rowY = G.rowY0
                local btnX = G.x + G.cols[1].w + G.cols[2].w + G.cols[3].w + 8
                local startZ = 1 + UI.conquestScroll
                local endZ = math.min(#zonesList, UI.conquestScroll + G.listMax)
                for zi = startZ, endZ do
                    local z = zonesList[zi]
                    if z then
                        local btnY = rowY + math.floor((G.rowH - G.btnH) / 2)
                        if isMouseInPosition(btnX, btnY, G.btnW, G.btnH) then
                            F3.playUiClick()
                            markConquestZoneOnMap(z)
                            return
                        end
                        rowY = rowY + G.rowH + G.gap
                    end
                end

            elseif currentTab == "Uniformes" then
                local uniData = factionData.uniforms or { uniforms = {} }
                local uniList = uniData.uniforms or {}
                local G = F3.uniformGeom(L)
                local rowY = G.rowY0
                local btnX = G.x + G.cols[1].w + G.cols[2].w + G.cols[3].w + 8
                local startIdx = 1 + UI.uniformsScroll
                local endIdx = math.min(#uniList, UI.uniformsScroll + G.listMax)
                for i = startIdx, endIdx do
                    local u = uniList[i]
                    if u then
                        local btnY = rowY + math.floor((G.rowH - G.btnH) / 2)
                        if isMouseInPosition(btnX, btnY, G.btnW, G.btnH) then
                            triggerServerEvent("Uniforme:Colocar", localPlayer, u.skinID)
                            outputChatBox("Te has equipado el uniforme: " .. tostring(u.name), 0, 255, 0)
                            return
                        end
                        rowY = rowY + G.rowH + G.gap
                    end
                end

            elseif currentTab == "Rutas" then
                if type(F3Rutas_click) == "function" and F3Rutas_click() then
                    return
                end
            elseif currentTab == "Logros" then
                if type(F3Logros_click) == "function" and F3Logros_click() then
                    return
                end
            end
        end

    elseif button == "right" and state == "down" then
        if currentTab == "Integrantes" and factionData.myLevel >= 2 then
            local sub = F3.getSubviewLayout()
            local G = F3.memberListGeom(sub)
            rebuildMemberFilter()
            local rowY = G.rowY0
            for slot = 1, G.listMax do
                local listPos = UI.scrollOffset + slot
                local i = UI.FILTERED_MEMBERS[listPos]
                if not i then break end
                if isMouseInPosition(G.innerX, rowY, G.innerW, G.rowH) then
                    UI.contextMenu.active = true
                    local cx, cy = getCursorPosition()
                    UI.contextMenu.x = cx * sx
                    UI.contextMenu.y = cy * sy
                    UI.contextMenu.member = factionData.members[i][1]
                    return
                end
                rowY = rowY + G.rowH + G.rowGap
            end
        end
    end
end
addEventHandler("onClientClick", root, onPanelClick)

function handleFactionAction(action)
    local memberData = factionData.members[UI.selectedMemberIndex]
    if action == "leave" then triggerServerEvent("faction:leave", localPlayer, factionData.id) return end
    if not memberData then return end
    local name = memberData[1]
    local rank = memberData[3]
    if action == "promote" then
        if rank < #factionData.ranks then triggerServerEvent("faction:promote", localPlayer, factionData.id, name, rank + 1) end
    elseif action == "demote" then
        if rank > 1 then triggerServerEvent("faction:demote", localPlayer, factionData.id, name, rank - 1) end
    elseif action == "kick" then
        triggerServerEvent("faction:kick", localPlayer, factionData.id, name)
    end
end

local function clamp(value, minValue, maxValue)
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function handlePanelScroll(delta)
    if not isPanelOpen or animState ~= "open" then return end
    if currentTab == "Integrantes" then
        rebuildMemberFilter()
        UI.scrollOffset = clamp(UI.scrollOffset + delta, 0, F3.memberScrollMax())
    elseif currentTab == "Rangos" then
        UI.rankScroll = clamp(UI.rankScroll + delta, 0, math.max(0, #factionData.ranks - UI.maxVisibleRanks))
    elseif currentTab == "Vehiculos" then
        rebuildVehicleFilter()
        local sub = F3.getSubviewLayout()
        local L = F3.getVehiclesPanelLayout(sub.viewX, sub.contentY, sub.viewW, sub.contentH)
        local maxScroll = F3.vehicleScrollMax(#UI.FILTERED_VEHICLES, L.pageSize, L.cols)
        local step = L.cols
        UI.scrollOffset = clamp(UI.scrollOffset + delta * step, 0, maxScroll)
        UI.scrollOffset = math.floor(UI.scrollOffset / step) * step
        if UI.scrollOffset > maxScroll then UI.scrollOffset = maxScroll end
    elseif currentTab == "Logs" then
        rebuildLogsFilter()
        local maxLogs = F3.logsGeom(F3.getSubviewLayout()).listMax
        UI.logsScrollOffset = clamp(UI.logsScrollOffset + delta, 0, math.max(0, #UI.FILTERED_LOGS - maxLogs))
    elseif currentTab == "Uniformes" then
        local uniList = (factionData.uniforms and factionData.uniforms.uniforms) or {}
        local maxUni = F3.uniformGeom(F3.getSubviewLayout()).listMax
        UI.uniformsScroll = clamp(UI.uniformsScroll + delta, 0, math.max(0, #uniList - maxUni))
    elseif currentTab == "Conquistas" then
        local zones = (factionData.conquest and factionData.conquest.zones) or {}
        local maxZones = F3.conquestGeom(F3.getSubviewLayout()).listMax
        UI.conquestScroll = clamp(UI.conquestScroll + delta, 0, math.max(0, #zones - maxZones))
    elseif currentTab == "Logros" then
        if type(F3Logros_scroll) == "function" then
            F3Logros_scroll(delta)
        end
    elseif currentTab == "Rutas" then
        if type(F3Rutas_scroll) == "function" then
            F3Rutas_scroll(delta)
        end
    end
end

bindKey("mouse_wheel_up", "down", function() handlePanelScroll(-1) end)
bindKey("mouse_wheel_down", "down", function() handlePanelScroll(1) end)

function isMouseInPosition(x, y, w, h)
    if not isCursorShowing() then return false end
    local mx, my = getCursorPosition()
    local fullx, fully = guiGetScreenSize()
    local cursorx, cursory = mx * fullx, my * fully
    return cursorx > x and cursorx < x + w and cursory > y and cursory < y + h
end
