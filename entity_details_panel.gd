extends PanelContainer

@onready var details_label: Label = $DetailsLabel

var _entity: Node2D

func _ready() -> void:
	visible = false
	if details_label:
		details_label.text = ""

func _process(_delta: float) -> void:
	if not is_instance_valid(_entity):
		clear_entity()
		return

	_update_text()

func show_entity(entity: Node2D) -> void:
	_entity = entity
	visible = true
	_update_text()

func clear_entity() -> void:
	_entity = null
	visible = false
	if details_label:
		details_label.text = ""

func _update_text() -> void:
	if details_label == null or not is_instance_valid(_entity):
		return

	var lines: Array[String] = []
	lines.append("Type: %s" % _entity.name)
	lines.append("Position: (%.1f, %.1f)" % [_entity.global_position.x, _entity.global_position.y])

	if _entity.is_in_group("rabbit"):
		var rabbit = _entity
		lines.append("Genome: #%d (Gen %d)" % [int(rabbit.genome_id), int(rabbit.generation)])
		lines.append("Health: %.1f / %.1f" % [rabbit.health, rabbit.max_health])
		lines.append("Speed: %.1f" % rabbit.speed)
		lines.append("Vision: %.1f @ %.1f deg" % [rabbit.vision_distance, rabbit.vision_cone_angle])
		lines.append("Lineage: %d x %d" % [int(rabbit.parent1_id), int(rabbit.parent2_id)])
		var rabbit_states = ["IDLE", "FLEEING", "ROAMING"]
		var rabbit_state = int(rabbit.state)
		lines.append("State: %s" % (rabbit_states[rabbit_state] if rabbit_state >= 0 and rabbit_state < rabbit_states.size() else "UNKNOWN"))
		lines.append("Carrots Eaten: %d" % int(rabbit.carrots_eaten))
		lines.append("Predator Escapes: %d" % int(rabbit.predator_escapes))
		lines.append("Fitness: %.3f" % float(rabbit.fitness_score))
		lines.append("Alive Time: %.1fs" % rabbit.alive_time)
	elif _entity.is_in_group("wolf"):
		var wolf = _entity
		lines.append("Health: %.1f / %.1f" % [wolf.health, wolf.max_health])
		lines.append("Speed: %.1f" % wolf.speed)
		lines.append("Vision: %.1f @ %.1f deg" % [wolf.vision_distance, wolf.vision_cone_angle])
		var wolf_states = ["ROAMING", "HUNTING"]
		var wolf_state = int(wolf.state)
		lines.append("State: %s" % (wolf_states[wolf_state] if wolf_state >= 0 and wolf_state < wolf_states.size() else "UNKNOWN"))
		lines.append("Rabbits Eaten: %d" % int(wolf.rabbits_eaten))
		lines.append("Energy Gained: %.1f" % wolf.lifetime_energy_gained)
		lines.append("Alive Time: %.1fs" % wolf.alive_time)
	elif _entity.is_in_group("carrot"):
		var carrot = _entity
		var energy = carrot.energy_value if carrot.has_method("_on_body_entered") else 0.0
		lines.append("Energy Value: %.1f" % energy)

	details_label.text = "\n".join(lines)
