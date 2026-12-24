class_name Dado6
extends Control
## Una faccia di dado a sei, disegnata.

var n := 1
var sfondo := Color(0.95, 0.92, 0.84)
var punti := Color(0.1, 0.08, 0.08)
var acceso := false
var spento := false


static func nuovo(v: int, lato: float, l := "", colpo := false) -> Dado6:
	var d := Dado6.new()
	d.n = v
	d.custom_minimum_size = Vector2(lato, lato)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if l == "pl":
		d.sfondo = Color(0.12, 0.34, 0.72)
		d.punti = Color(1, 0.9, 0.5)
	elif l == "om":
		d.sfondo = Color(0.62, 0.07, 0.05)
		d.punti = Color(1, 0.88, 0.7)
	d.acceso = colpo
	d.spento = not colpo
	return d


func _draw() -> void:
	var s := size.x
	var sb := StyleBoxFlat.new()
	sb.bg_color = sfondo if not spento else sfondo.lerp(Color(0.5, 0.48, 0.45), 0.45)
	sb.set_corner_radius_all(int(s * 0.18))
	sb.border_color = Color(1, 0.85, 0.3) if acceso else Color(0, 0, 0, 0.35)
	sb.set_border_width_all(int(maxf(2, s * (0.09 if acceso else 0.05))))
	draw_style_box(sb, Rect2(Vector2.ZERO, Vector2(s, s)))
	var p: Array = {1: [[1, 1]], 2: [[0, 0], [2, 2]], 3: [[0, 0], [1, 1], [2, 2]], 4: [[0, 0], [2, 0], [0, 2], [2, 2]],
		5: [[0, 0], [2, 0], [1, 1], [0, 2], [2, 2]], 6: [[0, 0], [2, 0], [0, 1], [2, 1], [0, 2], [2, 2]]}.get(n, [])
	for q in p:
		draw_circle(Vector2(0.27 + 0.23 * q[0], 0.27 + 0.23 * q[1]) * s, s * 0.09, punti)
