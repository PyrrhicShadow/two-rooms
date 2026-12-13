class_name Door
extends StaticBody3D

signal used(door: Node3D) 
signal closed
signal warning_started
signal warning_ended
signal grace_expired
signal reroll_ready(door: Door)

@export var slide_distance := 3.5
@export var move_time := 0.5
@export var stay_open_time := 3.0
@export var grace_time := 5.0
@export var void_cooldown := 2.0

var is_open := false
var partner: Door 
var kind: RoomKinds.Kind = RoomKinds.Kind.SAFE
var _tween: Tween 
var _warning := false
var _debug_counter := 0.0
var decoration: StandardMaterial3D

@onready var slider: Node3D = $Slider
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var doorway: Area3D = $Doorway
@onready var door_body: CSGShape3D = $Slider/CSGBox3D
@onready var reroll_timer: Timer = $RerollTimer

func _ready() -> void: 
	doorway.body_exited.connect(_player_left_doorway)
	decoration = StandardMaterial3D.new()
	reroll_timer.timeout.connect(_reroll_ready)

func _process(delta: float) -> void:
	if is_open:
		if _debug_counter > 2: 
			print("Player in doorway: ", _player_in_doorway(), ", ", name)
			_debug_counter = 0.0
		else: 
			_debug_counter += delta

func interact() -> void: 
	print("Door interacted")
	if not is_open: 
		used.emit(self)

# Open door animation
func open(is_leader := true) -> void: 
	if is_open: 
		return 	 
	is_open = true
	print("Door open")
	# Stop reroll timer if player opens the door while it's rerolling
	reroll_timer.stop()
	
	# Collision to be disabled next frame
	collision.set_deferred("disabled", true)
	
	# Open the door
	_new_tween() 
	_tween.tween_property(slider, "position:x", slide_distance, move_time) 
	
	# Lead door should determine if doorway is occupied & both doors stay open
	if is_leader: 
		print("Leader door detected: ", name)
		_tween.tween_interval(stay_open_time)
		_tween.tween_callback(_on_stay_open_expired)
		# Time to close the door
		_tween.tween_callback(close)
	if is_instance_valid(partner): 
		partner.open(false)
		
# Close door animation
func close() -> void: 
	if not is_open: 
		return
	is_open = false
	set_kind(RoomKinds.Kind.VOID)
	
	if _warning: 
		_warning = false
		warning_ended.emit()
	
	# Close the door
	print("Door close")
	_new_tween()
	reroll_timer.start(void_cooldown)
	_tween.tween_property(slider, "position:x", 0.0, move_time)
	# Re-enable door collision
	_tween.tween_callback(_finish_close)
	
	# Doors should close in pairs
	if is_instance_valid(partner): 
		partner.close()

func set_kind(k: RoomKinds.Kind) -> void: 
	kind = k 
	
	match k: 
		RoomKinds.Kind.VOID:
			decoration.albedo_color = Color.DARK_SLATE_GRAY
		RoomKinds.Kind.FATAL: 
			decoration.albedo_color = Color.CRIMSON
		RoomKinds.Kind.HOUSE: 
			decoration.albedo_color = Color.BEIGE
		_: 
			decoration.albedo_color = Color.LIGHT_GRAY
	
	door_body.material_override = decoration

# Re-enable door collision
func _finish_close() -> void: 
	collision.disabled = false
	partner = null # the old parnter room is gone
	closed.emit()

func _on_stay_open_expired() -> void: 
	print("Door closing...")
	if _player_in_doorway(): 
		print("Door closing... interupted")
		_warning = true
		warning_started.emit()
		_new_tween()
		_tween.tween_interval(grace_time) 
		_tween.tween_callback(_on_grace_expired)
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
			print("Player in doorway")
			return true
	print("Doorway clear")
	return false
	
func _player_left_doorway(body: Node3D) -> void: 
	if body is CharacterBody3D and _warning: 
		close()
		
func _reroll_ready() -> void: 
	reroll_ready.emit(self)
	reroll_timer.stop()
	
# Make new tween, make sure previous tween is gone
func _new_tween() -> void: 
	if _tween: 
		_tween.kill() 
	_tween = create_tween()
