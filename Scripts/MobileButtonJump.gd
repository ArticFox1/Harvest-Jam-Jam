extends Button

func _ready() -> void:
	var GameManager = get_node("../../..")
	visible = false
	if (GameManager.IsMobile):
		visible = true
		button_down.connect(Held)

func Held() -> void:
	Input.action_press(&"Jump")
