-- =============================================================================
-- Marcar facciones como ilegales (tipo "mafia" = 3 en [GM]/factions/factions.lua)
-- Tabla: factions | Columna: factionType
-- Ejecutar en MySQL/MariaDB (phpMyAdmin, HeidiSQL, consola mysql, etc.)
-- Después: reiniciar el recurso "factions" o el servidor para recargar datos.
-- =============================================================================

UPDATE factions
SET factionType = 3
WHERE factionID IN (
    28,  -- FARC
    35,  -- Los Extraditables
    36,  -- Clan Del Golfo
    40,  -- Combo Raton
    41,  -- Family Brazuca
    42,  -- ELN
    43,  -- Los Js
    44,  -- 24K
    45,  -- NDregetha
    49,  -- Clan Villa Aurea
    51,  -- Warriors
    52,  -- Los Yakuza
    53,  -- Familia Gotti
    54,  -- Mafia Shelby
    56,  -- Comuna 13
    57   -- Cartel De Sinaloa
);

-- Comprobar resultado (opcional):
-- SELECT f.factionID, f.factionType, g.groupName
-- FROM factions f
-- LEFT JOIN wcf1_group g ON f.groupID = g.groupID
-- WHERE f.factionID IN (28,35,36,40,41,42,43,44,45,49,51,52,53,54,56,57);
