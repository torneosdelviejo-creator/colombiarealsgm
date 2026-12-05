-- Los precios se obtienen exclusivamente desde el recurso `crp_concesionario`.
local function getPrecioVehicle(model)
    if not model then return 0 end
    local mid = tonumber(model)
    if not mid then return 0 end

    if exports and exports["crp_conceV2"] and type(exports["crp_conceV2"].getPrecioByModel) == "function" then
        local ok, res = pcall(function()
            return exports["crp_conceV2"]:getPrecioByModel(mid)
        end)

        if ok and res then
            return tonumber(res) or 0
        end
    end

    return 0
end

-- Precio fijo por interior
local FIXED_INTERIOR_PRICE = 10000000

-- Reducción global del impuesto vehicular
local VEHICLE_TAX_GLOBAL_MULTIPLIER = 0.80

-- Impuesto banco
local BANK_TAX_RATE = 0.0012

-- Descuento DIAN para VIP del recurso colocar-vip (aplica a banco, cajas, vehículos, interiores).
local VIP_COLOCADO_TAX_DISCOUNT = 0.30 -- 30%

-- Premio lotería (cupón ~110k-250k; número ganador 1-5 en cada PayDay)
local LOTERIA_PREMIO_GANADOR = 3000000

--- Cobro DIAN (banco, cajas, vehículos, interiores): una vez cada N segundos en tiempo real.
--- El resto del payday (sueldos, alquileres, horas, multas, préstamos, lotería) sigue cada ciclo de `tpd` (~1 hora).
local TAX_COOLDOWN_SECONDS = 86400

--- Comprueba si el jugador es VIP a través del sistema `colocar-vip` (vip_personajes).
--- Se hace con pcall para que el payday no se rompa si el recurso está parado.
local function isVipColocado(player)
    if not isElement(player) then return false end
    if not exports["colocar-vip"] or not exports["colocar-vip"].isPlayerVipColocado then
        return false
    end
    local ok, res = pcall(function()
        return exports["colocar-vip"]:isPlayerVipColocado(player)
    end)
    return ok and res == true
end

--- Multiplicador a aplicar a cada impuesto. 0.70 = 30% de descuento; 1 = sin descuento.
local function getVipTaxMultiplier(player)
    if isVipColocado(player) then
        return 1 - VIP_COLOCADO_TAX_DISCOUNT
    end
    return 1
end

local function getUnixTime()
    local rt = getRealTime()
    if type(rt) == "table" and rt.timestamp then
        local ts = tonumber(rt.timestamp)
        if ts and ts > 0 then
            return ts
        end
    end
    if type(os) == "table" and type(os.time) == "function" then
        return os.time()
    end
    return math.floor(getTickCount() / 1000)
end

local function isPlayerStaffDuty(p)
    if not isElement(p) then return false end
    local d = getElementData(p, "account:gmduty")
    if d then return true end
    local adminFlag = getElementData(p, "admin") or getElementData(p, "isAdmin") or getElementData(p, "staff") or getElementData(p, "staffduty")
    if adminFlag then return true end
    local ok, res = pcall(function()
        if exports.players and exports.players.getOption then
            return exports.players:getOption(p, "staffduty")
        end
    end)
    if ok and res then return true end
    return false
end



function darPayday(player, force)
    if not force and isPlayerStaffDuty(player) then
        outputChatBox("#ffd54f[Payday] #ffffffEstás en staff duty, no corre el tiempo/payday para tu personaje.", player, 255, 255, 255, true)
        return
    end

    local h, m = getTime()

    outputChatBox("#1fff00 =====$#ffffff Quincena#1fff00$=====", player, 122, 173, 255, true)
    outputChatBox("#fff000Colombia  #ffffffReals #ffffff:#00b6ff  By trululu & Samuel.", player, 122, 173, 255, true)

    triggerClientEvent(player, "onPaydaySonidoClient", player)

    bganador = math.random(1, 5)
    g = 0

    if exports.players:isLoggedIn(player) then

        local characterID = exports.players:getCharacterID(player)

        -- =====================================================
        -- IMPUESTOS DIAN: solo cada TAX_COOLDOWN_SECONDS (tiempo real). Payday / sueldo: cada hora (tpd).
        -- =====================================================

        local currentTime = getUnixTime()

        local taxData = exports.sql:query_assoc_single(
            "SELECT ultimo_impuesto, vip, loteria FROM characters WHERE characterID = "..characterID
        )

        local ultimoImpuesto = tonumber(taxData and taxData.ultimo_impuesto)
        local esVIP = taxData and tonumber(taxData.vip) == 1

        --- Si nunca se registró cobro (`NULL` / 0), cobrar una vez y luego fijar marca. Si hace falta esperar, no cobrar.
        local cobrarImpuestos
        if not ultimoImpuesto or ultimoImpuesto <= 0 then
            cobrarImpuestos = true
        else
            cobrarImpuestos = (currentTime - ultimoImpuesto) >= TAX_COOLDOWN_SECONDS
        end

        -- =====================================================
        -- HORAS
        -- =====================================================

        exports.sql:query_free(
            "UPDATE characters SET horas = horas + 1 WHERE characterID = "..characterID
        )

        -- =====================================================
        -- SUBSIDIO ESTADO
        -- =====================================================

        if exports.factions:takeFactionPresupuesto(5, 150) then
            outputChatBox("-Subsidio: #00FF003,423,500 pesos", player, 255, 255, 255, true)
            darDinero(player, 3423500)
            g = g + 3423500
        else
            outputChatBox("-Sueldo del Estado: #FF00000 pesos", player, 255, 255, 255, true)
        end

        -- =====================================================
        -- SUELDOS FACCIÓN
        -- =====================================================

        local faccionesJugador = exports.factions:getPlayerFactions(player) or {}
        local totalSueldosFacciones = 0
        local sueldosPagados = 0

        for _, v2 in ipairs(faccionesJugador) do
            local factionID = tonumber(v2)

            if factionID and factionID < 100 then
                local sueldo = tonumber(exports.factions:getPlayerSueldo(player, factionID)) or 0

                if sueldo > 0 then
                    if exports.factions:takeFactionPresupuesto(factionID, sueldo) then

                        darDinero(player, sueldo)

                        outputChatBox(
                            "-Sueldo de "..tostring(exports.factions:getFactionName(factionID))..": #00FF00"..formatMoney(sueldo).." pesos",
                            player,
                            255,255,255,
                            true
                        )

                        g = g + sueldo
                        totalSueldosFacciones = totalSueldosFacciones + sueldo
                        sueldosPagados = sueldosPagados + 1

                    else
                        outputChatBox(
                            "-Sueldo de "..tostring(exports.factions:getFactionName(factionID))..": #FF0000Sin presupuesto",
                            player,
                            255,255,255,
                            true
                        )
                    end
                end
            end
        end

        if sueldosPagados > 0 then
            outputChatBox(
                "-Detalle sueldos facciones ("..sueldosPagados.."): #00FF00"..formatMoney(totalSueldosFacciones).." pesos",
                player,
                255,255,255,
                true
            )
        end

        -- =====================================================
        -- ALQUILERES
        -- =====================================================

        for _, v7 in ipairs(exports.interiors:getInteriorsTipo(player, 3)) do

            outputChatBox(
                "-Alquiler de "..tostring(v7.interiorName)..": #FF0000"..tostring(v7.interiorPrice).." pesos",
                player,
                255,255,255,
                true
            )

            quitarDinero(player, v7.interiorPrice)

            g = g - v7.interiorPrice
        end

        -- =====================================================
        -- IMPUESTOS CADA 24 HORAS
        -- =====================================================

        if cobrarImpuestos then

            outputChatBox(
                "#00BFFF[DIAN] Cobro de impuestos automático realizado.",
                player,
                255,255,255,
                true
            )

            -- Multiplicador DIAN según VIP (colocar-vip): 0.70 si es VIP (30% descuento), 1 si no.
            local vipTaxMult = getVipTaxMultiplier(player)
            if vipTaxMult < 1 then
                outputChatBox(
                    "#FFD700[VIP] Tienes descuento del "..tostring(math.floor(VIP_COLOCADO_TAX_DISCOUNT * 100)).."% en los impuestos DIAN.",
                    player,
                    255,255,255,
                    true
                )
            end

            -------------------------------------------------
            -- IMPUESTO BANCO
            -------------------------------------------------

            local bancoData = exports.sql:query_assoc_single(
                "SELECT banco FROM characters WHERE characterID = " .. tostring(characterID)
            )

            if bancoData and bancoData.banco then

                local banco = tonumber(bancoData.banco)

                if banco > 1 then

                    local impuestoBanco = math.floor(banco * BANK_TAX_RATE * vipTaxMult)
                    local nuevoBanco = banco - impuestoBanco

                    exports.sql:query_free(
                        "UPDATE characters SET banco = "..nuevoBanco.." WHERE characterID = "..characterID
                    )

                    outputChatBox(
                        "-#0046ff Impuesto DIAN (" .. tostring(BANK_TAX_RATE * 100) .. "%): #FF0000" .. formatMoney(impuestoBanco) .. " pesos.",
                        player,
                        255,255,255,
                        true
                    )

                    g = g - impuestoBanco
                end
            end

            -------------------------------------------------
            -- IMPUESTO CAJAS FUERTES
            -------------------------------------------------

            local totalCajas = getElementData(player, "cajaTotalDinero") or 0

            if totalCajas > 0 then

                local impuestoCajas = math.floor(totalCajas * 0.0012 * vipTaxMult)

                if impuestoCajas > 0 then

                    if quitarDinero(player, impuestoCajas) then

                        setElementData(
                            player,
                            "cajaTotalDinero",
                            math.max(0, totalCajas - impuestoCajas)
                        )

                        outputChatBox(
                            "- Impuesto cajas fuertes (0.12%): #FF0000"..formatMoney(impuestoCajas).." pesos",
                            player,
                            255,255,255,
                            true
                        )

                        g = g - impuestoCajas
                    else
                        outputChatBox(
                            "#FF0000No tienes dinero suficiente para pagar el impuesto de tus cajas.",
                            player,
                            255,255,255,
                            true
                        )
                    end
                end
            end

            -------------------------------------------------
            -- IMPUESTOS VEHÍCULOS
            -------------------------------------------------

            local impuestos = 0

            if esVIP then

                outputChatBox(
                    "#FFD700[VIP] Eres VIP: no se te cobran impuestos vehiculares ni embargo.",
                    player,
                    255,255,255,
                    true
                )

            else

                local sql = exports.sql:query_assoc(
                    "SELECT vehicleID, model FROM vehicles WHERE characterID = " .. tostring(characterID)
                )

                local cantidadVehiculos = #sql

                local vehiculosConPrestamo = {}
                if cantidadVehiculos > 0 then
                    local ids = {}
                    for _, v in ipairs(sql) do
                        ids[#ids + 1] = tostring(tonumber(v.vehicleID))
                    end
                    local prestamosVeh = exports.sql:query_assoc(
                        "SELECT objetoID FROM prestamos WHERE pagado < cantidad AND tipo = 1 AND objetoID IN (" .. table.concat(ids, ",") .. ")"
                    )
                    for _, p in ipairs(prestamosVeh or {}) do
                        vehiculosConPrestamo[tonumber(p.objetoID)] = true
                    end
                end

                for _, v in ipairs(sql) do

                    local model = tonumber(v.model)
                    local price = getPrecioVehicle(model) or 0

                    local sqlPrestamo = vehiculosConPrestamo[tonumber(v.vehicleID)]

                    if price > 0 and not sqlPrestamo then

                        local taxRate = 0.0010

                        if price > 125274000 then
                            taxRate = 0.0010
                        elseif price > 55679000 then
                            taxRate = 0.008
                        end

                        taxRate = taxRate / 2

                        local multiplicador = 1

                        if cantidadVehiculos >= 4 then
                            multiplicador = 1.15
                        elseif cantidadVehiculos == 3 then
                            multiplicador = 1.10
                        elseif cantidadVehiculos == 2 then
                            multiplicador = 1.05
                        end

                        local taxVeh = math.floor(
                            price * taxRate * multiplicador * VEHICLE_TAX_GLOBAL_MULTIPLIER * vipTaxMult
                        )

                        impuestos = impuestos + taxVeh
                    end
                end

                if impuestos > 0 then

                    outputChatBox(
                        "- Vehículos registrados: #00FF00"..cantidadVehiculos,
                        player,
                        255,255,255,
                        true
                    )

                    outputChatBox(
                        "- Total impuestos vehículos: #FF0000"..formatMoney(impuestos).." pesos",
                        player,
                        255,255,255,
                        true
                    )

                    if quitarDinero(player, impuestos) then

                        g = g - impuestos

                        exports.sql:query_free(
                            "UPDATE characters SET embargo = 0 WHERE characterID = "..characterID
                        )

                    else

                        outputChatBox(
                            "#FF0000 AVISO DE LA DIAN",
                            player,
                            255,255,255,
                            true
                        )

                        outputChatBox(
                            "#FFFFFFNo tienes dinero suficiente ni en mano ni en el banco para pagar los impuestos vehiculares.",
                            player,
                            255,255,255,
                            true
                        )

                        outputChatBox(
                            "#FF9900Tienes #FFFFFF24 HORAS#FF9900 para consignar dinero en tu cuenta.",
                            player,
                            255,255,255,
                            true
                        )

                        outputChatBox(
                            "#FF0000De no hacerlo, TODOS tus vehículos serán #FFFFFFEMBARGADOS#FF0000 sin devolución.",
                            player,
                            255,255,255,
                            true
                        )

                        exports.sql:query_free(
                            "UPDATE characters SET embargo = 1 WHERE characterID = "..characterID
                        )
                    end
                end
            end

            -------------------------------------------------
            -- IMPUESTOS INTERIORES
            -------------------------------------------------

            local interiorsRow = exports.sql:query_assoc_single(
                "SELECT COUNT(*) AS cnt FROM interiors WHERE characterID = " .. characterID
            )

            local numInteriors = tonumber(interiorsRow and interiorsRow.cnt) or 0

            local totalInteriorsValue = numInteriors * (FIXED_INTERIOR_PRICE or 0)

            if numInteriors > 0 and totalInteriorsValue > 0 then

                local taxRate = 0.01

                if totalInteriorsValue > 125274000 then
                    taxRate = 0.014
                elseif totalInteriorsValue > 55679000 then
                    taxRate = 0.010
                end

                local multiplicador = 1

                if numInteriors >= 4 then
                    multiplicador = 1.15
                elseif numInteriors == 3 then
                    multiplicador = 1.10
                elseif numInteriors == 2 then
                    multiplicador = 1.05
                end

                local taxProp = math.floor(
                    totalInteriorsValue * taxRate * multiplicador * vipTaxMult
                )

                if taxProp > 0 then

                    if quitarDinero(player, taxProp) then

                        g = g - taxProp

                        exports.sql:query_free(
                            "UPDATE characters SET embargo = 0 WHERE characterID = "..characterID
                        )

                        outputChatBox(
                            "- Descontado por #00FF00"..tostring(numInteriors).." #FFFFFFinteriores: #FF0000"..formatMoney(taxProp).." pesos",
                            player,
                            255,255,255,
                            true
                        )

                    else

                        outputChatBox(
                            "#FF0000 AVISO DE IMPUESTOS PROPIEDADES",
                            player,
                            255,255,255,
                            true
                        )

                        outputChatBox(
                            "#FFFFFFNo tienes dinero suficiente para pagar los impuestos de tus propiedades.",
                            player,
                            255,255,255,
                            true
                        )

                        outputChatBox(
                            "#FF9900Tienes #FFFFFF24 HORAS#FF9900 para consignar dinero en tu cuenta.",
                            player,
                            255,255,255,
                            true
                        )

                        outputChatBox(
                            "#FF0000De no hacerlo, TODAS tus propiedades serán #FFFFFFEMBARGADAS#FF0000 sin devolución.",
                            player,
                            255,255,255,
                            true
                        )

                        exports.sql:query_free(
                            "UPDATE characters SET embargo = 1 WHERE characterID = "..characterID
                        )
                    end
                end
            end

            -------------------------------------------------
            -- GUARDAR ÚLTIMO COBRO
            -------------------------------------------------

            exports.sql:query_free(
                "UPDATE characters SET ultimo_impuesto = "..currentTime.." WHERE characterID = "..characterID
            )

        end
        --- Sin mensaje cada hora: los impuestos no corren este ciclo; sueldo y demás sí.

        -- =====================================================
        -- MULTAS
        -- =====================================================

        local multas = exports.sql:query_assoc(
            "SELECT ind, cantidad, pagado FROM multas WHERE estado = 1 AND characterID = " .. characterID
        )

        for _, v5 in ipairs(multas) do
            pagarMulta(player, tonumber(v5.ind), tonumber(v5.cantidad - v5.pagado))
        end

        -- =====================================================
        -- PRÉSTAMOS
        -- =====================================================

        for _, v6 in ipairs(
            exports.sql:query_assoc(
                "SELECT * FROM prestamos WHERE cantidad > pagado AND characterID = " .. characterID
            )
        ) do

            if quitarDinero(player, v6.cuota) then

                exports.sql:query_free(
                    "UPDATE prestamos SET pagado = "..tonumber(v6.pagado+v6.cuota).." WHERE prestamoID = "..v6.prestamoID
                )

                outputChatBox(
                    "-Préstamo "..tostring(v6.prestamoID)..": #FF0000"..formatMoney(v6.cuota).." pesos",
                    player,
                    255,255,255,
                    true
                )

                g = g - v6.cuota

            else
                outputChatBox(
                    "No se ha podido pagar la cuota de tu préstamo "..tostring(v6.prestamoID)..".",
                    player,
                    255,0,0
                )
            end
        end

        -- =====================================================
        -- LOTERÍA
        -- =====================================================

        local sqlloto = taxData

        if sqlloto and sqlloto.loteria and sqlloto.loteria >= 1 then

            if bganador == sqlloto.loteria then

                outputChatBox(
                    "-Lotería Nº "..tostring(sqlloto.loteria).." (ganador): #00FF00$"..tostring(LOTERIA_PREMIO_GANADOR).." pesos",
                    player,
                    255,255,255,
                    true
                )

                darDinero(player, LOTERIA_PREMIO_GANADOR)

                g = g + LOTERIA_PREMIO_GANADOR

            else

                outputChatBox(
                    "-Lotería Nº "..tostring(sqlloto.loteria).." (perdedor): #FF00000 pesos",
                    player,
                    255,255,255,
                    true
                )
            end
        end

        exports.sql:query_free(
            "UPDATE characters SET loteria = 0 WHERE characterID = " .. characterID
        )

        -- =====================================================
        -- RESULTADO FINAL
        -- =====================================================

        if g > 0 then
            outputChatBox(
                "Con esta paga has ganado "..tostring(math.abs(g)).." pesos.",
                player,
                0,255,0
            )
        else
            outputChatBox(
                "Con esta paga has perdido "..tostring(math.abs(g)).." pesos.",
                player,
                255,0,0
            )
        end

        local inv = getResourceFromName("crp_inventory")
        if inv and getResourceState(inv) == "running" then
            local money = formatMoney(math.abs(g))
            local body
            if g >= 0 then
                body = "En este último impuesto has tenido un saldo a favor de " .. money .. " COP."
            else
                body = "En este último impuesto has tenido un saldo en contra de -" .. money .. " COP."
            end
            triggerClientEvent(player, "crp_inventory:notice", player, "PAYDAY", body)
        end
    end
end

function tiempoRestante(player)
    local minutos = getElementData(player, "tpd") or 1
    outputChatBox("Te faltan "..tostring(60-minutos).." minutos para recibir el PayDay.", player, 0, 255, 0)
end
addCommandHandler("payday", tiempoRestante)



function pagarMulta(player, mid, v)
    if paydayPrueba == true then return end
    if player and mid and v and v > 0 then
        local v5 = exports.sql:query_assoc_single("SELECT * FROM multas WHERE estado = 1 AND cantidad > pagado AND ind = " .. mid)
        if getPlayerMoney(player) >= v then    
            if exports.players:takeMoney(player, tonumber(v)) then
                g = g - v
                exports.sql:query_free("UPDATE multas SET pagado = "..v5.pagado+v.." WHERE ind = " .. v5.ind)
                outputChatBox("-Multa ID "..v5.ind..": #FF0000"..tostring(v).." pesos", player, 255, 255, 255, true)
            end
        end
    end
end

function darDinero(player, cantidad)
    if paydayPrueba == true then return end
    return exports.players:giveMoney(player, tonumber(cantidad))
end

function quitarDinero(player, cantidad)
    if paydayPrueba == true then return end
    if exports.players:takeMoney(player, tonumber(cantidad)) then 
        -- Sumar el dinero descontado a la facción 5
        exports.factions:giveFactionPresupuesto(5, tonumber(cantidad))
        return true 
    else
        local v = exports.sql:query_assoc_single("SELECT banco FROM characters WHERE characterID = "..exports.players:getCharacterID(player))
        if v and v.banco and cantidad <= v.banco then
            exports.sql:query_free("UPDATE characters SET banco = "..(v.banco-cantidad).." WHERE characterID = "..exports.players:getCharacterID(player))
            -- Sumar el dinero descontado a la facción 5
            exports.factions:giveFactionPresupuesto(5, tonumber(cantidad))
            return true
        end
    end
    return false
end

function setVIP(player, cmd, targetID)
    if not exports.players:isPlayerStaff(player) then
        outputChatBox("No tienes permisos para usar este comando.", player, 255, 0, 0)
        return
    end

    if not targetID then
        outputChatBox("Uso: /setvip [ID del jugador]", player, 255, 255, 255)
        return
    end

    targetID = tonumber(targetID)
    if not targetID then
        outputChatBox("ID inválido.", player, 255, 0, 0)
        return
    end

    local target = exports.players:getPlayerFromID(targetID)
    if not target then
        outputChatBox("Jugador no encontrado.", player, 255, 0, 0)
        return
    end

    local characterID = exports.players:getCharacterID(target)
    if not characterID then
        outputChatBox("Error: no se pudo obtener el personaje del jugador.", player, 255, 0, 0)
        return
    end

    exports.sql:query_free("UPDATE characters SET vip = 1 WHERE characterID = "..characterID)
    outputChatBox("¡VIP activado para "..getPlayerName(target).."!", player, 0, 255, 0)
    outputChatBox("¡Eres VIP! Disfruta de tus beneficios.", target, 255, 215, 0)
end
addCommandHandler("setvip", setVIP)


function formatMoney(amount)
    local left, num, right = string.match(tostring(math.floor(amount)), '^([^%d]*%d)(%d*)(.-)$')
    return left .. (num:reverse():gsub('(%d%d%d)', '%1.'):reverse()) .. right
end

local function isDeveloper(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then
        return false
    end
    local grp = aclGetGroup("Desarrollador")
    return grp and isObjectInACLGroup("user." .. getAccountName(acc), grp) or false
end

local function forzarPayday(player, _, id)
    if not isDeveloper(player) then
        outputChatBox("No tienes permisos para usar este comando.", player, 255, 0, 0)
        return
    end
    local targetID = tonumber(id)
    if not targetID then
        outputChatBox("Uso: /forzarpayday [ID del jugador]", player, 255, 255, 255)
        return
    end
    local target = nil
    for _, other in ipairs(getElementsByType("player")) do
        if tonumber(getElementData(other, "playerid")) == targetID then
            target = other
            break
        end
    end
    if not target or not exports.players:isLoggedIn(target) then
        outputChatBox("Jugador no encontrado.", player, 255, 0, 0)
        return
    end
    darPayday(target, true)
    outputChatBox("Payday ejecutado para " .. getPlayerName(target):gsub("_", " ") .. ".", player, 0, 255, 0)
end
addCommandHandler("forzarpayday", forzarPayday)