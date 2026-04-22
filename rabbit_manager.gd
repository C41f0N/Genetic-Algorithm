extends Node2D

@export var rabbit_scene: PackedScene = preload("res://rabbit.tscn")
@export var initial_rabbit_count: int = 8
@export var spawn_padding: float = 80.0
@export var min_speed: float = 90.0
@export var max_speed: float = 180.0
@export var min_vision_distance: float = 160.0
@export var max_vision_distance: float = 280.0
@export var debug_first_rabbit_fov: bool = true

func _ready() -> void:
	randomize()
	spawn_initial_rabbits()

func spawn_initial_rabbits() -> void:
	if rabbit_scene == null:
		return

	for i in range(initial_rabbit_count):
		var rabbit := rabbit_scene.instantiate()
		rabbit.global_position = _random_spawn_position()
		rabbit.speed = randf_range(min_speed, max_speed)
		rabbit.vision_distance = randf_range(min_vision_distance, max_vision_distance)
		rabbit.show_vision_debug = debug_first_rabbit_fov
		get_parent().add_child.call_deferred(rabbit)

func _random_spawn_position() -> Vector2:
	return WorldConfig.random_point_in_world(spawn_padding)
