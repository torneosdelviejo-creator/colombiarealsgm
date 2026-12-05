--[[ crp_misc — progreso de robo de caja fuerte ]]

local progresoActivo = false
local inicioTick = 0
local cajaIdActiva = nil
local duracion = 120000 -- 2 min

local function dibujarProgreso()
    if not progresoActivo then return end

    local ahora = getTickCount()
    local progreso = math.min((ahora - inicioTick) / duracion, 1)

    local sx, sy = guiGetScreenSize()
    local barW, barH = 400, 30
    local barX, barY = (sx - barW) / 2, sy - 200

    dxDrawRectangle(barX - 2, barY - 2, barW + 4, barH + 4, tocolor(0, 0, 0, 180))
    dxDrawRectangle(barX, barY, barW * progreso, barH, tocolor(40, 180, 40, 220))
    dxDrawText(
        "Robando la caja fuerte... " .. math.floor(progreso * 100) .. "%",
        barX, barY, barX + barW, barY + barH,
        tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center"
    )

    if progreso >= 1 then
        progresoActivo = false
        removeEventHandler("onClientRender", root, dibujarProgreso)
        playSoundFrontEnd(13)
        showCursor(false)
        local id = cajaIdActiva
        cajaIdActiva = nil
        triggerServerEvent("crp_misc:recompensaRoboCaja", resourceRoot, id)
    end
end

addEvent("crp_misc:iniciarRoboCaja", true)
addEventHandler("crp_misc:iniciarRoboCaja", resourceRoot, function(cajaId)
    if progresoActivo then return end
    progresoActivo = true
    cajaIdActiva = tostring(cajaId or "")
    inicioTick = getTickCount()
    showCursor(false)
    addEventHandler("onClientRender", root, dibujarProgreso)
    playSoundFrontEnd(44)
end)
