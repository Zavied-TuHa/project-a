# Project A — Multi-Agent Workflow Specification

Tài liệu định nghĩa vai trò, phạm vi sở hữu file và tiêu chí hoàn thành (Definition of Done — DoD) cho **5 Agent chuyên trách** xây dựng bản MVP của **Project A** (`Godot 4.8-stable`, GDScript, `640x360` Compatibility renderer).

---

## 1. `architect_agent` — Kiến trúc & Tích hợp
- **Vai trò:** Thiết kế cấu trúc hệ thống, quản lý Autoloads, cấu hình `project.godot`, dữ liệu `Resource` (`.tres`), và kết nối luồng tín hiệu giữa Gameplay ↔ UI ↔ Stage.
- **Phạm vi file:**
  - `project.godot`
  - `scripts/autoload/event_bus.gd`, `scripts/autoload/game_manager.gd`
  - `resources/stats/*`, `resources/enemies/*`, `resources/upgrades/*`
  - `README.md`, `docs/agents/AGENT_WORKFLOW.md`
- **Tiêu chí hoàn thành (DoD):**
  - Mọi `signal` và `Resource` có strict type hints, không phụ thuộc chéo (circular dependency).
  - `main_scene` trỏ đúng `res://scenes/levels/stage_01.tscn`, giữ nguyên `640x360` integer scale & `Nearest` filter.

## 2. `gameplay_agent` — Cơ chế & Combat
- **Vai trò:** Triển khai nhân vật (di chuyển, nhảy Celeste, dash i-frame, Attack thường, Skill tốn MP), quái vật (Melee & Ranged có telegraph), đạn, vật phẩm rơi tự hút, cổng chuyển ải và bố cục màn chơi.
- **Phạm vi file:**
  - `scenes/characters/player.tscn`, `player.gd`
  - `scenes/characters/enemy_melee.tscn`, `enemy_melee.gd`
  - `scenes/characters/enemy_ranged.tscn`, `enemy_ranged.gd`
  - `scenes/characters/enemy_projectile.tscn`, `enemy_projectile.gd`
  - `scenes/characters/player_wave.tscn`, `player_wave.gd`
  - `scenes/pickups/exp_gem.tscn`, `hp_potion.tscn`, `mp_potion.tscn`, `pickup_item.gd`
  - `scenes/interactables/portal.tscn`, `portal.gd`
  - `scenes/levels/stage_base.gd`, `stage_01.tscn`, `stage_02.tscn`
- **Tiêu chí hoàn thành (DoD):**
  - Đánh thường có hitbox, knockback nhẹ, hồi MP khi trúng; Skill tốn MP phóng sóng năng lượng.
  - Quái Melee có telegraph `0.4s`, Ranged tích lực `0.5s`; chết rơi EXP tự hút và tỉ lệ rơi bình HP/MP.
  - Dọn hết quái tự động mở Portal sang ải tiếp theo (vòng lặp `stage_01 ↔ stage_02` tăng hệ số độ khó).

## 3. `art_asset_agent` — Pixel Art & Asset Pipeline
- **Vai trò:** Sinh trọn bộ sprite 2D Pixel Art đồng bộ (Đợt 1–4) tuân thủ tuyệt đối Style Lock trong `assets/sprites/ASSET_MANIFEST.md` và tích hợp sprite thật vào các scene.
- **Phạm vi file:**
  - `assets/sprites/ASSET_MANIFEST.md`
  - `assets/sprites/player/*`, `assets/sprites/enemies/*`, `assets/sprites/tiles/*`, `assets/sprites/env/*`, `assets/sprites/ui/*`, `assets/sprites/vfx/*`
- **Tiêu chí hoàn thành (DoD):**
  - 100% PNG 32-bit RGBA nền trong suốt, viền 1px `#181425`, không anti-aliasing, không mixels.
  - Kích thước và số frame khớp chính xác `ASSET_MANIFEST.md`.

## 4. `ui_juice_agent` — UI/UX & Game Feel
- **Vai trò:** Xây dựng HUD tối giản kiểu Soul Knight/Hollow Knight, Vòng quay nâng chỉ số khi lên cấp (`StatWheelUI`), màn hình `GameOverUI`, và bộ hiệu ứng Game Feel (Hitstop, Flash trắng, Screen Shake, Floating Damage Text).
- **Phạm vi file:**
  - `scripts/systems/juice_manager.gd` (hoặc autoload `Juice`)
  - `scenes/ui/floating_text.tscn`, `floating_text.gd`
  - `scenes/ui/hud.tscn`, `hud.gd`
  - `scenes/ui/stat_wheel_ui.tscn`, `stat_wheel_ui.gd`
  - `scenes/ui/game_over_ui.tscn`, `game_over_ui.gd`
- **Tiêu chí hoàn thành (DoD):**
  - Hitstop `0.04s`, Flash trắng `0.1s`, Screen Shake nhẹ không gây tụt FPS trên GTX 960M.
  - `StatWheelUI` đặt `PROCESS_MODE_ALWAYS`, xoay 4–5 vòng giảm tốc mượt bằng `create_tween()` (`TRANS_CUBIC` / `EASE_OUT`), áp dụng chỉ số và bỏ pause sạch sẽ.
  - `GameOverUI` hiển thị Ải đạt tới, Level và nút Chơi lại hoạt động không rò rỉ node.

## 5. `qa_git_agent` — Kiểm thử & Git Release
- **Vai trò:** Kiểm tra toàn bộ đường dẫn `res://`, rà soát cú pháp Godot 4.8 (không dùng cú pháp Godot 3 cũ), chạy kiểm tra parse bằng Godot executable (nếu có), giữ repo sạch khỏi file tạm và commit theo chuẩn Conventional Commits.
- **Phạm vi file:** Toàn bộ dự án (chế độ đọc/kiểm tra), `.gitignore`, Git history.
- **Tiêu chí hoàn thành (DoD):**
  - Không có lỗi parse GDScript, không gãy `ext_resource` trong `.tscn`/`.tres`.
  - `.godot/`, `builds/`, và script tạm sinh ảnh không lọt vào Git tracking.
  - Lịch sử `git log --oneline` rõ ràng theo từng Milestone.
