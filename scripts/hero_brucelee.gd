class_name BruceLee
extends Hero

## 双截棍主角。基类负责输入、移动和动画树，这里只配置这名角色自己的动作节奏。
## 动画片段来自 anim_shuangjiegun（idle light / combo1 atk1）。

func configure_character():
	# combo1 atk1 长度约 0.55s，棍子扫过身前时结算伤害
	attack_damage = 100.0
	attack_duration = 0.55
	attack_hit_window = Vector2(0.12, 0.32)
	attack_reach = 0.9
	attack_radius = 0.8
