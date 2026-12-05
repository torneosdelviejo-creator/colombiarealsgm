Config = {}

Config.Colores = {
    ventana = {
        fondo = {25, 25, 25, 250},
        borde = {50, 50, 50, 255}
    },
    entrada = {
        fondo = {35, 35, 35, 255},
        borde = {60, 60, 60, 255}
    },
    boton = {
        fondo = {40, 40, 40, 255},
        borde = {70, 70, 70, 255},
        hover = {50, 50, 50, 255}
    },
    tabla = {
        cabecera = {30, 30, 30, 255},
        fila = {25, 25, 25, 200},
        filaAlterna = {30, 30, 30, 200},
        seleccionada = {45, 120, 150, 200}
    }
}

-- ["canal de dc webhook donde llega el logsito de arresto"]
Config.WebhookURL = "https://discord.com/api/webhooks/1473114149499437118/3RRnGvbsuvX0hIVssOMmtOM3lKhFWd6kPwKTK79qet5apnszejCUhRjKaTwFwwa4qQyS"

-- Respaldo si no hay celda libre en carcel-celdas-la-modelo
Config.PosicionCarcel = {3119.3872070312, -2051.6672363281, 11.10781288147, 0, 0}
Config.PosicionSalida = {2846.5625, -1892.2548828125, 10.9296875, 0, 0}

-- Celdas La Modelo (camas + puerta propia por preso)
Config.CeldasLaModelo = {
    interior = 0,
    dimension = 0,
    preferFloor = 0,
}

Config.Comandos = {
    abrir_panel = "arrestar",
    liberar = "liberar"
}

Config.Articulos = {
    {apartado = "1", articulo = "1.1", nombre = "Omitir un Control de Tráfico", plataMulta = 2000000, time = 10},
    {apartado = "1", articulo = "1.2", nombre = "Robo de Vehículo", plataMulta = 1500000, time = 15},
    {apartado = "1", articulo = "1.3", nombre = "Resistencia a la Autoridad", plataMulta = 500000, time = 33},
    {apartado = "1", articulo = "1.4", nombre = "Asalto a Peatones", plataMulta = 300000, time = 20},
    {apartado = "1", articulo = "1.5", nombre = "Robo a Banco", plataMulta = 5000000, time = 55},
    {apartado = "1", articulo = "1.6", nombre = "Conducción Temeraria", plataMulta = 2500000, time = 20},
    {apartado = "1", articulo = "1.7", nombre = "Conducción bajo el Efecto de Sustancias", plataMulta = 1600000, time = 10},
    {apartado = "1", articulo = "1.8", nombre = "Complicidad en delito", plataMulta = 5000000, time = 35},
    {apartado = "1", articulo = "1.9", nombre = "Fuga del Lugar del Accidente", plataMulta = 1800000, time = 12},
    {apartado = "1", articulo = "1.10", nombre = "Conducir sin Licencia", plataMulta = 800000, time = 5},
    
    {apartado = "2", articulo = "2.1", nombre = "Alteración del Orden Público", plataMulta = 1350000, time = 15},
    {apartado = "2", articulo = "2.2", nombre = "Posesión de Arma sin Licencia", plataMulta = 3000000, time = 25},
    {apartado = "2", articulo = "2.3", nombre = "Porte de Arma Ilegal", plataMulta = 4500000, time = 30},
    {apartado = "2", articulo = "2.4", nombre = "Amenazas", plataMulta = 800000, time = 12},
    {apartado = "2", articulo = "2.5", nombre = "Intento de Soborno", plataMulta = 2200000, time = 18},
    {apartado = "2", articulo = "2.6", nombre = "Desacato a la Autoridad", plataMulta = 1000000, time = 10},
    {apartado = "2", articulo = "2.7", nombre = "Obstrucción a la Justicia", plataMulta = 1500000, time = 15},
    {apartado = "2", articulo = "2.8", nombre = "Falsificación de Documentos", plataMulta = 2000000, time = 20},
    {apartado = "2", articulo = "2.9", nombre = "Uso de Identidad Falsa", plataMulta = 1800000, time = 18},
    {apartado = "2", articulo = "2.10", nombre = "Vandalismo", plataMulta = 900000, time = 8},
    
    {apartado = "3", articulo = "3.1", nombre = "Homicidio", plataMulta = 10000000, time = 60},
    {apartado = "3", articulo = "3.2", nombre = "Secuestro", plataMulta = 8000000, time = 50},
    {apartado = "3", articulo = "3.3", nombre = "Tráfico de Drogas", plataMulta = 6000000, time = 45},
    {apartado = "3", articulo = "3.4", nombre = "Asalto a Mano Armada", plataMulta = 5500000, time = 40},
    {apartado = "3", articulo = "3.5", nombre = "Terrorismo", plataMulta = 15000000, time = 90},
    {apartado = "3", articulo = "3.6", nombre = "Intento de Homicidio", plataMulta = 7000000, time = 45},
    {apartado = "3", articulo = "3.7", nombre = "Extorsión", plataMulta = 4000000, time = 35},
    {apartado = "3", articulo = "3.8", nombre = "Lavado de Dinero", plataMulta = 5000000, time = 40},
    {apartado = "3", articulo = "3.9", nombre = "Asociación Ilícita", plataMulta = 6000000, time = 50},
    {apartado = "3", articulo = "3.10", nombre = "Corrupción de Menores", plataMulta = 8000000, time = 55},
    
    {apartado = "4", articulo = "4.1", nombre = "Robo Simple", plataMulta = 500000, time = 8},
    {apartado = "4", articulo = "4.2", nombre = "Robo Agravado", plataMulta = 1500000, time = 20},
    {apartado = "4", articulo = "4.3", nombre = "Hurto", plataMulta = 300000, time = 5},
    {apartado = "4", articulo = "4.4", nombre = "Allanamiento de Morada", plataMulta = 2000000, time = 25},
    {apartado = "4", articulo = "4.5", nombre = "Daños a Propiedad Privada", plataMulta = 800000, time = 10},
    {apartado = "4", articulo = "4.6", nombre = "Usurpación", plataMulta = 2500000, time = 30},
    {apartado = "4", articulo = "4.7", nombre = "Estafa", plataMulta = 1800000, time = 22},
    {apartado = "4", articulo = "4.8", nombre = "Fraude", plataMulta = 2200000, time = 25},
    
    {apartado = "5", articulo = "5.1", nombre = "Posesión de Drogas", plataMulta = 1500000, time = 15},
    {apartado = "5", articulo = "5.2", nombre = "Distribución de Drogas", plataMulta = 4000000, time = 35},
    {apartado = "5", articulo = "5.3", nombre = "Fabricación de Drogas", plataMulta = 6000000, time = 50},
    {apartado = "5", articulo = "5.4", nombre = "Consumo de Drogas en Vía Pública", plataMulta = 500000, time = 5},
    {apartado = "5", articulo = "5.5", nombre = "Venta de Alcohol a Menores", plataMulta = 800000, time = 10}
}

-- ["Faccion Habilitada Para Abrir El Marker :3"]
Config.FaccionPermitida = 1,13

-- ["Configuracion Marker"]

Config.Marker = {
    posicion = {228.0302734375, 114.875, 999.015625 -.7},
    tamano = 1.5,
    tipo = "cylinder",
    color = {0, 100, 255, 100},
    interior = 10,
    dimension = 744
}
