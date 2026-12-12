extends Node3D

@export var safe_rooms: Array[PackedScene]
@export var void_room: PackedScene
@onready var room_holder: Node3D = $RoomHolder
@onready var player: CharacterBody3D = $Player
@onready var color_rect: ColorRect = $CanvasLayer/ColorRect

var is_transitioning := false 
var current_room: Room 
var neighbor_room: Room 
var _fade_speed := 2.0
var _rng := RandomNumberGenerator.new()

# Room weights & pity 
# TODO: move to Array[RoomEntry] (see _get_room_weighted)
var pity_normal := 0 
var pity_hazard := 0
var pity_story := 0
var weight_safe := 80.0
var weight_void := 20.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	respawn()
	
func _process(delta: float) -> void:
	if player.global_position.y < -20.0: 
		kill_player()

func _register_room(room: Room) -> void: 
	room.player_entered.connect(_on_player_entered_room)
	for door in room.get_doors(): 
		door.set_kind(_get_room_weighted())
		door.used.connect(_on_door_used)
		door.closed.connect(_on_door_closed)
		door.warning_started.connect(_set_alarm.bind(true))
		door.warning_ended.connect(_set_alarm.bind(false))
		door.grace_expired.connect(kill_player)

func _get_room_safe() -> Room: 
	return safe_rooms.pick_random().instantiate() 
	
func _get_room_weighted() -> RoomKinds.Kind: 
	# TODO: implement other room types 
	# determine probability of encountering each type 
	# Create RoomEntry Resource subclass with scene, kind, & weight
	
	# Roll for a room type
	var idx := _rng.rand_weighted(PackedFloat32Array([weight_safe, weight_void]))
	
	if idx == 1:
		return RoomKinds.Kind.VOID

	return RoomKinds.Kind.SAFE

func _spawn_room_at(door_a: Door) -> Room: 
	# Pick new room
	var room: Room = null 
	match door_a.kind: 
		RoomKinds.Kind.SAFE: 
			room = _get_room_safe()
		RoomKinds.Kind.VOID:
			room = void_room.instantiate()
		_: 
			room = _get_room_safe()
	
	room_holder.add_child(room)
	
	# Pick connecting door 
	var door_b: Door = room.get_doors().pick_random()
	
	# Place new room so door_b coincides with door_a, facing the opposite way
	var b_local := room.global_transform.affine_inverse() * door_b.global_transform
	var flip := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	room.global_transform = door_a.global_transform * flip * b_local.affine_inverse()
	
	# Assign door pairs & colliders
	door_a.partner = door_b
	door_b.partner = door_a
	_register_room(room) 
	# mirrored door decorations
	door_b.set_kind(door_a.kind) 
	
	return room
	
func _on_player_entered_room(room: Room) -> void: 
	if room == current_room: 
		return 
		
	neighbor_room = current_room # the room player just left becomes the one behind them 
	current_room = room 

# Respawns player to the center of a safe room
func respawn() -> void: 
	if is_transitioning: 
		return 
	is_transitioning = true
	
	# Disable player movement
	player.set_controls_enabled(false)
	
	# Fade out
	var fade_to_black = create_tween() 
	fade_to_black.tween_property(color_rect, "color:a", 1.0, _fade_speed) 
	await fade_to_black.finished
	
	# Destroy previous Room if exists
	for c: Node in room_holder.get_children():
		room_holder.remove_child(c)
		c.queue_free()

	# Instatiate a random Room using @GlobalScope.seed()
	var new_room: Node = _get_room_safe()
	room_holder.add_child(new_room) 
	
	# Spawn Player at Room's Spawn Point
	player.freeze_player_body()
	player.global_position = new_room.get_node("SpawnPoint").global_position
	
	# Wire new door
	neighbor_room = null 
	current_room = new_room as Room 
	_register_room(new_room)
	
	# Fade in 
	var fade_back_in = create_tween()
	fade_back_in.tween_property(color_rect, "color:a", 0.0, _fade_speed/2.0) 
	await fade_back_in.finished
	
	is_transitioning = false
	
	# Re-enable player movement 
	player.set_controls_enabled(true)
	
func _on_door_used(door: Node3D) -> void: 
	print("Door used: ", door.name)
	if neighbor_room != null: # one open doorway at a time
		return 
	neighbor_room = _spawn_room_at(door)
	door.open()

func _on_door_closed() -> void: 
	if neighbor_room == null: 
		return 
	neighbor_room.queue_free()
	neighbor_room = null

func _set_alarm(on: bool) -> void: 
	current_room.set_alarm(on)
	neighbor_room.set_alarm(on)

func kill_player() -> void: 
	# TODO: add additional death effects
	print("Player died! Respawning...")
	respawn()
