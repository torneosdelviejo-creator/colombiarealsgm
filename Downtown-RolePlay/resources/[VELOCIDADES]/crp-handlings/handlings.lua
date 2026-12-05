--[[ CRP-HANDLINGS - Definiciones por vehiculo
     Consolidado desde [VELOCIDADES]
     Busca por modelo ID o nombre del bloque.
     Si un modelo aparece en varias categorias, gana la de mayor prioridad:
     EXCLUSIVOS > VIPS > CONCESIONARIO > POLICIA > SURA > PROSEGUR > MECA > AVIANCA ]]

HANDLINGS = {}

-- INDICE DE MODELOS (Ctrl+F por ID o nombre):
--
-- [[CARROS EXCLUSIVOS]]
--    451  451-lamboSVJ
--    505  505-morillo-velocidad
--    507  507-gwa-mansory
--    546  546-mercedes
--    565  565-vel-camaro
-- [[CARROS VIPS]]
--    411  411-infernus
--    415  415-corvette
--    429  429-ferrari488
--    458  458-solair
--    478  478-carrofeo
--    492  492-rollroyce
--    494  494-porscheGT3RS
--    496  496-mclarenp1
--    517  517-audiR8
--    550  550-lambourus
--    561  561-mercedesbrabus
-- [[CONCESIONARIO]]
--    400  400-lc300
--    419  419v
--    426  426v
--    438  438v
--    442  442v
--    463  463v
--    467  467-lambo
--    479  479v
--    482  482v-burrito
--    516  516-lexus
--    521  521-fcr-900
--    522  522
--    581  581
--    586  586 (customs PD/EMS/Ducati etc. via base_id)
--    529  529-sequdia
--    540  540-grandcheroke
--    543  543v
--    549  549v
--    551  551v
--    554  554-raptor
--    555  555v
--    559  559v
--    560  sultan-lancer-evo
--    579  579v
--    580  580-cadilacc
--    585  585v
--    587  587v
--    600  600
--    602  602v
--    603  603-Mercedes
-- [[POLICIA]]
--    490  490-fbirancher
--    597  597-policesf
-- [[SURA]]
--    416  418-ambulance-velocidad
-- [[PROSEGUR]]
--    428  428-securicar
-- [[MECA]]
--    525  525-grua-meca
-- [[AVIANCA]]
--    519  shamal-velocidad
--

-- ============================================================
-- [[CONCESIONARIO]] 400-lc300
-- Modelo ID: 400
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[400] = function(v)
     --ID do Veiculo que deseja setar a hand
    	setVehicleHandling(v, "mass", 1600) --Massa do veículo no caso 1600
    	setVehicleHandling(v, "turnMass", 3000)
    	setVehicleHandling(v, "dragCoeff", 1.8)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "percentSubmerged", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.1)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "tractionBias", 0.497)
    	setVehicleHandling(v, "numberOfGears", 5)
    	setVehicleHandling(v, "maxVelocity", 187.5) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 30) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 15)
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 165) --Força do freio
    	setVehicleHandling(v, "ABS", false) -- Freio ABS
    	setVehicleHandling(v, "steeringLock", 35)
    	setVehicleHandling(v, "suspensionForceLevel", 1.8)
    	setVehicleHandling(v, "suspensionDamping", 0.5)
    	setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    	setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para cima
    	setVehicleHandling(v, "suspensionLowerLimit", -0.10) -- Suspensão para baixo
    	setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    	setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    	setVehicleHandling(v, "seatOffsetDistance", 0.2)
    	setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano EX: demonstra como seu carro ira fica após uma batida simples.
    	setVehicleHandling(v, "monetary", 25000)
    	setVehicleHandling(v, "modelFlags", 0x40000001)
    	setVehicleHandling(v, "handlingFlags", 0x10308803)
    	setVehicleHandling(v, "headLight", 0)
    	setVehicleHandling(v, "tailLight", 1)
    	setVehicleHandling(v, "animGroup", 0)

    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CARRO UNICO]] BUGATTI BOLIDE
-- Modelo ID: 506
-- ============================================================
HANDLINGS[80014] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 800)
            setVehicleHandling(v, "engineAcceleration", 75)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 400)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.02)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end
-- ============================================================
-- [[CARROS VIPS]] 411-infernus
-- Modelo ID: 411
-- ============================================================
HANDLINGS[411] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 337.5)
            setVehicleHandling(v, "engineAcceleration", 30)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 285)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS VIPS]] 415-corvette
-- Modelo ID: 415
-- ============================================================
HANDLINGS[415] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 375)
            setVehicleHandling(v, "engineAcceleration", 37.5)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 240)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.05)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[SURA]] 418-ambulance-velocidad
-- Modelo ID: 416
-- ============================================================
HANDLINGS[416] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 157.5)
            setVehicleHandling(v, "engineAcceleration", 29.25)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 195)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CONCESIONARIO]] 419v
-- Modelo ID: 419
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[419] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 12.75)
    	setVehicleHandling(v, "dragCoeff", 0)
    	setVehicleHandling(v, "maxVelocity", 150)
    	setVehicleHandling(v, "tractionMultiplier", 1)
    	setVehicleHandling(v, "tractionLoss", 0.8)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 426v
-- Modelo ID: 426
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[426] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 10.5)
    	setVehicleHandling(v, "dragCoeff", 0)
    	setVehicleHandling(v, "maxVelocity", 112.5)
    	setVehicleHandling(v, "tractionMultiplier", 0.7)
    	setVehicleHandling(v, "tractionLoss", 1.1)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[PROSEGUR]] 428-securicar
-- Modelo ID: 428
-- ============================================================
HANDLINGS[428] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 112.5)
            setVehicleHandling(v, "engineAcceleration", 15)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 45)
            setVehicleHandling(v, "ABS", true)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS VIPS]] 429-ferrari488
-- Modelo ID: 429
-- ============================================================
HANDLINGS[429] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 375)
            setVehicleHandling(v, "engineAcceleration", 37.5)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 210)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.05)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CONCESIONARIO]] 438v
-- Modelo ID: 438
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[438] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 8.25)
    	setVehicleHandling(v, "dragCoeff", 0)
    	setVehicleHandling(v, "maxVelocity", 127.5)
    	setVehicleHandling(v, "tractionMultiplier", 1.2)
    	setVehicleHandling(v, "tractionLoss", 0.8)
    	setVehicleHandling(v, "centerOfMass", {0, -0.2, -0.5})
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 442v
-- Modelo ID: 442
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[442] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 13.5)
    	setVehicleHandling(v, "dragCoeff", 0)
    	setVehicleHandling(v, "maxVelocity", 262.5)
    	setVehicleHandling(v, "tractionMultiplier", 1.5)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "centerOfMass", {0, -0.2, -0.5})
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 451-lamboSVJ
-- Modelo ID: 451
-- ============================================================
HANDLINGS[451] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.3)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 337.5)
            setVehicleHandling(v, "engineAcceleration", 41.25)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 195)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS VIPS]] 458-solair
-- Modelo ID: 458
-- ============================================================
HANDLINGS[458] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 187.5)
            setVehicleHandling(v, "engineAcceleration", 25.5)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 195)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CONCESIONARIO]] 463v
-- Modelo ID: 463
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[463] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 19.5)
    	setVehicleHandling(v, "dragCoeff", 0.9)
    	setVehicleHandling(v, "maxVelocity", 135)
    	setVehicleHandling(v, "tractionMultiplier", 3) -- manera de girar cuanto mas subas mejor gira , cuanto mas le bajes peor gira
    	setVehicleHandling(v, "tractionLoss", 0.8)
    	setVehicleHandling(v, "centerOfMass", {0, 0, -0.5}) -- suspension
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 467-lambo
-- Modelo ID: 467
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[467] = function(v)
            setVehicleHandling(v, "mass", 3500)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 225)
            setVehicleHandling(v, "engineAcceleration", 30)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 150)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.09)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)

    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CARROS VIPS]] 478-carrofeo
-- Modelo ID: 478
-- ============================================================
HANDLINGS[478] = function(v)
            setVehicleHandling(v, "mass", 2600)
            setVehicleHandling(v, "turnMass", 8000)
            setVehicleHandling(v, "dragCoeff", 0.05)
            setVehicleHandling(v, "centerOfMass", { 0, 0, -1.2 })
            setVehicleHandling(v, "tractionMultiplier", 3.2)
            setVehicleHandling(v, "tractionLoss", 1.4)
            setVehicleHandling(v, "tractionBias", 0.495)
            setVehicleHandling(v, "numberOfGears", 10)
            setVehicleHandling(v, "maxVelocity", 112500)
            setVehicleHandling(v, "engineAcceleration", 67500)
            setVehicleHandling(v, "engineInertia", 5)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 18000)
            setVehicleHandling(v, "ABS", true)
            setVehicleHandling(v, "steeringLock", 55)
            setVehicleHandling(v, "suspensionForceLevel", 3.5)
            setVehicleHandling(v, "suspensionDamping", 1.4)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 2.0)
            setVehicleHandling(v, "suspensionUpperLimit", 0.20)
            setVehicleHandling(v, "suspensionLowerLimit", -0.02)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.50)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 1.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.10)
end

-- ============================================================
-- [[CONCESIONARIO]] 479v
-- Modelo ID: 479
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[479] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 187.5)
            setVehicleHandling(v, "engineAcceleration", 30)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 165)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 482v-burrito
-- Modelo ID: 482
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[482] = function(v)
     --ID do Veiculo que deseja setar a hand
    	setVehicleHandling(v, "mass", 1600) --Massa do veículo no caso 1600
    	setVehicleHandling(v, "turnMass", 3000)
    	setVehicleHandling(v, "dragCoeff", 1.8)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "percentSubmerged", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.1)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "tractionBias", 0.497)
    	setVehicleHandling(v, "numberOfGears", 5)
    	setVehicleHandling(v, "maxVelocity", 187.5) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 22.5) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 15)
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 210) --Força do freio
    	setVehicleHandling(v, "ABS", false) -- Freio ABS
    	setVehicleHandling(v, "steeringLock", 35)
    	setVehicleHandling(v, "suspensionForceLevel", 1.8)
    	setVehicleHandling(v, "suspensionDamping", 0.5)
    	setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    	setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para cima
    	setVehicleHandling(v, "suspensionLowerLimit", -0.10) -- Suspensão para baixo
    	setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    	setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    	setVehicleHandling(v, "seatOffsetDistance", 0.2)
    	setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano EX: demonstra como seu carro ira fica após uma batida simples.
    	setVehicleHandling(v, "monetary", 25000)
    	setVehicleHandling(v, "modelFlags", 0x40000001)
    	setVehicleHandling(v, "handlingFlags", 0x10308803)
    	setVehicleHandling(v, "headLight", 0)
    	setVehicleHandling(v, "tailLight", 1)
    	setVehicleHandling(v, "animGroup", 0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[POLICIA Y EJC]] 597-SILVERADO EJC Y PD
-- Modelo ID: 597
-- ============================================================
HANDLINGS[597] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 280)
            setVehicleHandling(v, "engineAcceleration", 45)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 195)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS VIPS]] 492-rollroyce
-- Modelo ID: 492
-- ============================================================
HANDLINGS[492] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.3)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 337.5)
            setVehicleHandling(v, "engineAcceleration", 41.25)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 195)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS VIPS]] 431-bus-bolivariano
-- Modelo ID: 431
-- ============================================================
HANDLINGS[431] = function(v)
    setVehicleHandling(v, "mass", 9500)
    setVehicleHandling(v, "turnMass", 25000)
    setVehicleHandling(v, "dragCoeff", 2.8)

    -- Centro de gravedad más bajo
    setVehicleHandling(v, "centerOfMass", {0, 0.0, -0.65})

    setVehicleHandling(v, "percentSubmerged", 85)

    -- Mucha estabilidad
    setVehicleHandling(v, "tractionMultiplier", 0.92)
    setVehicleHandling(v, "tractionLoss", 0.88)
    setVehicleHandling(v, "tractionBias", 0.50)

    setVehicleHandling(v, "numberOfGears", 5)
    setVehicleHandling(v, "maxVelocity", 140)
    setVehicleHandling(v, "engineAcceleration", 13)
    setVehicleHandling(v, "engineInertia", 18)
    setVehicleHandling(v, "driveType", "rwd")
    setVehicleHandling(v, "engineType", "diesel")

    setVehicleHandling(v, "brakeDeceleration", 12)
    setVehicleHandling(v, "ABS", true)

    -- Dirección menos brusca
    setVehicleHandling(v, "steeringLock", 28)

    -- Suspensión firme
    setVehicleHandling(v, "suspensionForceLevel", 2.4)
    setVehicleHandling(v, "suspensionDamping", 0.70)
    setVehicleHandling(v, "suspensionHighSpeedDamping", 0.25)

    setVehicleHandling(v, "suspensionUpperLimit", 0.18)
    setVehicleHandling(v, "suspensionLowerLimit", -0.08)

    setVehicleHandling(v, "suspensionFrontRearBias", 0.50)
    setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.40)

    setVehicleHandling(v, "seatOffsetDistance", 0.35)

    setVehicleHandling(v, "collisionDamageMultiplier", 0.45)

    setVehicleHandling(v, "monetary", 25000)

    setVehicleHandling(v, "modelFlags", 0x40000001)
    setVehicleHandling(v, "handlingFlags", 0x10000000)

    setVehicleHandling(v, "headLight", 0)
    setVehicleHandling(v, "tailLight", 1)
    setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS VIPS]] 494-porscheGT3RS
-- Modelo ID: 494
-- ============================================================
HANDLINGS[494] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 375)
            setVehicleHandling(v, "engineAcceleration", 45)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 240)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.02)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS VIPS]] 496-mclarenp1
-- Modelo ID: 496
-- ============================================================
HANDLINGS[496] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 375)
            setVehicleHandling(v, "engineAcceleration", 37.5)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 210)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.05)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 505-morillo-velocidad
-- Modelo ID: 505
-- ============================================================
HANDLINGS[505] = function(v)
        -- Tracción y agarre
        setVehicleHandling(v, "tractionMultiplier", 1.15)   -- agarre general
        setVehicleHandling(v, "tractionLoss", 0.90)        -- en curvas

        -- Aceleración equilibrada
        setVehicleHandling(v, "engineAcceleration", 22.5)
        setVehicleHandling(v, "engineInertia", 15)         -- nada de valores negativos

        -- Velocidad máxima realista
        setVehicleHandling(v, "maxVelocity", 225)

        -- Conducción
        setVehicleHandling(v, "driveType", "rwd")
        setVehicleHandling(v, "steeringLock", 30)

        -- Aerodinámica
        setVehicleHandling(v, "dragCoeff", 2.2)

        -- Caja
        setVehicleHandling(v, "numberOfGears", 5)

        -- Suspensión (estabilidad total)
        setVehicleHandling(v, "suspensionForceLevel", 1.1)
        setVehicleHandling(v, "suspensionDamping", 0.75)
        setVehicleHandling(v, "suspensionUpperLimit", 0.27)
        setVehicleHandling(v, "suspensionFrontRearBias", 0.52)

        -- Peso y estabilidad
        setVehicleHandling(v, "mass", 1600)
        setVehicleHandling(v, "turnMass", 3500)
    	setVehicleHandling(v, "centerOfMass", {0, 0, -0.4})

        -- Daño
        setVehicleHandling(v, "collisionDamageMultiplier", 0.45)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 507-gwa-mansory
-- Modelo ID: 507
-- ============================================================
HANDLINGS[507] = function(v)
            setVehicleHandling(v, "mass", 1150)
            setVehicleHandling(v, "turnMass", 3400)
            setVehicleHandling(v, "dragCoeff", 0.55)
            setVehicleHandling(v, "centerOfMass", { 0, 0.1, -0.68 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 2.85)
            setVehicleHandling(v, "tractionLoss", 0.38)
            setVehicleHandling(v, "tractionBias", 0.52)
            setVehicleHandling(v, "numberOfGears", 5)
            -- Tope duro del 507: ni con nitro ni con fase de motor debe pasar de 420.
            setVehicleHandling(v, "maxVelocity", 420)
            setVehicleHandling(v, "engineAcceleration", 66)
            setVehicleHandling(v, "engineInertia", 4.5)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 590)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 45)
            setVehicleHandling(v, "suspensionForceLevel", 4.6)
            setVehicleHandling(v, "suspensionDamping", 1.25)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.42)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.40)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 516-lexus
-- Modelo ID: 516
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[516] = function(v)
     --ID do Veiculo que deseja setar a hand
    	setVehicleHandling(v, "mass", 1600) --Massa do veículo no caso 1600
    	setVehicleHandling(v, "turnMass", 3000)
    	setVehicleHandling(v, "dragCoeff", 1.8)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "percentSubmerged", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.1)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "tractionBias", 0.497)
    	setVehicleHandling(v, "numberOfGears", 5)
    	setVehicleHandling(v, "maxVelocity", 187.5) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 22.5) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 15)
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 210) --Força do freio
    	setVehicleHandling(v, "ABS", false) -- Freio ABS
    	setVehicleHandling(v, "steeringLock", 35)
    	setVehicleHandling(v, "suspensionForceLevel", 1.8)
    	setVehicleHandling(v, "suspensionDamping", 0.5)
    	setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    	setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para cima
    	setVehicleHandling(v, "suspensionLowerLimit", -0.10) -- Suspensão para baixo
    	setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    	setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    	setVehicleHandling(v, "seatOffsetDistance", 0.2)
    	setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano EX: demonstra como seu carro ira fica após uma batida simples.
    	setVehicleHandling(v, "monetary", 25000)
    	setVehicleHandling(v, "modelFlags", 0x40000001)
    	setVehicleHandling(v, "handlingFlags", 0x10308803)
    	setVehicleHandling(v, "headLight", 0)
    	setVehicleHandling(v, "tailLight", 1)
    	setVehicleHandling(v, "animGroup", 0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CARROS VIPS]] 517-audiR8
-- Modelo ID: 517
-- ============================================================
HANDLINGS[517] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 450)
            setVehicleHandling(v, "engineAcceleration", 45)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 240)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.05)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS EXCLUSIVO]] 567-carro de custom
-- Modelo ID: 567
-- ============================================================
HANDLINGS[567] = function(v)
    setVehicleHandling(v, "mass", 1600)
    setVehicleHandling(v, "turnMass", 3000)
    setVehicleHandling(v, "dragCoeff", 1.6) -- Menos resistencia al aire
    setVehicleHandling(v, "centerOfMass", {0, 0.15, -0.2})
    setVehicleHandling(v, "percentSubmerged", 75)
    setVehicleHandling(v, "tractionMultiplier", 1.15)
    setVehicleHandling(v, "tractionLoss", 0.9)
    setVehicleHandling(v, "tractionBias", 0.497)
    setVehicleHandling(v, "numberOfGears", 6)

    -- Velocidad
    setVehicleHandling(v, "maxVelocity", 520)
    setVehicleHandling(v, "engineAcceleration", 55)
    setVehicleHandling(v, "engineInertia", 12)

    setVehicleHandling(v, "driveType", "awd")
    setVehicleHandling(v, "engineType", "petrol")

    setVehicleHandling(v, "brakeDeceleration", 240)
    setVehicleHandling(v, "ABS", false)
    setVehicleHandling(v, "steeringLock", 35)

    -- Suspensión más alta
    setVehicleHandling(v, "suspensionForceLevel", 2.0)
    setVehicleHandling(v, "suspensionDamping", 0.55)
    setVehicleHandling(v, "suspensionHighSpeedDamping", 0.2)
    setVehicleHandling(v, "suspensionUpperLimit", 0.60)
    setVehicleHandling(v, "suspensionLowerLimit", -0.25)
    setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)

    setVehicleHandling(v, "seatOffsetDistance", 0.2)
    setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
    setVehicleHandling(v, "monetary", 25000)
    setVehicleHandling(v, "modelFlags", 0x40000001)
    setVehicleHandling(v, "handlingFlags", 0x10308803)
    setVehicleHandling(v, "headLight", 0)
    setVehicleHandling(v, "tailLight", 1)
    setVehicleHandling(v, "animGroup", 0)
end
-- ============================================================
-- [[CONCESIONARIO]] 521-fcr-900
-- Modelo ID: 521
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[521] = function(v)
     --ID do Veiculo que deseja setar a hand
    	setVehicleHandling(v, "mass", 7000) --Massa do veículo no caso 5999
    	setVehicleHandling(v, "turnMass", 5999)
    	setVehicleHandling(v, "maxVelocity", 262.5) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 52.5) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 5.0)
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 120) --Força do freio
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "steeringLock", 45.0)
    	setVehicleHandling(v, "tractionMultiplier", 1.51)
    	setVehicleHandling(v, "tractionLoss", 1.15)
    	setVehicleHandling(v, "tractionBias", 0.5)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "dragCoeff",0.0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 522 / 581 / 586 — misma lógica de velocidad
-- 586 = Wayfarer (customs PD/EMS/Ducati etc.) — usa SUS flags, no los de NRG
-- Mantener en sync con BIKE_CONCE_CFG en client.lua
-- ============================================================
local function applyConceMotoHandling(v, modelId)
    local orig = getOriginalHandling(modelId) or {}
    -- NRG/BF-400 pueden compartir flags; Wayfarer debe conservar los propios (animación)
    local flagSource = orig
    if modelId == 522 or modelId == 581 then
        flagSource = getOriginalHandling(522) or orig
    end

    setVehicleHandling(v, "mass", 650)
    setVehicleHandling(v, "turnMass", 900)
    setVehicleHandling(v, "engineType", "petrol")
    setVehicleHandling(v, "driveType", "rwd")
    setVehicleHandling(v, "maxVelocity", 300)
    setVehicleHandling(v, "engineAcceleration", 20.5)
    setVehicleHandling(v, "engineInertia", 14)
    setVehicleHandling(v, "dragCoeff", 0.55)
    setVehicleHandling(v, "tractionMultiplier", 2.20)
    setVehicleHandling(v, "tractionLoss", 0.78)
    setVehicleHandling(v, "tractionBias", 0.50)
    setVehicleHandling(v, "steeringLock", 22)
    setVehicleHandling(v, "brakeDeceleration", 85)
    setVehicleHandling(v, "brakeBias", 0.53)
    setVehicleHandling(v, "centerOfMass", { 0, 0.08, -0.60 })
    setVehicleHandling(v, "suspensionForceLevel", 1.8)
    setVehicleHandling(v, "suspensionDamping", 0.25)
    setVehicleHandling(v, "suspensionHighSpeedDamping", 3.5)
    setVehicleHandling(v, "suspensionUpperLimit", 0.25)
    setVehicleHandling(v, "suspensionLowerLimit", -0.12)
    setVehicleHandling(v, "suspensionFrontRearBias", 0.50)
    setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.25)

    if orig.numberOfGears then
        setVehicleHandling(v, "numberOfGears", orig.numberOfGears)
    end
    if flagSource.modelFlags then
        setVehicleHandling(v, "modelFlags", flagSource.modelFlags)
    end
    if flagSource.handlingFlags then
        setVehicleHandling(v, "handlingFlags", flagSource.handlingFlags)
    end
    if orig.animGroup ~= nil then
        setVehicleHandling(v, "animGroup", orig.animGroup)
    end

    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

HANDLINGS[522] = function(v)
    applyConceMotoHandling(v, 522)
end

HANDLINGS[581] = function(v)
    applyConceMotoHandling(v, 581)
end

HANDLINGS[586] = function(v)
    applyConceMotoHandling(v, 586)
end

-- Custom PD Ducati (80024) — base Wayfarer (586) para anim/posición,
-- con velocidad tipo moto deportiva.
HANDLINGS[80024] = function(v)
    local orig = getOriginalHandling(586) or {}
    setVehicleHandling(v, "mass", 650)
    setVehicleHandling(v, "turnMass", 900)
    setVehicleHandling(v, "engineType", "petrol")
    setVehicleHandling(v, "driveType", "rwd")
    setVehicleHandling(v, "maxVelocity", 340)
    setVehicleHandling(v, "engineAcceleration", 42)
    setVehicleHandling(v, "engineInertia", 8)
    setVehicleHandling(v, "dragCoeff", 0.35)
    setVehicleHandling(v, "tractionMultiplier", 2.35)
    setVehicleHandling(v, "tractionLoss", 0.82)
    setVehicleHandling(v, "tractionBias", 0.50)
    setVehicleHandling(v, "steeringLock", 35)
    setVehicleHandling(v, "brakeDeceleration", 95)
    setVehicleHandling(v, "brakeBias", 0.53)
    setVehicleHandling(v, "centerOfMass", { 0, 0.05, -0.45 })
    setVehicleHandling(v, "suspensionForceLevel", 1.6)
    setVehicleHandling(v, "suspensionDamping", 0.22)
    setVehicleHandling(v, "suspensionHighSpeedDamping", 2.5)
    setVehicleHandling(v, "suspensionUpperLimit", 0.25)
    setVehicleHandling(v, "suspensionLowerLimit", -0.12)
    setVehicleHandling(v, "suspensionFrontRearBias", 0.50)
    setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.20)
    if orig.numberOfGears then
        setVehicleHandling(v, "numberOfGears", orig.numberOfGears)
    end
    -- Flags de Wayfarer: conserva animación/posición de manejo
    if orig.modelFlags then
        setVehicleHandling(v, "modelFlags", orig.modelFlags)
    end
    if orig.handlingFlags then
        setVehicleHandling(v, "handlingFlags", orig.handlingFlags)
    end
    if orig.animGroup ~= nil then
        setVehicleHandling(v, "animGroup", orig.animGroup)
    end
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end
-- ============================================================
-- [[MECA]] 525-grua-meca
-- Modelo ID: 525
-- ============================================================
HANDLINGS[525] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 150)
            setVehicleHandling(v, "engineAcceleration", 26.25)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 180)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CONCESIONARIO]] 529-sequdia
-- Modelo ID: 529
-- ============================================================
HANDLINGS[529] = function(v)
        setVehicleHandling(v, "tractionMultiplier", 1.15)
        setVehicleHandling(v, "tractionLoss", 0.90)

        setVehicleHandling(v, "engineAcceleration", 22.5)
        setVehicleHandling(v, "engineInertia", 15)
        setVehicleHandling(v, "maxVelocity", 225)

        setVehicleHandling(v, "driveType", "awd")
        setVehicleHandling(v, "steeringLock", 30)
        setVehicleHandling(v, "dragCoeff", 2.2)
        setVehicleHandling(v, "numberOfGears", 5)

        setVehicleHandling(v, "suspensionForceLevel", 1.1)
        setVehicleHandling(v, "suspensionDamping", 0.75)
        setVehicleHandling(v, "suspensionUpperLimit", 0.27)
        setVehicleHandling(v, "suspensionFrontRearBias", 0.52)

        setVehicleHandling(v, "mass", 1800)
        setVehicleHandling(v, "turnMass", 3800)
        setVehicleHandling(v, "centerOfMass", { 0, 0, -0.45 })
        setVehicleHandling(v, "brakeDeceleration", 180)
        setVehicleHandling(v, "collisionDamageMultiplier", 0.45)

    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 540-grandcheroke
-- Modelo ID: 540
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[540] = function(v)
        -- Tracción y agarre
        setVehicleHandling(v, "tractionMultiplier", 1.15)   -- agarre general
        setVehicleHandling(v, "tractionLoss", 0.90)        -- en curvas

        -- Aceleración equilibrada
        setVehicleHandling(v, "engineAcceleration", 22.5)
        setVehicleHandling(v, "engineInertia", 15)         -- nada de valores negativos

        -- Velocidad máxima realista
        setVehicleHandling(v, "maxVelocity", 225)

        -- Conducción
        setVehicleHandling(v, "driveType", "rwd")
        setVehicleHandling(v, "steeringLock", 30)

        -- Aerodinámica
        setVehicleHandling(v, "dragCoeff", 2.2)

        -- Caja
        setVehicleHandling(v, "numberOfGears", 5)

        -- Suspensión (estabilidad total)
        setVehicleHandling(v, "suspensionForceLevel", 1.1)
        setVehicleHandling(v, "suspensionDamping", 0.75)
        setVehicleHandling(v, "suspensionUpperLimit", 0.27)
        setVehicleHandling(v, "suspensionFrontRearBias", 0.52)

        -- Peso y estabilidad
        setVehicleHandling(v, "mass", 1600)
        setVehicleHandling(v, "turnMass", 3500)
    	setVehicleHandling(v, "centerOfMass", {0, 0, -0.4})

        -- Daño
        setVehicleHandling(v, "collisionDamageMultiplier", 0.45)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 543v
-- Modelo ID: 543
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[543] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 10.5)
    	setVehicleHandling(v, "dragCoeff", 0)
    	setVehicleHandling(v, "maxVelocity", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.2)
    	setVehicleHandling(v, "tractionLoss", 0.8)
    	setVehicleHandling(v, "centerOfMass", {0, -0.2, -0.5})
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ------------------------------------------------------------
-- [ALTERNATIVA INACTIVA] Modelo 546: [[CONCESIONARIO]] 546v
-- (No se aplica: existe otra definicion con mayor prioridad)
-- ------------------------------------------------------------
--     -- ============================================================
--     -- [[CONCESIONARIO]] 546v
--     -- Modelo ID: 546
--     -- Velocidad reducida segun salud del vehiculo
--     -- ============================================================
-- HANDLINGS_ALT[546] = function(v)
--     setVehicleHandling(v, "engineAcceleration", 8.25)
--     setVehicleHandling(v, "dragCoeff", 0)
--     setVehicleHandling(v, "maxVelocity", 127.5)
--     setVehicleHandling(v, "tractionMultiplier", 1.2)
--     setVehicleHandling(v, "tractionLoss", 0.8)
--     setVehicleHandling(v, "centerOfMass", {0, -0.2, -0.5})
--     local h = getVehicleHandling(v)
--     registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
-- end
--

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 546-mercedes
-- Modelo ID: 546
-- ============================================================
HANDLINGS[546] = function(v)

            -- ⚡ BASE EXCLUSIVA
            setVehicleHandling(v, "mass", 1200)
            setVehicleHandling(v, "turnMass", 3600)
            setVehicleHandling(v, "dragCoeff", 0.6)

            -- 🔥 AGARRE PRO
            setVehicleHandling(v, "tractionMultiplier", 2.7)
            setVehicleHandling(v, "tractionLoss", 0.42)
            setVehicleHandling(v, "tractionBias", 0.52)

            -- 🚀 POTENCIA
            setVehicleHandling(v, "maxVelocity", 630)
            setVehicleHandling(v, "engineAcceleration", 82.5)
            setVehicleHandling(v, "engineInertia", 5)

            setVehicleHandling(v, "driveType", "awd")

            -- 🛑 FRENOS PRO
            setVehicleHandling(v, "brakeDeceleration", 570)
            setVehicleHandling(v, "steeringLock", 45)

            -- 🛞 SUSPENSIÓN DEPORTIVA
            setVehicleHandling(v, "suspensionForceLevel", 4.4)
            setVehicleHandling(v, "suspensionDamping", 1.2)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.4)

            -- 🧠 CENTRO DE MASA (más estabilidad)
            setVehicleHandling(v, "centerOfMass", { 0, 0.1, -0.65 })

            -- 💥 RESISTENCIA
            setVehicleHandling(v, "collisionDamageMultiplier", 0.4)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 549v
-- Modelo ID: 549
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[549] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 15)
    	setVehicleHandling(v, "dragCoeff", 0)
    	setVehicleHandling(v, "maxVelocity", 127.5)
    	setVehicleHandling(v, "tractionMultiplier", 1.4)
    	setVehicleHandling(v, "tractionLoss", 0.8)
    	setVehicleHandling(v, "centerOfMass", {0, -0.2, -0.5})
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ------------------------------------------------------------
-- [ALTERNATIVA INACTIVA] Modelo 550: [[CONCESIONARIO]] 550v
-- (No se aplica: existe otra definicion con mayor prioridad)
-- ------------------------------------------------------------
--     -- ============================================================
--     -- [[CONCESIONARIO]] 550v
--     -- Modelo ID: 550
--     -- Velocidad reducida segun salud del vehiculo
--     -- ============================================================
-- HANDLINGS_ALT[550] = function(v)
--     setVehicleHandling(v, "engineAcceleration", 14.25)
--     setVehicleHandling(v, "dragCoeff", 0)
--     setVehicleHandling(v, "maxVelocity", 232.5)
--     setVehicleHandling(v, "tractionMultiplier", 1.2)
--     setVehicleHandling(v, "tractionLoss", 0.8)
--     setVehicleHandling(v, "centerOfMass", {0, -0.2, -0.5})
--     local h = getVehicleHandling(v)
--     registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
-- end
--

-- ============================================================
-- [[CARROS VIPS]] 550-lambourus
-- Modelo ID: 550
-- ============================================================
HANDLINGS[550] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.3)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 337.5)
            setVehicleHandling(v, "engineAcceleration", 41.25)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 195)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CONCESIONARIO]] 551v
-- Modelo ID: 551
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[551] = function(v)
        -- Tracción y agarre
        setVehicleHandling(v, "tractionMultiplier", 1.05)   -- agarre general
        setVehicleHandling(v, "tractionLoss", 0.82)        -- en curvas

        -- Aceleración equilibrada
        setVehicleHandling(v, "engineAcceleration", 16.5)
        setVehicleHandling(v, "engineInertia", 15)         -- nada de valores negativos

        -- Velocidad máxima realista
        setVehicleHandling(v, "maxVelocity", 157.5)

        -- Conducción
        setVehicleHandling(v, "driveType", "rwd")
        setVehicleHandling(v, "steeringLock", 33)

        -- Aerodinámica
        setVehicleHandling(v, "dragCoeff", 2.5)

        -- Caja
        setVehicleHandling(v, "numberOfGears", 5)

        -- Suspensión (estabilidad total)
        setVehicleHandling(v, "suspensionForceLevel", 1.1)
        setVehicleHandling(v, "suspensionDamping", 0.65)
        setVehicleHandling(v, "suspensionUpperLimit", 0.27)
        setVehicleHandling(v, "suspensionFrontRearBias", 0.52)

        -- Peso y estabilidad
        setVehicleHandling(v, "mass", 1600)
        setVehicleHandling(v, "turnMass", 3500)
        setVehicleHandling(v, "centerOfMass", {0, -0.1, -0.35})  -- estable sin volcar

        -- Daño
        setVehicleHandling(v, "collisionDamageMultiplier", 0.45)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 554-raptor
-- Modelo ID: 554
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[554] = function(v)
     --ID do Veiculo que deseja setar a hand
    	setVehicleHandling(v, "mass", 1600) --Massa do veículo no caso 1600
    	setVehicleHandling(v, "turnMass", 3000)
    	setVehicleHandling(v, "dragCoeff", 1.8)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "percentSubmerged", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.1)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "tractionBias", 0.497)
    	setVehicleHandling(v, "numberOfGears", 5)
    	setVehicleHandling(v, "maxVelocity", 187.5) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 26.25) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 15)
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 180) --Força do freio
    	setVehicleHandling(v, "ABS", false) -- Freio ABS
    	setVehicleHandling(v, "steeringLock", 35)
    	setVehicleHandling(v, "suspensionForceLevel", 1.8)
    	setVehicleHandling(v, "suspensionDamping", 0.5)
    	setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    	setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para cima
    	setVehicleHandling(v, "suspensionLowerLimit", -0.10) -- Suspensão para baixo
    	setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    	setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    	setVehicleHandling(v, "seatOffsetDistance", 0.2)
    	setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano EX: demonstra como seu carro ira fica após uma batida simples.
    	setVehicleHandling(v, "monetary", 25000)
    	setVehicleHandling(v, "modelFlags", 0x40000001)
    	setVehicleHandling(v, "handlingFlags", 0x10308803)
    	setVehicleHandling(v, "headLight", 0)
    	setVehicleHandling(v, "tailLight", 1)
    	setVehicleHandling(v, "animGroup", 0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 555v
-- Modelo ID: 555
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[555] = function(v)
     -- aplicar handling similar al modelo 600
    	setVehicleHandling(v, "mass", 1600)
    	setVehicleHandling(v, "turnMass", 3000)
    	setVehicleHandling(v, "dragCoeff", 1.8)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "percentSubmerged", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.1)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "tractionBias", 0.497)
    	setVehicleHandling(v, "numberOfGears", 5)
    	setVehicleHandling(v, "maxVelocity", 375) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 45) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 15)
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 285) --Força do freio
    	setVehicleHandling(v, "ABS", false) -- Freio ABS
    	setVehicleHandling(v, "steeringLock", 35)
    	setVehicleHandling(v, "suspensionForceLevel", 1.8)
    	setVehicleHandling(v, "suspensionDamping", 0.5)
    	setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    	setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para arriba
    	setVehicleHandling(v, "suspensionLowerLimit", -0.03) -- Suspensão para baixo
    	setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    	setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    	setVehicleHandling(v, "seatOffsetDistance", 0.2)
    	setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano
    	setVehicleHandling(v, "monetary", 25000)
    	setVehicleHandling(v, "modelFlags", 0x40000001)
    	setVehicleHandling(v, "handlingFlags", 0x10308803)
    	setVehicleHandling(v, "headLight", 0)
    	setVehicleHandling(v, "tailLight", 1)
    	setVehicleHandling(v, "animGroup", 0)
    	local h = getVehicleHandling(v)
    	registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ------------------------------------------------------------
-- [ALTERNATIVA INACTIVA] Modelo 559: [[CONCESIONARIO]] jester-velocidad
-- (No se aplica: existe otra definicion con mayor prioridad)
-- ------------------------------------------------------------
--     -- ============================================================
--     -- [[CONCESIONARIO]] jester-velocidad
--     -- Modelo ID: 559
--     -- Velocidad reducida segun salud del vehiculo
--     -- ============================================================
-- HANDLINGS_ALT[559] = function(v)
--     --ID do Veiculo que deseja setar a hand
--     setVehicleHandling(v, "mass", 1600) --Massa do veículo no caso 1600
--     setVehicleHandling(v, "turnMass", 3000)
--     setVehicleHandling(v, "dragCoeff", 1.8)
--     setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
--     setVehicleHandling(v, "percentSubmerged", 75)
--     setVehicleHandling(v, "tractionMultiplier", 1.1)
--     setVehicleHandling(v, "tractionLoss", 0.9)
--     setVehicleHandling(v, "tractionBias", 0.497)
--     setVehicleHandling(v, "numberOfGears", 5)
--     setVehicleHandling(v, "maxVelocity", 142.5) --Velocidade Máxima
--     setVehicleHandling(v, "engineAcceleration", 16.5) -- Aceleração do Veículo
--     setVehicleHandling(v, "engineInertia", 15)
--     setVehicleHandling(v, "driveType", "awd")
--     setVehicleHandling(v, "engineType", "petrol")
--     setVehicleHandling(v, "brakeDeceleration", 165) --Força do freio
--     setVehicleHandling(v, "ABS", false) -- Freio ABS
--     setVehicleHandling(v, "steeringLock", 35)
--     setVehicleHandling(v, "suspensionForceLevel", 1.8)
--     setVehicleHandling(v, "suspensionDamping", 0.5)
--     setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
--     setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para cima
--     setVehicleHandling(v, "suspensionLowerLimit", -0.10) -- Suspensão para baixo
--     setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
--     setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
--     setVehicleHandling(v, "seatOffsetDistance", 0.2)
--     setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano EX: demonstra como seu carro ira fica após uma batida simples.
--     setVehicleHandling(v, "monetary", 25000)
--     setVehicleHandling(v, "modelFlags", 0x40000001)
--     setVehicleHandling(v, "handlingFlags", 0x10308803)
--     setVehicleHandling(v, "headLight", 0)
--     setVehicleHandling(v, "tailLight", 1)
--     setVehicleHandling(v, "animGroup", 0)
--     local h = getVehicleHandling(v)
--     registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
-- end
--

-- ============================================================
-- [[CONCESIONARIO]] 559v
-- Modelo ID: 559
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[559] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 16.5)
    	setVehicleHandling(v, "dragCoeff", 0)
    	setVehicleHandling(v, "maxVelocity", 375)
    	setVehicleHandling(v, "tractionMultiplier", 1)
    	setVehicleHandling(v, "tractionLoss", 0.8)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] sultan-lancer-evo
-- Modelo ID: 560
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[560] = function(v)


        setVehicleHandling(v, "mass", 1600)
        setVehicleHandling(v, "turnMass", 3000)
        setVehicleHandling(v, "dragCoeff", 1.8)

        setVehicleHandling(v, "centerOfMass", { 0, 0.10, -0.08 })

        setVehicleHandling(v, "percentSubmerged", 75)

        setVehicleHandling(v, "tractionMultiplier", 1.1)
        setVehicleHandling(v, "tractionLoss", 0.9)
        setVehicleHandling(v, "tractionBias", 0.50)

        setVehicleHandling(v, "numberOfGears", 5)
        setVehicleHandling(v, "maxVelocity", 225)
        setVehicleHandling(v, "engineAcceleration", 26.25)
        setVehicleHandling(v, "engineInertia", 15)
        setVehicleHandling(v, "driveType", "awd")
        setVehicleHandling(v, "engineType", "petrol")

        setVehicleHandling(v, "brakeDeceleration", 150)
        setVehicleHandling(v, "ABS", false)
        setVehicleHandling(v, "steeringLock", 35)

        setVehicleHandling(v, "suspensionForceLevel", 3.0)
        setVehicleHandling(v, "suspensionDamping", 0.85)
        setVehicleHandling(v, "suspensionHighSpeedDamping", 0.45)

        setVehicleHandling(v, "suspensionUpperLimit", 0.45)
        setVehicleHandling(v, "suspensionLowerLimit", -0.22)

        setVehicleHandling(v, "suspensionFrontRearBias", 0.53)
        setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.75)

        setVehicleHandling(v, "seatOffsetDistance", 0.2)
        setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
        setVehicleHandling(v, "monetary", 25000)

        setVehicleHandling(v, "modelFlags", 0x40000001)
        setVehicleHandling(v, "handlingFlags", 0x10308803)
        setVehicleHandling(v, "headLight", 0)
        setVehicleHandling(v, "tailLight", 1)
        setVehicleHandling(v, "animGroup", 0)

        local h = getVehicleHandling(v)
        registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CARROS VIPS]] 561-mercedesbrabus
-- Modelo ID: 561
-- ============================================================
HANDLINGS[561] = function(v)
            setVehicleHandling(v, "mass", 1600)
            setVehicleHandling(v, "turnMass", 3000)
            setVehicleHandling(v, "dragCoeff", 1.8)
            setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
            setVehicleHandling(v, "percentSubmerged", 75)
            setVehicleHandling(v, "tractionMultiplier", 1.1)
            setVehicleHandling(v, "tractionLoss", 0.9)
            setVehicleHandling(v, "tractionBias", 0.497)
            setVehicleHandling(v, "numberOfGears", 5)
            setVehicleHandling(v, "maxVelocity", 262.5)
            setVehicleHandling(v, "engineAcceleration", 30)
            setVehicleHandling(v, "engineInertia", 15)
            setVehicleHandling(v, "driveType", "awd")
            setVehicleHandling(v, "engineType", "petrol")
            setVehicleHandling(v, "brakeDeceleration", 210)
            setVehicleHandling(v, "ABS", false)
            setVehicleHandling(v, "steeringLock", 35)
            setVehicleHandling(v, "suspensionForceLevel", 1.8)
            setVehicleHandling(v, "suspensionDamping", 0.5)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
            setVehicleHandling(v, "suspensionUpperLimit", 0.3)
            setVehicleHandling(v, "suspensionLowerLimit", -0.10)
            setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
            setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
            setVehicleHandling(v, "seatOffsetDistance", 0.2)
            setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
            setVehicleHandling(v, "monetary", 25000)
            setVehicleHandling(v, "modelFlags", 0x40000001)
            setVehicleHandling(v, "handlingFlags", 0x10308803)
            setVehicleHandling(v, "headLight", 0)
            setVehicleHandling(v, "tailLight", 1)
            setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 565-vel-camaro
-- Modelo ID: 565
-- ============================================================
HANDLINGS[565] = function(v)

            -- ⚡ BASE EXCLUSIVA
            setVehicleHandling(v, "mass", 1400)
            setVehicleHandling(v, "turnMass", 2800)
            setVehicleHandling(v, "dragCoeff", 1.2)

            -- 🔥 AGARRE PRO
            setVehicleHandling(v, "tractionMultiplier", 1.35)
            setVehicleHandling(v, "tractionLoss", 0.88)
            setVehicleHandling(v, "tractionBias", 0.52)

            -- 🚀 POTENCIA
            setVehicleHandling(v, "maxVelocity", 277.5)
            setVehicleHandling(v, "engineAcceleration", 32.25)
            setVehicleHandling(v, "engineInertia", 10)

            setVehicleHandling(v, "driveType", "awd")

            -- 🛑 FRENOS PRO
            setVehicleHandling(v, "brakeDeceleration", 285)
            setVehicleHandling(v, "steeringLock", 40)

            -- 🛞 SUSPENSIÓN DEPORTIVA
            setVehicleHandling(v, "suspensionForceLevel", 2.2)
            setVehicleHandling(v, "suspensionDamping", 0.6)
            setVehicleHandling(v, "suspensionHighSpeedDamping", 0.2)

            -- 🧠 CENTRO DE MASA (más estabilidad)
            setVehicleHandling(v, "centerOfMass", { 0, 0.1, -0.5 })

            -- 💥 RESISTENCIA
            setVehicleHandling(v, "collisionDamageMultiplier", 0.4)
end

-- ============================================================
-- [[CONCESIONARIO]] 579v
-- Modelo ID: 579
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[579] = function(v)
    setVehicleHandling(v, "mass", 1600)
    setVehicleHandling(v, "turnMass", 3000)
    setVehicleHandling(v, "dragCoeff", 1.8)
    setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 })
    setVehicleHandling(v, "percentSubmerged", 75)
    setVehicleHandling(v, "tractionMultiplier", 1.1)
    setVehicleHandling(v, "tractionLoss", 0.9)
    setVehicleHandling(v, "tractionBias", 0.497)
    setVehicleHandling(v, "numberOfGears", 5)
    setVehicleHandling(v, "maxVelocity", 262.5)
    setVehicleHandling(v, "engineAcceleration", 30)
    setVehicleHandling(v, "engineInertia", 15)
    setVehicleHandling(v, "driveType", "awd")
    setVehicleHandling(v, "engineType", "petrol")
    setVehicleHandling(v, "brakeDeceleration", 210)
    setVehicleHandling(v, "ABS", false)
    setVehicleHandling(v, "steeringLock", 35)
    setVehicleHandling(v, "suspensionForceLevel", 1.8)
    setVehicleHandling(v, "suspensionDamping", 0.5)
    setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    setVehicleHandling(v, "suspensionUpperLimit", 0.3)
    setVehicleHandling(v, "suspensionLowerLimit", -0.10)
    setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    setVehicleHandling(v, "seatOffsetDistance", 0.2)
    setVehicleHandling(v, "collisionDamageMultiplier", 0.60)
    setVehicleHandling(v, "monetary", 25000)
    setVehicleHandling(v, "modelFlags", 0x40000001)
    setVehicleHandling(v, "handlingFlags", 0x10308803)
    setVehicleHandling(v, "headLight", 0)
    setVehicleHandling(v, "tailLight", 1)
    setVehicleHandling(v, "animGroup", 0)
end

-- ============================================================
-- [[CONCESIONARIO]] 580-cadilacc
-- Modelo ID: 580
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[580] = function(v)
     --ID do Veiculo que deseja setar a hand
    	setVehicleHandling(v, "mass", 1600) --Massa do veículo no caso 1600
    	setVehicleHandling(v, "turnMass", 3000)
    	setVehicleHandling(v, "dragCoeff", 1.8)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "percentSubmerged", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.1)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "tractionBias", 0.497)
    	setVehicleHandling(v, "numberOfGears", 5)
    	setVehicleHandling(v, "maxVelocity", 187.5) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 22.5) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 15)
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 210) --Força do freio
    	setVehicleHandling(v, "ABS", false) -- Freio ABS
    	setVehicleHandling(v, "steeringLock", 35)
    	setVehicleHandling(v, "suspensionForceLevel", 1.8)
    	setVehicleHandling(v, "suspensionDamping", 0.5)
    	setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    	setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para cima
    	setVehicleHandling(v, "suspensionLowerLimit", -0.10) -- Suspensão para baixo
    	setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    	setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    	setVehicleHandling(v, "seatOffsetDistance", 0.2)
    	setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano EX: demonstra como seu carro ira fica após uma batida simples.
    	setVehicleHandling(v, "monetary", 25000)
    	setVehicleHandling(v, "modelFlags", 0x40000001)
    	setVehicleHandling(v, "handlingFlags", 0x10308803)
    	setVehicleHandling(v, "headLight", 0)
    	setVehicleHandling(v, "tailLight", 1)
    	setVehicleHandling(v, "animGroup", 0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 585v
-- Modelo ID: 585
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[585] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 15)
    	setVehicleHandling(v, "dragCoeff", 0.9)
    	setVehicleHandling(v, "maxVelocity", 161.25)
    	setVehicleHandling(v, "tractionMultiplier", 2) -- suspension para que no vuelque
    	setVehicleHandling(v, "tractionLoss", 0.8)
    	setVehicleHandling(v, "centerOfMass", {0, 0, -0.5})
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 587v
-- Modelo ID: 587
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[587] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 15)
    	setVehicleHandling(v, "dragCoeff", 0.9)
    	setVehicleHandling(v, "maxVelocity", 157.5)
    	setVehicleHandling(v, "tractionMultiplier", 2) -- manera de girar cuanto mas subas mejor gira , cuanto mas le bajes peor gira
    	setVehicleHandling(v, "tractionLoss", 0.8)
    	setVehicleHandling(v, "centerOfMass", {0, 0, -0.5}) -- suspension
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end


-- ============================================================
-- [[CONCESIONARIO]] 600
-- Modelo ID: 600
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[600] = function(v)
     --ID do Veiculo que deseja setar a hand
    	setVehicleHandling(v, "mass", 1600) --Massa do veículo no caso 1600
    	setVehicleHandling(v, "turnMass", 3000)
    	setVehicleHandling(v, "dragCoeff", 1.8)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "percentSubmerged", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.1)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "tractionBias", 0.497)
    	setVehicleHandling(v, "numberOfGears", 5)
    	setVehicleHandling(v, "maxVelocity", 375) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 45) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 15)
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 285) --Força do freio
    	setVehicleHandling(v, "ABS", false) -- Freio ABS
    	setVehicleHandling(v, "steeringLock", 35)
    	setVehicleHandling(v, "suspensionForceLevel", 1.8)
    	setVehicleHandling(v, "suspensionDamping", 0.5)
    	setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    	setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para cima
    	setVehicleHandling(v, "suspensionLowerLimit", -0.03) -- Suspensão para baixo
    	setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    	setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    	setVehicleHandling(v, "seatOffsetDistance", 0.2)
    	setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano EX: demonstra como seu carro ira fica após uma batida simples.
    	setVehicleHandling(v, "monetary", 25000)
    	setVehicleHandling(v, "modelFlags", 0x40000001)
    	setVehicleHandling(v, "handlingFlags", 0x10308803)
    	setVehicleHandling(v, "headLight", 0)
    	setVehicleHandling(v, "tailLight", 1)
    	setVehicleHandling(v, "animGroup", 0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 602v
-- Modelo ID: 602
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[602] = function(v)
    	setVehicleHandling(v, "engineAcceleration", 13.5)
    	setVehicleHandling(v, "dragCoeff", 1.5)
    	setVehicleHandling(v, "maxVelocity", 195)
    	setVehicleHandling(v, "tractionMultiplier", 1.5)
    	setVehicleHandling(v, "tractionLoss", 0.8)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end

-- ============================================================
-- [[CONCESIONARIO]] 603-Mercedes
-- Modelo ID: 603
-- Velocidad reducida segun salud del vehiculo
-- ============================================================
HANDLINGS[603] = function(v)
     --ID do Veiculo que deseja setar a hand
    	setVehicleHandling(v, "mass", 2600) --Massa do veículo no caso 1600
    	setVehicleHandling(v, "turnMass", 3000)
    	setVehicleHandling(v, "dragCoeff", 1.8)
    	setVehicleHandling(v, "centerOfMass", { 0, 0.15, -0.3 } )
    	setVehicleHandling(v, "percentSubmerged", 75)
    	setVehicleHandling(v, "tractionMultiplier", 1.1)
    	setVehicleHandling(v, "tractionLoss", 0.9)
    	setVehicleHandling(v, "tractionBias", 0.497)
    	setVehicleHandling(v, "numberOfGears", 5)
    	setVehicleHandling(v, "maxVelocity", 225) --Velocidade Máxima
    	setVehicleHandling(v, "engineAcceleration", 37.5) -- Aceleração do Veículo
    	setVehicleHandling(v, "engineInertia", 15)
    	setVehicleHandling(v, "driveType", "awd")
    	setVehicleHandling(v, "engineType", "petrol")
    	setVehicleHandling(v, "brakeDeceleration", 165) --Força do freio
    	setVehicleHandling(v, "ABS", false) -- Freio ABS
    	setVehicleHandling(v, "steeringLock", 35)
    	setVehicleHandling(v, "suspensionForceLevel", 1.8)
    	setVehicleHandling(v, "suspensionDamping", 0.5)
    	setVehicleHandling(v, "suspensionHighSpeedDamping", 0.1)
    	setVehicleHandling(v, "suspensionUpperLimit", 0.3) --Suspensão para cima
    	setVehicleHandling(v, "suspensionLowerLimit", -0.09) -- Suspensão para baixo
    	setVehicleHandling(v, "suspensionFrontRearBias", 0.55)
    	setVehicleHandling(v, "suspensionAntiDiveMultiplier", 0.5)
    	setVehicleHandling(v, "seatOffsetDistance", 0.2)
    	setVehicleHandling(v, "collisionDamageMultiplier", 0.60) -- Multiplicador de dano EX: demonstra como seu carro ira fica após uma batida simples.
    	setVehicleHandling(v, "monetary", 25000)
    	setVehicleHandling(v, "modelFlags", 0x40000001)
    	setVehicleHandling(v, "handlingFlags", 0x10308803)
    	setVehicleHandling(v, "headLight", 0)
    	setVehicleHandling(v, "tailLight", 1)
    	setVehicleHandling(v, "animGroup", 0)
    local h = getVehicleHandling(v)
    registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
end
