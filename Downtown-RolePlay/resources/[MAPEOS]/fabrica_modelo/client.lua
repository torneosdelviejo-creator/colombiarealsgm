local MODEL_ID = 13006
local ENTREGA_ID = 17538

local txd = engineLoadTXD("fabrica.txd")
engineImportTXD(txd, MODEL_ID)

local col = engineLoadCOL("fabrica.col")
engineReplaceCOL(col, MODEL_ID)

local dff = engineLoadDFF("fabrica.dff", 0)
engineReplaceModel(dff, MODEL_ID)

local entregaTxd = engineLoadTXD("entrega_fabrica.txd")
engineImportTXD(entregaTxd, ENTREGA_ID)

local entregaCol = engineLoadCOL("entrega_fabrica.col")
engineReplaceCOL(entregaCol, ENTREGA_ID)

local entregaDff = engineLoadDFF("entrega_fabrica.dff", 0)
engineReplaceModel(entregaDff, ENTREGA_ID)

-- Tope de MTA: 300, salvo que el server suba max_lod_distance.
local LOD_DIST = 300
local FABRICA = { x = 1382.70, y = 401.30, z = 18.80 }
local LOD_EDIFICIO = 13215

-- Props del mapeo. Varios son trozos de mapa (escaleras, rejas, techo)
-- y GTA los esconde al pasar de su LOD corto. Adentro de la nave eso
-- pasa mirando de un lado al otro.
local PROPS = {
    2669, 3565, 2567, 3761, 1227, 939, 942, 944, 18201, 16375,
    922, 923, 18260, 931, 1271, 8674, 3383, 8613, 8572, 1688,
    1687, 1502, 2035, 2036, 2034, 2045, 2057, 2058, 2064, 1578,
    1550, 1893,
}

local clipGuardado = nil
local adentro = false

local function alargarDibujo()
    engineSetModelLODDistance(MODEL_ID, LOD_DIST)
    engineSetModelLODDistance(ENTREGA_ID, LOD_DIST)
    for i = 1, #PROPS do
        engineSetModelLODDistance(PROPS[i], LOD_DIST)
    end
    -- El LOD sólido de sw_office1 tapa al personaje y a lo mapeado.
    removeWorldModel(LOD_EDIFICIO, 180, FABRICA.x, FABRICA.y, FABRICA.z, 0)
end

local function vigilarInterior()
    local px, py, pz = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints3D(px, py, pz, FABRICA.x, FABRICA.y, FABRICA.z)
    if dist < 90 then
        setOcclusionsEnabled(false)
        if not adentro then
            adentro = true
            local actual = getFarClipDistance()
            clipGuardado = tonumber(actual) or 300
            if clipGuardado < 500 then
                setFarClipDistance(500)
            end
            alargarDibujo()
        end
    elseif adentro then
        adentro = false
        if clipGuardado then
            setFarClipDistance(clipGuardado)
            clipGuardado = nil
        end
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    alargarDibujo()
    setOcclusionsEnabled(false)
    setTimer(alargarDibujo, 1500, 1)
end)

setTimer(vigilarInterior, 500, 0)
