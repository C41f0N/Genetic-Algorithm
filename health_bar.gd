extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _draw():
	var width = 50
	var height = 6
	var health = get_parent().health
	var health_ratio = health / 100


	z_index = 10
	draw_rect(Rect2(-width / 2, 0, width, height), Color.RED) # background
	draw_rect(Rect2(-width / 2, 0, width * health_ratio, height), Color.GREEN)
	z_index = 0
