# Project A — Overhaul Asset Packer (Tileset + Interior/Street Props + SynthCities Parallax + PVFX Foundry VFX)
Add-Type -AssemblyName System.Drawing

$ext = "E:\Games\project-a\assets\raw_imports\extracted"
$spr = "E:\Games\project-a\assets\sprites"

function New-CrispGraphics($bmp) {
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
    return $g
}

function Tint-Bitmap($srcBmp, [double]$rMul, [double]$gMul, [double]$bMul) {
    $out = New-Object System.Drawing.Bitmap $srcBmp.Width, $srcBmp.Height, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $srcBmp.Height; $y++) {
        for ($x = 0; $x -lt $srcBmp.Width; $x++) {
            $c = $srcBmp.GetPixel($x, $y)
            if ($c.A -eq 0) { continue }
            $r = [Math]::Min(255, [Math]::Max(0, [int]($c.R * $rMul)))
            $g = [Math]::Min(255, [Math]::Max(0, [int]($c.G * $gMul)))
            $b = [Math]::Min(255, [Math]::Max(0, [int]($c.B * $bMul)))
            $out.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($c.A, $r, $g, $b))
        }
    }
    return $out
}

function Crop-Bitmap($srcBmp, [int]$x, [int]$y, [int]$w, [int]$h) {
    $out = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = New-CrispGraphics $out
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.DrawImage($srcBmp, (New-Object System.Drawing.Rectangle 0, 0, $w, $h), (New-Object System.Drawing.Rectangle $x, $y, $w, $h), [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    return $out
}

# ============================================================================
# 1. REBUILD MODULAR TILESET (96x48 = 6x3 of 16x16) from Central City Tiles.png
# ============================================================================
$ccTiles = [System.Drawing.Bitmap]::FromFile("$ext\Sidescroller Shooter - Central City\Sidescroller Shooter - Central City\Assets\Tiles.png")
$ccProps = [System.Drawing.Bitmap]::FromFile("$ext\Sidescroller Shooter - Central City\Sidescroller Shooter - Central City\Assets\Props-01.png")

$ts = New-Object System.Drawing.Bitmap 96, 48, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gTs = New-CrispGraphics $ts
$gTs.Clear([System.Drawing.Color]::Transparent)

function Put-Tile($srcBmp, [int]$sx, [int]$sy, [int]$dx, [int]$dy, [double]$rm=1.0, [double]$gm=1.0, [double]$bm=1.0) {
    $tile = Crop-Bitmap $srcBmp ($sx * 16) ($sy * 16) 16 16
    if ($rm -ne 1.0 -or $gm -ne 1.0 -or $bm -ne 1.0) {
        $t2 = Tint-Bitmap $tile $rm $gm $bm
        $tile.Dispose()
        $tile = $t2
    }
    $gTs.DrawImage($tile, ($dx * 16), ($dy * 16), 16, 16)
    $tile.Dispose()
}

# Row 0: Solid Floor, Concrete Fill, Solid Wall, One-Way Cyan Catwalk, Indoor Wall Upper, Indoor Wall Lower
Put-Tile $ccTiles 2 0 0 0 0.95 1.00 1.12   # 0:0 Floor top (riveted metallic deck, bright top edge)
Put-Tile $ccTiles 3 5 1 0 0.80 0.82 0.92   # 1:0 Concrete/steel foundation fill
Put-Tile $ccTiles 2 5 2 0 0.85 0.88 1.00   # 2:0 Solid dark wall block
Put-Tile $ccTiles 0 0 3 0 0.95 1.10 1.25   # 3:0 One-way steel catwalk (crisp top lip + rivets)
Put-Tile $ccTiles 4 2 4 0 0.72 0.74 0.85   # 4:0 Indoor upper wall panel (darkened for readability)
Put-Tile $ccTiles 0 2 5 0 0.78 0.80 0.90   # 5:0 Indoor lower ribbed panel

# Row 1: Window Panel, Balcony Railing, Neon Wet Floor, One-Way Amber Catwalk, Ceiling Beam, Industrial Truss
Put-Tile $ccTiles 3 1 0 1 0.85 0.95 1.15   # 0:1 Indoor night window panel
Put-Tile $ccProps 0 0 1 1 0.85 0.90 1.00   # 1:1 Metal railing / balcony fence
Put-Tile $ccTiles 2 0 2 1 1.15 0.78 1.10   # 2:1 Wet neon-lit floor accent
Put-Tile $ccTiles 0 0 3 1 1.25 1.00 0.65   # 3:1 One-way industrial amber/gold catwalk
Put-Tile $ccTiles 0 0 4 1 0.62 0.64 0.75   # 4:1 Heavy dark ceiling girder
Put-Tile $ccTiles 2 1 5 1 0.68 0.72 0.84   # 5:1 Industrial cross-truss wall deco

# Row 2: Architectural Support Columns & Platform Brackets (ZERO floating platforms!)
Put-Tile $ccTiles 0 4 0 2 0.82 0.85 0.96   # 0:2 Support pillar top capital
Put-Tile $ccTiles 0 5 1 2 0.78 0.82 0.94   # 1:2 Support pillar vertical shaft
Put-Tile $ccTiles 2 1 2 2 0.80 0.85 0.96   # 2:2 Vertical steel cross-truss support
Put-Tile $ccTiles 1 0 3 2 0.95 1.05 1.15   # 3:2 Catwalk endcap
Put-Tile $ccTiles 4 0 4 2 0.80 0.84 0.95   # 4:2 Heavy pipe horizontal beam
Put-Tile $ccTiles 2 2 5 2 0.72 0.75 0.86   # 5:2 Vertical hanging strut / column base

$gTs.Dispose()
$ts.Save("$spr\tiles\stage_tileset.png", [System.Drawing.Imaging.ImageFormat]::Png)
$ts.Dispose()
Write-Output "[OK] Rebuilt stage_tileset.png (96x48, 6x3 tiles from Central City)"

# ============================================================================
# 2. EXTRACT STREET & INTERIOR PROPS (Central City + Modern Interiors)
# ============================================================================
$propCrops = @(
    @{ Name = "cc_dumpster.png";  X = 0;  Y = 80;  W = 48; H = 64 },
    @{ Name = "cc_barrier.png";   X = 80; Y = 176; W = 48; H = 48 },
    @{ Name = "cc_mailbox.png";   X = 0;  Y = 32;  W = 32; H = 48 },
    @{ Name = "cc_trash_bag.png"; X = 48; Y = 0;   W = 32; H = 32 }
)
foreach ($pc in $propCrops) {
    $crop = Crop-Bitmap $ccProps $pc.X $pc.Y $pc.W $pc.H
    $tinted = Tint-Bitmap $crop 0.78 0.80 0.88 # Slightly subdued so characters pop
    $crop.Dispose()
    $tinted.Save("$spr\props\$($pc.Name)", [System.Drawing.Imaging.ImageFormat]::Png)
    $tinted.Dispose()
    Write-Output "[OK] Extracted prop $($pc.Name) ($($pc.W)x$($pc.H))"
}
$ccTiles.Dispose()
$ccProps.Dispose()

# Extract crisp 16x16 interior furniture from Modern_Interiors_Free_v2.2
$miPath = "$ext\Modern_Interiors_Free_v2.2\Modern tiles_Free\Interiors_free\16x16\Interiors_free_16x16.png"
if (Test-Path $miPath) {
    $miBmp = [System.Drawing.Bitmap]::FromFile($miPath)
    $miCrops = @(
        @{ Name = "int_desk.png";    X = 16;  Y = 160; W = 48; H = 32 },
        @{ Name = "int_vending.png"; X = 192; Y = 112; W = 32; H = 48 },
        @{ Name = "int_plant.png";   X = 16;  Y = 272; W = 16; H = 32 },
        @{ Name = "int_sofa.png";    X = 0;   Y = 336; W = 48; H = 32 }
    )
    foreach ($mc in $miCrops) {
        if (($mc.X + $mc.W) -le $miBmp.Width -and ($mc.Y + $mc.H) -le $miBmp.Height) {
            $crop = Crop-Bitmap $miBmp $mc.X $mc.Y $mc.W $mc.H
            $tinted = Tint-Bitmap $crop 0.72 0.74 0.86 # Neo-noir dimmed interior tone
            $crop.Dispose()
            $tinted.Save("$spr\props\$($mc.Name)", [System.Drawing.Imaging.ImageFormat]::Png)
            $tinted.Dispose()
            Write-Output "[OK] Extracted interior prop $($mc.Name) ($($mc.W)x$($mc.H))"
        }
    }
    $miBmp.Dispose()
}

# ============================================================================
# 3. BUILD SEAMLESS 640x360 SYNTH CITIES PARALLAX LAYERS
# ============================================================================
$synthSrc = "$ext\SynthCitiesGodot\CityLayers"
foreach ($pair in @(
    @{ In="back.png";       Out="synth_back.png"; Mul=0.82 },
    @{ In="middle.png";     Out="synth_mid.png";  Mul=0.76 },
    @{ In="foreground.png"; Out="synth_fore.png"; Mul=0.70 }
)) {
    $inFile = Join-Path $synthSrc $pair.In
    if (Test-Path $inFile) {
        $src = [System.Drawing.Bitmap]::FromFile($inFile)
        $out = New-Object System.Drawing.Bitmap 640, 360, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = New-CrispGraphics $out
        $g.Clear([System.Drawing.Color]::Transparent)
        # Scale proportionally to height=360 and tile horizontally across 640px
        $scale = 360.0 / $src.Height
        $tileW = [int][Math]::Round($src.Width * $scale)
        for ($x = 0; $x -lt 640; $x += $tileW) {
            $g.DrawImage($src, (New-Object System.Drawing.Rectangle $x, 0, $tileW, 360), (New-Object System.Drawing.Rectangle 0, 0, $src.Width, $src.Height), [System.Drawing.GraphicsUnit]::Pixel)
        }
        $g.Dispose()
        $src.Dispose()
        $tinted = Tint-Bitmap $out $pair.Mul $pair.Mul ($pair.Mul * 1.06)
        $out.Dispose()
        $tinted.Save("$spr\parallax\$($pair.Out)", [System.Drawing.Imaging.ImageFormat]::Png)
        $tinted.Dispose()
        Write-Output "[OK] Built SynthCities parallax $($pair.Out) (640x360)"
    }
}

# ============================================================================
# 4. PACK REAL MULTI-FRAME VFX FROM PVFX-FOUNDRY-THIRTEEN-SPRITESHEETS
# ============================================================================
$pvfxBase = "$ext\pvfx-foundry-thirteen-spritesheets\effects"
function Pack-Pvfx([string]$relFolder, [string]$outName, [int]$outW, [int]$outH, [int]$maxFrames) {
    $folder = Join-Path $pvfxBase $relFolder
    $pngPath = Join-Path $folder "sprite-sheet.png"
    $jsonFile = Get-ChildItem $folder -Filter *.json | Select-Object -First 1
    if (-not (Test-Path $pngPath) -or -not $jsonFile) {
        Write-Output "[WARN] Missing PVFX: $relFolder"
        return
    }
    $meta = Get-Content $jsonFile.FullName -Raw | ConvertFrom-Json
    $framesList = @()
    if ($meta.frames -is [array]) {
        $framesList = $meta.frames
    } else {
        $props = $meta.frames | Get-Member -MemberType NoteProperty | Sort-Object Name
        foreach ($p in $props) { $framesList += $meta.frames.($p.Name) }
    }
    $total = $framesList.Count
    $cellW = [int]$meta.source_size[0]
    $cellH = [int]$meta.source_size[1]
    $pickCount = [Math]::Min($total, $maxFrames)
    $indices = @()
    for ($i = 0; $i -lt $pickCount; $i++) {
        $idx = if ($pickCount -eq 1) { 0 } else { [int][Math]::Round($i * ($total - 1) / ($pickCount - 1)) }
        $indices += $idx
    }

    $srcBmp = [System.Drawing.Bitmap]::FromFile($pngPath)
    $cols = [Math]::Max(1, [int]($srcBmp.Width / $cellW))
    $sheet = New-Object System.Drawing.Bitmap ($outW * $pickCount), $outH, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = New-CrispGraphics $sheet
    $g.Clear([System.Drawing.Color]::Transparent)
    for ($i = 0; $i -lt $pickCount; $i++) {
        $fi = $indices[$i]
        $sx = ($fi % $cols) * $cellW
        $sy = [int][Math]::Floor($fi / $cols) * $cellH
        $srcRect = New-Object System.Drawing.Rectangle $sx, $sy, $cellW, $cellH
        $dstRect = New-Object System.Drawing.Rectangle ($i * $outW), 0, $outW, $outH
        $g.DrawImage($srcBmp, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
    }
    $g.Dispose()
    $srcBmp.Dispose()
    $sheet.Save("$spr\vfx\$outName", [System.Drawing.Imaging.ImageFormat]::Png)
    $sheet.Dispose()
    Write-Output "[OK] Packed PVFX $outName ($($outW * $pickCount)x$outH, ${pickCount}f from $total)"
}

Pack-Pvfx "melee\quickdraw-slash\lit\grid"          "pvfx_slash.png"     64 48 8
Pack-Pvfx "impacts\perfect-parry-flash\lit\grid"    "pvfx_parry.png"     48 48 8
Pack-Pvfx "explosions\barrel-explosion\lit\grid"    "pvfx_explosion.png" 72 72 10
Pack-Pvfx "impacts\hit-spark\lit\grid"              "pvfx_hit_spark.png" 32 32 8
Pack-Pvfx "impacts\blood-splat\lit\grid"            "pvfx_blood.png"     40 40 8
Pack-Pvfx "movement\footstep-puff\lit\grid"         "pvfx_dust.png"      24 24 8
