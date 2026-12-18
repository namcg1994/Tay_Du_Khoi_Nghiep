extends RefCounted
## Ví Công đức (nâng cấp hero). Số thực để khớp công thức (quái rơi 3.5 Công đức...), hiển thị thì làm tròn xuống.
## Không bao giờ âm. spend() nguyên tử: đủ tiền thì trừ hết, không đủ thì không đổi gì.

signal changed(merit: float)

var merit := 0.0


func _init(start: float = 0.0) -> void:
	merit = maxf(0.0, start) if is_finite(start) else 0.0


func add(amount: float) -> void:
	if not is_finite(amount) or amount <= 0.0:
		return
	merit += amount
	changed.emit(merit)


func can_afford(amount: float) -> bool:
	return is_finite(amount) and amount >= 0.0 and amount <= merit + 1e-9


## Trừ amount nếu đủ. Trả true nếu đã trừ.
func spend(amount: float) -> bool:
	if not can_afford(amount):
		return false
	merit = maxf(0.0, merit - amount)
	changed.emit(merit)
	return true


func display() -> int:
	return int(floorf(merit + 1e-9))
