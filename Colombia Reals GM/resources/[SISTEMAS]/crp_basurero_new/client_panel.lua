local JOB = BASURERO_NEW or {}
local ROLES = JOB.Roles or {}
local REACH = tonumber(JOB.InteractDistance) or 5

addEvent("crp_basurero_new:trucks", true)
addEvent("crp_basurero_new:open", true)
addEvent("crp_basurero_new:started", true)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("crp_basurero_new:clientReady", resourceRoot)
end)

local sw, sh = guiGetScreenSize()
local sc = math.max(0.9, math.min(sw / 1920, sh / 1080)) * 1.1
local PANEL_W = 460
local PIECE = { head = 78, row = 68, btn = 52, foot = 20 }

local RED = { 239, 28, 49 }
local GREEN = { 34, 219, 119 }
local INK = { 244, 244, 245 }
local MUTED = { 155, 152, 148 }

local open = false
local view = "roles"
local trucks = {}
local truckScroll = 0
local TRUCK_ROWS = 5
local selected = {}
local active = {}
local access = { recolector = true, reciclador = false, procesador = false }

local LOCK_HINT = {
    reciclador = "Chofer Experimentado, Gerente o Dueño.",
    procesador = "Capitán, Gerente o Dueño + Comando o más en CCN.",
}
local plates = {}
local fonts = {}
local hits = {}
local lastClick = 0

local function fs(n)
    return math.max(9, math.floor(n * sc + 0.5))
end

local function col(rgb, a)
    return tocolor(rgb[1], rgb[2], rgb[3], a or 255)
end

local function ensureFonts()
    if fonts.title then
        return
    end
    fonts.title = dxCreateFont("files/fonts/bold.ttf", fs(16), false, "cleartype") or "default-bold"
    fonts.body = dxCreateFont("files/fonts/regular.ttf", fs(12), false, "cleartype") or "default"
    fonts.small = dxCreateFont("files/fonts/bold.ttf", fs(11), false, "cleartype") or "default-bold"
end

local function plate(name)
    if isElement(plates[name]) then
        return plates[name]
    end
    local path = "files/ui/" .. name .. ".png"
    if fileExists(path) then
        plates[name] = dxCreateTexture(path, "argb", false, "clamp")
    end
    return plates[name]
end

local function paint(name, x, y, w, h)
    local tex = plate(name)
    if tex then
        dxDrawImage(math.floor(x), math.floor(y), math.floor(w), math.floor(h), tex, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    end
end

local function pieceH(design)
    return math.floor(design * sc + 0.5)
end

local function panelSize()
    local w = math.floor(PANEL_W * sc + 0.5)
    local rows = #ROLES
    local extra = pieceH(PIECE.btn)
    if view == "trucks" then
        rows = math.max(1, math.min(TRUCK_ROWS, #trucks))
        extra = 0
    end
    local h = pieceH(PIECE.head) + pieceH(PIECE.row) * rows + extra + pieceH(PIECE.foot)
    return w, h
end

local function nearNpc()
    local px, py, pz = getElementPosition(localPlayer)
    local best = REACH + 2
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        if getElementData(ped, "crp_basurero_new:npc") == true then
            local nx, ny, nz = getElementPosition(ped)
            local dist = getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz)
            if dist < best then
                best = dist
            end
        end
    end
    return best <= REACH + 1.5
end

local function roleById(roleId)
    for i = 1, #ROLES do
        if ROLES[i].id == roleId then
            return ROLES[i], i
        end
    end
    return nil
end

local function closePanel()
    if not open then
        return
    end
    open = false
    view = "roles"
    trucks = {}
    truckScroll = 0
    showCursor(false)
    hits = {}
end

local function fillRoles(bag, list)
    if type(list) == "string" then
        list = { list }
    end
    if type(list) ~= "table" then
        return
    end
    for i = 1, #list do
        if roleById(list[i]) then
            bag[list[i]] = true
        end
    end
end

local function copyActiveIntoSelected()
    selected = {}
    for id in pairs(active) do
        selected[id] = true
    end
end

local function selectedCount()
    local n = 0
    for id, on in pairs(selected) do
        if on then
            n = n + 1
        end
    end
    return n
end

local function sameAsActive()
    local n = 0
    for id, on in pairs(active) do
        if on then
            n = n + 1
            if not selected[id] then
                return false
            end
        end
    end
    return n > 0 and n == selectedCount()
end

local function packSelected()
    local list = {}
    for i = 1, #ROLES do
        if selected[ROLES[i].id] then
            list[#list + 1] = ROLES[i].id
        end
    end
    return list
end

local function activeTitles()
    local names = {}
    for i = 1, #ROLES do
        if active[ROLES[i].id] then
            names[#names + 1] = ROLES[i].title
        end
    end
    if #names == 0 then
        return nil
    end
    return table.concat(names, "  ·  ")
end

local function roleAllowed(roleId)
    if roleId == "recolector" then
        return true
    end
    return access[roleId] == true
end

local function openPanel(list)
    active = {}
    fillRoles(active, list)
    copyActiveIntoSelected()
    selected.recolector = true
    if not roleAllowed("reciclador") then
        selected.reciclador = nil
    end
    if not roleAllowed("procesador") then
        selected.procesador = nil
    end
    if selected.reciclador and selected.procesador then
        selected.procesador = nil
    end
    open = true
    view = "roles"
    showCursor(true)
end

local function hit(id, x, y, w, h, extra)
    hits[#hits + 1] = { id = id, x = x, y = y, w = w, h = h, extra = extra }
end

local function wantsLeave()
    if sameAsActive() then
        return true
    end
    return next(active) ~= nil and selectedCount() == 0
end

local function buttonLabel()
    if wantsLeave() then
        return "DEJAR LABORES", true
    end
    if next(active) and selectedCount() > 0 then
        return "SELECCIONAR VEHICULO", false
    end
    return "SELECCIONAR VEHICULO", false
end

local function drawPanel()
    if not open then
        return
    end
    ensureFonts()
    hits = {}
    local w, h = panelSize()
    local x = math.floor((sw - w) * 0.5)
    local y = math.floor((sh - h) * 0.5)
    local cursor = y

    local function push(name, design, draw)
        local ph = pieceH(design)
        paint(name, x, cursor, w, ph)
        if draw then
            draw(x, cursor, w, ph)
        end
        cursor = cursor + ph
    end

    push("head", PIECE.head, function(px, py, pw, ph)
        dxDrawText("BASURERO", px + 52 * sc, py + 10 * sc, px + pw - 48 * sc, py + 38 * sc, col(INK), 1, fonts.title, "left", "center", true, false, true)
        local titles = activeTitles()
        local kicker = "RECOLECTOR VA INCLUIDO"
        if view == "trucks" then
            kicker = "MATRICULA  ·  ESTADO  ·  COMBUSTIBLE"
        elseif titles then
            kicker = "EN TURNO  ·  " .. titles
        end
        dxDrawText(kicker, px + 28 * sc, py + 40 * sc, px + pw - 28 * sc, py + ph - 8 * sc, col(RED), 1, fonts.small, "left", "center", false, false, true)
        local cx = px + pw - 36 * sc
        hit("close", cx, py + 12 * sc, 22 * sc, 22 * sc)
        dxDrawText("X", cx, py + 12 * sc, cx + 22 * sc, py + 34 * sc, col(MUTED), 1, fonts.small, "center", "center", false, false, true)
        local mark = 16 * sc
        local len = 20 * sc
        local thick = math.max(2, math.floor(2 * sc))
        dxDrawRectangle(px + mark, py + mark, len, thick, col(RED), true)
        dxDrawRectangle(px + mark, py + mark, thick, len, col(RED), true)
    end)

    if view == "trucks" then
        local total = #trucks
        if total == 0 then
            push("row", PIECE.row, function(px, py, pw, ph)
                dxDrawText("NO HAY CAMIONES 408", px + 22 * sc, py, px + pw - 22 * sc, py + ph, col(MUTED), 1, fonts.title, "center", "center", false, false, true)
            end)
        else
            local maxScroll = math.max(0, total - TRUCK_ROWS)
            if truckScroll > maxScroll then
                truckScroll = maxScroll
            end
            local last = math.min(total, truckScroll + TRUCK_ROWS)
            for i = truckScroll + 1, last do
                local truck = trucks[i]
                local busy = truck.estado == "EN USO"
                push(busy and "row_off" or "row", PIECE.row, function(px, py, pw, ph)
                    if not busy then
                        hit("truck", px, py, pw, ph, truck.id)
                    end
                    local estadoColor = GREEN
                    if truck.estado == "EN USO" then
                        estadoColor = MUTED
                    elseif truck.estado == "DAÑADO" then
                        estadoColor = RED
                    end
                    dxDrawText(tostring(truck.plate or "?"), px + 22 * sc, py + 8 * sc, px + pw - 22 * sc, py + ph * 0.55, col(busy and MUTED or INK), 1, fonts.title, "left", "center", true, false, true)
                    dxDrawText(tostring(truck.estado or "?"), px + 22 * sc, py + ph * 0.48, px + pw * 0.62, py + ph - 8 * sc, col(estadoColor), 1, fonts.body, "left", "center", true, false, true)
                    dxDrawText(tostring(truck.fuel or 0) .. "%", px + pw * 0.62, py + ph * 0.48, px + pw - 22 * sc, py + ph - 8 * sc, col(INK), 1, fonts.body, "right", "center", false, false, true)
                end)
            end
        end
        push("foot", PIECE.foot)
        return
    end

    for i = 1, #ROLES do
        local role = ROLES[i]
        local allowed = roleAllowed(role.id)
        local on = allowed and selected[role.id] == true
        local plateName = "row"
        if not allowed then
            plateName = "row_off"
        elseif on then
            plateName = "row_on"
        end
        push(plateName, PIECE.row, function(px, py, pw, ph)
            hit("role", px, py, pw, ph, role.id)
            local index = string.format("%02d", i)
            local titleRight = px + pw - 20 * sc
            local hint = role.hint or ""
            local titleColor = allowed and INK or { 90, 90, 96 }
            local hintColor = allowed and MUTED or { 78, 78, 84 }
            if not allowed then
                hint = LOCK_HINT[role.id] or hint
                titleRight = px + pw - 108 * sc
                local bw = 86 * sc
                local bh = 20 * sc
                local bx = px + pw - bw - 14 * sc
                local by = py + 10 * sc
                dxDrawRectangle(bx, by, bw, bh, tocolor(28, 28, 32, 230), true)
                dxDrawText("INACTIVA", bx, by, bx + bw, by + bh, col({ 120, 120, 126 }), 1, fonts.small, "center", "center", false, false, true)
            end
            dxDrawText(index, px + 22 * sc, py, px + 64 * sc, py + ph, on and col(RED) or col(hintColor), 1, fonts.title, "left", "center", false, false, true)
            dxDrawText(role.title, px + 72 * sc, py + 8 * sc, titleRight, py + ph * 0.55, col(titleColor), 1, fonts.title, "left", "center", true, false, true)
            dxDrawText(hint, px + 72 * sc, py + ph * 0.48, titleRight, py + ph - 8 * sc, col(hintColor), 1, fonts.body, "left", "center", true, false, true)
        end)
    end

    local label, leaving = buttonLabel()
    local ready = selectedCount() > 0 and not leaving
    push(ready and "btn_go" or "btn", PIECE.btn, function(px, py, pw, ph)
        hit("start", px, py, pw, ph)
        local color = MUTED
        if leaving then
            color = INK
        elseif ready then
            color = GREEN
        end
        dxDrawText(label, px, py, px + pw, py + ph, col(color), 1, fonts.title, "center", "center", false, false, true)
    end)

    push("foot", PIECE.foot)
end

addEventHandler("onClientRender", root, function()
    if open and not nearNpc() then
        closePanel()
        return
    end
    drawPanel()
end)

addEventHandler("onClientClick", root, function(button, state, _, _, _, _, _, clicked)
    if button ~= "left" or state ~= "up" then
        return
    end
    if open then
        local cx, cy = getCursorPosition()
        if not cx then
            return
        end
        cx, cy = cx * sw, cy * sh
        for i = #hits, 1, -1 do
            local hrec = hits[i]
            if cx >= hrec.x and cx <= hrec.x + hrec.w and cy >= hrec.y and cy <= hrec.y + hrec.h then
                if hrec.id == "close" then
                    if view == "trucks" then
                        view = "roles"
                        trucks = {}
                        truckScroll = 0
                    else
                        closePanel()
                    end
                elseif hrec.id == "truck" then
                    triggerServerEvent("crp_basurero_new:pickTruck", resourceRoot, hrec.extra, packSelected())
                elseif hrec.id == "role" then
                    if hrec.extra == "recolector" or not roleAllowed(hrec.extra) then
                        return
                    end
                    if selected[hrec.extra] then
                        selected[hrec.extra] = nil
                    else
                        if hrec.extra == "reciclador" then
                            selected.procesador = nil
                        elseif hrec.extra == "procesador" then
                            selected.reciclador = nil
                        end
                        selected[hrec.extra] = true
                    end
                elseif hrec.id == "start" then
                    if wantsLeave() then
                        triggerServerEvent("crp_basurero_new:stop", resourceRoot)
                    elseif selectedCount() > 0 then
                        triggerServerEvent("crp_basurero_new:listTrucks", resourceRoot)
                    end
                end
                return
            end
        end
        return
    end
    if not isElement(clicked) or getElementType(clicked) ~= "ped" then
        return
    end
    if getElementData(clicked, "crp_basurero_new:npc") ~= true then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    local nx, ny, nz = getElementPosition(clicked)
    if getDistanceBetweenPoints3D(px, py, pz, nx, ny, nz) > REACH then
        return
    end
    local now = getTickCount()
    if now - lastClick < 800 then
        return
    end
    lastClick = now
    triggerServerEvent("crp_basurero_new:requestOpen", resourceRoot)
end)

addEventHandler("onClientKey", root, function(key, down)
    if not down or not open then
        return
    end
    if view == "trucks" and (key == "mouse_wheel_up" or key == "mouse_wheel_down") then
        local maxScroll = math.max(0, #trucks - TRUCK_ROWS)
        if key == "mouse_wheel_up" then
            truckScroll = math.max(0, truckScroll - 1)
        else
            truckScroll = math.min(maxScroll, truckScroll + 1)
        end
        return
    end
    if key == "escape" then
        if view == "trucks" then
            view = "roles"
            trucks = {}
            truckScroll = 0
        else
            closePanel()
        end
        cancelEvent()
    end
end)

addEventHandler("crp_basurero_new:trucks", resourceRoot, function(list)
    trucks = type(list) == "table" and list or {}
    truckScroll = 0
    view = "trucks"
    open = true
    showCursor(true)
end)

addEventHandler("crp_basurero_new:open", resourceRoot, function(payload)
    payload = type(payload) == "table" and payload or {}
    local flags = payload.access
    access.reciclador = type(flags) == "table" and flags.reciclador == true
    access.procesador = type(flags) == "table" and flags.procesador == true
    openPanel(payload.roles)
end)

addEventHandler("crp_basurero_new:started", resourceRoot, function(list)
    active = {}
    fillRoles(active, list)
    copyActiveIntoSelected()
    closePanel()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if open then
        showCursor(false)
    end
    for _, tex in pairs(plates) do
        if isElement(tex) then
            destroyElement(tex)
        end
    end
    for _, font in pairs(fonts) do
        if isElement(font) then
            destroyElement(font)
        end
    end
end)
