extends Control

var _highlighted := false

func set_highlighted(on: bool) -> void: 
	_highlighted = on 
	queue_redraw()

func _draw() -> void: 
	var r := 6.0 if _highlighted else 4.0
	var fill := Color.AQUAMARINE if _highlighted else Color.WHITE
	draw_circle(Vector2.ZERO, 5.0, Color.BLACK) # outline
	draw_circle(Vector2.ZERO, r, fill) # fill
