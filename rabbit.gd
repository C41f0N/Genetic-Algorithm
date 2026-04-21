extends CharacterBody2D

enum State {
	IDLE,
	ROAMING,
}

@onready var sprite = $AnimatedSprite2D

@export var speed := 50.0
@export var state : State = State.ROAMING
var health : float = 100

var target_position: Vector2
var healthLabel

func _ready() -> void:

	healthLabel = $"Health Label"

	randomize()
	sprite.play("default")
	pick_new_target()


func _physics_process(delta: float) -> void:
	
	healthLabel.text = str(int(health)) + "%"
	health -= 0.01
	
	if state == State.IDLE:
		velocity = Vector2.ZERO
		sprite.speed_scale = 0
		sprite.frame = 0
		move_and_slide()
		return

	# ROAMING
	move_to_target()
	move_and_slide()
	
	
	
func move_to_target():
	var direction = target_position - global_position

	if direction.length() < 8:
		pick_new_target()
		return

	direction = direction.normalized()
	velocity = direction * speed

	sprite.speed_scale = 0.01 * speed

	if direction.x != 0:
		sprite.flip_h = direction.x < 0
		
		
func pick_new_target():
	var camera = get_viewport().get_camera_2d()
	
	print("HERE")
	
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
	
	print(target_position)
	
