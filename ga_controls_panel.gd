extends PanelContainer

@onready var title_label: Label = $VBox/Title
@onready var status_label: Label = $VBox/Status
@onready var start_button: Button = $VBox/Buttons/Start
@onready var pause_button: Button = $VBox/Buttons/PauseResume
@onready var eval_button: Button = $VBox/Buttons/SkipToEval
@onready var next_button: Button = $VBox/Buttons/NextPhase
@onready var fast_mode: OptionButton = $VBox/Buttons/FastForwardMode

const FAST_PRESETS := [1.0, 2.0, 4.0, 8.0]

func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	pause_button.pressed.connect(_on_pause_resume_pressed)
	eval_button.pressed.connect(_on_skip_eval_pressed)
	next_button.pressed.connect(_on_next_pressed)
	fast_mode.item_selected.connect(_on_fast_mode_selected)
	_populate_fast_mode_options()
	if GAManager != null:
		GAManager.phase_changed.connect(_on_phase_changed)
		GAManager.generation_started.connect(_on_generation_started)
	_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _on_start_pressed() -> void:
	if GAManager == null:
		return
	GAManager.enabled = true
	GAManager.start_ga()

func _on_pause_resume_pressed() -> void:
	if GAManager == null or not GAManager.enabled:
		return
	if GAManager.is_paused():
		GAManager.resume_simulation()
	else:
		GAManager.pause_simulation()

func _on_skip_eval_pressed() -> void:
	if GAManager == null or not GAManager.enabled:
		return
	GAManager.skip_to_evaluation()

func _on_next_pressed() -> void:
	if GAManager == null or not GAManager.enabled:
		return
	GAManager.advance_to_next_phase()

func _on_fast_mode_selected(index: int) -> void:
	if GAManager == null or not GAManager.enabled:
		return
	if index < 0 or index >= FAST_PRESETS.size():
		return
	GAManager.set_fast_forward_scale(FAST_PRESETS[index])

func _on_phase_changed(_phase_name: String) -> void:
	_refresh()

func _on_generation_started(_generation: int) -> void:
	_refresh()

func _refresh() -> void:
	if GAManager == null:
		title_label.text = "GA Controls"
		status_label.text = "GAManager missing"
		return

	title_label.text = "GA Controls"
	status_label.text = "Gen %d | %s | %s" % [
		GAManager.generation,
		GAManager.get_phase_name(),
		("Review" if GAManager.is_review_locked() else ("Paused" if GAManager.is_paused() else ("Fast" if GAManager.is_fast_forward_enabled() else "Running")))
	]
	pause_button.text = "Resume" if GAManager.is_paused() else "Pause"
	pause_button.disabled = GAManager.is_review_locked()
	eval_button.disabled = GAManager.is_review_locked()
	if GAManager.is_review_locked():
		next_button.text = "Start Breeding" if GAManager.get_phase_name() == "EVALUATION" else "Continue Generation"
	else:
		next_button.text = "Next"
	next_button.disabled = false
	fast_mode.disabled = GAManager.is_review_locked()
	_sync_fast_mode_selection()

func _populate_fast_mode_options() -> void:
	fast_mode.clear()
	fast_mode.add_item("1x")
	fast_mode.add_item("2x")
	fast_mode.add_item("4x")
	fast_mode.add_item("8x")

func _sync_fast_mode_selection() -> void:
	if GAManager == null:
		return

	var current_scale = GAManager.get_fast_forward_scale()
	var target_index = 0
	if GAManager.is_fast_forward_enabled():
		for i in range(FAST_PRESETS.size()):
			if is_equal_approx(FAST_PRESETS[i], current_scale):
				target_index = i
				break

	if fast_mode.selected != target_index:
		fast_mode.select(target_index)
