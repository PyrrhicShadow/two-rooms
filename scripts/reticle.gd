extends Control

func _draw() -> void: 
	draw_circle(Vector2.ZERO, 5.0, Color.BLACK) # outline
	draw_circle(Vector2.ZERO, 2.5, Color.WHITE) # fill
