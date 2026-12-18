shader_type canvas_item;
// Nháy trắng khi trúng đòn / lúc chết. flash = 0 (bình thường) .. 1 (trắng hoàn toàn, giữ nguyên alpha).
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.96, 0.85, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(c.rgb, flash_color.rgb, flash), c.a) * COLOR;
}
