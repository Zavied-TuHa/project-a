# Project A — Multi-Agent Workflow (Katana ZERO Architecture)

Hệ thống **7 Agent chuyên trách** xây dựng và kiểm thử Project A theo chuẩn **Katana ZERO** (`Godot 4.8-stable`, `640x360`, `gl_compatibility`).

| Agent | Phạm vi sở hữu | Tiêu chí hoàn thành (DoD) |
| :--- | :--- | :--- |
| **`architect_agent`** | `project.godot`, `EventBus`, `GameManager`, `README.md` | Autoloads gọn nhẹ, Input Map chuột + phím chuẩn, `0` tham chiếu RPG cũ. |
| **`gameplay_agent`** | `player.*`, `enemy_gangster.*`, `enemy_gunner.*`, `enemy_shield.*`, `bullet.*`, `breakable_door.*`, `throwable_item.*`, `exit_zone.*`, `stage_01..03.tscn` | 1-Hit-Kill, Wall-Slide/Jump, Roll i-frame, Mouse Slash + Bullet Deflect, Chronos, Door Kick, Pickup/Throw, 3 màn chơi hoàn chỉnh. |
| **`art_asset_agent`** | `assets/sprites/**`, `ASSET_MANIFEST.md` | Pixel art Neo-Noir sắc nét (`Nearest`, RGBA trong suốt, viền `#181425`, tách bạch khỏi nền đêm). |
| **`shader_vfx_agent`** | `assets/shaders/*.gdshader`, `juice.gd`, decals, `PointLight2D`, mưa `CPUParticles2D` | `crt_vhs`, `chronos_tint`, `hit_flash`, máu/tia lửa bám nền, đèn neon 60 FPS. |
| **`audio_agent`** | `assets/audio/*.wav`, `scripts/autoload/audio_manager.gd` | Bộ SFX `.wav` tổng hợp đầy đủ (chém, KENG phản đạn, súng, cửa vỡ, Chronos, VHS Rewind) tự hạ pitch khi Slow-Mo. |
| **`ui_juice_agent`** | `scenes/ui/hud.tscn`, `scenes/ui/vhs_overlay.tscn` | HUD tối giản chuẩn Katana ZERO (Chronos bar, Timer, Stage, Held Item), VHS Rewind `0.4s` khi chết. |
| **`qa_git_agent`** | Toàn bộ dự án & Git | Headless import + smoke test 3 màn: `0` lỗi script, `0` đường dẫn `res://` gãy, commit sạch theo Conventional Commits. |
