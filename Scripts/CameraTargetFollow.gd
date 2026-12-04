extends Node2D

@export var Enabled: bool = true
@export var Offset: Vector2 = Vector2.ZERO
@export_range(0,100,1,"prefer_slider","suffix:%") var TargetFocus: float = 25:
	set(v):
		TargetFocus = v
		Weight = v * 0.01
var Weight: float = .25
@onready var Collider: Area2D = $Area2D
var Target: Vector2:
	get():
		return global_position + Offset

func _ready() -> void:
	add_to_group(&"CameraTargets")
