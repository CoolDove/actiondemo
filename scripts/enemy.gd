class_name Enemy
extends CharacterBody3D

## 敌人基类/类型：默认 300 点生命，被打死后短暂停留再消失。
## 模型和待机动画放在敌人场景里（enemy_joker.tscn 使用 Joker 模型）。

signal health_changed(health: float, max_health: float)
signal died

@export var max_health = 300.0
@export var idle_animation = &"actions/idle"
@export var death_delay = 1.0

var gravity :float = ProjectSettings.get_setting("physics/3d/default_gravity")
var health = 0.0
var is_dead = false

@onready var model :ChrModel = %Model
@onready var health_label :Label3D = %HealthLabel

func _ready():
	health = max_health
	_update_health_label()
	if model != null and model.anim_player != null and model.anim_player.has_animation(idle_animation):
		model.anim_player.play(idle_animation)

func take_damage(amount: float):
	if is_dead:
		return
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	_update_health_label()
	if health <= 0.0:
		_die()

func _die():
	is_dead = true
	health_label.text = "DEAD"
	%CollisionShape3D.set_deferred("disabled", true)
	died.emit()
	await get_tree().create_timer(death_delay).timeout
	queue_free()

func _update_health_label():
	health_label.text = "HP %d / %d" % [int(health), int(max_health)]

func _physics_process(delta: float):
	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()
