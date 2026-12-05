# ac-anticrash

Resource de servidor para MTA:SA que funciona como **caja negra** frente a crashes provocados por jugadores y aplica **protecciones contra abuso de red** que Lua sí puede ver.

> **Importante:** este resource **no puede evitar** que un paquete malicioso tumbe el servidor. Ese tipo de crash ocurre en el código C++ antes de que Lua se entere. Lo que hace es registrar quién estaba y qué hizo, banear automáticamente a quien coincida con los crashes, y bloquear los vectores de abuso accesibles desde Lua. El arreglo definitivo es parchear el servidor (ver `herramientas/mta-gdb.sh` para obtener el backtrace).

Todo corre del lado del servidor. No tiene script de cliente a propósito: un cliente modificado puede saltarse cualquier detección cliente.

---

## Requisitos

- Servidor MTA:SA **1.6.0 o superior**.
- Permisos de administrador en la ACL (para `addBan` y `kickPlayer`).

---

## Instalación

### 1. Copiar el resource

Copia la carpeta completa a:

```
mods/deathmatch/resources/ac-anticrash/
├── meta.xml
├── server.lua
└── README.md
```

La carpeta `data/` se crea sola la primera vez que arranca.

### 2. Dar permisos en la ACL

Edita `mods/deathmatch/acl.xml` y agrega el resource dentro del grupo `Admin`:

```xml
<group name="Admin">
    <acl name="Admin"></acl>
    <!-- ... objetos existentes ... -->
    <object name="resource.ac-anticrash"></object>
</group>
```

Sin esto, los kicks y bans fallan en silencio (aparece un aviso de permisos en el log del servidor).

### 3. Arrancarlo siempre con el servidor

En `mods/deathmatch/mtaserver.conf`, agrégalo **lo más arriba posible** de la lista de resources, para que esté activo antes que el resto y registre todo desde el inicio:

```xml
<resource src="ac-anticrash" startup="1" protected="0" />
```

Tiene que arrancar automáticamente también después de un crash; si no, no puede analizar la caída anterior.

### 4. (Recomendado) Endurecer `mtaserver.conf`

```xml
<!-- Solo permite element data que el servidor haya declarado como sincronizable desde el cliente -->
<elementdata_whitelisted>1</elementdata_whitelisted>

<!-- Limite de eventos por cliente; al superarlo se dispara onPlayerTriggerEventThreshold -->
<player_triggered_event_interval>1000</player_triggered_event_interval>
<max_player_triggered_events_per_interval>100</max_player_triggered_events_per_interval>
```

Antes de activar `elementdata_whitelisted`, comprueba que tus resources no dependan de que el cliente cree element data arbitrario.

### 5. Verificar

Reinicia el servidor. En la consola o en `server.log` debe aparecer:

```
[ac-anticrash] [2026-10-12 11:00:00] ac-anticrash iniciado
```

---

## Cómo funciona

### Caja negra y detección de crashes

1. Cada 5 segundos guarda en `data/sesion.json` los jugadores conectados (nombre, serial, IP, hora de entrada, si es admin) y una marca de tiempo llamada *latido*.
2. Al detenerse normalmente (apagado del servidor o `stop`/`restart` del resource), marca la sesión como **limpia**.
3. Al arrancar, si la sesión anterior **no** quedó limpia, el servidor se cayó. Entonces:
   - Escribe en el log quién estaba conectado al caer.
   - Marca como **sospechosos** a los jugadores no admin que entraron dentro de `ventana_sospecha` segundos antes del último latido.
   - Suma un *strike* (crash) a cada sospechoso en `data/strikes.json`.
   - **Banea por serial** a quien llegue a `strikes_para_ban`, o directamente si era el único sospechoso y `ban_sospechoso_unico` está activo.

Los bans por serial funcionan aunque el jugador ya no esté conectado.

### Protecciones en vivo

| Detección | Evento de MTA | Setting de acción | Por defecto |
|---|---|---|---|
| Evento inexistente o no remoto disparado por el cliente | `onPlayerTriggerInvalidEvent` | `accion_evento_invalido` | `ban` |
| Spam de eventos por encima del límite del servidor | `onPlayerTriggerEventThreshold` | `accion_spam_eventos` | `kick` |
| Element data con clave > 128 caracteres o valor > `max_elementdata` | `onElementDataChange` | `accion_elementdata_grande` | `kick` (y se cancela) |
| Cliente cambia element data de otro elemento | `onElementDataChange` | `accion_elementdata_ajeno` | `log` |
| Más de `max_comandos_segundo` comandos por segundo | `onPlayerCommand` | `accion_spam_comandos` | `kick` (y se cancela) |

Los jugadores del grupo ACL `Admin` nunca son expulsados ni baneados; solo se registra la detección.

Con `accion_elementdata_ajeno` en `ban` o `kick` el cambio también se cancela. En `log` se permite y solo se registra.

---

## Configuración

Todos los valores están en `meta.xml` y se pueden cambiar desde el panel de admin (pestaña *Resources* → *ac-anticrash* → *Settings*). Los cambios se aplican en caliente, excepto `registrar_eventos_cliente`, que requiere reiniciar el resource.

| Setting | Por defecto | Descripción |
|---|---|---|
| `ventana_sospecha` | `120` | Segundos antes del último latido en los que un jugador que entró se considera sospechoso. |
| `strikes_para_ban` | `2` | Crashes que debe acumular un serial para ser baneado. |
| `ban_sospechoso_unico` | `true` | Banear al instante si solo había un sospechoso en el crash. |
| `accion_evento_invalido` | `ban` | `ban`, `kick` o `log`. |
| `accion_spam_eventos` | `kick` | `ban`, `kick` o `log`. |
| `accion_elementdata_grande` | `kick` | `ban`, `kick` o `log`. |
| `accion_elementdata_ajeno` | `log` | `ban`, `kick` o `log`. |
| `accion_spam_comandos` | `kick` | `ban`, `kick` o `log`. |
| `max_elementdata` | `10000` | Longitud máxima (caracteres) de un valor de element data enviado por un cliente. Las tablas se miden por su JSON. |
| `max_comandos_segundo` | `15` | Comandos máximos por segundo por jugador. |
| `registrar_eventos_cliente` | `true` | Escribe en el log cada evento disparado por un cliente. Clave para identificar el exploit; genera bastante escritura en disco. |
| `dias_ban` | `0` | Duración de los bans en días. `0` = permanente. |

### Configuración inicial recomendada

Durante los primeros días, para no banear jugadores legítimos por errores de otros resources:

```xml
<setting name="*accion_evento_invalido" value="log" />
<setting name="*ban_sospechoso_unico" value="false" />
```

Revisa `data/actividad.log`. Si no aparecen eventos inválidos de jugadores normales, vuelve a poner `ban`.

---

## Archivos generados

Todos dentro de `resources/ac-anticrash/data/`:

| Archivo | Contenido |
|---|---|
| `actividad.log` | Registro cronológico: conexiones, entradas, salidas, eventos de cliente, detecciones, bans y análisis de crashes. Se escribe a disco línea a línea, así que sobrevive al crash. |
| `sesion.json` | Estado de la sesión actual (jugadores conectados, último latido, si se cerró limpio). |
| `strikes.json` | Historial de crashes por serial. |

Las mismas líneas del log también van al `server.log` del servidor con el prefijo `[ac-anticrash]`.

### Ejemplo de log tras un crash

```
[2026-10-12 11:42:05] CONECTANDO Atacante serial=ABCD1234... ip=1.2.3.4
[2026-10-12 11:42:09] ENTRO Atacante (serial=ABCD1234... ip=1.2.3.4)
[2026-10-12 11:42:11] EVENTO onAlgo por Atacante (serial=ABCD1234... ip=1.2.3.4)
                      <-- aqui se cae el servidor -->
[2026-10-12 11:42:40] === El servidor NO se apago limpio. Ultimo latido: 2026-10-12 11:42:10 ===
[2026-10-12 11:42:40]   conectado al caer: Atacante serial=ABCD1234... ip=1.2.3.4 entro_hace=1s admin=false
[2026-10-12 11:42:40]   SOSPECHOSO: Atacante serial=ABCD1234... crashes=1
[2026-10-12 11:42:40] BAN serial=ABCD1234... nombre=Atacante motivo=ac-anticrash: presente en 1 crash(es) del servidor
```

Las últimas líneas antes del crash muestran qué hizo el atacante. Son las que hay que adjuntar junto al backtrace para preparar el parche del servidor.

---

## Mantenimiento

- **Quitar un ban erróneo:** panel de admin → pestaña *Bans* → seleccionar el serial → *Unban*.
- **Reiniciar los strikes:** detén el resource, borra `data/strikes.json` y vuelve a iniciarlo.
- **Rotar el log:** detén el resource, renombra o borra `data/actividad.log` y vuelve a iniciarlo.
- Un `restart ac-anticrash` cuenta como apagado limpio: no dispara el análisis de crash.

---

## Limitaciones

- **No evita el crash.** Solo permite identificar y banear al responsable después.
- **El ban por crash es una deducción.** Si varios jugadores entran justo antes de una caída, puede marcarse a un inocente. Por eso, con varios sospechosos, se exigen `strikes_para_ban` crashes.
- **Cambio de serial.** Un atacante con serial falsificado puede volver a entrar. Combínalo con bans por IP o rango desde el panel de admin si ves que reincide.
- **Eventos inválidos legítimos.** Si algún resource tuyo dispara desde el cliente eventos que el servidor no registró con `addEvent(nombre, true)`, la regla de evento inválido castigará a jugadores normales. Usa `log` hasta confirmarlo.
- **Rendimiento.** Con `registrar_eventos_cliente` activo se escribe una línea por cada evento de cliente. En servidores grandes, desactívalo cuando ya tengas identificado el exploit.

---

## Integración con otros resources

`ac-anticrash` no exporta funciones; se integra solo a través de eventos estándar de MTA. Para que no choque con otros resources:

- Si otro anticheat también maneja `onPlayerTriggerInvalidEvent` o `onPlayerTriggerEventThreshold`, deja la acción de uno de los dos en `log` para no duplicar castigos.
- Si algún resource cambia legítimamente desde el cliente el element data de vehículos u otros elementos, mantén `accion_elementdata_ajeno` en `log`.
- Si un resource envía element data grande a propósito (por ejemplo, tablas serializadas), sube `max_elementdata` o mueve esos datos a `triggerServerEvent` / `triggerLatentServerEvent`.
