extends Node3D

@export var safe_rooms: Array[PackedScene]
@export var hazard_rooms: Array[PackedScene]
@export var fatal_rooms: Array[PackedScene]
@export var void_room: PackedScene
@export var story_rooms: Array[PackedScene]
@export var end_rooms: Array[PackedScene]
@export var missing_room: PackedScene

@onready var room_holder: Node3D = $RoomHolder
@onready var player: CharacterBody3D = $Player
@onready var color_rect: ColorRect = $CanvasLayer/ColorRect
@onready var reticle: Control = $CanvasLayer/Control

const DOOR_GAP := 0.6

var is_transitioning := false 
var current_room: Room 
var neighbor_room: Room 
var _fade_speed := 2.0
var _rng := RandomNumberGenerator.new()
var _end_tween: Tween
var _end_scene_length := 5.0

@export var pity_counters := {
	RoomKinds.Kind.SAFE: 0, 
	RoomKinds.Kind.HAZARD: 0,
	RoomKinds.Kind.FATAL: 0,
	RoomKinds.Kind.STORY: 0,
	RoomKinds.Kind.END: 0,
}

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# apparently I have to initialize these in _ready() ?
	for pity: RoomKinds.Kind in pity_counters: 
		pity_counters[pity] = 0 
	respawn()
	
func _process(_delta: float) -> void:
	if player.global_position.y < -20.0: 
		kill_player()

func _register_room(room: Room, entry_door: Door = null) -> void: 
	room.player_entered.connect(_on_player_entered_room)
	
	var allow_deadly_doors := true
	var destination := RoomKinds.Kind.SAFE
	var deadly_door_count := 0
	for door in room.get_doors(): 
		# entry_door type already set by the previous door
		if door != entry_door: 
			allow_deadly_doors = true
			# Make sure at least 1 safe door spawns
			if deadly_door_count >= room.doors_root.get_child_count() -1:
				print("Force spawn safe door")
				allow_deadly_doors = false
			destination = _roll_kind(allow_deadly_doors) 
			door.set_kind(destination, RoomKinds.door_look(destination, room.kind))
			# Keep count of how many deady door types already assigned
			if RoomKinds.is_deadly(door.kind): 
				deadly_door_count += 1
		
		# Wire up doors after assignment
		door.used.connect(_on_door_used)
		door.closed.connect(_on_door_closed)
		door.warning_started.connect(_set_alarm.bind(true))
		door.warning_ended.connect(_set_alarm.bind(false))
		door.grace_expired.connect(kill_player)
		door.reroll_ready.connect(_on_door_reroll)

func _get_room_safe() -> Room: 
	return safe_rooms.pick_random().instantiate() 

func _get_room_hazard() -> Room: 
	return hazard_rooms.pick_random().instantiate()

func _get_room_fatal() -> Room: 
	return fatal_rooms.pick_random().instantiate()
	
func _get_room_void() -> Room: 
	return void_room.instantiate()
	
func _get_room_story() -> Room: 
	return story_rooms.pick_random().instantiate()
	
func _get_room_end() -> Room:
	return end_rooms.pick_random().instantiate()
	
func _roll_kind(allow_deadly := true) -> RoomKinds.Kind: 
	var kinds: Array[RoomKinds.Kind] = []
	var weights: Array[float] = []
	
	# Build allowed door type & weight arrays in parallel
	for k: RoomKinds.Kind in RoomKinds.BASE_WIEGHTS.keys(): 
		var w: float = RoomKinds.BASE_WIEGHTS[k]
		# If allow_deadly is true, add all door types; otherwise, only add non-deadly door types
		if allow_deadly or not RoomKinds.is_deadly(k): 
			kinds.append(k)
			if _pity_hit(k): 
				print(RoomKinds.Kind.find_key(k), " room pity reached")
				w *= RoomKinds.PITY_MULTIPLIERS[k]
			weights.append(w)

	# Roll for an allowed room type
	var rolled_kind = kinds[_rng.rand_weighted(weights)]
	# If STORY pity is hit and room rolled SAFE, replace with STORY
	if _pity_hit(RoomKinds.Kind.STORY) and rolled_kind == RoomKinds.Kind.SAFE: 
		rolled_kind = RoomKinds.Kind.STORY
	# If END pity is hit and room rolled STORY, replace with END
	if _pity_hit(RoomKinds.Kind.END) and rolled_kind == RoomKinds.Kind.STORY: 
		rolled_kind = RoomKinds.Kind.END
	
	return rolled_kind

func _pity_hit(k: RoomKinds.Kind) -> bool: 
	return RoomKinds.PITY_THRESHOLDS.has(k) and pity_counters[k] >= RoomKinds.PITY_THRESHOLDS[k]

func _spawn_room_at(door_a: Door) -> Room: 
	# Pick new room
	var room: Room = null 
	match door_a.kind: 
		RoomKinds.Kind.SAFE: 
			room = _get_room_safe()
		RoomKinds.Kind.HAZARD: 
			room = _get_room_hazard()
		RoomKinds.Kind.FATAL: 
			room = _get_room_fatal()
		RoomKinds.Kind.VOID:
			room = _get_room_void()
		RoomKinds.Kind.STORY: 
			room = _get_room_story()
		RoomKinds.Kind.END: 
			room = _get_room_end()
		_: 
			room = missing_room.instantiate()
	
	room_holder.add_child(room)
	
	# Pick connecting door 
	var door_b: Door = room.get_doors().pick_random()
	
	# Place new room so door_b lines up with door_a, facing the opposite way
	var gap := Transform3D(Basis.IDENTITY, Vector3(0, 0, DOOR_GAP))
	var b_local := room.global_transform.affine_inverse() * door_b.global_transform
	var flip := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	room.global_transform = door_a.global_transform * gap * flip * b_local.affine_inverse()
	
	# Assign door pairs & colliders
	door_a.partner = door_b
	door_b.partner = door_a
	# mirrored door decorations
	door_b.set_kind(door_a.kind, door_a.look_kind)
	# Assign new door types
	_register_room(room, door_b) 
	
	return room

func _record_encounter(kind: RoomKinds.Kind) -> void: 
	# SAFE rooms increment room encounters
	if kind == RoomKinds.Kind.SAFE: 
		print(RoomKinds.Kind.find_key(kind), " room encountered")
		pity_counters[kind] += 1
	else: 
		print(RoomKinds.Kind.find_key(kind), " room encountered")
		pity_counters[RoomKinds.Kind.SAFE] = 0
		
	# STORY rooms increment END pity 
	if kind == RoomKinds.Kind.STORY: 
		pity_counters[RoomKinds.Kind.END] += 1
		
	# All other room encounters count how many encounters since last encountered this particular type
	for pity: RoomKinds.Kind in pity_counters: 
		if pity != RoomKinds.Kind.SAFE and pity != RoomKinds.Kind.END: 
			if pity == kind: 
				pity_counters[pity] = 0
				print(RoomKinds.Kind.find_key(pity), " pity reset")
			else: 
				pity_counters[pity] += 1
		print(RoomKinds.Kind.find_key(pity), " room:", pity_counters[pity])

func _on_player_entered_room(room: Room) -> void: 
	print("Entering ", RoomKinds.Kind.find_key(room.kind))
	
	# Apply placeholder movement-speed hazard to player
	# TODO: create multiple unique hazard types and apply based on rolled hazard room
	player.set_speed_multiplier(0.5 if room.kind == RoomKinds.Kind.HAZARD else 1.0)
	
	# Kill the player upon entering a fatal room 
	if room.kind == RoomKinds.Kind.FATAL: 
		kill_player()

	if room == current_room: 
		return 
	
	# Record HAZARD room encounters at room entry
	if not room.encounter_counted and room.kind == RoomKinds.Kind.HAZARD: 
		_record_encounter(room.kind)
		room.encounter_counted = true
	
	neighbor_room = current_room # the room player just left becomes the one behind them 
	current_room = room 

func kill_player() -> void: 
	if player.controls_enabled == true: 
		# TODO: add additional death effects
		print("Player died! Respawning...")
		respawn()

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
	player.set_speed_multiplier(1.0)
	player.freeze_player_body()
	player.game_complete = false
	player.body.disabled = false
	player.global_position = new_room.get_node("SpawnPoint").global_position
	
	# Wire new door
	neighbor_room = null 
	current_room = new_room as Room 
	_register_room(new_room)
	
	# Do not increment safe room counter upon respawn
	current_room.encounter_counted = true 
	
	# Fade in 
	var fade_back_in = create_tween()
	fade_back_in.tween_property(color_rect, "color:a", 0.0, _fade_speed/2.0) 
	await fade_back_in.finished
	
	is_transitioning = false
	
	# Re-enable player movement 
	player.set_controls_enabled(true)
	
func end_scene() -> void: 
	# Placeholder ending cutscene inspired by The Beginner's Guide
	print("Game completed! Yay!") 
	player.freeze_player_body()
	player.body.disabled = true
	player.game_complete = true
	_new_end_tween()
	_end_tween.tween_interval(_end_scene_length)
	
	# After cutscene, return to splash
	_end_tween.tween_callback(_return_to_splash)

	
func _on_door_used(door: Door) -> void: 
	print("Door used: ", door.name)
	if neighbor_room != null: # one open doorway at a time
		return 
	
	# Record FATAL door encounters at door open
	if door.kind == RoomKinds.Kind.FATAL: 
		print("Fatal door encountered")
		_record_encounter(door.kind)

	neighbor_room = _spawn_room_at(door)
	door.open()

func _on_door_closed() -> void: 
	if neighbor_room == null: 
		return 
	neighbor_room.queue_free()
	neighbor_room = null
	if current_room.all_doors_closed(): 
		if current_room.kind == RoomKinds.Kind.END: 
			end_scene()
			
		# Mark relevant room types as encountered
		if current_room.kind == RoomKinds.Kind.SAFE or current_room.kind == RoomKinds.Kind.STORY: 
			if not current_room.encounter_counted:
				_record_encounter(current_room.kind)
				print(RoomKinds.Kind.find_key(current_room.kind), " room encountered")
				current_room.encounter_counted = true

func _on_door_reroll(door: Door) -> void:
	print("Room move complete... connecting new door to ", door.name)
	var doors_in_room: Array[Door] = []
	for d: Door in current_room.get_doors(): 
		doors_in_room.append(d)
	var allow_deadly = doors_in_room.any(func(d: Door) -> bool: return not RoomKinds.is_deadly(d.kind))
	var destination: RoomKinds.Kind = _roll_kind(allow_deadly)
	door.set_kind(destination, RoomKinds.door_look(destination, current_room.kind), true)
	
func _set_alarm(on: bool) -> void: 
	current_room.set_alarm(on)
	if neighbor_room: 
		neighbor_room.set_alarm(on)

func _return_to_splash() -> void: 
	get_tree().change_scene_to_file("res://scenes/splash.tscn")

func _new_end_tween() -> void: 
	if _end_tween: 
		_end_tween.kill()
	_end_tween = create_tween()
