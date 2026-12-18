shader_type canvas_item;
// Cuộn đường ngang vô hạn, liền mạch. Node dùng shader này PHẢI đặt texture_repeat = Enabled.
// Texture rect được kéo giãn bằng đúng kích thước node; tile lặp `repeats` lần theo chiều ngang.

uniform float repeats = 4.4809;      // = rộng node (px) / rộng tile (px). 941 / 210
uniform float scroll_offset = 0.0;   // pha cuộn, đơn vị tile (>0: đường chạy sang trái). main_bg.gd cộng dồn mỗi khung hình

void fragment() {
	// Pha do script cộng dồn => đổi tốc độ / dừng / chạy lại không bị nhảy hình
	vec2 uv = vec2(UV.x * repeats + scroll_offset, UV.y);
	COLOR = texture(TEXTURE, uv);
}
