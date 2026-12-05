----------------------------------------------------------------
-- CONFIGURACION DEL SISTEMA DE PRODUCCION DE COCA
-- Archivo compartido (server + client)
----------------------------------------------------------------

SETTINGS = {

    -- Zona de cultivo (ColRectangle: x, y, ancho, alto)
    COL = {
        x = -225.469,
        y = -16.726,
        w = 170.000,
        h = 100.000,
    },

    -- Punto de entrega del paquete (marker invisible)
    ENTREGA = {
        x = -217.658203125,
        y = 9.0322265625,
        z = 3.1171875,
    },

    -- Mesa blanca junto al punto de entrega (el marker queda al lado)
    MESA = {
        modelo = 3383,           -- mesa blanca de laboratorio
        x = -216.158203125,      -- 1.5m al lado del marker de entrega
        y = 9.0322265625,
        z = 2.1171875,
        rot = 0,
    },

    -- Zona en el radar (radar area roja sobre el col)
    RADAR_AREA = {
        r = 255, g = 0, b = 0, alpha = 120,
    },

    -- Aviso a facciones cuando alguien cosecha
    AVISO_COSECHA = {
        cooldown = 300000,       -- 5 minutos entre avisos por jugador
        facciones = { 1, 13 },   -- Policia y Ejercito
    },

    -- Items requeridos / recompensa
    ITEMS = {
        SEMILLA  = 82,  -- Semilla de meta (se consume al cosechar)
        REGADERA = 182, -- Regadera de plantas con agua (se consume al cosechar)
        TIJERAS  = 119, -- Tijeras (se consumen al recortar)
        META     = 23,  -- Bolsa de meta(5rayas) (recompensa)
    },

    -- Arma que debe tener en la mano para /cosechar
    ARMA_PALA = 6,

    -- Maximo de plantas simultaneas por jugador
    MAX_PLANTAS = 3,

    -- Tiempos (en milisegundos)
    TIEMPOS = {
        PLANTADO    = 8000,   -- animacion de /cosechar
        CRECIMIENTO = 480000, -- 2 minutos de crecimiento
        RECORTE     = 6000,   -- animacion de /recortar
        TICK        = 3000,   -- cada cuanto se actualiza la escala
    },

    -- Modelos de objetos
    MODELOS = {
        PLANTA  = 3409,
        PAQUETE = 1575,
    },

    -- Escala de la planta (crecimiento)
    ESCALA = {
        MIN = 0.15,
        MAX = 1.6,
    },

    ----------------------------------------------------------------
    -- VENTA DE META (mision del camion)
    ----------------------------------------------------------------
    VENTA = {
        -- Marker invisible donde se abre el panel (con la imagen del camion)
        MARKER = {
            x = -1661.3466796875,
            y = 2495.1845703125,
            z = 86.922416687012,
        },

        -- Cantidad de meta (item 23) necesaria para vender
        META_REQUERIDA = 7,

        -- Facciones requeridas en linea para poder iniciar la venta
        -- (basta con que UNA de las dos cumpla la cantidad)
        REQUISITO_FACCIONES = {
            { id = 1,  nombre = "Policía",  cantidad = 0 },
            { id = 13, nombre = "Ejército", cantidad = 0 },
        },

        -- Vehiculos permitidos para hacer la mision (hay que estar conduciendo uno)
        VEHICULOS = {
            [573] = true, -- Dune
            [609] = true, -- Boxville
        },

        -- Blip que sigue al vehiculo de la carga (visible para todos)
        BLIP_ICONO = 51,

        -- Blip fijo en el punto de llegada (GPS)
        BLIP_DESTINO = 41,

        -- Tiempo limite para llegar al punto (9 min) y aviso cuando queden 3 min
        TIEMPO_LIMITE  = 540000,
        AVISO_RESTANTE = 180000,

        -- Rutas posibles (se elige UNA al azar en cada venta)
        -- destino: donde debe llegar el vehiculo | caja: donde aparece la caja
        RUTAS = {
            {
                destino = { x = 2584.212890625, y =  808.119140625, z = 1.5, radio = 12 },
                caja    = { x =  2580.7607421875, y =  803.373046875, z =  5.3157968521118 },
            },
            { --  2331.1513671875, 1413.44921875, 42.8203125
                destino = { x = 2336.404296875, y = 1408.546875, z = 42.8203125, radio = 12 },
                caja    = { x = 2331.1513671875, y =1413.44921875, z =42.8203125},
            },
        },

        -- Caja de recompensa (aparece al llegar el vehiculo)
        CAJA_MODELO = 3799, -- caja de municion
        CAJA = {
            radio = 4,               -- distancia maxima para "estar en la caja"
            espera = 60000,          -- tiempo que hay que esperar junto a la caja (1 min)
            dinero = 5000000,
            -- Igual que crp_fabricV2 / shops:
            --   armas     -> item 29, value = ID del arma GTA, value2 = municion
            --   cargadores -> item 43, value = ID del arma, value2 = balas del cargador
            items = {
                { id = 29, value = 30, value2 = 30, nombre = "AK-47", min = 2, max = 2 },
                { id = 29, value = 28, value2 = 50, nombre = "UZI", min = 2, max = 2 },
                { id = 43, value = 30, value2 = 30, nombre = "Cargador AK-47", min = 2, max = 2 },
                { id = 43, value = 28, value2 = 50, nombre = "Cargador UZI", min = 2, max = 2 },
                { id = 198, value = 1, nombre = "Paquete de Coca", min = 2, max = 2 },
            },
        },
    },
}
