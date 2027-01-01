extends Node3D

const STREET_SURFACE := preload("res://art/street_surface.gdshader")

@export var homecoming: bool = false

var _box_mesh: BoxMesh = BoxMesh.new()
var _cylinder_mesh: CylinderMesh = CylinderMesh.new()
var _sphere_mesh: SphereMesh = SphereMesh.new()
var _stone: ShaderMaterial
var _concrete: ShaderMaterial
var _facades: Array[Material] = []
var _iron: StandardMaterial3D
var _paint: StandardMaterial3D
var _brass: StandardMaterial3D
var _blue: StandardMaterial3D
var _warm: StandardMaterial3D
var _red: StandardMaterial3D
var _dark_glass: StandardMaterial3D
var _leaf: StandardMaterial3D


func _ready() -> void:
	_cylinder_mesh.radial_segments = 10
	_cylinder_mesh.rings = 0
	_cylinder_mesh.height = 1.0
	_sphere_mesh.radial_segments = 12
	_sphere_mesh.rings = 6
	_stone = _surface(Color("#39424c"), Color("#1a2934"), Vector2(0.66, 0.42), true, 0.026)
	_concrete = _surface(Color("#677378"), Color("#2c393b"), Vector2(0.9, 0.45), false, 0.022)
	_facades = [
		_surface(Color("#576365"), Color("#29343d"), Vector2(0.56, 0.21), false, 0.06),
		_surface(Color("#795248"), Color("#3d3439"), Vector2(0.49, 0.19), false, 0.052),
		_surface(Color("#41605b"), Color("#223633"), Vector2(0.6, 0.28), false, 0.035),
	]
	_iron = _finish(Color("#25333a"), 0.58, 0.64)
	_paint = _finish(Color("#435b59"), 0.73, 0.25)
	_brass = _finish(Color("#a07648"), 0.58, 0.5)
	_blue = _finish(Color("#48d9df"), 0.36, 0.03, 2.0)
	_warm = _finish(Color("#ffa85a"), 0.38, 0.0, 2.2)
	_red = _finish(Color("#ed6252"), 0.45, 0.0, 1.65)
	_dark_glass = _finish(Color("#192c37"), 0.31, 0.42)
	_leaf = _finish(Color("#507344"), 0.83)

	_floor()
	_streetfronts()
	_wires()
	_drizzle()
	if homecoming:
		_front_door()
	else:
		_service_gate()


func _floor() -> void:
	_box(self, Vector3(0, -0.13, 0), Vector3(8.6, 0.26, 21), _stone)
	_collision(Vector3(0, -0.14, 0), Vector3(8.6, 0.28, 21))
	_collision(Vector3(0, 1.8, 9.5), Vector3(8.6, 3.6, 0.3))
	_collision(Vector3(0, 2.5, -8.7), Vector3(8.6, 5, 0.4))
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(side * 3.23, 0.045, 0), Vector3(0.94, 0.09, 19.2), _concrete)
		_box(self, Vector3(side * 2.76, 0.036, 0), Vector3(0.11, 0.08, 19.2), _iron)
		_collision(Vector3(side * 3.80, 4.5, 0.0), Vector3(0.86, 9, 20.0))
		for i: int in range(5):
			var z := 6.0 - i * 3.1
			_box(self, Vector3(side * 2.58, 0.004, z), Vector3(0.26, 0.012, 0.5), _iron)
			for j: int in range(4):
				_box(self, Vector3(side * 2.58, 0.014, z + (j - 1.5) * 0.1),
					Vector3(0.24, 0.012, 0.018), _brass)
	var cover := _primitive(self, _cylinder_mesh, Vector3(0.94, 0.011, 1.1),
		Vector3(0.53, 0.022, 0.53), _iron)
	cover.rotation.y = 0.2
	for i: int in range(3):
		_box(self, Vector3(0.94, 0.022, 1.0 + i * 0.1), Vector3(0.31, 0.01, 0.027), _brass)


func _streetfronts() -> void:
	var boundary := _group(self, Vector3(0, 0, 9.55), PI)
	_box(boundary, Vector3(0, 3.35, -0.35), Vector3(7.84, 6.7, 0.72), _facades[2])
	_facade(boundary, 6.7, _facades[2], true)
	for x: float in [-2.7, 2.7]:
		_window(boundary, Vector3(x, 3.45, 0.04), x > 0.0)
	for side: float in [-1.0, 1.0]:
		for bay: int in range(5):
			var z := 7.35 - bay * 4.14
			var front := _group(self, Vector3(side * 3.43, 0, z), -side * PI / 2.0)
			var accent := (bay + (1 if side > 0 else 0) + (1 if homecoming else 0)) % 3
			var building_height := 6.5 + float((bay * 3 + accent) % 4) * 0.65
			_facade(front, building_height, _facades[accent], bay % 2 == 0)
			if bay == 1 or bay == 3:
				_balcony(front, 3.42 if bay == 1 else 4.85)
			if bay == 1 or bay == 2:
				_box(front, Vector3(-1.25, 4.86, 0.28), Vector3(0.62, 0.48, 0.36), _paint)
				for blade: int in range(5):
					_box(front, Vector3(-1.25, 4.71 + blade * 0.075, 0.47),
						Vector3(0.49, 0.022, 0.026), _iron)
		var line_x := side * 3.22
		_pipe(self, Vector3(line_x, 2.57, 8.5), Vector3(line_x, 2.57, -8.8), 0.07, _brass)
		_pipe(self, Vector3(line_x, 2.72, 8.5), Vector3(line_x, 2.72, -8.8), 0.038, _iron)
		_pipe(self, Vector3(line_x, 0.21, 1.7), Vector3(line_x, 6.1, 1.7), 0.11, _paint)
		_pipe(self, Vector3(line_x, 0.21, -5.2), Vector3(line_x, 6.9, -5.2), 0.081, _brass)
		for i: int in range(5):
			_box(self, Vector3(line_x, 0.6 + i * 1.07, 1.7), Vector3(0.25, 0.061, 0.25), _iron)

	_crates(Vector3(-2.87, 0.09, 2.65), true)
	_crates(Vector3(2.95, 0.09, -0.85), false)
	_canister(Vector3(3.0, 0.10, 4.3))
	_canister(Vector3(3.0, 0.10, 4.91))

	var cool := Color("#6de9e1")
	var amber := Color("#ffd097")
	_fixture(Vector3(-2.98, 2.37, 3.2), amber, _warm, 2.2, 5.3)
	_fixture(Vector3(2.94, 2.71, 0.9), cool, _blue, 3.5, 6.0)
	_fixture(Vector3(-2.98, 2.42, -4.13), Color("#e3b697") if homecoming else Color("#ff8071"),
		_warm if homecoming else _red, 2.9, 6.0)
	_light(Vector3(0.5, 2.3, 5.8), Color("#a5c9e6"), 1.45, 5.6)

	_sign(Vector3(2.17, 3.18, 0.2), "PORCH LANE" if homecoming else "TIDEWORKS",
		Color("#b0fff3"), 1.78, 0.40, _blue)
	_sign(Vector3(-2.54, 2.06, 3.25), "TEA  /  LATE" if homecoming else "MENDER",
		Color("#ffcf83"), 1.06, 0.29, _warm)
	_street_details()


func _street_details() -> void:
	var oxidized := _finish(Color("#78514a"), 0.73, 0.35)
	var faded_paper := _finish(Color("#c4ab80"), 0.96)
	var faded_paint := _finish(Color("#826e48"), 0.78)
	var shop := _group(self, Vector3(-3.29, 0, 0.61), PI / 2.0)
	_box(shop, Vector3(0, 1.93, 0.31), Vector3(2.84, 0.12, 0.91), _iron).rotation.x = 0.23
	for section: int in range(10):
		var rib := _box(shop, Vector3(-1.26 + section * 0.28, 1.98, 0.31),
			Vector3(0.25, 0.062, 0.84), oxidized if section % 3 != 1 else _brass)
		rib.rotation.x = 0.23
	_pipe(shop, Vector3(1.11, 1.71, 0.72), Vector3(1.11, 1.23, -0.02), 0.025, _iron)
	_pipe(shop, Vector3(-1.11, 1.71, 0.72), Vector3(-1.11, 1.23, -0.02), 0.025, _iron)
	_fixture(Vector3(-2.96, 1.66, 0.72), Color("#e9bf77"), _warm, 1.1, 3.3)
	var papers := _group(self, Vector3(3.24, 0.0, 2.81), -PI / 2.0)
	_broadsheet(papers, Vector3(-0.25, 1.38, 0), -0.10, faded_paper)
	_broadsheet(papers, Vector3(0.16, 1.19, 0.018), 0.16, faded_paint)

	var rng := RandomNumberGenerator.new()
	rng.seed = 712 if homecoming else 913
	for i: int in range(19):
		var side := 1.0 if i % 2 == 0 else -1.0
		var at := Vector3(side * rng.randf_range(1.85, 2.64), 0.016, rng.randf_range(-6.3, 5.6))
		var scrap := _box(self, at, Vector3(rng.randf_range(0.09, 0.21), 0.012, rng.randf_range(0.07, 0.16)),
			oxidized if i % 3 == 0 else faded_paint)
		scrap.rotation = Vector3(0.07, rng.randf_range(-PI, PI), 0.0)
		scrap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if homecoming:
		_planter(Vector3(-3.04, 0.09, -2.35))
		_planter(Vector3(-3.09, 0.09, -3.09))
		_planter(Vector3(3.15, 0.09, -2.77))
	else:
		var ducts := _group(self, Vector3(3.14, 0, -3.63), -PI / 2.0)
		_box(ducts, Vector3(0, 0.6, 0), Vector3(0.82, 0.94, 0.43), oxidized)
		for i: int in range(6):
			_box(ducts, Vector3(0, 0.38 + i * 0.07, 0.23), Vector3(0.54, 0.026, 0.054), _iron)
		_pipe(ducts, Vector3(-0.3, 1.01, 0.02), Vector3(-0.3, 3.05, 0.02), 0.08, _paint)
		_pipe(ducts, Vector3(0.3, 1.01, 0.06), Vector3(0.3, 2.3, 0.06), 0.046, _brass)


func _broadsheet(parent: Node3D, at: Vector3, tilt: float, surface: Material) -> void:
	var paper := _group(parent, at)
	paper.rotation.z = tilt
	_box(paper, Vector3.ZERO, Vector3(0.36, 0.52, 0.011), surface)
	_box(paper, Vector3(0, 0.108, 0.009), Vector3(0.25, 0.15, 0.009), _paint)
	for line: int in range(4):
		_box(paper, Vector3(-0.03 * (line % 2), 0.003 - line * 0.055, 0.009),
			Vector3(0.22 + 0.04 * (line % 2), 0.014, 0.009), _iron)


func _facade(front: Node3D, height: float, masonry: Material, closed: bool) -> void:
	_box(front, Vector3(0, height / 2.0, -0.59), Vector3(4.18, height, 1.16), masonry)
	for trim: float in [0.26, 2.52, height - 0.21]:
		_box(front, Vector3(0, trim, 0.035), Vector3(4.16, 0.16, 0.23), _concrete)
	for x: float in [-1.91, 1.91]:
		_box(front, Vector3(x, 1.28, 0.022), Vector3(0.2, 2.42, 0.24), _concrete)
	for row: int in range(2):
		for column: int in range(2):
			var x := -1.02 + column * 2.04
			var y := 3.45 + row * 1.68
			_window(front, Vector3(x, y, 0.04), (column + row) % 3 == (1 if closed else 0))
	_box(front, Vector3(0, 1.17, 0.05), Vector3(2.58, 1.72, 0.13), _iron)
	if closed:
		for i: int in range(11):
			var y := 0.43 + i * 0.142
			_box(front, Vector3(0, y, 0.145), Vector3(2.44, 0.113, 0.09), _paint)
	else:
		_window(front, Vector3(-0.57, 1.24, 0.145), true)
		_window(front, Vector3(0.57, 1.24, 0.145), false)
		_box(front, Vector3(0, 0.32, 0.17), Vector3(2.58, 0.19, 0.27), _concrete)


func _window(parent: Node3D, at: Vector3, lit: bool) -> void:
	_box(parent, at, Vector3(1.09, 1.16, 0.20), _iron)
	_box(parent, at + Vector3(0, 0, 0.11), Vector3(0.87, 0.96, 0.042), _warm if lit else _dark_glass)
	_box(parent, at + Vector3(0, 0, 0.15), Vector3(0.051, 0.99, 0.049), _paint)
	_box(parent, at + Vector3(0, 0.018, 0.15), Vector3(0.91, 0.053, 0.049), _paint)
	_box(parent, at + Vector3(0, -0.565, 0.125), Vector3(1.21, 0.088, 0.34), _concrete)
	if lit:
		for x: float in [-0.31, 0.31]:
			_box(parent, at + Vector3(x, 0.23, 0.145), Vector3(0.22, 0.49, 0.026), _brass)


func _balcony(front: Node3D, y: float) -> void:
	_box(front, Vector3(0, y - 0.53, 0.39), Vector3(3.58, 0.13, 0.8), _iron)
	_box(front, Vector3(0, y + 0.13, 0.78), Vector3(3.58, 0.065, 0.075), _brass)
	for i: int in range(11):
		_box(front, Vector3(-1.7 + 0.34 * i, y - 0.18, 0.78), Vector3(0.036, 0.62, 0.034), _iron)


func _wires() -> void:
	for run: int in range(4):
		var z := 4.72 - run * 3.9
		for pair: int in range(2):
			var last := Vector3(-3.52, 4.7 + pair * 0.19, z)
			for span: int in range(1, 9):
				var t := float(span) / 8.0
				var next := Vector3(lerpf(-3.52, 3.52, t), last.y, z + t * (0.41 + pair * 0.36))
				next.y = 4.7 + pair * 0.19 - sin(t * PI) * (0.63 + run * 0.08)
				_pipe(self, last, next, 0.018, _iron)
				last = next


func _drizzle() -> void:
	var finish := StandardMaterial3D.new()
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.albedo_color = Color(0.66, 0.82, 0.89, 0.17)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.004, 0.14, 0.004)
	drop.material = finish
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(3.32, 0.14, 8.3)
	fall.direction = Vector3(-0.08, -1.0, 0.03)
	fall.spread = 3.0
	fall.initial_velocity_min = 5.7
	fall.initial_velocity_max = 7.9
	fall.gravity = Vector3(0, -0.7, 0)
	var rain := GPUParticles3D.new()
	rain.amount = 1000
	rain.lifetime = 1.1
	rain.preprocess = 1.1
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.visibility_aabb = AABB(Vector3(-3.7, -7, -9), Vector3(7.4, 8, 18))
	rain.process_material = fall
	rain.draw_pass_1 = drop
	add_child(rain)
	rain.position = Vector3(0, 5.7, 0)


func _service_gate() -> void:
	_back_wall()
	for x: float in [-1.72, 1.72]:
		_box(self, Vector3(x, 1.55, -7.4), Vector3(0.44, 3.1, 0.55), _concrete)
	_box(self, Vector3(0, 3.03, -7.4), Vector3(3.83, 0.33, 0.58), _iron)
	for i: int in range(15):
		_box(self, Vector3(-1.48 + i * 0.21, 1.27, -7.47), Vector3(0.054, 2.51, 0.07), _iron)
	_box(self, Vector3(0, 0.82, -7.44), Vector3(3.08, 0.071, 0.09), _iron)
	_sign(Vector3(0, 3.05, -7.01), "SERVICE PASSAGE", Color("#c1fcf1"), 2.03, 0.36, _blue)
	_light(Vector3(0.0, 1.65, -7.91), Color("#6ed3d3"), 4.4, 6.0)
	_light(Vector3(0.0, 2.5, -6.03), Color("#5da9b7"), 2.55, 6.5)
	_collision(Vector3(0, 1.6, -7.43), Vector3(3.8, 3.2, 0.36))
	var scarf := _finish(Color("#a53939"), 0.96)
	_box(self, Vector3(-1.84, 0.037, 0.55), Vector3(0.61, 0.045, 0.31), scarf).rotation.y = -0.43
	_box(self, Vector3(-1.69, 0.072, 0.43), Vector3(0.39, 0.065, 0.24), scarf).rotation.y = 0.81
	for stripe: int in range(3):
		_box(self, Vector3(-1.71 + stripe * 0.05, 0.105, 0.46 - stripe * 0.01),
			Vector3(0.022, 0.005, 0.18), _warm).rotation.y = 0.8
	_light(Vector3(-1.84, 0.47, 0.60), Color("#ffb67b"), 0.32, 1.18, false)


func _front_door() -> void:
	_back_wall()
	var frame := _group(self, Vector3(0, 0, -7.75))
	var door := _finish(Color("#2f5959"), 0.68, 0.12)
	_box(frame, Vector3(0, 1.29, 0), Vector3(1.55, 2.58, 0.19), _concrete)
	_box(frame, Vector3(0, 1.21, 0.13), Vector3(1.22, 2.37, 0.17), door)
	_box(frame, Vector3(0, 1.80, 0.231), Vector3(0.82, 0.70, 0.02), _warm)
	for column: int in range(3):
		_box(frame, Vector3(-0.21 + column * 0.21, 1.8, 0.254), Vector3(0.036, 0.77, 0.042), door)
	_box(frame, Vector3(0, 1.78, 0.255), Vector3(0.87, 0.033, 0.04), door)
	_box(frame, Vector3(0, 0.57, 0.237), Vector3(0.80, 0.66, 0.062), _paint)
	_part_at(frame, Vector3(0.42, 0.97, 0.265), Vector3(0.084, 0.084, 0.10), _brass)
	_box(frame, Vector3(0, 0.068, 0.63), Vector3(1.88, 0.135, 0.91), _concrete)
	_box(frame, Vector3(0, 0.145, 0.66), Vector3(0.97, 0.018, 0.49), _iron)
	_box(frame, Vector3(0, 2.68, 0.48), Vector3(2.18, 0.10, 1.1), _paint).rotation.x = 0.20
	for x: float in [-0.91, 0.91]:
		_pipe(frame, Vector3(x, 2.59, 0.88), Vector3(x, 2.20, 0.04), 0.035, _iron)
	_sign(Vector3(0, 3.03, -7.32), "12  /  HOME", Color("#ffda9d"), 1.37, 0.30, _warm)
	for x: float in [-1.23, 1.23]:
		_fixture(Vector3(x, 2.07, -7.34), Color("#ffbb79"), _warm, 2.25, 4.45)
	for x: float in [-1.72, 1.62, 2.35]:
		_planter(Vector3(x, 0.0, -6.85))


func _back_wall() -> void:
	_box(self, Vector3(0, 3.1, -8.28), Vector3(7.84, 6.2, 0.42),
		_facades[1 if homecoming else 2])
	_box(self, Vector3(0, 3.75, -7.98), Vector3(7.9, 0.19, 0.29), _concrete)
	for x: float in [-2.65, 0.0, 2.65]:
		_window(self, Vector3(x, 4.63, -8.05), homecoming or x < 0)


func _crates(at: Vector3, stacked: bool) -> void:
	var pile := _group(self, at, -0.16 if stacked else 0.24)
	_box(pile, Vector3(0, 0.21, 0), Vector3(0.74, 0.42, 0.51), _paint)
	for x: float in [-0.28, 0.28]:
		_box(pile, Vector3(x, 0.21, 0.019), Vector3(0.068, 0.43, 0.54), _brass)
	if stacked:
		_box(pile, Vector3(0.09, 0.56, -0.04), Vector3(0.49, 0.27, 0.36), _iron).rotation.y = 0.23


func _canister(at: Vector3) -> void:
	_primitive(self, _cylinder_mesh, at + Vector3.UP * 0.28, Vector3(0.40, 0.55, 0.40), _paint)
	for y: float in [0.05, 0.27, 0.52]:
		_primitive(self, _cylinder_mesh, at + Vector3.UP * y, Vector3(0.418, 0.029, 0.418), _iron)


func _planter(at: Vector3) -> void:
	_primitive(self, _cylinder_mesh, at + Vector3.UP * 0.225, Vector3(0.46, 0.45, 0.46), _brass)
	_primitive(self, _cylinder_mesh, at + Vector3.UP * 0.436, Vector3(0.51, 0.07, 0.51), _iron)
	for i: int in range(7):
		var direction := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 7.0)
		var end := at + direction * (0.18 + (i % 3) * 0.055) + Vector3.UP * (0.85 + (i % 2) * 0.18)
		_pipe(self, at + Vector3.UP * 0.45, end, 0.014, _leaf)
		_part_at(self, end, Vector3(0.15, 0.32, 0.11), _leaf).rotation = Vector3(0.53, i * TAU / 7.0, 0.2)


func _sign(at: Vector3, copy: String, color: Color, width: float, height: float, edge: Material) -> void:
	var sign := _group(self, at)
	_box(sign, Vector3.ZERO, Vector3(width, height, 0.14), _iron)
	for y: float in [-height * 0.40, height * 0.40]:
		_box(sign, Vector3(0, y, 0.08), Vector3(width * 0.94, 0.018, 0.034), edge)
	var label := Label3D.new()
	label.text = copy
	label.modulate = color
	label.font_size = 70
	label.pixel_size = minf(width / (copy.length() * 48.0), height * 0.5 / 70.0)
	label.outline_size = 0
	label.position.z = 0.093
	sign.add_child(label)


func _fixture(at: Vector3, color: Color, diffuser: Material, energy: float, reach: float) -> void:
	_box(self, at + Vector3.UP * 0.079, Vector3(0.43, 0.19, 0.29), _iron)
	_box(self, at, Vector3(0.36, 0.082, 0.205), diffuser)
	_light(at - Vector3.UP * 0.23, color, energy, reach)


func _light(at: Vector3, color: Color, energy: float, reach: float, shadows: bool = true) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.48
	lamp.shadow_enabled = shadows
	add_child(lamp)
	lamp.position = at


func _group(parent: Node3D, at: Vector3, yaw: float = 0.0) -> Node3D:
	var group := Node3D.new()
	parent.add_child(group)
	group.position = at
	group.rotation.y = yaw
	return group


func _box(parent: Node3D, at: Vector3, size: Vector3, finish: Material) -> MeshInstance3D:
	return _primitive(parent, _box_mesh, at, size, finish)


func _part_at(parent: Node3D, at: Vector3, size: Vector3, finish: Material) -> MeshInstance3D:
	return _primitive(parent, _sphere_mesh, at, size, finish)


func _primitive(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, finish: Material) -> MeshInstance3D:
	var prop := MeshInstance3D.new()
	prop.mesh = mesh
	prop.material_override = finish
	parent.add_child(prop)
	prop.position = at
	prop.scale = size
	return prop


func _pipe(parent: Node3D, start: Vector3, end: Vector3, radius: float, finish: Material) -> void:
	var segment := end - start
	var frame := Basis(Quaternion(Vector3.UP, segment.normalized()))
	var prop := _primitive(parent, _cylinder_mesh, (start + end) * 0.5,
		Vector3.ONE, finish)
	prop.basis = frame.scaled_local(Vector3(radius * 2.0, segment.length(), radius * 2.0))


func _collision(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var collision := BoxShape3D.new()
	collision.size = size
	shape.shape = collision
	body.add_child(shape)
	add_child(body)
	body.position = at


func _finish(color: Color, roughness: float, metallic: float = 0.0, emission: float = 0.0) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = color
	finish.roughness = roughness
	finish.metallic = metallic
	if emission > 0.0:
		finish.emission_enabled = true
		finish.emission = color
		finish.emission_energy_multiplier = emission
	return finish


func _surface(color: Color, stain: Color, size: Vector2, paving: bool, mortar: float) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = STREET_SURFACE
	finish.set_shader_parameter(&"base_color", color)
	finish.set_shader_parameter(&"stain_color", stain)
	finish.set_shader_parameter(&"courses", size)
	finish.set_shader_parameter(&"paving", paving)
	finish.set_shader_parameter(&"mortar", mortar)
	return finish
