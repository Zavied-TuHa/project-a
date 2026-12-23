# Project A — Neo-Noir 2D Action Platformer (Katana ZERO Style)

Tựa game hành động 2D Neo-Noir nhịp độ cao phát triển trên **Godot 4.8-stable (GDScript)**, độ phân giải ảo **640×360** (`Nearest`, integer scale x2/x3), Renderer **Compatibility (OpenGL 3.3)** tối ưu 60 FPS trên GTX 960M / 8 GB RAM.

## 1. Cơ chế cốt lõi (Katana ZERO Standard)
- **1-Hit-Kill & VHS Rewind:** Cả người chơi và kẻ địch thường đều hạ gục trong 1 đòn chí mạng. Khi chết, hệ thống tự động phát hiệu ứng **VHS Rewind (`0.4s`)** tua nhanh lại đầu ải tức thì (hoặc bấm `R` để chơi lại ngay).
- **Chém Katana theo hướng chuột & Phản đạn (Bullet Deflect):** Chém 360° theo vị trí con trỏ chuột kèm *slash lunge* và vệt kiếm lưỡi liềm; chém trúng đạn địch sẽ **phản đạn bay ngược lại** giết địch với Hitstop mạnh (`0.06s`), tia lửa vàng và tiếng *"KENG!"*.
- **Chronos (Slow-Motion):** Nhấn giữ `Chuột phải` / `Q` / `K` làm chậm thời gian toàn màn (`time_scale = 0.28`), phủ sắc xanh lạnh/tím và hạ pitch âm thanh.
- **Di chuyển sắc bén:** Coyote Time (`0.11s`), Jump Buffer (`0.11s`), Variable Jump Height, **Wall-Slide & Wall-Jump**, và **Lăn né (Roll i-frame)** xuyên đạn & kẻ địch.
- **Tương tác môi trường:** Đạp/chém văng cửa gỗ làm choáng địch phía sau; nhặt và ném vật thể (`E` / `Chuột giữa`) để phá thế lính khiên hoặc hạ địch từ xa.

## 2. Phím điều khiển
| Hành động | Phím |
| :--- | :--- |
| Di chuyển | `A` / `D` hoặc `←` / `→` |
| Nhảy / Wall-Jump | `Space` / `W` / `↑` |
| Tụt xuyên bệ 1 chiều (Drop-Through) | `S + Space` hoặc `↓ + Space` |
| Lăn né (Roll i-frame) | `Shift` |
| Chém Katana 360° (theo chuột) / Phản đạn | `Chuột trái` |
| Chém Katana theo hướng phím | `J` / `X` |
| Chronos Slow-Motion (0.28x + Low-Pass) | `Chuột phải` / `Q` / `K` |
| Nhặt & Ném vật thể | `E` / `Chuột giữa` |
| Tua băng VHS Rewind chơi lại tức thì | `R` |

## 3. Ba màn chơi Neo-Noir
1. **Stage 01 — Neon Rain Corridor:** Hành lang mưa đêm, cửa gỗ phá được, Gangster & Gunner.
2. **Stage 02 — Subway Industrial Depot:** Kho tàu ngầm nhiều tầng, tường Wall-Jump, vật ném & Shield Guard.
3. **Stage 03 — Central Tower Rooftop:** Tầng thượng mưa lớn, combat dồn dập kết hợp Gangster, Gunner và Shield Guard.
