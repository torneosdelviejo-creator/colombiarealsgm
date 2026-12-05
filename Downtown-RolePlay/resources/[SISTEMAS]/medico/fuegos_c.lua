local fireModel = 2023

function startTheFire (fX,fY,fZ)
    setTimer ( function()
		createFire(fX,fY,fZ,60)
	end, 420000, 1)
    outputDebugString("[Bomberos]: Creando fuego aleatorio en x:"..fX.." y:"..fY.." z:"..fZ)
	
    local Soundone = playSound3D( "alarm/firealarm.mp3", -2578.6057128906, 651.490234375, 28.382217407227, false )
    setSoundMinDistance(Soundone, 25)
    setSoundMaxDistance(Soundone, 70)
	
	local Soundtwo = playSound3D( "alarm/firealarmsecond.mp3", 502.3583984375, -72.916015625, 998.7578125, false )
	setSoundMinDistance(Soundtwo, 25)
    setSoundMaxDistance(Soundtwo, 70)
	
	local fire = engineLoadDFF("fire.dff",1)
	engineReplaceModel(fire,fireModel)
end
--addEvent("startTheFire",true)
--addEventHandler( "startTheFire", getRootElement(), startTheFire)


local sx, sy = guiGetScreenSize()
local time = nil
local tickReSpawn = nil
local timeRequested = false
local shaderBN = nil
local screenSrc = nil
local oswald = dxCreateFont("Oswald-Regular.ttf", 14, false, "antialiased") or "default-bold"
local oswaldBig = dxCreateFont("Oswald-Regular.ttf", 17, false, "antialiased") or "default-bold"

-- 🧠 Crear shader blanco y negro (Clarity 0=muerte oscura, 1=visión casi normal)
function crearShaderBN()
    if shaderBN then return end
local rawData = [[
texture screenSource;
sampler ScreenSampler = sampler_state
{
    Texture = <screenSource>;
};

float Time;
float Clarity;

float4 main(float2 uv : TEXCOORD0) : COLOR0
{
    float4 color = tex2D(ScreenSampler, uv);

    float gray = dot(color.rgb, float3(0.299, 0.587, 0.114));

    float pulse = abs(sin(Time * 1.7));
    float c = saturate(Clarity);

    float darkFactor = lerp(0.25, 1.0, c);
    gray *= darkFactor;

    float2 center = uv - 0.5;
    float vignette = saturate(1.0 - dot(center, center) * lerp(2.8, 0.6, c));

    float blood = pulse * lerp(0.12, 0.015, c);

    float3 deadTone = float3(gray + blood, gray * 0.2, gray * 0.2);
    float3 result = lerp(deadTone, color.rgb, c * 0.75);

    return float4(result, color.a) * vignette;
}

technique t0
{
    pass P0
    {
        PixelShader = compile ps_2_0 main();
    }
}
]]
    shaderBN = dxCreateShader(rawData)
end

-- Aclarado suave de visión durante RCP / desfibrilación (0..1)
local deadVisionClear = 0
local deadVisionTarget = 0

local function syncDeadVisionFromRcp()
    local target = tonumber(getElementData(localPlayer, "rcp:visionClear")) or 0
    if target < 0 then target = 0 end
    if target > 1 then target = 1 end
    deadVisionTarget = target
    -- Lerp hacia el objetivo (sube rápido en cada choque, baja suave al terminar)
    local speed = (deadVisionTarget > deadVisionClear) and 0.08 or 0.035
    deadVisionClear = deadVisionClear + (deadVisionTarget - deadVisionClear) * speed
    if math.abs(deadVisionTarget - deadVisionClear) < 0.002 then
        deadVisionClear = deadVisionTarget
    end
    return deadVisionClear
end

local btnW = sx * 0.22
local btnH = sy * 0.04
local centerX = (sx - btnW) / 2

local btnMD = {
    x = centerX,
    y = sy * 0.72,
    w = btnW,
    h = btnH
}

local btnAceptar = {
    x = centerX,
    y = sy * 0.72 + btnH + 8,
    w = btnW,
    h = btnH
}

local aceptado = false

local renderHooked = false
local clickHooked = false

local function destroyDeadFX()
    if shaderBN and isElement(shaderBN) then
        destroyElement(shaderBN)
        shaderBN = nil
    end
    if screenSrc and isElement(screenSrc) then
        destroyElement(screenSrc)
        screenSrc = nil
    end
end

local function clearDeadState()
    time = nil
    tickReSpawn = nil
    timeRequested = false
    deadVisionClear = 0
    deadVisionTarget = 0
    destroyDeadFX()
end

local DEAD_CONTROLS = {
    "fire", "aim_weapon", "next_weapon", "previous_weapon",
    "vehicle_fire", "vehicle_secondary_fire",
    "jump", "sprint", "crouch", "walk", "action",
    "forwards", "backwards", "left", "right",
    "enter_exit", "enter_passenger",
}

local deadLockTimer = nil

local function applyClientDeadLock()
    if not getElementData(localPlayer, "muerto") then
        return
    end
    if getElementData(localPlayer, "jugando") then
        return
    end
    -- Si está recogido (camilla/arrastre), no forzar freeze/anim aquí.
    if getElementData(localPlayer, "recogido") then
        for _, ctrl in ipairs(DEAD_CONTROLS) do
            toggleControl(ctrl, false)
            setPedControlState(localPlayer, ctrl, false)
        end
        toggleControl("chatbox", true)
        setPedWeaponSlot(localPlayer, 0)
        return
    end

    toggleAllControls(false)
    toggleControl("chatbox", true)
    for _, ctrl in ipairs(DEAD_CONTROLS) do
        toggleControl(ctrl, false)
        setPedControlState(localPlayer, ctrl, false)
    end
    setPedWeaponSlot(localPlayer, 0)
    if not isElementFrozen(localPlayer) then
        setElementFrozen(localPlayer, true)
    end
    -- Tumbarse 2 (crp_animations): CRACK / crckidle4
    local block, anim = getPedAnimation(localPlayer)
    local blockOk = string.lower(tostring(block or "")) == "crack"
    local animOk = string.lower(tostring(anim or "")) == "crckidle4"
    if not blockOk or not animOk then
        setPedAnimation(localPlayer, "CRACK", "crckidle4", -1, true, false, false)
    end
end

local function releaseClientDeadLock()
    if deadLockTimer and isTimer(deadLockTimer) then
        killTimer(deadLockTimer)
    end
    deadLockTimer = nil
    setElementFrozen(localPlayer, false)
    toggleAllControls(true)
    for _, ctrl in ipairs(DEAD_CONTROLS) do
        toggleControl(ctrl, true)
    end
    toggleControl("chatbox", true)
end

local function startClientDeadLock()
    applyClientDeadLock()
    if deadLockTimer and isTimer(deadLockTimer) then
        return
    end
    -- Reaplica cada 250 ms por si otro recurso reactivó salto/disparo/anims.
    deadLockTimer = setTimer(applyClientDeadLock, 250, 0)
end

local function unhookDeadUI()
    if renderHooked then
        removeEventHandler("onClientRender", root, onMuertoRender)
        renderHooked = false
    end
    if clickHooked then
        removeEventHandler("onClientClick", root, onMuertoClick)
        clickHooked = false
    end
    releaseClientDeadLock()
    clearDeadState()
end
local pulse = math.abs(math.sin(getTickCount() / 350))
function onMuertoRender()
    if not getElementData(localPlayer, "muerto") then
        return
    end

    if getElementData(localPlayer, "jugando") then
        return
    end
    if getElementHealth(localPlayer) > 1 then
        return
    end

    if not time and not timeRequested then
        timeRequested = true
        triggerServerEvent("medico:getTiempoReanimar", localPlayer)
    end
local pulse = math.abs(math.sin(getTickCount()/350))
local visionClear = syncDeadVisionFromRcp()
local alphaDark = (180 + pulse * 60) * (1 - visionClear * 0.92)

dxDrawRectangle(
    0,
    0,
    sx,
    sy,
    tocolor(0,0,0,alphaDark)
)
    ----------------------------------------------------
    -- 🎞️ Shader Blanco y Negro (screen source reutilizado, no crear cada frame)
    ----------------------------------------------------
    if not shaderBN then crearShaderBN() end
    if shaderBN then
        if not screenSrc or not isElement(screenSrc) then
            screenSrc = dxCreateScreenSource(sx, sy)
        end
        if screenSrc then
            dxUpdateScreenSource(screenSrc)
            dxSetShaderValue(shaderBN, "screenSource", screenSrc)
            dxSetShaderValue(shaderBN, "Time", getTickCount() / 1000)
            dxSetShaderValue(shaderBN, "Clarity", visionClear)
            dxDrawImage(0, 0, sx, sy, shaderBN)
        end
    end

    ----------------------------------------------------
    -- ⚡ Flash blanco del electrochoque (encima del oscuro, debajo del HUD texto)
    ----------------------------------------------------
    local flashUntil = tonumber(getElementData(localPlayer, "rcp:flashUntil")) or 0
    local nowFx = getTickCount()
    if flashUntil > nowFx then
        local flashDur = tonumber(getElementData(localPlayer, "rcp:flashDur")) or 420
        local t = (flashUntil - nowFx) / math.max(1, flashDur)
        local a = math.floor(255 * math.max(0, math.min(1, t)))
        dxDrawRectangle(0, 0, sx, sy, tocolor(255, 255, 255, a))
    end

    ----------------------------------------------------
    -- 🕒 SISTEMA DE TIEMPO (countdown)
    ----------------------------------------------------
    if time and time > 0 and not getElementData(localPlayer, "medico:autoNpc") then
        if getTickCount() - tickReSpawn >= 1000 then
            time = time - 1
            tickReSpawn = getTickCount()
            if time == 0 then
                triggerServerEvent('vs:eventspawnrevivir', localPlayer)
            end
        end
    end

    local textTiempo = "Calculando tiempo..."
    if getElementData(localPlayer, "medico:autoNpc") then
        textTiempo = "Médico de refuerzo atendiendo..."
    elseif time then
        local min = math.floor(time / 60)
        local seg = time - min * 60
        textTiempo = (min > 0 and (min.." min : "..seg.." seg")) or (seg.." seg")
    end

dxDrawBorderedText(
    "ESTÁS INCONSCIENTE",
    0,
    sy*0.18,
    sx,
    sy*0.24,
    tocolor(255,255,255,255),
    1,
    oswaldBig,
    "center",
    "center"
)

dxDrawBorderedText(
    "No recuerdas nada de lo sucedido.",
    0,
    sy*0.23,
    sx,
    sy*0.28,
    tocolor(200,200,200,255),
    1,
    oswald,
    "center",
    "center"
)

    local killer = getElementData(localPlayer, "muerto:killer") or "Desconocido/A"
dxDrawBorderedText(
    "Te ha matado: "..killer,
    0,
    sy*0.62,
    sx,
    sy*0.67,
    tocolor(255,255,255,220),
    1,
    oswald,
    "center",
    "center"
)

----------------------------------------------------
-- 🟦 BOTÓN LLAMAR MÉDICO (MINIMAL)
----------------------------------------------------
    local hoverMD = isMouseInPosition(btnMD.x, btnMD.y, btnMD.w, btnMD.h)
    local colorMD = hoverMD and tocolor(30,150,220,210) or tocolor(30,30,30,180)
local alpha = hoverMD and 255 or 200

local hoverMD = isMouseInPosition(btnMD.x, btnMD.y, btnMD.w, btnMD.h)

local borderPulse = 120 + pulse * 100

dxDrawRoundedRectangle(
    btnMD.x,
    btnMD.y,
    btnMD.w,
    btnMD.h,
    tocolor(10,10,10,240),
    8,
    tocolor(255,255,255,borderPulse),
    2
)
if hoverMD then
    dxDrawRoundedRectangle(
        btnMD.x - 2,
        btnMD.y - 2,
        btnMD.w + 4,
        btnMD.h + 4,
        tocolor(0,0,0,0),
        8,
        tocolor(255,255,255,80),
        2
    )
end
    dxDrawBorderedText(
        "LLAMAR MÉDICO",
        btnMD.x, btnMD.y, btnMD.x + btnMD.w, btnMD.y + btnMD.h,
        tocolor(230,230,230,255),
        0.85, oswald, "center", "center"
    )

----------------------------------------------------
-- ⏱ TEXTO PEQUEÑO ABAJO (TIEMPO PARA REVIVIR)
----------------------------------------------------
dxDrawBorderedText(
    textTiempo,
    0,
    sy*0.54,
    sx,
    sy*0.62,
    tocolor(255,60 + pulse*150,60 + pulse*150,255),
    1,
    oswaldBig,
    "center",
    "center"
)
end

local lastClick = 0

function onMuertoClick(b, s)
    if not getElementData(localPlayer, "muerto") then return end
    if b ~= "left" or s ~= "down" then return end

    local now = getTickCount()
    if now - lastClick < 800 then return end
    lastClick = now

    if isMouseInPosition(btnMD.x, btnMD.y, btnMD.w, btnMD.h) then
        triggerServerEvent("md:avisar", localPlayer)
    end
end

local function hookDeadUI()
    if renderHooked then
        startClientDeadLock()
        return
    end
    addEventHandler("onClientRender", root, onMuertoRender)
    addEventHandler("onClientClick", root, onMuertoClick)
    renderHooked = true
    clickHooked = true
    startClientDeadLock()
end

local function syncDeadUI()
    if getElementData(localPlayer, "muerto") then
        hookDeadUI()
    else
        unhookDeadUI()
    end
end

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName == "muerto" or dataName == "recogido" or dataName == "jugando" then
        if getElementData(localPlayer, "muerto") then
            toggleControl("chatbox", true)
            startClientDeadLock()
        end
        syncDeadUI()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    sx, sy = guiGetScreenSize()
    btnW = sx * 0.22
    btnH = sy * 0.04
    centerX = (sx - btnW) / 2
    btnMD.x = centerX
    btnMD.y = sy * 0.72
    btnMD.w = btnW
    btnMD.h = btnH
    btnAceptar.x = centerX
    btnAceptar.y = sy * 0.72 + btnH + 8
    btnAceptar.w = btnW
    btnAceptar.h = btnH
    syncDeadUI()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unhookDeadUI()
end)

-- El server (players_auxiliar/respawn.lua) dispara esto cuando no hay médicos.
-- La UI también se engancha por elementData "muerto"; aquí reforzamos el lock.
addEvent("onClientMuerto", true)
addEventHandler("onClientMuerto", root, function()
    if source ~= localPlayer then return end
    toggleControl("chatbox", true)
    hookDeadUI()
end)

addEvent("onClientMedicRevive", true)
addEventHandler("onClientMedicRevive", root, function()
    if source ~= localPlayer then return end
    unhookDeadUI()
    setPedAnimation(localPlayer, false)
    setElementFrozen(localPlayer, false)
    toggleAllControls(true)
    showCursor(false)
end)

addEvent("onClientNoMuerto", true)
addEventHandler("onClientNoMuerto", root, function()
    if source ~= localPlayer then return end
    unhookDeadUI()
    setPedAnimation(localPlayer, false)
    setElementFrozen(localPlayer, false)
    toggleAllControls(true)
    showCursor(false)
end)

addEvent("medico:tiempoReanimar", true)
addEventHandler("medico:tiempoReanimar", root, function(segundos)
    if getElementData(localPlayer, "muerto") and not time then
        time = segundos
        tickReSpawn = getTickCount()
        local min = math.floor(segundos / 60)
        outputChatBox('Estás gravemente herido. Serás atendido automáticamente en ' .. min .. ' minutos si nadie toma el llamado.', 255, 0, 0)
        outputChatBox('Usa /avisarmd para notificar a los Suras. A los 20 s finales puede llegar un médico de refuerzo.', 255, 0, 0)
    end
end)

addEvent("medico:autoNpcStart", true)
addEventHandler("medico:autoNpcStart", root, function()
    if source ~= localPlayer then return end
    -- Pausar countdown de hospital mientras el NPC hace RCP
    if time and time > 0 then
        time = math.max(time, 25)
    end
end)


function dxDrawRoundedRectangle(x, y, rx, ry, color, radius, borderColor, borderSize)
    borderColor = borderColor or tocolor(255, 255, 255, 200)
    borderSize = borderSize or 0
    if borderSize > 0 then
        drawRoundedShape(x - borderSize, y - borderSize, rx + borderSize * 2, ry + borderSize * 2, borderColor, radius + borderSize)
    end
    drawRoundedShape(x, y, rx, ry, color, radius)
end

function drawRoundedShape(x, y, rx, ry, color, radius)
    rx = rx - radius * 2
    ry = ry - radius * 2
    x = x + radius
    y = y + radius
    if (rx >= 0) and (ry >= 0) then
        dxDrawRectangle(x, y, rx, ry, color)
        dxDrawRectangle(x, y - radius, rx, radius, color)
        dxDrawRectangle(x, y + ry, rx, radius, color)
        dxDrawRectangle(x - radius, y, radius, ry, color)
        dxDrawRectangle(x + rx, y, radius, ry, color)
        dxDrawCircle(x, y, radius, 180, 270, color, color, 7)
        dxDrawCircle(x + rx, y, radius, 270, 360, color, color, 7)
        dxDrawCircle(x + rx, y + ry, radius, 0, 90, color, color, 7)
        dxDrawCircle(x, y + ry, radius, 90, 180, color, color, 7)
    end
end

function dxDrawBorderedText(text, x1, y1, x2, y2, color, scale, font, alignX, alignY, clip, wordBreak, postGUI)
    local border = tocolor(0, 0, 0, 180)
    dxDrawText(text, x1 - 1, y1, x2 - 1, y2, border, scale, font, alignX, alignY, clip, wordBreak, postGUI)
    dxDrawText(text, x1 + 1, y1, x2 + 1, y2, border, scale, font, alignX, alignY, clip, wordBreak, postGUI)
    dxDrawText(text, x1, y1 - 1, x2, y2 - 1, border, scale, font, alignX, alignY, clip, wordBreak, postGUI)
    dxDrawText(text, x1, y1 + 1, x2, y2 + 1, border, scale, font, alignX, alignY, clip, wordBreak, postGUI)
    dxDrawText(text, x1, y1, x2, y2, color, scale, font, alignX, alignY, clip, wordBreak, postGUI)
end

function isMouseInPosition(x, y, w, h)
    if not isCursorShowing() then return false end
    local mx, my = getCursorPosition()
    mx, my = mx * sx, my * sy
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end
