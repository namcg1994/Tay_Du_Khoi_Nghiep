shader_type canvas_item;
// Lớp parallax cuộn ngang (như road_scroll) + hiệu ứng lửa cháy trên chính texture:
//  - thân lửa bị méo/lắc, ngọn lửa "liếm" lên trên
//  - độ sáng nhấp nháy, mỗi đám lửa lệch pha riêng
//  - quầng sáng cam toả quanh đám lửa, nhấp nháy theo
// Mặt nạ (RGB): R = thân lửa, G = quầng sáng, B = pha nhấp nháy. Sinh bởi tools/build_fire_assets.py.
// Node dùng shader này PHẢI đặt texture_repeat = Enabled.

uniform sampler2D fire_mask : filter_linear, repeat_enable;
uniform float repeats = 0.5;          // = rộng node (px) / rộng tile (px)
uniform float scroll_offset = 0.0;    // pha cuộn, đơn vị tile (main_bg.gd cộng dồn mỗi khung hình)

uniform float flame_wobble = 5.0;     // biên độ lắc ngang (px texture)
uniform float flame_rise = 9.0;       // độ liếm lên trên (px texture)
uniform float flicker_speed = 1.0;
uniform float flicker_gain = 0.45;    // độ sáng nhấp nháy của thân lửa
uniform float glow_strength = 0.22;   // độ mạnh quầng sáng
uniform vec3 glow_color : source_color = vec3(1.0, 0.42, 0.10);

float flicker(float t, float ph) {
	return 0.5 + 0.25 * sin(t * 9.0 + ph * 6.2831) + 0.15 * sin(t * 17.3 + ph * 13.0 + 1.7) + 0.10 * sin(t * 3.1 + ph * 4.0);
}

void fragment() {
	vec2 uv = vec2(UV.x * repeats + scroll_offset, UV.y);
	vec2 tex_size = vec2(textureSize(TEXTURE, 0));
	vec2 p = uv * tex_size;                         // toạ độ pixel trong tile

	vec3 m = texture(fire_mask, uv).rgb;
	float core = m.r;
	float glow = m.g;
	float ph = m.b;
	float t = TIME * flicker_speed;

	vec2 off;
	off.x = sin(p.y * 0.045 - t * 6.0 + ph * 6.2831 + p.x * 0.02) * flame_wobble * core;
	off.y = (0.5 + 0.5 * sin(p.x * 0.05 + t * 5.0 + ph * 6.2831)) * flame_rise * core;

	vec4 c = texture(TEXTURE, uv + off / tex_size);

	float f = flicker(t, ph);
	c.rgb *= 1.0 + core * (f - 0.5) * flicker_gain * 2.0;
	c.rgb += vec3(1.0, 0.6, 0.2) * core * max(f - 0.55, 0.0) * 0.35;           // lóe sáng nóng
	c.rgb += glow_color * glow * glow_strength * (0.55 + 0.9 * f) * (1.0 - core * 0.6) * c.a;  // quầng sáng

	COLOR = c;
}
