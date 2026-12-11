extends StaticBody3D
signal used(door: Node3D) 
signal opened 

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


func interact() -> void: 
	print("Door interacted")
	used.emit(self)
