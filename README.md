# Project A

**2D Platforming Roguelike RPG** phát triển bằng **Godot 4.8-stable (GDScript)**.

## 1. Tổng quan Gameplay (MVP)
- **Thể loại:** 2D side-scrolling platforming kết hợp roguelike RPG đi ải đánh quái.
- **Vòng lặp cốt lõi (Core Loop):**
  1. Di chuyển, nhảy (coyote time + jump buffer), tấn công và dùng kỹ năng trong màn chơi 2D.
  2. Tiêu diệt quái nhận EXP và vàng/vật phẩm; dọn quái hoặc chạm cổng để sang ải tiếp theo.
  3. Lên cấp (Level Up) -> tạm dừng game, mở **Vòng quay nâng cấp chỉ số (Stat Upgrade Wheel)** để nhận ngẫu nhiên nâng cấp cho **HP, MP, STR, DEX**.
  4. HP về 0 -> màn hình **Game Over** hiển thị ải đã đạt tới, cấp độ và nút bắt đầu run mới.

## 2. Môi trường phát triển
- **Engine:** Godot 4.8-stable Standard (GDScript)
- **Renderer:** Compatibility (`gl_compatibility` / OpenGL 3.3) — tối ưu 60 FPS trên GTX 960M + 8 GB RAM
- **External Editor:** VS Code (`godot-tools`, Language Server cổng `6005`)
- **Git:** Nhánh chính `main`, `core.autocrlf = false`, giữ `*.import`, bỏ qua `.godot/` và `builds/`

## 3. Cấu trúc thư mục
```text
project-a/
├── assets/         # audio, fonts, sprites, shaders
├── scenes/         # characters, levels, ui
├── scripts/        # autoload, systems, components
├── resources/      # stats, enemies, upgrades (.tres)
└── builds/         # bản export (gitignored)
```

## 4. Quy ước kỹ thuật
- Chỉ dùng cú pháp Godot 4 chuẩn (`@export`, `@onready`, `CharacterBody2D`, `move_and_slide()`, `create_tween()`, strict type hints).
- Commit theo chuẩn **Conventional Commits**: `chore:`, `feat:`, `fix:`, `refactor:`, `art:`.
