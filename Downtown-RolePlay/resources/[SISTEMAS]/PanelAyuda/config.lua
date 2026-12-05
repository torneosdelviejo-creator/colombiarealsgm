--[[
    PanelAyuda — configuración central

    comandos    → command, title, description
    teclas      → key, title, description
    ubicaciones → image, title, description, x/y/z (GPS)
    comunidad   → image, title, description, discord (enlace)

    Cada imagen nueva debe declararse en meta.xml dentro de <file>.
]]

PanelAyudaConfig = {
    ui = {
        seccionUbicaciones = "Ubicaciones",
        tituloUbicaciones = "Ubicaciones Importantes",
        seccionAtajos = "Atajos",
        tituloAtajos = "Teclas de acceso rapido",
        seccionComandos = "Comandos",
        tituloComandos = "Comandos utiles",
        seccionComunidad = "Comunidad",
        tituloComunidad = "Nuestra Comunidad",
        seccionNormativa = "Normativa",
        tituloNormativa = "Normativa del Servidor",
        seccionGraficos = "Gráficos",
        tituloAntilag = "Optimización y gráficos",
        antilagGuardado = "Los cambios se guardan en tu cliente y aplican al instante.",
        seccionRadar = "Radar",
        tituloRadar = "Minimapa y radar",
        radarGuardado = "Los cambios se guardan por personaje. La posición pide confirmación.",
        seccionMiras = "Miras",
        tituloMiras = "Miras personalizadas",
        mirasGuardado = "Los cambios se guardan en tu cliente.",
        seccionInventario = "Inventario",
        tituloInventario = "Diseño del inventario",
        inventarioGuardado = "Los cambios se guardan en tu cliente y aplican al instante.",
        seccionChat = "Chat",
        tituloChat = "Configuración del chat",
        chatGuardado = "Los cambios se guardan en tu cliente y aplican al instante.",
        seccionCamuflaje = "Tienda",
        tituloCamuflaje = "Tienda de camuflajes",
        camuflajeGuardado = "Compra en TIENDA o equipa en CAMUFLAJES. Elige AK-47 o M4 para previsualizar.",
        botonDiscord = "Copiar Discord",
        discordCopiado = "Enlace de Discord copiado al portapapeles.",
        comandoCopiado = "Comando copiado: ",
        gpsLlegada = "Has llegado al destino.",
        gpsMarcado = "GPS marcado: ",
        gpsMarcar = "MARCAR GPS",
        gpsQuitar = "QUITAR GPS",
        gpsQuitado = "GPS eliminado.",
        tituloVips = "Membresias VIP",
        tituloPerfil = "Mi Perfil",
        tituloOtrosPersonajes = "Mis otros personajes",
        pjSlotVacio = "Slot disponible",
        pjSinPersonaje = "Sin personaje creado",
        pjSinFacciones = "Sin facciones",
        pjClicParaJugar = "Clic para jugar",
        pjCambioBloqueado = "Cambio de personaje no disponible",
        pjCambioCountdown = "Cambiando de personaje en %d...",
        pjCambioCountdownTitulo = "Cambio de personaje",
        pjConfirmTitulo = "Cambiar de personaje",
        pjConfirmMensaje = "¿Seguro que quieres jugar como %s?",
        pjConfirmAdvertencia = "Evadir rol puede resultar en 180 minutos de jail OOC.",
        pjConfirmSi = "Confirmar",
        pjConfirmNo = "Cancelar",
        pjCambioCooldown = "Debes esperar %s antes de volver a cambiar de personaje.",
        vipNoAdquirido = "No adquirido",
        vipActivo = "Activo",
    },

    -- Cambio de personaje desde F1 (servidor): 2 cambios libres por sesion, luego cooldown
    cambioPersonaje = {
        cambiosGratisPorSesion = 2,
        cooldownSegundos = 180, -- 120 = 2 min | 180 = 3 min | 300 = 5 min
        espectroDuracionMs = 60000,
    },

    -- tier 1 = VIP mas alto (Detodito) | orden jerarquico descendente
    vips = {
        { tier = 1, image = "assets/UI/vip/1.png", name = "VIP Detodito" },
        { tier = 2, image = "assets/UI/vip/2.png", name = "VIP Choclitos" },
        { tier = 3, image = "assets/UI/vip/3.png", name = "VIP Quipitos" },
        { tier = 4, image = "assets/UI/vip/4.png", name = "VIP Bubbaloo" },
    },

    comandos = {
        { command = "/duda",  title = "AYUDA",      description = "Comunicate con el staff." },
        { command = "/dcar",  title = "CARROS",     description = "Desbuguear vehiculo." },
        { command = "/ct",    title = "TRABAJO",    description = "Chat buscar trabajo." },
        { command = "/ig",    title = "INSTAGRAM",  description = "Chat IC Instagram." },
        { command = "/an",    title = "ANONIMO",    description = "Chat anonimo." },
        { command = "/fb",    title = "FACEBOOK",   description = "Chat IC Facebook." },
        { command = "/usarboti", title = "Usar Botiquin", description = "Utiliza /usarboti idUsuario para reanimarlo." },
    },

    teclas = {
        { key = "I",     title = "INVENTARIO",    description = "Abrir/cerrar inventario." },
        { key = "T",     title = "CHAT",          description = "Abrir chat del juego." },
        { key = "F11",   title = "MAPA",          description = "Ver ubicaciones del mapa." },
        { key = "Y",     title = "CHAT FACCION",  description = "Hablar con faccion." },
        { key = "K",     title = "VEHICULOS",     description = "Bloquear/Desbloquear." },
        { key = "J",     title = "VEHICULOS",     description = "Encender/Apagar motor." },
        { key = "N",     title = "VEHICULOS",     description = "Freno de mano." },
        { key = "F3/F4", title = "PANEL FACCION", description = "Panel de faccion." },
        { key = "F", title = "SUBIR VEHICULO", description = "Subirse Al Vehiculo Como Conductor." },
        { key = "G", title = "SUBIR VEHICULO COMO COPILOTO", description = "Subirse Al Vehiculo Como Copiloto." },
        { key = ",", title = "SACAR TELEFONO", description = "Sacar El Telefono." },
        { key = "TAB", title = "VER JUGADORES ONLINE", description = "Ver Los Jugadores Online" },
        { key = ".", title = "PANEL DE ANIM", description = "Panel De Animaciones." },
        { key = "F2", title = "NAMETAG", description = "Ocultar o mostrar los nombres. Queda guardado." },
        { key = "F6", title = "SPOTIFY", description = "Escuchar Musica." },
    },

    ubicaciones = {
        {
            image = "assets/UI/job_pizza.png",
            title = "PIZZERO",
            description = "Marca el GPS al trabajo de pizzas.",
            x = 2108.798828125,
            y = -1805.4521484375,
            z = 13.400301933289,
        },

        {
            image = "assets/UI/conce.png",
            title = "CONCESIONARIO",
            description = "Marca el GPS al Concesionario.", -- 1739.7197265625, -1164.197265625, 23.633560180664
            x = 1739.7197265625,
            y = -1164.197265625,
            z = 23.633560180664,
        },

        {
            image = "assets/UI/claro.png",
            title = "CLARO",
            description = "Marca el GPS a Claro.", -- 1425.40234375, -1712.4873046875, 13.3828125
            x = 1425.40234375,
            y =  -1712.4873046875,
            z = 13.3828125,
        },

        {
            image = "assets/UI/driver-license.png",
            title = "PRACTICAR (LICENCIAS)",
            description = "Marca el GPS a sacar tu licencia.", -- 1137.88671875, -1700.947265625, 13.871425628662
            x = 1137.88671875,
            y =  -1700.947265625,
            z = 13.871425628662,
        },



        {
            image = "assets/UI/ropa.png",
            title = "TIENDA ROPA",
            description = "Marca el GPS a sacar tu licencia.", -- 2244.962890625, -1659.962890625, 15.287099838257
            x = 2244.962890625,
            y =  -1659.962890625,
            z =  15.287099838257,
        },

        {
            image = "assets/UI/barber.png",
            title = "W Barber",
            description = "Marca el GPS para tu corte.", --  2075.37109375, -1792.9130859375, 13.546875
            x = 2075.37109375,
            y =  -1792.9130859375,
            z =  13.546875,
        },
    },

    comunidad = {
        {
            image = "assets/UI/comunidad/principal.png",
            title = "Comunidad Principal\nColombia Reals",
            description = "Discord oficial del servidor.\nNormativa, anuncios y soporte.",
            discord = "https://discord.gg/colombiarealsrp",
        },
        {
            image = "assets/UI/comunidad/gobernacion.png",
            title = "Gobernacion",
            description = "Discord de la faccion\nde Gobernacion.",
            discord = "https://discord.gg/dpXU7pGgg",
        },
        {
            image = "assets/UI/comunidad/ejercito.png",
            title = "Ejercito Nacional",
            description = "Discord de la faccion\ndel Ejercito Nacional.",
            discord = "https://discord.gg/teewgSZ68",
        },
        {
            image = "assets/UI/comunidad/policia.png",
            title = "Policia Nacional",
            description = "Discord de la faccion\nde la Policia Nacional.",
            discord = "https://discord.gg/ckWXWem3U",
        },
        {
            image = "assets/UI/comunidad/mecanicos.png",
            title = "Mecanicos",
            description = "Discord de la faccion\nde Mecanicos.",
            discord = "https://discord.gg/3VJEASY8t",
        },
        {
            image = "assets/UI/comunidad/sura.png",
            title = "Sura",
            description = "Discord de la faccion\nSura (salud).",
            discord = "https://discord.gg/pcUb9cJc9",
        },
    },
}
