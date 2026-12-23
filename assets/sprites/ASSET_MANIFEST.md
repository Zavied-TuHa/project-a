# Project A — Neo-Noir Pixel Art & Audio Manifest (Katana ZERO Style)

Chuẩn tài nguyên đồ họa (`Nearest`, RGBA 32-bit, viền 1px `#181425`) và âm thanh tổng hợp `.wav` cho **Project A** (`Godot 4.8-stable`, `640×360`).

## 1. Bảng màu Neo-Noir
- **Nền đêm & Đổ bóng:** `#0d0a1a`, `#141026`, `#1b1633`, `#181425` (outline)
- **Đèn Neon:** Cyan `#00f0ff`, Magenta `#ff2a85`, Vàng `#ffbe0b`, Đỏ `#ff1e42`
- **Nhân vật chính (Zero):** Áo choàng trắng ngà `#f4f6ff`, băng đầu cyan `#00f0ff`, đai obi magenta `#ff2a85`, khăn choàng động `Line2D`
- **Kẻ địch:** Áo tối `#231f36` / `#3a3454` + điểm nhấn sáng (cà vạt magenta, kính vàng, khiên năng lượng cyan)

## 2. Sprite Sheets (`assets/sprites/`)
| File | Kích thước | `hframes` | Vai trò |
| :--- | :---: | :---: | :--- |
| `player/player_idle.png` | `128×32` | `4` | Zero đứng thở |
| `player/player_run.png` | `192×32` | `6` | Chạy nhanh, kiếm kéo sau |
| `player/player_jump_fall.png` | `64×32` | `2` | Nhảy lên / Rơi xuống |
| `player/player_attack.png` | `128×32` | `4` | Vung & chém Katana |
| `player/player_dash.png` | `64×32` | `2` | Lăn né (Roll i-frame) |
| `enemies/gangster_sheet.png` | `288×32` | `9` | 0-1 Idle, 2-5 Walk, 6 Telegraph `!`, 7-8 Swing |
| `enemies/gunner_sheet.png` | `192×32` | `6` | 0-1 Idle, 2-3 Aim laser, 4-5 Shoot |
| `enemies/shield_guard_sheet.png` | `288×32` | `9` | 0-1 Idle, 2-5 March, 6 Telegraph, 7-8 Bash |
| `enemies/bullet.png` | `12×6` | `1` | Đạn tracer (phản được) |
| `env/bg_city_far.png` | `640×360` | `1` | Chân trời thành phố mưa neon |
| `env/bg_city_mid.png` | `640×360` | `1` | Dầm thép & biển hiệu neon lớp giữa |
| `env/door_wood.png` | `16×40` | `1` | Cửa gỗ đạp/chém văng |
| `env/light_soft.png` | `128×128` | `1` | Texture đèn mềm `PointLight2D` |
| `props/throw_bottle.png` | `12×12` | `1` | Chai thủy tinh ném vỡ |
| `props/throw_knife.png` | `14×10` | `1` | Dao ném sắc bén |
| `props/exit_arrow.png` | `24×16` | `1` | Mũi tên thoát phòng nhấp nháy |
| `vfx/slash_vfx.png` | `144×32` | `3` | Vệt chém lưỡi liềm sắc nét |
| `vfx/hit_spark.png` | `48×16` | `3` | Tia lửa va chạm / phản đạn |

## 3. Bộ âm thanh tổng hợp (`assets/audio/*.wav`)
`slash`, `hit_kill`, `deflect_keng`, `gunshot`, `door_break`, `glass_break`, `jump`, `land`, `roll`, `chronos_on`, `chronos_off`, `vhs_rewind`, `stage_clear`.
