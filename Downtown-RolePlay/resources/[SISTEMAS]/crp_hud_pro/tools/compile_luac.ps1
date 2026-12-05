# Compila crp_hud_pro a .luac (API luac.mtasa.com, obfuscate=3)
# Uso: powershell -ExecutionPolicy Bypass -File tools/compile_luac.ps1

$ErrorActionPreference = "Stop"
$ResourceDir = Split-Path -Parent $PSScriptRoot
$Scripts = @(
    "src\server\main.lua",
    "src\client\weapon_hud.lua",
    "src\client\main.lua",
    "src\client\velocimetro.lua",
    "src\client\placas.lua",
    "src\client\logo.lua"
)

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
    curl.exe -s -S -X POST -F "compile=1" -F "debug=0" -F "obfuscate=3" -F "luasource=@$in" -o $out "https://luac.mtasa.com/index.php"
    if ((Test-Path -LiteralPath $out) -and ((Get-Item -LiteralPath $out).Length -gt 8)) {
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
Write-Host "Reinicia: restart crp_hud_pro"
if ($fail -gt 0) { exit 1 }
