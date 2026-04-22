extends Node2D

@export var carrot_scene: PackedScene = preload("res://carrot.tscn")
@export var spawn_interval: float = 1.5
@export var carrots_per_rabbit: float = 1.5
@export var max_carrots: int = 24
@export var spawn_padding: float = 80.0

var _spawn_timer: float = 0.0

func _ready() -> void:
	randomize()
	_spawn_timer = spawn_interval

func _process(delta: float) -> void:
	if carrot_scene == null:
		return

	if _active_carrot_count() >= _target_carrot_count():
		return

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	_spawn_timer = spawn_interval
	if _active_carrot_count() >= _target_carrot_count():
		return

	spawn_carrot()

func spawn_carrot() -> void:
	var carrot := carrot_scene.instantiate()
	carrot.global_position = WorldConfig.random_point_in_world(spawn_padding)
	add_child(carrot)

func _active_carrot_count() -> int:
	return get_tree().get_nodes_in_group("carrot").size()

func _active_rabbit_count() -> int:
	return get_tree().get_nodes_in_group("rabbit").size()

func _target_carrot_count() -> int:
	var rabbit_count = _active_rabbit_count()
	if rabbit_count <= 0:
		return 0

	return clampi(ceili(float(rabbit_count) * carrots_per_rabbit), 0, max_carrots)
