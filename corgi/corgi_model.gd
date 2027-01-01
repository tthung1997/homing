extends Node3D

const COAT := preload("res://corgi/coat.gdshader")
const EYE := preload("res://corgi/eye.gdshader")
const Harness := preload("res://corgi/harness.gd")
const LEGS: Array[StringName] = [&"ForeL", &"ForeR", &"HindL", &"HindR"]
const PAWS: Array[StringName] = [&"ForeLPaw", &"ForeRPaw", &"HindLPaw", &"HindRPaw"]
const FILL_LAYER: int = 2

@onready var _sculpt: Node3D = $Sculpt

var _skeleton: Skeleton3D
var _body: int
var _head: int
var _legs: Array[int] = []
var _paws: Array[int] = []
var _rest_body: Vector3
var _phase: float = 0.0
var _stride: float = 0.0
var _idle: float = 0.0
var _sniff: float = 0.0


func _ready() -> void:
	var skeletons := _sculpt.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_skeleton = skeletons[0] as Skeleton3D
	var coat_mesh := _sculpt.find_child("CoatMesh", true, false) as MeshInstance3D
	if _skeleton == null or coat_mesh == null:
		push_error("The corgi sculpt requires an imported skeleton and CoatMesh.")
		_skeleton = null
		return
	_body = _skeleton.find_bone(&"Body")
	_head = _skeleton.find_bone(&"Head")
	for limb: StringName in LEGS:
		_legs.append(_skeleton.find_bone(limb))
	for paw: StringName in PAWS:
		_paws.append(_skeleton.find_bone(paw))
	if _body < 0 or _head < 0 or _legs.has(-1) or _paws.has(-1):
		push_error("The corgi sculpt is missing a locomotion bone.")
		_skeleton = null
		return
	_rest_body = _skeleton.get_bone_rest(_body).origin
	var finish := ShaderMaterial.new()
	finish.shader = COAT
	coat_mesh.material_override = finish
	coat_mesh.set_layer_mask_value(FILL_LAYER, true)

	var head := _attach_to_bone(_head)
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 1.0
	eye_mesh.height = 2.0
	eye_mesh.radial_segments = 14
	eye_mesh.rings = 8
	var iris := ShaderMaterial.new()
	iris.shader = EYE
	for side: float in [-1.0, 1.0]:
		_face_part(head, eye_mesh, iris, Vector3(side * 0.100, 0.089, -0.189),
			Vector3(0.026, 0.018, 0.023), Vector3(0, -side * 0.62, side * 0.12))

	var tongue := StandardMaterial3D.new()
	tongue.albedo_color = Color("#99515a")
	tongue.roughness = 0.66
	_face_part(head, eye_mesh, tongue, Vector3(0, -0.036, -0.272),
		Vector3(0.029, 0.009, 0.036), Vector3(-0.20, 0, 0))

	var harness := Harness.new()
	harness.position = -_rest_body
	_attach_to_bone(_body).add_child(harness)


func animate_gait(delta: float, ground_speed: float) -> void:
	if _skeleton == null:
		return
	_idle = fposmod(_idle + delta * 3.0, TAU)
	_phase = fposmod(_phase + ground_speed * TAU / 0.81 * delta, TAU)
	_stride = lerpf(_stride, clampf(ground_speed / 3.0, 0.0, 1.0), 1.0 - exp(-14.0 * delta))
	_skeleton.set_bone_pose_position(_body, _rest_body + Vector3.UP *
		(sin(_idle) * 0.003 + _stride * absf(sin(_phase)) * 0.012))
	_skeleton.set_bone_pose_rotation(_body, Quaternion(Vector3.FORWARD, sin(_phase) * _stride * 0.013))
	_sniff = move_toward(_sniff, 0.0, delta * 1.6)
	var nod := -sin(_sniff * PI) * 0.39 + sin(_phase * 2.0) * _stride * 0.035
	_skeleton.set_bone_pose_rotation(_head, Quaternion(Vector3.RIGHT, nod))
	for index: int in range(_legs.size()):
		var t := _phase + (PI if index == 1 or index == 2 else 0.0)
		var swing := cos(t) * _stride * (0.46 if index < 2 else 0.53)
		var fold := maxf(sin(t), 0.0) * _stride * 0.43
		_skeleton.set_bone_pose_rotation(_legs[index], Quaternion(Vector3.RIGHT, swing))
		_skeleton.set_bone_pose_rotation(_paws[index], Quaternion(Vector3.RIGHT, fold - swing * 0.46))


func sniff() -> void:
	_sniff = 1.0


func _attach_to_bone(index: int) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	_skeleton.add_child(attachment)
	attachment.bone_idx = index
	return attachment


func _face_part(parent: Node3D, surface: Mesh, finish: Material, at: Vector3, size: Vector3, angles: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = surface
	part.material_override = finish
	part.set_layer_mask_value(FILL_LAYER, true)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position = at
	part.scale = size
	part.rotation = angles
