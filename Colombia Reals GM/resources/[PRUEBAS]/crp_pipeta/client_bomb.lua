--[[
  Cliente: labels 3D + puzzle. Sin trabajo en idle (IPB ~0).
]]

local ARMED_KEY = "crp_pipeta:armed"
local WORLD_KEY = "crp_pipeta:world"
local FUSE_KEY = "crp_pipeta:fuseEnds"
local DEFUSING_KEY = "crp_pipeta:defusing"

local puzzle = nil
local sx, sy = guiGetScreenSize()
local renderOn = false

-- Solo objetos armados conocidos (no getElementsByType cada frame)
local armedSet = {} -- [obj] = true
local armedCount = 0

local WIRE_TEX = {
    Rojo = "wire_rojo.png",
    Azul = "wire_azul.png",
    Verde = "wire_verde.png",
    Amarillo = "wire_amarillo.png",
}

local PANEL_W = 420
local PANEL_H = 420
local ROW_H = 58
local ROW_GAP = 10

local function bombCfg()
    return (PIPETA_CFG and PIPETA_CFG.Bomb) or {}
end

local function syncRender()
    local need = puzzle ~= nil or armedCount > 0
    if need and not renderOn then
        addEventHandler("onClientRender", root, onBombRender, false, "low-5")
        renderOn = true
    elseif not need and renderOn then
        removeEventHandler("onClientRender", root, onBombRender)
        renderOn = false
    end
end

local function trackArmed(obj, on)
    if not isElement(obj) then
        if armedSet[obj] then
            armedSet[obj] = nil
            armedCount = math.max(0, armedCount - 1)
            syncRender()
        end
        return
    end
    if on then
        if not armedSet[obj] then
            armedSet[obj] = true
            armedCount = armedCount + 1
            syncRender()
        end
    else
        if armedSet[obj] then
            armedSet[obj] = nil
            armedCount = math.max(0, armedCount - 1)
            syncRender()
        end
    end
end

local function isArmedWorld(obj)
    return isElement(obj)
        and getElementData(obj, ARMED_KEY) == true
        and getElementData(obj, WORLD_KEY) == true
end

local function closePuzzleLocal(sendCancel)
    if not puzzle then
        return
    end
    puzzle = nil
    showCursor(false)
    syncRender()
    if sendCancel then
        triggerServerEvent("crp_pipeta:cancelDefuse", localPlayer)
    end
end

local function openPuzzle(data)
    if type(data) ~= "table" or type(data.wires) ~= "table" then
        return
    end
    puzzle = {
        wires = data.wires,
        endsAt = getTickCount() + (tonumber(data.timeMs) or 30000),
        hover = nil,
        rows = {},
    }
    showCursor(true)
    syncRender()
end

addEvent("crp_pipeta:openPuzzle", true)
addEventHandler("crp_pipeta:openPuzzle", resourceRoot, function(data)
    openPuzzle(data)
end)

addEvent("crp_pipeta:closePuzzle", true)
addEventHandler("crp_pipeta:closePuzzle", resourceRoot, function()
    puzzle = nil
    showCursor(false)
    syncRender()
end)

local function cutWire(index)
    if not puzzle then
        return
    end
    triggerServerEvent("crp_pipeta:cutWire", localPlayer, index)
end

local function drawWorldLabels()
    if armedCount <= 0 then
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local pInt = getElementInterior(localPlayer)
    local pDim = getElementDimension(localPlayer)
    local now = getTickCount()
    local clickD = tonumber(bombCfg().clickDistance) or 3
    local icon = PipetaUI and PipetaUI.tex("icon_bomb.png")

    for obj in pairs(armedSet) do
        if not isElement(obj) or not isArmedWorld(obj) then
            trackArmed(obj, false)
        elseif getElementInterior(obj) == pInt and getElementDimension(obj) == pDim then
            local ox, oy, oz = getElementPosition(obj)
            local dx, dy, dz = ox - px, oy - py, oz - pz
            local distSq = dx * dx + dy * dy + dz * dz
            if distSq < (18 * 18) then
                local fuseEnds = tonumber(getElementData(obj, FUSE_KEY)) or 0
                local left = math.max(0, math.floor((fuseEnds - now) / 1000))
                local label = ("CARGA ACTIVA  %02d:%02d"):format(math.floor(left / 60), left % 60)
                if getElementData(obj, DEFUSING_KEY) == true then
                    label = label .. "  [DESACTIVANDO]"
                end
                local sx2, sy2 = getScreenFromWorldPosition(ox, oy, oz + 0.55, 0.12)
                if sx2 then
                    local a = 220
                    if icon then
                        dxDrawImage(sx2 - 14, sy2 - 36, 28, 28, icon, 0, 0, 0, tocolor(255, 255, 255, a), false)
                    end
                    dxDrawText(label, sx2 + 1, sy2 + 1, sx2 + 1, sy2 + 1, tocolor(0, 0, 0, a), 1.05, "default-bold", "center", "center")
                    dxDrawText(label, sx2, sy2, sx2, sy2, tocolor(255, 80, 50, a), 1.05, "default-bold", "center", "center")
                    if distSq < (clickD * clickD) then
                        dxDrawText("Click izq. = desactivar", sx2, sy2 + 16, sx2, sy2 + 16, tocolor(240, 230, 180, a), 0.95, "default", "center", "center")
                    end
                end
            end
        end
    end
end

local function drawPuzzlePanel()
    if not puzzle or not PipetaUI then
        return
    end

    local now = getTickCount()
    local leftMs = math.max(0, puzzle.endsAt - now)
    local leftSec = math.ceil(leftMs / 1000)
    local panic = leftSec <= 8
    local t = PipetaUI.theme

    local n = #puzzle.wires
    local contentH = 70 + 78 + n * (ROW_H + ROW_GAP) + 48
    local ph = math.max(PANEL_H, contentH)
    local pw = PANEL_W
    local x = (sx - pw) * 0.5
    local y = (sy - ph) * 0.42

    PipetaUI.panel(x, y, pw, ph, 250)

    local icon = PipetaUI.tex("icon_bomb.png")
    if icon then
        dxDrawImage(x + 18, y + 12, 36, 36, icon, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    end
    PipetaUI.drawText("DESACTIVAR CARGA", x + 58, y + 10, pw - 74, 24, PipetaUI.rgba(t.text, 255), PipetaUI.font("title"), "left", "center")
    PipetaUI.drawText("Corta un solo cable. El incorrecto detona.", x + 58, y + 32, pw - 74, 20, PipetaUI.rgba(t.textDim, 255), PipetaUI.font("small"), "left", "center")

    local timerY = y + 70
    local timerH = 64
    PipetaUI.roundedRect(x + 18, timerY, pw - 36, timerH, 12, PipetaUI.rgba(t.card, 230), true)
    local pulse = panic and (0.7 + 0.3 * math.abs(math.sin(now * 0.012))) or 1
    PipetaUI.drawText(
        ("TIEMPO  %02d"):format(leftSec),
        x + 18, timerY, pw - 36, timerH,
        tocolor(255, math.floor((panic and 40 or 190) * pulse), math.floor((panic and 40 or 60) * pulse), 255),
        PipetaUI.font("timer"), "center", "center"
    )

    puzzle.hover = nil
    puzzle.rows = {}
    local startY = timerY + timerH + 14
    for i, name in ipairs(puzzle.wires) do
        local bx = x + 18
        local by = startY + (i - 1) * (ROW_H + ROW_GAP)
        local bw = pw - 36
        local hovered = PipetaUI.isMouseIn(bx, by, bw, ROW_H)
        if hovered then
            puzzle.hover = i
        end
        puzzle.rows[i] = { x = bx, y = by, w = bw, h = ROW_H }
        PipetaUI.wireRow(bx, by, bw, ROW_H, name, WIRE_TEX[name] or "wire_rojo.png", hovered)
    end

    local fy = y + ph - 42
    local cancelHover = PipetaUI.isMouseIn(x + 18, fy, pw - 36, 28)
    PipetaUI.drawText(
        "Backspace — cancelar intento (la mecha sigue)",
        x + 18, fy, pw - 36, 28,
        cancelHover and PipetaUI.rgba(t.text, 255) or PipetaUI.rgba(t.textDim, 220),
        PipetaUI.font("small"), "center", "center"
    )
    puzzle.cancelHover = cancelHover

    if leftMs <= 0 then
        closePuzzleLocal(false)
    end
end

function onBombRender()
    drawWorldLabels()
    drawPuzzlePanel()
end

addEventHandler("onClientClick", root, function(button, state, _, _, _, _, _, clickedElement)
    if button ~= "left" or state ~= "down" then
        return
    end

    if puzzle then
        if puzzle.cancelHover then
            closePuzzleLocal(true)
            return
        end
        if puzzle.hover then
            cutWire(puzzle.hover)
        end
        return
    end

    if not isElement(clickedElement) or getElementType(clickedElement) ~= "object" then
        return
    end
    if not isArmedWorld(clickedElement) then
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local ox, oy, oz = getElementPosition(clickedElement)
    local dx, dy, dz = ox - px, oy - py, oz - pz
    local maxD = (tonumber(bombCfg().clickDistance) or 3) + 0.35
    if (dx * dx + dy * dy + dz * dz) > (maxD * maxD) then
        return
    end

    triggerServerEvent("crp_pipeta:requestDefuse", localPlayer, clickedElement)
end)

bindKey("backspace", "down", function()
    if puzzle then
        closePuzzleLocal(true)
    end
end)

-- Tracking armadas (sin scan global cada frame)
addEventHandler("onClientElementDataChange", root, function(key)
    if getElementType(source) ~= "object" then
        return
    end
    if key ~= ARMED_KEY and key ~= WORLD_KEY then
        return
    end
    trackArmed(source, isArmedWorld(source))
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "object" and isArmedWorld(source) then
        trackArmed(source, true)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if armedSet[source] then
        trackArmed(source, false)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if armedSet[source] then
        trackArmed(source, false)
    end
end)

-- Escaneo raro solo al start (por si ya hay bombas streameadas)
addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(function()
        for _, obj in ipairs(getElementsByType("object", root, true)) do
            if isArmedWorld(obj) then
                trackArmed(obj, true)
            end
        end
    end, 800, 1)
end)

-- FX explosión
local function playExplosionFX(x, y, z, dim, int)
    if getElementDimension(localPlayer) ~= dim or getElementInterior(localPlayer) ~= int then
        return
    end

    createExplosion(x, y, z, 7, false, 1.2, false)
    setTimer(function()
        createExplosion(x + 1.4, y - 0.6, z + 0.4, 12, false, 0.6, false)
    end, 140, 1)
    setTimer(function()
        createExplosion(x - 1.1, y + 1.0, z + 0.2, 2, false, 0.8, false)
    end, 280, 1)

    if createEffect then
        local fire = createEffect("fire", x, y, z - 0.4, 0, 0, 0, 4)
        if isElement(fire) then
            setElementDimension(fire, dim)
            setElementInterior(fire, int)
            setTimer(function()
                if isElement(fire) then destroyElement(fire) end
            end, 9000, 1)
        end
    end
end

addEvent("crp_pipeta:explosionFX", true)
addEventHandler("crp_pipeta:explosionFX", resourceRoot, function(x, y, z, int, dim)
    playExplosionFX(x, y, z, dim or 0, int or 0)
end)
