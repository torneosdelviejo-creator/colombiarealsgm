-- HUD nativo: crp_options_default

local avisoRecargaMostrado = false

-- Lista de armas que usan cargador (armas de fuego)
local armasConCargador = {
    [22] = true, [23] = true, [24] = true, [25] = true,
    [26] = true, [27] = true, [28] = true, [29] = true,
    [30] = true, [31] = true, [32] = true, [33] = true,
    [34] = true, [38] = true
}

local fireControlState = true

local function setFireControlState(state)
    if fireControlState ~= state then
        toggleControl("fire", state)
        fireControlState = state
    end
end

local function chequearBalas()
    local arma = getPedWeapon(localPlayer)
    local totalAmmo = getPedTotalAmmo(localPlayer)

    -- Si el arma no necesita cargador, permitir disparar
    if not armasConCargador[arma] then
        setFireControlState(true)
        avisoRecargaMostrado = false
        return
    end

    -- Si solo queda una bala
    if totalAmmo == 1 then
        setFireControlState(false)
        if not avisoRecargaMostrado then
            -- Puedes activar esto si usas notify:
            -- exports["crp_notify"]:AddDefault("warning", "Información", "Te queda 1 bala. Presiona 'R' para recargar.")
            avisoRecargaMostrado = true
        end
    else
        setFireControlState(true)
        avisoRecargaMostrado = false
    end
end

setTimer(chequearBalas, 250, 0)

-- Al recargar (presionar R)
bindKey("r", "down", function()
    setTimer(function()
        local arma = getPedWeapon(localPlayer)
        if armasConCargador[arma] then
            local totalAmmo = getPedTotalAmmo(localPlayer)
            if totalAmmo > 1 then
                setFireControlState(true)
                avisoRecargaMostrado = false
            end
        end
    end, 300, 1)
end)

-- Restaurar al cambiar de arma
addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function()
    setTimer(function()
        local arma = getPedWeapon(localPlayer)
        if armasConCargador[arma] then
            local totalAmmo = getPedTotalAmmo(localPlayer)
            if totalAmmo > 1 then
                setFireControlState(true)
                avisoRecargaMostrado = false
            else
                setFireControlState(false)
            end
        else
            setFireControlState(true)
        end
    end, 100, 1)
end)


-- 📁 client.lua




local function patchSoundInterior(sound)
    if not isElement(sound) or getElementType(sound) ~= "sound" then return end
    if getElementData(sound, "interiorPatched") then return end
    local x, y, z = getElementPosition(sound)
    if not (x and y and z) then return end
    local px, py, pz = getElementPosition(localPlayer)
    local distance = getDistanceBetweenPoints3D(x, y, z, px, py, pz)
    local playerInt = getElementInterior(localPlayer)
    local playerDim = getElementDimension(localPlayer)
    if distance <= 40 or (
        getElementInterior(sound) == playerInt and
        getElementDimension(sound) == playerDim
    ) then
        setElementInterior(sound, playerInt)
        setElementDimension(sound, playerDim)
        setElementData(sound, "interiorPatched", true)
    end
end

-- Antes: cada 1s recorría TODOS los sound (muy caro en IPB). Ahora: eventos + refuerzo lento.
addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "sound" then
        patchSoundInterior(source)
    end
end)

addEventHandler("onClientElementCreate", root, function()
    if getElementType(source) == "sound" then
        local snd = source
        setTimer(function()
            if isElement(snd) then patchSoundInterior(snd) end
        end, 100, 1)
    end
end)

setTimer(function()
    for _, sound in ipairs(getElementsByType("sound")) do
        patchSoundInterior(sound)
    end
end, 8000, 0)


addEventHandler("onClientProjectileCreation", root, function(creator, weaponType, ammoType, x, y, z, force, target)
    if weaponType == 17 and creator ~= localPlayer then -- Tear Gas
        cancelEvent() -- impide que se cree en el cliente
    end
end)


-- Definir el evento
addEvent("onReconnectRadioInterior", true)

-- Manejar el evento
addEventHandler("onReconnectRadioInterior", localPlayer, function()
    outputChatBox("📻 Se ha reconectado tu radio.", 0, 255, 0)
    -- Aquí puedes poner el código que reconecta la radio
end)


-- CLIENTE
-- =========================
-- HUD Ping | FPS | Hora | Fecha | ID
-- =========================

-- ✅ Panel de zona adaptado a cualquier resolución
local sx, sy = guiGetScreenSize()
local baseX, baseY = 1366, 768  -- resolución base
local x, y = sx / baseX, sy / baseY


-- Tamaños base pensados para 1920x1080
local fontCitySize = 9
local fontZoneSize = 6

local fontCity = dxCreateFont("Roboto-Medium.ttf", fontCitySize * y, false, "cleartype")
local fontZone = dxCreateFont("Roboto-Medium.ttf", fontZoneSize * y, false, "cleartype")
-- 🔹 Función para dibujar rectángulo redondeado
function dxDrawRoundedRectangle(x, y, w, h, radius, color)
    radius = math.min(radius, math.floor(math.min(w, h) / 2))
    -- Centro
    dxDrawRectangle(x + radius, y, w - radius * 2, h, color)
    -- Lados
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color)
    -- Esquinas
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color)
end



-- choque moto 

addEventHandler("onClientVehicleCollision", root,
    function(hitElement, force)
        local veh = source
        if getPedOccupiedVehicle(localPlayer) == veh then
            local vt = getVehicleType(veh)
            -- Daño nativo del GTA en moto/quad suma mucho al script de vehicles_auxiliar; cancelamos más colisiones “medias”
            if vt == "Bike" or vt == "BMX" or vt == "Quad" then
                if force < 1.05 then
                    cancelEvent()
                end
            end
        end
    end
)

--[[]

-- Guardar resolución de pantalla
local sx, sy = guiGetScreenSize()

-- Dibujar ubicación en pantalla
addEventHandler("onClientRender", root, function()
    local px, py, pz = getElementPosition(localPlayer)

    -- Sacar nombre de la zona y de la ciudad
    local zona = getZoneName(px, py, pz, false)  -- barrio/zona exacta (ej: Vinewood)
    local ciudad = getZoneName(px, py, pz, true) -- ciudad grande (ej: Los Santos)

    -- Texto final (ejemplo: "Vinewood - Los Santos")
    local texto = zona .. " - " .. ciudad

    -- Dibujar en la esquina inferior izquierda (donde suele estar el radar)
    dxDrawText(
        texto,
        20, sy - 50, 300, sy,
        tocolor(255, 255, 255, 230),
        1.2, "default-bold",
        "left", "bottom", false, false, true
    )
end)
--]]

local sx,sy = guiGetScreenSize()

local flashAlpha = 0
local flashStart = 0
local flashDuration = 10000
local flashActive = false
-- Detectar cuando se crea el proyectil
addEventHandler("onClientProjectileCreation", root,
function(creator)

    if creator ~= localPlayer then return end
    if getProjectileType(source) ~= 17 then return end

    local proj = source

    setTimer(function()

        if not isElement(proj) then return end

        local x,y,z = getElementPosition(proj)

        -- 🔊 Sonido local
        playSound("sound.mp3")

        -- Mandar evento al server
        triggerServerEvent("flashbang:apply", localPlayer, x,y,z)

        -- 🔥 Pequeño delay antes de destruir
        setTimer(function()
            if isElement(proj) then
                destroyElement(proj)
            end
        end,50,1)

    end,1500,1)

end)
-- EFECTO VISUAL
addEvent("flashbang:effect",true)
addEventHandler("flashbang:effect",root,
function(distance)

    local intensity = 350 - (distance * 15)
    if intensity < 180 then intensity = 180 end
    if intensity > 255 then intensity = 255 end

    flashAlpha = intensity
    flashStart = getTickCount()
    flashActive = true

    removeEventHandler("onClientRender", root, renderFlash)
    addEventHandler("onClientRender", root, renderFlash)
end)

function renderFlash()

    if not flashActive then return end

    local progress = (getTickCount() - flashStart) / flashDuration

    if progress >= 1 then
        flashActive = false
        removeEventHandler("onClientRender", root, renderFlash)
        return
    end

    local fade = 1 - progress^1.5
    local alpha = flashAlpha * fade

    dxDrawRectangle(0,0,sx,sy,tocolor(255,255,255,alpha),true)
end


local circleTexture = dxCreateTexture("circle.png")
local garageMarkers = {}

local function refreshGarageMarkers()
    garageMarkers = {}
    for _, marker in ipairs(getElementsByType("marker")) do
        if getElementData(marker, "garage:icon") then
            setMarkerColor(marker, 0, 0, 0, 0)
            table.insert(garageMarkers, marker)
        end
    end
end

refreshGarageMarkers()
setTimer(refreshGarageMarkers, 3000, 0)

local garageNearAny = false
local function updateGarageNearFlag()
    garageNearAny = false
    if #garageMarkers == 0 then return end
    local px, py, pz = getElementPosition(localPlayer)
    for i = #garageMarkers, 1, -1 do
        local marker = garageMarkers[i]
        if not isElement(marker) then
            table.remove(garageMarkers, i)
        else
            local mx, my, mz = getElementPosition(marker)
            if getDistanceBetweenPoints3D(px, py, pz, mx, my, mz) <= 25 then
                garageNearAny = true
                return
            end
        end
    end
end

local function renderGarageIcons()
    if not garageNearAny or not circleTexture or #garageMarkers == 0 then return end
    local px, py, pz = getElementPosition(localPlayer)
    local size = 1.5
    local height = 0.05
    for _, marker in ipairs(garageMarkers) do
        if isElement(marker) then
            local x, y, z = getElementPosition(marker)
            if getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= 25 then
                dxDrawMaterialPrimitive3D(
                    "trianglelist",
                    circleTexture,
                    false,
                    x - size, y - size, z + height, 0, 0, tocolor(255, 200, 0, 230),
                    x + size, y - size, z + height, 1, 0, tocolor(255, 200, 0, 230),
                    x + size, y + size, z + height, 1, 1, tocolor(255, 200, 0, 230),
                    x - size, y - size, z + height, 0, 0, tocolor(255, 200, 0, 230),
                    x + size, y + size, z + height, 1, 1, tocolor(255, 200, 0, 230),
                    x - size, y + size, z + height, 0, 1, tocolor(255, 200, 0, 230)
                )
            end
        end
    end
end

local garageRenderAttached = false
local function ensureGarageRender()
    if garageNearAny and not garageRenderAttached then
        addEventHandler("onClientRender", root, renderGarageIcons)
        garageRenderAttached = true
    elseif not garageNearAny and garageRenderAttached then
        removeEventHandler("onClientRender", root, renderGarageIcons)
        garageRenderAttached = false
    end
end

setTimer(function()
    updateGarageNearFlag()
    ensureGarageRender()
end, 200, 0)

updateGarageNearFlag()
ensureGarageRender()

addEventHandler("onClientResourceStop", resourceRoot, function()
    if garageRenderAttached then
        removeEventHandler("onClientRender", root, renderGarageIcons)
        garageRenderAttached = false
    end
end)


