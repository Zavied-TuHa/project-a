# Project A — Multi-Agent Workflow (Katana ZERO Architecture)

Hệ thống **7 Agent chuyên trách** cho **Project A** (`Godot 4.8-stable`, `640×360` viewport, `1280×720` window, `gl_compatibility`, `Nearest`).

| Agent | Phạm vi sở hữu | Tiêu chí hoàn thành (DoD) |
| :--- | :--- | :--- |
| **`architect_agent`** | `project.godot`, `EventBus`, `GameManager`, `resources/enemies/*.tres`, `README.md`, `AGENT_WORKFLOW.md` | Autoloads gọn, `EnemyConfig` `.tres`, Input Map chuột + phím + Drop-Through, `0` rác RPG. |
| **`gameplay_agent`** | `player.*`, `enemy_gangster.*`, `enemy_gunner.*`, `enemy_shield.*`, `bullet.*`, `scenes/props/*`, `stage_01..03.tscn` | 1-Hit-Kill, Combo Slash A↔B, Bullet Deflect, Chronos, `VisionRay`/`LaserRay` bị chắn bởi tường & cửa gỗ, màn cuộn ngang `1280px`. |
| **`art_asset_agent`** | `assets/sprites/**`, `resources/animations/*.tres`, `STYLE_GUIDE.md`, `CREDITS_AND_LICENSES.md` | Chuẩn `80×64` (Player) / `64×64` (Enemy) baseline `y=63`, 32-bit RGBA, `Lossless`, `Mipmaps Off`, `Fix Alpha Border On`, ghi rõ nguồn & license. |
| **`shader_vfx_agent`** | `assets/shaders/*.gdshader`, `juice.gd`, `scenes/vfx/*`, `PointLight2D`, mưa 2 lớp | `crt_vhs`, `chronos_tint`, `hit_flash`, `rain_puddle`, Shockwave phản đạn, Raycast decals (cap `120`), xác địch & vỏ đạn đóng băng. |
| **`audio_agent`** | `assets/audio/*.{ogg,wav}`, `scripts/autoload/audio_manager.gd` | Ưu tiên nạp `.ogg` (`bgm_synthwave.ogg`, `rain_ambience.ogg`) fallback `.wav`; 19 SFX; Chronos `AudioEffectLowPassFilter` + live pitch-shift. |
| **`ui_juice_agent`** | `scenes/ui/{hud,vhs_overlay,run_summary_ui}.tscn` | HUD tối giản (Chronos, Timer, Stage, Held Item, `crosshair.png`, mũi tên `GO ->` mép phải), VHS Rewind ring buffer & `TAPE COMPLETE`. |
| **`qa_git_agent`** | `tools/validate_sprites.ps1`, `tools/qa_verify_stages.gd`, Git/GitHub | Chạy `qa_verify_stages.gd` xác minh LOS & `SpriteFrames` thật qua cả 3 stage (`Exit 0`), push sạch lên `origin/main`. |
