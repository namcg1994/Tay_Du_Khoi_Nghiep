extends Node2D
## Lớp tài nguyên rơi từ quái: văng ra -> nảy trên mặt đường (trôi theo mặt đường) -> nằm chờ chút -> bay vào HUD/panel.
## Node2D đặt trên cùng khung chiến đấu, TOẠ ĐỘ MÀN HÌNH (không bị cắt bởi khung chiến đấu để bay lên HUD được).
## Sprite lấy từ pool cố định (MAX_DROPS), không new/free lúc chạy. Hết pool thì nhặt luôn (không mất tài nguyên).
##
## Dùng:  layer.targets = {"gold": Callable -> Vector2, "merit": ..., "banhbao": ...}   # đích bay (toạ độ layer)
##        layer.spawn(pos_chân_quái, [{"kind": "gold", "amount": 120}, ...])
##        layer.loot_collected.connect(func(kind, amount): ...)

signal loot_collected(kind: String, amount: int)

const UIKit := preload("res://assets/ui/main/ui_kit.gd")

const ICONS := {"gold": "UI_Icon_Gold_v01", "merit": "UI_Icon_Merit_v01", "banhbao": "UI_Icon_Banhbao_v01"}
const ICON_PX := {"gold": 50.0, "merit": 56.0, "banhbao": 66.0}
const MAX_DROPS := 40
const GRAVITY := 2300.0
const BOUNCE := 0.42
const REST_TIME := Vector2(0.32, 0.60)      # nằm chờ bao lâu (ngẫu nhiên trong khoảng)
const FLY_TIME := 0.55

## px/s mặt đường trôi về trái (vật nằm trên đất bị cuốn theo). main_screen cập nhật theo run_speed.
var ground_speed := 0.0
var targets := {}

enum Phase { FREE, BURST, REST, FLY }

class Drop:
	var spr: Sprite2D
	var kind := ""
	var amount := 0
	var phase := Phase.FREE
	var vel := Vector2.ZERO
	var ground_y := 0.0
	var t := 0.0
	var rest := 0.0
	var from := Vector2.ZERO
	var spin := 0.0
	var base_scale := 1.0

var _drops: Array[Drop] = []


func _ready() -> void:
	for i in MAX_DROPS:
		var d := Drop.new()
		d.spr = Sprite2D.new()
		d.spr.visible = false
		d.spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(d.spr)
		_drops.append(d)


## pos: điểm chân quái chết (toạ độ layer). drops: [{kind, amount}], mỗi phần tử = 1 vật phẩm văng ra.
func spawn(pos: Vector2, drops: Array) -> void:
	for info in drops:
		var d := _free_drop()
		var kind: String = info.kind
		if d == null:
			loot_collected.emit(kind, info.amount)
			continue
		var tex := UIKit.tex(ICONS[kind])
		d.kind = kind
		d.amount = info.amount
		d.spr.texture = tex
		d.base_scale = ICON_PX[kind] / float(tex.get_width())
		d.spr.scale = Vector2.ONE * d.base_scale * 0.4
		d.spr.position = pos + Vector2(randf_range(-10.0, 10.0), -62.0)
		d.spr.modulate = Color.WHITE
		d.spr.rotation = 0.0
		d.spr.visible = true
		d.vel = Vector2(randf_range(-230.0, 190.0), -randf_range(520.0, 760.0))
		d.ground_y = pos.y + randf_range(-4.0, 26.0)
		d.rest = randf_range(REST_TIME.x, REST_TIME.y)
		d.spin = randf_range(-5.0, 5.0)
		d.t = 0.0
		d.phase = Phase.BURST


func active_count() -> int:
	var n := 0
	for d in _drops:
		if d.phase != Phase.FREE:
			n += 1
	return n


func _process(delta: float) -> void:
	for d in _drops:
		match d.phase:
			Phase.BURST:
				_burst(d, delta)
			Phase.REST:
				_rest(d, delta)
			Phase.FLY:
				_fly(d, delta)


func _burst(d: Drop, delta: float) -> void:
	d.vel.y += GRAVITY * delta
	d.spr.position += d.vel * delta
	d.spr.rotation += d.spin * delta
	d.spr.scale = d.spr.scale.move_toward(Vector2.ONE * d.base_scale, 6.0 * delta)
	if d.vel.y > 0.0 and d.spr.position.y >= d.ground_y:
		d.spr.position.y = d.ground_y
		if d.vel.y < 260.0:
			d.phase = Phase.REST
			d.t = 0.0
			d.spr.rotation = 0.0
			d.spr.scale = Vector2.ONE * d.base_scale
		else:
			d.vel.y = -d.vel.y * BOUNCE
			d.vel.x *= 0.6
			d.spin *= 0.5


func _rest(d: Drop, delta: float) -> void:
	d.t += delta
	d.spr.position.x -= ground_speed * delta                    # nằm trên mặt đường => bị cuốn lùi theo
	var k := d.t * 9.0
	d.spr.scale = Vector2.ONE * d.base_scale * (1.0 + 0.06 * sin(k))   # lấp lánh nhịp nhẹ
	if d.t >= d.rest:
		d.phase = Phase.FLY
		d.t = 0.0
		d.from = d.spr.position


func _fly(d: Drop, delta: float) -> void:
	d.t += delta
	var p := clampf(d.t / FLY_TIME, 0.0, 1.0)
	var target := _target_of(d.kind, d.from)
	var pos := d.from.lerp(target, p * p)                         # ease-in: chậm lúc đầu, lao nhanh về cuối
	pos.y -= sin(p * PI) * 90.0                                   # vòng cung nhô lên rồi lao vào HUD
	d.spr.position = pos
	d.spr.scale = Vector2.ONE * d.base_scale * lerpf(1.1, 0.7, p)
	if p >= 1.0:
		d.phase = Phase.FREE
		d.spr.visible = false
		loot_collected.emit(d.kind, d.amount)


func _target_of(kind: String, fallback: Vector2) -> Vector2:
	var c: Variant = targets.get(kind)
	if c is Callable and (c as Callable).is_valid():
		return (c as Callable).call()
	return fallback + Vector2(0, -600)


func _free_drop() -> Drop:
	for d in _drops:
		if d.phase == Phase.FREE:
			return d
	return null
