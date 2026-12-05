-- ModelosPack: reemplazos de modelos que antes eran resources sueltos en [MAPEOS]
-- enabled = false -> no se reemplaza ese grupo. Tras cambiar: restart modelosPack
-- Rutas relativas a models/<carpeta>/
--   txd, dff, col  : archivos (col opcional)
--   alpha          : alphaTransparency en engineReplaceModel
--   filtering      : filtering del TXD (por defecto true)
--   lod            : engineSetModelLODDistance
-- unique: modelos que solo cambian UN objeto concreto (no todas las copias del modelo base).
--   base           : modelo del objeto en el mapa; se clona en un ID libre (engineRequestModel)
--   at             : x, y, z del objeto y radius de búsqueda; solo los objetos 'base' dentro del radio cambian

ModelsConfig = {
    -- Casa Simon (CE_safeground 13816 en 1336.30, -643.90, 105.8; los demás 13816 quedan igual)
    ["casa-simon"] = {
        enabled = true,
        unique = {
            {
                base = 13816, txd = "casa_simon.txd", dff = "casa_simon.dff", col = "casa_simon.col", lod = 500, alpha = true,
                at = { x = 1336.2998, y = -643.90039, z = 105.8, radius = 3 },
            },
        },
    },

    ["BCO-Edificios"] = {
        enabled = true,
        models = {
            { id = 12941, txd = "texturas.txd", dff = "edificio.dff", col = "edificio.col", alpha = true },
        },
    },

    ["eld1_modelo"] = {
        enabled = true,
        models = {
            { id = 4022, txd = "placa.txd", dff = "placa.dff", col = "placa.col", lod = 500 },
        },
    },

    ["letrerocolombiareals2"] = {
        enabled = true,
        models = {
            { id = 13831, txd = "placa.txd", dff = "placa.dff", col = "placa.col", alpha = true },
        },
    },

    ["Mecanico"] = {
        enabled = true,
        models = {
            { id = 4559, txd = "obj.txd", dff = "obj.dff", col = "obj.col", alpha = true },
            { id = 1960, txd = "texturas.txd", dff = "mc1.dff", col = "mc1.col", alpha = true },
            { id = 1961, txd = "texturas.txd", dff = "mc2.dff", col = "mc2.col", alpha = true },
            { id = 1962, txd = "texturas.txd", dff = "mc3.dff", col = "mc3.col", alpha = true },
            { id = 1963, txd = "obj.txd", dff = "puerta.dff", col = "puerta.col", alpha = true },
        },
        lods = { [5426] = 1000 },
    },

    ["TiendadeRopa"] = {
        enabled = true,
        models = {
            { id = 6036, txd = "6036.txd", dff = "6036.dff", col = "6036.col", lod = 500 },
        },
    },
    

    ["DC-Restaurant"] = {
        enabled = true,
        models = {
            { id = 17503, txd = "TXD.txd", dff = "Restaurant.dff", col = "Restaurant.col", lod = 500 },
            { id = 17735, txd = "TXD.txd", dff = "LOD.dff", lod = 2000 },
            { id = 2075, txd = "TXD.txd", dff = "Light.dff", col = "Light.col", lod = 150 },
            { id = 17534, txd = "TXD.txd", dff = "Glass.dff", col = "Glass.col", alpha = true, lod = 150 },
        },
        removeWorld = {
            { model = 17754, radius = 5000, x = 1000, y = 1000, z = 10 },
        },
    },

    ["halloween"] = {
        enabled = true,
        models = {
            { id = 1104, txd = "pumpkin.txd", dff = "pumpkin.dff", col = "pumpkin.col" },
            { id = 780, txd = "tree1.txd", dff = "tree1.dff" },
            { id = 738, txd = "tree2.txd", dff = "tree2.dff" },
            { id = 1339, txd = "Stump.txd", dff = "Stump.dff" },
        },
    },

    -- Mansão Nottuju (mapa en mapeosBloques: mansao-nottuju)
    ["mansao-nottuju"] = {
        enabled = true,
        models = {
            { id = 13755, txd = "1.txd", dff = "1.dff", col = "1.col" },
        },
    },

    -- Carteles 1260 (mapa en mapeosBloques: skin-zamp_carteles)
    ["skin-zamp"] = {
        enabled = true,
        models = {
            { id = 1260, txd = "model.txd", dff = "model.dff" },
        },
        disableOcclusions = true,
    },
}
