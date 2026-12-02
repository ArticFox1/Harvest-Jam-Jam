extends VirtualJoystick

func _ready() -> void:
	var GameManager = get_node("../../..")
	#visible = false
	if (GameManager.IsMobile):
		visible = true
