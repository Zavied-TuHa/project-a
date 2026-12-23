# Project A — Sprite Multi-Frame Validator (relative path)
Add-Type -AssemblyName System.Drawing

$root = Join-Path (Split-Path $PSScriptRoot -Parent) "assets\sprites"
$checks = @(
    @{ Path = "player\player_idle.png";            CellW = 160; CellH = 64; MinF = 8 },
    @{ Path = "player\player_run.png";             CellW = 160; CellH = 64; MinF = 8 },
    @{ Path = "player\player_jump_fall.png";       CellW = 160; CellH = 64; MinF = 4 },
    @{ Path = "player\player_wall_slide.png";      CellW = 160; CellH = 64; MinF = 2 },
    @{ Path = "player\player_dash.png";            CellW = 160; CellH = 64; MinF = 4 },
    @{ Path = "player\player_attack.png";          CellW = 160; CellH = 64; MinF = 6 },
    @{ Path = "player\player_dead.png";            CellW = 160; CellH = 64; MinF = 6 },
    @{ Path = "enemies\gangster_sheet.png";        CellW = 64;  CellH = 64; MinF = 16 },
    @{ Path = "enemies\gunner_sheet.png";          CellW = 64;  CellH = 64; MinF = 14 },
    @{ Path = "enemies\shield_guard_sheet.png";    CellW = 64;  CellH = 64; MinF = 14 },
    @{ Path = "enemies\boss_headhunter_sheet.png"; CellW = 64;  CellH = 64; MinF = 14 },
    @{ Path = "enemies\gangster_dead.png";         CellW = 64;  CellH = 64; MinF = 1 },
    @{ Path = "enemies\gunner_dead.png";           CellW = 64;  CellH = 64; MinF = 1 },
    @{ Path = "enemies\shield_dead.png";           CellW = 64;  CellH = 64; MinF = 1 },
    @{ Path = "enemies\boss_headhunter_dead.png";  CellW = 64;  CellH = 64; MinF = 1 }
)

$errors = 0
foreach ($c in $checks) {
    $full = Join-Path $root $c.Path
    if (-not (Test-Path $full)) { Write-Output "[MISS] $($c.Path)"; $errors++; continue }
    $b = [System.Drawing.Bitmap]::FromFile($full)
    $okW = ($b.Width % $c.CellW -eq 0)
    $okH = ($b.Height -eq $c.CellH)
    $okA = ($b.PixelFormat -match 'Argb|Alpha')
    $frames = [int]($b.Width / $c.CellW)
    $okF = ($frames -ge $c.MinF)
    $status = if ($okW -and $okH -and $okA -and $okF) { "OK  " } else { $errors++; "FAIL" }
    Write-Output ("[{0}] {1,-36} {2,4}x{3,-3} ({4,2}f >= {5,2}f) fmt={6}" -f $status, $c.Path, $b.Width, $b.Height, $frames, $c.MinF, $b.PixelFormat)
    $b.Dispose()
}
Write-Output "Validation finished. Errors: $errors"
exit $errors
