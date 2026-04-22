extends Area2D

@export var energy_value: float = 25.0
@export var recharge_time: float = 8.0
@export var ready_modulate: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var depleted_modulate: Color = Color(0.7, 0.7, 0.7, 0.45)

@onready var sprite: Sprite2D = $Sprite2D

var _recharge_remaining: float = 0.0
var _depleted: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_refresh_visual_state()

func _physics_process(delta: float) -> void:
	if _depleted:
		_recharge_remaining = max(0.0, _recharge_remaining - delta)
		if _recharge_remaining <= 0.0:
			_depleted = false
			_refresh_visual_state()

	if not _depleted:
		_feed_any_overlapping_rabbit()

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("rabbit"):
		return

	_consume_if_ready(body)

func _feed_any_overlapping_rabbit() -> void:
	for body in get_overlapping_bodies():
		if body is Node2D and body.is_in_group("rabbit"):
			_consume_if_ready(body)
			return

func _consume_if_ready(body: Node2D) -> void:
	if _depleted:
		return
	if body == null or not is_instance_valid(body):
		return
	if not body.is_in_group("rabbit") or not body.has_method("eat_food"):
		return

	body.eat_food(energy_value)
	_depleted = true
	_recharge_remaining = recharge_time
	_refresh_visual_state()

func _refresh_visual_state() -> void:
	if sprite != null:
		sprite.modulate = depleted_modulate if _depleted else ready_modulate
