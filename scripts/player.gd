extends CharacterBody3D

@export var look_sensitivity := 10
@onready var head: Node3D = $Head
@onready var flashlight: Light3D = $Head/Flashlight
@onready var look_dir: RayCast3D = $Head/Camera3D/RayCast3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

func _process(delta: float) -> void: 
	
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
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
