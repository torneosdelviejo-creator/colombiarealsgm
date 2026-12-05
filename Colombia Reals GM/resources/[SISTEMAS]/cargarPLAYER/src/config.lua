--[[
    Configuración de licencia para validación IP.
    Completa license_key, port y user_id con tus datos.
    product_id e ip se obtienen automáticamente desde el código.
]]

LicenseConfig = {
    license_key = "MTA-5483-6A8C-4C08",  -- Tu licencia
    port = 22003,                          -- Puerto del servidor
    user_id = "fe5646eb-13f6-11f1-bf32-78e8d4b0ed89",  -- Tu user_id en el backend
}

-- Ajustes de red/rendimiento (solo servidor)
CarryConfig = {
    animationBroadcastRange = 80,   -- metros: animaciones solo a jugadores cercanos
    meBroadcastRange = 30,          -- metros: mensajes /me del cinturón
    distanceCheckMs = 1500,         -- verificar distancia/vida al cargar
    healthCheckMs = 3000,           -- revisión global de heridos en suelo
    weaponEnforceMs = 2000,         -- bloqueo de armas en vehículo mientras carga
    damageHealthDebounceMs = 300,   -- evitar ráfagas de timers tras daño
    rotationSyncMs = 200,           -- sync de rotación del cargado (antes 50 ms)
    rotationMinDelta = 2,           -- grados mínimos antes de reenviar rotación
}
