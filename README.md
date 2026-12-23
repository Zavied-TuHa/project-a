# Project A — Katana ZERO-Inspired Neo-Noir 2D Action (Godot 4.8)

**Project A** là game hành động 2D side-scrolling tốc độ cao lấy cảm hứng trực tiếp từ *Katana ZERO*: 1-hit-kill, chém katana 360° kèm Slash Lunge, phản đạn (Bullet Deflect), Chronos slow-motion (`0.28x`), lăn né i-frame, đạp/chém cửa gỗ, vỡ kính, thùng nổ dây chuyền, bẫy tia laser, và tua băng VHS Rewind khi chết.

## Cấu hình & Môi trường cố định
- **Engine:** Godot 4.8-stable Standard (GDScript)
- **Renderer:** `gl_compatibility` (OpenGL 3.3), tối ưu 60 FPS trên `i5-6300HQ / 8 GB RAM / GTX 960M`
- **Độ phân giải:** Viewport ảo `640×360` (scale nguyên `x2` lên `1280×720`, `Default Texture Filter = Nearest`)

## 5 Màn chơi cuộn ngang (`1280px – 1920px`)
1. `stage_01.tscn` — **01 // RAIN ALLEY** (`1280×360`): 3 phòng mưa đêm nối bằng cửa gỗ, làm quen chém & phản đạn.
2. `stage_02.tscn` — **02 // SUBWAY DEPOT** (`1600×360`): Kho ga ngầm công nghiệp, thùng nổ (`ExplosiveBarrel`), bệ 2 tầng, Shield Guard.
3. `stage_03.tscn` — **03 // NEON HOTEL** (`1600×360`): Hành lang khách sạn Neo-Noir, vách kính vỡ (`BreakableGlass`), hành lang phản đạn đôi.
4. `stage_04.tscn` — **04 // FACTORY SKYLINE** (`1920×360`): Nhà máy trên cao kết hợp bẫy tia laser (`LaserTrap`), thùng nổ & bệ nhiều tầng.
5. `stage_05.tscn` — **05 // TOWER PENTHOUSE** (`1920×360`): Bão mưa tầng thượng + **Mini-Boss Elite Samurai Guard** (đấu kiếm 2 nhịp CLASH → BREAK!) trước màn tổng kết `TAPE COMPLETE // 05 STAGES`.

## Điều khiển chuẩn
| Phím | Chức năng |
| :--- | :--- |
| `A / D` hoặc `← / →` | Di chuyển |
| `Space / W / ↑` | Nhảy (Coyote Time + Jump Buffer) & Wall-Jump |
| `S + Space` / `↓ + Space` | Rơi xuyên bệ 1 chiều (Drop-Through) |
| `Shift` | Lăn né i-frame (xuyên đạn, xuyên laser, đạp cửa/kính) |
| `Chuột trái` | Chém Katana 360° theo chuột + Phản đạn |
| `J / X` | Chém Katana theo hướng phím |
| Giữ `Chuột phải / Q / K` | Chronos Slow-Motion (`0.28x` + Low-Pass Filter) |
| `E / Chuột giữa` | Nhặt & Ném chai/dao |
| `R` | VHS Rewind tức thì |
| `ESC / P` | Mở / đóng Menu Tạm dừng (Pause Menu) |

## Ảnh chụp Gameplay & Quảng bá (`docs/screenshots/`)
- `01_main_menu.png` — Màn hình chính VHS Neo-Noir (Chọn màn 01–05, Controls, Quit)
- `02_stage01_rain_alley.png` → `06_stage05_penthouse_boss.png` — Toàn bộ 5 màn chơi (`1280–1920px`)
- `07_pause_menu.png` — Menu Tạm dừng (`|| PAUSED // TAPE HOLD`)
- `08_katana_slash_action.png` — Pha chém Katana & phản đạn (PVFX Foundry)
- `promo_showcase.png` — Ảnh ghép quảng bá 2×2 tổng hợp từ gameplay thật

## Kiểm thử tự động
- Kiểm tra sprite đa frame: `powershell -ExecutionPolicy Bypass -File tools/validate_sprites.ps1`
- Kiểm tra 5 màn chơi (LOS, chống bắn xuyên sàn, kiểm tra độ cao bệ nhảy): `E:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path "E:/Games/project-a" --script res://tools/qa_verify_stages.gd`
