# Project A — MVP (2D Platforming Roguelike RPG)

Phát triển bằng **Godot 4.8-stable Standard (GDScript)**, độ phân giải ảo **640×360** (scale nguyên x2/x3, `Nearest`), Renderer **Compatibility (OpenGL 3.3)** tối ưu 60 FPS cho phần cứng phổ thông (i5-6300HQ / 8 GB RAM / GTX 960M).

## 1. Vòng lặp Gameplay MVP
1. **Đi ải Platforming (`stage_01` ↔ `stage_02`):** Di chuyển, nhảy chuẩn Celeste (*Coyote Time*, *Jump Buffer*, *Variable Jump Height*, *Squash & Stretch*) và *Dash* có i-frame kèm bóng mờ.
2. **Chiến đấu & Game Feel:** Đánh thường cận chiến (knockback nhẹ + hồi MP khi trúng), kỹ năng phóng sóng năng lượng tốn MP; 2 loại quái (Cận chiến có *Telegraph 0.4s* & Tầm xa tích lực *0.5s*) cùng hiệu ứng *Hitstop*, *Flash trắng*, *Screen Shake*, *Hit Spark* và *Floating Damage Text*.
3. **Nhặt ngọc EXP & Lên cấp:** Quái chết rơi ngọc EXP tự hút và tỉ lệ rơi bình HP/MP. Khi lên cấp, game tạm dừng và mở **Vòng quay nâng chỉ số (`StatWheelUI`)** để quay ngẫu nhiên nâng cấp **HP / MP / STR / DEX**.
4. **Qua cổng & Vòng lặp vô tận:** Dọn sạch quái mở khóa **Cổng dịch chuyển (`Portal`)** sang ải tiếp theo với hệ số quái mạnh dần. Khi HP về 0 → màn hình **Game Over** & nút **Chơi lại**.

## 2. Phím điều khiển
| Hành động | Phím |
| :--- | :--- |
| Di chuyển trái / phải | `A` / `D` hoặc `←` / `→` |
| Nhảy (nhả sớm nhảy thấp) | `Space` / `W` / `↑` / `Z` |
| Dash (bất tử i-frame) | `Shift` / `L` / `C` |
| Đánh thường (hồi MP khi trúng) | `J` / `X` |
| Kỹ năng sóng năng lượng (15 MP) | `K` |

## 3. Cấu trúc chính
```text
project-a/
├── assets/sprites/         # Trọn bộ Pixel Art Đợt 1-4 + ASSET_MANIFEST.md
├── docs/agents/            # AGENT_WORKFLOW.md (5 agent chuyên trách)
├── resources/              # PlayerStats, EnemyData, UpgradeEntry (.tres)
├── scenes/
│   ├── characters/         # player, enemy_melee, enemy_ranged, projectiles
│   ├── interactables/      # portal
│   ├── levels/             # stage_base.gd, stage_01.tscn, stage_02.tscn
│   ├── pickups/            # exp_gem, hp_potion, mp_potion
│   └── ui/                 # hud, stat_wheel_ui, game_over_ui, floating_text
└── scripts/autoload/       # EventBus, GameManager, Juice
```

## 4. Chạy nhanh
- Mở bằng Godot 4.8 Editor:
  ```powershell
  & "E:\Godot\Godot_v4.8-stable_win64.exe" --path "E:/Games/project-a" --editor
  ```
- Chạy trực tiếp bản MVP:
  ```powershell
  & "E:\Godot\Godot_v4.8-stable_win64.exe" --path "E:/Games/project-a"
  ```
