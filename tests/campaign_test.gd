extends SceneTree

const Campaign := preload("res://campaign/campaign.gd")
const Chapter := preload("res://campaign/chapter.gd")

var _failures: int = 0


func _initialize() -> void:
	await process_frame
	var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("The project's main scene could not be loaded.")
		quit(1)
		return

	await _play_campaign(packed, false)
	await _play_campaign(packed, true)
	if _failures == 0:
		print("PASS: campaign playthrough and chapter insertion")
	quit(1 if _failures > 0 else 0)


func _play_campaign(packed: PackedScene, insert_chapter: bool) -> void:
	var campaign := packed.instantiate() as Campaign
	if not _check(campaign != null, "The project boots into the campaign"):
		return
	if insert_chapter:
		campaign.chapters.insert(1, preload("res://levels/homecoming.tscn"))
	root.add_child(campaign)
	var ending := campaign.get_node("%Ending") as CanvasLayer
	_check(not ending.visible, "The ending stays hidden at the start")
	await _play_yard(campaign, not insert_chapter)

	var first_homecoming := _chapter(campaign)
	var entered_homecoming := _check(
		first_homecoming != null and first_homecoming.chapter_title == "Homecoming",
		"The yard leads to Homecoming"
	)
	if entered_homecoming:
		var first_id := first_homecoming.get_instance_id()
		if insert_chapter:
			await _play_homecoming(first_homecoming)
			var last_chapter := _chapter(campaign)
			_check(not ending.visible, "Finishing an inserted chapter does not roll the ending")
			if _check(
				last_chapter != null and last_chapter.get_instance_id() != first_id,
				"The next ordered entry loads as a fresh chapter"
			):
				await _play_homecoming(last_chapter)
		else:
			await _interact()
			_check(not ending.visible and _chapter(campaign) == first_homecoming,
				"The front door cannot be used from the spawn point")
			await _play_homecoming(first_homecoming)

	_check(ending.visible and _chapter(campaign) == null, "The final chapter shows the ending")
	campaign.queue_free()
	await process_frame


func _play_yard(campaign: Campaign, check_gating: bool) -> void:
	var yard := _chapter(campaign)
	if not _check(yard != null and yard.chapter_title == "Starter Yard", "Starter Yard starts first"):
		return
	var corgi := yard.get_node("%Corgi") as CharacterBody3D
	var scarf := yard.get_node("Objectives/ScarfMarker") as Marker3D
	var gate := yard.get_node("Objectives/GateMarker") as Marker3D
	if check_gating:
		await _check_corgi_rig(corgi)
		await _check_camera(corgi)
		await _walk_to(corgi, gate.global_position)
		await _interact()
		_check(_chapter(campaign) == yard and scarf.visible and not gate.visible,
			"The gate cannot skip the scarf objective")
	await _walk_to(corgi, scarf.global_position)
	await _interact()
	_check(not scarf.visible and gate.visible, "Sniffing the scarf reveals the next objective")
	await _walk_to(corgi, gate.global_position)
	await _interact()


func _play_homecoming(chapter: Chapter) -> void:
	var corgi := chapter.get_node("%Corgi") as CharacterBody3D
	var doorstep := chapter.get_node("Objectives/DoorstepMarker") as Marker3D
	await _walk_to(corgi, doorstep.global_position)
	await _interact()


func _check_corgi_rig(corgi: CharacterBody3D) -> void:
	var coat := corgi.find_child("CoatMesh", true, false) as MeshInstance3D
	if not _check(coat != null and coat.skin != null, "The corgi renders a skinned coat"):
		return
	var skeleton := coat.get_node_or_null(coat.skeleton) as Skeleton3D
	if not _check(skeleton != null, "The coat is bound to the imported skeleton"):
		return
	var foreleg := skeleton.find_bone(&"ForeL")
	var head := skeleton.find_bone(&"Head")
	if not _check(foreleg >= 0 and head >= 0, "The corgi rig includes the animated joints"):
		return

	var resting := skeleton.get_bone_pose_rotation(foreleg)
	_send_key(KEY_W, true)
	var moved := false
	for step: int in range(18):
		await physics_frame
		if resting.angle_to(skeleton.get_bone_pose_rotation(foreleg)) > 0.12:
			moved = true
	_send_key(KEY_W, false)
	_check(moved, "The foreleg animates while moving")

	corgi.call(&"sniff")
	var lowered := false
	for step: int in range(18):
		await physics_frame
		var forward := skeleton.get_bone_pose_rotation(head) * Vector3.FORWARD
		if forward.y < -0.2:
			lowered = true
	_check(lowered, "Sniffing lowers the skinned head")


func _check_camera(corgi: CharacterBody3D) -> void:
	var arm := corgi.get_node("CameraPivot/SpringArm3D") as SpringArm3D
	var camera := arm.get_node("Camera3D") as Camera3D
	await physics_frame
	await physics_frame
	var offset := camera.global_position - corgi.global_position
	_check(camera.is_current() and offset.y > 0.7 and offset.y < 1.65 and offset.z > 2.0,
		"The active camera trails close to the corgi and near ground level")

	await _walk_axis(corgi, Vector3.AXIS_X, 2.84, KEY_A, KEY_D)
	_send_orbit_button(true)
	var quarter_turn := PI / 2.0 / float(corgi.get("look_sensitivity"))
	_send_orbit_motion(-quarter_turn)
	for step: int in range(3):
		await physics_frame
	_check(arm.get_hit_length() < 0.85 and camera.get_camera_transform().origin.x < 3.4,
		"Orbiting against an alley wall pulls the camera inward")

	var start := corgi.position
	_send_key(KEY_W, true)
	for step: int in range(10):
		await physics_frame
	_send_key(KEY_W, false)
	_check(corgi.position.x < start.x - 0.25 and absf(corgi.position.z - start.z) < 0.08,
		"Forward movement follows the rotated camera")
	_send_orbit_motion(quarter_turn)
	_send_orbit_button(false)


func _walk_to(corgi: CharacterBody3D, target: Vector3) -> void:
	await _walk_axis(corgi, Vector3.AXIS_X, target.x, KEY_A, KEY_D)
	await _walk_axis(corgi, Vector3.AXIS_Z, target.z, KEY_UP, KEY_DOWN)
	_check(corgi.is_on_floor(), "The corgi stays on the terrain during movement")


func _walk_axis(
	corgi: CharacterBody3D, axis: int, target: float, negative: Key, positive: Key
) -> void:
	var key := positive if target > corgi.position[axis] else negative
	if absf(target - corgi.position[axis]) <= 0.1:
		return

	_send_key(key, true)
	for step: int in range(240):
		await physics_frame
		if absf(target - corgi.position[axis]) <= 0.1:
			break
	_send_key(key, false)
	_check(absf(target - corgi.position[axis]) <= 0.1, "Keyboard movement reaches the target")


func _interact() -> void:
	_send_key(KEY_E, true)
	_send_key(KEY_E, false)
	await process_frame
	await process_frame


func _send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	_send_input(event)


func _send_orbit_button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	_send_input(event)


func _send_orbit_motion(pixels: float) -> void:
	var event := InputEventMouseMotion.new()
	event.screen_relative = Vector2(pixels, 0)
	_send_input(event)


func _send_input(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _chapter(campaign: Campaign) -> Chapter:
	for child in campaign.get_children():
		if child is Chapter:
			return child as Chapter
	return null


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_failures += 1
		push_error(message)
	return condition
