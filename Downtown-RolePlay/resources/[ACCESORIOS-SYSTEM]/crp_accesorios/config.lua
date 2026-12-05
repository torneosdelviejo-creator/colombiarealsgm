--[[
  Accesorios sincronizados por jugador usando custom object IDs pedidos con engineRequestModel("object").
  Cada variante recibe su propio model ID virtual; el servidor crea el objeto con ese ID y lo adjunta al jugador.

  IMPORTANTE:
  - Cliente y servidor deben pedir los modelos en el MISMO orden exacto.
  - Por eso variantOrder es obligatorio y debe contener todas las claves de variants.
]]

ConfigAccesorios = {
    --- Misma línea visual que crp_barber / crp_clotheshop (AccShopBUI.colors en cliente).
    Menu_Color = {
        Background = {11, 11, 13, 230},
        Primary = {255, 26, 26, 255},
        Secondary = {184, 189, 199, 255},
        Value_Box = {30, 33, 40, 255},
        Icon_Border = {43, 47, 56, 230},
        Hair_Text = {255, 255, 255, 255},
    },

    variantOrder = {
        "adminchaleco",
        "gorramerch",
        "coach1",
        "coach2",
        "ownerschaleco",
        "cadena_bandido",
        "cadena_reals",
        "cadena_cartier",
        "cadena_tuju",
        "cadena_lil",
        "cadena_samu",
        "cadena_trululu",
        "cadena_2",
        "chaleco",
        "bufanda_camuflado",
        "bufanda_terciada",
        "chapeu",
        "chapeu1",
        "javivi_mascara",
        "versace",
        "mascara1",
        "GorraPlana",
        "GorraPlana2",
        "GorraPlana3",
        "GorraPlana4",
        "sombrero",
        "sombrero_vueltiao",
        "gorro",
        "gorroazul",
        "gorronegro",
        "gorra",
        "copa_mundial",
        "pelota_mundial",
        "sombrero_fedecol",
        "walkie_radio",
        "desfibrilador",
        "tensiometro",
        "termometro",
        "patek_1",
        "ap_1",
        "rm_1",
        "aretas",
        "aretas_w",
        "anillo",
        "cubana_manilla",
    },

    -- Solo comandos generales; las variantes con shop=true no se equipan por chat (solo tienda).
    chatCommands = { "accesorio", "acc" },

    commandVariantAliases = {
        chalecoadmin = "adminchaleco",
        adminchaleco = "adminchaleco",
        chalecoowners = "ownerschaleco",
        ownerschaleco = "ownerschaleco",
        cadena_reals = "cadena_reals",
        mascara1 = "mascara1",
        GorraPlana = "GorraPlana",
        GorraPlana2 = "GorraPlana2",
        GorraPlana3 = "GorraPlana3",
        GorraPlana4 = "GorraPlana4",
        sombrero = "sombrero",
        sombrero_vueltiao = "sombrero_vueltiao",
        gorro = "gorro",
        gorra = "gorra",
        mascara1 = "mascara1",
        gorroazul = "gorroazul",
        gorronegro = "gorronegro",
        copa = "copa_mundial",
        pelota = "pelota_mundial",
        copa_mundial = "copa_mundial",
        pelota_mundial = "pelota_mundial",
        sombrero_fedecol = "sombrero_fedecol",
        fedecol = "sombrero_fedecol",
        walkie_radio = "walkie_radio",
        desfibrilador = "desfibrilador",
        desfibilador = "desfibrilador",
        desfi = "desfibrilador",
        tensiometro = "tensiometro",
        tension = "tensiometro",
        termometro = "termometro",
        patek_1 = "patek_1",
        ap_1 = "ap_1",
        rm_1 = "rm_1",
        aretas = "aretas",
        aretes = "aretas",
        aretas_w = "aretas_w",
        anillo = "anillo",
        anillos = "anillo",
        cubana_manilla = "cubana_manilla",
        manilla = "cubana_manilla",
        manillacubana = "cubana_manilla",
    },

    -- Tienda (mismo estilo de interacción que la barbería de prueba).
    Shop = {
        InteractionKey = "E",
        DefaultPrice = 500,
        --- Vista previa en tienda (distancia horizontal y altura de cámara).
        CameraDistance = 3.2,
        CameraHeight = 0.75,
        CameraLookBone = 3,
        Locations = {
            {
                catalog = "accessories",
                x = 989.884765625,
                y = -1610.8935546875,
                z = 14.0390625,
                radius = 2.5,
                dimension = 0,
                interior = 0,
                color = { 0, 0, 0, 0 },
            },
            -- Joyería Reals: escaparate 3D (sin venta / sin equipar)
            {
                catalog = "jewelry",
                mode = "showcase",
                x = 455.447265625,
                y = -1494.353515625,
                z = 20.65468788147,
                radius = 2.6,
                dimension = 0,
                interior = 0,
                color = { 0, 0, 0, 0 },
                label = "Joyería",
                WorldMarkers = {
                    Enabled = true,
                    Label = "Joyería",
                    labelColor = { 248, 240, 220, 245 },
                    labelScale = 1.08,
                    auraRGB = { 212, 175, 106 },
                    maxDrawDist = 40,
                    floorAuraDist = 28,
                    zOffset = 1.35,
                    bounce = 0.14,
                    showFloorAura = true,
                },
            },
            {
                catalog = "jewelry",
                mode = "showcase",
                x = 455.349609375,
                y = -1501.23828125,
                z = 20.65468788147,
                radius = 2.4,
                dimension = 0,
                interior = 0,
                color = { 0, 0, 0, 0 },
                label = "Joyería",
                WorldMarkers = {
                    Enabled = true,
                    Label = "Joyería",
                    labelColor = { 248, 240, 220, 245 },
                    labelScale = 1.08,
                    auraRGB = { 212, 175, 106 },
                    maxDrawDist = 40,
                    floorAuraDist = 28,
                    zOffset = 1.35,
                    bounce = 0.14,
                    showFloorAura = true,
                },
            },
        },

        --- Pedestal / vitrina: aquí aparece la joya al hacer clic (cerca).
        JewelryShowcase = {
            x = 441.2333984375,
            y = -1479.7421875,
            z = 21.094526290894,
            rx = 0,
            ry = 0,
            rz = 182.71355358445,
            --- Cámara a la altura de la pieza (no picada al suelo).
            camDist = 0.85,
            camHeight = 0.05,
            lookZ = 0.02,
            --- 0 = de frente a la rotación rz del objeto.
            camYaw = 0,
            fov = 34,
            zoom = 1.0,
            zoomMin = 0.55,
            zoomMax = 1.9,
            spin = true,
            spinSpeed = 28,
            objectScale = 1.0,
        },

        --- Punto de prueba al abrir Accesorios. La cámara queda de frente; la rueda aleja.
        previewStand = {
            x = 989.8955078125,
            y = -1610.9921875,
            z = 14.0390625,
            rz = 46.684356689453,
            --- Gira al personaje 45° hacia su izquierda. La cámara no se mueve.
            pedYaw = -80,
            dist = 2.35,
            height = 0.62,
            lookZ = 0.5,
            fov = 50,
            zoom = 2.6,
            zoomMin = 0.7,
            zoomMax = 2.6,
        },

        --- Marcador visual en mundo (`dx_world_markers`): solo texto + aura, sin PNG.
        WorldMarkers = {
            Enabled = true,
            Label = "Accesorios",
            labelColor = { 255, 255, 255, 245 },
            labelScale = 1.05,
            auraRGB = { 220, 20, 20 },
            maxDrawDist = 38,
            floorAuraDist = 26,
            zOffset = 1.35,
            bounce = 0.18,
            showFloorAura = true,
        },
        --- Tema joyería: carbón + champagne (moderno, sin rojo genérico).
        JewelryTheme = {
            panel = { 11, 11, 13 },
            card = { 20, 19, 17 },
            cardHover = { 32, 30, 26 },
            accent = { 212, 175, 106 },
            accentHover = { 232, 198, 130 },
            text = { 248, 246, 242 },
            textDim = { 168, 162, 148 },
            muted = { 140, 136, 128 },
            border = { 212, 175, 106 },
            shadow = { 0, 0, 0 },
        },
        Text_Jewelry = {
            panel_title = "JOYERÍA",
            value_symbol = "$",
            hint_marker_c_core = "E     Ver joyería",
            hint_bind_bar = "[%s] Joyería · ver de cerca",
            notify_buy = "Has comprado la pieza de joyería.",
            notify_remove = "Te has quitado la joya.",
            notify_money = "No tienes suficiente dinero.",
            world_marker_label = "Joyería",
            showcase_subtitle = "Clic en una pieza para verla de cerca",
            showcase_item_hint = "clic para ver en vitrina",
            showcase_item_active = "en vitrina · A/D girar · rueda zoom",
        },
        PlayerMoney = {
            getMoney = function(player)
                local inv = exports.crp_inventory
                if inv then
                    if inv.getItem then
                        local ok, val = pcall(function()
                            return inv:getItem(player, "dinheiro")
                        end)
                        if ok then
                            return tonumber(val) or 0
                        end
                    end
                    if inv.getPlayerMoney then
                        local ok, val = pcall(function()
                            return inv:getPlayerMoney(player)
                        end)
                        if ok then
                            return tonumber(val) or 0
                        end
                    end
                end
                return tonumber(getPlayerMoney(player)) or 0
            end,
            takeMoney = function(player, price)
                price = tonumber(price) or 0
                if price <= 0 then
                    return true
                end
                local inv = exports.crp_inventory
                if inv then
                    if inv.takeItem then
                        local ok = pcall(function()
                            inv:takeItem(player, "dinheiro", price)
                        end)
                        if ok then
                            return true
                        end
                    end
                    if inv.takePlayerMoney then
                        local ok, res = pcall(function()
                            return inv:takePlayerMoney(player, price)
                        end)
                        if ok then
                            -- takePlayerMoney en algunos scripts puede no retornar bool.
                            if res == false then
                                return false
                            end
                            return true
                        end
                    end
                end
                return not not takePlayerMoney(player, price)
            end,
        },

        theme = {
            panel = { 14, 14, 17 },
            card = { 20, 20, 24 },
            cardHover = { 30, 30, 35 },
            accent = { 220, 20, 20 },
            accentHover = { 235, 32, 28 },
            text = { 245, 245, 248 },
            textDim = { 150, 150, 156 },
            muted = { 150, 150, 156 },
            border = { 255, 255, 255 },
            shadow = { 0, 0, 0 },
        },
    },

    Text_Shop = {
        panel_title = "ACCESORIOS",
        value_symbol = "$",
        hint_marker_c_core = "E     Abrir tienda de accesorios",
        --- Texto de la barra animada (mismo patrón que crp_barber / crp_clotheshop); %s = tecla.
        hint_bind_bar = "[%s] Tienda de accesorios",
        notify_buy = "Has comprado el accesorio.",
        notify_remove = "Te has quitado el accesorio.",
        notify_money = "No tienes suficiente dinero.",
        notify_skin_restricted = "Este accesorio no esta disponible para tu skin actual.",
        --- Respaldo si `Shop.WorldMarkers.Label` no se define.
        world_marker_label = "Accesorios",
    },

    -- Exclusiones: gorra/casco quita máscara y viceversa; casco ↔ slot head.
    AccessoryRules = {
        maskVariant = "javivi_mascara",
        maskSlot = "face",
        headWearClearsMask = { "gorramerch", "chapeu", "chapeu1", "gorra_cabello", "coronilla" },
        headSlotClearsFace = true,
        faceSlotClearsHead = true,
        helmetSlot = "casco",
        helmetClearsSlots = { "head" },
        headSlotClearsHelmet = true,
        -- Gorras que se guardan al poner bandana (ítem 24) y se restauran al quitársela
        bandanaGorraVariants = { "GorraPlana", "GorraPlana2", "GorraPlana3", "GorraPlana4", "sombrero_vueltiao", "gorro", "gorroazul", "gorronegro", "gorra", "mascara_1" },
    },

    requestModelBeforeReplace = true,
    restreamWorldAfterReplace = false,

    defaultAttach = {
        bone = 5,
        x = 0.0,
        y = 0.0,
        z = 0.0,
        rx = 0.0,
        ry = 0.0,
        rz = 0.0,
    },

    variants = {
        adminchaleco = {
            label = "Admin Chaleco",
            txd = "assets/txd/ADMINCHALECO.txd",
            dff = "assets/dff/ADMINCHALECO.dff",
            shop = false,
            slot = "torso",
            replaceModelAlpha = false,
            attach = { bone = 3, x = 0.000, y = 0.050, z = -0.188, rx = -90.0, ry = -90.0, rz = 0.0 },
        },
        ownerschaleco = {
            label = "Owners Chaleco",
            txd = "assets/txd/OWNERSCHALECO.txd",
            dff = "assets/dff/OWNERSCHALECO.dff",
            shop = false,
            slot = "torso",
            replaceModelAlpha = false,
            attach = { bone = 3, x = 0.000, y = 0.050, z = -0.188, rx = -90.0, ry = -90.0, rz = 0.0 },
        },
        gorramerch = {
            label = "Gorra Merch",
            txd = "assets/txd/gorraMerchNegra.txd",
            dff = "assets/dff/gorraMerchNegra.dff",
            icon = "assets/icons/gorraMerchNegra.png",
            price = 900000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.050, y = 0.01, z = -0.560, rx = -86.0, ry = -180.0, rz = 3.0 },
        },
        coach1 = {
            label = "Gorra Coach Negra",
            txd = "assets/txd/coach1.txd",
            dff = "assets/dff/coach1.dff",
            icon = "assets/icons/gorraMerchNegra.png",
            price = 5000000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.006, y = 0.003, z = 0.07, rx = 0.0, ry = 0.1, rz = 0.0 },
        },
        coach2 = {
            label = "Gorra Coach Beige",
            txd = "assets/txd/coach2.txd",
            dff = "assets/dff/coach2.dff",
            icon = "assets/icons/gorraMerchNegra.png",
            price = 5000000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.006, y = 0.003, z = 0.07, rx = 0.0, ry = 0.1, rz = 0.0 },
        },
        chapeu = {
            label = "Chapeu",
            txd = "assets/txd/chapeu.txd",
            dff = "assets/dff/chapeu.dff",
            icon = "assets/icons/chapeu.png",
            price = 750000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = 0.0, y = 0.008, z = 0.065, rx = 0.0, ry = 0.0, rz = 0.0 },
        },
        chapeu1 = {
            label = "Chapeu 1",
            txd = "assets/txd/chapeu1.txd",
            dff = "assets/dff/chapeu1.dff",
            icon = "assets/icons/chapeu1.png",
            price = 750000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.003, y = 0.0139, z = 0.05, rx = 0.0, ry = 0.0, rz = 0.0 },
        },
        GorraPlana = {
            label = "GorraPlana",
            txd = "assets/txd/gorra_plana.txd",
            dff = "assets/dff/GorraPlana.dff",
            icon = "assets/icons/GorraPlana.png",
            price = 800000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.060, y = -0.10, z = -0.578, rx = 274.0, ry = -170.0, rz = -2.0 },
        },
        GorraPlana2 = {
            label = "GorraPlana2",
            txd = "assets/txd/gorra_plana2.txd",
            dff = "assets/dff/GorraPlana2.dff",
            icon = "assets/icons/GorraPlana.png",
            price = 800000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.060, y = -0.10, z = -0.578, rx = 274.0, ry = -170.0, rz = -2.0 },
        },
        GorraPlana3 = {
            label = "GorraPlana3",
            txd = "assets/txd/gorra_plana3.txd",
            dff = "assets/dff/GorraPlana3.dff",
            icon = "assets/icons/GorraPlana.png",
            price = 800000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.060, y = -0.10, z = -0.578, rx = 274.0, ry = -170.0, rz = -2.0 },
         },
        GorraPlana4 = {
            label = "GorraPlana4",
            txd = "assets/txd/gorra_plana4.txd",
            dff = "assets/dff/GorraPlana4.dff",
            icon = "assets/icons/GorraPlana.png",
            price = 800000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.060, y = -0.10, z = -0.578, rx = 274.0, ry = -170.0, rz = -2.0 },
         },
        sombrero = {
            label = "sombrero",
            txd = "assets/txd/sombrero.txd",
            dff = "assets/dff/sombrero.dff",
            icon = "assets/icons/sombrero.png",
            price = 1500000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = 0.0, y = 0.03, z = 0.15, rx = 0.0, ry = 0.0, rz = 0.0 },      
        },
        sombrero_vueltiao = {
            label = "Sombrero vueltiao",
            txd = "assets/txd/sombrero_vueltiao.txd",
            dff = "assets/dff/sombrero_vueltiao.dff",
            price = 1000000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            objectScale = 1.05,
            attach = { bone = 1, x = 0.010, y = -0.057, z = -0.60, rx = 0.0, ry = 0.0, rz = 0.0 },
        },
        gorro = {
            label = "Gorro",
            txd = "assets/txd/gorro.txd",
            dff = "assets/dff/gorro.dff",
            icon = "assets/icons/gorro.png",
            price = 550000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.0, y = -0.045, z = -0.58, rx = 0.0, ry = 0.0, rz = 0.0 },       
        },
        gorroazul = {
            label = "Gorro Azul flores",
            txd = "assets/txd/gorroazul.txd",
            dff = "assets/dff/gorroazul.dff",
            icon = "assets/icons/gorroazul.png",
            price = 600000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.01, y = 0.01, z = -0.58, rx = 90.0, ry = -0.0, rz = 180.0 },       
        },
        gorronegro = {
            label = "Gorro Negro flores",
            txd = "assets/txd/gorronegro.txd",
            dff = "assets/dff/gorronegro.dff",
            icon = "assets/icons/gorronegro.png",
            price = 600000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.01, y = 0.01, z = -0.58, rx = 90.0, ry = -0.0, rz = 180.0 },    
        },
        gorra = {
            label = "gorra",
            txd = "assets/txd/gorra.txd",
            dff = "assets/dff/gorra.dff",
            icon = "assets/icons/gorra.png",
            price = 500000,
            shop = true,
            slot = "head",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.005, y = 0.0, z = 0.053, rx = -0.05, ry = -0.05, rz = 0.0 },       
        },
        cadena_bandido = {
            label = "Cadena bandido",
            txd = "assets/txd/cadena_bandido.txd",
            dff = "assets/dff/cadena_bandido.dff",
            icon = "assets/icons/cadena_bandido.png",
            price = 1500000,
            shop = true,
            slot = "neck",
            replaceModelAlpha = false,
            attach = { bone = 2, x = 0.000, y = 0.150, z = -0.44, rx = 90.0, ry = 15.0, rz = -180.0 },
        },
        cadena_reals = {
            label = "Cadena Reals",
            txd = "assets/txd/cadena_reals.txd",
            dff = "assets/dff/cadena_reals.dff",
            price = 2000000,
            shop = true,
            slot = "neck",
            replaceModelAlpha = false,
            attach = { bone = 2, x = 0.005, y = 0.195, z = -0.41, rx = 89.0, ry = 22.0, rz = -175.0 },
        },
        cadena_lil = {
            label = "Cadena Lil Wave",
            txd = "assets/txd/cadena_lil.txd",
            dff = "assets/dff/cadena_lil.dff",
            shop = false,
            commandOnly = "cadena_lil_wave",
            slot = "neck",
            replaceModelAlpha = false,
            attach = { bone = 2, x = 0.000, y = 0.185, z = -0.42, rx = 90.0, ry = 20.0, rz = -178.0 },
        },
        cadena_samu = {
            label = "Cadena Pxpi Samue",
            txd = "assets/txd/PXPISAMU.txd",
            dff = "assets/dff/PXPISAMU.dff",
            shop = false,
            persist = true,
            slot = "neck",
            parentModel = 1337,
            replaceModelAlpha = false,
            attach = { bone = 2, x = 0.0, y = 0.13, z = 0.02, rx = -90, ry = -105, rz = 0.0 },
        },
        cadena_cartier = {
            label = "Cadena Cartier",
            txd = "assets/txd/cadena_cartier.txd",
            dff = "assets/dff/cadena_cartier.dff",
            shop = false,
            persist = true,
            slot = "neck",
            parentModel = 1337,
            replaceModelAlpha = false,
            objectScale = 0.1,
            attach = { bone = 2, x = -0.035, y = 0.21, z = -0.10, rx = 95.0, ry = 25.0, rz = -175.0 },
        },
        cadena_tuju = {
            label = "Cadena tuju",
            txd = "assets/txd/cadena_tuju.txd",
            dff = "assets/dff/cadena_tuju.dff",
            shop = false,
            persist = true,
            slot = "neck",
            parentModel = 1337,
            replaceModelAlpha = false,
            objectScale = 0.1,
            attach = { bone = 2, x = 0.0, y = 0.0, z = 0.0, rx = 0.0, ry = 0.0, rz = 0.0 },
        },
        cadena_2 = {
            label = "Cadena Jose MG",
            txd = "assets/txd/cadena_2.txd",
            dff = "assets/dff/cadena_2.dff",
            shop = false,
            persist = true,
            slot = "neck",
            parentModel = 1337,
            replaceModelAlpha = false,
            objectScale = 0.5,
            attach = { bone = 2, x = 0.0, y = 0.0, z = 0.0, rx = 0.0, ry = 0.0, rz = 0.0 },
        },
        cadena_trululu = {
            label = "Cadena Trululu",
            txd = "assets/txd/chain_trululu.txd",
            dff = "assets/dff/chain_trululu.dff",
            shop = false,
            persist = true,
            slot = "neck",
            parentModel = 1337,
            replaceModelAlpha = false,
            attach = { bone = 2, x = 0.0, y = 0.13, z = 0.02, rx = -90, ry = -105, rz = 0.0 },
        },
        chaleco = {
            label = "Chaleco",
            txd = "assets/txd/chaleco.txd",
            dff = "assets/dff/chaleco.dff",
            icon = "assets/icons/chaleco.png",
            price = 1200,
            shop = true,
            slot = "torso",
            replaceModelAlpha = false,
            attach = { bone = 3, x = 0.000, y = 0.050, z = -0.180, rx = -90.0, ry = -180.0, rz = 0.0 },
        },
        
        bufanda_camuflado = {
            label = "Bufanda Camuflado",
            txd = "assets/txd/bufanda.txd",
            dff = "assets/dff/bufanda.dff",
            price = 10000000,
            shop = true,
            slot = "neck",
            replaceModelAlpha = false,
            attach = { bone = 3, x = -0.01, y = 0.11, z = 0.28, rx = 90.0, ry = 5.0, rz = 0.0 },
        },
        bufanda_terciada = {
            label = "Bufanda Terciada",
            txd = "assets/txd/bufanda_terciada.txd",
            dff = "assets/dff/bufanda_terciada.dff",
            price = 10000000,
            shop = true,
            slot = "neck",
            replaceModelAlpha = false,
            attach = { bone = 3, x = -0.01, y = 0.12, z = 0.08, rx = 90.0, ry = 5.0, rz = 0.0 },
        },
        javivi_mascara = {
            label = "Máscara Javivi",
            txd = "assets/txd/javivi_mascara.txd",
            dff = "assets/dff/javivi_mascara.dff",
            icon = "assets/icons/javivi_mascara.png",
            price = 300000,
            shop = true,
            slot = "face",
            replaceModelAlpha = false,
            attach = { bone = 1, x = 0.01, y = 0.020, z = 0.075, rx = 90.0, ry = 0.0, rz = 180.0 },
        },
        mascara1 = {
            label = "Mascara Fiesta",
            txd = "assets/txd/mascara.txd",
            dff = "assets/dff/mascara.dff",
            icon = "assets/icons/mascara.png",
            price = 300000,
            shop = true,
            slot = "face",
            replaceModelAlpha = false,
            attach = { bone = 1, x = 0.0, y = 0.006, z = -0.575, rx = 90.0, ry = 0.0, rz = 185.0 },
        },
        versace = {
            label = "Versace",
            txd = "assets/txd/versace.txd",
            dff = "assets/dff/versace.dff",
            icon = "assets/icons/versace.png",
            price = 2000,
            shop = true,
            slot = "misc_versace",
            replaceModelAlpha = false,
            attach = { bone = 1, x = 0.04, y = -0.39, z = -0.46, rx = 0.0, ry = 5.5, rz = 30.0 },
        },
        copa_mundial = {
            label = "Copa Champion",
            externalReplace = true,
            shop = false,
            slot = "misc_copa",
            replaceModelAlpha = false,
            attach = { bone = 25, x = 0.08, y = 0.02, z = 0.0, rx = 0.0, ry = 90.0, rz = 0.0 },
        },
        pelota_mundial = {
            label = "Mochila Balon",
            externalReplace = true,
            shop = false,
            slot = "back",
            replaceModelAlpha = false,
            attach = { bone = 3, x = 0.0, y = -0.12, z = 0.0, rx = 0.0, ry = 180.0, rz = 0.0 },
        },
        walkie_radio = {
            label = "Walkie Talkie",
            icon = "assets/icons/walkie_radio.png",
            txd = "assets/txd/walkie_radio.txd",
            dff = "assets/dff/walkie_radio.dff",
            col = "assets/col/3.col",
            price = 1500,
            shop = true,
            slot = "radio",
            -- DFF estaba corrupto (Struct size 0x0100000C); ya parcheado. Misma base que el resto.
            parentModel = 1337,
            replaceModelAlpha = false,
            attach = { bone = 3, x = -0.14, y = 0.1, z = 0.40, rx = 70.0, ry = 45.0, rz = 0.0 },
        },

        --- Instrumental médico (solo comando, no tienda, no persiste en BD).
        desfibrilador = {
            label = "Desfibrilador",
            txd = "assets/txd/cosasmedicas.txd",
            dff = "assets/dff/desfibilador.dff",
            shop = false,
            persist = false,
            slot = "med_chest",
            parentModel = 1337,
            replaceModelAlpha = false,
            attach = { bone = 3, x = 0.000, y = 0.110, z = 0.170, rx = -90.0, ry = -90.0, rz = 0.0 },
        },
        tensiometro = {
            label = "Tensiometro",
            txd = "assets/txd/cosasmedicas.txd",
            dff = "assets/dff/tensiometro.dff",
            shop = false,
            persist = false,
            slot = "med_arm",
            parentModel = 1337,
            replaceModelAlpha = false,
            -- bone 23 = right-elbow (brazo derecho; espejo del 33 izquierdo)
            attach = { bone = 23, x = 0.05, y = 0.0, z = 0.05, rx = -40.0, ry = 200.0, rz = 0.0 },
        },
        termometro = {
            label = "Termometro",
            txd = "assets/txd/cosasmedicas.txd",
            dff = "assets/dff/termometro.dff",
            shop = false,
            persist = false,
            slot = "med_mouth",
            parentModel = 1337,
            replaceModelAlpha = false,
            -- bone UI 1 → cabeza (boca)
            attach = { bone = 1, x = -0.01, y = 0.190, z = 0.051, rx = 0.0, ry = 90.0, rz = 90.0 },
        },

        --- Reloj de pulsera (comando /reloj). Muñeca izquierda.
        patek_1 = {
            label = "Reloj Patek",
            txd = "assets/txd/reloj.txd",
            dff = "assets/dff/reloj.dff",
            shop = false,
            showroom = true,
            catalog = "jewelry",
            persist = true,
            slot = "wrist",
            parentModel = 1337,
            replaceModelAlpha = false,
            -- bone 34 = left-wrist (crp_attach). Ajusta con /tunereloj x y z rx ry rz
            attach = { bone = 34, x = 0.0, y = -0.01, z = -0.03, rx = 105.0, ry = 35.0, rz = -40.0 },
        },
        --- Reloj de pulsera (comando /reloj). Muñeca izquierda.
        ap_1 = {
            label = "Reloj AP",
            txd = "assets/txd/reloj_1.txd",
            dff = "assets/dff/reloj_1.dff",
            shop = false,
            showroom = true,
            catalog = "jewelry",
            persist = true,
            slot = "wrist",
            parentModel = 1337,
            replaceModelAlpha = false,
            -- bone 34 = left-wrist (crp_attach). Ajusta con /tunereloj x y z rx ry rz
            attach = { bone = 34, x = 0.0, y = -0.02, z = -0.03, rx = 105.0, ry = 35.0, rz = -40.0 },
        },
        --- Reloj de pulsera (comando /reloj). Muñeca izquierda.
        rm_1 = {
            label = "Reloj RM",
            txd = "assets/txd/reloj_2.txd",
            dff = "assets/dff/reloj_2.dff",
            shop = false,
            showroom = true,
            catalog = "jewelry",
            persist = true,
            slot = "wrist",
            parentModel = 1337,
            replaceModelAlpha = false,
            -- bone 34 = left-wrist (crp_attach). Ajusta con /tunereloj x y z rx ry rz
            attach = { bone = 34, x = 0.0, y = -0.02, z = -0.03, rx = 100.0, ry = 45.0, rz = -90.0 },
        },
        -- Aretas en cabeza (bone UI 1 → crp_attach 5). Slot "ears" no pelea con gorras.
        -- Ajusta con /tunearetas x y z rx ry rz
        aretas = {
            label = "Aretas",
            txd = "assets/txd/aretas.txd",
            dff = "assets/dff/aretas.dff",
            shop = false,
            showroom = true,
            catalog = "jewelry",
            persist = true,
            slot = "ears",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.007, y = 0.02, z = 0.08, rx = 90.0, ry = 180.0, rz = -5.0 },
        },
        
        aretas_w = {
            label = "Aretas Plata",
            txd = "assets/txd/aretas_w.txd",
            dff = "assets/dff/aretas_w.dff",
            shop = false,
            showroom = true,
            catalog = "jewelry",
            persist = true,
            slot = "ears",
            replaceModelAlpha = false,
            attach = { bone = 1, x = -0.005, y = 0.02, z = 0.08, rx = 90.0, ry = 0.0, rz = 185.0 },
        },
        -- Anillo: mano izquierda (crp_attach bone 35). Slot "ring" no pelea con reloj.
        -- Ajusta con /tuneanillo x y z rx ry rz
        anillo = {
            label = "Anillo",
            txd = "assets/txd/anillo.txd",
            dff = "assets/dff/anillo.dff",
            shop = false,
            showroom = true,
            catalog = "jewelry",
            persist = true,
            slot = "ring",
            replaceModelAlpha = false,
            attach = { bone = 35, x = 0.0, y = -0.014, z = 0.02, rx = 90.0, ry = 0.0, rz = -100.0 },
        },
        -- Manilla cubana: antebrazo DERECHO (bone 23). El 24 es la mano y rota al agacharse.
        -- Reloj sigue en izquierda. Ajusta con /tunemanilla x y z rx ry rz
        cubana_manilla = {
            label = "Manilla Cubana",
            txd = "assets/txd/cubana_manilla.txd",
            dff = "assets/dff/cubana_manilla.dff",
            shop = false,
            showroom = true,
            catalog = "jewelry",
            persist = true,
            slot = "wrist_r",
            replaceModelAlpha = false,
            -- bone 23 = right-elbow / antebrazo (crp_attach). Offset hacia la muñeca.
            attach = { bone = 23, x = 0.0, y = 0.03, z = 0.25, rx = 45.0, ry = 180.0, rz = 0.0 },
        },

    },

    --- Variantes DFF + TXD base + PNG por variante (shader reemplaza la textura del material).
    pngFamilies = {
        casco = {
            keyPrefix = "casco",
            label = "Casco",
            txd = "assets/others/casco/casco.txd",
            dff = "assets/others/casco/casco.dff",
            textureDir = "assets/others/casco",
            textureIds = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 },
            slot = "casco",
            shop = true,
            price = 900,
            textureWorldName = "casco",
            attach = { bone = 1, x = 0.0, y = 0.02, z = 0.07, rx = 0.0, ry = 0.0, rz = 0.0 },
        },
        top = {
            keyPrefix = "top",
            label = "Top",
            txd = "assets/others/top/top.txd",
            dff = "assets/others/top/top.dff",
            textureDir = "assets/others/top",
            textureIds = { 1, 2 },
            slot = "top",
            shop = true,
            price = 800,
            allowedSkins = { 9 },
            textureWorldName = "top",
            attach = { bone = 3, x = 0.000, y = 0.048, z = -0.170, rx = -90.0, ry = -180.0, rz = 0.0 },
        },
        top1 = {
            keyPrefix = "top1",
            label = "Top Alt",
            txd = "assets/others/top_1/top_1.txd",
            dff = "assets/others/top_1/top_1.dff",
            textureDir = "assets/others/top_1",
            textureIds = { 1, 2 },
            slot = "top",
            shop = true,
            price = 850,
            allowedSkins = { 9 },
            textureWorldName = "top_1",
            attach = { bone = 3, x = 0.000, y = 0.057, z = -0.160, rx = -91.0, ry = -181.0, rz = 0.0 },
        },
        --- Pañuelo cintura: base negra (TXD) + skins PNG 1-7.
        panuelo = {
            keyPrefix = "panuelo",
            label = "Panuelo",
            txd = "assets/others/panuelo/pantPanuelo.txd",
            dff = "assets/others/panuelo/pantPanuelo.dff",
            textureDir = "assets/others/panuelo",
            textureIds = { 1, 2, 3, 4, 5, 6, 7 },
            includeBase = true,
            baseKey = "negro",
            baseLabel = "Negro",
            slot = "panuelo",
            shop = true,
            price = 750,
            textureWorldName = "Tex_0007_0",
            attach = { bone = 4, x = -0.010, y = 0.070, z = 0.060, rx = 86.0, ry = -6.0, rz = 180.0 },
        },
        -- Solo gorras 6-10 y máscara 3 (un DFF por modelo; textura al equipar).
        gorra6 = {
            keyPrefix = "gorra6", label = "Gorra 6",
            txd = "assets/props/hats/6/hat1.txd", dff = "assets/props/hats/6/hat1.dff",
            textureDir = "assets/props/hats/6", textureExt = ".png", textureIdMax = 3,
            slot = "head", shop = true, shopCategory = "nuevos", price = 950000, objectScale = 1.05,
            textureWorldName = "*",
            attach = { raw = true, bone = 5, x = 0.1169, y = 0.1192, z = -0.6070, rx = 82.00, ry = 0.00, rz = -42.26 },
        },
        gorra7 = {
            keyPrefix = "gorra7", label = "Gorra 7",
            txd = "assets/props/hats/7/hat2.txd", dff = "assets/props/hats/7/hat2.dff",
            textureDir = "assets/props/hats/7", textureExt = ".dds", textureIdMax = 3,
            slot = "head", shop = true, shopCategory = "nuevos", price = 950000, objectScale = 1.0,
            textureWorldName = "*",
            attach = { raw = true, bone = 5, x = -0.1002, y = 0.0541, z = -0.5663, rx = 96.50, ry = 0.00, rz = 19.75 },
        },
        gorra8 = {
            keyPrefix = "gorra8", label = "Gorra 8",
            txd = "assets/props/hats/8/hat3.txd", dff = "assets/props/hats/8/hat3.dff",
            textureDir = "assets/props/hats/8", textureExt = ".png", textureIdMax = 1,
            slot = "head", shop = true, shopCategory = "nuevos", price = 950000, objectScale = 1.05,
            textureWorldName = "*",
            attach = { raw = true, bone = 4, x = 0.0276, y = 0.2545, z = -0.4160, rx = 87.00, ry = 20.01, rz = 0.00 },
        },
        gorra9 = {
            keyPrefix = "gorra9", label = "Gorra 9",
            txd = "assets/props/hats/9/hat4.txd", dff = "assets/props/hats/9/hat4.dff",
            textureDir = "assets/props/hats/9", textureExt = ".dds", textureIdMax = 3,
            slot = "head", shop = true, shopCategory = "nuevos", price = 950000, objectScale = 1.0,
            textureWorldName = "*",
            attach = { raw = true, bone = 5, x = -0.1107, y = 0.1094, z = -0.5763, rx = 98.00, ry = 6.00, rz = 0.00 },
        },
        gorra10 = {
            keyPrefix = "gorra10", label = "Gorra 10",
            txd = "assets/props/hats/10/hat5.txd", dff = "assets/props/hats/10/hat5.dff",
            textureDir = "assets/props/hats/10", textureExt = ".dds", textureIdMax = 1,
            slot = "head", shop = true, shopCategory = "nuevos", price = 950000, objectScale = 1.0,
            textureWorldName = "GorraHelicopteroBy2blxA",
            attach = { raw = true, bone = 5, x = -0.1117, y = -0.0960, z = -0.5310, rx = 98.78, ry = -7.73, rz = -181.03 },
        },
        mascara3 = {
            keyPrefix = "mascara3", label = "Máscara 3",
            txd = "assets/props/masks/3/level_mask3.txd", dff = "assets/props/masks/3/level_mask3.dff",
            textureDir = "assets/props/masks/3", textureExt = ".png", textureIdMax = 13,
            slot = "face", shop = true, shopCategory = "nuevos", price = 450000, objectScale = 1.05,
            replaceModelAlpha = true, textureWorldName = "level_mask3",
            attach = { raw = true, bone = 5, x = 0.0011, y = 0.0109, z = 0.0967, rx = -85.01, ry = 181.50, rz = -5.00 },
        },
    },

    attachTemplates = {
        backpack = { boneName = "backpack", x = 0.0, y = 0.11, z = -0.16, rx = 90.0, ry = 10.0, rz = 180.0 },
        backpack_1 = { boneName = "backpack", x = 0.0, y = -0.035, z = -0.15, rx = 0.0, ry = 0.0, rz = 0.0 },
        neck = { bone = 2, x = 0.000, y = 0.160, z = -0.420, rx = 90.0, ry = 15.0, rz = -180.0 },
        torso = { bone = 3, x = 0.000, y = 0.0, z = -0.170, rx = 0.0, ry = 0.0, rz = 0.0 },
        radio_chest = { bone = 3, x = -0.14, y = 0.1, z = 0.40, rx = 70, ry = 45, rz = 0 },
        head_hat = { bone = 1, x = -0.008, y = 0.05, z = 0.12, rx = 0.0, ry = 0.0, rz = 0.0 },
        head_crown = { bone = 1, x = -0.005, y = 0.03, z = 0.17, rx = 90.0, ry = 30.0, rz = 180.0 },
        head_ears = { bone = 1, x = 0.0, y = 0.0, z = 0.0, rx = 0.0, ry = 0.0, rz = 0.0 },
        face_mask = { bone = 1, x = 0.0, y = 0.0, z = -0.57, rx = 90.0, ry = 0.0, rz = 185.0 },
        face_mask_1 = { bone = 1, x = -0.01, y = 0.01, z = 0.07, rx = 0.0, ry = 0.0, rz = 0.0 },
        top_female = { bone = 3, x = 0.000, y = 0.050, z = -0.150, rx = -90.0, ry = -180.0, rz = 0.0 },
        backpack_2 = { boneName = "backpack", x = 0.0, y = 0.0, z = -0.20, rx = 90.0, ry = 0.0, rz = 0.05 },
    },

    --- Accesorios DFF+TXD en assets/dff y assets/txd (mismo nombre de archivo).
    shopAccessoryDefs = {
        { key = "mochila_ovni",       label = "Mochila Ovni",       slot = "backpack", price = 1200, attach = "backpack" },
        { key = "mochila_rick",       label = "Mochila Rick",       slot = "backpack", price = 1200, attach = "backpack" },
        { key = "mochila_secret",     label = "Mochila Secret",     slot = "backpack", price = 1200, attach = "backpack" },
        { key = "mochila_sharky",     label = "Mochila Sharky",     slot = "backpack", price = 1200, attach = "backpack" },
        { key = "mochila_street",     label = "Mochila Street",     slot = "backpack", price = 1200, attach = "backpack" },
        { key = "mochila_astronauta", label = "Mochila Astronauta", slot = "backpack", price = 1250, attach = "backpack" },
        { key = "mochila_corazon",    label = "Mochila Corazon",    slot = "backpack", price = 1200, attach = "backpack" },
        { key = "mochila_dog",        label = "Mochila Dog",        slot = "backpack", price = 1200, attach = "backpack" },
        { key = "mochila_kitty",      label = "Mochila Kitty",      slot = "backpack", price = 1200, attach = "backpack" },
        { key = "mochila_oso",        label = "Mochila Oso",        slot = "backpack", price = 1200, attach = "backpack" },
        { key = "bolso",              label = "Bolso",              slot = "backpack", price = 1100, attach = "backpack_1" },
        { key = "top_2",              label = "Top 2",              slot = "top",      price = 800,  attach = "top_female", allowedSkins = { 9 } },
        { key = "top_3",              label = "Top 3",              slot = "top",      price = 800,  attach = "top_female", allowedSkins = { 9 } },
        { key = "cadena_kitty",       label = "Cadena Kitty",       slot = "neck",     price = 2000000,  attach = "neck" },
        { key = "chaleco_blanco",     label = "Chaleco Blanco",     slot = "torso",    price = 1200, attach = "torso" },
        { key = "coronilla",          label = "Coronilla",          slot = "head",     price = 1000, attach = "head_crown", allowedSkins = { 9 } },
        { key = "gorra_cabello",      label = "Gorra Cabello",      slot = "head",     price = 900,  attach = "head_hat" },
        { key = "mascara_1",          label = "Mascara 1",          slot = "face",     price = 300000,  attach = "face_mask" },
        { key = "mascara_2",          label = "Mascara 2",          slot = "face",     price = 300000,  attach = "face_mask_1" },
        { key = "bolsolv",            label = "Bolso LV",           slot = "backpack", price = 20000000, attach = "backpack_2" },
    },
}

local function resolveAttachTemplate(cfg, attachRef)
    if type(attachRef) == "table" then
        return attachRef
    end
    local templates = cfg.attachTemplates
    if type(attachRef) == "string" and type(templates) == "table" and type(templates[attachRef]) == "table" then
        local t = templates[attachRef]
        local out = {
            x = t.x, y = t.y, z = t.z,
            rx = t.rx, ry = t.ry, rz = t.rz,
        }
        if type(t.boneName) == "string" and t.boneName ~= "" then
            out.boneName = t.boneName
        elseif t.bone ~= nil then
            out.bone = t.bone
        end
        return out
    end
    return nil
end

local function buildShopAccessoryVariants()
    local cfg = ConfigAccesorios
    local defs = cfg.shopAccessoryDefs
    if type(defs) ~= "table" then
        return
    end

    local defaultPrice = tonumber(cfg.Shop and cfg.Shop.DefaultPrice) or 500
    for _, def in ipairs(defs) do
        local key = tostring(def.key or "")
        if key ~= "" then
            local isNew = not cfg.variants[key]
            cfg.variants[key] = {
                label = def.label or key,
                txd = "assets/txd/" .. key .. ".txd",
                dff = "assets/dff/" .. key .. ".dff",
                icon = def.icon or ("assets/icons/" .. key .. ".png"),
                shop = def.shop ~= false,
                price = tonumber(def.price) or defaultPrice,
                slot = def.slot or key,
                replaceModelAlpha = def.replaceModelAlpha == true,
                objectScale = def.objectScale,
                fixedModelId = def.fixedModelId,
                dffLoadPreferModelId = def.dffLoadPreferModelId,
                parentModel = def.parentModel,
                attach = resolveAttachTemplate(cfg, def.attach),
                allowedSkins = def.allowedSkins,
            }
            if isNew then
                cfg.variantOrder[#cfg.variantOrder + 1] = key
            end
        end
    end
end

buildShopAccessoryVariants()

local function buildPngAccessoryVariants()
    local cfg = ConfigAccesorios
    local families = cfg.pngFamilies
    if type(families) ~= "table" then
        return
    end

    local defaultPrice = tonumber(cfg.Shop and cfg.Shop.DefaultPrice) or 500

    for _, family in pairs(families) do
        local prefix = tostring(family.keyPrefix or "")
        if prefix ~= "" then
            local dir = tostring(family.textureDir or "")
            local price = tonumber(family.price) or defaultPrice
            local worldName = family.textureWorldName or "*"
            local slot = family.slot or prefix

            -- Base sin PNG (textura del TXD, p.ej. panuelo_negro)
            if family.includeBase == true then
                local baseSuffix = tostring(family.baseKey or "base")
                local key = prefix .. "_" .. baseSuffix
                cfg.variants[key] = {
                    label = (family.label or prefix) .. " " .. tostring(family.baseLabel or "Base"),
                    txd = family.txd,
                    dff = family.dff,
                    textureWorldName = worldName,
                    shop = family.shop == true,
                    price = price,
                    slot = slot,
                    replaceModelAlpha = family.replaceModelAlpha == true,
                    objectScale = family.objectScale,
                    attach = family.attach,
                    allowedSkins = family.allowedSkins,
                }
                cfg.variantOrder[#cfg.variantOrder + 1] = key
            end

            -- Skins PNG/DDS numeradas. Un solo DFF por familia (shareModelFrom).
            local ids = family.textureIds
            if type(ids) ~= "table" then
                ids = {}
                local maxId = tonumber(family.textureIdMax) or 0
                for i = 1, maxId do
                    ids[i] = i
                end
            end
            local firstKey
            if ids[1] then
                firstKey = prefix .. "_" .. tostring(ids[1])
            end
            for _, texId in ipairs(ids) do
                local texNum = tonumber(texId) or texId
                local key = prefix .. "_" .. tostring(texNum)
                local ext = tostring(family.textureExt or ".png")
                if ext:sub(1, 1) ~= "." then
                    ext = "." .. ext
                end
                local texPath = dir .. "/" .. tostring(texNum) .. ext
                local att = family.attach
                local attachCopy
                if type(att) == "table" then
                    attachCopy = {
                        raw = att.raw == true,
                        bone = att.bone,
                        boneName = att.boneName,
                        x = att.x, y = att.y, z = att.z,
                        rx = att.rx, ry = att.ry, rz = att.rz,
                    }
                end
                cfg.variants[key] = {
                    label = (family.label or prefix) .. " #" .. tostring(texNum),
                    txd = family.txd,
                    dff = family.dff,
                    png = texPath,
                    textureWorldName = worldName,
                    shop = family.shop == true,
                    shopCategory = family.shopCategory,
                    price = price,
                    slot = slot,
                    replaceModelAlpha = family.replaceModelAlpha == true,
                    objectScale = family.objectScale,
                    attach = attachCopy,
                    allowedSkins = family.allowedSkins,
                    shareModelFrom = (firstKey and key ~= firstKey) and firstKey or nil,
                }
                cfg.variantOrder[#cfg.variantOrder + 1] = key
            end
        end
    end
end

buildPngAccessoryVariants()

function isAccessoryAllowedForSkin(skinId, def)
    if type(def) ~= "table" then
        return true
    end
    local allowed = def.allowedSkins
    if type(allowed) ~= "table" or #allowed == 0 then
        return true
    end
    skinId = tonumber(skinId)
    if not skinId then
        return false
    end
    for _, skin in ipairs(allowed) do
        if tonumber(skin) == skinId then
            return true
        end
    end
    return false
end

function isAccessoryAllowedForPlayer(player, def)
    if not isElement(player) then
        return false
    end
    return isAccessoryAllowedForSkin(getElementModel(player), def)
end

function getAccessorySkinRestrictedMessage(def)
    local cfg = ConfigAccesorios or {}
    local allowed = def and def.allowedSkins
    if type(allowed) == "table" and #allowed > 0 then
        local skins = {}
        for _, skinId in ipairs(allowed) do
            skins[#skins + 1] = tostring(skinId)
        end
        return "Este accesorio solo esta disponible para la skin " .. table.concat(skins, ", ") .. "."
    end
    return (cfg.Text_Shop and cfg.Text_Shop.notify_skin_restricted)
        or "Este accesorio no esta disponible para tu skin actual."
end

InfoboxMessage = function(elem, text, typeName)
    local n = exports["crp_notify"]
    if not n then
        return false
    end
    local plr = elem or localPlayer
    if n.AddInfo then
        local title = "Accesorios"
        if typeName == "error" then
            title = "Error"
        elseif typeName == "success" then
            title = "Listo"
        end
        return n:AddInfo(plr, title, tostring(text or ""))
    end
    if localPlayer then
        return n:addBox(text, typeName)
    end
    return n:addBox(plr, text, typeName)
end

function getVariantLabel(key)
    local variant = ConfigAccesorios and ConfigAccesorios.variants and ConfigAccesorios.variants[tostring(key or "")]
    if type(variant) == "table" and variant.label and tostring(variant.label) ~= "" then
        return tostring(variant.label)
    end
    return false
end
