# Makes the logo (256x256) and wallpaper (1920x1080) PNGs from the name in config/distro.conf.
# Run in Windows PowerShell:  powershell -ExecutionPolicy Bypass -File tools/make-branding.ps1
# Output goes to config/branding/ (committed). PNG is used because the Linux side has no SVG support (no librsvg).
# Keep comments ASCII: Windows PowerShell reads this file as cp932 and a Japanese comment can swallow the next line.
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$conf = @{}
Get-Content "$root\config\distro.conf" -Encoding UTF8 | ForEach-Object {
  if ($_ -match '^\s*(\w+)=(.*)$') { $conf[$Matches[1]] = $Matches[2].Trim('"') }
}
$name = $conf['DISTRO_NAME']; $text = $conf['DISTRO_LOGO_TEXT']
$out = "$root\config\branding"
New-Item -ItemType Directory -Force $out | Out-Null

function New-Canvas($w, $h) {
  $bmp = New-Object System.Drawing.Bitmap $w, $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
  return @($bmp, $g)
}
function Draw-Logo($g, $x, $y, $size, $text) {
  $rect = New-Object System.Drawing.RectangleF $x, $y, $size, $size
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $r = $size * 0.22
  $path.AddArc($x, $y, $r, $r, 180, 90); $path.AddArc($x + $size - $r, $y, $r, $r, 270, 90)
  $path.AddArc($x + $size - $r, $y + $size - $r, $r, $r, 0, 90); $path.AddArc($x, $y + $size - $r, $r, $r, 90, 90)
  $path.CloseFigure()
  $c1 = [System.Drawing.Color]::FromArgb(255, 74, 144, 217); $c2 = [System.Drawing.Color]::FromArgb(255, 36, 70, 140)
  $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, $c1, $c2, 45
  $g.FillPath($brush, $path)
  $font = New-Object System.Drawing.Font 'Arial', ($size * 0.5), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
  $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
  $g.DrawString($text, $font, [System.Drawing.Brushes]::White, $rect, $sf)
}

# logo
$b, $g = New-Canvas 256 256
$g.Clear([System.Drawing.Color]::Transparent)
Draw-Logo $g 8 8 240 $text
$b.Save("$out\logo.png", [System.Drawing.Imaging.ImageFormat]::Png)

# wallpaper
$b, $g = New-Canvas 1920 1080
$rect = New-Object System.Drawing.Rectangle 0, 0, 1920, 1080
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, ([System.Drawing.Color]::FromArgb(255, 30, 58, 95)), ([System.Drawing.Color]::FromArgb(255, 12, 22, 44)), 60
$g.FillRectangle($bg, $rect)
Draw-Logo $g 828 360 264 $text
$font = New-Object System.Drawing.Font 'Arial', 54, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
$sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Center'
$g.DrawString($name, $font, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF 0, 660, 1920, 80), $sf)
$b.Save("$out\wallpaper.png", [System.Drawing.Imaging.ImageFormat]::Png)
Write-Host "=== OK: $out ==="
