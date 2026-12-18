extends RefCounted
## Định dạng số hiển thị trên UI: 1234 -> "1.2K", 3_400_000 -> "3.4M". Dùng qua preload (không class_name).


static func compact(n: float) -> String:
	var v := absf(n)
	var sign := "-" if n < 0.0 else ""
	if v < 1000.0:
		return "%s%d" % [sign, int(v)]
	var units := ["K", "M", "B", "T"]
	var i := -1
	while v >= 1000.0 and i < units.size() - 1:
		v /= 1000.0
		i += 1
	# 2 chữ số có nghĩa: 12.5K, 125K, 1.25M -> "1.2M"
	var s := ("%.0f" % v) if v >= 100.0 else (("%.1f" % v).trim_suffix(".0"))
	return "%s%s%s" % [sign, s, units[i]]


static func fraction(cur: int, maximum: int) -> String:
	return "%d/%d" % [cur, maximum]
