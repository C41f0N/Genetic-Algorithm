extends Label

@export var update_interval: float = 0.25
var _timer: float = 0.0

func _ready() -> void:
	text = ""
	_update_text()

func _process(delta: float) -> void:
	_timer += delta
	if _timer < update_interval:
		return
	_timer = 0.0
	_update_text()

func _update_text() -> void:
	if GAManager == null or not GAManager.enabled:
		text = "GA: disabled"
		return
	var run_state = "Review" if GAManager.is_review_locked() else ("Paused" if GAManager.is_paused() else ("Fast" if GAManager.is_fast_forward_enabled() else "Running"))
	text = "Generation %d | %s | %s" % [
		GAManager.generation,
		GAManager.get_phase_name(),
		run_state
	]
