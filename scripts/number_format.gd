class_name NumberFormat
extends RefCounted
## Formato abreviado para números grandes: 999, 1.50K, 23.4M, 512B... y después aa, ab...

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]


## Formatea una cantidad (por debajo de 1000 se muestra sin decimales).
static func format(value: float) -> String:
	return _format(value, false)


## Formatea una tasa por segundo (por debajo de 100 se muestra con un decimal).
static func format_rate(value: float) -> String:
	return _format(value, true)


static func _format(value: float, show_small_decimals: bool) -> String:
	if is_nan(value):
		return "0"
	if is_inf(value):
		return "∞" if value > 0.0 else "-∞"
	var sign_text := "-" if value < 0.0 else ""
	var v := absf(value)

	if v < 1000.0:
		if show_small_decimals and v < 100.0 and absf(v - roundf(v)) >= 0.005:
			var decimals := "%.2f" % v if v < 10.0 else "%.1f" % v
			return sign_text + decimals.rstrip("0").rstrip(".")
		return sign_text + str(int(floorf(v + 0.0001)))

	var tier := 0
	while v >= 1000.0:
		v /= 1000.0
		tier += 1
	# Evita mostrar "1000K" por redondeo.
	if v >= 999.995:
		v /= 1000.0
		tier += 1

	var mantissa: String
	if v < 10.0:
		mantissa = "%.2f" % v
	elif v < 100.0:
		mantissa = "%.1f" % v
	else:
		mantissa = str(int(floorf(v)))
	return sign_text + mantissa + suffix_for_tier(tier)


static func suffix_for_tier(tier: int) -> String:
	if tier < SUFFIXES.size():
		return SUFFIXES[tier]
	var index := tier - SUFFIXES.size()
	var first := index / 26
	var second := index % 26
	return String.chr(97 + first) + String.chr(97 + second)


## Formatea una duración en segundos como "2 h 5 min", "3 min 20 s" o "45 s".
static func format_duration(seconds: float) -> String:
	var total := int(seconds)
	var hours := total / 3600
	var minutes := (total % 3600) / 60
	var secs := total % 60
	if hours > 0:
		return "%d h %d min" % [hours, minutes]
	if minutes > 0:
		return "%d min %d s" % [minutes, secs]
	return "%d s" % secs
