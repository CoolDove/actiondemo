extends CharacterBody3D

@export_category("Basic")
@export var mouse_sensitivity := 0.2
@export var rotation_speed := 10.0

@export_category("Move Feeling")
@export var move_startup_time := 0.6
@export var move_stop_time := 0.3

@export_category("Model")
@export var alternate_model :PackedScene
@export var third_model :PackedScene
@export var fourth_model :PackedScene
@export var fifth_model :PackedScene

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_anchor = %CameraAnchor
@onready var model: ChrModel = $Model
@onready var anim_tree :AnimationTree= %AnimationTree

var camera_input: Vector2
var move_input: Vector2
var movement_weight := 0.0

var input_attack : bool

var camera_pivot: Node3D
var camera: Camera3D

var default_model_scene :PackedScene

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if default_model_scene == null and model != null and not model.scene_file_path.is_empty():
		default_model_scene = load(model.scene_file_path)
	_bind_animation_tree()

func _bind_animation_tree():
	if model == null or model.anim_player == null:
		return
	anim_tree.anim_player = anim_tree.get_path_to(model.anim_player)
	anim_tree.root_node = anim_tree.get_path_to(model)
	anim_tree.advance_expression_base_node = anim_tree.get_path_to(model)
	anim_tree.root_motion_track = model.get_root_motion_track()

func get_state_machine() -> AnimationNodeStateMachinePlayback:
	return anim_tree["parameters/playback"]

func get_current_animation_state() -> StringName:
	var state_machine :AnimationNodeStateMachinePlayback= get_state_machine()
	return state_machine.get_current_node()

func animation_travel(target: String):
	get_state_machine().travel(target)

func get_root_motion_position() -> Vector3:
	return model.get_root_motion_basis() * anim_tree.get_root_motion_position()

func toggle_model():
	if not _is_idle():
		return
	var scenes :Array[PackedScene] = _get_model_scenes()
	if scenes.size() < 2:
		return
	var current_index = _get_current_model_index(scenes)
	_rebuild_boy(scenes[(current_index + 1) % scenes.size()])

func _get_model_scenes() -> Array[PackedScene]:
	var scenes :Array[PackedScene] = []
	if default_model_scene != null:
		scenes.append(default_model_scene)
	if alternate_model != null:
		scenes.append(alternate_model)
	if third_model != null:
		scenes.append(third_model)
	if fourth_model != null:
		scenes.append(fourth_model)
	if fifth_model != null:
		scenes.append(fifth_model)
	return scenes

func _get_current_model_index(scenes: Array[PackedScene]) -> int:
	if model == null:
		return -1
	var current_path :String = model.scene_file_path
	for i in scenes.size():
		if scenes[i].resource_path == current_path:
			return i
	return -1

func _is_idle() -> bool:
	return get_current_animation_state() == "Locomotion" and is_zero_approx(movement_weight)

func _rebuild_boy(scene: PackedScene):
	var boy_scene_path :String= scene_file_path
	if boy_scene_path.is_empty():
		boy_scene_path = "res://objects/boy.tscn"
	var boy_scene :PackedScene= load(boy_scene_path)
	if boy_scene == null:
		return
	var new_boy = boy_scene.instantiate()
	var placeholder = new_boy.get_node_or_null("Model")
	var model_index :int= 0
	if placeholder != null:
		model_index = placeholder.get_index()
		new_boy.remove_child(placeholder)
		placeholder.free()
	var new_model = scene.instantiate()
	new_model.name = "Model"
	new_boy.add_child(new_model)
	new_boy.move_child(new_model, model_index)
	new_boy.position = position
	new_boy.rotation = rotation
	new_boy.velocity = velocity
	new_boy.movement_weight = movement_weight
	new_boy.default_model_scene = default_model_scene
	new_boy.camera_pivot = camera_pivot
	new_boy.camera = camera
	var parent = get_parent()
	var boy_index :int= get_index()
	var boy_name :String= name
	parent.remove_child(self)
	new_boy.name = boy_name
	parent.add_child(new_boy)
	parent.move_child(new_boy, boy_index)
	if camera_pivot != null:
		camera_pivot.set("target", new_boy.camera_anchor)
	queue_free()

func _unhandled_input(event):
	if camera == null:
		return
	if event is InputEventMouseMotion:
		var horizontal :float= -event.relative.x * mouse_sensitivity
		var vertical   :float= -event.relative.y * mouse_sensitivity
		camera_input = Vector2(horizontal, vertical)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_TAB:
			toggle_model()

func _process(_delta):
	camera_input = Vector2.ZERO
	move_input = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	if !input_attack: input_attack = Input.is_action_just_pressed("attack_light")

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta

	if camera_pivot != null:
		camera_pivot.global_rotate(Vector3.UP, camera_input.x * delta)
		camera_pivot.global_rotate(camera_pivot.basis.x, camera_input.y * delta)
		var euler := camera_pivot.global_basis.get_euler(EULER_ORDER_YXZ)
		euler.x = clamp(euler.x, deg_to_rad(-30.0), deg_to_rad(10.0))
		camera_pivot.global_rotation = euler

		var cam_forward = camera_pivot.global_transform.basis.z
		cam_forward.y = 0
		cam_forward = cam_forward.normalized()
		var cam_right = camera_pivot.global_transform.basis.x
		cam_right.y = 0
		cam_right = cam_right.normalized()

		var move_target = 1.0 if move_input else 0.0
		var move_duration = move_startup_time if move_input else move_stop_time
		movement_weight = move_toward(movement_weight, move_target, (1.0 / move_duration) * delta)
		anim_tree.set("parameters/Locomotion/blend_position", movement_weight)

		if move_input:
			var target_direction = (cam_right * move_input.x + cam_forward * -move_input.y).normalized()
			var target_angle := atan2(target_direction.x, target_direction.z)
			rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta * model.prop_rotatable)
			if model.prop_cancellable_by_move && get_current_animation_state() != "Locomotion":
				get_state_machine().next()

		var velocity_y := velocity.y
		var root_motion_position :Vector3= get_root_motion_position()
		velocity = root_motion_position / delta
		velocity.y = velocity_y

		if input_attack:
			animation_travel("Action")
			input_attack = false
	move_and_slide()
