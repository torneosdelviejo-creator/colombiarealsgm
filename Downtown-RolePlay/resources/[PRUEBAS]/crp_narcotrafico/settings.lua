----------------------------------------------------------------
-- NARCOTRÁFICO — todo se configura acá
----------------------------------------------------------------

NARCO = {

    COMANDO = "narco",

    -- Marker donde se abre el panel
    INICIO = {
        x = -69.34765625,
        y = -1582.46484375,
        z = 2.6171875,
        radio = 1.6,
        color = { 40, 140, 255, 140 },
        tipo = "cylinder",
    },

    -- Texto del panel
    PANEL = {
        titulo = "NARCOTRÁFICO",
        texto = "Acepta el pedido de construcción. Engancha el remolque al camión, llévalo al punto marcado, baja con la caja y espera en el marker para el rol de entrega.",
        aceptar = "ACEPTAR",
        cerrar = "CERRAR",
    },

    -- Miembros al lado para poder empezar (0 = pruebas)
    MIEMBROS = {
        minimo = 0,
        radio = 12,
        excluir_facciones = { 1, 13 },
    },

    -- Camión y remolque (hay que engancharlo)
    CAMION = {
        modelo = 403, -- Linerunner
        x = -59.7841796875,
        y = -1596.8740234375,
        z = 2.6676421165466,
        rot = 228.33508300781,
        color = { 30, 30, 30 },
    },
    TRAILER = {
        modelo = 450, -- Article trailer
        x = -67.58203125,
        y = -1587.234375,
        z = 2.6171875,
        rot = 221.44107055664,
        color = { 210, 200, 180 },
    },

    -- POS: chocar con el camión + remolque enganchado
    ENTREGA = {
        x = 2575.5888671875,
        y = -1282.357421875,
        z = 45.9609375,
        rot = 292.93020629883,
        radio = 8,
        color = { 255, 170, 40, 120 },
    },

    -- Marker de rol con la caja en las manos (azotea)
    DESCARGA = {
        x = 2622.197265625,
        y = -1276.0546875,
        z = 115.85154724121,
        radio = 3.2,
        color = { 80, 200, 90, 150 },
        espera = 5 * 60 * 1000, -- 5 min
        reset_si_sale = true,
    },

    -- Caja en las manos (spine = no se clava en el asiento al bajar)
    CAJA = {
        modelo = 1271,
        escala = 0.82,
        hueso = "spine",
        offset = { 0, 0.48, 0.32, 0, 0, 0 },
        anim_lib = "CARRY",
        anim = "crry_prtial",
    },

    -- Tiempos
    TIEMPOS = {
        mision = 30 * 60 * 1000,   -- 30 min para completar
        cooldown = 40 * 60 * 1000, -- 40 min entre misiones
    },

    -- Recompensa
    RECOMPENSA = {
        item = 198,
        value = 1,
        value2 = 1,
        nombre = "Paquete de Coca",
        cantidad = 1,
    },

    -- Aviso PD / Ejército al bajar con la caja
    AVISO = {
        facciones = { 1, 13 },
        chat = "Posible descarga de mercancía ilegal en una obra. Revisa el GPS.",
        notify = "Descarga sospechosa — pedido de construcción",
        blip = 51,
        entorno = "Entregando el pedido de construccion",
    },

    -- GPS / HUD
    GPS = {
        color = { 255, 196, 40, 215 },
        color_fin = { 255, 90, 55, 200 },
        grosor = 4.4,
        rebuild_ms = 420,
    },

    HUD = {
        metros = "Faltan %s m",
        enganchar = "Engancha el remolque",
        entregar = "Choca el marker con el remolque",
        caja = "Lleva la caja al punto de rol",
        esperar = "Quédate en el marker para el rol",
    },
}
