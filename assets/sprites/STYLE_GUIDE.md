# Project A — Visual Style Guide (Extracted from `raw_imports/`)

Bảng chuẩn hình ảnh, tỷ lệ nhân vật, ánh sáng và bối cảnh rút trực tiếp từ 3 ảnh gốc (`ref_stage_1.png`, `ref_player_1.png`, `ref_enemies_1.png`) để đồng bộ xuyên suốt `stage_01`, `stage_02`, `stage_03` và mọi vật thể tương tác.

## 1. Bảng màu chủ đạo (Tokyo Rain Neo-Noir)
- **Đêm & Bê tông ướt:** `#090814`, `#100d22`, `#1b1633`, `#2b244a`
- **Ánh sáng Huỳnh quang & Mưa:** Cyan lạnh `#00f0ff` / `#48a2ef` (chiếu hắt xuống mặt sàn ướt)
- **Biển hiệu Neon (東京):** Magenta gắt `#ff2a85`, Vàng cảnh báo `#ffbe0b`, Đỏ laser `#ff1e42`
- **Nhân vật chính (Zero):** Áo hakama xanh đêm đậm `#1b1f33` + khăn choàng đỏ thẫm `#b81d33` + vệt chém Cyan/Trắng `#00f0ff` / `#ffffff`
- **Kẻ địch:**
  - *Gangster:* Vest xanh tím than `#192040`, sơ mi trắng `#f4f6ff`, cà vạt Magenta `#ff2a85`, gậy gỗ `#9c6644`
  - *Gunner:* Áo khoác xám tím `#3b384d`, mặt nạ đen, súng đen + tia laser đỏ `#ff1e42`
  - *Shield Guard:* Giáp đen bóng `#1c1b29`, kính Cyan `#00f0ff`, khiên sọc vàng/đen `#ffbe0b` + biểu tượng tam giác Cyan

## 2. Tỷ lệ & Baseline (Viewport `640×360`, Filter `Nearest`)
- **Chiều cao nhân vật chuẩn:** `44–46 px` (gấp ~1/8 chiều cao màn hình `360px`, khớp hoàn toàn với cửa gỗ & lan can trên `stage_01_bg.png`).
- **Player Sprite Sheets (`80×64` / frame, chân đặt tại `y = 63`):**
  - `player_idle.png` (`160×64`, `hframes = 2`)
  - `player_run.png` (`160×64`, `hframes = 2`)
  - `player_jump_fall.png` (`160×64`, `hframes = 2`)
  - `player_dash.png` (`80×64`, `hframes = 1`)
  - `player_attack.png` (`240×64`, `hframes = 3`)
- **Enemy Sprite Sheets (`64×64` / frame, chân đặt tại `y = 63`):**
  - `gangster_sheet.png` (`128×64`, `hframes = 2`, nhân vật `25×46`)
  - `gunner_sheet.png` (`128×64`, `hframes = 2`, nhân vật `32×39`)
  - `shield_guard_sheet.png` (`128×64`, `hframes = 2`, nhân vật `35×44`)
- **Bối cảnh Stage 01 (`stage_01_bg.png`, `640×360`):**
  - Mặt sàn chính: `y = 266` | Mái hành lang: `y = 77` | Bậc cục nóng AC: `y = 216`.

## 3. Quy tắc mở rộng cho Stage 02 & Stage 03
- Giữ cùng nền trời đêm `#0d0a1a`, viền sàn ướt phát sáng Cyan/Magenta/Vàng, `PointLight2D` mềm khớp đèn neon, mưa rơi chéo `CPUParticles2D`, dây điện đung đưa và hậu kỳ `CRT/VHS + Chronos Tint`.
