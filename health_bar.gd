extends Node2D

func _draw():
	var width = 50.0
	var height = 6.0
	var rabbit = get_parent()
	var health = rabbit.health if rabbit and rabbit.has_method("eat_food") else 0.0
	var max_health = rabbit.max_health if rabbit and rabbit.has_method("eat_food") else 100.0
	var health_ratio = 0.0 if max_health <= 0 else clamp(health / max_health, 0.0, 1.0)


	z_index = 10
	draw_rect(Rect2(-width / 2, 0, width, height), Color.from_rgba8(255, 255, 255, 125)) # background
	draw_rect(Rect2(-width / 2, 0, width * health_ratio, height), Color.AQUAMARINE)
	z_index = 0
