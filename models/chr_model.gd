extends Node3D
class_name ChrModel

@export var prop_rotatable :float= 0.0
@export var prop_movable :float= 0.0
@export var prop_cancellable_by_move :bool

@onready var armature :Node3D= get_node_or_null("%Armature")
@onready var anim_player :AnimationPlayer= _find_first_node("AnimationPlayer")
@onready var skeleton_3d :Skeleton3D= _find_first_node("Skeleton3D")
var boneid_root :int= -1

func _ready():
	if skeleton_3d != null:
		boneid_root = _find_root_bone()

func _find_root_bone() -> int:
	for i in skeleton_3d.get_bone_count():
		if String(skeleton_3d.get_bone_name(i)).to_lower() == "root":
			return i
	return -1

func _find_first_node(type_name: String) -> Node:
	var found = find_children("*", type_name, true, false)
	return found[0] if not found.is_empty() else null

func get_root_motion_basis() -> Basis:
	if armature != null:
		return armature.global_transform.basis
	if skeleton_3d != null:
		return skeleton_3d.global_transform.basis
	return global_transform.basis

func get_root_motion_track() -> NodePath:
	if anim_player == null or skeleton_3d == null or boneid_root < 0:
		return NodePath()
	var bone_name :String= skeleton_3d.get_bone_name(boneid_root)
	for anim_name in anim_player.get_animation_list():
		var anim :Animation= anim_player.get_animation(anim_name)
		for i in anim.get_track_count():
			var track_path :NodePath= anim.track_get_path(i)
			if str(track_path).ends_with(":" + bone_name):
				return track_path
	return NodePath(str(get_path_to(skeleton_3d)) + ":" + bone_name)
