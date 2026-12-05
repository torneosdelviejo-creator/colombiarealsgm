-- MapsPack: activa/desactiva cada mapeo sin tocar el .map
-- enabled = false  -> no se carga ese mapeo
-- Reinicia el resource tras cambiar: restart mapeosBloques
--
-- IMPORTANTE: los .map viven en maps/ solo en el SERVER (no se descargan al cliente).

MapsConfig = {
    -- Ms entre cada mapa al cargar (evita network trouble / freeze al start/restart)
    loadDelayMs = 350,
    -- Delay inicial antes del primer mapa
    startDelayMs = 1000,

    maps = {

        -- arreglo-hospital-atras
        ["Transito_Mapeo"] = {
            enabled = true,
            file = "maps/Transito_Mapeo.map",
            dimension = 0,
        },

        -- arreglo-hospital-atras
        ["arreglo-hospital-atras"] = {
            enabled = true,
            file = "maps/arreglo-hospital-atras.map",
            dimension = 0,
        },

        -- arreglos-by-trulu
        ["arreglos-by-trulu"] = {
            enabled = true,
            file = "maps/arreglos-by-trulu.map",
            dimension = 0,
        },

        -- Base-Barrio-Antioquia
        ["Base-Barrio-Antioquia"] = {
            enabled = true,
            file = "maps/Base-Barrio-Antioquia.map",
            dimension = 0,
        },

        -- base-farc
        ["base-farc"] = {
            enabled = true,
            file = "maps/base-farc.map",
            dimension = 0,
        },

        -- bolivariano
        ["bolivariano"] = {
            enabled = true,
            file = "maps/bolivariano.map",
            dimension = 0,
        },

        -- MapsFaccs (Pepsi, Quipitos, Servientrega, Nescafe/CocaCola, Postobon, Taxis)
        ["MapsFaccs"] = {
            enabled = true,
            file = "maps/MapsFaccs.map",
            dimension = 0,
            extras = { "extras/MapsFaccs_extra.lua" },
        },

        -- Mapeo Mecanico (taller / Lacma)
        ["mapeo-mecanico"] = {
            enabled = true,
            file = "maps/mapeo-mecanico.map",
            dimension = 0,
        },

        -- borrar-pizzeria
        ["borrar-pizzeria"] = {
            enabled = true,
            file = "maps/borrar-pizzeria.map",
            dimension = 0,
        },

        -- Casa-Natalia
        ["Casa-Natalia"] = {
            enabled = true,
            file = "maps/Casa-Natalia.map",
            dimension = 0,
        },

        -- fabricaArmas (interior flotante Ganga6)
        ["fabricaArmas"] = {
            enabled = true,
            file = "maps/fabricaArmas.map",
            dimension = 1837,
            interior = 17,
            extras = { "extras/fabricaArmas_portao.lua" },
        },

        -- Faccion-CDV
        ["Faccion-CDV"] = {
            enabled = true,
            file = "maps/Faccion-CDV.map",
            dimension = 0,
        },

        -- Faccion-YKZ
        ["Faccion-YKZ"] = {
            enabled = true,
            file = "maps/Faccion-YKZ.map",
            dimension = 0,
        },

        -- favelasamuel
        ["favelasamuel"] = {
            enabled = true,
            file = "maps/favelasamuel.map",
            dimension = 0,
        },

        -- finca
        ["finca"] = {
            enabled = true,
            file = "maps/finca.map",
            dimension = 0,
        },

        -- gasolineras-cerca
        ["gasolineras-cerca"] = {
            enabled = true,
            file = "maps/gasolineras-cerca.map",
            dimension = 0,
        },

        -- interiores-isla-cossi
        ["interiores-isla-cossi"] = {
            enabled = true,
            file = "maps/interiores-isla-cossi.map",
            dimension = 0,
            extras = { "extras/interiores-isla-cossi_ascensor.lua" },
        },

        -- LaModelo
        ["LaModelo"] = {
            enabled = true,
            file = "maps/LaModelo.map",
            dimension = 0,
            extras = { "extras/LaModelo_move.lua" },
        },

        -- letrerocolombiareals1
        ["letrerocolombiareals1"] = {
            enabled = true,
            file = "maps/letrerocolombiareals1.map",
            dimension = 0,
        },

        -- mapalosyakuza
        ["mapalosyakuza"] = {
            enabled = true,
            file = "maps/mapalosyakuza.map",
            dimension = 0,
        },

        -- Map-ELN
        ["Map-ELN"] = {
            enabled = true,
            file = "maps/Map-ELN.map",
            dimension = 0,
        },

        -- mapeo-avianca
        ["mapeo-avianca"] = {
            enabled = true,
            file = "maps/mapeo-avianca.map",
            dimension = 0,
        },

        -- Mapeo-Comuna-LS
        ["Mapeo-Comuna-LS"] = {
            enabled = true,
            file = "maps/Mapeo-Comuna-LS.map",
            dimension = 0,
        },

        -- Mapeo-Ecopetrol
        ["Mapeo-Ecopetrol"] = {
            enabled = true,
            file = "maps/Mapeo-Ecopetrol.map",
            dimension = 0,
        },

        -- mapeo-fabdrogas
        ["mapeo-fabdrogas"] = {
            enabled = true,
            file = "maps/mapeo-fabdrogas.map",
            dimension = 0,
        },

        -- mapeo-isla-cossi
        ["mapeo-isla-cossi"] = {
            enabled = true,
            file = "maps/mapeo-isla-cossi.map",
            dimension = 0,
        },

        -- MapeoLavadodinero
        ["MapeoLavadodinero"] = {
            enabled = true,
            file = "maps/MapeoLavadodinero.map",
            dimension = 0,
        },

        -- mapeo-parqueadero-comisaria
        ["mapeo-parqueadero-comisaria"] = {
            enabled = true,
            file = "maps/mapeo-parqueadero-comisaria.map",
            dimension = 0,
        },

        -- MAPEO-PROSEGUR-CRP2
        ["MAPEO-PROSEGUR-CRP2"] = {
            enabled = true,
            file = "maps/MAPEO-PROSEGUR-CRP2.map",
            dimension = 0,
        },

        -- mapeo-quipitos
        ["mapeo-quipitos"] = {
            enabled = true,
            file = "maps/mapeo-quipitos.map",
            dimension = 0,
        },

        -- mapeo-vip-colombia-reals
        ["mapeo-vip-colombia-reals"] = {
            enabled = true,
            file = "maps/mapeo-vip-colombia-reals.map",
            dimension = 0,
        },

        -- MapMansao
        ["MapMansao"] = {
            enabled = true,
            file = "maps/MapMansao.map",
            dimension = 0,
        },

        -- mepeo-pizzeria
        ["mepeo-pizzeria"] = {
            enabled = true,
            file = "maps/mepeo-pizzeria.map",
            dimension = 0,
        },

        -- MILT
        ["MILT"] = {
            enabled = true,
            file = "maps/MILT.map",
            dimension = 0,
        },

        -- NuevoBarcoExterior-LS
        ["NuevoBarcoExterior-LS"] = {
            enabled = true,
            file = "maps/NuevoBarcoExterior-LS.map",
            dimension = 0,
        },

        -- ambientacion
        ["PostoCJ_PaTiNhAs"] = {
            enabled = true,
            file = "maps/PostoCJ_PaTiNhAs.map",
            dimension = 0,
        },

        -- rejas-mansion-cossi
        ["rejas-mansion-cossi"] = {
            enabled = true,
            file = "maps/rejas-mansion-cossi.map",
            dimension = 0,
        },

        -- talleres-autoreparaciones
        ["talleres-autoreparaciones"] = {
            enabled = true,
            file = "maps/talleres-autoreparaciones.map",
            dimension = 0,
        },

        -- ubi-banco
        ["ubi-banco"] = {
            enabled = true,
            file = "maps/ubi-banco.map",
            dimension = 0,
        },

        -- warriors-CJ
        ["warriors-CJ"] = {
            enabled = true,
            file = "maps/warriors-CJ.map",
            dimension = 0,
        },

        -- ========== Migrados desde [GM]/mapas (exteriores) ==========
        ["mapeoGeneral"] = {
            enabled = true,
            file = "maps/mapeoGeneral.map",
            dimension = 0,
        },
        ["Playa-Palomino"] = {
            enabled = true,
            file = "maps/Playa-Palomino.map",
            dimension = 0,
        },
        ["Skate-Park"] = {
            enabled = true,
            file = "maps/Skate-Park.map",
            dimension = 0,
        },
        ["TTL-MontGomery"] = {
            enabled = true,
            file = "maps/TTL-MontGomery.map",
            dimension = 0,
        },
        -- Estaban comentados en mapas/meta.xml
        ["Hallown"] = {
            enabled = false,
            file = "maps/Hallown.map",
            dimension = 0,
        },
        ["Fixeo-Hallown"] = {
            enabled = false,
            file = "maps/Fixeo-Hallown.map",
            dimension = 0,
        },

        -- ========== Migrados desde [GM]/mapas (interiores) ==========
        -- dimension=0 en config = no forzar; los objetos del .map traen dim/interior propios
        ["Interior-Corte"] = {
            enabled = true,
            file = "maps/Interior-Corte.map",
            dimension = 0,
        },
        ["Interior-Biblioteca"] = {
            enabled = true,
            file = "maps/Interior-Biblioteca.map",
            dimension = 0,
        },
        ["Interior-Ayuntamiento"] = {
            enabled = true,
            file = "maps/Interior-Ayuntamiento.map",
            dimension = 0,
        },
        ["Interior-Interrogatorio"] = {
            enabled = true,
            file = "maps/Interior-Interrogatorio.map",
            dimension = 0,
        },
        ["Interior-Comisaria"] = {
            enabled = true,
            file = "maps/Interior-Comisaria.map",
            dimension = 0,
        },
        ["Interior-Hospital"] = {
            enabled = true,
            file = "maps/Interior-Hospital.map",
            dimension = 0,
        },
        ["Interior-Banco"] = {
            enabled = true,
            file = "maps/Interior-Banco.map",
            dimension = 0,
        },
        ["Interior-BancoSF"] = {
            enabled = true,
            file = "maps/Interior-BancoSF.map",
            dimension = 0,
        },
        ["Interior-Bar1"] = {
            enabled = true,
            file = "maps/Interior-Bar1.map",
            dimension = 0,
        },
        ["Interior-Discoteca"] = {
            enabled = true,
            file = "maps/Interior-Discoteca.map",
            dimension = 0,
        },
        ["Interior-Wildsmc"] = {
            enabled = true,
            file = "maps/Interior-Wildsmc.map",
            dimension = 0,
        },
        ["Interior-Iglesia"] = {
            enabled = true,
            file = "maps/Interior-Iglesia.map",
            dimension = 0,
        },
        ["Interior-Radio2"] = {
            enabled = true,
            file = "maps/Interior-Radio2.map",
            dimension = 0,
        },
        ["Interior-GSFPD"] = {
            enabled = true,
            file = "maps/Interior-GSFPD.map",
            dimension = 0,
        },
        ["Interior-Container"] = {
            enabled = true,
            file = "maps/Interior-Container.map",
            dimension = 0,
        },
        ["Interior-Bombero"] = {
            enabled = true,
            file = "maps/Interior-Bombero.map",
            dimension = 0,
        },
        ["Interior-Armeria"] = {
            enabled = true,
            file = "maps/Interior-Armeria.map",
            dimension = 0,
        },
        ["Interior-ComisariaSFPD"] = {
            enabled = true,
            file = "maps/Interior-ComisariaSFPD.map",
            dimension = 0,
        },
        ["Interior-Zulo"] = {
            enabled = true,
            file = "maps/Interior-Zulo.map",
            dimension = 0,
        },
        ["Interior-Cloacas"] = {
            enabled = true,
            file = "maps/Interior-Cloacas.map",
            dimension = 1718,
        },
        ["Interior-ClubDiscomap"] = {
            enabled = true,
            file = "maps/Interior-ClubDiscomap.map",
            dimension = 0,
        },
        ["Interior-LaboratorioDrogas"] = {
            enabled = true,
            file = "maps/Interior-LaboratorioDrogas.map",
            dimension = 0,
        },
        ["Interior-Casa1"] = {
            enabled = true,
            file = "maps/Interior-Casa1.map",
            dimension = 0,
        },
        ["Interior-Casino1"] = {
            enabled = true,
            file = "maps/Interior-Casino1.map",
            dimension = 0,
        },
        ["Interior-Garage4"] = {
            enabled = true,
            file = "maps/Interior-Garage4.map",
            dimension = 0,
        },
        -- Incidencia #118 — estaba comentado en mapas/meta.xml
        ["Interior-Garage5"] = {
            enabled = false,
            file = "maps/Interior-Garage5.map",
            dimension = 0,
        },
        ["Interior-Garage6"] = {
            enabled = true,
            file = "maps/Interior-Garage6.map",
            dimension = 0,
        },
        ["Interior-Almacen1"] = {
            enabled = true,
            file = "maps/Interior-Almacen1.map",
            dimension = 0,
        },
        ["Interior-Gym"] = {
            enabled = true,
            file = "maps/Interior-Gym.map",
            dimension = 0,
        },
        ["Interior-Perrera"] = {
            enabled = true,
            file = "maps/Interior-Perrera.map",
            dimension = 0,
        },
        ["Interior-UFC"] = {
            enabled = true,
            file = "maps/Interior-UFC.map",
            dimension = 0,
        },
        ["interior-barco"] = {
            enabled = true,
            file = "maps/interior-barco.map",
            dimension = 0,
        },
        ["Parche-Bar3"] = {
            enabled = true,
            file = "maps/Parche-Bar3.map",
            dimension = 0,
        },
        ["Parche-Garaje1"] = {
            enabled = true,
            file = "maps/Parche-Garaje1.map",
            dimension = 0,
        },
        ["Parche-Garaje2"] = {
            enabled = true,
            file = "maps/Parche-Garaje2.map",
            dimension = 0,
        },
        ["Parche-Garaje3"] = {
            enabled = true,
            file = "maps/Parche-Garaje3.map",
            dimension = 0,
        },

        -- ========== Migrados desde [GM]/[Mapeos] / Talleres / [SISTEMAS] ==========
        ["shops-claro2"] = {
            enabled = true,
            file = "maps/shops-claro2.map",
            dimension = 0,
        },
        ["Talleres"] = {
            enabled = true,
            file = "maps/Talleres.map",
            dimension = 0,
        },
        ["mapeo-paintball"] = {
            enabled = true,
            file = "maps/mapeo-paintball.map",
            dimension = 0,
        },
        ["fabrica-mapeo"] = {
            enabled = true,
            file = "maps/fabrica_mapeo.map",
            dimension = 0,
        },

        -- ========== Unificados desde resources sueltos de [MAPEOS] ==========
        ["bancolombia-central"] = {
            enabled = true,
            file = "maps/bancolombia-central.map",
            dimension = 0,
        },
        ["eld1_mapeo"] = {
            enabled = true,
            file = "maps/eld1_mapeo.map",
            dimension = 0,
        },
        ["fabricacocamap"] = {
            enabled = true,
            file = "maps/fabricacocamap.map",
            dimension = 0,
        },
        ["Hacienda-GanaderiaFJ"] = {
            enabled = true,
            file = "maps/Hacienda-GanaderiaFJ.map",
            dimension = 0,
        },
        ["Hallowen_Evento"] = {
            enabled = true,
            file = "maps/Hallowen_Evento.map",
            dimension = 0,
        },
        ["h_s_map"] = {
            enabled = true,
            file = "maps/h_s_map.map",
            dimension = 0,
        },
        ["Map-FaccIlegal"] = {
            enabled = true,
            file = "maps/Map-FaccIlegal.map",
            dimension = 0,
        },
        ["MAPA-HALLOWEEN"] = {
            enabled = true,
            file = "maps/MAPA-HALLOWEEN.map",
            dimension = 0,
        },
        ["MAPEO-CIUDAD-LIMPIA"] = {
            enabled = true,
            file = "maps/MAPEO-CIUDAD-LIMPIA.map",
            dimension = 0,
        },
        ["MapeoIslaCCN"] = {
            enabled = true,
            file = "maps/MapeoIslaCCN.map",
            dimension = 0,
        },
        ["mina"] = {
            enabled = true,
            file = "maps/mina.map",
            dimension = 0,
        },
        ["TiendadeRopamap"] = {
            enabled = true,
            file = "maps/TiendadeRopamap.map",
            dimension = 0,
        },
        ["DC-Restaurant_map"] = {
            enabled = true,
            file = "maps/DC-Restaurant_map.map",
            dimension = 0,
        },
        -- Mesas ccn_fabric_1/2 las usa el resource CCN (script de fabricación)
        ["CCN"] = {
            enabled = true,
            file = "maps/CCN.map",
            dimension = 0,
        },
        -- Modelo 13755 en modelosPack; portón /3374 y markers en extras/mansao-nottuju.lua
        ["mansao-nottuju"] = {
            enabled = true,
            file = "maps/mansao-nottuju.map",
            dimension = 0,
            extras = { "extras/mansao-nottuju.lua" },
        },
        -- Carteles (modelo 1260 en modelosPack)
        ["skin-zamp_carteles"] = {
            enabled = true,
            file = "maps/skin-zamp_carteles.map",
            dimension = 0,
        },

    },
}

function MapsConfig.isEnabled(mapId)
    local row = MapsConfig.maps and MapsConfig.maps[mapId]
    return row and row.enabled == true
end
