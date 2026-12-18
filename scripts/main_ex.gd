class_name MainEx
extends Main
## نسخة محسّنة من المتحكم الرئيسي:
## - فصل أقوى بين الآليات والجنود والطائرات (لا تداخل ولا عبور من خلال بعضها)
## - توزيع نقاط الوصول بحيث لا تتزاحم المجموعة على نفس المكان
## - تنبيه منفصل لهجوم على مدينتك وهجوم على مدينة حليفك
## - تسجيل الهجمات ليدافع الحلفاء (وقاذفاتك) تلقائياً
## - تطبيق إعدادات الجودة والإطارات فعلياً، وهدية بداية المباراة: 5 جنود وشاحنة ذهب (مع حارس احتياطي)
## - مؤثرات أخف على الجودة المنخفضة، وإضاءة صحراوية أوضح للأرضية
## - حماية الوحدات: نموذج احتياطي مرئي إن فشل بناء النموذج، وطباعة تقرير الهدية في سجل التشغيل
## - منع البناء قرب الأشجار أو في مناطق لم تُكشف بعد (مع هامش خلية)

var alert_cd_ally := 0.0
var gift_t := 0.0


func _ready() -> void:
	randomize()
	get_tree().auto_accept_quit = false
	DisplayServer.screen_set_keep_on(true)
	_build_environment()
	world = Node3D.new()
	add_child(world)
	rig = RtsCamera.new()
	add_child(rig)
	hud = HudEx.new()
	add_child(hud)
	hud.setup(self)
	for y in range(-14, 15):
		for x in range(-14, 15):
			spiral.append(Vector2i(x, y))
	spiral.sort_custom(func(a, b): return a.length_squared() < b.length_squared())
	GameSettings.apply(self)
	# لا حفظ تلقائي إطلاقاً: نحذف أي حفظ تلقائي قديم من نسخ سابقة
	delete_slot(AUTO_SLOT)


# إضاءة صحراوية: ضوء محيط أقوى وضباب أخف ليظهر سطح الأرض بوضوح
func _build_environment() -> void:
	super._build_environment()
	for c in get_children():
		if c is WorldEnvironment:
			var env: Environment = (c as WorldEnvironment).environment
			if env != null:
				env.ambient_light_energy = 1.3
				env.fog_density = 0.0008
				env.fog_light_color = Color(0.9, 0.82, 0.64)


var snow_fx: CPUParticles3D
var crate_chk := 0.0


# ---------- المودات: الحصار والحرب السريعة (نهاية بالوقت) والفوضى (أحداث عشوائية) ----------
func _rule_tick(delta: float) -> void:
	if not running or over:
		return
	if rule_key == "siege" and time >= Data.SIEGE_SECS and _team_has_hq(0):
		end_note = "صمدت %d دقيقة كاملة" % int(Data.SIEGE_SECS / 60.0)
		end_game(true)
		return
	if rule_key == "blitz" and time >= Data.BLITZ_SECS:
		var mine: int = _side_value(true)
		var theirs: int = _side_value(false)
		end_note = "انتهى الوقت: قوتك %d مقابل %d للعدو" % [mine, theirs]
		end_game(mine > theirs)
		return
	if rule_key == "chaos":
		chaos_t -= delta
		if chaos_t <= 0.0:
			chaos_t = randf_range(150.0, 210.0)
			_chaos_event()
		if storm_t > 0.0:
			storm_t -= delta
			if storm_t <= 0.0:
				storm_mul = 1.0
				hud.toast("انتهت العاصفة الرملية")
		_crate_tick(delta)


# قوة أحد الطرفين: قيمة المباني السليمة (المقر 1500) وقيمة كل الوحدات الحية
func _side_value(friendly_side: bool) -> int:
	var v := 0
	for b in blds:
		if b.dead or friendly(b.team) != friendly_side:
			continue
		v += 1500 if b.type == "hq" else int(b.def["cost"])
	for u in units:
		if u.dead or friendly(u.team) != friendly_side:
			continue
		v += int(u.def["cost"])
	return v


func _chaos_event() -> void:
	match randi() % 3:
		0:
			_chaos_airstrike()
		1:
			_chaos_storm()
		_:
			_chaos_crate()


func _chaos_airstrike() -> void:
	hud.alert_toast("فوضى: قصف جوي عشوائي على الخريطة!", 3.0)
	Sfx.play("alert")
	var pool: Array = []
	for u in units:
		if not u.dead:
			pool.append(u.position)
	for b in blds:
		if not b.dead:
			pool.append(b.position)
	if pool.is_empty():
		return
	for i in range(8):
		var c: Vector3 = pool.pick_random()
		var p := Vector3(c.x + randf_range(-9.0, 9.0), 0.0, c.z + randf_range(-9.0, 9.0))
		get_tree().create_timer(0.6 + float(i) * 0.55).timeout.connect(_chaos_bomb.bind(p))


func _chaos_bomb(p: Vector3) -> void:
	if not running or over:
		return
	explosion(p + Vector3(0, 1.0, 0), true)
	Sfx.play_at("boom", p)
	var p2 := Vector2(p.x, p.z)
	for u in units.duplicate():
		if u.dead or u.is_air:
			continue
		if Vector2(u.position.x, u.position.z).distance_to(p2) < 7.0:
			u.take_damage(130.0, u.team)
	for b in blds.duplicate():
		if b.dead:
			continue
		if Vector2(b.position.x, b.position.z).distance_to(p2) < 7.0 + float(b.size) * Data.CELL * 0.5:
			b.take_damage(110.0, b.team)


func _chaos_storm() -> void:
	storm_t = 40.0
	storm_mul = 0.65
	hud.toast("فوضى: عاصفة رملية! الآليات أبطأ لمدة 40 ثانية", 3.2)


func _chaos_crate() -> void:
	var n: int = Data.MAP
	var half: int = int(float(n) * 0.5)
	var c := Vector2i(half, half)
	for i in range(60):
		var cc := Vector2i(half + randi_range(-34, 34), half + randi_range(-34, 34))
		var t: int = terrain.types[cc.y * n + cc.x]
		if t == 0 or t == 1:
			c = cc
			break
	var node := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 1.8, 1.8)
	node.mesh = bm
	node.material_override = Models.glow_mat(Color(1.0, 0.84, 0.2))
	node.position = cell_center(c) + Vector3(0, 1.2, 0)
	world.add_child(node)
	crates.append({"node": node, "pos": node.position})
	hud.toast("فوضى: سقط صندوق إمداد قرب منتصف الخريطة (+1500 ذهب لمن يصل إليه)", 3.6)
	Sfx.play("start")


func _crate_tick(delta: float) -> void:
	if crates.is_empty():
		return
	for cr in crates:
		if is_instance_valid(cr["node"]):
			(cr["node"] as Node3D).rotate_y(delta * 1.6)
	crate_chk -= delta
	if crate_chk > 0.0:
		return
	crate_chk = 0.4
	for ci in range(crates.size() - 1, -1, -1):
		var cdict: Dictionary = crates[ci]
		var cp: Vector3 = cdict["pos"]
		for u in units:
			if u.dead or u.is_air:
				continue
			if Vector2(u.position.x, u.position.z).distance_to(Vector2(cp.x, cp.z)) < 4.5:
				gold[u.team] += 1500.0
				if friendly(u.team):
					hud.toast("حصلت على صندوق الإمداد: +1500 ذهب")
				else:
					hud.toast("العدو استولى على صندوق الإمداد")
				Sfx.play("repaired")
				if is_instance_valid(cdict["node"]):
					(cdict["node"] as Node).queue_free()
				crates.remove_at(ci)
				break


# ألوان السماء والضباب والشمس والإضاءة حسب الخريطة المختارة، مع تساقط الثلج الخفيف في خريطة الثلج فقط
func _apply_map_env() -> void:
	var m: Dictionary = Data.MAPS[map_key]
	for c in get_children():
		if c is WorldEnvironment:
			var env: Environment = (c as WorldEnvironment).environment
			if env != null:
				if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
					var sm: ProceduralSkyMaterial = env.sky.sky_material
					var sk: Array = m["sky"]
					sm.sky_top_color = sk[0]
					sm.sky_horizon_color = sk[1]
					sm.ground_horizon_color = (sk[1] as Color).darkened(0.1)
					sm.ground_bottom_color = (m["ground"] as Color).darkened(0.35)
				env.fog_light_color = m["fog"]
				env.ambient_light_energy = float(m["amb"])
		elif c is DirectionalLight3D:
			var sun: DirectionalLight3D = c
			sun.light_color = m["sun"]
			sun.light_energy = float(m["sun_e"])
	_make_snow(bool(m["snow"]))


func _make_snow(on: bool) -> void:
	if snow_fx != null and is_instance_valid(snow_fx):
		snow_fx.queue_free()
	snow_fx = null
	if not on or GameSettings.preset() <= 0:
		return
	var p := CPUParticles3D.new()
	p.amount = 260 if GameSettings.preset() == 1 else 420
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(48.0, 0.5, 48.0)
	p.direction = Vector3(0.1, -1.0, 0.05)
	p.spread = 10.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 3.2
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
	qm.material = mat
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0.0, 20.0, 0.0)
	add_child(p)
	snow_fx = p


# يضمن أن كل وحدة ظاهرة: إن فشل بناء نموذجها نضع مجسّماً بسيطاً بلون جيشها
func spawn_unit(type: String, team: int, pos: Vector3) -> Unit:
	var u: Unit = super.spawn_unit(type, team, pos)
	if u == null:
		push_error("فشل إنشاء وحدة من نوع " + type)
		return u
	if running and team == 0 and time > 3.0 and bool(Data.UNITS[type].get("air", false)):
		stats["air_made"] = int(stats["air_made"]) + 1
	if u.model == null or not _has_geometry(u.model):
		push_error("وحدة بلا نموذج مرئي: " + type + " (أُضيف مجسّم احتياطي)")
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.2, 1.6, 3.4) if type.ends_with("truck") else Vector3(0.7, 1.7, 0.7)
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Data.ARMIES[army_of[team]]["color"]
		mi.material_override = mat
		mi.position = Vector3(0, bm.size.y * 0.5, 0)
		u.add_child(mi)
		u.model = mi
	return u


# هل في النموذج مجسّم حقيقي قابل للرسم؟ (وجود عقدة فرعية وحده لا يكفي)
func _has_geometry(n: Node) -> bool:
	if n is MeshInstance3D:
		var m: Mesh = (n as MeshInstance3D).mesh
		if m != null and m.get_surface_count() > 0:
			return true
	for c in n.get_children():
		if _has_geometry(c):
			return true
	return false


# تُستدعى بعد توليد التضاريس: نطبّق الجودة على الأشجار والماء أيضاً
func _setup_fog() -> void:
	super._setup_fog()
	GameSettings.apply(self)


# بداية المباراة: مقر ومقر ذهب وثكنة، وهدية: 5 جنود وشاحنة ذهب واحدة لكل جيش
func _spawn_initial() -> void:
	var half: int = Data.MAP / 2
	for o in players:
		var b: Vector2i = Data.BASES[o]
		var low: bool = b.y > half
		var dep_off := Vector2i(0, -6) if low else Vector2i(0, 6)
		var bar_off := Vector2i(5, 0) if b.x < half else Vector2i(-5, 0)
		add_building("hq", o, b, true)
		add_building("dep", o, b + dep_off, true)
		add_building("bar", o, b + bar_off, true)
		if hostile(o, 0):
			add_building("fac", o, b + Vector2i(bar_off.x, -4 if low else 4), true)
		_spawn_start_defenses(o)
		_spawn_gift(o)


# دفاعات جاهزة حول مقر كل جيش حاسوب عند البداية (عددها حسب الصعوبة)
func _spawn_start_defenses(o: int) -> void:
	var want: int = int(Data.DIFF[diff].get("start_def", 1)) if hostile(o, 0) else 1
	var kinds: Array = ["twr", "mor", "twr", "aat", "cnn", "lsr"]
	if o == 0:
		# دفاعان جاهزان لمدينتك عند البداية (رشاش ومضاد طائرات) يحميانك من أول المفارز
		want = 2
		kinds = ["twr", "aat"]
		if rule_key == "siege":
			want = 5   # الحصار: خمسة دفاعات جاهزة من كل نوع
			kinds = ["twr", "cnn", "mor", "aat", "lsr"]
	var b: Vector2i = Data.BASES[o]
	var placed := 0
	for i in range(80):
		if placed >= want:
			break
		var ty: String = str(kinds[placed % kinds.size()])
		var c := Vector2i(b.x + randi_range(-11, 11), b.y + randi_range(-11, 11))
		if can_place(o, ty, c):
			add_building(ty, o, c, true)
			placed += 1


func _spawn_gift(o: int) -> void:
	var hq: Variant = find_hq(o)
	if hq == null:
		push_error("الهدية: لا يوجد مقر للجيش " + str(o))
		return
	var p: Vector3 = free_spot(hq)
	var soldiers := 0
	for i in 5:
		var u: Unit = spawn_unit("inf", o, _safe_pos(spawn_pos_near(p, "inf"), hq, i))
		if u != null:
			soldiers += 1
	var truck_ok := false
	for bd in blds:
		if bd.team == o and bd.type == "dep" and not bd.dead:
			var t1: Unit = spawn_unit("truck", o, _safe_pos(spawn_pos_near(free_spot(bd), "truck"), bd, 7))
			truck_ok = t1 != null
			break
	if not truck_ok:
		var t2: Unit = spawn_unit("truck", o, _safe_pos(spawn_pos_near(p, "truck"), hq, 7))
		truck_ok = t2 != null
	print("الهدية: جيش %d | جنود %d | شاحنة %s | عند %s" % [o, soldiers, str(truck_ok), str(p)])


# موضع آمن قرب المبنى: إن كان الموضع المقترح بعيداً أو غير صالح نستخدم حلقة حول المبنى
func _safe_pos(pos: Vector3, near, idx: int) -> Vector3:
	var ok: bool = is_finite(pos.x) and is_finite(pos.z) and Vector2(pos.x - near.position.x, pos.z - near.position.z).length() < 40.0
	if ok:
		return pos
	var ang: float = TAU * float(idx) / 8.0
	var rr: float = (float(near.size) + 3.0) * Data.CELL
	var px: float = near.position.x + cos(ang) * rr
	var pz: float = near.position.z + sin(ang) * rr
	return Vector3(px, terrain.height_at(px, pz), pz)


# حارس احتياطي: إن بدأت المباراة دون أي وحدة للاعب (حفظ تالف مثلاً) تُمنح الهدية
func _ensure_gift() -> void:
	if not running or loading_now or find_hq(0) == null:
		return
	for u in units:
		if u.team == 0 and not u.dead:
			return
	_spawn_gift(0)


# حفظ قديم أو من خريطة بحجم مختلف: نبدأ مباراة جديدة بدل تحميل حالة غير متوافقة
func _restore(d: Dictionary) -> void:
	var ok := false
	for bd in d.get("buildings", []):
		if str(bd["t"]) == "hq" and int(bd["o"]) == 0:
			if Vector2i(int(bd["cx"]), int(bd["cy"])) == Data.BASES[0]:
				ok = true
	if not ok:
		_spawn_initial()
		return
	super._restore(d)


# ---------- البناء: لا أشجار ولا مناطق غير مكتشفة ----------
func can_place(owner_slot: int, type: String, c: Vector2i) -> bool:
	if not super.can_place(owner_slot, type, c):
		return false
	if owner_slot != 0:
		return true
	var s: int = int(Data.BUILDINGS[type]["size"])
	var n: int = Data.MAP
	for y in range(c.y - 1, c.y + s + 1):
		for x in range(c.x - 1, c.x + s + 1):
			if x < 0 or y < 0 or x >= n or y >= n:
				continue
			if explored[y * n + x] == 0:
				return false
	return true


func _no_build_reason(c: Vector2i) -> String:
	var s: int = int(Data.BUILDINGS[place_type]["size"])
	var n: int = Data.MAP
	for y in range(c.y - 1, c.y + s + 1):
		for x in range(c.x - 1, c.x + s + 1):
			if x >= 0 and y >= 0 and x < n and y < n and explored[y * n + x] == 0:
				return "لا يمكن البناء في منطقة لم تُكشف بعد"
	for y in range(c.y, c.y + s):
		for x in range(c.x, c.x + s):
			if x < 0 or y < 0 or x >= n or y >= n:
				return "خارج حدود الخريطة"
			var t: int = terrain.types[y * n + x]
			if t == 3 or t == 4:
				return "لا يمكن البناء على الماء أو الجسور"
			if t == 6:
				return "لا يمكن البناء فوق مبنى أو معلم"
			if t == 5 or terrain.build_block[y * n + x] == 1:
				return "لا يمكن البناء قرب الأشجار أو المباني"
	return "لا يمكن البناء هنا، ابنِ بالقرب من مبانيك على أرض خالية"


func try_place(gp: Vector3) -> void:
	var cost: float = float(Data.BUILDINGS[place_type]["cost"])
	if gold[0] < cost:
		hud.toast("الذهب غير كافٍ")
		Sfx.play("bad")
		return
	var c := _place_cell(gp, place_type)
	if not can_place(0, place_type, c):
		hud.toast(_no_build_reason(c))
		Sfx.play("bad")
		return
	gold[0] -= cost
	add_building(place_type, 0, c, false)
	Sfx.play("place")
	# الأسوار تُبنى بالتتابع: يبقى وضع البناء مفتوحاً ما دام الذهب يكفي
	if str(Data.BUILDINGS[place_type].get("cat", "")) == "wall" and gold[0] >= cost:
		return
	clear_selection()


func _clear_world() -> void:
	Engine.time_scale = 1.0
	_make_snow(false)
	for cr in crates:
		if is_instance_valid(cr["node"]):
			(cr["node"] as Node).queue_free()
	crates = []
	Threats.list.clear()
	alert_cd_ally = 0.0
	gift_t = 0.0
	super._clear_world()


func _process(delta: float) -> void:
	alert_cd_ally -= delta
	super._process(delta)
	if snow_fx != null and is_instance_valid(snow_fx) and rig != null:
		snow_fx.global_position = Vector3(rig.focus.x, 20.0, rig.focus.z)
	_rule_tick(delta)
	GameSettings.tick(self, delta)
	if running and gift_t >= 0.0:
		gift_t += delta
		if gift_t > 1.5:
			gift_t = -1.0
			_ensure_gift()


# ---------- مؤثرات أخف على الجودة المنخفضة ----------
func make_smoke(extents: Vector3, amount: int) -> CPUParticles3D:
	return super.make_smoke(extents, maxi(2, int(float(amount) * GameSettings.fx_scale())))


func make_fire(extents: Vector3, amount: int) -> CPUParticles3D:
	return super.make_fire(extents, maxi(2, int(float(amount) * GameSettings.fx_scale())))


func impact(pos: Vector3, heavy: bool) -> void:
	if GameSettings.preset() == 0 and randf() < 0.5:
		return
	super.impact(pos, heavy)


# ---------- التنبيهات ----------
func notify_attack(b) -> void:
	var msg: String
	if b.team == 0:
		if alert_cd > 0.0:
			return
		alert_cd = 7.0
		msg = "تنبيه! مدينتك تتعرض للهجوم"
	else:
		if alert_cd_ally > 0.0:
			return
		alert_cd_ally = 10.0
		msg = "تنبيه! مدينة حليفك تتعرض للهجوم"
	alert_pos = b.position
	alert_cell = world_to_cell(b.position)
	alert_t = 6.0
	hud.show_alert(msg, b.position)
	hud.alert_toast(msg, 3.0)
	Sfx.play("alert")
	if b.team == 0:
		Input.vibrate_handheld(300)


# ---------- نقاط الوصول: لا تزاحم ----------
func order_move(us: Array, wp: Vector3, am: bool) -> void:
	var base := world_to_cell(wp)
	var list: Array = us.filter(func(u): return not u.is_truck and not u.dead)
	for t in us:
		if t.is_truck and not t.dead:
			t.truck_order(base)
	list.sort_custom(func(a, b): return float(a.def["radius"]) > float(b.def["radius"]))
	var taken: Array = []
	for u in list:
		var r: float = u.cr + u.hl
		var big: bool = float(u.def["radius"]) > 1.2
		var goal := Vector2i(-1, -1)
		for o in spiral:
			var c: Vector2i = base + o
			if not u.is_air:
				var blocked: bool = is_solid_big(c) if big else is_solid(c)
				if blocked:
					continue
			var p := Vector2((c.x + 0.5) * Data.CELL, (c.y + 0.5) * Data.CELL)
			var ok := true
			for t in taken:
				if t["air"] != u.is_air:
					continue
				if p.distance_to(t["p"]) < r + float(t["r"]) + 0.6:
					ok = false
					break
			if ok:
				goal = c
				taken.append({"p": p, "r": r, "air": u.is_air})
				break
		if goal.x < 0:
			goal = base
		u.tgt = null
		u.forced = false
		u.resume_cell = Vector2i(-1, -1)
		u.amove = am
		u.dest = goal
		u.goto_cell(goal)


# ---------- الولادة دون تداخل ----------
func spawn_pos_near(center: Vector3, type: String) -> Vector3:
	var d: Dictionary = Data.UNITS[type]
	if bool(d["air"]):
		return center + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
	var r_new: float = float(d["radius"])
	var big: bool = r_new > 1.2
	for ring in range(0, 15):
		var steps: int = 1 if ring == 0 else 6 + ring * 3
		for k in range(steps):
			var ang: float = TAU * float(k) / float(steps) + float(ring) * 0.7
			var pr: float = float(ring) * 2.6
			var px: float = center.x + cos(ang) * pr
			var pz: float = center.z + sin(ang) * pr
			var c := world_to_cell(Vector3(px, 0.0, pz))
			var blocked: bool = is_solid_big(c) if big else is_solid(c)
			if blocked:
				continue
			if _spot_clear(px, pz, r_new + 0.3):
				return Vector3(px, terrain.height_at(px, pz), pz)
	return center


# ---------- حركة طبيعية: لا اصطدام بين الوحدات ----------
# الوحدات المتحركة (شاحنات، جنود، آليات، طائرات) تعبر بعضها بسلاسة بلا دفع ولا ازدحام.
# الواقفة فقط تتباعد بلطف حتى لا تتكدس فوق بعضها.
func _separate() -> void:
	_separate_once()


# يحرّك وحدة بمقدار (mx, mz) مع احترام العوائق
func _nudge(u: Unit, mx: float, mz: float) -> float:
	var nx: float = u.position.x + mx
	var nz: float = u.position.z + mz
	if u.is_air or not blocked_for(u, nx, nz):
		u.position.x = nx
		u.position.z = nz
		return 1.0
	if not blocked_for(u, nx, u.position.z):
		u.position.x = nx
		return 0.5
	if not blocked_for(u, u.position.x, nz):
		u.position.z = nz
		return 0.5
	return 0.0


# تباعد بلا تداخل: المسافة حسب حجم الجسم، والأثقل يزيح الأخف، والمتقابلتان تلتفّان حول بعضهما.
# الطائرات تتباعد عن كل الطائرات (بأي ارتفاع) حتى لا تتراكب على الشاشة.
func _push_pair(a: Unit, b: Unit) -> void:
	if a.is_air != b.is_air:
		return
	var dx: float = b.position.x - a.position.x
	var dz: float = b.position.z - a.position.z
	var md: float = a.body_r() + b.body_r() + 0.2
	var d2: float = dx * dx + dz * dz
	if d2 >= md * md:
		return
	var d: float = sqrt(d2)
	var u: Vector2 = Vector2(dx, dz) / d if d > 0.01 else Vector2.from_angle(randf() * TAU)
	var over: float = md - d
	# الوزن: الآلية أثقل من الجندي، والواقفة تتنحّى للمتحركة
	var ma: float = 5.0 if a.cls == "veh" else 1.0
	var mb: float = 5.0 if b.cls == "veh" else 1.0
	if a.moving and not b.moving:
		ma *= 2.5
	elif b.moving and not a.moving:
		mb *= 2.5
	var push_a: Vector2 = -u * over * (mb / (ma + mb))
	var push_b: Vector2 = u * over * (ma / (ma + mb))
	if a.moving or b.moving:
		var side: Vector2 = Vector2(u.y, -u.x) * over * 0.35
		push_a += side
		push_b -= side
	a.sep_v = (a.sep_v + push_a).limit_length(2.2)
	b.sep_v = (b.sep_v + push_b).limit_length(2.2)
