-- Pegar en la lista de tiendas de crp_inventory/cfgstore.lua.
-- LECHERO compra la leche. SHOP vende el valde vacio.
-- El pago del trabajo tambien usa el item generico 'dinheiro' del inventario.

MilkJobStores = {
    {
        name = 'LECHERO',
        type = 'sell',
        model = 161,
        position = {321.136, -44.629, 1.570, 180},
        acl = 'Everyone',
        items = {
            {item = 'valde_leche', preco = 45},
        },
    },
    {
        name = 'SHOP',
        type = 'buy',
        model = 236,
        position = {2414.665, -1425.642, 23.985, 90},
        acl = 'Everyone',
        items = {
            {item = 'valde_vacio', preco = 20},
        },
    },
}
