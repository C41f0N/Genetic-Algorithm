extends PanelContainer

@onready var title_label: Label = $VBox/Header
@onready var summary_label: Label = $VBox/Summary
@onready var leaderboard_label: RichTextLabel = $VBox/Body/Content/LeaderboardBox/Leaderboard
@onready var iteration_list: ItemList = $VBox/Body/Content/IterationBox/IterationList
@onready var offspring_label: RichTextLabel = $VBox/Body/Content/OffspringBox/OffspringList
@onready var detail_label: RichTextLabel = $VBox/Body/Content/DetailBox/Detail
@onready var prev_button: Button = $VBox/Body/Content/IterationBox/IterationNav/PrevIteration
@onready var next_button: Button = $VBox/Body/Content/IterationBox/IterationNav/NextIteration
@onready var continue_button: Button = $VBox/BottomBar/Continue

var _selected_iteration_index: int = 0

func _ready() -> void:
	iteration_list.item_selected.connect(_on_iteration_selected)
	prev_button.pressed.connect(_on_prev_iteration_pressed)
	next_button.pressed.connect(_on_next_iteration_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	if GAManager != null:
		GAManager.phase_changed.connect(_on_phase_changed)
		GAManager.generation_started.connect(_on_generation_started)
	_refresh()

func _process(_delta: float) -> void:
	_refresh_visibility()

func _on_phase_changed(_phase_name: String) -> void:
	_refresh()

func _on_generation_started(_generation: int) -> void:
	_refresh()

func _on_iteration_selected(index: int) -> void:
	_selected_iteration_index = index
	_update_detail()

func _on_prev_iteration_pressed() -> void:
	if iteration_list.get_item_count() == 0:
		return
	_selected_iteration_index = maxi(0, _selected_iteration_index - 1)
	iteration_list.select(_selected_iteration_index)
	_update_detail()

func _on_next_iteration_pressed() -> void:
	if iteration_list.get_item_count() == 0:
		return
	_selected_iteration_index = mini(iteration_list.get_item_count() - 1, _selected_iteration_index + 1)
	iteration_list.select(_selected_iteration_index)
	_update_detail()

func _on_continue_pressed() -> void:
	if GAManager == null or not GAManager.enabled:
		return
	GAManager.advance_to_next_phase()

func _refresh() -> void:
	if GAManager == null or not GAManager.enabled:
		visible = false
		return

	_refresh_visibility()
	continue_button.text = "Start Breeding" if GAManager.get_phase_name() == "EVALUATION" else "Continue Generation"
	var report: Dictionary = GAManager.get_generation_report()
	if report.is_empty():
		title_label.text = "Generation Review"
		summary_label.text = "No generation report available yet."
		leaderboard_label.text = ""
		iteration_list.clear()
		detail_label.text = ""
		return

	var generation_number = int(report.get("generation", GAManager.generation))
	title_label.text = "Generation %d Review" % generation_number
	var summary: Dictionary = report.get("summary", {})
	var child_count = int((report.get("next_genomes", []) as Array).size())
	var phase_name = GAManager.get_phase_name()
	var summary_suffix = ""
	if phase_name == "EVALUATION":
		summary_suffix = " | Ready to breed"
	elif phase_name == "BREEDING":
		summary_suffix = " | Offspring generated"
	summary_label.text = "Population: %d | Best: %.3f | Avg: %.3f | Total Carrots: %d | Children: %d%s" % [
		int(summary.get("population", 0)),
		float(summary.get("best_fitness", 0.0)),
		float(summary.get("avg_fitness", 0.0)),
		int(summary.get("total_carrots", 0)),
		child_count,
		summary_suffix
	]

	_refresh_leaderboard(report)
	_refresh_iterations(report)
	_refresh_offspring(report)
	_update_detail()

func _refresh_visibility() -> void:
	visible = GAManager != null and GAManager.enabled and GAManager.is_review_locked()

func _refresh_leaderboard(report: Dictionary) -> void:
	var ranked: Array = report.get("ranked", [])
	var lines: Array[String] = ["[b]Ranked Rabbits[/b]", ""]
	for i in range(ranked.size()):
		if i >= 6:
			break
		var row: Dictionary = ranked[i]
		var metrics: Dictionary = row.get("metrics", {})
		lines.append("%d) #%d fit %.3f\n    carrots %d | alive %.1fs | escapes %d" % [
			i + 1,
			int(row.get("genome_id", -1)),
			float(row.get("fitness", 0.0)),
			int(metrics.get("carrots_eaten", 0)),
			float(metrics.get("alive_time", 0.0)),
			int(metrics.get("predator_escapes", 0))
		])
	leaderboard_label.bbcode_enabled = true
	leaderboard_label.text = "\n".join(lines)

func _refresh_iterations(report: Dictionary) -> void:
	var iterations: Array = report.get("breeding_iterations", [])
	iteration_list.clear()
	if iterations.is_empty():
		iteration_list.add_item("No breeding iterations yet. Click Start Breeding.")
		_selected_iteration_index = 0
		return
	for i in range(iterations.size()):
		var iteration: Dictionary = iterations[i]
		var child_id = int(iteration.get("child_id", -1))
		var parent1_id = int(iteration.get("parent1_id", -1))
		var parent2_id = int(iteration.get("parent2_id", -1))
		var mutation_count = int((iteration.get("mutations", []) as Array).size())
		iteration_list.add_item("Child #%d | Parents #%d x #%d | Mutations %d" % [child_id, parent1_id, parent2_id, mutation_count])

	if iteration_list.get_item_count() > 0:
		_selected_iteration_index = clampi(_selected_iteration_index, 0, iteration_list.get_item_count() - 1)
		iteration_list.select(_selected_iteration_index)
	else:
		_selected_iteration_index = 0

func _refresh_offspring(report: Dictionary) -> void:
	var next_genomes: Array = report.get("next_genomes", [])
	var lines: Array[String] = ["[b]Final Offspring[/b]", ""]
	if next_genomes.is_empty():
		lines.append("No offspring yet. Click Start Breeding to generate the next generation.")
	for i in range(next_genomes.size()):
		var genome: Dictionary = next_genomes[i]
		lines.append("[b]Rabbit #%d[/b]  Gen %d  Parents #%d x #%d" % [
			int(genome.get("genome_id", -1)),
			int(genome.get("generation", 0)),
			int(genome.get("parent1_id", -1)),
			int(genome.get("parent2_id", -1))
		])
		lines.append("  speed %.3f | vision %.3f | cone %.3f" % [
			float(genome.get("speed", 0.0)),
			float(genome.get("vision_distance", 0.0)),
			float(genome.get("vision_cone_angle", 0.0))
		])
		lines.append("  decay %.3f | flee %.3f | pred_dist %.3f" % [
			float(genome.get("health_decay_rate", 0.0)),
			float(genome.get("flee_speed_multiplier", 0.0)),
			float(genome.get("predator_detection_distance", 0.0))
		])
		var muts: Array = genome.get("mutations", [])
		if muts.is_empty():
			lines.append("  mutations: none")
		else:
			var mut_names: Array[String] = []
			for mutation in muts:
				mut_names.append("%s %+.3f" % [String(mutation.get("gene", "?")), float(mutation.get("delta", 0.0))])
			lines.append("  mutations: %s" % ", ".join(mut_names))
		lines.append("")
	offspring_label.bbcode_enabled = true
	offspring_label.text = "\n".join(lines)

func _update_detail() -> void:
	if GAManager == null:
		detail_label.text = ""
		return

	var report: Dictionary = GAManager.get_generation_report()
	var iterations: Array = report.get("breeding_iterations", [])
	if iterations.is_empty() or _selected_iteration_index < 0 or _selected_iteration_index >= iterations.size():
		detail_label.text = "Breeding has not started yet. Click Start Breeding to generate and inspect children."
		return

	var iteration: Dictionary = iterations[_selected_iteration_index]
	var genome: Dictionary = iteration.get("genome", {})
	var gene_rows: Array = iteration.get("gene_rows", [])
	var mutations: Array = iteration.get("mutations", [])
	var parent1_id = int(iteration.get("parent1_id", -1))
	var parent2_id = int(iteration.get("parent2_id", -1))
	var child_id = int(iteration.get("child_id", -1))

	var detail_lines: Array[String] = []
	detail_lines.append("[b]Child #%d[/b]  Parents #%d x #%d" % [child_id, parent1_id, parent2_id])
	detail_lines.append("")
	detail_lines.append("[b]Per-gene crossover and mutation[/b]")
	for row in gene_rows:
		var gene_name = String(row.get("gene", "?"))
		var parent_a = float(row.get("parent_a", 0.0))
		var parent_b = float(row.get("parent_b", 0.0))
		var crossover = float(row.get("crossover", 0.0))
		var mutation_delta = float(row.get("mutation_delta", 0.0))
		var final_value = float(row.get("final", 0.0))
		var mutation_tag = ""
		if bool(row.get("mutated", false)):
			mutation_tag = " [color=tomato]mutated %+.3f[/color]" % mutation_delta
		detail_lines.append("%s: A %.3f | B %.3f | cross %.3f%s | final %.3f" % [gene_name, parent_a, parent_b, crossover, mutation_tag, final_value])

	detail_lines.append("")
	detail_lines.append("[b]Final offspring genome[/b]")
	for key in GAGenetics.GENE_KEYS:
		detail_lines.append("%s: %.3f" % [key, float(genome.get(key, 0.0))])

	detail_lines.append("")
	detail_lines.append("[b]Mutation summary[/b]")
	if mutations.is_empty():
		detail_lines.append("No mutations applied.")
	else:
		for mutation in mutations:
			detail_lines.append("%s: %.3f -> %.3f (%+.3f)" % [String(mutation.get("gene", "?")), float(mutation.get("from", 0.0)), float(mutation.get("to", 0.0)), float(mutation.get("delta", 0.0))])

	detail_label.bbcode_enabled = true
	detail_label.text = "\n".join(detail_lines)
