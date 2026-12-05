CasinoConfig = {

    interaction = {

        -- true = menú cr_target (idle-zero, sin scan E cada 400ms); false = prompt "Pulsa E"
        useTarget = true,

        prompts = {
            slots = "Jugar slots",
            blackjack = "Sentarse",
            roulette = "Apostar en ruleta",
            crazytime = "Apostar en Crazy Time",
            mines = "Jugar Mines",
            scratch = "Rasca y Gana",
            duo2325 = "Minijuegos",
        },

        objectActivation = {

            -- models: variantes del mapa Interior-Casino1 (1515 DYN_SLOT, 2754 OTB) + 2785 CJ_SLOT_BANK
            slots = {
                model = 2785,
                models = { 2785, 1515, 2754 },
                range = 2.2,
            },

            blackjack = { model = 2188, range = 2.8 },

            roulette = { model = 1978, range = 2.8 },

            -- Crazy Time se activa sobre el modelo 1895.
            crazytime = { model = 1895, range = 2.8 },

            mines = { model = 2325, range = 2.2 },

            scratch = { model = 2325, range = 2.2 }

        },

        -- Modelo 2325 compartido: el panel abre con pestañas Mines / Rasca y Gana.
        -- Opcional en mapa: casino:gameType = "mines" o "scratch" (pestaña inicial al abrir).

        sharedModel2325 = {

            defaultGameType = "mines"

        },

        -- Ajustes de rendimiento (IPB). Subir ms = menos escaneos, menos carga.
        performance = {
            interactScanMs = 400,
            panelProximityCheckMs = 2000,
            -- Durante el giro solo dibuja rueda + texto (menos IPB)
            rouletteLiteSpin = true,
            -- Celdas del tablero con rect simple en lugar de bordes redondeados
            rouletteSimpleCells = true,
        }

    },



    panel = {

        browserW = 1366,

        browserH = 820,

        maxScale = 0.92

    },



    fonts = {

        title = "fonts/Poppins-Bold.ttf",

        text = "fonts/Poppins-Regular.ttf",

        semibold = "fonts/Poppins-SemiBold.ttf",

        titleSize = 22,

        textSize = 16,

        semiboldSize = 17

    },



    economy = {

        defaultMoneySource = "cash",

        minBet = 1000,

        -- Tope global por apuesta (evita premios desproporcionados vs rutas/economía)

        maxBet = 500000,

        treasury = {

            startBankroll = 50000000,

            minBankroll = 5000000,

            maxPayoutPercent = 0.08,

            maxBetPercent = 0.02,

            stressBetPercent = 0.01,

            stressPayoutPercent = 0.04,

            saveIntervalSec = 60

        },

        admin = {

            command = "casinoadmin",

            aclGroups = { "Administrador", "Desarrollador", "Admin" },

            useKickPermission = true

        }

    },



    slots = {

        spinCooldownMs = 2800,

        defaults = {

            name = "Slots",

            minBet = 1000,

            maxBet = 100000

        },

        reel = { "cherry", "lemon", "bell", "bar", "seven", "diamond" },

        symbolWeights = {

            cherry = 22,

            lemon = 20,

            bell = 16,

            bar = 12,

            seven = 8,

            diamond = 3

        },

        payoutByThree = {

            cherry = 2.0,

            lemon = 2.5,

            bell = 4.0,

            bar = 6.0,

            seven = 10.0,

            diamond = 15.0

        },

        payoutByMatch = {

            [3] = 2.0,

            [4] = 5.0,

            [5] = 12.0

        },

        payoutByTwo = {

            cherry = 1.2,

            lemon = 1.25,

            bell = 1.5,

            bar = 2.0,

            seven = 3.0,

            diamond = 4.0

        }

    },



    blackjack = {

        defaults = {

            name = "Blackjack",

            maxSeats = 5,

            minBet = 5000,

            maxBet = 250000,

            joinCountdownSec = 15

        }

    },



    roulette = {

        spinIntervalSec = 25,

        lockBetsLastSec = 5,

        -- Duracion del giro (ms); debe coincidir con assets/ruleta.mp3 (~7s)

        spinDurationMs = 7000,

        defaults = {

            name = "Ruleta",

            minBet = 2000,

            maxBet = 100000

        }

    },



    crazytime = {

        spinIntervalSec = 25,
        lockBetsLastSec = 5,
        spinDurationMs = 7000,
        bonusSpinDurationMs = 5000,
        colorPickSec = 12,

        defaults = {
            name = "Crazy Time",
            minBet = 2000,
            maxBet = 100000,
        },

        -- ORDEN CANONICO: debe coincidir con assets/crazytime_wheel.png (54 segmentos).
        -- Indice 1 = segmento bajo el puntero cuando wheelAngle apunta al centro del segmento 1.
        wheel = {
            "coinflip", "1", "2", "1", "5", "1", "2", "10", "1", "2",
            "1", "cashhunt", "2", "1", "5", "1", "crazytime", "2", "1", "2",
            "1", "coinflip", "5", "1", "2", "1", "10", "2", "1", "pachinko",
            "1", "2", "5", "1", "2", "1", "coinflip", "2", "1", "5",
            "10", "1", "2", "1", "cashhunt", "2", "1", "5", "2", "1",
            "pachinko", "10", "1", "coinflip",
        },

        wheelAngleOffsetDeg = 0,

        -- 1 = siempre cae el segmento CRAZY (solo pruebas / debug)
        forzarcrazy = 0,

        maxBetSpots = 3,

        betSpots = { "1", "2", "5", "10", "coinflip", "cashhunt", "pachinko", "crazytime" },

        numberPayouts = {
            ["1"] = 1,
            ["2"] = 2,
            ["5"] = 5,
            ["10"] = 10,
        },

        bonusMultipliers = {
            coinflip  = { min = 2,  max = 12 },
            cashhunt  = { min = 5,  max = 50 },
            pachinko  = { min = 10, max = 100 },
        },

        -- Flappers del jugador (como Crazy Time TV): cada uno cae en un segmento distinto.
        colors = { "blue", "green", "yellow" },

        -- ORDEN CANONICO: assets/crazytime_mult.png (18 segmentos, desde arriba en sentido horario).
        -- hue = color visual del segmento en la textura (no es el flapper del jugador).
        bonusWheel = {
            { mult = "2x",  hue = "blue" },
            { mult = "3x",  hue = "orange" },
            { mult = "5x",  hue = "green" },
            { mult = "2x",  hue = "blue" },
            { mult = "4x",  hue = "teal" },
            { mult = "10x", hue = "pink" },
            { mult = "2x",  hue = "blue" },
            { mult = "5x",  hue = "green" },
            { mult = "3x",  hue = "orange" },
            { mult = "20x", hue = "purple" },
            { mult = "2x",  hue = "blue" },
            { mult = "7x",  hue = "teal" },
            { mult = "4x",  hue = "teal" },
            { mult = "50x", hue = "red" },
            { mult = "2x",  hue = "blue" },
            { mult = "5x",  hue = "green" },
            { mult = "3x",  hue = "orange" },
            { mult = "15x", hue = "pink" },
        },

        bonusWheelAngleOffsetDeg = 0,

        labels = {
            ["1"] = "1",
            ["2"] = "2",
            ["5"] = "5",
            ["10"] = "10",
            coinflip  = "FLIP",
            cashhunt  = "HUNT",
            pachinko  = "PACH",
            crazytime = "CRAZY",
            blue = "Azul",
            green = "Verde",
            yellow = "Amarillo",
            orange = "Naranja",
            teal = "Turquesa",
            pink = "Rosa",
            purple = "Morado",
            red = "Rojo",
            ["2x"] = "2x",
            ["3x"] = "3x",
            ["4x"] = "4x",
            ["5x"] = "5x",
            ["7x"] = "7x",
            ["10x"] = "10x",
            ["15x"] = "15x",
            ["20x"] = "20x",
            ["50x"] = "50x",
        },

        uiColors = {
            ["1"] = { 45, 120, 220 },
            ["2"] = { 220, 180, 40 },
            ["5"] = { 210, 60, 150 },
            ["10"] = { 130, 60, 190 },
            coinflip  = { 40, 190, 220 },
            cashhunt  = { 30, 160, 140 },
            pachinko  = { 50, 170, 90 },
            crazytime = { 220, 40, 50 },
            blue = { 45, 120, 220 },
            green = { 50, 170, 90 },
            yellow = { 230, 200, 50 },
            orange = { 230, 160, 45 },
            teal = { 40, 180, 175 },
            pink = { 220, 60, 150 },
            purple = { 130, 60, 190 },
            red = { 210, 45, 45 },
        },

    },



    mines = {

        gridSize = 25,

        minMines = 1,

        maxMines = 24,

        defaultMines = 3,

        defaults = {

            name = "Mines",

            minBet = 1000,

            maxBet = 75000

        }

    },



    scratch = {

        defaults = {

            name = "Rasca y Gana",

            minBet = 1000,

            maxBet = 50000

        },

        prizes = {

            { symbol = "seven",   multiplier = 25.0, weight = 2 },

            { symbol = "diamond", multiplier = 12.0, weight = 5 },

            { symbol = "bar",     multiplier = 6.0,  weight = 9 },

            { symbol = "bell",    multiplier = 3.0,  weight = 16 },

            { symbol = "lemon",   multiplier = 1.5,  weight = 28 },

            { symbol = "cherry",  multiplier = 0.0,  weight = 40 }

        }

    }

}


