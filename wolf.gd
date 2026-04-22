extends CharacterBody2D

enum State {
	ROAMING,
	HUNTING,
}

@onready var sprite = $AnimatedSprite2D

@export var speed: float = 180.0
@export var max_health: float = 140.0
@export var health_decay_rate: float = 3.8
@export var vision_distance: float = 320.0
@export var vision_cone_angle: float = 160.0
@export var vision_forward_offset: float = 8.0
@export var prey_energy_value: float = 35.0
@export var bite_distance: float = 12.0
@export var show_vision_debug: bool = false:
	set(value):
		show_vision_debug = value
		queue_redraw()

var state: State = State.ROAMING
var health: float = 140.0

var target_position: Vector2
var look_direction: Vector2 = Vector2.LEFT
var target_rabbit: Node2D

var rabbits_eaten: int = 0
var lifetime_energy_gained: float = 0.0
var alive_time: float = 0.0

func _ready() -> void:
	randomize()
	add_to_group("wolf")
	add_to_group("predator")
	sprite.play("default")
	health = max_health
	collision_mask = 0
	$CollisionShape2D.disabled = false
	pick_new_target()

func _physics_process(delta: float) -> void:
	alive_time += delta
	health -= health_decay_rate * delta
	health = clamp(health, 0.0, max_health)
	$HealthBar.queue_redraw()

	if health <= 0.0:
		queue_free()
		return

	acquire_visible_rabbit()
	if is_instance_valid(target_rabbit):
		state = State.HUNTING
		move_toward_rabbit()
		attempt_hunt()
	else:
		state = State.ROAMING
		move_to_target()

	move_and_slide()
	if show_vision_debug:
		queue_redraw()

func move_to_target() -> void:
	var direction = target_position - global_position
	if direction.length() < 8.0:
		pick_new_target()
		return

	direction = direction.normalized()
	look_direction = direction
	velocity = direction * speed
	sprite.speed_scale = 0.01 * speed

	if direction.x != 0.0:
		sprite.flip_h = direction.x < 0

func move_toward_rabbit() -> void:
	if not is_instance_valid(target_rabbit):
		target_rabbit = null
		return

	var direction = target_rabbit.global_position - global_position
	if direction.length() <= 0.01:
		velocity = Vector2.ZERO
		return

	direction = direction.normalized()
	look_direction = direction
	velocity = direction * speed
	sprite.speed_scale = 0.01 * speed

	if direction.x != 0.0:
		sprite.flip_h = direction.x < 0

func acquire_visible_rabbit() -> void:
	var candidates = get_tree().get_nodes_in_group("rabbit")
	if candidates.is_empty():
		target_rabbit = null
		return

	var cone_origin = global_position + (look_direction * vision_forward_offset)
	var half_angle = deg_to_rad(vision_cone_angle * 0.5)
	var closest_distance := INF
	var nearest: Node2D = null

	for node in candidates:
		if node is not Node2D:
			continue

		var rabbit := node as Node2D
		if not is_instance_valid(rabbit):
			continue

		var to_rabbit = rabbit.global_position - cone_origin
		var distance = to_rabbit.length()
		if distance > vision_distance:
			continue

		if distance <= 0.001:
			nearest = rabbit
			break

		var dir_to_rabbit = to_rabbit / distance
		var angle = abs(look_direction.angle_to(dir_to_rabbit))
		if angle > half_angle:
			continue

		if distance < closest_distance:
			closest_distance = distance
			nearest = rabbit

	target_rabbit = nearest

func attempt_hunt() -> void:
	if not is_instance_valid(target_rabbit):
		target_rabbit = null
		return

	if global_position.distance_to(target_rabbit.global_position) > bite_distance:
		return

	if target_rabbit.has_method("get_eaten_by_wolf"):
		target_rabbit.get_eaten_by_wolf()
	else:
		target_rabbit.queue_free()

	eat_food(prey_energy_value)
	target_rabbit = null

func eat_food(energy: float) -> void:
	health = clamp(health + energy, 0.0, max_health)
	rabbits_eaten += 1
	lifetime_energy_gained += energy

func pick_new_target() -> void:
	var camera = get_viewport().get_camera_2d()
	if camera == null:
		return

	var screen_size = get_viewport_rect().size
	var half = screen_size * 0.5
	var cam_pos = camera.global_position
	var min_pos = cam_pos - half
	var max_pos = cam_pos + half

	target_position = Vector2(
		randf_range(min_pos.x, max_pos.x),
		randf_range(min_pos.y, max_pos.y)
	)

func _draw() -> void:
	if not show_vision_debug:
		return

	var half_angle = deg_to_rad(vision_cone_angle * 0.5)
	var start_angle = look_direction.angle() - half_angle
	var end_angle = look_direction.angle() + half_angle
	var center = look_direction * vision_forward_offset
	var points: PackedVector2Array = [center]
	var segments = 24
	for i in range(segments + 1):
		var t = float(i) / float(segments)
		var angle = lerp(start_angle, end_angle, t)
		points.append(center + Vector2.RIGHT.rotated(angle) * vision_distance)

	draw_colored_polygon(points, Color(1.0, 0.3, 0.3, 0.18))
	draw_arc(center, vision_distance, start_angle, end_angle, 40, Color(1.0, 0.3, 0.3), 1.3)

	if is_instance_valid(target_rabbit):
		draw_line(center, to_local(target_rabbit.global_position), Color(1.0, 0.1, 0.1), 1.8)
