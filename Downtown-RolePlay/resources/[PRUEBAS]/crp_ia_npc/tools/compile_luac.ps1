# Compila logica a .luac. Conserva config/license_config/walk_const en claro.
# Uso: powershell -ExecutionPolicy Bypass -File tools/compile_luac.ps1

param(
    [int]$Obfuscate = 3
)

$ErrorActionPreference = "Stop"
$ResourceDir = Split-Path -Parent $PSScriptRoot
$LuacApiUrl = "https://luac.mtasa.com/index.php"

# NO compilar: license_config.lua, shared/config.lua, shared/walk_const.lua
$Scripts = @(
    "license_server.lua",
    "server\safe.lua",
    "server\main.lua",
    "client\main.lua",
    "client\safe.lua"
)

Write-Host "Recurso: crp_ia_npc | obfuscate=$Obfuscate" -ForegroundColor Cyan
$ok = 0
$fail = 0
foreach ($rel in $Scripts) {
    $in = Join-Path $ResourceDir $rel
    $out = [IO.Path]::ChangeExtension($in, ".luac")
    if (-not (Test-Path -LiteralPath $in)) {
        Write-Host "[FALTA] $rel" -ForegroundColor Yellow
        $fail++
        continue
    }
    & curl.exe -s -S -X POST -F "compile=1" -F "debug=0" -F "obfuscate=$Obfuscate" -F "luasource=@$in" -o $out $LuacApiUrl
    if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out) -and ((Get-Item -LiteralPath $out).Length -gt 8)) {
        $magic = [BitConverter]::ToString([IO.File]::ReadAllBytes($out)[0..3])
        if ($magic -eq "1C-4D-76-62") {
            Write-Host "OK $rel" -ForegroundColor Green
            $ok++
            continue
        }
    }
    Write-Host "ERROR $rel" -ForegroundColor Red
    $fail++
}
Write-Host "Compilados: $ok | Fallos: $fail"
if ($fail -gt 0) { exit 1 }
