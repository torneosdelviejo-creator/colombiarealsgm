Add-Type -AssemblyName System.Drawing

$base = Join-Path $PSScriptRoot "..\assets\ui"
New-Item -ItemType Directory -Force -Path $base | Out-Null

function Save-Rounded {
    param(
        [string]$Path,
        [int]$W,
        [int]$H,
        [System.Drawing.Color]$Fill,
        [System.Drawing.Color]$Border,
        [int]$Radius
    )

    $bmp = New-Object System.Drawing.Bitmap $W, $H
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))

    $brush = New-Object System.Drawing.SolidBrush $Fill
    $pathObj = New-Object System.Drawing.Drawing2D.GraphicsPath
    $r = [Math]::Min($Radius, [Math]::Min($W, $H) / 2)
    $pathObj.AddArc(0, 0, $r * 2, $r * 2, 180, 90)
    $pathObj.AddArc($W - $r * 2, 0, $r * 2, $r * 2, 270, 90)
    $pathObj.AddArc($W - $r * 2, $H - $r * 2, $r * 2, $r * 2, 0, 90)
    $pathObj.AddArc(0, $H - $r * 2, $r * 2, $r * 2, 90, 90)
    $pathObj.CloseFigure()
    $g.FillPath($brush, $pathObj)

    if ($Border.A -gt 0) {
        $pen = New-Object System.Drawing.Pen $Border, 1
        $g.DrawPath($pen, $pathObj)
    }

    $bmp.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

Save-Rounded (Join-Path $base "panel_bg.png") 220 320 `
    ([System.Drawing.Color]::FromArgb(245, 14, 18, 26)) `
    ([System.Drawing.Color]::FromArgb(35, 255, 255, 255)) 14

Save-Rounded (Join-Path $base "btn_cell.png") 52 52 `
    ([System.Drawing.Color]::FromArgb(22, 255, 255, 255)) `
    ([System.Drawing.Color]::FromArgb(45, 255, 255, 255)) 10

Save-Rounded (Join-Path $base "btn_cell_hover.png") 52 52 `
    ([System.Drawing.Color]::FromArgb(38, 255, 255, 255)) `
    ([System.Drawing.Color]::FromArgb(70, 255, 255, 255)) 10

Save-Rounded (Join-Path $base "btn_cell_disabled.png") 52 52 `
    ([System.Drawing.Color]::FromArgb(10, 255, 255, 255)) `
    ([System.Drawing.Color]::FromArgb(20, 255, 255, 255)) 10

Save-Rounded (Join-Path $base "badge_bg.png") 80 22 `
    ([System.Drawing.Color]::FromArgb(230, 24, 32, 46)) `
    ([System.Drawing.Color]::FromArgb(80, 90, 150, 255)) 11

$line = New-Object System.Drawing.Bitmap 200, 2
$lg = [System.Drawing.Graphics]::FromImage($line)
$lg.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
$lp = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(30, 255, 255, 255)), 1
$lg.DrawLine($lp, 0, 0, 199, 0)
$line.Save((Join-Path $base "section_line.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$lg.Dispose()
$line.Dispose()

Write-Host "Generated UI PNGs in $base"
