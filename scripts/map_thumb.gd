class_name MapThumb
extends Control
## صورة مصغرة مرسومة بالكود لكل خريطة (ألوانها الحقيقية)، مع قفل وشرط المستوى للخرائط المقفلة.
## تُضغط لعرض تعريف الخريطة حتى لو كانت مقفلة.

signal picked(key: String)

var key := "desert"
var selected := false
var locked := false
var lock_lbl: Label


func setup(k: String, sz: Vector2) -> MapThumb:
	key = k
	custom_minimum_size = sz
	size = sz
	mouse_filter = Control.MOUSE_FILTER_STOP
	var need: int = int(Data.MAPS[k]["level"])
	lock_lbl = Label.new()
	lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_lbl.text = "المستوى %d" % need
	lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_lbl.position = Vector2(0, sz.y - 28.0)
	lock_lbl.size = Vector2(sz.x, 24)
	lock_lbl.add_theme_font_size_override("font_size", 17)
	lock_lbl.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	lock_lbl.add_theme_constant_override("outline_size", 6)
	lock_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	add_child(lock_lbl)
	refresh()
	return self


func refresh() -> void:
	Profile.load_profile()
	locked = not Profile.map_unlocked(key)
	if lock_lbl != null:
		lock_lbl.visible = locked
	queue_redraw()


func set_selected(b: bool) -> void:
	selected = b
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			picked.emit(key)


func _draw() -> void:
	var m: Dictionary = Data.MAPS[key]
	var w: float = size.x
	var h: float = size.y
	var gc: Color = m["ground"]
	var ac: Color = m["alt"]
	var wc: Color = (m["water"] as Array)[1]
	draw_rect(Rect2(0, 0, w, h), gc)
	# بقع الأرض الثانية
	draw_circle(Vector2(w * 0.2, h * 0.3), h * 0.22, Color(ac.r, ac.g, ac.b, 0.7))
	draw_circle(Vector2(w * 0.78, h * 0.72), h * 0.26, Color(ac.r, ac.g, ac.b, 0.7))
	if key == "canyon":
		for i in range(4):
			draw_rect(Rect2(0, h * (0.15 + 0.22 * float(i)), w, h * 0.07), Color(ac.r, ac.g, ac.b, 0.55))
	if key == "city":
		for i in range(1, 6):
			draw_line(Vector2(w * float(i) / 6.0, 0), Vector2(w * float(i) / 6.0, h), Color(0, 0, 0, 0.22), 1.0)
		for j in range(1, 4):
			draw_line(Vector2(0, h * float(j) / 4.0), Vector2(w, h * float(j) / 4.0), Color(0, 0, 0, 0.22), 1.0)
	# بحيرة وجسر
	draw_colored_polygon(_ellipse(Vector2(w * 0.55, h * 0.5), w * 0.24, h * 0.2), wc)
	draw_rect(Rect2(w * 0.55 - 5.0, h * 0.28, 10.0, h * 0.44), Color(0.5, 0.33, 0.18))
	if bool(m["ice"]):
		draw_colored_polygon(_ellipse(Vector2(w * 0.55, h * 0.5), w * 0.24, h * 0.2), Color(0.85, 0.94, 1.0, 0.55))
	if bool(m["trees"]):
		for p in [Vector2(0.15, 0.7), Vector2(0.27, 0.82), Vector2(0.86, 0.25), Vector2(0.75, 0.15)]:
			var q: Vector2 = Vector2(p.x * w, p.y * h)
			draw_rect(Rect2(q.x - 1.5, q.y, 3, 8), Color(0.4, 0.27, 0.15))
			draw_circle(q + Vector2(0, -2), 7.0, Color(0.2, 0.55, 0.22))
	if bool(m["snow"]):
		for i in range(18):
			draw_circle(Vector2(fposmod(float(i) * 37.0, w), fposmod(float(i) * 23.0, h)), 1.8, Color(1, 1, 1, 0.9))
	if key == "marsh":
		for i in range(10):
			var x: float = fposmod(float(i) * 41.0, w)
			var y: float = h * 0.6 + fposmod(float(i) * 13.0, h * 0.35)
			draw_line(Vector2(x, y), Vector2(x + 2.0, y - 9.0), Color(0.55, 0.7, 0.3), 2.0)
	if locked:
		draw_rect(Rect2(0, 0, w, h), Color(0.030, 0.033, 0.037, 0.66))
		var c := Vector2(w * 0.5, h * 0.4)
		draw_rect(Rect2(c.x - 11.0, c.y - 2.0, 22.0, 17.0), Color(1.0, 0.84, 0.3))
		draw_arc(c + Vector2(0, -2.0), 8.0, PI, TAU, 12, Color(1.0, 0.84, 0.3), 3.0)
		draw_circle(c + Vector2(0, 6.0), 2.5, Color(0.105, 0.117, 0.131))
	var bc := Color(1.0, 0.84, 0.3) if selected else Color(0.4, 0.55, 0.8)
	draw_rect(Rect2(1, 1, w - 2.0, h - 2.0), bc, false, 4.0 if selected else 2.0)


func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(20):
		var a: float = TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
