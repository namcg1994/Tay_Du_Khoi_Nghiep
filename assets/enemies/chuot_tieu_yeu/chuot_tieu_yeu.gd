extends Node2D
## Quái thường "Chuột Tiểu Yêu" (nhân viên văn phòng kiệt sức, đội mão Tề Thiên + dán giấy note khắp người).
##
## Sprite 2D dải 8 khung chạy (nhìn sang PHẢI trong file, lật lại để nhìn sang TRÁI: chạy ngược chiều đội Thỉnh Kinh).
## Animation phụ (nháy trắng, bẹp/nảy, ngã) dựng bằng code => chưa cần Spine.
##
## Trạng thái:
##   RUN   chạy sang trái với move_speed cho tới stop_x (điểm xếp hàng trước đội)
##   FIGHT đã va chạm: đứng tại stop_x, thở dốc; nếu attack_enabled thì cứ attack_interval lao tới húc đội 1 lần (phát `attacked`)
##   HIT   trúng đòn: nháy trắng, bẹp rồi nảy, BỊ ĐẨY LÙI (vận tốc ban đầu `knock` px/s, giảm dần do ma sát) + choáng stun_time
##   (choáng) stun_for(s): khống chế BỔ SUNG, chồng lên RUN/FIGHT: đứng sững, không húc, quay sao trên đầu (skill Coaching)
##   DIE   hết máu: bị hất văng, xoay ngã, mờ dần. `defeated` phát NGAY khi chết (rơi đồ), `died` phát khi đã mờ hết (trả pool)
##
## Gốc toạ độ (0,0) nằm ở CHÂN nhân vật, giữa thân. `position.x` là toạ độ làn chạy (bên phải = xa đội).
## Dành cho Object Pooling: không new/free lúc chạy. Dùng lại: reset() -> đặt position -> launch(stop_x).
##
## Dùng:  var e = preload(".../chuot_tieu_yeu.tscn").instantiate(); field.add_child(e)
##        e.reset(); e.position = Vector2(spawn_x, ground_y); e.launch(contact_x)
##        e.take_damage(20.0)          # tự chọn hit/die; trả true nếu đòn này hạ gục

signal defeated(dir: Vector2)       # vừa hết máu (bắt đầu ngã)
signal died                         # đã ngã xong và mờ hết, node đã ẩn
signal attacked(damage: float)      # cú húc trúng đội Thỉnh Kinh
signal hp_changed(hp: float, max_hp: float)

const FLASH_SHADER := preload("res://assets/enemies/chuot_tieu_yeu/chuot_tieu_yeu_flash.gdshader")
const HpBar := preload("res://assets/enemies/enemy_hp_bar.gd")

const FRAMES := 8
const RUN_FPS := 12.0

## Chiều cao hiển thị của khung chạy (px, toạ độ canvas 941x1672). Hero 3D cao ~275px.
@export var display_height := 196.0
@export var max_hp := 60.0
@export var move_speed := 470.0          # px/s trên màn hình (mặt đường tự trôi 341px/s về trái nên chạy "ngược dòng")
@export var attack_damage := 8.0
@export var attack_interval := 1.2
@export var knock_friction := 1900.0     # px/s^2: quãng đẩy lùi = knock^2 / (2*friction)
@export var stun_time := 0.26

enum State { RUN, FIGHT, HIT, DIE }

var state := State.RUN
var hp := 60.0
var stop_x := 0.0
var attack_enabled := false
var hit_radius := 56.0                   # nửa bề rộng thân (px) để xếp hàng/va chạm

@onready var _shadow: Polygon2D = $Shadow
@onready var _rig: Node2D = $Rig
@onready var _body: Node2D = $Rig/Body
@onready var _sprite: Sprite2D = $Rig/Body/Sprite

var _bar: Node2D
var _mat: ShaderMaterial
var _anim_t := 0.0
var _kb := 0.0                           # vận tốc đẩy lùi hiện tại, + = ra xa đội
var _stun := 0.0
var _atk_cd := 0.0
var _tween: Tween
var _cc := 0.0                           # thời gian còn bị choáng (skill), giây
var _dizzy: Node2D
var _dizzy_t := 0.0


func _ready() -> void:
	var tex := _sprite.texture
	var fw := tex.get_width() / float(FRAMES)
	var fh := float(tex.get_height())
	var s := display_height / fh
	_sprite.hframes = FRAMES
	_sprite.flip_h = true                                   # file nhìn phải => lật để nhìn trái
	_sprite.centered = false
	_sprite.scale = Vector2(s, s)
	_sprite.position = Vector2(-fw * s * 0.5, -fh * s)      # chân (đáy-giữa khung) tại (0,0)
	_mat = ShaderMaterial.new()
	_mat.shader = FLASH_SHADER
	_sprite.material = _mat
	_shadow.polygon = _ellipse(hit_radius * 1.05, display_height * 0.05, 20)
	_shadow.color = Color(0.10, 0.06, 0.16, 0.30)
	_bar = HpBar.new()
	_bar.position = Vector2(0, -display_height - 6.0)
	_bar.z_index = 2          # thanh máu luôn nổi trên hero đứng ngay sau quái (làn Bát Giới nằm sau Ngộ Không)
	add_child(_bar)
	reset()


func _process(delta: float) -> void:
	if _cc > 0.0:
		_tick_stun(delta)
		if _cc > 0.0 and (state == State.RUN or state == State.FIGHT):
			return                                         # đứng sững: không chạy, không húc
	match state:
		State.RUN:
			_play_frames(delta, 1.0)
			position.x -= move_speed * delta
			if position.x <= stop_x:
				position.x = stop_x
				state = State.FIGHT
				_atk_cd = attack_interval * 0.5
		State.FIGHT:
			_play_frames(delta, 0.55)
			if position.x > stop_x + 3.0:                  # hàng phía trước vừa trống => chạy tiếp lên
				state = State.RUN
			else:
				position.x = move_toward(position.x, stop_x, 320.0 * delta)
				if attack_enabled and not _tween_running():
					_atk_cd -= delta
					if _atk_cd <= 0.0:
						_lunge()
		State.HIT:
			_slide(delta)
			_stun -= delta
			if _stun <= 0.0:
				state = State.RUN
		State.DIE:
			_slide(delta)


## Đưa về trạng thái ban đầu để tái sử dụng từ pool.
func reset() -> void:
	_kill_tween()
	state = State.RUN
	hp = max_hp
	_kb = 0.0
	_stun = 0.0
	_atk_cd = 0.0
	_cc = 0.0
	if _dizzy != null:
		_dizzy.visible = false
	attack_enabled = false
	_anim_t = randf() * FRAMES
	visible = true
	modulate = Color.WHITE
	_rig.position = Vector2.ZERO
	_rig.scale = Vector2.ONE
	_rig.rotation = 0.0
	_body.scale = Vector2.ONE
	_body.rotation = 0.0
	_sprite.frame = int(_anim_t) % FRAMES
	if _mat != null:
		_mat.set_shader_parameter("flash", 0.0)
	_shadow.modulate.a = 1.0
	if _bar != null:
		_bar.reset()
		_bar.visible = true


## Bắt đầu chạy về phía đội, dừng (va chạm) tại x = contact_x.
func launch(contact_x: float) -> void:
	stop_x = contact_x
	state = State.RUN


func is_alive() -> bool:
	return state != State.DIE


## Trúng đòn. knock = vận tốc đẩy lùi (px/s). Trả true nếu đòn này hạ gục.
func take_damage(amount: float, knock: float = 560.0) -> bool:
	if state == State.DIE:
		return false
	hp = maxf(0.0, hp - amount)
	_bar.set_ratio(hp / max_hp)
	hp_changed.emit(hp, max_hp)
	if hp <= 0.0:
		play_die(knock)
		return true
	play_hit(knock)
	return false


## Choáng `seconds` giây (không lấy dồn: chỉ kéo dài nếu dài hơn phần còn lại). Đang húc dở thì khựng lại.
func stun_for(seconds: float) -> void:
	if state == State.DIE or seconds <= 0.0:
		return
	_cc = maxf(_cc, seconds)
	if state == State.RUN or state == State.FIGHT:
		_kill_tween()
		_rig.position = Vector2.ZERO
		_rig.scale = Vector2.ONE
		_rig.rotation = 0.0
	if _dizzy == null:
		_build_dizzy()
	_dizzy.visible = true


func is_stunned() -> bool:
	return _cc > 0.0 and state != State.DIE


func stun_left() -> float:
	return _cc if state != State.DIE else 0.0


## Bị quái khác phía trước hất văng sang (đẩy lùi nhẹ, không nháy, không trừ máu).
func push(knock: float) -> void:
	if state == State.RUN or state == State.FIGHT:
		_kill_tween()
		_rig.position = Vector2.ZERO
		state = State.HIT
		_kb = knock
		_stun = 0.12


## Hiệu ứng trúng đòn + đẩy lùi (không trừ máu). dir luôn là "ra xa đội" (+x).
func play_hit(knock: float = 560.0) -> void:
	if state == State.DIE:
		return
	_kill_tween()
	state = State.HIT
	_kb = maxf(_kb, knock)
	_stun = stun_time
	_body.scale = Vector2.ONE
	_mat.set_shader_parameter("flash", 1.0)
	_rig.position = Vector2.ZERO
	_rig.scale = Vector2(1.16, 0.84)
	_rig.rotation = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_method(_set_flash, 1.0, 0.0, 0.14)
	_tween.tween_property(_rig, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# ngả người ra sau (quay thuận chiều kim đồng hồ vì quái nhìn trái) rồi gượng dậy
	_tween.tween_property(_rig, "rotation", 0.20, 0.07).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_property(_rig, "rotation", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Chết: bị hất văng, xoay ngã, mờ dần. `defeated` ngay lúc này, `died` khi xong.
func play_die(knock: float = 700.0) -> void:
	if state == State.DIE:
		return
	_kill_tween()
	state = State.DIE
	_kb = knock * 1.15
	attack_enabled = false
	_body.scale = Vector2.ONE
	_body.rotation = 0.0
	_sprite.frame = 2                                    # khung đang bật nhảy
	_mat.set_shader_parameter("flash", 1.0)
	_bar.visible = false
	_tween = create_tween()
	_tween.tween_method(_set_flash, 1.0, 0.0, 0.18)
	_tween.set_parallel(true)
	_tween.tween_property(_rig, "scale", Vector2(1.22, 0.80), 0.10).set_ease(Tween.EASE_OUT)
	_tween.chain().set_parallel(true)
	_tween.tween_property(_rig, "scale", Vector2(0.9, 1.12), 0.18).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_rig, "position:y", -44.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_rig, "rotation", 1.1, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_rig, "position:y", 0.0, 0.26).set_delay(0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, 0.32).set_delay(0.38)
	_tween.chain().tween_callback(_finish_die)
	defeated.emit(Vector2.RIGHT)


func _lunge() -> void:
	_atk_cd = attack_interval * randf_range(0.85, 1.15)
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(_rig, "position:x", 12.0, 0.14).set_ease(Tween.EASE_OUT)                  # lấy đà ra sau
	_tween.tween_property(_rig, "position:x", -36.0, 0.07).set_ease(Tween.EASE_IN)                  # lao vào đội
	_tween.tween_callback(func() -> void: attacked.emit(attack_damage))
	_tween.tween_property(_rig, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tick_stun(delta: float) -> void:
	_cc = maxf(0.0, _cc - delta)
	if state == State.DIE:
		_cc = 0.0
	if _dizzy == null:
		return
	if _cc <= 0.0:
		_dizzy.visible = false
		return
	_dizzy_t += delta
	for i in _dizzy.get_child_count():
		var st: Node2D = _dizzy.get_child(i)
		var a := _dizzy_t * 6.0 + TAU * i / 3.0
		st.position = Vector2(cos(a) * 46.0, sin(a) * 13.0)
		st.scale = Vector2.ONE * (0.85 + 0.25 * sin(a))
		st.z_index = 1 if sin(a) > 0.0 else -1
		st.rotation = _dizzy_t * 3.0
	_dizzy.modulate.a = clampf(_cc / 0.18, 0.0, 1.0)


func _build_dizzy() -> void:
	_dizzy = Node2D.new()
	_dizzy.name = "Dizzy"
	_dizzy.position = Vector2(0, -display_height - 22.0)
	add_child(_dizzy)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 3:
		var st := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 10:
			var r := 15.0 if k % 2 == 0 else 6.5
			var ang := -PI * 0.5 + TAU * k / 10.0
			pts.append(Vector2(cos(ang), sin(ang)) * r)
		st.polygon = pts
		st.color = Color(1.0, 0.86, 0.28)
		st.material = mat
		_dizzy.add_child(st)


func _slide(delta: float) -> void:
	position.x += _kb * delta
	_kb = move_toward(_kb, 0.0, knock_friction * delta)


func _play_frames(delta: float, speed: float) -> void:
	_anim_t = fposmod(_anim_t + delta * RUN_FPS * speed, FRAMES)
	_sprite.frame = int(_anim_t)


func _finish_die() -> void:
	visible = false
	died.emit()


func _set_flash(v: float) -> void:
	_mat.set_shader_parameter("flash", v)


func _tween_running() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


static func _ellipse(rx: float, ry: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts
