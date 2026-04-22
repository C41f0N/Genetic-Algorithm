extends Label

@export var update_interval: float = 0.3

var _timer: float = 0.0

func _ready() -> void:
	_update_counts()

func _process(delta: float) -> void:
	_timer += delta
	if _timer < update_interval:
		return

	_timer = 0.0
	_update_counts()

func _update_counts() -> void:
	var rabbits = get_tree().get_nodes_in_group("rabbit").size()
	var wolves = get_tree().get_nodes_in_group("wolf").size()
	var carrots = get_tree().get_nodes_in_group("carrot").size()
	var suffix = ""
	if GAManager != null and GAManager.enabled:
		suffix = "   |   Gen: %d   |   Phase: %s" % [GAManager.generation, GAManager.get_phase_name()]
	text = "Rabbits: %d   |   Wolves: %d   |   Carrots: %d%s" % [rabbits, wolves, carrots, suffix]
