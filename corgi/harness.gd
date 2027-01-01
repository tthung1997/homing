extends Node3D

const CHEST_PROFILE: Array[Vector3] = [
	Vector3(0.65, 0.55, 0.52), Vector3(0.69, 0.60, 0.55),
	Vector3(0.78, 0.71, 0.65), Vector3(0.88, 0.86, 0.82),
	Vector3(0.99, 1.03, 1.03), Vector3(1.08, 1.18, 1.23),
	Vector3(1.05, 1.23, 1.44), Vector3(1.02, 1.12, 1.17),
	Vector3(1.01, 1.12, 1.17),
]

var _webbing: StandardMaterial3D
var _binding: StandardMaterial3D
var _housing: StandardMaterial3D
var _metal: StandardMaterial3D
var _indicator: StandardMaterial3D


func _ready() -> void:
	_webbing = _finish(Color("#222c2c"), 0.87)
	_binding = _finish(Color("#485553"), 0.76)
	_housing = _finish(Color("#1d2629"), 0.60, 0.36)
	_metal = _finish(Color("#6a7c79"), 0.46, 0.59)
	_indicator = _finish(Color("#4dbbbb"), 0.41)
	_indicator.emission_enabled = true
	_indicator.emission = Color("#47ced0")
	_indicator.emission_energy_multiplier = 0.72

	_band(0.020, 0.311, 0.202, 0.178, 0.059, 0.0)
	_band(-0.297, 0.373, 0.180, 0.224, 0.066, 0.116, true)
	for side: float in [-1.0, 1.0]:
		var buckle := _shell(Vector3(side * 0.204, 0.332, 0.021), Vector3(0.020, 0.073, 0.075), 0.008, _metal)
		buckle.rotation.z = -side * 0.06
		_shell(Vector3(side * 0.216, 0.332, 0.021), Vector3(0.008, 0.043, 0.055), 0.004, _housing)
		_shell(Vector3(side * 0.221, 0.345, 0.021), Vector3(0.006, 0.008, 0.048), 0.003, _binding)

	_shell(Vector3(0, 0.492, -0.104), Vector3(0.245, 0.062, 0.327), 0.026, _binding)
	_shell(Vector3(0, 0.529, -0.114), Vector3(0.226, 0.083, 0.311), 0.033, _housing)
	_shell(Vector3(0, 0.569, -0.129), Vector3(0.156, 0.014, 0.182), 0.007, _metal)
	_shell(Vector3(0, 0.576, -0.129), Vector3(0.128, 0.008, 0.151), 0.004, _housing)
	for x: float in [-0.027, 0.0, 0.027]:
		_shell(Vector3(x, 0.581, -0.123), Vector3(0.010, 0.004, 0.055), 0.002, _indicator)
	for side: float in [-1.0, 1.0]:
		_shell(Vector3(side * 0.110, 0.524, -0.118), Vector3(0.023, 0.049, 0.183), 0.011, _binding)
		_shell(Vector3(side * 0.122, 0.528, -0.170), Vector3(0.012, 0.022, 0.038), 0.006, _indicator)


func _band(z: float, y: float, width: float, depth: float, strap: float, slope: float, fitted: bool = false) -> void:
	var band := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(64):
		var a := TAU * float(index) / 64.0
		var b := TAU * float(index + 1) / 64.0
		var edge := -strap * 0.5
		for lane: float in [0.13, 0.37, 0.37, 0.13]:
			var next := edge + strap * lane
			band.set_color(Color(0.60, 0.67, 0.65) if lane < 0.2 else Color(0.30, 0.36, 0.34))
			for coord: Vector2 in [Vector2(a, edge), Vector2(b, edge), Vector2(a, next),
				Vector2(b, edge), Vector2(b, next), Vector2(a, next)]:
				var c := cos(coord.x)
				var s := sin(coord.x)
				var radius := _chest_radius(coord.x, 0.5 + coord.y / strap) if fitted else 1.036
				band.set_normal(Vector3(s / width, c / depth, 0).normalized())
				band.add_vertex(Vector3(width * s * radius, y + depth * c * radius, z + slope * c + coord.y))
			edge = next
	var webbing := _webbing.duplicate() as StandardMaterial3D
	webbing.albedo_color = Color("#697370")
	webbing.vertex_color_use_as_albedo = true
	_add_mesh(band.commit(), webbing, Vector3.ZERO)


func _chest_radius(angle: float, across: float) -> float:
	var sample := minf(angle, TAU - angle) * (CHEST_PROFILE.size() - 1) / PI
	var row := clampi(floori(sample), 0, CHEST_PROFILE.size() - 2)
	var widths := CHEST_PROFILE[row].lerp(CHEST_PROFILE[row + 1], sample - row)
	return lerpf(widths.x, widths.y, across * 2.0) if across < 0.5 else lerpf(widths.y, widths.z, across * 2.0 - 1.0)


func _shell(at: Vector3, size: Vector3, bevel: float, finish: StandardMaterial3D) -> MeshInstance3D:
	var source := BoxMesh.new()
	source.size = size
	source.subdivide_width = 8
	source.subdivide_height = 8
	source.subdivide_depth = 16
	var arrays := source.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var half_core := size * 0.5 - Vector3.ONE * bevel
	for index: int in range(vertices.size()):
		var point := vertices[index]
		var core := point.clamp(-half_core, half_core)
		var outward := (point - core).normalized()
		vertices[index] = core + outward * bevel
		normals[index] = outward
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var shell := ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _add_mesh(shell, finish, at)


func _add_mesh(mesh: Mesh, finish: StandardMaterial3D, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = finish
	part.set_layer_mask_value(2, true)
	add_child(part)
	part.position = at
	return part


func _finish(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = color
	finish.roughness = roughness
	finish.metallic = metallic
	return finish
