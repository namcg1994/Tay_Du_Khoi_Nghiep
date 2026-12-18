extends RefCounted
## Bộ dựng UI dùng chung cho màn hình chính (dùng qua preload, không class_name).
## Quy ước art: UI màu nóng/bão hoà; viền nâu đậm hoặc navy, KHÔNG dùng đen thuần #000000.

const ICON_DIR := "res://assets/ui/main/icons/"
const FRAME_DIR := "res://assets/ui/main/frames/"

const C_OUTLINE := Color("3a1c0e")        # nâu đậm: viền chữ / viền khung
const C_NAVY := Color("1d1b3a")
const C_PANEL := Color("2e1b3b")          # tím than đậm: nền panel
const C_PANEL_LIGHT := Color("4a2a52")
const C_GOLD := Color("ffc93c")
const C_GOLD_DARK := Color("c98a12")
const C_RED := Color("e8412f")
const C_RED_DARK := Color("a8241a")
const C_GREEN := Color("4ccf5a")
const C_GREEN_DARK := Color("2a8f3a")
const C_CREAM := Color("fff1d0")
const C_TEXT := Color("fffaf0")
const C_TEXT_DIM := Color("cdbfa6")

static var _font: Font


static func font() -> Font:
	if _font == null:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 0.55
		_font = f
	return _font


static func tex(icon_name: String) -> Texture2D:
	return load(ICON_DIR + icon_name + ".png") as Texture2D


## Label có viền chữ nâu đậm, font đậm.
static func label(text: String, size: int, color: Color = C_TEXT, outline: int = 5, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align as HorizontalAlignment
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", C_OUTLINE)
	l.add_theme_constant_override("outline_size", outline)
	return l


static func icon(icon_name: String, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(icon_name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.position = rect.position
	t.size = rect.size
	return t


static func box(bg: Color, border: Color = C_OUTLINE, radius: int = 24, border_w: int = 4, shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	if shadow > 0:
		s.shadow_color = Color(C_NAVY, 0.55)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, shadow * 0.5)
	return s


## Khung viền 9-slice (assets/ui/main/frames/UI_Frame_<name>_v01.png, sinh bởi tools/build_ui_frames.py).
## m: một số (4 lề bằng nhau) hoặc mảng [trái, trên, phải, dưới] tính theo px của texture.
static func frame(frame_name: String, m: Variant) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(FRAME_DIR + "UI_Frame_" + frame_name + "_v01.png") as Texture2D
	var a: Array = m if m is Array else [m, m, m, m]
	s.texture_margin_left = a[0]
	s.texture_margin_top = a[1]
	s.texture_margin_right = a[2]
	s.texture_margin_bottom = a[3]
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return s


## Panel dùng khung 9-slice.
static func framed(rect: Rect2, frame_name: String, m: Variant) -> Panel:
	return panel(rect, frame(frame_name, m))


## Khung dạng ảnh nguyên (vòng kỹ năng, huy hiệu, viền avatar) co theo rect.
static func frame_image(frame_name: String, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(FRAME_DIR + "UI_Frame_" + frame_name + "_v01.png") as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.position = rect.position
	t.size = rect.size
	return t


static func panel(rect: Rect2, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style)
	return p


## Thanh tiến độ bo tròn (EXP, hồi chiêu...). Trả về ProgressBar đã định kiểu.
static func bar(rect: Rect2, fill: Color, value: float, maximum: float = 1.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = rect.position
	b.size = rect.size
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.min_value = 0.0
	b.max_value = maximum
	b.value = value
	var r := int(rect.size.y * 0.5)
	b.add_theme_stylebox_override("background", frame("Bar", 14))
	var fs := box(fill, fill.darkened(0.35), maxi(r - 5, 2), 2)
	fs.set_expand_margin_all(-5.0)      # nằm lọt trong vành vàng của khung nền
	b.add_theme_stylebox_override("fill", fs)
	return b
