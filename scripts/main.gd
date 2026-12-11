extends Node3D

@export var rooms: Array[PackedScene]
@onready var room_holder: Node3D = $RoomHolder
@onready var player: CharacterBody3D = $Player
@onready var color_rect: ColorRect = $CanvasLayer/ColorRect

var is_transitioning := false 

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	change_room()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func change_room() -> void: 
	if is_transitioning: 
		return 
	is_transitioning = true
	
	# Fade out
	var fade_to_black = create_tween() 
	fade_to_black.tween_property(color_rect, "color:a", 1.0, 0.4) 
	await fade_to_black.finished
	
	# Destroy previous Room if exists
	for c: Node in room_holder.get_children():
		room_holder.remove_child(c)
		c.queue_free()
			
	# Instatiate a random Room using @GlobalScope.seed()
	room_holder.add_child(rooms.pick_random().instantiate()) 
	
	# Spawn Player at Room's Spawn Point
	player.global_position = room_holder.get_child(0).get_node("SpawnPoint").global_position
	
	# Wire new door
	_on_room_loaded(room_holder.get_child(0))
	
	# Fade in 
	var fade_back_in = create_tween()
	fade_back_in.tween_property(color_rect, "color:a", 0.0, 0.4) 
	await fade_back_in.finished
	
	is_transitioning = false
	
func _on_room_loaded(room: Node) -> void: 
	var door: = room.get_node("Door")
	door.used.connect(_on_door_used)
	
func _on_door_used(door: Node3D) -> void: 
	change_room()
	print("Door used: ", door.name)
