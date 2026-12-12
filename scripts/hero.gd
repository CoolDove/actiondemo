class_name Hero
extends CharacterBody3D

## 玩家操作角色的基类。
## 负责输入、相机绑定、移动、动画树驱动，以及一套临时的近战攻击判定。
## 具体角色（例如 BruceLee）通过派生脚本调整数值与节奏，模型和动画树放在各自的场景里。

signal attack_started
signal attack_hit(target: Node, damage: float)

const STATE_LOCOMOTION = &"Locomotion"
const STATE_ACTION = &"Action"
const LOCOMOTION_BLEND_PARAM = "parameters/Locomotion/blend_position"

@export_category("Basic")
@export var mouse_sensitivity = 0.2
@export var rotation_speed = 10.0

@export_category("Move Feeling")
@export var move_startup_time = 0.6
@export var move_stop_time = 0.3

@export_category("Attack")
## 临时攻击判定：在命中窗口内做一次球形查询，同一个目标每次攻击只结算一次。
@export var attack_damage = 100.0
@export var attack_duration = 0.6
@export var attack_hit_window = Vector2(0.15, 0.35)
@export var attack_reach = 1.0
@export var attack_radius = 0.7
@export var attack_height = 1.0
@export var attack_collision_mask = 2

var gravity :float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_anchor :Node3D = %CameraAnchor
@onready var model :ChrModel = %Model
@onready var anim_tree :AnimationTree = %AnimationTree

var camera_input = Vector2.ZERO
var move_input = Vector2.ZERO
var movement_weight = 0.0

var camera_pivot :Node3D
var camera :Camera3D

var _attack_active = false
var _attack_elapsed = 0.0
var _hit_targets :Array[Node] = []

func _ready():
	configure_character()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_bind_animation_tree()

## 子类在这里配置自己的数值与节奏。
func configure_character():
	pass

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
	return get_state_machine().get_current_node()

func animation_travel(target: String):
	get_state_machine().travel(target)

func get_root_motion_position() -> Vector3:
	return model.get_root_motion_basis() * anim_tree.get_root_motion_position()

func is_attacking() -> bool:
	return _attack_active

## 角色朝向（模型面朝 +Z，与现有场景保持一致）。
func get_forward() -> Vector3:
	return global_transform.basis.z

## 开始一次攻击，返回是否成功触发。
func attack() -> bool:
	if _attack_active:
		return false
	_attack_active = true
	_attack_elapsed = 0.0
	_hit_targets.clear()
	animation_travel(STATE_ACTION)
	attack_started.emit()
	return true

func _update_attack(delta: float):
	if not _attack_active:
		return
	_attack_elapsed += delta
	if _attack_elapsed >= attack_hit_window.x and _attack_elapsed <= attack_hit_window.y:
		_apply_attack_hit()
	if _attack_elapsed >= attack_duration:
		_attack_active = false

## 临时攻击判定：角色身前的一个球体，命中带 take_damage 方法的节点。
func _apply_attack_hit():
	var shape = SphereShape3D.new()
	shape.radius = attack_radius
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), global_position + Vector3.UP * attack_height + get_forward() * attack_reach)
	query.collision_mask = attack_collision_mask
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var space = get_world_3d().direct_space_state
	for hit in space.intersect_shape(query, 16):
		_damage_target(hit.collider)

func _damage_target(target: Node) -> void:
	if not is_instance_valid(target) or _hit_targets.has(target):
		return
	if not target.has_method("take_damage"):
		return
	_hit_targets.append(target)
	target.take_damage(attack_damage)
	attack_hit.emit(target, attack_damage)

func _unhandled_input(event):
	if event is InputEventMouseMotion and camera != null:
		camera_input = Vector2(-event.relative.x, -event.relative.y) * mouse_sensitivity
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(_delta):
	camera_input = Vector2.ZERO
	move_input = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	if Input.is_action_just_pressed("attack_light"):
		attack()

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta

	_update_attack(delta)
	_update_camera(delta)
	_update_movement(delta)
	move_and_slide()

func _update_camera(delta: float):
	if camera_pivot == null:
		return
	camera_pivot.global_rotate(Vector3.UP, camera_input.x * delta)
	camera_pivot.global_rotate(camera_pivot.basis.x, camera_input.y * delta)
	var euler = camera_pivot.global_basis.get_euler(EULER_ORDER_YXZ)
	euler.x = clamp(euler.x, deg_to_rad(-30.0), deg_to_rad(10.0))
	camera_pivot.global_rotation = euler

func _update_movement(delta: float):
	if camera_pivot == null:
		return

	var cam_forward = camera_pivot.global_transform.basis.z
	cam_forward.y = 0
	cam_forward = cam_forward.normalized()
	var cam_right = camera_pivot.global_transform.basis.x
	cam_right.y = 0
	cam_right = cam_right.normalized()

	var move_target = 1.0 if move_input else 0.0
	var move_duration = move_startup_time if move_input else move_stop_time
	movement_weight = move_toward(movement_weight, move_target, (1.0 / move_duration) * delta)
	anim_tree.set(LOCOMOTION_BLEND_PARAM, movement_weight)

	if move_input:
		var target_direction = (cam_right * move_input.x + cam_forward * -move_input.y).normalized()
		var target_angle = atan2(target_direction.x, target_direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta * model.prop_rotatable)
		if model.prop_cancellable_by_move and get_current_animation_state() != STATE_LOCOMOTION:
			get_state_machine().next()
			_attack_active = false

	var velocity_y = velocity.y
	var root_motion_position = get_root_motion_position()
	velocity = root_motion_position / delta
	velocity.y = velocity_y
