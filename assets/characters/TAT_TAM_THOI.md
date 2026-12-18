# Art 4 thầy trò đang TẠM TẮT

Mỗi thư mục nhân vật (bat_gioi, duong_tang, ngo_khong, sa_tang) có file `.gdignore` nên Godot bỏ qua hẳn:
không import GLB/texture, không tải khi mở dự án. Trong `assets/ui/main/main_ui.tscn`, 4 hero đang là hình giữ chỗ
vẽ bằng code (`hero_placeholder.gd`), nên game vẫn chạy nhưng chưa có đòn đánh/anim 3D, Phân Thân không hiện.

Bật lại:
1. Xoá 4 file `.gdignore` trong các thư mục nhân vật.
2. Mở dự án, chạy `tools/build_main_ui.gd` (File > Run) để dựng lại main_ui.tscn với hero 3D,
   hoặc lấy lại `main_ui.tscn` từ git trước commit tắt art.
