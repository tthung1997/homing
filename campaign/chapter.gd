extends Node3D

signal completed

const Corgi := preload("res://corgi/corgi.gd")
const Objective := preload("res://campaign/objective.gd")
const INTERACT_DISTANCE_SQUARED: float = 1.4 * 1.4

@export var chapter_title: String

@onready var _corgi: Corgi = %Corgi
@onready var _markers: Node3D = %Objectives
@onready var _beacon: Node3D = %Beacon
@onready var _cue: MeshInstance3D = %Cue
@onready var _title: Label = %Title
@onready var _hint: Label = %Hint
@onready var _interact: Label = %Interact

var _objectives: Array[Objective] = []
var _objective_index: int = 0
var _pulse: float = 0.0


func _ready() -> void:
	_title.text = chapter_title
	for node in _markers.get_children():
		var marker := node as Objective
		if marker == null or marker.instructions.is_empty():
			_fail_configuration("Each objective needs a marker with instructions.")
			return
		marker.hide()
		_objectives.append(marker)
	if _objectives.is_empty():
		_fail_configuration("At least one objective is required.")
		return
	_show_objective()


func _process(delta: float) -> void:
	_pulse = fposmod(_pulse + delta * 2.4, TAU)
	_cue.position.y = 0.63 + sin(_pulse) * 0.09
	_cue.rotation.y = _pulse
	_interact.visible = _is_near(_objectives[_objective_index])


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact"):
		return

	get_viewport().set_input_as_handled()
	var marker := _objectives[_objective_index]
	if not _is_near(marker):
		return

	marker.hide()
	_objective_index += 1
	if _objective_index < _objectives.size():
		_corgi.sniff()
		_show_objective()
	else:
		_hint.text = "Chapter complete"
		_interact.hide()
		_beacon.hide()
		set_process(false)
		set_process_unhandled_input(false)
		completed.emit()


func _show_objective() -> void:
	var marker := _objectives[_objective_index]
	marker.show()
	_hint.text = marker.instructions
	_beacon.global_position = marker.global_position
	_beacon.show()


func _is_near(marker: Objective) -> bool:
	var offset := _corgi.global_position - marker.global_position
	return Vector2(offset.x, offset.z).length_squared() <= INTERACT_DISTANCE_SQUARED


func _fail_configuration(message: String) -> void:
	set_process(false)
	set_process_unhandled_input(false)
	_hint.text = "This chapter is not set up to play."
	push_error("%s: %s" % [name, message])
