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
	add_to_group("rabbit_manager")
	if not _ga_enabled():
		spawn_initial_rabbits()

func spawn_initial_rabbits() -> void:
	if rabbit_scene == null:
		return

	for i in range(initial_rabbit_count):
		var rabbit := rabbit_scene.instantiate()
		rabbit.global_position = _random_spawn_position()
		rabbit.speed = randf_range(min_speed, max_speed)
		rabbit.vision_distance = randf_range(min_vision_distance, max_vision_distance)
		rabbit.show_vision_debug = debug_first_rabbit_fov # and i == 0
		get_parent().add_child.call_deferred(rabbit)

func spawn_with_genomes(genomes: Array[Dictionary]) -> void:
	if rabbit_scene == null:
		return

	_clear_existing_rabbits()
	for i in range(genomes.size()):
		var genome = genomes[i]
		var rabbit := rabbit_scene.instantiate()
		rabbit.global_position = _random_spawn_position()
		rabbit.speed = float(genome.get("speed", rabbit.speed))
		rabbit.vision_distance = float(genome.get("vision_distance", rabbit.vision_distance))
		rabbit.vision_cone_angle = float(genome.get("vision_cone_angle", rabbit.vision_cone_angle))
		rabbit.health_decay_rate = float(genome.get("health_decay_rate", rabbit.health_decay_rate))
		rabbit.flee_speed_multiplier = float(genome.get("flee_speed_multiplier", rabbit.flee_speed_multiplier))
		rabbit.predator_detection_distance = float(genome.get("predator_detection_distance", rabbit.predator_detection_distance))
		rabbit.genome_id = int(genome.get("genome_id", -1))
		rabbit.parent1_id = int(genome.get("parent1_id", -1))
		rabbit.parent2_id = int(genome.get("parent2_id", -1))
		rabbit.generation = int(genome.get("generation", 0))
		rabbit.show_vision_debug = debug_first_rabbit_fov # and i == 0
		get_parent().add_child.call_deferred(rabbit)

func _random_spawn_position() -> Vector2:
	return WorldConfig.random_point_in_world(spawn_padding)

func _clear_existing_rabbits() -> void:
	for node in get_tree().get_nodes_in_group("rabbit"):
		if is_instance_valid(node):
			node.queue_free()

func _ga_enabled() -> bool:
	return GAManager != null and GAManager.enabled
