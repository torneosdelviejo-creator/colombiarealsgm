-- Lista de resources viejos a PARAR (duplican objetos si quedan activos)
local OLD = {
    "puerta-ballas",
    "puerta-bug-cerca-carpintero",
    "puerta-carcel-la-modelo",
    "Puerta-CATRINA",
    "puertaCATRINA",
    "puerta-CDM",
    "puerta-CDS",
    "puerta-clan-villa-aurea",
    "puerta-cocacola",
    "puerta-gygh",
    "Puerta-mansion-cossi",
    "puerta-prosegur",
    "puerta-quipitos",
    "Puerta-Taxis",
    "puerta-vermelho",
    "puertaavianca",
    "puertaejercito",
    "puertagarajepd",
    "puertagarajepd2",
    "puertalosz",
    "puertas-taller",
}

addEventHandler("onResourceStart", resourceRoot, function()
    setTimer(function()
        for i = 1, #OLD do
            local name = OLD[i]
            local res = getResourceFromName(name)
            if res and getResourceState(res) == "running" then
                outputDebugString("[PuertasPack] Deteniendo resource viejo: " .. name, 2)
                stopResource(res)
            end
        end
    end, 2000, 1)
end)
