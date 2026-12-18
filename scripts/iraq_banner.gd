class_name IraqBanner
extends Control
## علم العراق يرفرف مع «صنع في العراق» تحت اسم اللعبة.

const FLAG := preload("res://assets/iraq_flag.png")
const GOLD := Color(1.0, 0.84, 0.3)
const W := 300.0
const H := 46.0

var t := 0.0
var title: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(W, H)
	size = custom_minimum_size
	title = _text("صنع في العراق", 24, Color(1.0, 0.92, 0.6), 0, H)


func _text(s: String, fs: int, col: Color, y: float, h: float) -> Label:
	var l := Label.new()
	l.text = s
	l.position = Vector2(0, y)
	l.size = Vector2(W - 80.0, h)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.06))
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	return l


func _process(delta: float) -> void:
	if is_visible_in_tree():
		t += delta
		title.modulate = Color.WHITE.lerp(Color(1.3, 1.2, 0.95), 0.5 + 0.5 * sin(t * 2.5))
		queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, H - 2.0), Vector2(W, H - 2.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.7), 2.0)
	var fw := 60.0
	var fh := 36.0
	var x0 := W - fw - 6.0
	var y0 := 4.0
	draw_line(Vector2(x0 - 2.0, 2), Vector2(x0 - 2.0, H - 2.0), Color(0.8, 0.82, 0.85), 3.0)
	var n := 48
	var tw: float = FLAG.get_width() / float(n)
	for i in range(n):
		var k: float = float(i) / float(n)
		var ph: float = k * 7.0 - t * 5.0
		var dy: float = sin(ph) * 3.0 * k
		var sh: float = 1.0 + cos(ph) * 0.2 * k
		draw_texture_rect_region(FLAG, Rect2(x0 + k * fw, y0 + dy, fw / float(n) + 0.6, fh),
			Rect2(i * tw, 0, tw, FLAG.get_height()), Color(sh, sh, sh))
