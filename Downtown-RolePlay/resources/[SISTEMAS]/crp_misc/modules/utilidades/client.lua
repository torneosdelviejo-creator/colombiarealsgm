--Npc's nombre vendedore

local function setCrpJblMuted(muted)
    local res = getResourceFromName("crp_jbl")
    if res and getResourceState(res) == "running" then
        exports.crp_jbl:setLocalPlaybackMuted(muted)
        return true
    end
    return false
end

function stopSonidos()
    for _, snd in ipairs(getElementsByType("sound")) do
        if isElement(snd) then
            stopSound(snd)
        end
    end
    setCrpJblMuted(true)
    outputChatBox("Sonidos detenidos. Usa /resumeaudio para volver a escuchar.", 0, 255, 0)
end

function resumeSonidos()
    if setCrpJblMuted(false) then
        outputChatBox("Reanudando musica (JBL / vehiculo si estaban activos).", 0, 255, 0)
    else
        outputChatBox("Audio local reactivado. Si usas JBL, activa el icono en F7.", 0, 255, 0)
    end
end

addCommandHandler("stopaudio", stopSonidos)
addCommandHandler("resumeaudio", resumeSonidos)

local esperando = false

local MAX_DISTANCE = 6
local MAX_DISTANCE_SQ = MAX_DISTANCE * MAX_DISTANCE
local CHECK_NEARBY_INTERVAL = 600
local sx, sy = guiGetScreenSize()
local npcRenderActive = false
local namedPeds = {}
local nearbyNamed = {}

local function trackNamedPed(ped)
    if isElement(ped) and getElementType(ped) == "ped" and getElementData(ped, "npcname") then
        namedPeds[ped] = true
    end
end

local function untrackNamedPed(ped)
    namedPeds[ped] = nil
    nearbyNamed[ped] = nil
end

addEventHandler("onClientElementStreamIn", root, function()
    trackNamedPed(source)
end)

addEventHandler("onClientElementStreamOut", root, function()
    untrackNamedPed(source)
end)

addEventHandler("onClientElementDestroy", root, function()
    untrackNamedPed(source)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= "npcname" or getElementType(source) ~= "ped" then
        return
    end
    if getElementData(source, "npcname") then
        trackNamedPed(source)
    else
        untrackNamedPed(source)
    end
end)

-- seed streaming
for _, ped in ipairs(getElementsByType("ped", root, true)) do
    trackNamedPed(ped)
end

local function renderNpcNames()
    local px, py, pz = getElementPosition(localPlayer)
    for ped in pairs(nearbyNamed) do
        if not isElement(ped) then
            nearbyNamed[ped] = nil
        else
            local name = getElementData(ped, "npcname")
            if name then
                local x, y, z = getElementPosition(ped)
                local dx, dy, dz = px - x, py - y, pz - z
                local distSq = dx * dx + dy * dy + dz * dz
                if distSq <= MAX_DISTANCE_SQ then
                    local sx2, sy2 = getScreenFromWorldPosition(x, y, z + 1)
                    if sx2 and sy2 then
                        local distance = math.sqrt(distSq)
                        local alpha = 255 * (1 - (distance / MAX_DISTANCE))
                        dxDrawText(name, sx2 + 1, sy2 + 1, sx2 + 1, sy2 + 1, tocolor(0, 0, 0, alpha), 1, "default-bold", "center", "bottom")
                        dxDrawText(name, sx2, sy2, sx2, sy2, tocolor(0, 255, 150, alpha), 1, "default-bold", "center", "bottom")
                    end
                end
            end
        end
    end
end

local function checkNearbyNpcs()
    local px, py, pz = getElementPosition(localPlayer)
    local any = false
    for ped in pairs(namedPeds) do
        if not isElement(ped) then
            namedPeds[ped] = nil
            nearbyNamed[ped] = nil
        else
            local x, y, z = getElementPosition(ped)
            local dx, dy, dz = px - x, py - y, pz - z
            if (dx * dx + dy * dy + dz * dz) <= MAX_DISTANCE_SQ then
                nearbyNamed[ped] = true
                any = true
            else
                nearbyNamed[ped] = nil
            end
        end
    end
    if any and not npcRenderActive then
        npcRenderActive = true
        addEventHandler("onClientRender", root, renderNpcNames)
    elseif not any and npcRenderActive then
        npcRenderActive = false
        removeEventHandler("onClientRender", root, renderNpcNames)
    end
end
setTimer(checkNearbyNpcs, CHECK_NEARBY_INTERVAL, 0)


--radio didier 

local sx, sy = guiGetScreenSize()

local sound = nil
local radioOn = false
local listening = false
local streamURL = nil

local radioRenderActive = false

local function renderRadioLive()
    dxDrawText(
        "EMISORA EN VIVO",
        sx * 0.75, sy * 0.03,
        sx * 0.98, sy * 0.08,
        tocolor(0, 255, 0, 220),
        1.2,
        "default-bold",
        "right",
        "top"
    )
end

local function updateRadioRender()
    if radioOn and not radioRenderActive then
        radioRenderActive = true
        addEventHandler("onClientRender", root, renderRadioLive)
    elseif not radioOn and radioRenderActive then
        radioRenderActive = false
        removeEventHandler("onClientRender", root, renderRadioLive)
    end
end

addEvent("radio:updateState", true)
addEventHandler("radio:updateState", root, function(state)
    radioOn = state
    updateRadioRender()
    if not radioOn and isElement(sound) then
        destroyElement(sound)
        sound = nil
        listening = false
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("radio:requestURL", localPlayer)
    if radioOn then updateRadioRender() end
end)

addEvent("radio:receiveURL", true)
addEventHandler("radio:receiveURL", root, function(url)
    streamURL = url
end)

addCommandHandler("radio", function(_, arg)
    if arg == "on" then
        if not radioOn then
            outputChatBox("La emisora no estÃ¡ transmitiendo.", 255, 0, 0)
            return
        end

        if not streamURL then
            outputChatBox("Stream no disponible.", 255, 0, 0)
            return
        end

        if not sound then
            sound = playSound(streamURL, true)
            setSoundVolume(sound, 0.8)
        end
        listening = true
        outputChatBox("EstÃ¡s escuchando la emisora.", 100, 255, 100)

    elseif arg == "off" then
        if isElement(sound) then destroyElement(sound) end
        sound = nil
        listening = false
        outputChatBox("Dejaste de escuchar la emisora.", 255, 100, 100)
    end
end)

addCommandHandler("emisoraactiva", function()
    outputChatBox(
        radioOn and "La emisora estÃ¡ EN VIVO." or "La emisora estÃ¡ APAGADA.",
        radioOn and 0 or 255,
        radioOn and 255 or 0,
        0
    )
end)

--- C4

-- 📦 Instalar C4


local c4Object = nil

function colocarC4()
    if isElement(c4Object) then
        outputChatBox("Ya tienes un C4 colocado.", 255, 0, 0)
        return
    end

    if not exports.items:has(localPlayer, 100, 1) then
        outputChatBox("No tienes un C4. Debes comprar uno antes de colocarlo.", 255, 0, 0)
        return
    end

    setPedAnimation(localPlayer, "BOMBER", "BOM_Plant")
    triggerEvent("progressBar", root, 5000, "Instalando C4...")

    setTimer(function()
        setPedAnimation(localPlayer, false)
        triggerServerEvent("instalarC4", localPlayer) -- ✅ el source correcto es el jugador
    end, 5000, 1)
end
addCommandHandler("colocarc4", colocarC4)

---


local BLIP_DISTANCE = 300
local BLIP_DISTANCE_SQ = BLIP_DISTANCE * BLIP_DISTANCE

-- Íconos que NO deben recibir distancia ni alpha
local EXCLUDED_ICONS = {
    [59] = true,
    [20] = true,
    [0] = true,

    [18] = true,
    [41] = true
    
}

local function updateNearbyBlips()
    local px, py, pz = getElementPosition(localPlayer)

    for _, blip in ipairs(getElementsByType("blip")) do
        if isElement(blip) then
            
            local icon = getBlipIcon(blip)

            -- Blips que ignoran distancia y alpha
            if EXCLUDED_ICONS[icon] then
                setBlipVisibleDistance(blip, 2000)
                setElementAlpha(blip, 255)

            else
                -- Blips normales
                local bx, by, bz = getElementPosition(blip)
                local dx, dy, dz = px - bx, py - by, pz - bz
                local distSq = dx * dx + dy * dy + dz * dz

                local visible = distSq <= BLIP_DISTANCE_SQ

                setBlipVisibleDistance(blip, visible and BLIP_DISTANCE or 0.1)
                setElementAlpha(blip, visible and 255 or 0)
            end
        end
    end
end

setTimer(updateNearbyBlips, 1500, 0)


addCommandHandler("verfrec", function()
    local frec = getElementData(localPlayer, "radio:FrecuenciaActiva")
    if frec then
        outputChatBox("Tu frecuencia de radio actual es: " .. frec .. " MHz", 0, 255, 0)
    else
        outputChatBox("No estás sintonizando ninguna frecuencia de radio.", 255, 0, 0)
    end
end)

-- Panel /frecuencia: voice/c_radio_freq_panel.lua
