class_name Room
extends Node3D

signal player_entered(room: Room)

@onready var doors_root: Node3D = $Doors
@onready var bounds: Area3D = get_node_or_null("Bounds")
@onready var room_light: Light3D = get_node_or_null("OmniLight3D")

@export var kind := RoomKinds.Kind.SAFE

var base_light_color: Color 
var encounter_counted := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if bounds:
		bounds.body_entered.connect(_on_bounds_body_entered)
	if room_light:
		base_light_color = room_light.light_color
	print(RoomKinds.Kind.find_key(kind), " room generated")
	
func _on_bounds_body_entered(body: Node3D) -> void: 
	if body is CharacterBody3D: 
		player_entered.emit(self) 
		
func set_alarm(on: bool) -> void: 
	if room_light: 
		if on: 
			room_light.light_color = Color.RED
		else: 
			room_light.light_color = base_light_color
		
func get_doors() -> Array[Door]: 
	var result: Array[Door] = []
	for d in doors_root.get_children(): 
		if d is Door: 
			result.append(d)

	return result

func all_doors_closed() -> bool: 
	var current_doors = get_doors() 
	
	for d: Door in current_doors: 
		if d.is_open: 
			return false
			
	return true
