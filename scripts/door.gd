class_name Door
extends StaticBody3D

signal used(door: Node3D) 
signal closed
signal warning_started
signal warning_ended
signal grace_expired
signal reroll_ready(door: Door)

@export var slide_distance := 2.5
@export var move_time := 0.5
@export var stay_open_time := 3.0
@export var grace_time := 5.0
@export var void_cooldown := 2.0
@export var reroll_fade_time := 0.6
@export var animate := true

var is_open := false
var partner: Door 
var kind: RoomKinds.Kind = RoomKinds.Kind.SAFE
var look_kind: RoomKinds.Kind = RoomKinds.Kind.SAFE
var _mov_tween: Tween 
var _color_tween: Tween
var _warning := false
var decoration: StandardMaterial3D

@onready var slider_left: Node3D = $SliderLeft
@onready var slider_right: Node3D = $SliderRight
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var doorway: Area3D = $Doorway
@onready var door_left: GeometryInstance3D = $SliderLeft/DoorLeft
@onready var door_right: GeometryInstance3D = $SliderRight/DoorRight
@onready var reroll_timer: Timer = $RerollTimer

func _ready() -> void: 
	doorway.body_exited.connect(_player_left_doorway)
	decoration = StandardMaterial3D.new()
	door_left.material_override = decoration
	door_right.material_override = decoration
	reroll_timer.timeout.connect(_reroll_ready)

func interact() -> void: 
	print("Door interacted")
	if not is_open: 
		used.emit(self)

# Open door animation
func open(is_leader := true) -> void: 
	if is_open: 
		return 	 
	is_open = true

	# Stop reroll timer & _color_tween if player opens the door while it's rerolling
	_kill_color_tween()
	reroll_timer.stop()
	
	# Collision to be disabled next frame
	collision.set_deferred("disabled", true)
	
	# Play door opening sound only in leader door
	if is_leader: 
		print("Door used: ", name)
	
	# Open the door
	_new_mov_tween() 
	_mov_tween.tween_property(slider_left, "position:x", -slide_distance, move_time) 
	_mov_tween.parallel().tween_property(slider_right, "position:x", slide_distance, move_time)
	_mov_tween.tween_interval(stay_open_time)
	
	# Lead door should determine if doorway is occupied & both doors stay open
	if is_leader: 
		print("Leader door detected: ", name)
		_mov_tween.tween_callback(_on_stay_open_expired)
		# Time to close the door
		_mov_tween.tween_callback(close)
	if is_instance_valid(partner): 
		partner.open(false)
		
# Close door animation
func close(is_leader := true) -> void: 
	if not is_open: 
		return
	is_open = false
	
	if _warning: 
		_warning = false
		warning_ended.emit()
		
	# Play door close noise only on one door of pair
	if is_leader: 
		print("Door close")
	
	# Close the door
	_new_mov_tween()
	reroll_timer.start(void_cooldown)
	_mov_tween.tween_property(slider_left, "position:x", 0.0, move_time)
	_mov_tween.parallel().tween_property(slider_right, "position:x", 0.0, move_time)
	
	# Re-enable door collision
	_mov_tween.tween_callback(_finish_close)
	_new_color_tween()
	_color_tween.tween_property(decoration, "albedo_color", _color_for(kind), (reroll_fade_time/3))
	
	# Doors should close in pairs
	if is_instance_valid(partner): 
		partner.close(false)

func set_kind(k: RoomKinds.Kind, look: RoomKinds.Kind, reroll := false) -> void: 
	kind = k 
	look_kind = look
	
	if reroll: 
		_new_color_tween()
		_color_tween.tween_property(decoration, "albedo_color", _color_for(look_kind), reroll_fade_time)
	else: 
		_kill_color_tween()

func _color_for(k) -> Color: 
	var new_color: Color = decoration.albedo_color
	match k: 
		RoomKinds.Kind.SAFE: 
			new_color = Color.LIGHT_GRAY
		RoomKinds.Kind.STORY: 
			new_color = Color.SKY_BLUE
		RoomKinds.Kind.HAZARD: 
			new_color = Color.GREEN_YELLOW
		RoomKinds.Kind.FATAL: 
			new_color = Color.CRIMSON
		RoomKinds.Kind.VOID:
			new_color = Color.SLATE_GRAY
		RoomKinds.Kind.END: 
			new_color = Color.BEIGE
		_: 
			new_color = Color.MAGENTA
	
	return new_color
	

# Re-enable door collision
func _finish_close() -> void: 
	collision.disabled = false
	partner = null # the old parnter room is gone
	set_kind(RoomKinds.Kind.VOID, RoomKinds.Kind.VOID, true)
	closed.emit()

func _on_stay_open_expired() -> void: 
	print("Door closing...")
	if _player_in_doorway(): 
		print("Door closing... interupted")
		_warning = true
		warning_started.emit()
		_new_mov_tween()
		_mov_tween.tween_interval(grace_time) 
		_mov_tween.tween_callback(_on_grace_expired)
	else: 
		# Doors should close in pairs
		if is_instance_valid(partner): 
			partner.open(false)
	
func _on_grace_expired() -> void: 
	print("Door closing resumed")
	_warning = false 
	grace_expired.emit() 
	close()
	
func _player_in_doorway() -> bool: 
	for body in doorway.get_overlapping_bodies(): 
		if body is CharacterBody3D: 
			return true
	return false
	
func _player_left_doorway(body: Node3D) -> void: 
	if body is CharacterBody3D and _warning: 
		close()
		
func _reroll_ready() -> void: 
	reroll_ready.emit(self)
	reroll_timer.stop()
	
func _new_color_tween() -> void: 
	if _color_tween: 
		_color_tween.kill()
	_color_tween = create_tween()
	
func _kill_color_tween(look: RoomKinds.Kind = look_kind) -> void: 
	if _color_tween: 
		_color_tween.kill()
	decoration.albedo_color = _color_for(look)
	
# Make new movement tween, make sure previous tween is gone
func _new_mov_tween() -> void: 
	if _mov_tween: 
		_mov_tween.kill() 
	_mov_tween = create_tween()
