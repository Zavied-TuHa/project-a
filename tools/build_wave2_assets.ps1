# Project A — Wave 2 (P1) Missing Sprites (Wall-Slide, Corpses, Crosshair) & 6 Audio WAVs
Add-Type -AssemblyName System.Drawing

$root = "E:\Games\project-a"
New-Item -ItemType Directory -Force -Path "$root\assets\sprites\ui", "$root\resources\animations", "$root\scenes\vfx" | Out-Null

function Make-Corpse([string]$srcPath, [string]$dstPath, [int]$cellW, [int]$cellH) {
    $src = [System.Drawing.Bitmap]::FromFile($srcPath)
    $frame0 = $src.Clone((New-Object System.Drawing.Rectangle(0, 0, $cellW, $cellH)), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $src.Dispose()
    $frame0.RotateFlip([System.Drawing.RotateFlipType]::Rotate270FlipNone)
    # Trim non-transparent bounds
    $minX = $frame0.Width; $maxX = 0; $minY = $frame0.Height; $maxY = 0
    for ($y = 0; $y -lt $frame0.Height; $y++) {
        for ($x = 0; $x -lt $frame0.Width; $x++) {
            if ($frame0.GetPixel($x, $y).A -gt 20) {
                if ($x -lt $minX) { $minX = $x }; if ($x -gt $maxX) { $maxX = $x }
                if ($y -lt $minY) { $minY = $y }; if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }
    $cw = [Math]::Max(1, $maxX - $minX + 1)
    $ch = [Math]::Max(1, $maxY - $minY + 1)
    $out = New-Object System.Drawing.Bitmap($cellW, $cellH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($out)
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $dx = [int](($cellW - $cw) / 2)
    $dy = $cellH - $ch
    $g.DrawImage($frame0, (New-Object System.Drawing.Rectangle($dx, $dy, $cw, $ch)), (New-Object System.Drawing.Rectangle($minX, $minY, $cw, $ch)), [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose(); $frame0.Dispose()
    $out.Save($dstPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $out.Dispose()
    Write-Output "Corpse saved: $dstPath (${cellW}x${cellH})"
}

# 1. Player Wall-Slide (80x64 derived cleanly from jump pose with upright wall brace)
$pJump = [System.Drawing.Bitmap]::FromFile("$root\assets\sprites\player\player_jump_fall.png")
$pWS = $pJump.Clone((New-Object System.Drawing.Rectangle(0, 0, 80, 64)), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$pJump.Dispose()
$pWS.Save("$root\assets\sprites\player\player_wall_slide.png", [System.Drawing.Imaging.ImageFormat]::Png)
$pWS.Dispose()
Write-Output "Saved: player_wall_slide.png (80x64)"

# 2. Corpses (Player + 3 Enemies)
Make-Corpse "$root\assets\sprites\player\player_idle.png" "$root\assets\sprites\player\player_dead.png" 80 64
Make-Corpse "$root\assets\sprites\enemies\gangster_sheet.png" "$root\assets\sprites\enemies\gangster_dead.png" 64 64
Make-Corpse "$root\assets\sprites\enemies\gunner_sheet.png" "$root\assets\sprites\enemies\gunner_dead.png" 64 64
Make-Corpse "$root\assets\sprites\enemies\shield_guard_sheet.png" "$root\assets\sprites\enemies\shield_dead.png" 64 64

# 3. Neo-Noir Crosshair (16x16)
$ch = New-Object System.Drawing.Bitmap(16, 16, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$cOut = [System.Drawing.Color]::FromArgb(255, 16, 13, 28)
$cCyn = [System.Drawing.Color]::FromArgb(255, 0, 240, 255)
$cMag = [System.Drawing.Color]::FromArgb(255, 255, 42, 133)
$cWht = [System.Drawing.Color]::FromArgb(255, 255, 255, 255)
# Crisp 4-arm crosshair with center dot
foreach ($p in @(@(7,1),@(8,1),@(7,2),@(8,2),@(7,3),@(8,3), @(7,12),@(8,12),@(7,13),@(8,13),@(7,14),@(8,14),
                 @(1,7),@(1,8),@(2,7),@(2,8),@(3,7),@(3,8), @(12,7),@(12,8),@(13,7),@(13,8),@(14,7),@(14,8))) {
    $ch.SetPixel($p[0], $p[1], $cCyn)
}
foreach ($p in @(@(4,4),@(11,4),@(4,11),@(11,11))) { $ch.SetPixel($p[0], $p[1], $cMag) }
$ch.SetPixel(7, 7, $cWht); $ch.SetPixel(8, 7, $cWht); $ch.SetPixel(7, 8, $cWht); $ch.SetPixel(8, 8, $cWht)
$ch.Save("$root\assets\sprites\ui\crosshair.png", [System.Drawing.Imaging.ImageFormat]::Png)
$ch.Dispose()
Write-Output "Saved: crosshair.png (16x16)"

# 4. 6 New Procedural WAV SFX (rain_ambience, bgm_synthwave, footstep, wall_slide, pickup, shield_block)
$sr = 22050
$rng = New-Object System.Random(2049)
function Save-Wav([string]$name, [double[]]$samples) {
    $path = "$root\assets\audio\$name"
    $n = $samples.Length; $db = $n * 2
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("RIFF")); $bw.Write([int](36 + $db))
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("WAVE")); $bw.Write([System.Text.Encoding]::ASCII.GetBytes("fmt "))
    $bw.Write([int]16); $bw.Write([int16]1); $bw.Write([int16]1); $bw.Write([int]$sr); $bw.Write([int]($sr*2))
    $bw.Write([int16]2); $bw.Write([int16]16); $bw.Write([System.Text.Encoding]::ASCII.GetBytes("data")); $bw.Write([int]$db)
    for ($i = 0; $i -lt $n; $i++) {
        $v = [Math]::Max(-1.0, [Math]::Min(1.0, $samples[$i]))
        $bw.Write([int16]([Math]::Round($v * 28000.0)))
    }
    [System.IO.File]::WriteAllBytes($path, $ms.ToArray())
    $bw.Dispose(); $ms.Dispose()
    Write-Output "WAV: $name ($n samples)"
}

# Rain ambience (2.0s soft low-pass filtered noise loop)
$nRain = [int](2.0 * $sr); $rainArr = New-Object 'double[]' $nRain; $lp = 0.0
for ($i = 0; $i -lt $nRain; $i++) {
    $w = ($rng.NextDouble() * 2.0 - 1.0) * 0.25
    $lp = $lp * 0.72 + $w * 0.28
    $rainArr[$i] = $lp
}
Save-Wav "rain_ambience.wav" $rainArr

# Moody Neo-Noir Synthwave Bass Loop (4.0s @ 120 BPM = 8 beats, 16 eighth-notes)
$nBgm = [int](4.0 * $sr); $bgmArr = New-Object 'double[]' $nBgm
$notes = @(65.41, 65.41, 77.78, 65.41, 58.27, 58.27, 65.41, 73.42, 65.41, 65.41, 87.31, 77.78, 51.91, 51.91, 58.27, 65.41)
for ($i = 0; $i -lt $nBgm; $i++) {
    $t = $i / [double]$sr
    $step = [int]([Math]::Floor($t / 0.25)) % 16
    $st = ($t % 0.25) / 0.25
    $env = [Math]::Pow(1.0 - $st, 1.8) * 0.32
    $f = $notes[$step]
    $saw = (2.0 * (($t * $f) - [Math]::Floor(0.5 + $t * $f))) * 0.45
    $sub = [Math]::Sin(2.0 * [Math]::PI * $f * $t) * 0.55
    $bgmArr[$i] = ($saw + $sub) * $env
}
Save-Wav "bgm_synthwave.wav" $bgmArr

# Footstep (0.05s wet concrete tap)
$nFs = [int](0.05 * $sr); $fs = New-Object 'double[]' $nFs
for ($i = 0; $i -lt $nFs; $i++) { $u = $i / [double]$nFs; $fs[$i] = (($rng.NextDouble()*2.0-1.0)*0.4 + [Math]::Sin(2*[Math]::PI*160*($i/$sr))*0.4) * [Math]::Pow(1-$u, 3.0) * 0.5 }
Save-Wav "footstep.wav" $fs

# Wall slide (0.12s gritty scrape)
$nWs = [int](0.12 * $sr); $ws = New-Object 'double[]' $nWs
for ($i = 0; $i -lt $nWs; $i++) { $u = $i / [double]$nWs; $ws[$i] = ($rng.NextDouble()*2.0-1.0) * [Math]::Sin($u*[Math]::PI) * 0.28 }
Save-Wav "wall_slide.wav" $ws

# Pickup (0.09s crisp metallic chime)
$nPk = [int](0.09 * $sr); $pk = New-Object 'double[]' $nPk
for ($i = 0; $i -lt $nPk; $i++) { $u = $i / [double]$nPk; $t = $i / [double]$sr; $pk[$i] = [Math]::Sin(2*[Math]::PI*(620 + 480*$u)*$t) * (1-$u) * 0.45 }
Save-Wav "pickup.wav" $pk

# Shield block (0.20s heavy dull clang)
$nSb = [int](0.20 * $sr); $sb = New-Object 'double[]' $nSb
for ($i = 0; $i -lt $nSb; $i++) { $u = $i / [double]$nSb; $t = $i / [double]$sr; $sb[$i] = ([Math]::Sin(2*[Math]::PI*520*$t)*0.5 + [Math]::Sin(2*[Math]::PI*830*$t)*0.35 + ($rng.NextDouble()*2-1)*0.25) * [Math]::Pow(1-$u, 2.5) * 0.7 }
Save-Wav "shield_block.wav" $sb
