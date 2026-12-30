# Draws the 1024x1024 app icon with .NET System.Drawing (Windows, no Python needed).
Add-Type -AssemblyName System.Drawing
$S = 1024
$bmp = New-Object System.Drawing.Bitmap($S, $S)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
for ($y = 0; $y -lt $S; $y++) {
    $t = $y / $S
    $c = [System.Drawing.Color]::FromArgb(255, [int](10+6*$t), [int](25+90*$t), [int](47+90*$t))
    $g.DrawLine((New-Object System.Drawing.Pen($c)), 0, $y, $S, $y)
}
$cx, $cy = 512, 512
# orbit ring dots
$brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(220,45,230,200))
for ($a = 0; $a -lt 360; $a += 6) {
    $t = $a * [Math]::PI / 180
    $x = $cx + 330*[Math]::Cos($t); $y = $cy + 205*[Math]::Sin($t)
    $g.FillEllipse($brush, $x-10, $y-10, 20, 20)
}
function Poly($pts, $color) {
    $arr = @($pts | ForEach-Object { New-Object System.Drawing.PointF($_[0], $_[1]) })
    $g.FillPolygon((New-Object System.Drawing.SolidBrush($color)), $arr)
}
Poly @(@(282,230),@(742,230),@(742,470),@(632,680),@(512,800),@(392,680),@(282,470)) ([System.Drawing.Color]::White)
Poly @(@(327,270),@(697,270),@(697,455),@(607,635),@(512,735),@(417,635),@(327,455)) ([System.Drawing.Color]::FromArgb(255,13,148,136))
$white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$g.FillEllipse($white, $cx-55, 380, 110, 110)
Poly @(@(484,470),@(540,470),@(557,610),@(467,610)) ([System.Drawing.Color]::White)
$out = "ios/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
$bmp.Save((Join-Path (Get-Location) $out), [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Host "saved $out"
