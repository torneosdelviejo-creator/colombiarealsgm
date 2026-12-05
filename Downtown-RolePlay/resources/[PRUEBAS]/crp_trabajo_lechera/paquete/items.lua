-- Pegar dentro de crp_inventory/cfgitem.lua (tabla de items).
-- Las imagenes estan en ../items/ y en el otro servidor deben llamarse igual
-- dentro de crp_inventory/src/assets/itens/
--   valde_leche.png
--   valde_vacio.png
--   botella_vacia_leche.png

MilkJobItems = {
    ['valde_leche'] = {nome = 'Valde leche', peso = 3.5, desc = "botella leche de vaca llena", durability = 604800},
    ['botella_vacia_leche'] = {nome = 'Botella Vacia', peso = 0.5, desc = "botella vacia leche", durability = 604800},
    ['valde_vacio'] = {nome = 'Valde vacio', peso = 0.5, desc = "botella vacia leche", durability = 604800},
}
