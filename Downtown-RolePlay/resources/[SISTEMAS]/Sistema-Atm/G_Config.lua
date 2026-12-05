Config = {}

Config.ModelosCajeros = {2942, 2618}

Config.DistanciaInteraccion = 3.5

Config.NombreBanco = "Banco"

Config.Colores = {
    Principal = {0, 150, 255}, 
    Fondo = {25, 25, 25, 250}, 
    BarraLateral = {35, 35, 35, 255},
    Acento = {255, 212, 0}, 
    Azul = {0, 131, 202},
    Texto = {255, 255, 255},
    Desvanecido = {160, 160, 160},
    Positivo = {46, 204, 113},
    Negativo = {231, 76, 60},
    Borde = {255, 255, 255, 35} 
}

Config.AjustesUI = {
    AnchoBorde = 1.6,
    RadioEsquina = 15
}

Config.CantidadesRapidas = {100000000, 50000000, 10000000}
Config.Datos = {
    DineroBanco = "banco",
    DineroEfectivo = "money", 
    Transacciones = "atm:transactions"
}

Config.Pestanas = {
    {id = "dashboard", nombre = "Dashboard", icono = "Dashboard"},
    {id = "deposit", nombre = "Depositar", icono = "Deposito"},
    {id = "withdraw", nombre = "Retirar Efectivo", icono = "Retiro"},
    {id = "transactions", nombre = "Historial", icono = "Dashboard"},
    {id = "robbery", nombre = "Robar Cajero", icono = "Robo"},
}

Config.Robo = {
    TiempoEspera = 30 * 60 * 1000,
    RecompensaMinima = 50000,
    RecompensaMaxima = 5000000,
    PoliciaRequerida = 3,
    FaccionesPolicia = {1},
    PasosHackeo = {
        "INITIATING SYSTEM EXPLOIT...",
        "OVERRIDING BANK FIREWALL (BLOCK 0x7F)...",
        "BYPASSING SECURE PROTOCOLS...",
        "DECRYPTING TRANSACTION LEDGERS...",
        "INJECTING MALWARE INTO VAULT CONTROLLER...",
        "EXTRACTION OF CASH IN PROGRESS...",
    }
}

Config.Seguridad = {
    TiempoEntreTransacciones = 1000,
    MontoMaximoTransaccion = 999999999,
    MontoMinimoTransaccion = 1
}
