extends CharacterBody3D

const CorgiModel := preload("res://corgi/corgi_model.gd")

@export var speed: float = 3.4
@export var look_sensitivity: float = 0.003

@onready var _model: CorgiModel = %Model
@onready var _pivot: Node3D = $CameraPivot
@onready var _arm: SpringArm3D = $CameraPivot/SpringArm3D

var _orbiting: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_orbiting = event.pressed
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _orbiting else Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and _orbiting:
		_pivot.rotation.y = wrapf(_pivot.rotation.y - event.screen_relative.x * look_sensitivity, -PI, PI)
		_arm.rotation.x = clampf(_arm.rotation.x - event.screen_relative.y * look_sensitivity, -0.85, 0.28)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		if _orbiting:
			_orbiting = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	var axis := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var direction := Vector3(axis.x, 0.0, axis.y).rotated(Vector3.UP, _pivot.rotation.y)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity += get_gravity() * delta
	if not axis.is_zero_approx():
		var heading := atan2(-direction.x, -direction.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, heading, 1.0 - exp(-14.0 * delta))
	move_and_slide()
	var travel := get_real_velocity()
	_model.animate_gait(delta, Vector2(travel.x, travel.z).length() if is_on_floor() else 0.0)


func sniff() -> void:
	_model.sniff()
