class_name Player
extends CharacterBody3D

signal controls_changed(on: bool)
signal interactable_changed(on: bool)

@export var look_sensitivity := 10

@onready var head: Node3D = $Head
@onready var body: CollisionShape3D = $CollisionShape3D
@onready var flashlight: Light3D = $Head/Flashlight
@onready var look_dir: RayCast3D = $Head/Camera3D/LookDir

var controls_enabled := true
var speed_multiplier := 1.0
var game_complete := false
var _interactable_changed := false

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

func _process(delta: float) -> void: 
	# Report look_dir target 
	_update_look_target()
	
	# Do not process inputs if player controls disabled 
	if not controls_enabled: 
		return
	
	# Get the input direction and handle the look yaw & pitch 
	var input_dir := Input.get_vector("look_left", "look_right", "look_up", "look_down") 
	# Yaw: rotate the whole body left/right 
	rotate_y(-input_dir.x * look_sensitivity * delta)
	# Pitch: roate the head up/down, clasmped so you can't flip over
	head.rotate_x(-input_dir.y * look_sensitivity * delta)
	head.rotation.x = clamp(head.rotation.x, -1.5, 1.5)
	
	# Toggle the flashlight on/off 
	if Input.is_action_just_pressed("flashlight"): 
		flashlight.visible = not flashlight.visible 
		print("Flashlight: ", flashlight.visible)

	# Interact logic 
	if Input.is_action_just_pressed("interact") and look_dir.is_colliding(): 
		var other: Node3D = look_dir.get_collider()
		if other.has_method("interact"): 
			other.interact();

func _physics_process(delta: float) -> void:	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if controls_enabled and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	var input_dir := Vector2.ZERO
	# Only process inputs if player controls are enabled 
	if controls_enabled: 
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED * speed_multiplier
		velocity.z = direction.z * SPEED * speed_multiplier
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	if game_complete: 
		velocity.y = JUMP_VELOCITY
		
	move_and_slide()

func set_controls_enabled(on: bool) -> void: 
	controls_enabled = on
	controls_changed.emit(on)

func set_speed_multiplier(mult: float) -> void: 
	speed_multiplier = mult

func freeze_player_body() -> void: 
	velocity = Vector3.ZERO
	
func _update_look_target() -> void: 
	var now: bool = look_dir.is_colliding() and look_dir.get_collider().has_method("interact")
	if now != _interactable_changed: 
		_interactable_changed = now
		interactable_changed.emit(now)
