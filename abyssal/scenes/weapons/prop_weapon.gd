@tool
extends Node3D
## WeaponProps의 모양을 손에 쥐는 무기로 만든다.

@export var piece := "w_ash_sword"


func _ready() -> void:
	add_child(RegionProps.node(RegionProps.PREFIX + piece, 1.0, 0.35))
