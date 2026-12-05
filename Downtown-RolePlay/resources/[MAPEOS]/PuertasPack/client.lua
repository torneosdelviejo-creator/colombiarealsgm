--[[
  PuertasPack — client
  Hint izquierda centrado + tecla E para abrir/cerrar
]]

local doors = {} -- sync from server
local accessCache = {} -- [id] = bool
local nearestId = nil
local nearestOpen = false
local nearestNeedsPassword = false
local screenW, screenH = guiGetScreenSize()

local HINT_FONT = "default-bold"
local CHECK_MS = 200
local ACCESS_REFRESH_MS = 2000
local hintRenderAttached = false

local passwordPendingId = nil
local pwWindow, pwEdit, pwOk, pwCancel

local function destroyPasswordUI()
    if isElement(pwWindow) then
        destroyElement(pwWindow)
    end
    pwWindow, pwEdit, pwOk, pwCancel = nil, nil, nil, nil
    passwordPendingId = nil
    showCursor(false)
    guiSetInputMode("allow_binds")
end

local function askPassword(doorId)
    destroyPasswordUI()
    passwordPendingId = doorId
    local w, h = 320, 140
    pwWindow = guiCreateWindow((screenW - w) / 2, (screenH - h) / 2, w, h, "Contraseña de la puerta", false)
    guiWindowSetSizable(pwWindow, false)
    guiCreateLabel(20, 35, 280, 20, "Introduce la contraseña:", false, pwWindow)
    pwEdit = guiCreateEdit(20, 60, 280, 25, "", false, pwWindow)
    guiEditSetMasked(pwEdit, true)
    pwOk = guiCreateButton(20, 100, 130, 28, "Abrir", false, pwWindow)
    pwCancel = guiCreateButton(170, 100, 130, 28, "Cancelar", false, pwWindow)
    showCursor(true)
    guiSetInputMode("no_binds_when_editing")
    guiBringToFront(pwWindow)
    guiFocus(pwEdit)

    addEventHandler("onClientGUIClick", pwOk, function()
        local pass = guiGetText(pwEdit) or ""
        local id = passwordPendingId
        destroyPasswordUI()
        if id then
            triggerServerEvent("PuertasPack:toggle", localPlayer, id, pass)
        end
    end, false)

    addEventHandler("onClientGUIClick", pwCancel, function()
        destroyPasswordUI()
    end, false)
end

local function dist3(ax, ay, az, bx, by, bz)
    local dx, dy, dz = ax - bx, ay - by, az - bz
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function findNearest()
    if not isElement(localPlayer) or #doors == 0 then
        return nil
    end
    local px, py, pz = getElementPosition(localPlayer)
    local pInt = getElementInterior(localPlayer)
    local pDim = getElementDimension(localPlayer)
    if pInt ~= 0 or pDim ~= 0 then
        -- la mayoría están en mundo; si más adelante hay int/dim en sync, filtrar aquí
    end

    local bestId, bestDist, bestOpen, bestPw, bestName = nil, 99999, false, false, nil
    for i = 1, #doors do
        local d = doors[i]
        if accessCache[d.id] == true then
            local radius = d.radius or 10
            for j = 1, #(d.points or {}) do
                local p = d.points[j]
                local dist = dist3(px, py, pz, p.x, p.y, p.z)
                if dist <= radius and dist < bestDist then
                    bestDist = dist
                    bestId = d.id
                    bestOpen = d.open == true
                    bestPw = d.needsPassword == true
                    bestName = d.name
                end
            end
        end
    end
    return bestId, bestOpen, bestPw, bestName
end

local function refreshAccess()
    local ids = {}
    for i = 1, #doors do
        ids[#ids + 1] = doors[i].id
    end
    if #ids > 0 then
        triggerServerEvent("PuertasPack:checkAccess", localPlayer, ids)
    end
end

addEvent("PuertasPack:sync", true)
addEventHandler("PuertasPack:sync", resourceRoot, function(list)
    doors = type(list) == "table" and list or {}
    refreshAccess()
end)

addEvent("PuertasPack:accessResult", true)
addEventHandler("PuertasPack:accessResult", resourceRoot, function(result)
    if type(result) == "table" then
        accessCache = result
    end
end)

local function tryUseDoor()
    if isChatBoxInputActive() or isConsoleActive() or isMainMenuActive() then
        return
    end
    if passwordPendingId then
        return
    end
    local id, isOpen, needsPw = findNearest()
    if not id then
        return
    end
    if needsPw then
        askPassword(id)
        return
    end
    triggerServerEvent("PuertasPack:toggle", localPlayer, id)
end

bindKey("e", "down", tryUseDoor)

setTimer(function()
    local id, open, pw, name = findNearest()
    nearestId, nearestOpen, nearestNeedsPassword = id, open, pw
    if id and not hintRenderAttached then
        hintRenderAttached = true
        addEventHandler("onClientRender", root, drawDoorHint)
    elseif not id and hintRenderAttached then
        hintRenderAttached = false
        removeEventHandler("onClientRender", root, drawDoorHint)
    end
end, CHECK_MS, 0)

setTimer(refreshAccess, ACCESS_REFRESH_MS, 0)

function drawDoorHint()
    if not nearestId then
        return
    end
    local action = nearestOpen and "cerrar" or "abrir"
    local text = "Presiona E para " .. action .. " la puerta"
    local x = math.floor(screenW * 0.035)
    local y = math.floor(screenH * 0.5)
    dxDrawText(text, x + 1, y + 1, x + 1, y + 1, tocolor(0, 0, 0, 200), 1.25, HINT_FONT, "left", "center")
    dxDrawText(text, x, y, x, y, tocolor(255, 255, 255, 230), 1.25, HINT_FONT, "left", "center")
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("PuertasPack:requestSync", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if hintRenderAttached then
        removeEventHandler("onClientRender", root, drawDoorHint)
        hintRenderAttached = false
    end
    destroyPasswordUI()
    unbindKey("e", "down", tryUseDoor)
end)
