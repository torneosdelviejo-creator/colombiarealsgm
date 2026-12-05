# rp_guard

Anticheat defensivo para servidores RP de MTA:SA. Vigila eventos remotos, element data, economía, movimiento, combate, puntería, vehículos, mundo, integridad del cliente y conexiones. Registra todo con puntuación por jugador, avisa al staff, toma capturas como evidencia y permite bloquear IPs, rangos y seriales antes de que entren al juego.

**Filosofía:** por defecto **solo registra y avisa** (`enforcement = log`). Cada detección suma puntos según su peso y la puntuación decae con el tiempo. Ni siquiera con `enforcement = kick` expulsa por señales estadísticas o manipulables: solo por detecciones *deterministas*, que un cliente legítimo bien configurado no puede producir.

---

## Índice

1. [Requisitos](#requisitos)
2. [Instalación](#instalación)
3. [Configuración de `mtaserver.conf`](#configuración-de-mtaserverconf)
4. [Primer arranque y verificación](#primer-arranque-y-verificación)
5. [Cómo funciona la puntuación](#cómo-funciona-la-puntuación)
6. [Módulos y códigos de detección](#módulos-y-códigos-de-detección)
7. [Configuración](#configuración)
8. [Integración con tu GameMode](#integración-con-tu-gamemode)
9. [Comandos de administración](#comandos-de-administración)
10. [Conexiones, bloqueos y filtro por país](#conexiones-bloqueos-y-filtro-por-país)
11. [Archivos generados](#archivos-generados)
12. [Base de datos MySQL](#base-de-datos-mysql)
13. [Puesta en producción recomendada](#puesta-en-producción-recomendada)
14. [Convivencia con ac-anticrash](#convivencia-con-ac-anticrash)
15. [Limitaciones](#limitaciones)

---

## Requisitos

- Servidor y cliente MTA:SA **1.6.0 o superior**.
- El resource debe estar en el grupo ACL `Admin` (ver instalación).
- `bullet_sync = 1` en `mtaserver.conf` para los módulos de combate y puntería.
- Opcional: MySQL para el histórico de detecciones.
- Opcional: un CSV de geolocalización IPv4 para el filtro por país.

---

## Instalación

### 1. Copiar el resource

```
mods/deathmatch/resources/rp_guard/
├── meta.xml
├── config.lua              <- configuración por defecto y tablas (claves protegidas, reglas, países...)
├── include/guard_events.lua
├── core/                   <- núcleo, configuración, logger, hooks y exports
├── modules/                <- un archivo por módulo de detección
├── client/c_guard.lua      <- telemetría de cliente
├── admin/s_commands.lua    <- comandos /ac*
└── tests/s_selftest.lua    <- /acselftest
```

Las carpetas `logs/`, `data/` y `evidence/` se crean solas.

### 2. ACL

Edita `mods/deathmatch/acl.xml`.

**a) Dar permisos al resource.** Agrégalo al grupo `Admin`:

```xml
<group name="Admin">
    <acl name="Admin"></acl>
    <!-- ... -->
    <object name="resource.rp_guard"></object>
</group>
```

Lo necesita para:

| Función | Uso en rp_guard |
|---|---|
| `addDebugHook` | Reconocer teleports, curas, armas, dinero y reparaciones legítimas que hagan otros resources. Sin esto hay muchos más falsos positivos. |
| `kickPlayer` | Expulsiones con `enforcement = kick` y `/acbloquear`. |
| `takePlayerScreenShot` | Evidencias automáticas y `/acshot`. |
| `xmlLoadFile` en otros resources (`general.ModifyOtherObjects`) | Construir el manifiesto de scripts de cliente para `client_unknown_origin`. |

**b) Dar acceso a los comandos al staff.** Los comandos `/ac*` comprueban el permiso `resource.rp_guard.admin`. Agrega este derecho al ACL de los grupos que deban usarlos (por ejemplo `Admin` y `SuperModerator`):

```xml
<acl name="Admin">
    <!-- ... -->
    <right name="resource.rp_guard.admin" access="true"></right>
</acl>
```

Solo los jugadores con este permiso reciben los avisos en el chat. La consola del servidor siempre tiene acceso.

### 3. Arranque automático

En `mtaserver.conf`, lo más arriba posible de la lista de resources, para que vigile desde el principio y registre las conexiones antes que nada:

```xml
<resource src="rp_guard" startup="1" protected="0" />
```

---

## Configuración de `mtaserver.conf`

Al arrancar, rp_guard revisa `mtaserver.conf` y escribe en el log del servidor un `AVISO` por cada ajuste que debilita la protección. Valores recomendados:

```xml
<!-- Necesario para fire_rate, infinite_ammo, no_damage y todo el módulo aim -->
<bullet_sync>1</bullet_sync>

<!-- El cliente solo puede tocar element data declarado como sincronizable por el servidor -->
<elementdata_whitelisted>1</elementdata_whitelisted>

<!-- Sin varias cuentas simultáneas con el mismo serial -->
<check_duplicate_serials>1</check_duplicate_serials>

<!-- Valida PNG/DFF/TXD de los resources -->
<resource_client_file_checks>1</resource_client_file_checks>

<!-- Otros resources no pueden leer las credenciales MySQL -->
<database_credentials_protection>1</database_credentials_protection>

<!-- Ata las cuentas de admin al serial -->
<auth_serial_groups>Admin</auth_serial_groups>

<!-- Umbral del detector nativo de teleports (onPlayerTeleport). Más de 150 casi no detecta nada -->
<player_teleport_alert>100</player_teleport_alert>

<!-- Flood de eventos: al superarlo se dispara onPlayerTriggerEventThreshold -->
<player_triggered_event_interval>1000</player_triggered_event_interval>
<max_player_triggered_events_per_interval>100</max_player_triggered_events_per_interval>
```

Revisa además que `disableac` esté vacío y que `minclientversion` no acepte clientes antiguos.

Antes de activar `elementdata_whitelisted`, comprueba que tus resources no dependan de que el cliente cree element data arbitrario.

---

## Primer arranque y verificación

1. Reinicia el servidor. En la consola debe aparecer:
   ```
   [rp_guard] iniciado (enforcement=log, hooks=true)
   ```
   Si sale `hooks=false`, el resource no está en el grupo `Admin` del ACL.
2. Ejecuta `/acselftest` en el juego (con el permiso) o `acselftest` en la consola. Debe responder `autotest: N OK, 0 fallos`. El test `K07` falla si los hooks no se pudieron instalar.
3. Revisa los `AVISO mtaserver.conf` del log y corrígelos.
4. Entra con una cuenta del staff y ejecuta `/acstatus`. Debe responder `sin puntuaciones activas`.

---

## Cómo funciona la puntuación

- Cada detección tiene un **código** (por ejemplo `speed`) y un **peso** en puntos (`GuardWeights` en `config.lua`).
- La puntuación del jugador sube con cada detección y **baja `score_decay_per_minute` puntos por minuto** (4 por defecto).
- Al llegar a `notify_score` (15) se avisa por chat a los admins conectados. Hay un enfriamiento de 20 s por jugador y código.
- Al llegar a `evidence_auto_score` (40) se toma una captura de pantalla automática (como máximo una cada 5 min por jugador).
- Las detecciones idénticas en menos de 2 s se agrupan en una sola línea con `repeated=N`.
- Si el jugador pulsó una tecla típica de menú de cheats en el último minuto, se añade `menu_key=...` a sus detecciones como contexto.

### Expulsión

Con `enforcement = kick` se expulsa **solo** si se cumplen las tres condiciones:

1. El código está en `GuardDeterministic`. Por defecto: `invalid_event_not_remote` y `elementdata_protected`.
2. La puntuación alcanza `kick_score` (100 por defecto; con peso 25 son unas 4 detecciones seguidas).
3. El jugador no fue expulsado ya en esta sesión.

rp_guard **no banea automáticamente**. Los bans se hacen a mano con `/acbloquear` o desde el panel de admin.

---

## Módulos y códigos de detección

Cada módulo se activa o desactiva con su setting `*_enabled`. Entre paréntesis, el peso por defecto.

### Eventos (`events_enabled`)

| Código | Peso | Qué detecta |
|---|---|---|
| `invalid_event_not_remote` | 25 | El cliente dispara un evento que existe pero **no es remoto**. Determinista. |
| `invalid_event_missing` | 3 | El cliente dispara un evento que no existe (puede ser un resource mal hecho). |
| `event_flood` | 15 | Supera `max_player_triggered_events_per_interval`. |
| `event_rate_limit` | 2 | Supera el `rate`/`burst` de una regla de evento. |
| `event_source_not_client` | 20 | En una regla `source = "client"`, el `source` no es el propio jugador. |
| `event_source_invalid` / `event_source_other_world` / `event_source_too_far` | 10 / 10 / 8 | Fallos en reglas `source = "near"`. |
| `event_type`, `event_nil`, `event_not_integer`, `event_below_min`, `event_above_max`, `event_too_long`, `event_pattern`, `event_too_many_items`, `event_too_many_args` | 5–12 | Argumentos que no cumplen la regla del evento. |

### ElementData (`elementdata_enabled`)

| Código | Peso | Qué detecta |
|---|---|---|
| `elementdata_protected` | 25 | El cliente cambia una clave de `protected_keys` / `protected_prefixes`. El cambio **se cancela**. También salta con `onPlayerChangesProtectedData` (protección nativa). Determinista. |
| `elementdata_other_player` | 15 | El cliente cambia el element data de **otro jugador** (salvo claves de `client_allowed_keys`). |
| `elementdata_unlisted` | 0 | Primera escritura de cada clave no listada. Solo con `ed_log_unlisted = true`; sirve para inventariar qué claves usa tu GameMode. |

### Economía (`economy_enabled`)

| Código | Peso | Qué detecta |
|---|---|---|
| `gain_rate` | 15 | Ganancias en una ventana de 60 s por encima del límite. El log incluye el resource, archivo y línea que originó la mayor parte (`top_origin`). |
| `gain_spike` | 3 | Una única ganancia mayor que `eco_single_alert`. |

El dinero GTA (`givePlayerMoney` / `setPlayerMoney`) se cuenta solo mediante hooks. Las monedas e ítems propios del GameMode necesitan `trackCurrency` / `trackItem` (ver [integración](#integración-con-tu-gamemode)).

### Movimiento (`movement_enabled`)

| Código | Peso | Qué detecta |
|---|---|---|
| `speed` | 12 | Distancia horizontal entre muestras superior a la velocidad máxima del estado (a pie, jetpack, vehículo según su handling, avión, helicóptero), con margen por ping. |
| `fly` | 12 | Subida vertical a pie imposible. |
| `teleport_native` | 10 | Detector nativo de MTA (`onPlayerTeleport`) sin teleport legítimo del servidor. |

Se ignoran jugadores muertos, congelados, adjuntos, en tren, con pérdida de paquetes alta o dentro de una ventana de gracia. Hace falta `mv_strikes` infracciones en `mv_window_ms`. Con `mv_setback = true` devuelve al jugador a la última posición válida.

### Combate (`combat_enabled`)

| Código | Peso | Qué detecta |
|---|---|---|
| `health_over_max` / `armor_over_max` | 20 / 20 | Vida o chaleco por encima del máximo posible. |
| `health_regen` / `armor_regen` | 8 / 8 | Subidas sin cura del servidor. Requiere hooks. |
| `fire_rate` | 15 | Disparos por segundo por encima de `max_shots_per_second` × tolerancia. Requiere `bullet_sync`. |
| `infinite_ammo` | 12 | La munición total no baja tras varios disparos. |
| `weapon_not_granted` | 20 | Arma en mano que ningún script del servidor entregó. Requiere hooks. |
| `no_damage` | 10 | Recibe muchos impactos según los tiradores, pero nunca reporta daño (godmode). |

### Puntería (`aim_enabled`, requiere `bullet_sync = 1`)

| Código | Peso | Qué detecta |
|---|---|---|
| `aim_other_world` | 20 | Impacto a una víctima en otra dimensión o interior. |
| `aim_out_of_range` | 15 | Impacto más allá del alcance del arma. |
| `aim_hit_mismatch` | 10 | El punto final del disparo está lejos de la víctima (silent aim). |
| `aim_headshot_ratio` | 8 | Proporción de daño a la cabeza anómala. |
| `aim_accuracy` | 8 | Precisión por encima de un valor absoluto o de la media del servidor + 3σ. |
| `aim_off_angle` | 8 | Muchos impactos con el tirador mirando en otra dirección. |
| `aim_window` | 0 | Resumen estadístico de cada ventana de 100 disparos, para histórico. |

Las tres primeras son señales fuertes con contador de infracciones; las estadísticas son débiles y solo orientan la revisión.

### Vehículos (`vehicles_enabled`)

| Código | Peso | Qué detecta |
|---|---|---|
| `locked_vehicle_enter` | 5 | Intentos repetidos de entrar en un vehículo cerrado. Con `vh_block_locked = true` la entrada **se cancela siempre**. |
| `vehicle_repair` | 12 | La salud del vehículo sube sin `fixVehicle` / `setElementHealth` / respawn. Requiere hooks. |

### Mundo y proyectiles (`world_enabled`)

| Código | Peso | Qué detecta |
|---|---|---|
| `world_property` | 20 | El cliente activa una propiedad especial (`hovercars`, `aircars`, `extrajump`...) desactivada en el servidor. Con `world_resync_property` se reaplica el valor del servidor. |
| `projectile_no_weapon` | 15 | Proyectil creado a pie sin el arma correspondiente. **Se cancela.** |
| `projectile_flood` | 15 | Más de `proj_max_per_second` proyectiles por segundo. Los sobrantes **se cancelan**. |

### Anticheat nativo (`acinfo_enabled`)

| Código | Peso | Qué detecta |
|---|---|---|
| `ac_detected` | 3 | Lista de detecciones del AC nativo (`onPlayerACInfo`). |
| `ac_d3d9` | 1 | `d3d9.dll` personalizada. |
| `ac_modinfo` | 0 | Archivos del juego modificados (registro). |
| `ac_mod_blacklisted` | 8 | Archivo modificado incluido en `mod_blacklist`. |
| `ac_no_reply` | 4 | No responde a `resendPlayerACInfo` (algunos cheats filtran estos paquetes). |

### Cliente (`client_enabled`)

Telemetría de `client/c_guard.lua`. Pesa poco porque el cliente puede manipularse; su valor está en detectar que alguien neutraliza el anticheat.

| Código | Peso | Qué detecta |
|---|---|---|
| `client_menu_key` | 1 | Tecla típica de menú de cheats (`menu_keys`) fuera del chat y la consola. Se avisa al staff como mucho cada 5 min. |
| `client_debughook` | 20 | Otro código registra debug hooks (fuera de `client_debughook_whitelist`). |
| `client_loadstring` | 2 | Uso de `loadstring` / `load` (fuera de `client_loadstring_whitelist`). |
| `client_string_code` | 8 | Funciones vigiladas llamadas desde código cargado como texto. |
| `client_unknown_origin` | 12 | Funciones vigiladas llamadas desde un archivo que no está en el `meta.xml` de su resource. |
| `client_handler_blocked` / `client_hook_dead` | 20 / 15 | El handler de teclas o el hook de integridad fueron eliminados. |
| `client_heartbeat_missing` | 8 | Dejan de llegar los latidos del cliente. |
| `client_heartbeat_replay` / `client_heartbeat_invalid` | 10 / 10 | Latidos repetidos, con token falso o mal formados. |
| `client_resource_missing` | 10 | El script de cliente nunca arrancó (2 min tras entrar). |

### Evidencias (`evidence_auto_screenshot`)

Capturas JPG en `evidence/` con `takePlayerScreenShot`: automáticas al llegar a `evidence_auto_score` o manuales con `/acshot`. Si el jugador tiene la subida de capturas desactivada o el juego minimizado, se registra `screenshot_disabled` o `screenshot_minimized` (peso 0). Un overlay externo de un cheat puede no salir en la captura.

---

## Configuración

Hay dos niveles.

### Settings (en caliente)

Cualquier valor escalar de `GuardDefaults` (en `config.lua`) se puede sobrescribir con un `<setting>` del mismo nombre en `meta.xml` o desde el panel de admin (*Resources* → *rp_guard* → *Settings*). Los cambios **se aplican sin reiniciar**. Usa siempre valores en texto: `"true"`, `"15"`, `"log"`.

Los pesos se sobrescriben con `weight_<codigo>`:

```xml
<setting name="#weight_speed" value="20" />
<setting name="#weight_client_menu_key" value="0" />
```

Settings principales:

| Setting | Por defecto | Descripción |
|---|---|---|
| `enforcement` | `log` | `log`: solo registra y avisa. `kick`: además expulsa en detecciones deterministas. |
| `notify_score` | `15` | Puntuación a partir de la cual se avisa al staff. |
| `kick_score` | `100` | Puntuación para expulsar (solo con `kick`). |
| `score_decay_per_minute` | `4` | Puntos que se restan por minuto. |
| `debug_hooks` | `true` | Hooks de funciones del servidor. Desactivarlo aumenta los falsos positivos. |
| `*_enabled` | `true` | Activa cada módulo: `events`, `elementdata`, `economy`, `movement`, `combat`, `vehicles`, `acinfo`, `aim`, `world`, `client`, `conn`. |
| `evidence_auto_screenshot` | `true` | Capturas automáticas. |
| `evidence_auto_score` | `40` | Puntuación que dispara la captura automática. |
| `eco_money_gain_limit` | `50000` | Dinero GTA por minuto antes de avisar. |
| `eco_single_alert` | `100000` | Transacción única que se registra. |
| `mv_foot_speed` | `16` | Velocidad máxima a pie (m/s). |
| `mv_strikes` | `3` | Infracciones de movimiento necesarias para registrar. |
| `mv_setback` | `false` | Devolver al jugador a la última posición válida. |
| `cb_godmode_enabled` | `true` | Detección `no_damage`. |
| `vh_block_locked` | `true` | Cancelar la entrada a vehículos cerrados. |
| `conn_block_custom_clients` | `true` | Rechazar clientes compilados por su cuenta. |
| `conn_flood_max` | `5` | Conexiones por IP por minuto antes de bloquear 15 min. |
| `geo_mode` | `block` | `off`, `block` o `allow` (ver [filtro por país](#filtro-por-país)). |
| `db_enabled` | `false` | Registrar en MySQL. |

El resto de umbrales (tolerancias, ventanas, aim, cliente, evidencias) están documentados en `config.lua`.

### Tablas de `config.lua` (requieren reiniciar el resource)

| Tabla | Para qué sirve |
|---|---|
| `GuardTables.event_rules` | Reglas de validación para eventos remotos de otros resources. |
| `GuardTables.protected_keys` / `protected_prefixes` | Claves de element data que solo el servidor puede escribir. Quita el prefijo `rpgtest:` en producción si no usas `rp_guard_tests`. |
| `GuardTables.client_allowed_keys` | Claves que tu GameMode escribe legítimamente desde el cliente. |
| `GuardTables.gain_limits` | Límites de ganancia por moneda o ítem concretos. |
| `GuardTables.max_shots_per_second` | Cadencia máxima por arma. Calíbrala en un servidor de pruebas. |
| `GuardTables.ignored_weapons` | Armas que no se comprueban en `weapon_not_granted`. |
| `GuardTables.mod_blacklist` | Archivos modificados del juego que suman peso. |
| `GuardTables.world_guarded_properties` | Propiedades especiales del mundo vigiladas. |
| `GuardTables.menu_keys` | Teclas típicas de menús de cheats. |
| `GuardTables.client_loadstring_whitelist` / `client_debughook_whitelist` | Resources de cliente que usan `loadstring` o `addDebugHook` legítimamente (por ejemplo `dgs`, `runcode`). |
| `GuardTables.geo_block_countries` / `geo_allow_countries` | Países (ISO 3166-1 alfa-2) para el filtro geográfico. |
| `GuardDeterministic` | Códigos que pueden provocar expulsión. Añade solo códigos imposibles para un cliente legítimo. |

---

## Integración con tu GameMode

rp_guard funciona sin tocar el GameMode gracias a los hooks. Para eliminar falsos positivos y proteger tus sistemas, integra estos puntos.

### 1. Proteger element data sensible

En `config.lua`:

```lua
protected_keys = { "money", "bank", "adminlevel", "faction", "job", "level", "account:id" },
protected_prefixes = { "acc:", "char:" },
```

Mejor todavía, usa la protección nativa de MTA 1.6 al escribirlas desde el servidor. El paquete se descarta antes de llegar a Lua y rp_guard lo registra igual:

```lua
setElementData(player, "money", 5000, "broadcast", "deny")
```

### 2. Validar tus eventos remotos

**Opción A (recomendada): `GuardEvent` dentro de tu resource.** Copia `include/guard_events.lua` a tu resource y cárgalo antes de tus scripts:

```xml
<script src="guard_events.lua" type="server" />
<script src="banco.lua" type="server" />
```

```lua
GuardEvent("banco:retirar", {
    rate = 1, burst = 3,                -- llamadas/segundo y ráfaga máxima por jugador
    source = "client",                  -- "client" (source == client) | "near" | "any"
    args = {
        { type = "number", min = 1, max = 1000000, int = true },
        "?string",                      -- "?" = opcional
    },
}, function(cantidad, nota)
    -- solo se ejecuta si la llamada es válida; client y source siguen disponibles
end)
```

Tipos: `any`, `number`, `string`, `boolean`, `table`, `element`, `player`, `vehicle`. Restricciones: `number` (`min`, `max`, `int`), `string` (`maxLen`, `pattern`), `table` (`maxItems`). Con `strictCount = true` se rechazan argumentos de más. Las llamadas inválidas no ejecutan el handler y se reportan a rp_guard (o al log del servidor si rp_guard no está corriendo).

**Opción B: reglas observadas en `config.lua`,** sin tocar el otro resource:

```lua
event_rules = {
    ["banco:retirar"] = {
        resource = "gm_banco",
        rate = 1, burst = 3,
        source = "client",
        args = { { type = "number", min = 1, max = 1000000, int = true } },
    },
},
```

rp_guard registra la infracción y llama a `cancelEvent()`, pero el handler del otro resource **se sigue ejecutando** salvo que compruebe `wasEventCancelled()`. Por eso la opción A es más segura.

### 3. Exports (solo servidor)

| Export | Cuándo usarlo |
|---|---|
| `allowTeleport(player, ms)` | Antes de mover al jugador por medios que los hooks no ven. |
| `grantGrace(element, tipo, ms)` | Ventana de gracia. Tipos: `"move"`, `"health"`, `"armor"`, `"ammo"`, `"nodamage"` (jugador) y `"vhealth"` (vehículo). |
| `registerWeapon(player, weaponId)` | Si entregas armas por un método que no sea `giveWeapon`. |
| `registerVehicleRepair(vehicle)` | Si reparas vehículos sin `fixVehicle` / `setElementHealth`. |
| `trackCurrency(player, moneda, cantidad, motivo)` | Cada vez que un jugador **gana** una moneda propia (banco, fichas...). |
| `trackItem(player, itemId, cantidad, motivo)` | Cada vez que un jugador **gana** ítems de inventario. |
| `flag(player, modulo, codigo, peso, detalles)` | Registrar detecciones propias de tu GameMode. |
| `getScore(player)` | Puntuación actual. |
| `resetScore(player)` | Reiniciar puntuación y contadores. |

Ejemplos:

```lua
exports.rp_guard:allowTeleport(player, 5000)
setElementPosition(player, x, y, z)

exports.rp_guard:trackCurrency(player, "banco", 2500, "nomina")
exports.rp_guard:trackItem(player, "materiales", 10, "mina")

exports.rp_guard:flag(player, "tienda", "precio_manipulado", 20, { item = itemId, precio = precio })
```

Llama a `trackCurrency` / `trackItem` solo con ganancias (cantidad positiva); las pérdidas se ignoran. El motivo y el resource que llama aparecen en `top_origin` cuando salta `gain_rate`, así que usa motivos descriptivos.

### 4. Escuchar detecciones

Evento de servidor `onGuardDetection` (`source` = jugador):

```lua
addEventHandler("onGuardDetection", root, function(module, code, weight, score, details)
    if score >= 80 then
        -- enviar a Discord, a tu panel web, etc.
    end
end)
```

---

## Comandos de administración

Requieren `resource.rp_guard.admin`; en la consola del servidor van sin `/`.

| Comando | Descripción |
|---|---|
| `/acstatus [jugador]` | Top 10 de puntuaciones, o detalle de un jugador con sus últimas 10 detecciones. |
| `/aclog [n]` | Últimas `n` detecciones del servidor (máx. 20). |
| `/acwatch` | Activa o desactiva los avisos en tu chat. |
| `/acreset <jugador>` | Pone la puntuación a 0 y reinicia contadores. |
| `/acaim <jugador>` | Estadísticas de puntería (sesión y ventana actual) frente a la media del servidor. |
| `/acshot <jugador>` | Captura de pantalla del jugador en `evidence/`. |
| `/acflush` | Fuerza la escritura de logs pendientes (archivo y MySQL). |
| `/acbloquear <ip\|ip/rango\|serial\|jugador> [minutos] [motivo]` | Bloquea la conexión. `0` minutos = permanente. Un jugador conectado se bloquea por serial y se expulsa. |
| `/acdesbloquear <ip\|ip/rango\|serial>` | Quita un bloqueo. |
| `/acbloqueos` | Bloqueos activos. |
| `/acconexiones [n]` | Últimas `n` líneas del registro de conexiones (máx. 30). |
| `/acpais <jugador\|ip>` | País de un jugador o IP. |
| `/acgeoexcepcion <serial\|jugador>` | Admite (o retira) un serial aunque su país esté filtrado. |
| `/acgeoestado` | Modo geo, rangos cargados y número de excepciones. |
| `/acgeorecargar` | Vuelve a leer `data/geoip.csv`. |
| `/acselftest` | Pruebas internas del resource. |

---

## Conexiones, bloqueos y filtro por país

Módulo `conn_enabled`. Todo se decide en `onPlayerConnect`, **antes** de que el jugador entre al juego.

### Registro forense

Cada conexión, rechazo, entrada y salida se escribe al momento en `logs/conexiones.log`, forzando la escritura a disco. Al superar `conn_log_max_kb` (5 MB) se renombra a `.old` al arrancar.

### Detección de caídas

Un archivo marcador (`data/en_marcha.txt`) se actualiza cada 30 s y se borra al parar el resource. Si sigue ahí al arrancar, el servidor murió (crash o kill). Entonces se genera `logs/caida_<fecha>.log` con las últimas 40 conexiones y se muestran en la consola. Sirve para saber quién estaba entrando cuando se cayó el servidor.

### Rechazos automáticos

| Motivo en el log | Causa |
|---|---|
| `rafaga_conexiones` | Más de `conn_flood_max` conexiones por IP en un minuto. Bloqueo temporal de `conn_flood_block_minutes` (15). |
| `bloqueado:<motivo>` | IP, rango CIDR o serial en la lista de bloqueo (`/acbloquear`). |
| `pais:<código>` | Filtro por país. |
| `version_malformada` | Cadena de versión con formato no oficial (`conn_block_bad_version`). |
| `cliente_compilado` | Cliente compilado por su cuenta, build tipo 1 (`conn_block_custom_clients`). |

Si lo que tumba el servidor llega antes de `onPlayerConnect`, ningún script puede frenarlo: usa las IPs del registro para bloquearlas en el firewall o el anti-DDoS del hosting.

### Filtro por país

1. Descarga una base de datos IPv4 por país en CSV:
   - [DB-IP IP to Country Lite](https://db-ip.com/db/download/ip-to-country-lite) (licencia CC BY 4.0), o
   - [IP2Location LITE DB1](https://lite.ip2location.com/).
2. Descomprímela y súbela como `rp_guard/data/geoip.csv`. El formato se detecta solo y las líneas IPv6 se ignoran.
3. Ejecuta `/acgeorecargar` (o reinicia el resource). La carga es incremental y no congela el servidor; el log indica cuántos rangos se cargaron.
4. Elige el modo con el setting `geo_mode`:
   - `off`: solo registra el país.
   - `block`: rechaza los países de `geo_block_countries`.
   - `allow`: solo admite los de `geo_allow_countries` (por defecto, hispanohablantes, Brasil y EE. UU.).

Las IPs sin país conocido (red local, rangos sin asignar) siempre se admiten. Para dejar pasar a un jugador concreto de un país filtrado: `/acgeoexcepcion <serial>`.

**Ojo:** `geo_mode` viene en `block` por defecto. Mientras no exista `data/geoip.csv` no filtra nada, pero en cuanto subas el CSV empezará a rechazar los países de `geo_block_countries`. Revisa esa lista antes.

---

## Archivos generados

Todos dentro de `resources/rp_guard/`:

| Archivo | Contenido |
|---|---|
| `logs/rp_guard.log` | Todas las detecciones: `fecha [modulo/codigo] nombre acc= serial= ip= +peso score= detalles`. Se vuelca a disco cada `log_flush_ms` (10 s) y al parar. |
| `logs/conexiones.log` | Conexiones, rechazos, entradas, salidas, bloqueos. Escritura inmediata. |
| `logs/conexiones.log.old` | Rotación del anterior. |
| `logs/caida_<fecha>.log` | Informe de cada cierre inesperado. |
| `data/bloqueos.json` | Lista de bloqueo persistente. |
| `data/geo_excepciones.json` | Seriales exentos del filtro por país. |
| `data/geoip.csv` | Base de datos de países (la subes tú). |
| `data/en_marcha.txt` | Marcador de servidor vivo. No lo borres a mano. |
| `evidence/<fecha>_<serial>.jpg` | Capturas de pantalla. |

Las detecciones con peso mayor que 0 también se escriben en `server.log` con el prefijo `[rp_guard]`.

---

## Base de datos MySQL

1. Crea la base de datos y un usuario con permiso para crear tablas e insertar.
2. Configura los settings (los `@db_*` son privados y no se ven desde otros resources):
   ```xml
   <setting name="#db_enabled" value="true" />
   <setting name="@db_host" value="127.0.0.1" />
   <setting name="@db_port" value="3306" />
   <setting name="@db_name" value="mta" />
   <setting name="@db_user" value="mta" />
   <setting name="@db_password" value="tu_contraseña" />
   <setting name="#db_table" value="rp_guard_log" />
   ```
3. Reinicia el resource. La tabla se crea sola, con índices por serial, cuenta, fecha y código.

Las inserciones se agrupan en lotes y se envían cada `log_flush_ms`. Si la conexión falla, se sigue registrando en archivo.

Consulta útil:

```sql
SELECT serial, account, name, SUM(weight) AS puntos, COUNT(*) AS detecciones
FROM rp_guard_log
WHERE created_at > NOW() - INTERVAL 7 DAY AND weight > 0
GROUP BY serial, account, name
ORDER BY puntos DESC
LIMIT 20;
```

---

## Puesta en producción recomendada

1. **Semana 1, solo observación.** Deja `enforcement = log` y revisa `/aclog`, `/acstatus` y `logs/rp_guard.log` a diario.
2. **Calibra los falsos positivos:**
   - Saltos de `speed` o `fly` en zonas concretas: algún script tuyo mueve jugadores sin `setElementPosition`. Usa `allowTeleport`.
   - `weapon_not_granted`, `health_regen`, `vehicle_repair`: un script entrega armas, cura o repara por un medio que los hooks no ven. Usa `registerWeapon`, `grantGrace` o `registerVehicleRepair`.
   - `fire_rate` con armas legítimas: ajusta `max_shots_per_second`.
   - `invalid_event_missing` frecuente: algún resource tuyo dispara eventos que el servidor no registró. Arréglalo antes de pensar en kicks.
   - `client_loadstring` / `client_debughook` de un resource conocido: añádelo a la whitelist.
3. **Protege tus claves y eventos:** rellena `protected_keys` y migra tus eventos sensibles a `GuardEvent`.
4. **Activa kicks:** cuando `invalid_event_not_remote` y `elementdata_protected` no aparezcan en jugadores legítimos, pon `enforcement = kick`.

---

## Convivencia con ac-anticrash

Ambos resources pueden correr juntos y se complementan: rp_guard detecta trampas de juego y gestiona conexiones; ac-anticrash banea automáticamente por coincidencia con crashes. Para que no se pisen:

- Los dos manejan `onPlayerTriggerInvalidEvent` y `onPlayerTriggerEventThreshold`. Deja la acción de ac-anticrash en `log` para esos casos, o rp_guard sin kick, para no duplicar castigos.
- Los dos detectan cierres inesperados. ac-anticrash banea sospechosos; rp_guard genera el informe `caida_*.log` con las conexiones. Usa ambos registros juntos al investigar una caída.

---

## Limitaciones

- **No banea solo.** Expulsa como mucho; los bans son manuales.
- **No evita crashes del servidor** causados por paquetes malformados: eso ocurre en el código C++ antes de que Lua reaccione.
- **Las señales del cliente se pueden falsificar.** Un cliente modificado puede mentir en la telemetría; por eso pesan poco y nunca expulsan.
- **Las estadísticas de puntería orientan, no prueban.** Revisa siempre con `/acaim`, `/acshot` y grabaciones antes de sancionar.
- **Sin hooks** (`hooks=false`) aumentan mucho los falsos positivos en combate, vehículos y economía.
- **Filtro por país solo IPv4.** Las IPs sin país conocido siempre pasan, y una VPN lo salta.
- **Las capturas** no muestran overlays externos y fallan si el jugador tiene desactivada la subida de capturas o el juego minimizado.
