# API de sanciones (`sanciones_Reals`)

Sistema para crear y consultar sanciones **pendientes**, **aplicadas sin evidencias** y **realizadas**.

> Por ahora las sanciones `pendiente` **no** aplican jail al conectar. Solo se guardan en BD.

---

## Estados

| `estado` | Significado | Jail aplicado |
|----------|-------------|---------------|
| `pendiente` | Creada (web/juego), aún no ejecutada | No |
| `evidencias_pendientes` | Jail ya aplicado (p.ej. `/jail`), falta evidencia | Sí |
| `realizada` | Cerrada / completa (con o sin evidencias) | Según cómo se creó |
| `anulada` | Cancelada (`validez = 0`) | No |

## Orígenes

| `origen` | Quién la creó |
|----------|----------------|
| `juego` | `/jail`, `/sancionpendiente` |
| `web` | Panel / SQL / export MTA |

---

## Tabla MySQL `sanciones`

```sql
sancionID          INT UNSIGNED AUTO_INCREMENT PK
userID             INT            -- cuenta sancionada (wcf1_user.userID)
staffID            INT            -- userID del staff (-1 si web/sistema)
staffResponsable   VARCHAR(128)   -- nombre visible del staff
regla              VARCHAR(255)   -- motivo / razón
validez            INT            -- 1 activa, 0 anulada
estado             VARCHAR(32)    -- pendiente | evidencias_pendientes | realizada | anulada
origen             VARCHAR(16)    -- juego | web
tiempo             INT            -- minutos de jail
evidencias         TEXT NULL      -- URLs / texto libre
notas              TEXT NULL      -- notas internas
fecha              TIMESTAMP      -- creación
```

---

## Opción recomendada para la web: SQL directo

Tu página usa la misma BD (`s9814_scripts_zone`). No hace falta MTA online para **crear** registros.

### 1) Crear sanción **pendiente** (sin jail)

```sql
INSERT INTO sanciones
  (userID, staffID, staffResponsable, regla, validez, estado, origen, tiempo, notas)
VALUES
  (12345, 99, 'Admin Web', 'DM / RK', 1, 'pendiente', 'web', 30, 'Creada desde panel');
```

### 2) Crear sanción **realizada** (historial cerrado)

```sql
INSERT INTO sanciones
  (userID, staffID, staffResponsable, regla, validez, estado, origen, tiempo, evidencias, notas)
VALUES
  (12345, 99, 'Admin Web', 'MG', 1, 'realizada', 'web', 20,
   'https://cdn.ejemplo.com/clip1.mp4', 'Evidencia cargada en panel');
```

### 3) Subir evidencias a un `/jail` ya aplicado

```sql
UPDATE sanciones
SET evidencias = 'https://cdn.ejemplo.com/evidencia.mp4',
    estado = 'realizada',
    notas = 'Evidencia subida desde web'
WHERE sancionID = 55
  AND estado = 'evidencias_pendientes';
```

### 4) Listar pendientes / sin evidencias

```sql
-- Pendientes de aplicar
SELECT * FROM sanciones
WHERE estado = 'pendiente' AND validez = 1
ORDER BY sancionID DESC;

-- Jail hechos que esperan evidencias
SELECT * FROM sanciones
WHERE estado = 'evidencias_pendientes' AND validez = 1
ORDER BY sancionID DESC;

-- De un usuario
SELECT * FROM sanciones
WHERE userID = 12345
ORDER BY sancionID DESC;
```

### 5) Anular

```sql
UPDATE sanciones
SET estado = 'anulada', validez = 0
WHERE sancionID = 55;
```

### Ejemplo PHP (PDO)

```php
<?php
function crearSancionPendiente(PDO $db, int $userID, int $minutos, string $motivo, int $staffID, string $staffName, ?string $notas = null): int {
    $stmt = $db->prepare(
        'INSERT INTO sanciones
          (userID, staffID, staffResponsable, regla, validez, estado, origen, tiempo, notas)
         VALUES (?, ?, ?, ?, 1, \'pendiente\', \'web\', ?, ?)'
    );
    $stmt->execute([$userID, $staffID, $staffName, $motivo, $minutos, $notas]);
    return (int)$db->lastInsertId();
}

function crearSancionRealizada(PDO $db, int $userID, int $minutos, string $motivo, int $staffID, string $staffName, ?string $evidencias = null, ?string $notas = null): int {
    $stmt = $db->prepare(
        'INSERT INTO sanciones
          (userID, staffID, staffResponsable, regla, validez, estado, origen, tiempo, evidencias, notas)
         VALUES (?, ?, ?, ?, 1, \'realizada\', \'web\', ?, ?, ?)'
    );
    $stmt->execute([$userID, $staffID, $staffName, $motivo, $minutos, $evidencias, $notas]);
    return (int)$db->lastInsertId();
}

function adjuntarEvidencias(PDO $db, int $sancionID, string $evidencias, bool $cerrar = true): void {
    $estado = $cerrar ? 'realizada' : 'evidencias_pendientes';
    $stmt = $db->prepare('UPDATE sanciones SET evidencias = ?, estado = ? WHERE sancionID = ?');
    $stmt->execute([$evidencias, $estado, $sancionID]);
}
```

---

## Opción alternativa: exports MTA (servidor online)

Si tu web habla con el server MTA (bridge / ASE / call), resource `sanciones_Reals`:

| Export | Uso |
|--------|-----|
| `createSancion(data)` | Genérico. `data` tabla Lua |
| `createSancionPendiente(userID, tiempo, motivo, staffID, staffName, notas)` | Pendiente |
| `createSancionRealizada(userID, tiempo, motivo, staffID, staffName, evidencias, notas)` | Realizada |
| `createSancionAplicadaSinEvidencia(...)` | Igual que un `/jail` en BD |
| `getSancion(sancionID)` | Una fila |
| `listSanciones({ userID=, estado=, origen=, limit=, offset= })` | Lista |
| `updateSancionEstado(sancionID, estado, { evidencias=, notas= })` | Cambiar estado |
| `marcarEvidenciasSancion(sancionID, evidencias, marcarRealizada)` | Subir evidencia |
| `jailPlayer(player, otherPlayer, tiempo, motivo)` | Jail in-game |
| `jailWeb(...)` / `serverJail(...)` | Alias web → `createSancion` |

### Ejemplo `createSancion` (Lua)

```lua
local id, err = exports.sanciones_Reals:createSancion({
    userID = 12345,
    staffID = 99,
    staffResponsable = "Admin Web",
    regla = "DM",
    tiempo = 30,
    estado = "pendiente", -- o "realizada" | "evidencias_pendientes"
    origen = "web",
    notas = "Desde panel",
    evidencias = nil,
})
```

---

## Comandos in-game

| Comando | Efecto |
|---------|--------|
| `/jail [jugador\|id] [minutos] [razon]` | Aplica jail **ya** y registra `estado = evidencias_pendientes` |
| `/sancionpendiente [jugador\|userID] [minutos] [razon]` | Solo crea `pendiente` (sin jail) |
| `/sanciones [jugador]` | Historial (columna Estado) |
| `/unjail [jugador]` | Saca de jail y anula la sanción activa |

Alias: `/pendientesancion` = `/sancionpendiente`

---

## Flujo típico web + juego

1. Staff crea en web una sanción `pendiente` (SQL o export).
2. Más adelante (fase 2) el server podrá aplicar jail al login leyendo `estado = pendiente`. **Hoy no lo hace.**
3. Si staff usa `/jail` en juego: el jugador entra a jail y el registro queda en `evidencias_pendientes`.
4. En la web se listan `evidencias_pendientes`, se sube clip/foto y se hace `UPDATE ... estado='realizada'`.

---

## Colores en `/sanciones` (cliente)

- Amarillo: `pendiente`
- Naranja: `evidencias_pendientes`
- Verde: `realizada`
- Rojo: `anulada`
