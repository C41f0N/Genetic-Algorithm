extends Node

@export var boundary_enabled: bool = true
@export var world_min: Vector2 = Vector2(-1000.0, -1000.0)
@export var world_max: Vector2 = Vector2(1000.0, 1000.0)

func clamp_to_world(position: Vector2) -> Vector2:
	if not boundary_enabled:
		return position

	return Vector2(
		clamp(position.x, world_min.x, world_max.x),
		clamp(position.y, world_min.y, world_max.y)
	)

func random_point_in_world(padding: float = 0.0) -> Vector2:
	var min_pos = world_min + Vector2(padding, padding)
	var max_pos = world_max - Vector2(padding, padding)
	if min_pos.x > max_pos.x or min_pos.y > max_pos.y:
		return (world_min + world_max) * 0.5

	return Vector2(
		randf_range(min_pos.x, max_pos.x),
		randf_range(min_pos.y, max_pos.y)
	)
