extends CharacterBody2D

enum State {
	IDLE,
	FLEEING,
	ROAMING,
}

@onready var sprite = $AnimatedSprite2D

@export var speed := 120.0
@export var max_health: float = 100.0
@export var health_decay_rate: float = 2.0
@export var vision_distance: float = 220.0
@export var vision_cone_angle: float = 110.0
@export var vision_forward_offset: float = 10.0
@export var flee_speed_multiplier: float = 1.3
@export var predator_detection_distance: float = 180.0
@export var predator_escape_timeout: float = 1.5
@export var show_vision_debug: bool = false:
	set(value):
		show_vision_debug = value
		queue_redraw()
@export var state : State = State.ROAMING
var health : float = 100.0

var target_position: Vector2
var look_direction: Vector2 = Vector2.RIGHT
var target_carrot: Node2D
var nearest_wolf: Node2D
var predator_memory_time: float = 0.0
var carrots_eaten: int = 0
var predator_escapes: int = 0
var alive_time: float = 0.0
var genome_id: int = -1
var parent1_id: int = -1
var parent2_id: int = -1
var generation: int = 0
var death_cause: String = ""
var fitness_score: float = 0.0

func _ready() -> void:
	randomize()
	add_to_group("rabbit")
	sprite.play("default")
	health = max_health
	pick_new_target()
	$CollisionShape2D.disabled = false


func _physics_process(delta: float) -> void:
	alive_time += delta
	health -= health_decay_rate * delta
	health = clamp(health, 0.0, max_health)
	$HealthBar.queue_redraw()

	if health <= 0.0:
		_register_death("starvation")
		queue_free()
		return
	
	if state == State.IDLE:
		velocity = Vector2.ZERO
		sprite.speed_scale = 0
		sprite.frame = 0
		move_and_slide()
		return

	update_predator_threat(delta)
	if predator_memory_time > 0.0:
		state = State.FLEEING
		move_away_from_wolf()
	else:
		state = State.ROAMING
		acquire_visible_carrot()
		if is_instance_valid(target_carrot):
			move_toward_carrot()
		else:
			move_to_target()

	move_and_slide()
	if WorldConfig.boundary_enabled:
		global_position = WorldConfig.clamp_to_world(global_position)
	if show_vision_debug:
		queue_redraw()
	
	
	
func move_to_target():
	var direction = target_position - global_position

	if direction.length() < 8:
		pick_new_target()
		return

	direction = direction.normalized()
	look_direction = direction
	velocity = direction * speed

	sprite.speed_scale = 0.01 * speed

	if direction.x != 0:
		sprite.flip_h = direction.x < 0


func move_toward_carrot() -> void:
	if not is_instance_valid(target_carrot):
		target_carrot = null
		return

	var direction = target_carrot.global_position - global_position
	if direction.length() < 2.0:
		velocity = Vector2.ZERO
		return

	direction = direction.normalized()
	look_direction = direction
	velocity = direction * speed
	sprite.speed_scale = 0.01 * speed

	if direction.x != 0:
		sprite.flip_h = direction.x < 0


func acquire_visible_carrot() -> void:
	var candidates = get_tree().get_nodes_in_group("carrot")
	if candidates.is_empty():
		target_carrot = null
		return

	var cone_origin = global_position + (look_direction * vision_forward_offset)
	var half_angle = deg_to_rad(vision_cone_angle * 0.5)
	var closest_distance := INF
	var nearest: Node2D = null

	for node in candidates:
		if node is not Node2D:
			continue

		var carrot := node as Node2D
		if not is_instance_valid(carrot):
			continue

		var to_carrot = carrot.global_position - cone_origin
		var distance = to_carrot.length()
		if distance > vision_distance:
			continue

		if distance <= 0.001:
			nearest = carrot
			break

		var dir_to_carrot = to_carrot / distance
		var angle = abs(look_direction.angle_to(dir_to_carrot))
		if angle > half_angle:
			continue

		if distance < closest_distance:
			closest_distance = distance
			nearest = carrot

	target_carrot = nearest


func update_predator_threat(delta: float) -> void:
	nearest_wolf = null
	var predators = get_tree().get_nodes_in_group("predator")
	if predators.is_empty():
		if predator_memory_time > 0.0:
			predator_memory_time = max(0.0, predator_memory_time - delta)
		return

	var best_distance := INF
	for node in predators:
		if node is not Node2D:
			continue

		var wolf := node as Node2D
		if not is_instance_valid(wolf):
			continue

		var distance = global_position.distance_to(wolf.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest_wolf = wolf

	if is_instance_valid(nearest_wolf) and best_distance <= predator_detection_distance:
		predator_memory_time = predator_escape_timeout
	else:
		var was_fleeing = predator_memory_time > 0.0
		predator_memory_time = max(0.0, predator_memory_time - delta)
		if was_fleeing and predator_memory_time <= 0.0:
			predator_escapes += 1


func move_away_from_wolf() -> void:
	if not is_instance_valid(nearest_wolf):
		move_to_target()
		return

	var away = global_position - nearest_wolf.global_position
	if away.length() <= 0.01:
		away = Vector2.RIGHT.rotated(randf_range(0.0, TAU))

	away = away.normalized()
	look_direction = away
	velocity = away * speed * flee_speed_multiplier
	sprite.speed_scale = 0.01 * speed * flee_speed_multiplier

	if away.x != 0.0:
		sprite.flip_h = away.x < 0


func eat_food(energy: float) -> void:
	health = clamp(health + energy, 0.0, max_health)
	target_carrot = null
	carrots_eaten += 1


func get_eaten_by_wolf() -> void:
	_register_death("wolf")
	queue_free()


func snapshot_fitness_data() -> Dictionary:
	return {
		"genome_id": genome_id,
		"alive_time": alive_time,
		"carrots_eaten": carrots_eaten,
		"predator_escapes": predator_escapes,
		"health": health,
		"max_health": max_health,
		"death_cause": death_cause,
	}


func _register_death(cause: String) -> void:
	if death_cause != "":
		return

	death_cause = cause
	if GAManager != null and GAManager.enabled:
		GAManager.register_rabbit_death(self, cause)
		
		
func pick_new_target():
	target_position = WorldConfig.random_point_in_world()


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

	draw_colored_polygon(points, Color(1.0, 0.95, 0.2, 0.16))
	draw_arc(center, vision_distance, start_angle, end_angle, 40, Color.YELLOW, 1.3)

	if is_instance_valid(target_carrot):
		draw_line(center, to_local(target_carrot.global_position), Color.ORANGE_RED, 1.6)
	
	
