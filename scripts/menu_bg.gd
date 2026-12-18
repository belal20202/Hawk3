class_name MenuBg
extends Control
## خلفية ساحة المعركة للقائمة وشاشة التحميل: دبابات اللعبة تتقدم وطائراتها تحلّق وقت الغروب.

var t := 0.0
var movers: Array = []   # [العقدة، السرعة، ارتفاع الأساس]
var rotors: Array = []
var world: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	box.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	_scene()
	# تظليل أسفل وأعلى الشاشة لوضوح الكتابة
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
	gr.colors = PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.1), Color(0, 0, 0, 0.65)])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _scene() -> void:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.09, 0.13, 0.27)
	sm.sky_horizon_color = Color(0.98, 0.52, 0.22)
	sm.ground_horizon_color = Color(0.45, 0.28, 0.16)
	sm.ground_bottom_color = Color(0.16, 0.11, 0.07)
	var sky := Sky.new()
	sky.sky_material = sm
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.45, 0.26)
	env.fog_density = 0.008
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-22.0, -50.0, 0.0)
	sun.light_color = Color(1.0, 0.76, 0.5)
	sun.light_energy = 1.6
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 6.0, 17.0)
	cam.rotation_degrees = Vector3(-8.0, 0, 0)
	cam.fov = 52.0
	world.add_child(cam)
	var pm := PlaneMesh.new()
	pm.size = Vector2(500, 500)
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load("res://assets/ground.png")
	gm.albedo_color = Color(0.85, 0.62, 0.4)
	gm.uv1_scale = Vector3(36, 36, 36)
	var ground := MeshInstance3D.new()
	ground.mesh = pm
	ground.material_override = gm
	world.add_child(ground)
	var green := Color(0.35, 0.42, 0.22)
	# رتل مدرعات بثلاثة صفوف: [النوع، س، ع، السرعة]
	for d in [["heavy", -9.0, 1.0, 1.3], ["tank", 3.0, 0.0, 1.3], ["tank", -2.0, -7.0, 1.6], ["aa", 10.0, -8.0, 1.6], ["art", -13.0, -13.0, 1.1], ["lt", 6.0, -16.0, 2.0], ["tank", 17.0, -2.0, 1.3]]:
		_add(str(d[0]), Vector3(d[1], 0.0, d[2]), float(d[3]), green, 1.3)
	for d in [["jet", -12.0, 9.5, -14.0, 9.0], ["jet", -17.0, 8.5, -11.0, 9.0], ["falcon", 8.0, 11.0, -28.0, 6.5], ["bomber", -24.0, 13.0, -40.0, 3.5], ["heli", 12.0, 6.5, -12.0, 1.2]]:
		_add(str(d[0]), Vector3(d[1], d[2], d[3]), float(d[4]), green, 1.0)


func _add(type: String, pos: Vector3, speed: float, col: Color, sc: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = PI / 2.0   # المقدمة نحو +س
	var m: Node3D = Models.unit_model(type, col)
	m.scale *= sc
	holder.add_child(m)
	world.add_child(holder)
	movers.append([holder, speed, pos.y])
	for nm in ["Rotor", "TailRotor"]:
		var r: Node = m.get_node_or_null(nm)
		if r != null:
			rotors.append(r)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	for i in movers.size():
		var n: Node3D = movers[i][0]
		n.position.x += float(movers[i][1]) * delta
		if n.position.x > 30.0:
			n.position.x = -30.0
		if float(movers[i][2]) > 0.0:
			n.position.y = float(movers[i][2]) + sin(t * 1.3 + i) * 0.25
	for r in rotors:
		if str(r.name) == "Rotor":
			r.rotation.y += delta * 28.0
		else:
			r.rotation.x += delta * 36.0
