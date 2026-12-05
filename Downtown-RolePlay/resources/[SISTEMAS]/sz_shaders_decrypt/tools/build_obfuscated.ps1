# Build ofuscado + encriptado de sz_shaders desde sz_shaders_decrypt
$ErrorActionPreference = 'Stop'

$dec  = 'e:\Personales\Script_Zone\resources\sz_shaders_decrypt'
$dst  = 'e:\Personales\Script_Zone\resources\sz_shaders'
$luac = 'E:\Personales\Colombia-RP\resources\[SISTEMAS]\america_asset_guard\tools\luac_mta.exe'

if (-not (Test-Path -LiteralPath $luac)) { throw "luac_mta.exe no encontrado: $luac" }

# --- mapas de renombre ---
$clientMap = [ordered]@{
  'rtpool.lua'      = 'c01.lua'
  'prefs.lua'       = 'c02.lua'
  'optimize.lua'    = 'c03.lua'
  'fxaa.lua'        = 'c04.lua'
  'shadows.lua'     = 'c05.lua'
  'ssao.lua'        = 'c06.lua'
  'reflections.lua' = 'c07.lua'
  'pipeline.lua'    = 'c08.lua'
  'ped_shadows.lua' = 'c09.lua'
  'theme.lua'       = 'c10.lua'
  'panel.lua'       = 'c11.lua'
  'switch.lua'      = 'c12.lua'
}

$fxMap = [ordered]@{
  'FXAA.fx'               = 'f01.fx'
  'shadows.fx'            = 'f02.fx'
  'primitive3D_ssao.fx'   = 'f03.fx'
  'primitive3D_ssao_dl.fx'= 'f04.fx'
  'ssao_dl_settings.txt'  = 'f05.txt'
  'mta-helper.fx'         = 'f06.fx'
  'car_paint.fx'          = 'f07.fx'
  'car_glass.fx'          = 'f08.fx'
  'car_shatt.fx'          = 'f09.fx'
}

$imgMap = [ordered]@{
  'smallnoise3d.dds' = 'i01.dds'
}

# Uniforms / techniques (orden: largos primero)
$varMap = [ordered]@{
  'fMXAOAmbientOcclusionAmount' = 'v08'
  'fMXAOSampleRadius'           = 'v09'
  'fMXAONormalBias'             = 'v10'
  'fMXAOFadeoutStart'           = 'v11'
  'fMXAOFadeoutEnd'             = 'v12'
  'fAOHighlightStart'           = 'v27'
  'fAOHighlightEnd'             = 'v28'
  'fAOMaxDarkness'              = 'v30'
  'fAOShadowTint'               = 'v31'
  'fAORangeCheck'               = 'v32'
  'fAOEdgeReject'               = 'v33'
  'fAONearFadeStart'            = 'v39'
  'fAONearFadeEnd'              = 'v40'
  'fAOContrast'                 = 'v29'
  'sReflectionTexture'          = 'v17'
  'sRandomTexture'              = 'v16'
  'bumpIntensity'               = 'v25'
  'envIntensity'                = 'v15'
  'fViewportSize'               = 'v02'
  'fViewportScale'              = 'v03'
  'fViewportPos'                = 'v04'
  'sAspectRatio'                = 'v06'
  'sPixelSize'                  = 'v05'
  'sRTScene'                    = 'v13'
  'sRTColor'                    = 'v14'
  'isShatter'                   = 'v26'
  'bumpSize'                    = 'v21'
  'sNorFac'                     = 'v18'
  'sPower'                      = 'v22'
  'sTex0'                       = 'v01'
  'sAdd'                        = 'v23'
  'sMul'                        = 'v24'
  'uvMul'                       = 'v19'
  'uvMov'                       = 'v20'
  'fBlend'                      = 'v07'
}

$techMap = [ordered]@{
  'car_paint_reflect_shatt'   = 't09'
  'car_paint_reflect_glass'   = 't08'
  'dxDrawPrimitive3D_ssao_dl' = 't04'
  'dxDrawPrimitive3D_ssao'    = 't03'
  'carpaint_reflect'          = 't07'
  'shadows'                   = 't02'
  'fxaa'                      = 't01'
}
# Fallback/fallback (case-insensitive en PS): se aplica aparte
$techFallback = 't99'

# Simbolos internos (funciones/structs/samplers/defines descriptivos). NO tocar g*/MTA*/semanticas.
$symMap = [ordered]@{
  'createImageProjectionMatrix' = 'x01'
  'PixelShaderFunctionBlur2'    = 'x02'
  'PixelShaderFunctionBlur1'    = 'x03'
  'PixelShaderFunctionAO'       = 'x04'
  'GetPositionFromDepth'        = 'x05'
  'GetNormalFromDepth'          = 'x06'
  'FetchDepthBufferValue'       = 'x07'
  'GetBayerFromCoordLevel'      = 'x08'
  'VertexShaderFunction'        = 'x09'
  'PixelShaderFunction'         = 'x10'
  'makeTranslation'             = 'x11'
  'LinearizeToFloat'            = 'x12'
  'InvLinearize'                = 'x13'
  'GetBlurWeight'               = 'x14'
  'cotangent_frame'             = 'x15'
  'ReflectionSampler'           = 'x16'
  'gFringeMapSampler'           = 'x17'
  'RandomSampler'               = 'x18'
  'SamplerNormal'               = 'x19'
  'SamplerScene'                = 'x20'
  'SamplerColor'                = 'x21'
  'SamplerDepth'                = 'x22'
  'sElementPosition'            = 'x23'
  'specularValue'               = 'x24'
  'refTexValue'                 = 'x25'
  'sFringeMap'                  = 'x26'
  'fxaaParams0'                 = 'x27'
  'fxaaParams1'                 = 'x28'
  'vtxInFXAA'                   = 'x29'
  'vtxOutFXAA'                  = 'x30'
  'VS_Shadows'                  = 'x31'
  'PS_Shadows'                  = 'x32'
  'MTAApplyFog'                 = 'x33'
  'GetUV'                       = 'x34'
  'Linearize'                   = 'x35'
  'Sampler0'                    = 'x36'
  'VSInput'                     = 'x37'
  'PSInput'                     = 'x38'
  'Pixel2'                      = 'x39'
  'FXAA_VS'                     = 'x40'
  'FXAA_PS'                     = 'x41'
  'baseTC1'                     = 'x42'
  'baseTC'                      = 'x43'
  'HPosition'                   = 'x44'
  'microflakePerturbationA'     = 'x46'
  'microflakePerturbation'      = 'x47'
  'normalPerturbation'          = 'x48'
  'fEnvContribution'            = 'x49'
  'flakeLayerColor'             = 'x50'
  'paintColorMid'               = 'x51'
  'paintColor2'                 = 'x52'
  'paintColor0'                 = 'x53'
  'paintColor'                  = 'x54'
  'mTangentToWorld'             = 'x55'
  'vFlakesNormal'               = 'x56'
  'vNormalWorld'                = 'x57'
  'fFresnel1Sq'                 = 'x58'
  'fFresnel1'                   = 'x59'
  'fFresnel2'                   = 'x60'
  'worldPosition'               = 'x61'
  'worldNormal'                 = 'x62'
  'reflectDir'                  = 'x63'
  'currentRay'                  = 'x64'
  'finalColor'                  = 'x65'
  'surfacealignment'            = 'x66'
  'normalweight'                = 'x67'
  'depthweight'                 = 'x68'
  'normaldiff'                  = 'x69'
  'depthdiff'                   = 'x70'
  'LinearDepth'                 = 'x71'
  'viewNormal'                  = 'x72'
  'normalTex'                   = 'x73'
  'blurDepth'                   = 'x74'
  'blurcoord'                   = 'x75'
  'tempsample'                  = 'x76'
  'centerweight'                = 'x77'
  'tempweight'                  = 'x78'
  'centerkey'                   = 'x79'
  'tempkey'                     = 'x81'
  'rangeCheck'                  = 'x83'
  'orientation'                 = 'x84'
  'vPixelSizes'                 = 'x85'
  'cSampleCenter'               = 'x86'
  'fLumBottomRight'             = 'x87'
  'fLumBottomLeft'              = 'x88'
  'fLumTopBottomRight'          = 'x89'
  'fLumBottomLeftRight'         = 'x90'
  'fLumTopBottomLeft'           = 'x91'
  'fLumTopLeftRight'            = 'x92'
  'fLumTopBottom'               = 'x93'
  'fLumLeftRight'               = 'x94'
  'fLumSubPixel'                = 'x95'
  'fLumTopCenter'               = 'x96'
  'fLumBottomCenter'            = 'x97'
  'fLumTopRight'                = 'x98'
  'fLumTopLeft'                 = 'x99'
  'fLumCenter'                  = 'y01'
  'fLumBottom'                  = 'y02'
  'fLumRight'                   = 'y03'
  'fLumLeft'                    = 'y04'
  'fLumTop'                     = 'y05'
  'fLumEndN'                    = 'y06'
  'fLumEndP'                    = 'y07'
  'fMaxRange'                   = 'y08'
  'fMinRange'                   = 'y09'
  'fGradientScaled'             = 'y10'
  'fGradientN'                  = 'y11'
  'fGradientS'                  = 'y12'
  'bHorizontalSpan'             = 'y13'
  'bGoodSpanN'                  = 'y14'
  'bGoodSpanP'                  = 'y15'
  'bLumZero'                    = 'y16'
  'bDoneN'                      = 'y17'
  'bDoneP'                      = 'y18'
  'vPositionN'                  = 'y19'
  'vPositionP'                  = 'y20'
  'fSubPixelA'                  = 'y21'
  'fSubPixelB'                  = 'y22'
  'fSubPixelG'                  = 'y23'
  'fSubPixelH'                  = 'y24'
  'fEdgeH1'                     = 'y25'
  'fEdgeV1'                     = 'y26'
  'fEdgeH2'                     = 'y27'
  'fEdgeV2'                     = 'y28'
  'fEdgeH3'                     = 'y29'
  'fEdgeV3'                     = 'y30'
  'fPairN'                      = 'y31'
  'worldPos'                    = 'y32'
  'Binormal'                    = 'y33'
  'vNp1World'                   = 'y34'
  'vNp2World'                   = 'y35'
  'vNp1'                        = 'y36'
  'vNp2'                        = 'y37'
  'vNormal'                     = 'y38'
  'vView'                       = 'y39'
  'envMap'                      = 'y40'
  'outColor'                    = 'y41'
  'viewportPosX'                = 'y42'
  'viewportPosY'                = 'y43'
  'viewportPos'                 = 'y44'
  'viewportSize'                = 'y45'
  'viewportScale'               = 'y46'
  'adjustZFactor'               = 'y47'
  'nearPlane'                   = 'y48'
  'farPlane'                    = 'y49'
  'rcpSizeX'                    = 'y50'
  'rcpSizeY'                    = 'y51'
  'sProjection'                 = 'y52'
  'viewPos'                     = 'y53'
  'SparkleTex'                  = 'y54'
  'DistanceFromCamera'          = 'y55'
  'FogAmount'                   = 'y56'
  'maptex'                      = 'y58'
  'fNdotV'                      = 'y59'
  'farClip'                     = 'y60'
  'Tangent'                     = 'y61'
  'Diffuse2'                    = 'y63'
  'UvToView'                    = 'y64'
}

# Defines / uniforms extra en settings SSAO
$extraVarMap = [ordered]@{
  'iMXAOBayerDitherLevel' = 'v34'
  'iMXAOSampleCount'      = 'v35'
  'AO_BLUR_GAMMA'          = 'v36'
  'fMXAOBlurSharpness'    = 'v37'
  'fMXAOBlurSteps'        = 'v38'
}

function Replace-Tokens([string]$text, $map) {
  foreach ($k in $map.Keys) {
    $text = $text.Replace([string]$k, [string]$map[$k])
  }
  return $text
}

function Replace-Identifiers([string]$text, $map) {
  foreach ($k in $map.Keys) {
    $escaped = [regex]::Escape([string]$k)
    $text = [regex]::Replace($text, "\b$escaped\b", [string]$map[$k])
  }
  return $text
}

function Remove-FxComments([string]$text) {
  # Bloques /* */
  $text = [regex]::Replace($text, '/\*[\s\S]*?\*/', '')
  # Lineas // o /// (no tocar http://)
  $sb = New-Object System.Text.StringBuilder
  foreach ($line in ($text -split "`r?`n", -1)) {
    $out = New-Object System.Text.StringBuilder
    $inStr = $false
    $i = 0
    $chars = $line.ToCharArray()
    while ($i -lt $chars.Length) {
      $ch = $chars[$i]
      if ($ch -eq '"') {
        [void]$out.Append($ch)
        $inStr = -not $inStr
        $i++
        continue
      }
      if (-not $inStr -and $ch -eq '/' -and ($i + 1) -lt $chars.Length -and $chars[$i + 1] -eq '/') {
        # comentario de linea
        break
      }
      [void]$out.Append($ch)
      $i++
    }
    $trimmed = $out.ToString().TrimEnd()
    if ($trimmed.Length -gt 0) {
      [void]$sb.AppendLine($trimmed)
    }
  }
  return $sb.ToString().Trim() + "`r`n"
}

function Write-Utf8NoBom([string]$path, [string]$content) {
  $utf8 = New-Object System.Text.UTF8Encoding $false
  [System.IO.File]::WriteAllText($path, $content, $utf8)
}

Write-Host '== Rebuild destino desde decrypt =='
if (Test-Path -LiteralPath $dst) {
  # conservar solo carpeta destino limpia excepto no tocar si mismo
  Get-ChildItem -LiteralPath $dst -Force | Remove-Item -Recurse -Force
} else {
  New-Item -ItemType Directory -Force -Path $dst | Out-Null
}

robocopy $dec $dst /E /XD tools /NFL /NDL /NJH /NJS /nc /ns /np | Out-Null
# quitar mapa si se copia
Remove-Item -LiteralPath (Join-Path $dst 'OBFUSCATION_MAP.txt') -Force -ErrorAction SilentlyContinue

Write-Host '== Renombrar client =='
foreach ($old in $clientMap.Keys) {
  $src = Join-Path $dst "client\$old"
  $new = Join-Path $dst "client\$($clientMap[$old])"
  if (-not (Test-Path -LiteralPath $src)) { throw "Falta client/$old" }
  Move-Item -LiteralPath $src -Destination $new -Force
}

Write-Host '== Renombrar fx =='
foreach ($old in $fxMap.Keys) {
  $src = Join-Path $dst "fx\$old"
  $new = Join-Path $dst "fx\$($fxMap[$old])"
  if (-not (Test-Path -LiteralPath $src)) { throw "Falta fx/$old" }
  Move-Item -LiteralPath $src -Destination $new -Force
}

Write-Host '== Renombrar images =='
foreach ($old in $imgMap.Keys) {
  $src = Join-Path $dst "images\$old"
  $new = Join-Path $dst "images\$($imgMap[$old])"
  if (-not (Test-Path -LiteralPath $src)) { throw "Falta images/$old" }
  Move-Item -LiteralPath $src -Destination $new -Force
}

Write-Host '== Actualizar includes FX + ofuscar/limpiar =='
Get-ChildItem -LiteralPath (Join-Path $dst 'fx') -File | ForEach-Object {
  $name = $_.Name
  $t = [System.IO.File]::ReadAllText($_.FullName)
  $t = $t.Replace('#include "mta-helper.fx"', '#include "f06.fx"')
  $t = $t.Replace('#include "ssao_dl_settings.txt"', '#include "f05.txt"')
  $t = Replace-Tokens $t $varMap
  $t = Replace-Tokens $t $extraVarMap
  $t = Replace-Tokens $t $techMap
  $t = [regex]::Replace($t, '(?i)\bfallback\b', $techFallback)

  # mta-helper: solo quitar comentarios (no renombrar g*/MTA*)
  if ($name -ne 'f06.fx') {
    $t = Replace-Identifiers $t $symMap
    $t = [regex]::Replace($t, '\bstruct\s+Pixel\b', 'struct x45')
    $t = [regex]::Replace($t, '\bPixel\b(?!Shader)', 'x45')
    $t = [regex]::Replace($t, '\b_tex0\b', 's0')
    $t = [regex]::Replace($t, '\bfAO\b', 'z01')
    $t = [regex]::Replace($t, '\bAO\b', 'z02')
    $t = [regex]::Replace($t, '\bGI\b', 'z03')
    $t = [regex]::Replace($t, '\bcenterKey\b', 'x79')
    $t = [regex]::Replace($t, '\btempKey\b', 'x81')
    $t = [regex]::Replace($t, '\bOutColor\b', 'y41')
    $t = [regex]::Replace($t, '\bWorldPos\b', 'y32')
  }

  $t = Remove-FxComments $t
  Write-Utf8NoBom $_.FullName $t
}

Write-Host '== Actualizar rutas y variables en client =='
$pathReplacements = [ordered]@{
  'fx/FXAA.fx'               = 'fx/f01.fx'
  'fx/shadows.fx'            = 'fx/f02.fx'
  'fx/primitive3D_ssao.fx'   = 'fx/f03.fx'
  'fx/primitive3D_ssao_dl.fx'= 'fx/f04.fx'
  'fx/car_paint.fx'          = 'fx/f07.fx'
  'fx/car_glass.fx'          = 'fx/f08.fx'
  'fx/car_shatt.fx'          = 'fx/f09.fx'
  'images/smallnoise3d.dds'  = 'images/i01.dds'
}

Get-ChildItem -LiteralPath (Join-Path $dst 'client') -Filter '*.lua' -File | ForEach-Object {
  $t = [System.IO.File]::ReadAllText($_.FullName)
  $t = Replace-Tokens $t $pathReplacements
  $t = Replace-Tokens $t $varMap
  Write-Utf8NoBom $_.FullName $t
}

Write-Host '== Guardar mapa en decrypt =='
$mapLines = @('# Ofuscacion sz_shaders', '', '## client')
foreach ($k in $clientMap.Keys) { $mapLines += "$k -> $($clientMap[$k])" }
$mapLines += ''; $mapLines += '## fx'
foreach ($k in $fxMap.Keys) { $mapLines += "$k -> $($fxMap[$k])" }
$mapLines += ''; $mapLines += '## images'
foreach ($k in $imgMap.Keys) { $mapLines += "$k -> $($imgMap[$k])" }
$mapLines += ''; $mapLines += '## shader uniforms'
foreach ($k in $varMap.Keys) { $mapLines += "$k -> $($varMap[$k])" }
foreach ($k in $extraVarMap.Keys) { $mapLines += "$k -> $($extraVarMap[$k])" }
$mapLines += ''; $mapLines += '## techniques'
foreach ($k in $techMap.Keys) { $mapLines += "$k -> $($techMap[$k])" }
$mapLines += "Fallback/fallback -> $techFallback"
$mapLines += ''; $mapLines += '## fx internal symbols'
foreach ($k in $symMap.Keys) { $mapLines += "$k -> $($symMap[$k])" }
$mapLines += 'Pixel (struct) -> x45'
Write-Utf8NoBom (Join-Path $dec 'OBFUSCATION_MAP.txt') (($mapLines -join "`r`n") + "`r`n")

Write-Host '== Compilar .luac =='
$scripts = @(
  'license_config.lua',
  'server\json.lua',
  'server\license.lua',
  'server\main.lua'
) + @($clientMap.Values | ForEach-Object { "client\$_" })

foreach ($rel in $scripts) {
  $input = Join-Path $dst $rel
  if (-not (Test-Path -LiteralPath $input)) { throw "No existe para compilar: $rel" }
  $output = [IO.Path]::ChangeExtension($input, '.luac')
  Write-Host "  $rel"
  & $luac -e3 -o $output $input
  if ($LASTEXITCODE -ne 0) { throw "luac fallo: $rel exit=$LASTEXITCODE" }
}

Write-Host '== Meta distribucion + limpiar .lua =='
# Encriptado: main.luac como script (define SZ_OnLicenseOk); license lo llama sin loadstring si ya existe
$clientScripts = ($clientMap.Values | ForEach-Object {
  $base = [IO.Path]::GetFileNameWithoutExtension($_)
  "	<script src=`"client/$base.luac`" type=`"client`" cache=`"false`" />"
}) -join "`r`n"

$fxFiles = ($fxMap.Values | ForEach-Object { "	<file src=`"fx/$_`" />" }) -join "`r`n"

$meta = @"
<meta>
	<info name="sz_shaders" author="Script Zone" description="Shaders, SSAO, FXAA, sombras, reflejos y optimizacion FPS" version="1.1.0" type="script" />
	<min_mta_version client="1.6.0-9.21946" server="1.5.7" />

	<script src="config.lua" type="client" cache="false" />
	<script src="license_config.luac" type="server" cache="false" />
	<script src="server/json.luac" type="server" />
	<script src="server/license.luac" type="server" cache="false" />
	<script src="server/main.luac" type="server" />

$clientScripts

	<export function="optimizeFPS" type="client" />
	<export function="resetOptimizationSettings" type="client" />
	<export function="isFpsBoostActive" type="client" />
	<export function="applyClientFpsLimit" type="client" />
	<export function="getSavedFpsLimit" type="client" />
	<export function="getGraphicsPrefsForPanel" type="client" />
	<export function="getGraphicsDistanceOptionLabels" type="client" />
	<export function="getGraphicsFpsOptions" type="client" />
	<export function="areGraphicsShadersAvailable" type="client" />
	<export function="applyGraphicsToggleKey" type="client" />
	<export function="setGraphicsDistancePref" type="client" />
	<export function="setGraphicsFpsPref" type="client" />
	<export function="onGfxPanelReset" type="client" />

$fxFiles
	<file src="images/i01.dds" />

	<file src="fonts/title.otf" />
	<file src="fonts/semibold.ttf" />
	<file src="fonts/medium.ttf" />
	<file src="fonts/regular.ttf" />

	<file src="gfx/panel_shadow.png" />
	<file src="gfx/panel_bg.png" />
	<file src="gfx/sidebar_bg.png" />
	<file src="gfx/content_bg.png" />
	<file src="gfx/nav_idle.png" />
	<file src="gfx/nav_active.png" />
	<file src="gfx/nav_accent.png" />
	<file src="gfx/row.png" />
	<file src="gfx/row_hover.png" />
	<file src="gfx/icon_plate.png" />
	<file src="gfx/toggle_off.png" />
	<file src="gfx/toggle_on.png" />
	<file src="gfx/toggle_knob.png" />
	<file src="gfx/chip.png" />
	<file src="gfx/pill_idle.png" />
	<file src="gfx/pill_active.png" />
	<file src="gfx/select_bg.png" />
	<file src="gfx/btn_primary.png" />
	<file src="gfx/btn_ghost.png" />
	<file src="gfx/btn_danger.png" />
	<file src="gfx/btn_close.png" />
	<file src="gfx/brand_mark.png" />
	<file src="gfx/footer_bar.png" />
	<file src="gfx/ic_close.png" />
	<file src="gfx/ic_check.png" />
	<file src="gfx/ic_sliders.png" />
	<file src="gfx/ic_gauge.png" />
	<file src="gfx/ic_eye.png" />
	<file src="gfx/ic_globe.png" />
	<file src="gfx/ic_spark.png" />
	<file src="gfx/ic_shadow.png" />
	<file src="gfx/ic_layers.png" />
	<file src="gfx/ic_user.png" />
	<file src="gfx/ic_car.png" />
	<file src="gfx/ic_zap.png" />
	<file src="gfx/ic_sun.png" />
	<file src="gfx/ic_moon.png" />
	<file src="gfx/ic_cloud.png" />
	<file src="gfx/ic_tree.png" />
	<file src="gfx/ic_box.png" />
	<file src="gfx/ic_chevron.png" />
	<file src="gfx/ic_refresh.png" />
	<file src="gfx/ic_save.png" />

	<aclrequest>
		<right name="function.fetchRemote" access="true" />
		<right name="function.stopResource" access="true" />
	</aclrequest>
</meta>
"@
Write-Utf8NoBom (Join-Path $dst 'meta.xml') $meta

# Borrar fuentes .lua (dejar solo .luac)
@(
  'license_config.lua',
  'server\json.lua',
  'server\license.lua',
  'server\main.lua'
) + @($clientMap.Values | ForEach-Object { "client\$_" }) | ForEach-Object {
  $p = Join-Path $dst $_
  if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
}

# Verificar
Write-Host '== Verificacion =='
$luaLeft = Get-ChildItem -LiteralPath $dst -Recurse -Filter '*.lua' -File -ErrorAction SilentlyContinue |
  Where-Object { $_.Name -ne 'config.lua' }
if ($luaLeft) {
  Write-Host 'AVISO: quedan .lua inesperados:'
  $luaLeft | ForEach-Object { Write-Host $_.FullName }
} else {
  Write-Host 'OK: solo config.lua legible en distribucion'
}
Write-Host 'client:'
Get-ChildItem -LiteralPath (Join-Path $dst 'client') | Select-Object Name | Format-Table -AutoSize
Write-Host 'fx:'
Get-ChildItem -LiteralPath (Join-Path $dst 'fx') | Select-Object Name | Format-Table -AutoSize
Write-Host 'DONE'

