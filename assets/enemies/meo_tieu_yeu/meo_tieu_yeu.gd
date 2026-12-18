extends "res://assets/enemies/chuot_tieu_yeu/chuot_tieu_yeu.gd"
## Quái thường "Mèo Tiểu Yêu" (mèo nhân viên văn phòng kiệt sức: kính phi công tím, băng đô đỏ, thẻ nhân viên, móc cá).
##
## Dùng NGUYÊN logic của Chuột Tiểu Yêu (RUN/FIGHT/HIT/DIE, đẩy lùi, choáng, thanh máu, pool) - chỉ khác sprite:
## dải 8 khung chạy `CHAR_MeoTieuYeu_Run_v01.png` (nhìn PHẢI, chân ở đáy-giữa khung, y như Chuột) nên scene khác nhau ở
## texture + cỡ. Chỗ nào muốn Mèo hành xử riêng (đòn đánh, hit_radius...) thì ghi đè ở đây.
##
## Khung 3 (index 2) là pha nhấc chân cao: dùng làm pose lúc bị hạ gục (play_die đặt frame = 2).


func _init() -> void:
	display_height = 196.0
	hit_radius = 58.0
