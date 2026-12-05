# Arquitectura de optimización cliente (`crp_perf`)

## Objetivo

Cuando muchos resources de `[SISTEMAS]` y `[GM]` enganchan `onClientRender` / `onClientPreRender` a la vez, el costo se **apila en el mismo frame** y baja el FPS aunque cada uno “solo” use 0.5–2% en IPB.

`crp_perf` coordina el trabajo pesado:

1. **Stagger (fases):** cada system tiene un slot estable; con `everyN >= 2` no corren todos el mismo frame.
2. **Throttle:** UI crítica usa `everyN = 1` (cada frame); world FX / listas usan `2` (~30 FPS efectivo).
3. **Attach/detach:** paneles cerrados **no** deben dejar handlers vivos (early-return sigue costando el callback).
4. **Cull por distancia:** no dibujar lo que el jugador no ve.

## Resource

| Path | Rol |
|------|-----|
| `[SISTEMAS]/crp_perf` | Scheduler cliente + exports |

**Arranque:** debe estar **loaded/started antes** (o junto) a HUD, markers, conquistas, etc. En `mtaserver.conf` / `startall`, conviene cerca del inicio de sistemas visuales.

```
start crp_perf
```

No requiere ACL especial.

## API (cliente)

```lua
-- true/false: ¿hacer trabajo pesado este frame?
exports.crp_perf:shouldRun("mi.sistema", everyN)

-- solo throttle global (sin slot)
exports.crp_perf:shouldRunThrottle(everyN)

exports.crp_perf:isNearLocal(x, y, z, maxDist)
exports.crp_perf:dist2ToLocal(x, y, z)
exports.crp_perf:getPhase()       -- 0..5
exports.crp_perf:getFrameIndex()
exports.crp_perf:getStats()       -- debug
```

### Convención de nombres (`shouldRun`)

Usa un string estable por feature:

| Nombre | everyN sugerido | Notas |
|--------|-----------------|-------|
| `hud.main` | 1 | HUD crítico |
| `hud.logo` | **1 (nunca 2+)** | El logo **parpadea** si se salta frames |
| `dx_world_markers` | 1 | iconos/textos mundo (2 parpadeaba) |
| `conquistas.graffiti` | 2 | + cull distancia |
| `target.scan` | 1–2 | pick ya tiene interval ms |
| `objetos.preview` | 1 | solo si panel abierto |

Si `crp_perf` no está running, los callers deben **fallar abierto** (`return true`) para no romper el juego.

### Snippet recomendado (copiar en cada client)

```lua
local function perfShouldRun(name, everyN)
    local res = getResourceFromName("crp_perf")
    if res and getResourceState(res) == "running" then
        local ok, run = pcall(function()
            return exports.crp_perf:shouldRun(name, everyN)
        end)
        if ok then return run and true or false end
    end
    return true -- sin crp_perf: no degradar gameplay
end

addEventHandler("onClientRender", root, function()
    if not perfShouldRun("mi.feature", 2) then return end
    -- trabajo pesado
end)
```

También existe `client/bridge_snippet.lua` en `crp_perf` como referencia (no se incluye solo; cópialo).

## Reglas para sistemas nuevos

1. **Idle-zero (obligatorio):** un early-return en `onClientRender` **sigue apareciendo en IPB**.  
   Sin trabajo útil → `removeEventHandler`. Sin handler = **0%**.  
   Referencia aplicada: `shops` (panel), `RGB` (neón live), `selector` (PreRender hide).
2. **No** registres `onClientRender` permanente para UI cerrada.  
   `addEventHandler` al abrir, `removeEventHandler` al cerrar.
3. World draw (3D materials, markers, graffiti): **distancia** + `shouldRun(..., 2)`.
4. Timers: evita `0–50 ms` en cliente para lógica; preferí `100–300 ms` o event-driven.  
   Un `setTimer(..., 250, 0)` permanente también suma IPB aunque el cuerpo esté vacío.
5. `getElementsByType("player")` sin stream: **prohibido** en render. Usa `root, true` (streamed) o listas propias.
6. Un solo “dueño” de FPS counter / debug draw; no copies `onClientPreRender` de FPS en cada panel.
7. Si el meta usa `.luac`, recompila tras editar `.lua` fuente.

## Qué se optimizó en esta pasada (IPB)

| Resource | Cambio |
|----------|--------|
| `crp_perf` | Nuevo scheduler |
| `shops` | Panel: render solo opening/open/closing. Notify: sin timer 250ms; attach solo con cards |
| `RGB` | Live shader: attach solo con neón ON (panel ya era attach/detach) |
| `selector` | PreRender hide: attach solo open/expecting/lock |
| `tiempo` | Weather interior: sin Render; `onClientElementInteriorChange` |
| `sanciones_Reals` | Contador jail: attach solo con `tjail > 0` |
| `gui` | hint / ventana principal / mecánico progreso / blindaje: attach/detach |
| `items` | PreRender munición solo con arma de fuego; gummy PreRender solo con buff |
| `crp_radio` | `onClientPedsProcessed` solo con walkie en mano / editor |
| `policia/cuerda_c` | Render solo con abseil o vehiclesToWatch (si el script está cargado) |
| `crp_accesorios` | Shop panel render solo abierto |
| `voice` | Iconos chat solo con alguien hablando (+ `show_chat_icon`) |
| `crp_conquistas` graffiti | Cull ~55 m + stagger `everyN=2` |
| `policia` panel | Render/FPS solo con tableta abierta |
| `dx_world_markers` | Stagger `everyN=1` (textos), cull timer 350 ms |
| `crp_objetos` | PreRender idle early-out |
| `crp_barber` | Render shop attach/detach con UI |
| `crp_hud_pro` logo | **Sin stagger** (everyN=1). Saltar frames hace parpadear el logo |
| `crp_avisos` | Ya idle-zero (attach solo panel/ruta) — patrón de referencia |
| `crp_ia_npc` | Walk/combat/loot: sin Render permanente; poll aim solo con arma |
| `crp_tomarehen` | PreRender solo con secuestro / post-release activo |
| `crp_casino` | `useTarget = true` → sin timer E 400ms idle |
| `crp_bolsa_basura` | PreRender solo carry/throw/remote |
| `tab` / `servicio_logros` / `gummy` / `puerta-c4` / mesh | Ya gated — sin cambio |
| `uniformes` | Panel render attach/detach; sin showCursor cada frame |
| `sistema-repartidor` | 1 render unificado solo con job/entrega/peds; recruiter sin `deliveryPed` |
| `crp-handlings` | Timer 50ms solo en vehículo con tick registrado |
| **`crp_misc`** | Ver sección abajo — idle-zero + slots `crp_misc.*` |
| `crp_chat` | RT idle + detach tras fade; slot `crp_chat.main` (everyN=1) |
| `PanelAyuda` | F1 attach/detach; GPS line stagger `everyN=2`; slots documentados |
| `colocar-vip` | Solo server — sin IPB cliente |
| `weaponsBloques` | Quitado model **348** (conflicto con `armas`) |
| `Anun-Faccs` / `logs_npc` / chats facc | OK idle (server o attach ya hecho) |

**Nota IPB:** el total en lista (34→20→14) **baja cuando resources pasan a `-`**. Es el efecto buscado del idle-zero, no un bug.

## `crp_misc` (pack multi-módulo)

Bridge compartido: `[SISTEMAS]/crp_misc/modules/perf_bridge.lua` (`CrpMiscPerf.shouldRun` / `.near`).  
Cargado **primero** en `meta.xml`. Soft-fail si `crp_perf` no corre.

### Consumo variable (1–9% IPB)

Es normal: `crp_misc` agrupa ~40 scripts client. El % sube según contexto:

| Situación | Módulos que activan costo |
|-----------|---------------------------|
| Idle en ciudad lejos de tiendas | Timers 350–600 ms (peaje, cartel, utilidades NPC) — bajo |
| Cerca de tiendas 24/7 | `sistema_robo` labels 3D (solo si hay NPC `storeRobbery:npc` cerca) |
| Conduciendo sin cinto | `vehicle_crash` render + beep (timer 400 ms solo con pitido activo) |
| Robo / alerta PD activa | `sistema_robo` barra progreso + HUD policía |
| Garaje UI abierto | `mrp_garage` render (attach al abrir, detach al cerrar anim) |

**Objetivo idle:** lejos de tiendas, a pie, sin UI → `crp_misc` ~0.3–1% sostenido (timers + stream handlers).

### Slots `crp_perf` en crp_misc

| Slot | everyN | Cuándo corre |
|------|--------|--------------|
| `crp_misc.robo.npc_labels` | **1** | Render attach si NPC tienda ≤25 m |
| `crp_misc.robo.progress` | **1** | Durante robo activo |
| `crp_misc.robo.police_hud` | **1** | Alerta PD post-robo |
| `crp_misc.crash.vehicle` | **1** | En vehículo (eyección/cinto — no usar 2+) |
| `crp_chat.main` | **1** | Chat custom activo (fade/input) |
| `panel_ayuda.main` | **1** | Panel F1 |
| `panel_ayuda.gps_line` | 2 | Línea GPS ubicaciones |
| `panel_ayuda.cambio_pj` | **1** | Countdown cambio PJ |

Módulos que **ya** usan attach/detach idle-zero (sin slot extra): peaje, makechaleco, anti_er, cartel, texto3d, utilidades NPC, pesca, cinematic_tour markers, panels (pd/ejc/cajas/roboj), curar_sura modal/procedure.

### Patrón en módulos nuevos de crp_misc

```lua
-- Al inicio del .lua client (CrpMiscPerf ya cargado por meta)
if CrpMiscPerf and CrpMiscPerf.shouldRun and not CrpMiscPerf.shouldRun("crp_misc.mimodulo", 1) then
    return
end
-- Preferir attach/detach; shouldRun es capa extra cuando el render debe quedar enganchado
```

## `crp_chat`

Resource visual del chat custom. **Ya optimizado** para IPB:

| Patrón | Detalle |
|--------|---------|
| Idle-zero | `detachRender()` cuando chat oculto, fade terminado o sin input |
| RT cache | Mensajes en render target → 1 blit/frame en idle (no redibuja todo) |
| Input | Render solo con input abierto o actividad reciente (`fadeIdleMs`) |
| Avatares | LRU + bake circular bajo demanda; índice nombres solo streamed |
| Timer 8s | Safety net `showChat(false)` (no cada 2s) |

Bridge: `client/perf_bridge.lua` → `CrpChatPerf.shouldRun`.

| Slot | everyN | Cuándo |
|------|--------|--------|
| `crp_chat.main` | **1** | Render activo (fade/input); nunca 2+ (texto parpadea) |

**IPB idle esperado:** `-` o ~0% si no hay mensajes recientes y `alwaysVisible` está off.

Exports usados por PanelAyuda: `drawChatPreviewForPanel`, prefs, `syncAuthChatVisibility`.

## `PanelAyuda` (F1)

| Patrón | Detalle |
|--------|---------|
| Panel F1 | `renderizarPanel` attach al abrir, detach al cerrar animación |
| GPS ubicaciones | Render 3D + timer 1s **solo** con ruta activa |
| Cambio PJ | Render countdown attach solo durante cuenta regresiva |
| Subsecciones | radar/miras/inventario/chat: sin Render propio permanente |
| SQL cooldown | 20s al reabrir F1 (evita spam) |

Bridge: `perf_bridge.lua` → `PanelAyudaPerf.shouldRun`.

| Slot | everyN | Cuándo |
|------|--------|--------|
| `panel_ayuda.main` | **1** | Panel F1 abierto |
| `panel_ayuda.gps_line` | **2** | Línea GPS a ubicación marcada |
| `panel_ayuda.cambio_pj` | **1** | Countdown cambio de personaje |

**IPB idle esperado:** `-` con F1 cerrado y sin GPS activo.

Depende de `colocar-vip` (server) para datos VIP en panel inicio.

**Gráficos (F1 → sección 7):** usa exports de `sz_shaders` (FXAA, SSAO, sombras, **reflejos vehículos**, boost, distancias). Fallback a `shaders-intensive` si el resource nuevo no corre.

## `colocar-vip`

**Solo server** — comandos ACL altos mandos, MySQL `vip_personajes` + `vip_insignias`.  
**Sin scripts client** → **0% IPB cliente**. PanelAyuda lee `vip_colocado` / insignias vía `help:obtenerDatos`.

Exports server: `isPlayerVipColocado`, `getPlayerVipInsignias`, etc.

## `sz_sky` + reloj del servidor

Si ves en F8 alternancia rápida **Día ↔ Golden Hour**, suele ser **dos scripts peleando `setTime`**:

| Resource | Qué hace |
|----------|----------|
| `tiempo` | Día Colombia (&lt;19h): congela a **12:00** |
| `players_auxiliar` | (legacy) sincronizaba hora real cada 60s |

**Fix aplicado:** `players_auxiliar/syncTime` no corre si `tiempo` está started.  
`sz_sky` además: histéresis en fronteras, debounce 8s entre cambios de periodo, `debugPeriod=false` (sin spam F8).

Para debug temporal: en `sz_sky/config.lua` → `debugPeriod = true`.

## Cómo medir

1. Entra in-game, abre IPB (`ipb`).
2. Ordena por `5s.cpu`.
3. **Prueba idle-zero:** lejos de tiendas, sin neón, fuera del selector → `shops` / `RGB` / `selector` deben quedar en `-` o ~0%.
4. Objetivo práctico: ningún sistema visual idle > ~1% de forma sostenida; picos al abrir UI son OK.
5. Debug opcional (F8 / runcode client):

```lua
iprint(exports.crp_perf:getStats())
```

## Checklist al cargar un sistema nuevo

- [ ] ¿Tiene `onClientRender` siempre on? → **attach/detach** (no basta early-return).
- [ ] ¿Dibuja todos los elementos del mundo? → distancia + límite por frame.
- [ ] ¿Comparte el mismo frame que HUD/markers/graffiti? → `shouldRun` con nombre único.
- [ ] ¿Depende de `crp_perf`? → soft (`getResourceFromName`), no tumbar si falta.
- [ ] Documenta el nombre de slot en el comentario del handler.

## Anti-patrones

- `if not activo then return end` **con el handler siempre registrado** (sigue en IPB).
- Varios `onClientRender` en el mismo resource haciendo lo mismo (unir).
- `return` temprano **después** de cálculos caros (cámara, loops, DX).
- Timers que recrean RT/texturas cada tick.
- Hard `<include resource="crp_perf" />` que haga fallar el link si alguien no sube `crp_perf` — preferí soft export.

## Mantenimiento

Al seguir cargando sistemas, **adapta** con el checklist; no hace falta tocar `crp_perf` salvo subir `PHASES` (hoy 6) si hay decenas de features en stagger.

## Auditoría `[SISTEMAS]` (resto subido)

Resources ya revisados en la pasada anterior (bridge/slots o idle-zero documentado):  
`selector`, `SistemaSeteo`, `carcel-celdas-la-modelo`, `colocar-vip`, `cr_puertas_1492`, `cr_target`, `crp_attach`, `crp_avisos`, `crp_barber`, `crp_basurero_pasajero`, `crp_billing`, `crp_bolsa_basura`, `crp_chat`, `crp_hud_pro`, `crp_misc`, `crp_notify`, `crp_objetos`, `crp_options_default`, `crp_progress`, `crp_vehicle_models`, `dx_world_markers`, `newmodels_red`, `panel-interactivo` (client principal), `PanelAyuda`, `Sistema-LoginV3`, `sz_shaders`, `sz_sky`, `txd-callesetc`.

### Fix aplicados en esta pasada (idle-zero)

| Resource | Cambio | IPB idle esperado |
|----------|--------|-------------------|
| `ventanas` | F7 panel: render attach/detach con `panelVisible` | `-` cerrado |
| `sistema_dinerosucio` | Panel lavado + banner zona: attach solo UI/zona activa; poll zona 200 ms | `-` lejos del marker |
| `neon_sistema` (`corte/engine_c`) | PreRender ALS solo si hay vehículos con corte en `tracked` | `-` sin ALS cerca |
| `sistema-paintball` | HUD/lobby/tienda + spect PreRender: attach solo en partida/panel | `-` fuera de paintball |
| `panel-interactivo` (`rcp_c`) | PreRender hold +/- solo con botón mantenido | `-` sim cerrado |
| `crp_inventory` | Hover/drag render ligado al ciclo de `RenderUI` (no permanente) | `-` inventario cerrado |

### OK sin cambio (patrón ya correcto)

| Resource | Notas |
|----------|-------|
| `Sistema-Atm`, `Sistema-Arrestos`, `crp_identify`, `interfaz-f3` | Panel attach/detach |
| `crp_traspaso_vip`, `Phone`, `helip-vision`, `airdrop`, `asaltobarco` | UI attach/detach |
| `crp_miras` | Poll 100 ms + render solo aim/kick/panel |
| `crp_tactical_recoil` | PreRender con early-out barato sin arma/kick |
| `crp_579_pasajero`, `crp_basurero_pasajero` | PreRender solo en editor/pasajero activo |
| `sistema-radarT` | Radar HUD intencional; compose ~30 FPS + pause unfocused |
| `vendedor-porros`, `neon_sistema` (client) | Scan timer + render solo cerca |
| `Usaboti` | Flash/garage icons gated; timer 200 ms zona garage |
| `medico` (`fuegos_c`) | Render muerto attach al morir |
| `LocalizarPlayers` | Wall staff attach/detach |
| `voice` | Radio panels attach; `cDrawIcon.lua` **comentado** en meta |
| `laborpd`, `logs-maleteros`, `acspoof`, `VerificacionDC` | Server / sin render cliente pesado |
| `pAttach` | Librería; usar `crp_attach` en producción (no duplicar) |

### Pendiente menor (bajo impacto o contexto acotado)

| Resource | Qué mirar |
|----------|-----------|
| `crp_inventory` | `onClientKey` / `onClientClick` / `onClientCharacter` aún permanentes con early-return — mover a attach con UI si sube IPB |
| `crp_conceV2` vs `[Etvx]ConcesionarioV2` | No correr los dos; Etvx requiere licencia |
| `neon_sistema` vs `RGB` | Dos sistemas neón; evitar duplicar en mismo veh |
| `sistema-jobs`, `crp_fabricV2`, `produccion-coca`, `roboBank` | Render solo durante minijuego — OK |
| `Manobras`, `llantas`, `crp_carrosTex`, `arenaV2` | Revisar en IPB si se activan en prod |
| `tirocabeza`, `Setskin2`, `cargarPLAYER` | Timers cortos puntuales |
| `mistic_attach` | Legacy; preferir `crp_attach` |

### Conflictos a evitar

1. **`crp_attach` + `pAttach` + `mistic_attach`** — un solo attach engine.
2. **`sistema-radarT` + radar nativo** — PanelAyuda/F1 ya coordina visibilidad.
3. **`sz_sky` + `tiempo`** — no doble `setTime` (fix en `players_auxiliar`).
4. **`newmodels_red`** — un registro por modelo (`crp_vehicle_models` centralizado).

### Orden de arranque sugerido

```
start crp_perf
start newmodels_red
start crp_vehicle_models
start crp_hud_pro
start dx_world_markers
start cr_target
… resto de [SISTEMAS] …
```

### Medición post-subida

1. Idle en ciudad (sin panel, sin job, lejos de markers): IPB `[SISTEMAS]` sumado ideal &lt; ~3–4%.
2. Verificar `-` en: `ventanas`, `sistema_dinerosucio`, `sistema-paintball`, `panel-interactivo` (rcp sim).
3. Con neón/ALS cerca: sube `neon_sistema` — esperado solo con vehículo con upgrade ALS.
