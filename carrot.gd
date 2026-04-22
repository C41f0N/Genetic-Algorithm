extends Area2D

@export var energy_value: float = 25.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("eat_food"):
		return

	body.eat_food(energy_value)
	queue_free()
