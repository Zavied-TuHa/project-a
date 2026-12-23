# Project A — Pixel Art Asset Manifest

Tài liệu khóa chuẩn thông số pixel art, bảng màu và kích thước sprite sheet cho **Project A** (`Godot 4.8-stable`, độ phân giải ảo `640x360`, Filter: `Nearest`).

## 1. Quy tắc kỹ thuật & Bảng màu cố định (Style Lock)
- **Góc nhìn:** Side-scrolling 2D tuyệt đối, nền trong suốt (`RGBA 32-bit PNG`), không anti-aliasing, không mixels.
- **Viền (Outline):** `1px` màu `#181425` cho nhân vật, quái, vật phẩm (không dùng `#000000`; không dùng viền đậm cho nền xa).
- **Baseline nhân vật:** Chân chạm đáy tại `y = 30` (outline đáy tại `y = 31`) trên mọi khung `32x32`.

| Nhóm | Vai trò | Mã màu Hex |
| :--- | :--- | :--- |
| **Outline** | Viền 1px nhân vật/quái/item | `#181425` |
| **Background** | Nền xa trầm | `#181425`, `#262b44`, `#3a4466` |
| **Tileset** | Thân đá / Viền bắt sáng / Rêu | `#2c354d`, `#434f6e` / `#7b92b2` / `#3e8948` |
| **Player** | Áo choàng trắng ngà + bóng | `#f4f4f4`, `#c6d0e0`, `#8b9bb4` |
| **Player** | Khăn choàng đỏ son + bóng | `#e43b44`, `#a22633` |
| **Player** | Áo giáp xanh lam + vệt chém | `#0099db`, `#1b5e91`, `#7ee8ff`, `#ffffff` |
| **Enemies** | Tông nóng/u ám | `#b55088`, `#f77622`, `#a22633` |
| **UI / Stats** | HP / MP / STR / DEX / EXP-Portal | `#e43b44` / `#0099db` / `#feae34` / `#63c74d` / `#c07bff` |

## 2. Danh sách Asset theo đợt

### Đợt 1 — Nhân vật chính (`assets/sprites/player/`) — HOÀN TẤT
Tất cả đều hướng mặt sang **phải** (`facing_dir = 1`), kích thước mỗi frame `32x32 px`.

| File | Kích thước (W×H) | Frame Size | `hframes` | `vframes` | Ghi chú Animation |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `player_idle.png` | `128x32` | `32x32` | `4` | `1` | Nhịp thở 1px + khăn choàng đung đưa |
| `player_run.png` | `192x32` | `32x32` | `6` | `1` | Chu kỳ chạy 6 frame (contact/passing/pushoff) |
| `player_jump_fall.png` | `64x32` | `32x32` | `2` | `1` | Frame 0: Nhảy lên; Frame 1: Rơi xuống |
| `player_attack.png` | `128x32` | `32x32` | `4` | `1` | Windup → Vệt chém sáng trắng/xanh → Follow-through → Recover |
| `player_dash.png` | `64x32` | `32x32` | `2` | `1` | Tư thế lướt nhanh kèm vệt tốc độ cyan |

### Đợt 2 — Quái vật (`assets/sprites/enemies/`) — CHỜ DUYỆT
- `enemy_melee_sheet.png`, `enemy_ranged_sheet.png`, `enemy_projectile.png`

### Đợt 3 — Môi trường & Cổng (`assets/sprites/tiles/` & `assets/sprites/env/`) — CHỜ DUYỆT
- `tileset_dungeon_16x16.png`, `bg_layer_far.png`, `bg_layer_mid.png`, `portal_sheet.png`

### Đợt 4 — Vật phẩm, VFX & UI (`assets/sprites/ui/` & `assets/sprites/vfx/`) — CHỜ DUYỆT
- `exp_gem.png`, `hp_potion.png`, `mp_potion.png`, `slash_vfx.png`, `hit_spark.png`, `icon_*.png`, `wheel_frame.png`, `wheel_pointer.png`

## 3. Cấu hình Import chuẩn trong Godot 4.8
1. **Project Settings → Rendering → Textures → Canvas Textures → Default Texture Filter:** `Nearest` (đã bật trong `project.godot`).
2. **Import Dock cho từng file `.png`:**
   - `Compress → Mode`: `Lossless` (tránh nén VRAM làm bệt pixel).
   - `Mipmaps → Generate`: `Off` (không tạo mipmap làm mờ).
   - `Process → Fix Alpha Border`: **Bật (`On`)** để tránh viền đen mờ khi scale/xoay nhẹ.
   - Nhấn **Reimport** (hoặc chọn **Preset → Set as Default for 'Texture2D'** để áp dụng cho mọi PNG về sau).
