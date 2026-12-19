extends Node2D
## "Phân thân sau va chạm" của skill Deadline Sprint Clones (Tôn Ngộ Không), bản Target.
##
## Luật (theo đặc tả):
##   - 12.5 fps, 80 ms/khung, chạy một lần. Khung Target 320x320, điểm trúng (214, 160) tính từ góc trên-trái.
##   - Sau va chạm đầu tiên 0.24 giây, phát MỘT bản Target ngay tại chỗ mỗi địch còn sống.
##   - Khung 08 của Target là lúc đánh trúng: gây sát thương lên đúng địch đó.
##   - Mỗi địch chỉ nhận sát thương MỘT lần trong lượt skill (kể cả địch đã ăn va chạm đầu).
## Sát thương dùng BattleField.clone_strike(vị trí địch) nên cùng công thức với nhát chém phân thân cũ.
##
## Khung Target: 14 khung gốc (00-13), khung 08 trúng.
## Dùng (main_screen.gd):
##   wave.begin(field)                 # đầu mỗi lượt skill
##   wave.first_impact(pos)            # lúc va chạm đầu (clone_hit đầu của Deadline Sprint)
## Node này phải nằm cùng hệ toạ độ với BattleField / Hero (con của MainUI).

signal target_hit(enemy: Node2D)
signal finished

const FRAMES := preload("res://assets/fx/ngo_khong/clone_after_hit/FX_NgoKhong_CloneAfterHit_Target_v01.tres")
const ANIM := &"target"
const HIT_POINT := Vector2(214, 160)   # điểm trúng trong khung 320x320
const HIT_FRAME := 8
const START_DELAY := 0.24              # giây sau va chạm đầu
const SCALE := 1.3                      # phân thân trên màn cao ~145 px
## Quái đứng sát nhau (hàng đợi ~60-80 px) làm phân thân chồng lên nhau. Để từng phân thân tách rõ:
##   - mỗi phân thân cách phân thân trước ít nhất MIN_GAP px; gần hơn thì đẩy lên/xuống luân phiên (LIFT px),
##   - phân thân sau xuất hiện trễ STAGGER giây so với phân thân trước (không cùng khung một lúc),
##   - phân thân ở gần (thấp hơn trên màn) vẽ đè lên phân thân ở xa.
const MIN_GAP := 150.0
const LIFT := 92.0
const STAGGER := 0.07
## Điểm trúng đặt ở thân quái: chân quái + lệch này (giống tia lửa của BattleField.hit_enemy).
const ENEMY_HIT_OFFSET := Vector2(-34, -112)
const MAX_TARGETS := 12

var _field: Node
var _hit: Dictionary = {}               # enemy -> true: đã nhận sát thương lượt này
var _pool: Array[AnimatedSprite2D] = []
var _busy := 0
var _round := 0


func _ready() -> void:
	for i in 5:
		_pool.append(_make())


## Bắt đầu lượt skill mới: xoá danh sách địch đã trúng.
func begin(field: Node) -> void:
	_field = field
	_hit.clear()
	_round += 1


## Va chạm đầu tại pos (toạ độ main_ui): đánh địch sống gần nhất (trong tầm phân thân), rồi 0.24 giây sau phát Target.
func first_impact(pos: Vector2) -> void:
	if _field == null:
		return
	var e := _nearest(pos)
	if e != null:
		_damage(e)
	var r := _round
	get_tree().create_timer(START_DELAY, false).timeout.connect(func() -> void:
		if r == _round:
			_spawn_all())


func is_playing() -> bool:
	return _busy > 0


func _alive() -> Array:
	var out: Array = []
	if _field == null:
		return out
	var list = _field.get("_alive")
	if list is Array:
		for e in list:
			if is_instance_valid(e) and e.is_alive():
				out.append(e)
	return out


func _nearest(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := 260.0       # BattleField.CLONE_REACH
	for e in _alive():
		var d := absf(e.position.x - pos.x) + absf(e.position.y - pos.y) * 0.5
		if d < best_d:
			best_d = d
			best = e
	return best


func _damage(e: Node2D) -> void:
	if _hit.has(e) or not is_instance_valid(e) or not e.is_alive():
		return
	_hit[e] = true
	_field.clone_strike(e.position)
	target_hit.emit(e)


func _spawn_all() -> void:
	var list := _alive()
	list.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x < b.position.x)
	var placed: Array[Vector2] = []
	var r := _round
	for i in mini(list.size(), MAX_TARGETS):
		var e: Node2D = list[i]
		var lift := 0.0
		var k := 0
		while _crowded(e.position + Vector2(0, lift), placed) and k < 2:
			k += 1
			lift = -LIFT if k == 1 else LIFT * 0.85     # hàng trên, rồi hàng dưới
		placed.append(e.position + Vector2(0, lift))
		if i == 0:
			_spawn(e, lift)
		else:
			get_tree().create_timer(STAGGER * i, false).timeout.connect(func() -> void:
				if r == _round and is_instance_valid(e) and e.is_alive():
					_spawn(e, lift))


## Phân thân ở gần (y lớn) vẽ sau => nằm trên.
func _sort_draw_order() -> void:
	var vis := get_children().filter(func(c: Node) -> bool: return c is AnimatedSprite2D and c.visible)
	vis.sort_custom(func(a: Node, b: Node) -> bool: return float(a.get_meta("y", 0.0)) < float(b.get_meta("y", 0.0)))
	for c in vis:
		move_child(c, -1)


func _crowded(p: Vector2, placed: Array[Vector2]) -> bool:
	for q in placed:
		if absf(q.x - p.x) < MIN_GAP and absf(q.y - p.y) < LIFT * 0.7:
			return true
	return false


func _spawn(e: Node2D, lift: float = 0.0) -> void:
	var s: AnimatedSprite2D = _pool.pop_back() if not _pool.is_empty() else _make()
	var hit_at: Vector2 = e.position + ENEMY_HIT_OFFSET + Vector2(0, lift)
	s.position = to_local((_field as Node2D).to_global(hit_at)) - HIT_POINT * SCALE
	s.set_meta("y", e.position.y + lift)
	_sort_draw_order()
	s.set_meta("enemy", e)
	s.set_meta("round", _round)
	s.visible = true
	s.frame = 0
	s.play(ANIM)
	_busy += 1


func _on_frame(s: AnimatedSprite2D) -> void:
	if s.frame == HIT_FRAME and int(s.get_meta("round", -1)) == _round:
		var e = s.get_meta("enemy", null)
		if e != null and is_instance_valid(e):
			_damage(e)


func _on_done(s: AnimatedSprite2D) -> void:
	s.visible = false
	s.set_meta("enemy", null)
	_pool.append(s)
	_busy -= 1
	if _busy == 0:
		finished.emit()


func _make() -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = FRAMES
	s.animation = ANIM
	s.centered = false
	s.scale = Vector2(SCALE, SCALE)
	s.visible = false
	s.frame_changed.connect(_on_frame.bind(s))
	s.animation_finished.connect(_on_done.bind(s))
	add_child(s)
	return s
