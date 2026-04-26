extends Node2D

@export var pick_radius: float = 36.0
@export var details_panel_path: NodePath = NodePath("UI/EntityDetailsPanel")

var _selected_entity: Node2D
var _details_panel: Node

func _ready() -> void:
	_details_panel = get_node_or_null(details_panel_path)
	if _details_panel and _details_panel.has_method("clear_entity"):
		_details_panel.clear_entity()

	var graph_btn = get_node_or_null("UI/GraphToggle")
	var graph_panel = get_node_or_null("UI/PerformanceGraph")
	if graph_btn and graph_panel:
		graph_btn.pressed.connect(func(): graph_panel.visible = not graph_panel.visible)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		# Avoid stealing clicks from UI controls.
		if get_viewport().gui_get_hovered_control() != null:
			return

		var clicked = _find_entity_at(get_global_mouse_position())
		_select_entity(clicked)

func _find_entity_at(point: Vector2) -> Node2D:
	var closest: Node2D
	var closest_dist := INF

	for group_name in ["rabbit", "wolf", "carrot"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is not Node2D:
				continue

			var entity := node as Node2D
			if not is_instance_valid(entity):
				continue

			var d = entity.global_position.distance_to(point)
			if d > pick_radius:
				continue

			if d < closest_dist:
				closest_dist = d
				closest = entity

	return closest

func _select_entity(entity: Node2D) -> void:
	_selected_entity = entity
	if _details_panel == null:
		return

	if is_instance_valid(entity):
		if _details_panel.has_method("show_entity"):
			_details_panel.show_entity(entity)
	elif _details_panel.has_method("clear_entity"):
		_details_panel.clear_entity()
