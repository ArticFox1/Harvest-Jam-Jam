extends Button

var Last: bool = false

@onready var SelectSound: AudioStreamPlayer = $AudioStreamPlayer
@onready var GameManager: Node2D = $"../../.."
@onready var Menu: Control = $".."

func _ready() -> void:
	pressed.connect(
		func (): 
			GameManager.SetupLevel(&"Level1")
			GameManager.GameStart.emit()
			Menu.visible = false
			)

func _process(_delta: float) -> void:
	var New: bool = is_hovered()
	if Last != New and New:
		SelectSound.pitch_scale = randf_range(0.75,1.25)
		SelectSound.play()
	Last = New
