# Ngộ Không vác gậy (sprite 2D)

Ghép từ 2 ảnh gốc: 4 khung đi bộ của Ngộ Không + Gậy Như Ý gắn kẹp điện thoại và đèn vòng.
Gậy nằm trên vai, tay phía xa nắm gậy trước ngực, điện thoại và đèn vòng chĩa về phía mặt (kiểu quay vlog).

| File | Nội dung |
|---|---|
| `SPR_NgoKhong_VacGay_Walk_Sheet_v01.png` | 4 khung đi bộ, mỗi khung 600x680, xếp ngang |
| `SPR_NgoKhong_VacGay_Idle_Sheet_v01.png` | 4 khung đứng thở, 600x680 |
| `frames/` | từng khung PNG rời (cho Spine/Aseprite hoặc công cụ khác) |
| `SPR_NgoKhong_VacGay_v01.tres` | SpriteFrames: `walk` 8 fps, `idle` 5 fps |
| `SPR_NgoKhong_VacGay_v01.tscn` | Control 300x340 (chân ở y=290, nhìn sang phải), dùng `hero_sprite_runner.gd` |

Xem nhanh: `exports/PREV_NgoKhong_VacGay_Walk.gif`, `exports/PREV_NgoKhong_VacGay_Idle.gif`.

Dùng làm hero chính: trong `main_ui.tscn`, thay node `Hero` bằng instance của `SPR_NgoKhong_VacGay_v01.tscn`
(giữ tên node `Hero` và vị trí). Scene có cùng hàm với `hero_runner.gd` nên `main_screen.gd` / `battle_field.gd` gọi được ngay.
Chưa có anim vụt gậy 2D, nên `can_attack()` trả `false` và sát thương được tính ngay.
