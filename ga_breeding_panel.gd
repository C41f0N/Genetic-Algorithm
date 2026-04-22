extends PanelContainer

@onready var title_label: Label = $VBox/Title
@onready var leaderboard_label: Label = $VBox/Leaderboard
@onready var crossover_label: Label = $VBox/Crossovers

@export var update_interval: float = 0.3
var _timer: float = 0.0

func _ready() -> void:
	_refresh()

func _process(delta: float) -> void:
	_timer += delta
	if _timer < update_interval:
		return
	_timer = 0.0
	_refresh()

func _refresh() -> void:
	if GAManager == null or not GAManager.enabled:
		title_label.text = "Generation Results"
		leaderboard_label.text = "GA disabled"
		crossover_label.text = ""
		return

	title_label.text = "Generation %d Results (before next run)" % GAManager.generation

	var ranked = GAManager.get_last_ranked()
	var lines: Array[String] = ["Top performers", ""]
	for i in range(min(6, ranked.size())):
		var row: Dictionary = ranked[i]
		var m: Dictionary = row.get("metrics", {})
		lines.append("%d) #%d fit %.3f | carrots %d | alive %.1fs" % [
			i + 1,
			int(row.get("genome_id", -1)),
			float(row.get("fitness", 0.0)),
			int(m.get("carrots_eaten", 0)),
			float(m.get("alive_time", 0.0))
		])
	leaderboard_label.text = "\n".join(lines)

	var cross_lines: Array[String] = ["Crossovers + mutations", ""]
	var breeding_lines = GAManager.get_last_breeding_lines()
	for i in range(min(8, breeding_lines.size())):
		cross_lines.append(String(breeding_lines[i]))
	crossover_label.text = "\n".join(cross_lines)
