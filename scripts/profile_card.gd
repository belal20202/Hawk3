class_name ProfileCard
extends Control
## بطاقة اللاعب: شعار المستوى (يزداد تفصيلاً مع الارتقاء: أجنحة من 10، إكليل من 15، تاج من 20، وأشعة متحركة عند 25)،
## اسم اللاعب بلون مستواه، الرتبة، وشريط الخبرة. تُضغط لفتح صفحة الملف الشخصي.

signal pressed

const W := 252.0
const H := 96.0

var t := 0.0
var lvl := 1
var frac := 0.0
var name_lbl: Label
var rank_lbl: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(W, H)
	size = custom_minimum_size
	name_lbl = Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.position = Vector2(8, 8)
	name_lbl.size = Vector2(W - 100.0, 32)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_lbl.clip_text = true
	name_lbl.add_theme_font_size_override("font_size", 23)
	name_lbl.add_theme_constant_override("outline_size", 7)
	name_lbl.add_theme_color_override("font_outline_color", Color(0.057, 0.063, 0.071, 1.0))
	add_child(name_lbl)
	rank_lbl = Label.new()
	rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_lbl.position = Vector2(8, 40)
	rank_lbl.size = Vector2(W - 100.0, 24)
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rank_lbl.clip_text = true
	rank_lbl.add_theme_font_size_override("font_size", 17)
	rank_lbl.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	rank_lbl.add_theme_constant_override("outline_size", 5)
	rank_lbl.add_theme_color_override("font_outline_color", Color(0.057, 0.063, 0.071, 1.0))
	add_child(rank_lbl)
	refresh()


func refresh() -> void:
	Profile.load_profile()
	lvl = Profile.level()
	var pr: Array = Profile.progress()
	frac = clampf(float(pr[0]) / float(maxi(1, int(pr[1]))), 0.0, 1.0)
	if name_lbl != null:
		name_lbl.text = Profile.player_name
		rank_lbl.text = "المستوى %d  ·  %s" % [lvl, Profile.level_name(lvl)]
		_tint()
	queue_redraw()


func _tint() -> void:
	var c: Color = _col()
	name_lbl.add_theme_color_override("font_color", c)


func _col() -> Color:
	if lvl >= Profile.MAX_LEVEL:
		return Color.from_hsv(fposmod(t * 0.12, 1.0), 0.45, 1.0)
	return Profile.level_color(lvl)


func _process(delta: float) -> void:
	if lvl >= Profile.MAX_LEVEL and is_visible_in_tree():
		t += delta
		_tint()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var col: Color = _col()
	var bw: float = 2.0 + float(lvl) / 8.0
	# اللوحة
	draw_rect(Rect2(1, 1, w - 2.0, h - 2.0), Color(0.069, 0.077, 0.086, 0.86))
	draw_rect(Rect2(1, 1, w - 2.0, h - 2.0), col, false, bw)
	draw_rect(Rect2(1, h - 12.0, w - 2.0, 11.0), Color(col.r, col.g, col.b, 0.1))
	# شريط الخبرة
	var bx := 10.0
	var bwid: float = w - 104.0
	draw_rect(Rect2(bx, h - 20.0, bwid, 8.0), Color(0.0, 0.0, 0.0, 0.55))
	draw_rect(Rect2(bx, h - 20.0, bwid * frac, 8.0), col)
	draw_rect(Rect2(bx, h - 20.0, bwid, 8.0), Color(1, 1, 1, 0.25), false, 1.0)
	_emblem(Vector2(w - 48.0, h * 0.5))


# شعار المستوى. يُستعمل أيضاً في صفحة الملف الشخصي بحجم أكبر عبر scale_k
func _emblem(c: Vector2, scale_k := 1.0) -> void:
	var col: Color = _col()
	var r: float = 28.0 * scale_k
	if lvl >= Profile.MAX_LEVEL:
		for i in range(12):
			var a: float = TAU * float(i) / 12.0 + t * 0.5
			var d := Vector2(cos(a), sin(a))
			var rc := Color.from_hsv(fposmod(float(i) / 12.0 + t * 0.2, 1.0), 0.6, 1.0)
			draw_line(c + d * (r + 5.0 * scale_k), c + d * (r + (13.0 + 3.0 * sin(t * 3.0 + float(i))) * scale_k), rc, 3.0 * scale_k)
	if lvl >= 10:
		for s in [-1.0, 1.0]:
			var wing := PackedVector2Array([
				c + Vector2(s * r * 0.8, -4.0 * scale_k), c + Vector2(s * (r + 17.0 * scale_k), -15.0 * scale_k),
				c + Vector2(s * (r + 12.0 * scale_k), -1.0 * scale_k), c + Vector2(s * (r + 17.0 * scale_k), 10.0 * scale_k),
				c + Vector2(s * r * 0.8, 8.0 * scale_k)])
			draw_colored_polygon(wing, Color(col.r, col.g, col.b, 0.85))
	if lvl >= 15:
		draw_arc(c, r + 5.0 * scale_k, PI * 0.62, PI * 1.38, 12, Color(0.5, 0.9, 0.5), 3.0 * scale_k)
		draw_arc(c, r + 5.0 * scale_k, -PI * 0.38, PI * 0.38, 12, Color(0.5, 0.9, 0.5), 3.0 * scale_k)
	var hex := PackedVector2Array()
	for i in range(6):
		var a2: float = -PI / 2.0 + TAU * float(i) / 6.0
		hex.append(c + Vector2(cos(a2), sin(a2)) * r)
	draw_colored_polygon(hex, Color(0.087, 0.097, 0.108))
	var closed := hex.duplicate()
	closed.append(hex[0])
	draw_polyline(closed, col, 3.0 * scale_k)
	draw_arc(c, r - 7.0 * scale_k, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.5), 2.0)
	draw_arc(c, r + 2.0 * scale_k, -PI / 2.0, -PI / 2.0 + TAU * frac, 32, Color(1, 1, 1, 0.9), 2.0 * scale_k)
	if lvl >= 20:
		var cr := PackedVector2Array([
			c + Vector2(-11.0, -r + 2.0) * scale_k, c + Vector2(-13.0, -r - 9.0) * scale_k, c + Vector2(-6.0, -r - 3.0) * scale_k,
			c + Vector2(0.0, -r - 12.0) * scale_k, c + Vector2(6.0, -r - 3.0) * scale_k, c + Vector2(13.0, -r - 9.0) * scale_k,
			c + Vector2(11.0, -r + 2.0) * scale_k])
		draw_colored_polygon(cr, Color(1.0, 0.84, 0.3))
	var fnt: Font = ThemeDB.fallback_font
	draw_string(fnt, c + Vector2(-r, 9.0 * scale_k), str(lvl), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(26.0 * scale_k), Color(1, 1, 1))
