extends CanvasLayer
## Comic Ultimate dùng chung cho 5 nhân vật: cutin dọc 540x960 phủ màn hình, kèm màn tối và mốc SFX.
##
## Dòng thời gian (giây, tính từ play()):
##   0.00  màn tối dần trong START_DELAY
##   START_DELAY (0.24)  cutin chạy (SpriteFrames anim "cutin"; thời lượng từng khung đọc từ .tres)
##   hết cutin -> phát cutin_finished, màn tối tan; skill trong trận bắt đầu (do main_screen nối tiếp).
## Phát sfx_cue(id) theo bảng SFX_CUES + mốc riêng; mốc nào có âm thanh trong tham số sounds thì tự phát luôn
## (AudioStreamPlayer, bus SFX_BUS; chồng tiếng nhau được nhờ pool).
##
## Dùng: var u = ComicUltimate.new(); add_child(u); u.cutin_finished.connect(...); u.play(frames, extra_cues)

signal sfx_cue(id: String)
signal cutin_started
signal cutin_finished

const START_DELAY := 0.24
const DIM_ALPHA := 0.55
const LAYER := 60
## Mốc SFX chung của cutin (giây từ play()); nhân vật thêm mốc riêng qua tham số extra_cues của play().
const SFX_CUES := {"ult_start": 0.0, "cutin_in": 0.24}
const SFX_BUS := &"Master"
const SFX_VOLUME_DB := -3.0

var _players: Array[AudioStreamPlayer] = []

var _dim: ColorRect
var _sprite: AnimatedSprite2D
var _playing := false
var _run := 0


func _ready() -> void:
	layer = LAYER
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_sprite = AnimatedSprite2D.new()
	_sprite.visible = false
	add_child(_sprite)


func is_playing() -> bool:
	return _playing


## frames: SpriteFrames có anim "cutin". extra_cues: {id: giây từ play()} cho SFX riêng của nhân vật.
## sounds: {id: AudioStream} — âm thanh phát đúng lúc mốc id.
func play(frames: SpriteFrames, extra_cues: Dictionary = {}, sounds: Dictionary = {}) -> void:
	_run += 1
	var run := _run
	_playing = true
	_sprite.sprite_frames = frames
	_sprite.animation = &"cutin"
	_sprite.frame = 0
	_fit()
	var cues := SFX_CUES.duplicate()
	cues.merge(extra_cues, true)
	for id in cues:
		var t: float = cues[id]
		var snd: AudioStream = sounds.get(id, null)
		if t <= 0.0:
			_cue(id, snd)
		else:
			get_tree().create_timer(t).timeout.connect(func() -> void:
				if run == _run:
					_cue(id, snd))
	var tw := create_tween()
	tw.tween_property(_dim, "color:a", DIM_ALPHA, START_DELAY)
	tw.tween_callback(func() -> void:
		if run != _run:
			return
		_sprite.visible = true
		_sprite.play(&"cutin")
		cutin_started.emit())
	# kết thúc theo đồng hồ (START_DELAY + tổng thời lượng khung), không đợi animation_finished
	# (tín hiệu đó đến sớm hơn khung cuối) để các mốc sau (1.44 / 1.84 / 2.08 / 2.72 s) đúng giờ.
	get_tree().create_timer(START_DELAY + cutin_length(frames)).timeout.connect(func() -> void:
		if run == _run:
			_on_cutin_done())


func _cue(id: String, snd: AudioStream) -> void:
	sfx_cue.emit(id)
	if snd == null:
		return
	var p: AudioStreamPlayer = null
	for q in _players:
		if not q.playing:
			p = q
			break
	if p == null:
		p = AudioStreamPlayer.new()
		p.bus = SFX_BUS
		p.volume_db = SFX_VOLUME_DB
		add_child(p)
		_players.append(p)
	p.stream = snd
	p.play()


## Tổng thời gian cutin (giây, không tính START_DELAY).
static func cutin_length(frames: SpriteFrames) -> float:
	var t := 0.0
	for i in frames.get_frame_count(&"cutin"):
		t += frames.get_frame_duration(&"cutin", i)
	return t / frames.get_animation_speed(&"cutin")


## Phủ kín màn (cover), căn giữa.
func _fit() -> void:
	var vs := get_viewport().get_visible_rect().size
	var fs := Vector2(540, 960)   # cỡ khung cutin (Ngộ Không 540x960, Đường Tăng 450x800...)
	var sf := _sprite.sprite_frames
	if sf != null and sf.get_frame_count(&"cutin") > 0:
		fs = sf.get_frame_texture(&"cutin", 0).get_size()
	var k := maxf(vs.x / fs.x, vs.y / fs.y)
	_sprite.scale = Vector2(k, k)
	_sprite.centered = true
	_sprite.position = vs * 0.5


func _on_cutin_done() -> void:
	_sprite.visible = false
	_playing = false
	cutin_finished.emit()
	var tw := create_tween()
	tw.tween_property(_dim, "color:a", 0.0, 0.18)
