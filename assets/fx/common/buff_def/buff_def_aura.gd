extends Node2D
## Quả cầu KHIÊN BUFF PHÒNG THỦ bao quanh từng đồng đội: vòng đất + tia sáng -> nửa cầu -> cầu đầy + huy hiệu -> lấp lánh/vòng xoay -> rung đỡ đòn -> ổn định, rồi mờ dần.
##
## 6 khung (assets/fx/common/buff_def/FX_BuffDef_F1..F6_v01.png, tools/build_buffdef_vfx_assets.py) cùng neo = tâm vòng đất dưới đáy cầu.
## Là HÀM CỦA TIẾN TRÌNH: update_aura(f, start, dur, feet) với f = khung hiện tại của skill gọi tới; khung ảnh trộn mờ chuyển (tam giác)
## giữa hai khung kề nhau, vẽ blend CỘNG nên không thấy nền đen. Mỗi đồng đội trễ STAGGER khung so với người trước.
## Cùng API với buff_atk_aura.gd: node cha chỉ cần add_child() rồi gọi update_aura() mỗi khung và hide_all() khi xong.

const TEX_PATH := "res://assets/fx/common/buff_def/FX_BuffDef_F%d_v01.png"
const FRAME_COUNT := 6
const TEX_SIZE := 640.0
const ANCHOR := Vector2(320, 500)       # tâm vòng đất trong ảnh
const SCALE_FROM := 0.38                # px màn hình / px ảnh lúc bắt đầu -> lúc đầy đủ (hero cách nhau ~100 px)
const SCALE_TO := 0.44
const STAGGER := 0.8                    # khung trễ giữa hai đồng đội liên tiếp
const FADE_OUT := 0.2                   # phần cuối tiến trình dành để mờ hẳn
const MAX_ALPHA := 0.8                  # chặn trần: chồng với hào quang lửa và các cầu kề nhau dễ cháy trắng

var _mat: CanvasItemMaterial
var _tex: Array[Texture2D] = []
var _pool: Array = []                   # mỗi đồng đội: mảng 6 Sprite2D


func _ready() -> void:
	_mat = CanvasItemMaterial.new()
	_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in FRAME_COUNT:
		_tex.append(load(TEX_PATH % (i + 1)) as Texture2D)


## f: khung hiện tại; start/dur: khoảng khung phát cho người đầu tiên; feet: vị trí chân từng đồng đội (toạ độ node này).
func update_aura(f: float, start: float, dur: float, feet: Array) -> void:
	while _pool.size() < feet.size():
		_pool.append(_make_set())
	for n in _pool.size():
		var set_: Array = _pool[n]
		if n >= feet.size():
			_hide_set(set_)
			continue
		var p := (f - start - n * STAGGER) / dur
		if p < 0.0 or p > 1.0:
			_hide_set(set_)
			continue
		var u := p * float(FRAME_COUNT - 1)             # vị trí liên tục trong dãy khung 0..5
		var sc := Vector2.ONE * lerpf(SCALE_FROM, SCALE_TO, 1.0 - pow(1.0 - p, 2.0))
		var fade := clampf((1.0 - p) / FADE_OUT, 0.0, 1.0) * MAX_ALPHA
		for i in FRAME_COUNT:
			var a := clampf(1.0 - absf(u - float(i)), 0.0, 1.0) * fade
			var s: Sprite2D = set_[i]
			s.visible = a > 0.01
			if s.visible:
				s.position = feet[n]
				s.scale = sc
				s.modulate = Color(1, 1, 1, a)


## Số khung hình đang hiện (cho test).
func visible_count() -> int:
	var c := 0
	for set_ in _pool:
		for s in set_:
			if (s as Sprite2D).visible:
				c += 1
	return c


func hide_all() -> void:
	for set_ in _pool:
		_hide_set(set_)


func _hide_set(set_: Array) -> void:
	for s in set_:
		(s as Sprite2D).visible = false


func _make_set() -> Array:
	var out: Array = []
	for i in FRAME_COUNT:
		var s := Sprite2D.new()
		s.texture = _tex[i]
		s.offset = Vector2(TEX_SIZE * 0.5, TEX_SIZE * 0.5) - ANCHOR      # tâm vòng đất đúng gốc sprite
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.material = _mat
		s.visible = false
		add_child(s)
		out.append(s)
	return out
