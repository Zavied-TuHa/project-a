# Project A — Pack Genuine Multi-Frame Hand-Drawn Ansimuz CC0 Character Sheets
# Sources (all CC0 Public Domain by Luis Zuno @ansimuz):
#   - Gothicvania Church Pack -> Player (4f idle, 6f run, 4f jump/fall, 2f wall_slide, 4f roll, 6f attack, 2f dead)
#   - Warped City             -> Gangster (4f idle, 8f run, 4f attack)
#   - Warped Caves            -> Gunner & Shield Guard (4f idle, 6f run, 4f attack/shoot)
Add-Type -AssemblyName System.Drawing

$dl  = "E:\Games\project-a\assets\raw_imports\downloaded_packs"
$spr = "E:\Games\project-a\assets\sprites"

$cs = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class SheetPacker {
    public static Rectangle TrimAlpha(Bitmap bmp) {
        int minX = bmp.Width, maxX = 0, minY = bmp.Height, maxY = 0;
        for (int y = 0; y < bmp.Height; y++) {
            for (int x = 0; x < bmp.Width; x++) {
                if (bmp.GetPixel(x, y).A > 20) {
                    if (x < minX) minX = x; if (x > maxX) maxX = x;
                    if (y < minY) minY = y; if (y > maxY) maxY = y;
                }
            }
        }
        if (maxX < minX) return new Rectangle(0, 0, 1, 1);
        return new Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1);
    }

    public static Bitmap PackFromFiles(string[] paths, int cellW, int cellH, double scale, bool rotateDead = false) {
        Bitmap sheet = new Bitmap(cellW * paths.Length, cellH, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(sheet)) {
            g.Clear(Color.Transparent);
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            for (int i = 0; i < paths.Length; i++) {
                using (Bitmap src = (Bitmap)Bitmap.FromFile(paths[i])) {
                    if (rotateDead) src.RotateFlip(RotateFlipType.Rotate270FlipNone);
                    Rectangle trim = TrimAlpha(src);
                    int nw = Math.Max(1, (int)Math.Round(trim.Width * scale));
                    int nh = Math.Max(1, (int)Math.Round(trim.Height * scale));
                    if (nw > cellW) { double s2 = (double)cellW / nw; nw = cellW; nh = Math.Max(1, (int)Math.Round(nh * s2)); }
                    if (nh > cellH) { double s2 = (double)cellH / nh; nh = cellH; nw = Math.Max(1, (int)Math.Round(nw * s2)); }
                    int dx = i * cellW + (cellW - nw) / 2;
                    int dy = cellH - nh;
                    g.DrawImage(src, new Rectangle(dx, dy, nw, nh), trim, GraphicsUnit.Pixel);
                }
            }
        }
        return sheet;
    }

    public static Bitmap[] SliceHorizontal(string sheetPath, int frameW, int frameH, int maxFrames) {
        using (Bitmap src = (Bitmap)Bitmap.FromFile(sheetPath)) {
            int count = Math.Min(maxFrames, src.Width / frameW);
            Bitmap[] outArr = new Bitmap[count];
            for (int i = 0; i < count; i++) {
                outArr[i] = src.Clone(new Rectangle(i * frameW, 0, frameW, frameH), PixelFormat.Format32bppArgb);
            }
            return outArr;
        }
    }

    public static Bitmap PackFromBitmaps(Bitmap[] bmps, int cellW, int cellH, double scale, bool addRiotShield = false, bool rotateDead = false) {
        Bitmap sheet = new Bitmap(cellW * bmps.Length, cellH, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(sheet)) {
            g.Clear(Color.Transparent);
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            for (int i = 0; i < bmps.Length; i++) {
                Bitmap src = bmps[i];
                if (rotateDead) src.RotateFlip(RotateFlipType.Rotate270FlipNone);
                Rectangle trim = TrimAlpha(src);
                int nw = Math.Max(1, (int)Math.Round(trim.Width * scale));
                int nh = Math.Max(1, (int)Math.Round(trim.Height * scale));
                if (nw > cellW - 8) { double s2 = (double)(cellW - 8) / nw; nw = cellW - 8; nh = Math.Max(1, (int)Math.Round(nh * s2)); }
                if (nh > cellH) { double s2 = (double)cellH / nh; nh = cellH; nw = Math.Max(1, (int)Math.Round(nw * s2)); }
                int dx = i * cellW + (cellW - nw) / 2;
                int dy = cellH - nh;
                g.DrawImage(src, new Rectangle(dx, dy, nw, nh), trim, GraphicsUnit.Pixel);

                if (addRiotShield) {
                    // Crisp neon-trimmed heavy riot shield held in front of Shield Guard
                    int sx = i * cellW + cellW / 2 + 8;
                    int sy = cellH - 34;
                    using (SolidBrush bOut = new SolidBrush(Color.FromArgb(255, 16, 13, 28)))
                    using (SolidBrush bBody = new SolidBrush(Color.FromArgb(255, 36, 42, 64)))
                    using (SolidBrush bNeon = new SolidBrush(Color.FromArgb(255, 0, 240, 255)))
                    using (SolidBrush bGold = new SolidBrush(Color.FromArgb(255, 255, 190, 11))) {
                        g.FillRectangle(bOut, sx - 1, sy - 1, 9, 32);
                        g.FillRectangle(bBody, sx, sy, 7, 30);
                        g.FillRectangle(bNeon, sx + 5, sy + 1, 2, 28);
                        g.FillRectangle(bGold, sx + 1, sy + 3, 4, 3);
                        g.FillRectangle(bGold, sx + 1, sy + 24, 4, 3);
                    }
                }
            }
        }
        return sheet;
    }
}
"@
Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing

# ==========================================================
# 1. PLAYER — Gothicvania Church Martial Assassin (CC0, 80x64)
# ==========================================================
$gp = "$dl\gothicvania_church\gothicvania church files\SPRITES\player\sprites"
$pScale = 1.0

$sIdle = [SheetPacker]::PackFromFiles(@("$gp\idle1.png","$gp\idle2.png","$gp\idle3.png","$gp\idle4.png"), 80, 64, $pScale)
$sIdle.Save("$spr\player\player_idle.png", [System.Drawing.Imaging.ImageFormat]::Png); $sIdle.Dispose()

$sRun = [SheetPacker]::PackFromFiles(@("$gp\walk1.png","$gp\walk2.png","$gp\walk3.png","$gp\walk4.png","$gp\walk5.png","$gp\walk6.png"), 80, 64, $pScale)
$sRun.Save("$spr\player\player_run.png", [System.Drawing.Imaging.ImageFormat]::Png); $sRun.Dispose()

$sJF = [SheetPacker]::PackFromFiles(@("$gp\jump1.png","$gp\jump2.png","$gp\fall1.png","$gp\fall2.png"), 80, 64, $pScale)
$sJF.Save("$spr\player\player_jump_fall.png", [System.Drawing.Imaging.ImageFormat]::Png); $sJF.Dispose()

$sWS = [SheetPacker]::PackFromFiles(@("$gp\crouch1.png","$gp\crouch2.png"), 80, 64, $pScale)
$sWS.Save("$spr\player\player_wall_slide.png", [System.Drawing.Imaging.ImageFormat]::Png); $sWS.Dispose()

$sRoll = [SheetPacker]::PackFromFiles(@("$gp\crouch1.png","$gp\crouch2.png","$gp\flying-kick1.png","$gp\flying-kick2.png"), 80, 64, $pScale)
$sRoll.Save("$spr\player\player_dash.png", [System.Drawing.Imaging.ImageFormat]::Png); $sRoll.Dispose()

$sAtk = [SheetPacker]::PackFromFiles(@("$gp\punch1.png","$gp\punch2.png","$gp\punch3.png","$gp\punch4.png","$gp\punch5.png","$gp\punch6.png"), 80, 64, $pScale)
$sAtk.Save("$spr\player\player_attack.png", [System.Drawing.Imaging.ImageFormat]::Png); $sAtk.Dispose()

$sDead = [SheetPacker]::PackFromFiles(@("$gp\hurt1.png","$gp\hurt2.png"), 80, 64, $pScale, $true)
$sDead.Save("$spr\player\player_dead.png", [System.Drawing.Imaging.ImageFormat]::Png); $sDead.Dispose()
Write-Output "Packed Player (Gothicvania CC0): idle(4f), run(6f), jump_fall(4f), wall_slide(2f), dash(4f), attack(6f), dead(2f)"

# ==========================================================
# 2. GANGSTER — Warped City Cyberpunk Operative (CC0, 64x64, 16f: 0-3 idle, 4-11 run, 12-15 attack)
# ==========================================================
$wcp = "$dl\warped_city\warped city files\SPRITES\player"
$gangPaths = @(
    "$wcp\idle\idle-1.png","$wcp\idle\idle-2.png","$wcp\idle\idle-3.png","$wcp\idle\idle-4.png",
    "$wcp\run\run-1.png","$wcp\run\run-2.png","$wcp\run\run-3.png","$wcp\run\run-4.png",
    "$wcp\run\run-5.png","$wcp\run\run-6.png","$wcp\run\run-7.png","$wcp\run\run-8.png",
    "$wcp\back-jump\back-jump-1.png","$wcp\back-jump\back-jump-2.png","$wcp\back-jump\back-jump-3.png","$wcp\back-jump\back-jump-4.png"
)
$gSheet = [SheetPacker]::PackFromFiles($gangPaths, 64, 64, 0.92)
$gSheet.Save("$spr\enemies\gangster_sheet.png", [System.Drawing.Imaging.ImageFormat]::Png); $gSheet.Dispose()

$gDead = [SheetPacker]::PackFromFiles(@("$wcp\hurt\hurt.png"), 64, 64, 0.92, $true)
$gDead.Save("$spr\enemies\gangster_dead.png", [System.Drawing.Imaging.ImageFormat]::Png); $gDead.Dispose()
Write-Output "Packed Gangster (Warped City CC0): 16f (4 idle, 8 run, 4 attack) + dead(1f)"

# ==========================================================
# 3. GUNNER & SHIELD GUARD — Warped Caves Armored Trooper (CC0, 64x64, 14f: 0-3 idle, 4-9 run, 10-13 shoot/bash)
# ==========================================================
$wcv = "$dl\warped_caves\warped-files\PNG\spritesheets\player"
$fIdle  = [SheetPacker]::SliceHorizontal("$wcv\player-idle.png", 80, 80, 4)
$fRun   = [SheetPacker]::SliceHorizontal("$wcv\player-run.png", 80, 80, 6)
$fShoot = [SheetPacker]::SliceHorizontal("$wcv\player-run-shoot.png", 80, 80, 4)
$fHurt  = [SheetPacker]::SliceHorizontal("$wcv\player-hurt.png", 80, 80, 1)
$allTrooper = $fIdle + $fRun + $fShoot

$gunSheet = [SheetPacker]::PackFromBitmaps($allTrooper, 64, 64, 0.88, $false, $false)
$gunSheet.Save("$spr\enemies\gunner_sheet.png", [System.Drawing.Imaging.ImageFormat]::Png); $gunSheet.Dispose()
$gunDead = [SheetPacker]::PackFromBitmaps($fHurt, 64, 64, 0.88, $false, $true)
$gunDead.Save("$spr\enemies\gunner_dead.png", [System.Drawing.Imaging.ImageFormat]::Png); $gunDead.Dispose()

# Re-slice fresh for Shield Guard (so hurt isn't double-rotated)
$fHurt2 = [SheetPacker]::SliceHorizontal("$wcv\player-hurt.png", 80, 80, 1)
$shSheet = [SheetPacker]::PackFromBitmaps($allTrooper, 64, 64, 0.94, $true, $false)
$shSheet.Save("$spr\enemies\shield_guard_sheet.png", [System.Drawing.Imaging.ImageFormat]::Png); $shSheet.Dispose()
$shDead = [SheetPacker]::PackFromBitmaps($fHurt2, 64, 64, 0.94, $false, $true)
$shDead.Save("$spr\enemies\shield_dead.png", [System.Drawing.Imaging.ImageFormat]::Png); $shDead.Dispose()

foreach ($b in ($allTrooper + $fHurt + $fHurt2)) { $b.Dispose() }
Write-Output "Packed Gunner & Shield Guard (Warped Caves CC0): 14f each (4 idle, 6 run, 4 shoot/bash) + dead(1f)"
