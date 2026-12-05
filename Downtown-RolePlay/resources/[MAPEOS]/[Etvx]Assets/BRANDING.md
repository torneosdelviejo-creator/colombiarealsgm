## Logo y color global

`EtvxAssetsSource` conserva el código fuente con un nombre diferente al resource activo para evitar duplicados en MTA. El manifest mantiene `resourceName = "[Etvx]Assets"`, por lo que los ZIPs se generan con el nombre correcto. En el servidor local, utiliza la copia compilada de `#Energy_Guard/#Assets/[Etvx]Assets`.

Edita `branding.lua`: activa `logo.enabled` y/o `color.enabled`. El color es RGB; la transparencia de cada control se conserva. Reemplaza `files/images/brand-logo.png` con tu PNG. Estos archivos son editables en la versión protegida.

Con los interruptores desactivados se usa la configuración de cada sistema. Para excepciones, agrega el nombre exacto del resource en `systems`; `logo = false` y `color = false` conservan sus valores propios. Cada sistema también tiene `AssetsIntegracion = { logo = true, color = true }` dentro de su Config normal (`Etvx_G.lua`, `config.lua` o `gZili.lua`). Cambia cada opción a `false` para conservar el logo o el color de ese sistema.

La integración cliente está al principio del primer Lua cliente existente, normalmente `Etvx_U.lua`, antes de crear colores y texturas. No requiere archivos `Etvx_Branding_C.lua` ni `Etvx_Branding_G.lua`. El Config sigue editable y sin compilar; el bloque cliente se protege junto con el archivo que lo contiene.

Reinicia Assets y los sistemas para aplicar todos los cambios, incluidos paneles con imágenes o render targets precargados. Si Assets se detiene o el logo no existe, se recuperan los valores propios. Los colores de vida, errores y categorías no son el acento global.
