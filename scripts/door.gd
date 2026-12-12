class_name Door
extends StaticBody3D
signal used(door: Node3D) 
signal closed

@export var slide_distance := 3.0
@export var move_time := 0.5
@export var stay_open_time := 6.0

var is_open := false
var partner: Door 
var _tween: Tween 

@onready var slider: Node3D = $Slider
@onready var collision: CollisionShape3D = $CollisionShape3D

func interact() -> void: 
	print("Door interacted")
	if not is_open: 
		used.emit(self)

# Open door animation
func open() -> void: 
	if is_open: 
		return 	 
	is_open = true
	
	# Collision to be disabled next frame
	collision.set_deferred("disabled", true)
	
	# Open the door
	_new_tween() 
	_tween.tween_property(slider, "position:x", slide_distance, move_time) 
	# Keep door open for set time
	_tween.tween_interval(stay_open_time)
	# Time to close the door
	_tween.tween_callback(close)
	
	# Doors should open in pairs
	if is_instance_valid(partner): 
		partner.open()
		
# Close door animation
func close() -> void: 
	if not is_open: 
		return
	is_open = false
	
	# Close the door
	_new_tween()
	_tween.tween_property(slider, "position:x", 0.0, move_time)
	# Re-enable door collision
	_tween.tween_callback(_finish_close)
	
	# Doors should close in pairs
	if is_instance_valid(partner): 
		partner.close()

# Re-enable door collision
func _finish_close() -> void: 
	collision.disabled = false 
	closed.emit()

# Make new tween, make sure previous tween is gone
func _new_tween() -> void: 
	if _tween: 
		_tween.kill() 
	_tween = create_tween()
