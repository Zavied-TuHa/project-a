# Project A — Visual Style Guide & External Asset Drop-In Specification

Tài liệu khóa chuẩn hình ảnh Neo-Noir (*Katana ZERO*) và **đặc tả thay thế Sprite vẽ tay (Aseprite / Itch.io) + nhạc `.ogg`** mà không cần sửa code.

## 1. Bảng màu chủ đạo (Tokyo Rain Neo-Noir)
- **Đêm & Bê tông ướt:** `#090814`, `#100d22`, `#1b1633`, `#2b244a`
- **Neon:** Cyan `#00f0ff` / `#66deed`, Magenta `#ff2a85`, Vàng `#ffbe0b`, Đỏ `#ff1e42`
- **Viền (Outline):** `1px` màu `#100d1c` / `#181425` (nền 32-bit RGBA trong suốt tuyệt đối).

## 2. Bảng đặc tả thay thế Sprite vẽ tay (Drop-In Replacement)
- **Quy tắc chung:** Mặt hướng sang **PHẢI**, nền trong suốt 32-bit RGBA, **baseline chân chạm hàng `y = 63`**, tâm thân căn giữa ngang (`x = cell_width / 2`).
- **Import Preset Godot 4.8 (đã khóa mặc định trong `project.godot`):** `Lossless`, `Mipmaps Off`, `Fix Alpha Border On`, `Filter = Nearest`.

### Nhân vật chính (`assets/sprites/player/` — Ô chuẩn `80×64 px`)
| File | Số frame hiện tại | Số frame mục tiêu (vẽ tay) | Kích thước mục tiêu (`W×H`) | Trạng thái |
| :--- | :---: | :---: | :---: | :--- |
| `player_idle.png` | `2` | `4` | `320×64` | Đứng thở, tay giữ đốc kiếm |
| `player_run.png` | `2` | `6–8` | `480×64` / `640×64` | Chạy lao nghiêng người |
| `player_jump_fall.png` | `2` | `2` | `160×64` | Frame 0: Nhảy lên; Frame 1: Rơi xuống |
| `player_wall_slide.png` | `1` | `1` | `80×64` | Áp lưng/tay bám tường trượt chậm |
| `player_dash.png` | `1` | `4` | `320×64` | Lăn cuộn i-frame |
| `player_attack.png` | `3` | `4` | `320×64` | Kéo đà → Chém lướt → Dư chấn → Thu kiếm |
| `player_dead.png` | `1` | `1–2` | `80×64` / `160×64` | Ngã gục nằm trên sàn |

### Kẻ địch (`assets/sprites/enemies/` — Ô chuẩn `64×64 px`)
| File | Số frame hiện tại | Số frame mục tiêu (vẽ tay) | Kích thước mục tiêu (`W×H`) | Ghi chú |
| :--- | :---: | :---: | :---: | :--- |
| `gangster_sheet.png` | `2` | `6` | `384×64` | Idle/Walk/Telegraph/Swing |
| `gunner_sheet.png` | `2` | `4` | `256×64` | Idle/Aim/Recoil (không vẽ tia laser cứng) |
| `shield_guard_sheet.png` | `2` | `6` | `384×64` | Guard/March/Telegraph/Bash |
| `gangster_dead.png` / `gunner_dead.png` / `shield_dead.png` | `1` | `1` | `64×64` | Xác nằm ngang trên sàn |

> Sau khi thả PNG vẽ tay mới vào, chạy `powershell -File tools/validate_sprites.ps1` để kiểm tra nhanh kích thước ô, độ trong suốt RGBA và đường chân baseline `y = 63`.

## 3. Thay thế nhạc nền & tiếng mưa `.ogg` (Drop-In)
`AudioManager` tự động ưu tiên nạp `.ogg` dài (1–2 phút) trước khi fallback về `.wav`:
- Thả file `assets/audio/bgm_synthwave.ogg` → tự động phát làm nhạc nền Synthwave loop (có tự hạ pitch + Low-Pass Filter khi bật Chronos).
- Thả file `assets/audio/rain_ambience.ogg` → tự động phát làm tiếng mưa nền loop.
