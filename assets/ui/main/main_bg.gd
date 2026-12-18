extends Control
## Nền màn Main UI: nền tĩnh + 3 lớp parallax cuộn ngang vô hạn (City / Road / Foreground) + lửa cháy.
## scroll_speed_px = tốc độ mặt đường (px/giây, hệ toạ độ 941x1672). Mỗi lớp = tốc độ đường * hệ số.
## Lớp xa chậm hơn, lớp gần nhanh hơn => cảm giác chiều sâu.
## Lửa: City và Foreground dùng fire_scroll.gdshader (méo + nhấp nháy + quầng sáng trên texture),
## cộng thêm tàn lửa (FireEmbers) bám theo từng lớp.

@export var scroll_speed_px: float = 400.0:
	set(v):
		scroll_speed_px = v      # không cần _apply(): pha cộng dồn trong _process nên đổi tốc độ không bị nhảy hình

## Hệ số theo tên node con (TextureRect có ShaderMaterial road_scroll / fire_scroll)
@export var layer_factors: Dictionary = {
	"City": 0.3,
	"Road": 1.0,
	"Foreground": 1.5,
}

## Bật/tắt tàn lửa (hạ cấu hình thấp có thể tắt; lửa trên texture vẫn chạy)
@export var embers_enabled: bool = true:
	set(v):
		embers_enabled = v
		for e in _embers.values():
			e.visible = v

var _scrolling := true
var _phase_px := {}      # tên lớp -> quãng đường đã cuộn (px, cộng dồn)
var _embers := {}        # tên lớp -> FireEmbers


func _ready() -> void:
	for layer_name in layer_factors:
		_phase_px[layer_name] = 0.0
	_setup_layers()
	_setup_embers()
	_apply_phase()


func _setup_layers() -> void:
	for layer_name in layer_factors:
		var layer := get_node_or_null(NodePath(layer_name)) as TextureRect
		if layer == null or layer.texture == null or layer.material == null:
			continue
		(layer.material as ShaderMaterial).set_shader_parameter("repeats", layer.size.x / float(layer.texture.get_width()))


func _setup_embers() -> void:
	var sets := {"City": FireSpots.CITY, "Foreground": FireSpots.FOREGROUND}
	for layer_name in sets:
		var layer := get_node_or_null(NodePath(layer_name)) as TextureRect
		if layer == null or layer.texture == null:
			continue
		var embers := FireEmbers.new()
		embers.name = layer_name + "Embers"
		embers.visible = embers_enabled
		add_child(embers)
		# City nằm dưới Road; Foreground nằm trên cùng => đặt ember ngay sau lớp của nó
		move_child(embers, layer.get_index() + 1)
		embers.setup(sets[layer_name], float(layer.texture.get_width()), layer.size.x)
		_embers[layer_name] = embers


func _process(delta: float) -> void:
	if _scrolling:
		for layer_name in layer_factors:
			_phase_px[layer_name] += scroll_speed_px * float(layer_factors[layer_name]) * delta
	_apply_phase()


func _apply_phase() -> void:
	for layer_name in layer_factors:
		var layer := get_node_or_null(NodePath(layer_name)) as TextureRect
		if layer == null or layer.texture == null or layer.material == null:
			continue
		var tile_w := float(layer.texture.get_width())
		var phase: float = _phase_px[layer_name]
		# fract() giữ số nhỏ => không mất chính xác khi treo máy lâu
		(layer.material as ShaderMaterial).set_shader_parameter("scroll_offset", fposmod(phase, tile_w) / tile_w)
		if _embers.has(layer_name):
			_embers[layer_name].set_phase(phase)


## Gọi khi nhân vật dừng/chạy (vd chuyển sang đánh Boss): false = mọi lớp đứng yên (lửa vẫn cháy).
func set_scrolling(on: bool) -> void:
	_scrolling = on
