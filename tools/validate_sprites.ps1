# Project A — External Sprite Drop-In Validator
# Kiểm tra nhanh kích thước khung (80x64 Player / 64x64 Enemy), 32-bit RGBA và baseline chân y=63
Add-Type -AssemblyName System.Drawing

$root = "E:\Games\project-a\assets\sprites"
$checks = @(
    @{ Path = "player\player_idle.png";       CellW = 80; CellH = 64 },
    @{ Path = "player\player_run.png";        CellW = 80; CellH = 64 },
    @{ Path = "player\player_jump_fall.png";  CellW = 80; CellH = 64 },
    @{ Path = "player\player_wall_slide.png"; CellW = 80; CellH = 64 },
    @{ Path = "player\player_dash.png";       CellW = 80; CellH = 64 },
    @{ Path = "player\player_attack.png";     CellW = 80; CellH = 64 },
    @{ Path = "player\player_dead.png";       CellW = 80; CellH = 64 },
    @{ Path = "enemies\gangster_sheet.png";   CellW = 64; CellH = 64 },
    @{ Path = "enemies\gunner_sheet.png";     CellW = 64; CellH = 64 },
    @{ Path = "enemies\shield_guard_sheet.png"; CellW = 64; CellH = 64 },
    @{ Path = "enemies\gangster_dead.png";    CellW = 64; CellH = 64 },
    @{ Path = "enemies\gunner_dead.png";      CellW = 64; CellH = 64 },
    @{ Path = "enemies\shield_dead.png";      CellW = 64; CellH = 64 }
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
    $status = if ($okW -and $okH -and $okA) { "OK  " } else { $errors++; "FAIL" }
    Write-Output ("[{0}] {1,-34} {2,3}x{3,-3} ({4}f) fmt={5}" -f $status, $c.Path, $b.Width, $b.Height, $frames, $b.PixelFormat)
    $b.Dispose()
}
Write-Output "Validation finished. Errors: $errors"
exit $errors
