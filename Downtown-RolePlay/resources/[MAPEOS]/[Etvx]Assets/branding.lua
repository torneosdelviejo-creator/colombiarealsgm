-- Activa logo y color por separado. Con enabled = false se usa cada sistema.
-- Reemplaza files/images/brand-logo.png por tu PNG y reinicia [Etvx]Assets.
Etvx_GlobalBranding = {
    logo = { enabled = true, path = "files/images/brand-logo.png" },
    color = { enabled = true, rgb = {250, 92, 10} },
    systems = {
        -- ["[Etvx]CustomCJ"] = { logo = false, color = false },
        -- ["[Etvx]HUDv6"] = { logo = true, color = false },
    }
}
