extends Node2D

@export var wolf_scene: PackedScene = preload("res://wolf.tscn")
@export var initial_wolf_count: int = 3
@export var spawn_padding: float = 80.0
@export var min_speed: float = 145.0
@export var max_speed: float = 230.0
@export var min_vision_distance: float = 240.0
@export var max_vision_distance: float = 390.0
@export var min_health_decay_rate: float = 3.0
@export var max_health_decay_rate: float = 5.2
@export var min_max_health: float = 120.0
@export var max_max_health: float = 180.0
@export var debug_first_wolf_fov: bool = true

func _ready() -> void:
	randomize()
	add_to_group("wolf_manager")
	spawn_initial_wolves()

func spawn_initial_wolves() -> void:
	if wolf_scene == null:
		return

	for i in range(initial_wolf_count):
		var wolf := wolf_scene.instantiate()
		wolf.global_position = _random_spawn_position()
		wolf.speed = randf_range(min_speed, max_speed)
		wolf.vision_distance = randf_range(min_vision_distance, max_vision_distance)
		wolf.health_decay_rate = randf_range(min_health_decay_rate, max_health_decay_rate)
		wolf.max_health = randf_range(min_max_health, max_max_health)
		wolf.health = wolf.max_health
		wolf.show_vision_debug = debug_first_wolf_fov # and i == 0
		get_parent().add_child.call_deferred(wolf)

func reset_for_generation() -> void:
	_clear_existing_wolves()
	spawn_initial_wolves()

func _random_spawn_position() -> Vector2:
	return WorldConfig.random_point_in_world(spawn_padding)

func _clear_existing_wolves() -> void:
	for node in get_tree().get_nodes_in_group("wolf"):
		if is_instance_valid(node):
			node.queue_free()
