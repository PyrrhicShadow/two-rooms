extends Control

@onready var start_button: Button = $VBoxContainer/Button

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	start_button.pressed.connect(_start_game)
	start_button.grab_focus()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _start_game() -> void: 
	get_tree().change_scene_to_file("res://scenes/main.tscn")
