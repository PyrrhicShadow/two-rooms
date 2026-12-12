class_name Room
extends Node3D

signal player_entered(room: Room)

@onready var doors_root: Node3D = $Doors
@onready var bounds: Area3D = $Bounds

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	bounds.body_entered.connect(_on_bounds_body_entered)
	
func _on_bounds_body_entered(body: Node3D) -> void: 
	if body is CharacterBody3D: 
		player_entered.emit(self) 
		
func get_doors() -> Array[Door]: 
	var result: Array[Door] = []
	for d in doors_root.get_children(): 
		if d is Door: 
			result.append(d)
			
	return result
