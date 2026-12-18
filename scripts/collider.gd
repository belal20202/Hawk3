class_name Collider
extends Node
## تصادم صلب: يعمل كل إطار بعد حركة كل الوحدات، فلا تُرسم وحدتان متداخلتين.
## الآلية شكلها «كبسولة» بطول وعرض مجسّمها الحقيقي، والجندي والطائرة دائرة.

const CELL_W := 12.0
var g: Main


func _ready() -> void:
	process_priority = 100


func _process(_delta: float) -> void:
	if g == null or not g.running:
		return
	var grid := {}
	for u in g.units:
		if u.dead:
			continue
		var k := Vector3i(int(u.position.x / CELL_W), int(u.position.z / CELL_W), 1 if u.is_air else 0)
		if not grid.has(k):
			grid[k] = []
		grid[k].append(u)
	var nbr := [Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(-1, 1, 0)]
	var iters: int = 3 if g.units.size() < 120 else 2
	for it in iters:
		for k in grid:
			var arr: Array = grid[k]
			for i in arr.size():
				for j in range(i + 1, arr.size()):
					_solve(arr[i], arr[j], it == 0)
			for o in nbr:
				if grid.has(k + o):
					for a in arr:
						for b in grid[k + o]:
							_solve(a, b, it == 0)


func _solve(a: Unit, b: Unit, steer: bool) -> void:
	var pa := Vector2(a.position.x, a.position.z)
	var pb := Vector2(b.position.x, b.position.z)
	var need: float = a.cr + b.cr + 0.15
	var reach: float = need + a.hl + b.hl
	if pa.distance_squared_to(pb) >= reach * reach:
		return
	var ha := Vector2(sin(a.rotation.y), cos(a.rotation.y))
	var hb := Vector2(sin(b.rotation.y), cos(b.rotation.y))
	var c: PackedVector2Array = Geometry2D.get_closest_points_between_segments(pa - ha * a.hl, pa + ha * a.hl, pb - hb * b.hl, pb + hb * b.hl)
	var d: float = c[0].distance_to(c[1])
	if d >= need:
		return
	var n: Vector2 = (c[1] - c[0]) / d if d > 0.05 else (pb - pa).normalized()
	if n.length_squared() < 0.5:
		n = Vector2.from_angle(float(a.get_instance_id() % 628) * 0.01)
	var over: float = need - d
	var ma: float = (8.0 if a.cls == "veh" else 1.0) * (2.0 if a.moving else 1.0)
	var mb: float = (8.0 if b.cls == "veh" else 1.0) * (2.0 if b.moving else 1.0)
	var va: Vector2 = -n * over * (mb / (ma + mb))
	var vb: Vector2 = n * over * (ma / (ma + mb))
	# المتحركة التي أمامها وحدة تنعطف إلى يمينها، فتعبر المتقابلتان دون أن تعلقا
	if steer:
		if a.moving and ha.dot(n) > 0.3:
			va += Vector2(-ha.y, ha.x) * minf(over, 0.25)
		if b.moving and hb.dot(-n) > 0.3:
			vb += Vector2(-hb.y, hb.x) * minf(over, 0.25)
	g._try_move(a, va.x, va.y)
	g._try_move(b, vb.x, vb.y)
