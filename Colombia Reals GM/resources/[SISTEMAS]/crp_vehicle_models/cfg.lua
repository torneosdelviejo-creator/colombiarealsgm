--[[
  Configura cada vehículo custom aquí.

  - id        → número único (createVehicle / exports.newmodels_red:createVehicle).
  - base_id   → ID GTA base (manejo / tipo de vehículo).
  - name      → etiqueta para logs.
  - dff, txd  → Relativo a ESTE resource: "assets/vehicles/mi_auto.dff" (y declara cada <file> en meta.xml).
                O absoluto a otro resource: ":canam/landstal.dff" (recomendado si el mod ya está en otro resource).

  canam solo reemplaza el modelo en cliente (engineReplaceModel); aquí newmodels_red valida archivos en SERVIDOR con fileExists.
  Si "assets/vehicles/landstal.dff" da error, usa ":canam/..." o comprueba que el archivo exista en el VPS y en meta.xml.

  Opcionales: metaDownloadFalse, disableAutoFree, lodDistance, alphaTransparency, physicalPropsGroup
]]

VehicleModelsCfg = {
    vehicles = {
        -- Ejemplo (descomenta cuando tengas los archivos):
        {
          id = 80006,
          base_id = 586,
          name = "BMW R1200GS",
          dff = "assets/vehicles/80006.dff",
          txd = "assets/vehicles/80006.txd",
      },
      {
          id = 80007,
          base_id = 468,
          name = "Yamaha XT660",
          dff = "assets/vehicles/80007.dff",
          txd = "assets/vehicles/80007.txd",
      },
      {
          id = 80008,
          base_id = 471,
          name = "Cuatrimoto Yamaha",
          dff = "assets/vehicles/80008.dff",
          txd = "assets/vehicles/80008.txd",
      },
      {
          id = 80009,
          base_id = 468,
          name = "YamahaYZF-450",
          dff = "assets/vehicles/80009.dff",
          txd = "assets/vehicles/80009.txd",
      },
      {
          id = 80010,
          base_id = 586,
          name = "Ducaty",
          dff = "assets/vehicles/80010.dff",
          txd = "assets/vehicles/80010.txd",
      },
      {
          id = 80011,
          base_id = 596,
          name = "Vehiculo de Transito",
          dff = "assets/vehicles/80011.dff",
          txd = "assets/vehicles/80011.txd",
      },
      {
          id = 80012,
          base_id = 581,
          name = "Honda H2",
          dff = "assets/vehicles/80012.dff",
          txd = "assets/vehicles/80012.txd",
      },
      {
          id = 80013,
          base_id = 586,
          name = "Honda X-ADV",
          dff = "assets/vehicles/80013.dff",
          txd = "assets/vehicles/80013.txd",
      },
      {
          id = 80014,
          base_id = 506,
          name = "Bugatti Bolide",
          dff = "assets/vehicles/80014.dff",
          txd = "assets/vehicles/80014.txd",
      },

      {
          id = 80015,
          base_id = 586,
          name = "EMS MOTO",
          dff = "assets/vehicles/80015.dff",
          txd = "assets/vehicles/80015.txd",
      },
      {
          id = 80016,
          base_id = 586,
          name = "PD MOTO",
          dff = "assets/vehicles/80016.dff",
          txd = "assets/vehicles/80016.txd",
      },
      {
          id = 80017,
          base_id = 561,
          name = "Mercedes 6x6 Nottuju",
          dff = "assets/vehicles/80017.dff",
          txd = "assets/vehicles/80017.txd",
      },
      {
          id = 80018,
          base_id = 567,
          name = "Lambo Nottuju",
          dff = "assets/vehicles/80018.dff",
          txd = "assets/vehicles/80018.txd",
      },
      {
          id = 80019,
          base_id = 561,
          name = "Ram David Leon",
          dff = "assets/vehicles/80019.dff",
          txd = "assets/vehicles/80019.txd",
      },
      {
          id = 80020,
          base_id = 580,
          name = "Cadilac Exclusiva",
          dff = "assets/vehicles/80020.dff",
          txd = "assets/vehicles/80020.txd",
      },

      {
          id = 80021,
          base_id = 517,
          name = "Lamborghini Veneno Nottuju",
          dff = "assets/vehicles/80021.dff",
          txd = "assets/vehicles/80021.txd",
      },

      {
          id = 80022,
          base_id = 517,
          name = "Apollo Nottuju",
          dff = "assets/vehicles/80022.dff",
          txd = "assets/vehicles/80022.txd",
      },

      {
          id = 80023,
          base_id = 561,
          name = "Bentley Bentayga Nottuju",
          dff = "assets/vehicles/80023.dff",
          txd = "assets/vehicles/80023.txd",
      },
      {
          id = 80024,
          base_id = 586,
          name = "PDDUC",
          dff = "assets/vehicles/80024.dff",
          txd = "assets/vehicles/80024.txd",
      },

      {
          id = 80025,
          base_id = 561,
          name = "Dodge Challenger Hellcat Nottuju",
          dff = "assets/vehicles/80025.dff",
          txd = "assets/vehicles/80025.txd",
      },
      {
          id = 80026,
          base_id = 562,
          name = "Kia K5 2023",
          dff = "assets/vehicles/80026.dff",
          txd = "assets/vehicles/80026.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },
      {
          id = 80027,
          base_id = 545,
          name = "Volkswagen Beetle 1984",
          dff = "assets/vehicles/80027.dff",
          txd = "assets/vehicles/80027.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },
      {
          id = 80028,
          base_id = 579,
          name = "Toyota Tundra TRD Pro 2022",
          dff = "assets/vehicles/80028.dff",
          txd = "assets/vehicles/80028.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },
      {
          id = 80029,
          base_id = 468,
          name = "Suzuki DR-650",
          dff = "assets/vehicles/80029.dff",
          txd = "assets/vehicles/80029.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },
      {
          id = 80030,
          base_id = 562,
          name = "Mitsubishi Eclipse",
          dff = "assets/vehicles/80030.dff",
          txd = "assets/vehicles/80030.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },
      {
          id = 80031,
          base_id = 526,
          name = "Chevrolet Aveo Tuning",
          dff = "assets/vehicles/80031.dff",
          txd = "assets/vehicles/80031.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },
      {
          id = 80032,
          base_id = 579,
          name = "BMW X6 E71",
          dff = "assets/vehicles/80032.dff",
          txd = "assets/vehicles/80032.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },
      {
          id = 80033,
          base_id = 561,
          name = "Toyota Fortuner Juan Morillo",
          dff = "assets/vehicles/80033.dff",
          txd = "assets/vehicles/80033.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },

      {
          id = 80034,
          base_id = 554,
          name = "Toyota Land Cruiser Ganaderia FJ",
          dff = "assets/vehicles/80034.dff",
          txd = "assets/vehicles/80034.txd",
          loadFilesWithBaseModel = true,
          metaDownloadFalse = true,
      },
    },
}
