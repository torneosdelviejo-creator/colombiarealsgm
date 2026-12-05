local items = { }
local isArmaBalas =
{
    [22] = true,
    [23] = true,
	[24] = true,
	[25] = true,
	[26] = true,
	[27] = true,
	[28] = true,
	[29] = true,
	[32] = true,
	[30] = true,
	[31] = true,
	[33] = true,
	[34] = true,
}

local lastNoAmmoMessageTick = 0
local lastReserveServerReq = { weapon = nil, tick = 0 }
local lastAutoRecReq = { weapon = nil, tick = 0 }
local AUTO_REC_CLIENT_COOLDOWN_MS = 650

local function showNoAmmoMessage()
    local now = getTickCount()
    if now - lastNoAmmoMessageTick < 1500 then
        return
    end
    lastNoAmmoMessageTick = now
    outputChatBox("¡No tienes balas para disparar este arma! Pulsa 'R' para recargarla.", 255, 0, 0)
end

-- Solo si por un bug quedas en 0: el servidor devuelve 1 bala en mano (sin llegar a perder el arma).
local function requestServerReserveBullet(weaponID)
    if not weaponID or not isArmaBalas[weaponID] then
        return
    end
    local now = getTickCount()
    if lastReserveServerReq.weapon == weaponID and (now - lastReserveServerReq.tick) < 400 then
        return
    end
    lastReserveServerReq.weapon = weaponID
    lastReserveServerReq.tick = now
    triggerServerEvent("devolverArma1Bala", localPlayer, weaponID)
end

local function requestAutoRecargar(weaponID)
    if not weaponID or not isArmaBalas[weaponID] then
        return
    end
    local now = getTickCount()
    if lastAutoRecReq.weapon == weaponID and (now - lastAutoRecReq.tick) < AUTO_REC_CLIENT_COOLDOWN_MS then
        return
    end
    lastAutoRecReq.weapon = weaponID
    lastAutoRecReq.tick = now
    triggerServerEvent("items:autoRecargar", localPlayer, weaponID)
end

-- No disparar con ≤1 balas totales: obliga a /rec antes de llegar a 0 (evita que el juego “guarde” el arma).
local ammoPreRenderAttached = false
local function itemsEnforceMinAmmoBeforeFire()
    local w = getPedWeapon(localPlayer)
    if not w or w == 0 or not isArmaBalas[w] then
        if ammoPreRenderAttached then
            removeEventHandler("onClientPreRender", root, itemsEnforceMinAmmoBeforeFire)
            ammoPreRenderAttached = false
        end
        return
    end
    local slot = getSlotFromWeapon(w)
    if not slot then
        return
    end
    local total = getPedTotalAmmo(localPlayer, slot)
    if total <= 1 then
        toggleControl("fire", false)
        toggleControl("vehicle_fire", false)
        if total == 1 then
            requestAutoRecargar(w)
        end
    end
end

local function syncAmmoPreRender()
    local w = getPedWeapon(localPlayer)
    local need = w and w ~= 0 and isArmaBalas[w]
    if need and not ammoPreRenderAttached then
        addEventHandler("onClientPreRender", root, itemsEnforceMinAmmoBeforeFire)
        ammoPreRenderAttached = true
    elseif not need and ammoPreRenderAttached then
        removeEventHandler("onClientPreRender", root, itemsEnforceMinAmmoBeforeFire)
        ammoPreRenderAttached = false
    end
end

addEvent("items:closegui", true)
addEventHandler("items:closegui", resourceRoot,
	function()
		exports.gui:hide()
	end
)

function onClientPlayerWeaponFireFunc(weapon, ammo, ammoInClip, hitX, hitY, hitZ, hitElement)
    -- Tras disparar: si quedan ≤1 balas, cortar fuego y avisar; solo a 0 pedimos rescate al servidor.
    if not isArmaBalas[weapon] then
        return
    end
    local left = tonumber(ammo) or 0
    if left <= 1 then
        if left == 1 then
            requestAutoRecargar(weapon)
        end
        showNoAmmoMessage()
        toggleControl("fire", false)
        toggleControl("vehicle_fire", false)
        setTimer(function()
            if isElement(localPlayer) then
                toggleControl("fire", false)
                toggleControl("vehicle_fire", false)
            end
        end, 120, 1)
        if left < 1 then
            setTimer(function()
                if isElement(localPlayer) and isArmaBalas[weapon] then
                    requestServerReserveBullet(weapon)
                end
            end, 80, 1)
        end
    end
end
addEventHandler("onClientPlayerWeaponFire", getLocalPlayer(), onClientPlayerWeaponFireFunc)

local function isCombatLocked()
    return getElementData(localPlayer, "esposado")
        or getElementData(localPlayer, "player.Cuffed")
        or getElementData(localPlayer, "tazed")
end

function desactivarDisparoSinBalas(prevSlot, newSlot)
    -- Esposas/taser: nunca reactivar disparo al cambiar de arma (teclas 1-9)
    if isCombatLocked() then
        toggleControl("fire", false)
        toggleControl("vehicle_fire", false)
        toggleControl("aim_weapon", false)
        setPedWeaponSlot(localPlayer, 0)
        syncAmmoPreRender()
        return
    end

    local balasFromArma = getPedTotalAmmo(localPlayer, newSlot)
    local weaponID = getPedWeapon(getLocalPlayer(), newSlot)
    if isArmaBalas[weaponID] and balasFromArma <= 1 then
		toggleControl("fire", false)
		toggleControl("vehicle_fire", false)
        showNoAmmoMessage()
	else
		toggleControl("fire", true)
		toggleControl("vehicle_fire", true)
	end
    syncAmmoPreRender()
end
addEventHandler("onClientPlayerWeaponSwitch", localPlayer, desactivarDisparoSinBalas)

addEvent("syncItems", true)
addEventHandler("syncItems", root,
	function(item_table)
		items[source] = item_table
		if source == getLocalPlayer() then
			exports.gui:updateInventory()
		end
	end
)

addEvent("items:copy", true)
addEventHandler("items:copy", localPlayer,
	function()
		exports.crp_inventory:ShowCopiasKeys()
	end
)

addEvent("items:give", true)
addEventHandler("items:give", localPlayer,
	function()
	    exports.gui:hide()
		exports.gui:updateGive()
		exports.gui:show("give", true, false, true)
	end
)

addEventHandler("onClientResourceStart", resourceRoot,
	function()
		triggerServerEvent("loadItems", getLocalPlayer())
		syncAmmoPreRender()
	end
)

function get(element)
	return items[element]
end

function has(element, item, value, name)
	if items[element] then
		if type(item) == "number" then
			for key, v in ipairs(items[element]) do
				if v.item == item and (not value or v.value == value) and (not name or v.name == name) then
					return true, key, v
				end
			end
			return false
		end
		return false, "Invalid Parameters"
	end
	return false, "Element not loaded"
end

function abrirMarcador()
	exports.gui:hide()
	exports.gui:show("marcador", true)
end
addEvent("onAbrirMarcador", true)
addEventHandler("onAbrirMarcador", getRootElement(), abrirMarcador)

function closeGui()
	exports.gui:hide()
end
addEvent("closeGui", true)
addEventHandler("closeGui", getRootElement(), closeGui)

mochilasC = {}

-- Parámetros del servidor: triggerClientEvent(source, "onAbrirMochila", source, value2, 1, sql)
-- Cliente recibe: (mochilaID, tipo, sql) - NO se pasa player
function abrirMochila(mochilaID, tipo, sql)
	-- limpiar cache local
	for k in pairs(mochilasC) do
		mochilasC[k] = nil
	end

	if not mochilaID then
		return
	end

	sql = (type(sql) == "table" and sql) or {}
	for _, v in pairs(sql) do
		if type(v) == "table" and v.item ~= nil then
			mochilasC[#mochilasC + 1] = v
		end
	end

	if tipo == 1 then
		pcall(function()
			exports.crp_inventory:ShowMochilaItems()
		end)
	elseif tipo == 2 then
		-- Mantener compatibilidad con la GUI antigua
		if exports.gui and exports.gui.updateMochila then
			exports.gui:updateMochila()
		end
	elseif tipo == 3 then
		if exports.gui and exports.gui.updateInventarioMochila then
			exports.gui:updateInventarioMochila()
		end
	end
end
addEvent("onAbrirMochila", true)
addEventHandler("onAbrirMochila", getRootElement(), abrirMochila)

function getMochila()
	return mochilasC
end

local healing = false
local startHealth = 0
local totalHeal = 0
local healTime = 20
local startTick = 0

addEvent("pills:startHealing", true)
addEventHandler("pills:startHealing", root, function(currentHealth, healAmount)
    healing = true
    startHealth = currentHealth
    totalHeal = healAmount
    startTick = getTickCount()
    ensureItemsOverlayRender()
end)

local shielding = false
local shieldUseProgress = false
local startArmor = 0
local armorToAdd = 0
local shieldTime = 15
local shieldStartTick = 0

addEvent("shield:startCharging", true)
addEventHandler("shield:startCharging", root, function(currentArmor, addAmount, duration, extra)
    shielding = true
    startArmor = currentArmor
    armorToAdd = addAmount
    shieldStartTick = getTickCount()
    if type(duration) == "table" then
        extra = duration
        duration = extra.duration
    end
    extra = type(extra) == "table" and extra or {}
    shieldTime = tonumber(duration) or tonumber(extra.duration) or 15
    shieldUseProgress = false
    local progressRes = getResourceFromName("crp_progress")
    if extra.icon or extra.label then
        if progressRes and getResourceState(progressRes) == "running" then
            local ok = pcall(function()
                exports.crp_progress:startProgress(math.floor(shieldTime * 1000), extra.label or "Cargando escudo...", {
                    subtitle = extra.subtitle or "Subiendo escudo",
                    icon = extra.icon,
                    onComplete = function()
                        if not shielding then return end
                        shielding = false
                        shieldUseProgress = false
                        triggerServerEvent("shield:finishCharging", localPlayer, startArmor + armorToAdd)
                    end,
                })
            end)
            shieldUseProgress = ok == true
        end
    end
    ensureItemsOverlayRender()
end)

local panelData = nil
local panelExpire = 0
local dniSW, dniSH = guiGetScreenSize()
local dniScale = math.max(0.75, math.min(dniSW / 1920, dniSH / 1080))
local customFont = dxCreateFont("font/sfprodisplay-bold.ttf", math.floor(12 * dniScale)) or "default-bold"
local customFontSmall = dxCreateFont("font/sfprodisplay-bold.ttf", math.floor(10 * dniScale)) or "default"
local dniBackTexture = fileExists("c_trasero.png") and "c_trasero.png" or "c.png"

local uiAlpha = 0
local fadeStart = 0
local fadeTime = 800
local closing = false

addEvent("mostrarPanelDNI", true)
addEventHandler("mostrarPanelDNI", root, function(data)
    panelData = data
    panelExpire = getTickCount() + 5000
    fadeStart = getTickCount()
    uiAlpha = 0
    closing = false
    ensureItemsOverlayRender()
end)

local itemsOverlayRenderHooked = false

local function itemsOverlayOnRender()
    if healing then
        local elapsed = (getTickCount() - startTick) / 1000
        local progress = math.min(elapsed / healTime, 1)
        local sx, sy = guiGetScreenSize()
        local width, height = 300, 25
        local x, y = (sx - width) / 2, sy - 200
        dxDrawRectangle(x, y, width, height, tocolor(0, 0, 0, 180))
        dxDrawRectangle(x, y, width * progress, height, tocolor(0, 200, 0, 200))
        dxDrawText(string.format("Tomando pastillas... %d%%", progress * 100), x, y, x + width, y + height, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center")
        if progress >= 1 then
            healing = false
            triggerServerEvent("pills:finishHealing", localPlayer, startHealth + totalHeal)
        end
    end

    if shielding and not shieldUseProgress then
        local elapsed = (getTickCount() - shieldStartTick) / 1000
        local progress = math.min(elapsed / shieldTime, 1)
        local sx, sy = guiGetScreenSize()
        local width, height = 300, 25
        local x, y = (sx - width) / 2, sy - 170
        dxDrawRectangle(x, y, width, height, tocolor(0, 0, 0, 180))
        dxDrawRectangle(x, y, width * progress, height, tocolor(0, 120, 255, 200))
        dxDrawText(string.format("Cargando escudo... %d%%", progress * 100), x, y, x + width, y + height, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center")
        if progress >= 1 then
            shielding = false
            triggerServerEvent("shield:finishCharging", localPlayer, startArmor + armorToAdd)
        end
    elseif shielding and shieldUseProgress then
        local elapsed = (getTickCount() - shieldStartTick) / 1000
        if elapsed >= shieldTime + 1.5 and shielding then
            shielding = false
            shieldUseProgress = false
            triggerServerEvent("shield:finishCharging", localPlayer, startArmor + armorToAdd)
        end
    end

    if panelData then

    local sx, sy = guiGetScreenSize()
    local scale = math.max(0.75, math.min(sx / 1920, sy / 1080))

    local now = getTickCount()

    if not closing and now > panelExpire then
        closing = true
        fadeStart = now
    end

    local progress = (now - fadeStart) / fadeTime
    progress = math.min(progress, 1)

    if closing then 
        uiAlpha = 1 - progress
    else
        uiAlpha = progress
    end

    if uiAlpha <= 0 then
        panelData = nil
    else
    local a = 255 * uiAlpha

    local wImg, hImg = math.floor(420 * scale), math.floor(250 * scale)
    local gapCards = math.floor(34 * scale)
    local totalWidth = (wImg * 2) + gapCards
    local xFront = math.floor((sx - totalWidth) / 2)
    local xBack = xFront + wImg + gapCards

    local startY = sy + math.floor(120 * scale)
    local finalY = math.floor((sy - hImg) / 2)

    local yImg
    if closing then
        yImg = finalY + (startY - finalY) * progress
    else
        yImg = startY - (startY - finalY) * progress
    end

    dxDrawImage(xFront, yImg, wImg, hImg, "c.png", 0, 0, 0, tocolor(255,255,255,a))
    dxDrawImage(xBack, yImg, wImg, hImg, dniBackTexture, 0, 0, 0, tocolor(255,255,255,a))

    local imgW, imgH = math.floor(wImg * 0.333), math.floor(hImg * 0.64)
    local imgX, imgY = xFront + math.floor(wImg * 0.02), yImg + math.floor(hImg * 0.08)

    local genderImg = "person.png"
    if tostring(panelData.genero) == "Mujer" then
        genderImg = "person_f.png"
    end

    dxDrawImage(imgX, imgY, imgW, imgH, genderImg, 0, 0, 0, tocolor(255,255,255,a))

    local posNombreX,  posNombreY  = xFront + math.floor(wImg * 0.38), yImg + math.floor(hImg * 0.22)
    local posDniX,     posDniY     = xFront + math.floor(wImg * 0.38), yImg + math.floor(hImg * 0.36)
    local posEdadX,    posEdadY    = xFront + math.floor(wImg * 0.38), yImg + math.floor(hImg * 0.68)
    local posSexoX,    posSexoY    = xFront + math.floor(wImg * 0.66), yImg + math.floor(hImg * 0.80)
    local posEstadoX,  posEstadoY  = xFront + math.floor(wImg * 0.38), yImg + math.floor(hImg * 0.56)

    local backTitleX,  backTitleY  = xBack + math.floor(wImg * 0.12), yImg + math.floor(hImg * 0.22)
    local backJobX,    backJobY    = xBack + math.floor(wImg * 0.12), yImg + math.floor(hImg * 0.34)
    local backFacX,    backFacY    = xBack + math.floor(wImg * 0.12), yImg + math.floor(hImg * 0.53)
    local backExtraX,  backExtraY  = xBack + math.floor(wImg * 0.12), yImg + math.floor(hImg * 0.84)

    local nombreCompleto = tostring(panelData.nombre or "")
    local maxNombreChars = 22
    local nombreVisible = string.sub(nombreCompleto, 1, maxNombreChars)
    local nombreFormateado = "Nombre: " .. nombreVisible

    dxDrawText(nombreFormateado,
        posNombreX, posNombreY, posNombreX + math.floor(wImg * 0.62), posNombreY + math.floor(hImg * 0.14),
        tocolor(0,0,0,a), 1, customFont, "left", "top", false, false
    )

    dxDrawText("Documento N°: " .. tostring(panelData.dni or ""),
        posDniX, posDniY, posDniX + math.floor(wImg * 0.40), posDniY + math.floor(hImg * 0.10),
        tocolor(0,0,0,a), 1, customFont, "left", "top", false, false
    )

    dxDrawText("Edad: " .. tostring(panelData.edad or ""),
        posEdadX, posEdadY, posEdadX + math.floor(wImg * 0.18), posEdadY + math.floor(hImg * 0.10),
        tocolor(0,0,0,a), 1, customFont, "left", "top"
    )

    dxDrawText("Genero: " .. tostring(panelData.genero or ""),
        posSexoX, posSexoY, posSexoX + math.floor(wImg * 0.20), posSexoY + math.floor(hImg * 0.10),
        tocolor(0,0,0,a), 1, customFont, "left", "top"
    )

    dxDrawText("Edo Civil: " .. tostring(panelData.estadoCivil or ""),
        posEstadoX, posEstadoY, posEstadoX + math.floor(wImg * 0.30), posEstadoY + math.floor(hImg * 0.12),
        tocolor(0,0,0,a), 1, customFont, "left", "top"
    )

    local faccionesTexto = "Ninguna"
    if panelData.facciones and #panelData.facciones > 0 then
        faccionesTexto = table.concat(panelData.facciones, "\n")
    end

    dxDrawText("INFORMACIÓN LABORAL",
        backTitleX, backTitleY, backTitleX + math.floor(wImg * 0.78), backTitleY + math.floor(hImg * 0.10),
        tocolor(15,15,15,a), 1, customFontSmall, "left", "top"
    )

    local esEmpleado = false
    if panelData.facciones and #panelData.facciones > 0 then
        for _, nombreFaccion in ipairs(panelData.facciones) do
            if tostring(nombreFaccion) ~= "Ninguna" then
                esEmpleado = true
                break
            end
        end
    end

    local textoTrabajo = esEmpleado and "Empleado" or tostring(panelData.job or "Desempleado")

    dxDrawText("Trabajo: " .. textoTrabajo,
        backJobX, backJobY, backJobX + math.floor(wImg * 0.78), backJobY + math.floor(hImg * 0.16),
        tocolor(0,0,0,a), 1, customFontSmall, "left", "top", true, true
    )

    dxDrawText(faccionesTexto,
        backFacX, backFacY, backFacX + math.floor(wImg * 0.78), backFacY + math.floor(hImg * 0.24),
        tocolor(0,0,0,a), 1, customFontSmall, "left", "top", true, true
    )

    local extraInfo = "Fecha de Nac: " .. tostring(panelData.fechaCreacion or "N/A") .. "  |  Horas: " .. tostring(panelData.horasJugadas or 0)
    dxDrawText(extraInfo,
        backExtraX, backExtraY, backExtraX + math.floor(wImg * 0.80), backExtraY + math.floor(hImg * 0.12),
        tocolor(0,0,0,a), 1, customFontSmall, "left", "top", true, false
    )
    end
    end

    if not healing and not shielding and not panelData then
        removeEventHandler("onClientRender", root, itemsOverlayOnRender)
        itemsOverlayRenderHooked = false
    end
end

function ensureItemsOverlayRender()
    if itemsOverlayRenderHooked then
        return
    end
    addEventHandler("onClientRender", root, itemsOverlayOnRender)
    itemsOverlayRenderHooked = true
end