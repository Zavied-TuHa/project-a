# Project A — Pixel Art Asset Manifest

Tài liệu khóa chuẩn thông số pixel art, bảng màu và kích thước sprite sheet cho **Project A** (`Godot 4.8-stable`, độ phân giải ảo `640x360`, Filter: `Nearest`).

## 1. Quy tắc kỹ thuật & Bảng màu cố định (Style Lock)
- **Góc nhìn:** Side-scrolling 2D tuyệt đối, nền trong suốt (`RGBA 32-bit PNG`), không anti-aliasing, không mixels.
- **Viền (Outline):** `1px` màu `#181425` cho nhân vật, quái, vật phẩm (không dùng `#000000`; không dùng viền đậm cho nền xa).
- **Baseline nhân vật & quái:** Chân chạm đáy tại `y = 30` (outline đáy tại `y = 31`) trên khung `32x32`.

| Nhóm | Vai trò | Mã màu Hex |
| :--- | :--- | :--- |
| **Outline** | Viền 1px nhân vật/quái/item | `#181425` |
| **Background** | Nền xa trầm | `#181425`, `#262b44`, `#3a4466` |
| **Tileset** | Thân đá / Viền bắt sáng / Rêu | `#2c354d`, `#434f6e` / `#7b92b2` / `#3e8948` |
| **Player** | Áo choàng trắng ngà + bóng | `#f4f4f4`, `#c6d0e0`, `#8b9bb4` |
| **Player** | Khăn choàng đỏ son + bóng | `#e43b44`, `#a22633` |
| **Player** | Áo giáp xanh lam + vệt chém | `#0099db`, `#1b5e91`, `#7ee8ff`, `#ffffff` |
| **Enemies** | Tông nóng/u ám | `#b55088`, `#f77622`, `#a22633`, `#feae34` |
| **UI / Stats** | HP / MP / STR / DEX / EXP-Portal | `#e43b44` / `#0099db` / `#feae34` / `#63c74d` / `#c07bff` |

---

## 2. Danh sách Asset đầy đủ (Đợt 1–4 — HOÀN TẤT)

### Đợt 1 — Nhân vật chính (`assets/sprites/player/`)
| File | Kích thước (W×H) | Frame Size | `hframes` | `vframes` | Ghi chú Animation |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `player_idle.png` | `128x32` | `32x32` | `4` | `1` | Nhịp thở 1px + khăn choàng đung đưa |
| `player_run.png` | `192x32` | `32x32` | `6` | `1` | Chu kỳ chạy 6 frame |
| `player_jump_fall.png` | `64x32` | `32x32` | `2` | `1` | Frame 0: Nhảy lên; Frame 1: Rơi xuống |
| `player_attack.png` | `128x32` | `32x32` | `4` | `1` | Windup → Vệt chém trắng/xanh → Follow-through → Recover |
| `player_dash.png` | `64x32` | `32x32` | `2` | `1` | Lướt nhanh + vệt tốc độ cyan |

### Đợt 2 — Quái vật (`assets/sprites/enemies/`)
| File | Kích thước (W×H) | Frame Size | `hframes` | `vframes` | Ghi chú Animation |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `enemy_melee_sheet.png` | `288x32` | `32x32` | `9` | `1` | 0–1: Idle; 2–5: Walk; 6: Telegraph (sáng đỏ/vàng); 7–8: Attack |
| `enemy_ranged_sheet.png` | `192x32` | `32x32` | `6` | `1` | 0–1: Idle bay; 2–3: Charge tích lực; 4–5: Shoot bắn đạn |
| `enemy_projectile.png` | `16x16` | `16x16` | `1` | `1` | Cầu năng lượng lửa/tím nổi bật |

### Đợt 3 — Môi trường & Cổng (`assets/sprites/tiles/` & `assets/sprites/env/`)
| File | Kích thước (W×H) | Frame Size | `hframes` | `vframes` | Ghi chú |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `tiles/tileset_dungeon_16x16.png` | `64x32` | `16x16` | `4` | `2` | Lưới 4×2 tile nền hầm ngục + viền sáng + rêu + bệ 1 chiều |
| `env/bg_layer_far.png` | `640x360` | `640x360` | `1` | `1` | Nền xa nối liền ngang (seamless), không outline đậm |
| `env/bg_layer_mid.png` | `640x360` | `640x360` | `1` | `1` | Cột đá & xích lớp giữa trong suốt (seamless) |
| `env/portal_sheet.png` | `192x64` | `48x64` | `4` | `1` | Cổng đá rune xoáy năng lượng tím/xanh 4 frame |

### Đợt 4 — Vật phẩm, VFX & UI (`assets/sprites/ui/` & `assets/sprites/vfx/`)
| File | Kích thước (W×H) | Frame Size | `hframes` | `vframes` | Ghi chú |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `ui/exp_gem.png` | `16x16` | `16x16` | `1` | `1` | Ngọc EXP tím sáng `#c07bff` |
| `ui/hp_potion.png` | `16x16` | `16x16` | `1` | `1` | Bình máu đỏ `#e43b44` |
| `ui/mp_potion.png` | `16x16` | `16x16` | `1` | `1` | Bình mana xanh dương `#0099db` |
| `vfx/slash_vfx.png` | `144x32` | `48x32` | `3` | `1` | Vệt chém năng lượng 3 frame |
| `vfx/hit_spark.png` | `48x16` | `16x16` | `3` | `1` | Tia lửa va chạm 3 frame |
| `ui/icon_hp.png` | `16x16` | `16x16` | `1` | `1` | Icon trái tim HP |
| `ui/icon_mp.png` | `16x16` | `16x16` | `1` | `1` | Icon tinh thể MP |
| `ui/icon_str.png` | `16x16` | `16x16` | `1` | `1` | Icon kiếm STR |
| `ui/icon_dex.png` | `16x16` | `16x16` | `1` | `1` | Icon tia chớp DEX |
| `ui/wheel_frame.png` | `256x256` | `256x256` | `1` | `1` | Vòng quay 8 múi HP/MP/STR/DEX viền vàng |
| `ui/wheel_pointer.png` | `24x24` | `24x24` | `1` | `1` | Mũi tên chỉ đỉnh vòng quay |

---

## 3. Cấu hình Import chuẩn trong Godot 4.8
- `Project Settings → Rendering → Textures → Canvas Textures → Default Texture Filter`: **Nearest**.
- `Import Defaults (texture)`: `Compress/Mode = Lossless`, `Mipmaps/Generate = Off`, `Process/Fix Alpha Border = On`.
