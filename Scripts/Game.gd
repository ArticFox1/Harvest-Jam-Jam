extends Node2D

const DeadBody: PackedScene = preload("res://Harvest-Jam-Jam/Scenes/LevelEffects/DeadPlayer.tscn") as PackedScene
@onready var Player: Node2D = get_node("Player/PlayerCharacter") as Node2D
@onready var Camera: Camera2D = get_node("Camera2D")
@onready var LevelContainer: Node2D = get_node("Level")
@onready var BodyContainer: Node2D = get_node("DeadBodies")
@onready var Fade: CanvasModulate = get_node("Fade")
@onready var IsMobile: bool = (
	OS.has_feature("android") or 
	OS.has_feature("ios") or 
	OS.has_feature("mobile") or 
	OS.has_feature("web_android") or 
	OS.has_feature("web_ios")
	)

var Levels := {
	&"Level1": preload("res://Harvest-Jam-Jam/Scenes/Levels/Level1.tscn") as PackedScene,
	&"Level2": preload("res://Harvest-Jam-Jam/Scenes/Levels/Level2.tscn") as PackedScene,
	&"Level3": preload("res://Harvest-Jam-Jam/Scenes/Levels/Level3.tscn") as PackedScene,
	&"Level4": preload("res://Harvest-Jam-Jam/Scenes/Levels/Level4.tscn") as PackedScene,
	&"Level5": preload("res://Harvest-Jam-Jam/Scenes/Levels/Level5.tscn") as PackedScene,
	&"Level6": preload("res://Harvest-Jam-Jam/Scenes/Levels/Level6.tscn") as PackedScene,
	&"Level7": preload("res://Harvest-Jam-Jam/Scenes/Levels/Level7.tscn") as PackedScene,
	&"Level8": preload("res://Harvest-Jam-Jam/Scenes/Levels/Level8.tscn") as PackedScene,
	&"LevelEnd": preload("res://Harvest-Jam-Jam/Scenes/Levels/LevelEnd.tscn") as PackedScene,
}

var UndoSaves: Array[SaveState]

var LevelName: StringName

signal SetupStart
signal SetupEnd
signal GameStart

func QueueFreeChildren(Parent: Node) -> void:
	for i in Parent.get_children():
		i.queue_free()

func ExitLevel(Next: StringName) -> void:
	Player.CanMove = false
	await get_tree().create_timer(0.5).timeout
	SetupLevel(Next)
	Player.CanMove = true

func DeathSignal() -> void:
	var New = DeadBody.instantiate()
	BodyContainer.call_deferred(&"add_child",New)
	New.global_position = Player.global_position
	var LastSave = UndoSaves.back()
	var NewSave = SaveState.new()
	if LastSave:
		NewSave.CheckPoints.append_array(LastSave.CheckPoints)
		NewSave.Dead = LastSave.Dead
		NewSave.Dead.append(New.name.validate_node_name())
		NewSave.DeadPosition = LastSave.DeadPosition
		NewSave.DeadPosition.append(New.global_position)
		NewSave.Respawn = Player.RespawnPoint
	else:
		NewSave.Dead.append(New.name)
		NewSave.Respawn = Player.RespawnPoint
	UndoSaves.append(NewSave)
	await get_tree().create_timer(0).timeout
	Camera.global_position = Camera.ClampPosition(Player.global_position)

func RestartSignal() -> void:
	SetupLevel(LevelName)
	if has_node("Level/"+LevelName+"/PlayerSpawn"):
		Player.RespawnPoint = get_node("Level/"+LevelName+"/PlayerSpawn").global_position
	Player.global_position = Player.RespawnPoint

func UndoSignal() -> void:
	if UndoSaves.size() < 2:
		return
	UndoSaves.pop_back()
	ReadSaveState(UndoSaves.back())

func CheckpointSignal(Checkpoint:AnimatedSprite2D,NewPosition:Vector2) -> void:
	Player.RespawnPoint = NewPosition
	var LastSave = UndoSaves.back()
	var NewSave = SaveState.new()
	if LastSave:
		NewSave.CheckPoints = LastSave.CheckPoints
		NewSave.CheckPoints.append(Checkpoint.name)
		NewSave.Dead.append_array(LastSave.Dead)
		NewSave.DeadPosition.append_array(LastSave.DeadPosition)
		NewSave.Respawn = Player.RespawnPoint
	else:
		NewSave.CheckPoints.append(Checkpoint.name)
		NewSave.Respawn = Player.RespawnPoint
	UndoSaves.append(NewSave)
	if Player.velocity.x < 0:
		Checkpoint.flip_h = true

func ReadSaveState(Save: SaveState) -> void:
	if not Save:
		return
	for Body in BodyContainer.get_children():
		Body.free()
	Player.RespawnPoint = Save.Respawn
	Player.global_position = Player.RespawnPoint
	var i: int = 0
	for BodyName in Save.Dead:
		var New = DeadBody.instantiate()
		BodyContainer.call_deferred(&"add_child",New)
		New.name = BodyName
		New.global_position = Save.DeadPosition[i]
		i += 1
	for Checkpoint in get_tree().get_nodes_in_group(&"Checkpoints"):
		Checkpoint.play(&"Unbroken")
		if Checkpoint.name.validate_node_name() == Save.name:
			Checkpoint.play(&"Broken")

func SetupLevel(Name: StringName) -> void:
	if not Levels[Name]:
		print("Not a valid level name")
	SetupStart.emit(Name)
	for i in get_tree().get_nodes_in_group(&"Checkpoints"):
		i.Checkpoint.disconnect(CheckpointSignal)
	for i in get_tree().get_nodes_in_group(&"LevelExits"):
		i.EndReached.disconnect(ExitLevel)
	UndoSaves.clear()
	LevelName = Name
	QueueFreeChildren(LevelContainer)
	QueueFreeChildren(BodyContainer)
	await get_tree().create_timer(0).timeout
	var NewLevel = Levels[Name].instantiate()
	await LevelContainer.call_deferred("add_child",NewLevel)
	await get_tree().create_timer(0).timeout
	if has_node("Level/"+LevelName+"/PlayerSpawn"):
		Player.global_position = get_node("Level/"+LevelName+"/PlayerSpawn").global_position
		Player.RespawnPoint = Player.global_position
		Camera.global_position = Camera.ClampPosition(Player.global_position)
	for i in get_tree().get_nodes_in_group(&"Checkpoints"):
		i.Checkpoint.connect(CheckpointSignal)
	for i in get_tree().get_nodes_in_group(&"LevelExits"):
		i.EndReached.connect(ExitLevel)
	var StartSave = SaveState.new()
	StartSave.Respawn = Player.RespawnPoint
	UndoSaves.append(StartSave)
	SetupEnd.emit(Name)

func _ready() -> void:
	Player.Died.connect(DeathSignal)
	Player.Restart.connect(RestartSignal)
	Player.Undo.connect(UndoSignal)
