extends Camera2D

@export var drag_button: MouseButton = MOUSE_BUTTON_MIDDLE
@export var clamp_to_world: bool = true
@export var zoom_step: float = 0.08
@export var min_zoom: float = 0.02
@export var max_zoom: float = 2.2

var _dragging: bool = false

func _ready() -> void:
	make_current()
	_clamp_camera_position()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == drag_button:
			_dragging = event.pressed
			if _dragging:
				get_viewport().set_input_as_handled()
			return

		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_apply_zoom(-zoom_step)
			get_viewport().set_input_as_handled()
			return

		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_apply_zoom(zoom_step)
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion and _dragging:
		global_position -= event.relative 
		_clamp_camera_position()
		get_viewport().set_input_as_handled()

func _apply_zoom(step: float) -> void:
	var next_zoom = clamp(zoom.x + step, min_zoom, max_zoom)
	zoom = Vector2(next_zoom, next_zoom)
	_clamp_camera_position()

func _clamp_camera_position() -> void:
	if not clamp_to_world:
		return

	if WorldConfig == null or not WorldConfig.boundary_enabled:
		return

	var view_half = get_viewport_rect().size * 0.5 * zoom
	var min_cam = WorldConfig.world_min + view_half
	var max_cam = WorldConfig.world_max - view_half

	if min_cam.x > max_cam.x:
		global_position.x = (WorldConfig.world_min.x + WorldConfig.world_max.x) * 0.5
	else:
		global_position.x = clamp(global_position.x, min_cam.x, max_cam.x)

	if min_cam.y > max_cam.y:
		global_position.y = (WorldConfig.world_min.y + WorldConfig.world_max.y) * 0.5
	else:
		global_position.y = clamp(global_position.y, min_cam.y, max_cam.y)
