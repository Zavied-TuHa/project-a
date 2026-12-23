# Project A — Modular Tileset, Props & Parallax Generator (Katana ZERO Neo-Noir Palette)
Add-Type -AssemblyName System.Drawing

$root = "E:\Games\project-a\assets\sprites"
foreach ($d in @("tiles", "props", "parallax")) {
    New-Item -ItemType Directory -Force -Path (Join-Path $root $d) | Out-Null
}

function Hex([string]$h, [int]$a = 255) {
    $c = $h.TrimStart('#')
    return [System.Drawing.Color]::FromArgb($a, [Convert]::ToInt32($c.Substring(0,2),16), [Convert]::ToInt32($c.Substring(2,2),16), [Convert]::ToInt32($c.Substring(4,2),16))
}

$P = @{
    '.' = [System.Drawing.Color]::FromArgb(0,0,0,0)
    'O' = Hex '#100d1c'  # Deep Outline
    '0' = Hex '#0b0a16'  # Void Dark
    '1' = Hex '#15172b'  # Deep Concrete
    '2' = Hex '#1f243d'  # Mid Concrete
    '3' = Hex '#2d3554'  # Light Concrete / Iron
    '4' = Hex '#3d4c63'  # Corridor Plaster
    '5' = Hex '#2b394a'  # Corridor Plaster Shadow
    '6' = Hex '#1f353f'  # Corridor Lower Teal-Slate
    '7' = Hex '#294752'  # Corridor Lower Highlight
    'C' = Hex '#66deed'  # Wet Cyan Floor Highlight
    'E' = Hex '#00f0ff'  # Pure Neon Cyan
    'B' = Hex '#287cb8'  # Wet Cyan Mid
    'M' = Hex '#ff2a85'  # Neon Magenta
    'N' = Hex '#8f225c'  # Deep Magenta Glow
    'Y' = Hex '#ffbe0b'  # Hazard Gold
    'W' = Hex '#f4f8ff'  # Bright Bulb White
    'T' = Hex '#5c3a28'  # Wood Door Base
    'U' = Hex '#7c523b'  # Wood Door Highlight
    'K' = Hex '#3b2419'  # Wood Door Shadow
}

function New-Grid([int]$w, [int]$h) {
    $g = New-Object 'object[]' $h
    for ($y = 0; $y -lt $h; $y++) {
        $r = New-Object 'char[]' $w
        for ($x = 0; $x -lt $w; $x++) { $r[$x] = '.' }
        $g[$y] = $r
    }
    return ,$g
}
function Px($g, [int]$x, [int]$y, [char]$c) {
    if ($y -ge 0 -and $y -lt $g.Length -and $x -ge 0 -and $x -lt $g[0].Length) { $g[$y][$x] = $c }
}
function Rect($g, [int]$x, [int]$y, [int]$w, [int]$h, [char]$c) {
    for ($yy = $y; $yy -lt ($y + $h); $yy++) { for ($xx = $x; $xx -lt ($x + $w); $xx++) { Px $g $xx $yy $c } }
}
function Save-Grid([string]$path, $g) {
    $h = $g.Length; $w = $g[0].Length
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $h; $y++) {
        for ($x = 0; $x -lt $w; $x++) {
            $bmp.SetPixel($x, $y, $P[[string]$g[$y][$x]])
        }
    }
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Output "Saved: $path (${w}x${h})"
}

# ==========================================================
# 1. MODULAR 16x16 TILESET (96x32 = 6x2 tiles)
# ==========================================================
$ts = New-Grid 96 32

# (0,0) Wet Cyan Concrete Floor Top
Rect $ts 0 0 16 16 '1'
Rect $ts 0 3 16 3 '2'; Rect $ts 1 7 6 4 '2'; Rect $ts 9 10 6 4 '2'
Rect $ts 0 0 16 2 'C'; Rect $ts 2 0 5 1 'W'; Rect $ts 0 2 16 1 'B'

# (1,0) Underground Concrete Fill
Rect $ts 16 0 16 16 '0'
Rect $ts 17 1 14 14 '1'
Rect $ts 18 3 5 4 '2'; Rect $ts 25 9 5 4 '2'

# (2,0) Solid Concrete Wall / Pillar
Rect $ts 32 0 16 16 '1'
Rect $ts 33 0 14 16 '2'
Rect $ts 34 2 5 5 '3'; Rect $ts 40 9 5 5 '3'
Rect $ts 32 0 1 16 'O'; Rect $ts 47 0 1 16 'O'

# (3,0) One-Way Cyan Steel Catwalk
Rect $ts 48 0 16 6 '1'
Rect $ts 48 0 16 2 'E'; Rect $ts 50 0 4 1 'W'
Rect $ts 48 2 16 2 '3'
Rect $ts 50 4 2 2 '2'; Rect $ts 60 4 2 2 '2'

# (4,0) Deco: Corridor Upper Damp Plaster Wall
Rect $ts 64 0 16 16 '5'
Rect $ts 65 1 14 14 '4'
Rect $ts 66 4 4 3 '5'; Rect $ts 73 10 5 3 '5'

# (5,0) Deco: Corridor Lower Teal-Slate Wainscoting
Rect $ts 80 0 16 16 '6'
Rect $ts 80 0 16 2 'O'; Rect $ts 80 2 16 1 '7'
Rect $ts 82 5 5 4 '7'; Rect $ts 89 10 4 4 '5'

# (0,1) Deco: Purple-Lit Blinds Window
Rect $ts 0 16 16 16 'O'
Rect $ts 1 17 14 14 'N'
for ($wy = 18; $wy -lt 30; $wy += 3) { Rect $ts 2 $wy 12 2 'M' }
Rect $ts 7 17 2 14 'O'

# (1,1) Deco: Balcony Metal Railing
Rect $ts 16 20 16 2 '3'; Rect $ts 16 20 16 1 'C'
Rect $ts 16 30 16 2 '1'
for ($rx = 18; $rx -lt 32; $rx += 4) { Rect $ts $rx 21 2 10 '2'; Px $ts $rx 22 '3' }

# (2,1) Wet Magenta-Lit Floor Top
Rect $ts 32 16 16 16 '1'
Rect $ts 32 19 16 3 '2'; Rect $ts 34 23 6 4 '2'
Rect $ts 32 16 16 2 'M'; Rect $ts 35 16 4 1 'W'; Rect $ts 32 18 16 1 'N'

# (3,1) One-Way Hazard Gold Platform
Rect $ts 48 16 16 6 '1'
Rect $ts 48 16 16 2 'Y'; Rect $ts 52 16 2 2 'O'; Rect $ts 58 16 2 2 'O'
Rect $ts 48 18 16 2 '3'

# (4,1) Corridor Ceiling Beam
Rect $ts 64 16 16 16 '0'
Rect $ts 64 16 16 4 '2'; Rect $ts 64 20 16 1 '3'; Rect $ts 64 30 16 2 '1'

# (5,1) Deco: Industrial Ribbed Subway Wall
Rect $ts 80 16 16 16 '1'
for ($rx = 81; $rx -lt 96; $rx += 4) { Rect $ts $rx 16 2 16 '2' }
Rect $ts 80 23 16 2 '0'

Save-Grid (Join-Path $root "tiles\stage_tileset.png") $ts

# ==========================================================
# 2. MODULAR PROPS (assets/sprites/props/)
# ==========================================================

# 2.1 Destructible Wood Door (32x48 = 16x48 x 2f: intact + broken)
$dr = New-Grid 32 48
# Frame 0: Intact door
Rect $dr 2 2 12 45 'O'
Rect $dr 3 3 10 43 'T'
Rect $dr 4 4 3 41 'U'
Rect $dr 10 4 2 41 'K'
Rect $dr 5 10 6 5 'O'; Rect $dr 6 11 4 3 '5' # Small glass slit
Rect $dr 10 24 2 3 'Y'                      # Doorknob
# Frame 1: Broken splintered frame
Rect $dr 18 2 12 5 'O'; Rect $dr 19 3 10 3 'K'
Rect $dr 18 7 3 14 'T'; Rect $dr 27 7 3 9 'K'
Rect $dr 18 35 4 11 'T'; Rect $dr 26 39 4 7 'K'
Save-Grid (Join-Path $root "props\door_wood.png") $dr

# 2.2 Fluorescent Ceiling Lamp (32x8)
$fl = New-Grid 32 8
Rect $fl 1 1 30 6 'O'
Rect $fl 2 2 28 2 '3'
Rect $fl 4 4 24 2 'W'
Rect $fl 3 5 26 1 'E'
Save-Grid (Join-Path $root "props\fluorescent_lamp.png") $fl

# 2.3 Neon Sign Tokyo (Magenta, 20x40)
$nsM = New-Grid 20 40
Rect $nsM 1 1 18 38 'O'
Rect $nsM 2 2 16 36 'N'
Rect $nsM 3 3 14 34 'M'
Rect $nsM 4 4 12 32 '1'
# Stylized Kanji pixel strokes (東 / 京)
Rect $nsM 6 7 8 2 'M'; Rect $nsM 9 6 2 12 'W'; Rect $nsM 6 11 8 4 'M'; Rect $nsM 7 12 6 2 '1'
Rect $nsM 6 22 8 2 'M'; Rect $nsM 7 26 6 4 'W'; Rect $nsM 9 30 2 5 'M'; Px $nsM 6 33 'M'; Px $nsM 13 33 'M'
Save-Grid (Join-Path $root "props\neon_sign_tokyo.png") $nsM

# 2.4 Neon Sign Cyan (16x36)
$nsC = New-Grid 16 36
Rect $nsC 1 1 14 34 'O'
Rect $nsC 2 2 12 32 'B'
Rect $nsC 3 3 10 30 'E'
Rect $nsC 4 4 8 28 '1'
for ($ny = 6; $ny -lt 30; $ny += 5) { Rect $nsC 5 $ny 6 2 'W'; Rect $nsC 6 ($ny+2) 4 1 'E' }
Save-Grid (Join-Path $root "props\neon_sign_cyan.png") $nsC

# 2.5 Fuse Box (16x24)
$fb = New-Grid 16 24
Rect $fb 1 1 14 22 'O'
Rect $fb 2 2 12 20 '3'
Rect $fb 3 3 10 18 '2'
# Warning triangle
Px $fb 7 9 'Y'; Rect $fb 6 10 3 2 'Y'; Rect $fb 5 12 5 2 'Y'; Px $fb 7 11 'O'
Save-Grid (Join-Path $root "props\fuse_box.png") $fb

# 2.6 Metal Trash Can (16x22)
$tc = New-Grid 16 22
Rect $tc 2 3 12 3 'O'; Rect $tc 3 4 10 1 '3'; Rect $tc 6 2 4 1 '3'
Rect $tc 3 6 10 15 'O'; Rect $tc 4 7 8 13 '2'
Rect $tc 5 8 1 11 '3'; Rect $tc 8 8 1 11 '3'; Rect $tc 10 8 1 11 '1'
Save-Grid (Join-Path $root "props\trash_can.png") $tc

# ==========================================================
# 3. 3-LAYER PARALLAX (640x360 seamless)
# ==========================================================

# 3.1 Sky + Storm Clouds
$sky = New-Object System.Drawing.Bitmap(640, 360, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gs = [System.Drawing.Graphics]::FromImage($sky)
$gs.Clear((Hex '#090814'))
$sb1 = New-Object System.Drawing.SolidBrush((Hex '#110d24'))
$sb2 = New-Object System.Drawing.SolidBrush((Hex '#1a1336'))
$gs.FillRectangle($sb1, 0, 120, 640, 240)
# Stepped pixel storm clouds (period 320px -> seamless)
for ($i = 0; $i -lt 2; $i++) {
    $cx = $i * 320
    $gs.FillRectangle($sb2, $cx + 20, 74, 120, 22)
    $gs.FillRectangle($sb2, $cx + 50, 62, 70, 16)
    $gs.FillRectangle($sb2, $cx + 180, 96, 110, 20)
    $gs.FillRectangle($sb2, $cx + 210, 84, 60, 14)
}
$sb1.Dispose(); $sb2.Dispose(); $gs.Dispose()
$sky.Save((Join-Path $root "parallax\parallax_sky.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$sky.Dispose()

# 3.2 Distant Tokyo Cyberpunk Skyline (transparent PNG, seamless)
$city = New-Object System.Drawing.Bitmap(640, 360, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gc = [System.Drawing.Graphics]::FromImage($city)
$gc.Clear([System.Drawing.Color]::FromArgb(0,0,0,0))
$cb1 = New-Object System.Drawing.SolidBrush((Hex '#121026'))
$cb2 = New-Object System.Drawing.SolidBrush((Hex '#191636'))
$cbC = New-Object System.Drawing.SolidBrush((Hex '#00f0ff' 185))
$cbM = New-Object System.Drawing.SolidBrush((Hex '#ff2a85' 190))
$towers = @(
    @(10, 110, 52), @(72, 145, 42), @(126, 70, 58), @(196, 130, 48),
    @(258, 95, 56), @(330, 125, 46), @(388, 60, 64), @(466, 140, 44), @(522, 88, 54), @(584, 118, 48)
)
$ti = 0
foreach ($t in $towers) {
    $tx = $t[0]; $ty = $t[1]; $tw = $t[2]
    $gc.FillRectangle($(if ($ti % 2 -eq 0) { $cb1 } else { $cb2 }), $tx, $ty, $tw, 360 - $ty)
    # Antenna spire on tall towers
    if ($ty -lt 95) {
        $gc.FillRectangle($cbM, $tx + [int]($tw / 2), $ty - 24, 2, 24)
    }
    $winBr = if ($ti % 3 -eq 0) { $cbM } else { $cbC }
    for ($wy = $ty + 12; $wy -lt 290; $wy += 10) {
        for ($wx = $tx + 6; $wx -lt ($tx + $tw - 8); $wx += 8) {
            if ((($wx * 3 + $wy + $ti) % 5) -eq 0) {
                $gc.FillRectangle($winBr, $wx, $wy, 4, 4)
            }
        }
    }
    $ti++
}
$cb1.Dispose(); $cb2.Dispose(); $cbC.Dispose(); $cbM.Dispose(); $gc.Dispose()
$city.Save((Join-Path $root "parallax\parallax_city.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$city.Dispose()

# 3.3 Low Neon Mist Layer (transparent PNG)
$mist = New-Object System.Drawing.Bitmap(640, 360, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gm = [System.Drawing.Graphics]::FromImage($mist)
$gm.Clear([System.Drawing.Color]::FromArgb(0,0,0,0))
$mb1 = New-Object System.Drawing.SolidBrush((Hex '#1f1538' 75))
$mb2 = New-Object System.Drawing.SolidBrush((Hex '#00f0ff' 22))
$gm.FillRectangle($mb1, 0, 210, 640, 150)
$gm.FillRectangle($mb2, 0, 270, 640, 90)
$mb1.Dispose(); $mb2.Dispose(); $gm.Dispose()
$mist.Save((Join-Path $root "parallax\parallax_mist.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$mist.Dispose()

Write-Output "Modular Tileset, Props & 3-Layer Parallax generated successfully!"
