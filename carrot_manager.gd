extends Node2D

@export var carrot_scene: PackedScene = preload("res://carrot.tscn")
@export var spawn_interval: float = 1.5
@export var max_carrots: int = 20
@export var spawn_padding: float = 80.0

var _spawn_timer: float = 0.0

func _ready() -> void:
	randomize()
	_spawn_timer = spawn_interval

func _process(delta: float) -> void:
	if carrot_scene == null:
		return

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	_spawn_timer = spawn_interval
	if _active_carrot_count() >= max_carrots:
		return

	spawn_carrot()

func spawn_carrot() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return

	var half_size := get_viewport_rect().size * 0.5
	var min_pos := camera.global_position - half_size + Vector2(spawn_padding, spawn_padding)
	var max_pos := camera.global_position + half_size - Vector2(spawn_padding, spawn_padding)
	if min_pos.x > max_pos.x or min_pos.y > max_pos.y:
		return

	var carrot := carrot_scene.instantiate()
	carrot.global_position = Vector2(
		randf_range(min_pos.x, max_pos.x),
		randf_range(min_pos.y, max_pos.y)
	)
	add_child(carrot)

func _active_carrot_count() -> int:
	return get_tree().get_nodes_in_group("carrot").size()
