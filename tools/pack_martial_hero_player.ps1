# Pack LuizMelo's Martial Hero (CC0, cloned via gh from gengen1988/unity-martial-hero)
# into crisp Nearest-Neighbor 160x64 multi-frame sprite sheets (baseline y=63, horizontal center x=80)
Add-Type -AssemblyName System.Drawing

$src = "E:\Games\project-a\assets\raw_imports\git_packs\unity-martial-hero\Textures"
$outDir = "E:\Games\project-a\assets\sprites\player"
$cellW = 160
$cellH = 64
$scale = 0.85 # 52px Ronin -> 44px tall (ideal Katana ZERO scale on 640x360), 69px slash -> 59px tall

function Pack-Sheet([string[]]$entries, [string]$outFile) {
    $count = $entries.Count
    $sheet = New-Object System.Drawing.Bitmap ($cellW * $count), $cellH, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($sheet)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
    $g.Clear([System.Drawing.Color]::Transparent)

    $cache = @{}
    for ($i = 0; $i -lt $count; $i++) {
        $parts = $entries[$i].Split(":")
        $file = $parts[0]
        $fIdx = [int]$parts[1]
        if (-not $cache.ContainsKey($file)) {
            $cache[$file] = [System.Drawing.Bitmap]::FromFile((Join-Path $src $file))
        }
        $srcBmp = $cache[$file]
        # Source cell is 200x200, character center x=96, feet y=121
        $srcRect = New-Object System.Drawing.Rectangle ($fIdx * 200), 0, 200, 200
        $dstW = [int][Math]::Round(200 * $scale) # 170
        $dstH = [int][Math]::Round(200 * $scale) # 170
        # Place source (96, 121) at dest (i*cellW + 80, 63)
        $dstX = $i * $cellW + 80 - [int][Math]::Round(96 * $scale)
        $dstY = 63 - [int][Math]::Round(121 * $scale)
        $dstRect = New-Object System.Drawing.Rectangle $dstX, $dstY, $dstW, $dstH

        $g.SetClip((New-Object System.Drawing.Rectangle ($i * $cellW), 0, $cellW, $cellH))
        $g.DrawImage($srcBmp, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
        $g.ResetClip()
    }
    foreach ($v in $cache.Values) { $v.Dispose() }
    $g.Dispose()
    $sheet.Save($outFile, [System.Drawing.Imaging.ImageFormat]::Png)
    $sheet.Dispose()
    Write-Output "Saved $outFile ($($cellW * $count)x$cellH, ${count}f)"
}

Pack-Sheet @("Idle.png:0","Idle.png:1","Idle.png:2","Idle.png:3","Idle.png:4","Idle.png:5","Idle.png:6","Idle.png:7") "$outDir\player_idle.png"
Pack-Sheet @("Run.png:0","Run.png:1","Run.png:2","Run.png:3","Run.png:4","Run.png:5","Run.png:6","Run.png:7") "$outDir\player_run.png"
Pack-Sheet @("Jump.png:0","Jump.png:1","Fall.png:0","Fall.png:1") "$outDir\player_jump_fall.png"
Pack-Sheet @("Fall.png:0","Fall.png:1") "$outDir\player_wall_slide.png"
Pack-Sheet @("Run.png:1","Run.png:2","Run.png:5","Run.png:6") "$outDir\player_dash.png"
Pack-Sheet @("Attack1.png:0","Attack1.png:1","Attack1.png:2","Attack1.png:3","Attack1.png:4","Attack1.png:5") "$outDir\player_attack.png"
Pack-Sheet @("Death.png:0","Death.png:1","Death.png:2","Death.png:3","Death.png:4","Death.png:5") "$outDir\player_dead.png"
