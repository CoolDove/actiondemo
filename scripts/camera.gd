extends Node3D

## 第三人称相机支架：跟随玩家角色的相机锚点，并把自身与控制用的相机交给角色。

@export var target : Node3D

func _ready():
	await get_tree().process_frame
	var hero :Hero = get_tree().get_first_node_in_group("hero")
	if hero == null:
		return
	target = hero.camera_anchor
	hero.camera_pivot = self
	hero.camera = %Camera3D

func _process(_delta: float):
	if target == null:
		return
	global_position = target.global_position
