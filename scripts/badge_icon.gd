class_name BadgeIcon
extends Control
## ميدالية وسام مرسومة بالكود: أيقونة مميزة لكل وسام من العشرة. غير المكتسب رمادي بقفل صغير.

var id := "first"
var earned := false


func setup(badge_id: String, got: bool, sz := 60.0) -> BadgeIcon:
	id = badge_id
	earned = got
	custom_minimum_size = Vector2(sz, sz)
	size = Vector2(sz, sz)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.46
	var gold := Color(1.0, 0.84, 0.3)
	var main_c: Color = gold if earned else Color(0.42, 0.46, 0.54)
	var dark := Color(0.099, 0.110, 0.123) if earned else Color(0.117, 0.130, 0.146)
	draw_circle(c, r, main_c)
	draw_circle(c, r - 3.0, dark)
	draw_arc(c, r - 6.0, 0.0, TAU, 24, Color(main_c.r, main_c.g, main_c.b, 0.45), 1.5)
	var k: float = r * 0.5
	var ic: Color = Color(1, 1, 1) if earned else Color(0.62, 0.66, 0.74)
	match id:
		"first":
			_star(c, k, ic)
		"victor":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-k, -k), c + Vector2(k, -k), c + Vector2(k * 0.6, k * 0.2), c + Vector2(-k * 0.6, k * 0.2)]), ic)
			draw_rect(Rect2(c.x - k * 0.12, c.y + k * 0.2, k * 0.24, k * 0.6), ic)
			draw_rect(Rect2(c.x - k * 0.55, c.y + k * 0.8, k * 1.1, k * 0.22), ic)
		"hard":
			draw_line(c + Vector2(-k, k), c + Vector2(k, -k), ic, 3.0)
			draw_line(c + Vector2(k, k), c + Vector2(-k, -k), ic, 3.0)
			draw_line(c + Vector2(-k * 0.5, k * 0.3), c + Vector2(-k * 0.1, k * 0.7), ic, 3.0)
			draw_line(c + Vector2(k * 0.5, k * 0.3), c + Vector2(k * 0.1, k * 0.7), ic, 3.0)
		"blitz":
			draw_colored_polygon(PackedVector2Array([c + Vector2(k * 0.2, -k * 1.1), c + Vector2(-k * 0.7, k * 0.1), c + Vector2(-k * 0.05, k * 0.1), c + Vector2(-k * 0.3, k * 1.1), c + Vector2(k * 0.75, -k * 0.2), c + Vector2(k * 0.1, -k * 0.2)]), ic)
		"iron":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-k, -k), c + Vector2(k, -k), c + Vector2(k, k * 0.2), c + Vector2(0, k * 1.15), c + Vector2(-k, k * 0.2)]), ic)
			draw_line(c + Vector2(0, -k * 0.7), c + Vector2(0, k * 0.7), dark, 2.5)
		"air":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k * 1.15), c + Vector2(k * 0.18, -k * 0.2), c + Vector2(k * 1.1, k * 0.35), c + Vector2(k * 0.15, k * 0.25), c + Vector2(k * 0.4, k * 1.0), c + Vector2(0, k * 0.75), c + Vector2(-k * 0.4, k * 1.0), c + Vector2(-k * 0.15, k * 0.25), c + Vector2(-k * 1.1, k * 0.35), c + Vector2(-k * 0.18, -k * 0.2)]), ic)
		"guard":
			draw_rect(Rect2(c.x - k * 0.8, c.y - k * 0.2, k * 1.6, k * 1.2), ic)
			for i in range(3):
				draw_rect(Rect2(c.x - k * 0.8 + float(i) * k * 0.68, c.y - k * 0.8, k * 0.28, k * 0.6), ic)
			draw_rect(Rect2(c.x - k * 0.18, c.y + k * 0.35, k * 0.36, k * 0.65), dark)
		"destroyer":
			draw_arc(c, k * 0.85, 0.0, TAU, 20, ic, 2.5)
			draw_line(c + Vector2(-k * 1.15, 0), c + Vector2(k * 1.15, 0), ic, 2.5)
			draw_line(c + Vector2(0, -k * 1.15), c + Vector2(0, k * 1.15), ic, 2.5)
			draw_circle(c, 2.5, ic)
		"veteran":
			for i in range(3):
				var y: float = -k * 0.7 + float(i) * k * 0.65
				draw_polyline(PackedVector2Array([c + Vector2(-k * 0.9, y + k * 0.1), c + Vector2(0, y + k * 0.7), c + Vector2(k * 0.9, y + k * 0.1)]), ic, 3.5)
		"marathon":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.8, -k), c + Vector2(k * 0.8, -k), c + Vector2(0, 0)]), ic)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.8, k), c + Vector2(k * 0.8, k), c + Vector2(0, 0)]), ic)
			draw_line(c + Vector2(-k * 0.95, -k), c + Vector2(k * 0.95, -k), ic, 3.0)
			draw_line(c + Vector2(-k * 0.95, k), c + Vector2(k * 0.95, k), ic, 3.0)
	if not earned:
		var lc: Vector2 = c + Vector2(r * 0.62, r * 0.62)
		draw_circle(lc, 8.0, Color(0.072, 0.080, 0.090))
		draw_rect(Rect2(lc.x - 4.0, lc.y - 1.0, 8.0, 6.0), Color(1.0, 0.84, 0.3))
		draw_arc(lc + Vector2(0, -1.0), 3.0, PI, TAU, 8, Color(1.0, 0.84, 0.3), 1.6)


func _star(c: Vector2, k: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a: float = -PI / 2.0 + TAU * float(i) / 10.0
		var rr: float = k * 1.1 if i % 2 == 0 else k * 0.48
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
