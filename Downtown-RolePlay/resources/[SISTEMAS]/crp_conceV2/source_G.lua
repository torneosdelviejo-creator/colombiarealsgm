Config = {}

Config.Categories = {
    "Todos", "Nuevos", "Motocicletas", "Exclusivos"
}
-- 1755.04296875, -1114.7099609375, 25.079999923706
  
Config.Marker = {x = 1785.337890625, y = -1136.181640625, z = 24.214698791504 - 0.5, type = "cylinder", size = 1.5, color = {0, 150, 255, 150}}
-- 1751.1884765625, -1141.2392578125, 24.114513397217
Config.SpawnPositions = {
    { x = 1785.337890625, y = -1136.181640625, z = 24.214698791504, rot = 284.67932128906}
}

Config.Camera = {
    x = 140.52, y = -253.65, z = 3.99,
    lx = 157.59, ly = -253.99, lz = 1.57
}

Config.PreviewLocation = {x = 152.91, y = -253.94, z = 1.57, rz = 90}

vehiclesTable = {
    -- Vehiculos nuevos (custom)
    {model=80031, name="Chevrolet Aveo Tuning", cost=45000000, category="Nuevos", vip=false, maletero=5, frenos=5, aceleracion=6, velocidad=6, stock=30, nuevo=true},
    {model=80026, name="Kia K5 2023", cost=200000000, category="Nuevos", vip=false, maletero=5, frenos=6, aceleracion=7, velocidad=7, stock=30, nuevo=true},
    {model=80027, name="Volkswagen Beetle 1984", cost=1550000000, category="Nuevos", vip=false, maletero=3, frenos=4, aceleracion=5, velocidad=5, stock=30, nuevo=true},
    {model=80030, name="Mitsubishi Eclipse", cost=1600000000, category="Nuevos", vip=false, maletero=4, frenos=7, aceleracion=8, velocidad=8, stock=30, nuevo=true},
    {model=80028, name="Toyota Tundra TRD Pro", cost=1650000000, category="Nuevos", vip=false, maletero=8, frenos=6, aceleracion=6, velocidad=6, stock=30, nuevo=true},
    {model=80032, name="BMW X6 E71", cost=1700000000, category="Nuevos", vip=false, maletero=7, frenos=6, aceleracion=7, velocidad=7, stock=30, nuevo=true},
    {model=80029, name="Suzuki DR-650", cost=180000000, category="Motocicletas", vip=false, maletero=4, frenos=7, aceleracion=6, velocidad=7, stock=30, nuevo=true},

    {model=573, name="Camion Dunne (Operaciones espciales)", cost=700000000, category="Nuevos", vip=false, maletero=4, frenos=7, aceleracion=6, velocidad=7, stock=30, nuevo=true},
    {model=609, name="Furgoneta Chevrolet", cost=500000000, category="Nuevos", vip=false, maletero=4, frenos=7, aceleracion=6, velocidad=7, stock=30, nuevo=true},
    {model=493, name="Lancha Pequeña Dinghy", cost=800000000, category="Nuevos", vip=false, maletero=4, frenos=7, aceleracion=6, velocidad=7, stock=30, nuevo=true},


    -- Exclusivos
    {model=558, name="Lamborghini Huracan", cost=1600000000, category="Exclusivos", vip=false, maletero=6, frenos=3, aceleracion=8, velocidad=5, stock=21},
    {model=540, name="Jeep Cherokee", cost=2950000000, category="Exclusivos", vip=false, maletero=6, frenos=3, aceleracion=8, velocidad=5, stock=21},
    {model=603, name="Mercedes AMG GT Nemesis", cost=1550000000, category="Exclusivos", vip=true, maletero=6, frenos=3, aceleracion=8, velocidad=5, stock=21},
    {model=555, name="Lamborghini Centenario", cost=1550000000, category="Exclusivos", vip=true, maletero=6, frenos=3, aceleracion=8, velocidad=5, stock=21},
    {model=467, name="Lamborghini Aventador", cost=1600000000, category="Exclusivos", vip=true, maletero=6, frenos=3, aceleracion=10, velocidad=9, stock=21},
    {model=600, name="Aston Martin Vulcan Maidrise", cost=1550000000, category="Exclusivos", vip=true, maletero=6, frenos=3, aceleracion=8, velocidad=5, stock=21},

    -- Motocicletas
    {model=462, name="Honda FI", cost=15000000, category="Motocicletas", vip=false, maletero=6, frenos=3, aceleracion=8, velocidad=5, stock=21},
    {model=586, name="Yamaha Nmax", cost=75000000, category="Motocicletas", vip=false, maletero=6, frenos=9, aceleracion=4, velocidad=6, stock=21},
    {model=468, name="Yamaha DT", cost=100000000, category="Motocicletas", vip=false, maletero=4, frenos=7, aceleracion=5, velocidad=7, stock=21},
    {model=461, name="Kawasaki Z1000", cost=250000000, category="Motocicletas", vip=false, maletero=6, frenos=6, aceleracion=4, velocidad=6, stock=21},
    {model=581, name="Ducati Panigale", cost=350000000, category="Motocicletas", vip=false, maletero=6, frenos=4, aceleracion=1, velocidad=9, stock=21},
    {model=521, name="BMW S1000RR", cost=350000000, category="Motocicletas", vip=false, maletero=6, frenos=4, aceleracion=1, velocidad=9, stock=21},
    {model=522, name="Yamaha Mt-09", cost=500000000, category="Motocicletas", vip=false, maletero=7, frenos=11, aceleracion=3, velocidad=2, stock=21},
    {model=463, name="Moto Taxi", cost=40000000, category="Motocicletas", vip=false, maletero=6, frenos=7, aceleracion=7, velocidad=5, stock=21},
    {model=80007, name="Yamaha XT660", cost=300000000, category="Motocicletas", vip=false, maletero=6, frenos=8, aceleracion=5, velocidad=7, stock=15},
    {model=80005, name="Honda XRE 300", cost=150000000, category="Motocicletas", vip=false, maletero=6, frenos=8, aceleracion=5, velocidad=7, stock=15},
    {model=80008, name="Cuatrimoto Yamaha", cost=125000000, category="Motocicletas", vip=false, maletero=6, frenos=5, aceleracion=6, velocidad=7, stock=15},
    {model=80009, name="Yamaha YZF 450", cost=350000000, category="Motocicletas", vip=false, maletero=4, frenos=8, aceleracion=7, velocidad=8, stock=15},
    {model=80013, name="Honda X-ADV", cost=400000000, category="Motocicletas", vip=false, maletero=6, frenos=8, aceleracion=4, velocidad=7, stock=15},
}

Config.cupones = {

    {codigo = "PROMO15", porcentaje = 15},

}