extends Node

enum Phase {
	SETUP,
	RUNNING,
	EVALUATION,
	BREEDING,
}

signal generation_started(generation: int)
signal phase_changed(phase_name: String)

@export var enabled: bool = true
@export var population_size: int = 80
@export var generation_duration_seconds: float = 60.0
@export var inter_phase_delay_seconds: float = 2.0
@export var elite_count: int = 10
@export var mutation_rate: float = 0.50
@export var mutation_scale: float = 0.40
@export var seed: int = 12345
@export var fast_forward_scale: float = 2.0

var generation: int = 0
var phase: Phase = Phase.SETUP
var time_remaining: float = 0.0
var phase_delay: float = 0.0
var paused: bool = false
var fast_forward_enabled: bool = false
var review_locked: bool = false

var _rng := RandomNumberGenerator.new()
var _next_genome_id: int = 1
var _current_genomes: Array[Dictionary] = []
var _fitness_records: Dictionary = {}
var _last_ranked: Array[Dictionary] = []
var _last_breeding_lines: Array[String] = []
var _last_breeding_iterations: Array[Dictionary] = []
var _last_generation_report: Dictionary = {}
var _generation_history: Array[Dictionary] = []

func _ready() -> void:
	_rng.seed = seed
	_apply_time_scale()
	if enabled:
		call_deferred("start_ga")

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _process(delta: float) -> void:
	if not enabled:
		return

	if paused:
		return

	if phase_delay > 0.0:
		phase_delay = max(0.0, phase_delay - delta)
		if phase_delay == 0.0:
			_continue_after_delay()
		return

	if phase == Phase.RUNNING:
		time_remaining = max(0.0, time_remaining - delta)
		if _living_rabbit_count() == 0 or time_remaining <= 0.0:
			_begin_evaluation()

func start_ga() -> void:
	paused = false
	review_locked = false
	_apply_time_scale()
	generation = 0
	_next_genome_id = 1
	_current_genomes.clear()
	_fitness_records.clear()
	_last_ranked.clear()
	_last_breeding_lines.clear()
	_last_breeding_iterations.clear()
	_last_generation_report.clear()
	_generation_history.clear()
	_start_setup_phase()

func register_rabbit_death(rabbit: Node, cause: String) -> void:
	if not enabled:
		return

	if rabbit == null:
		return

	var record = rabbit.snapshot_fitness_data() if rabbit.has_method("snapshot_fitness_data") else {}
	record["death_cause"] = cause
	var genome_id = int(record.get("genome_id", rabbit.get("genome_id") if rabbit else -1))
	if genome_id < 0:
		return
	_fitness_records[genome_id] = record

func get_phase_name() -> String:
	match phase:
		Phase.SETUP:
			return "SETUP"
		Phase.RUNNING:
			return "RUNNING"
		Phase.EVALUATION:
			return "EVALUATION"
		Phase.BREEDING:
			return "BREEDING"
	return "UNKNOWN"

func is_paused() -> bool:
	return paused

func is_fast_forward_enabled() -> bool:
	return fast_forward_enabled

func is_review_locked() -> bool:
	return review_locked

func get_fast_forward_scale() -> float:
	return fast_forward_scale

func pause_simulation() -> void:
	paused = true
	_apply_time_scale()

func resume_simulation() -> void:
	paused = false
	_apply_time_scale()

func set_fast_forward_enabled(enabled_fast: bool) -> void:
	fast_forward_enabled = enabled_fast
	_apply_time_scale()

func set_fast_forward_scale(scale: float) -> void:
	fast_forward_scale = max(1.0, scale)
	fast_forward_enabled = fast_forward_scale > 1.0
	_apply_time_scale()

func toggle_fast_forward() -> void:
	set_fast_forward_enabled(not fast_forward_enabled)

func skip_to_evaluation() -> void:
	if not enabled:
		return
	if phase == Phase.RUNNING:
		_begin_evaluation()

func advance_to_next_phase() -> void:
	if not enabled:
		return

	if phase == Phase.SETUP:
		phase_delay = 0.0
		_start_running_phase()
		return

	if phase == Phase.RUNNING:
		_begin_evaluation()
		return

	if phase == Phase.EVALUATION:
		_begin_breeding()
		return

	if phase == Phase.BREEDING:
		review_locked = false
		paused = false
		phase_delay = 0.0
		generation += 1
		_apply_time_scale()
		_start_setup_phase()
		return

func get_last_ranked() -> Array[Dictionary]:
	return _last_ranked

func get_last_breeding_lines() -> Array[String]:
	return _last_breeding_lines

func get_last_breeding_iterations() -> Array[Dictionary]:
	return _last_breeding_iterations

func get_generation_report() -> Dictionary:
	return _last_generation_report

func get_overlay_text() -> String:
	if not enabled:
		return "GA: disabled"

	var lines: Array[String] = []
	lines.append("Generation %d | Phase: %s" % [generation, get_phase_name()])
	if phase == Phase.RUNNING:
		lines.append("Time Left: %.1fs | Alive Rabbits: %d" % [time_remaining, _living_rabbit_count()])
	if phase == Phase.SETUP:
		lines.append("Initial genomes for this generation:")
		for i in range(min(4, _current_genomes.size())):
			var g: Dictionary = _current_genomes[i]
			lines.append("  #%d spd %.1f vis %.1f dec %.2f" % [int(g.get("genome_id", -1)), float(g.get("speed", 0.0)), float(g.get("vision_distance", 0.0)), float(g.get("health_decay_rate", 0.0))])
	if phase == Phase.EVALUATION or phase == Phase.BREEDING:
		lines.append("Top performers:")
		for i in range(min(3, _last_ranked.size())):
			var row: Dictionary = _last_ranked[i]
			var row_metrics: Dictionary = row.get("metrics", {})
			lines.append("  %d) #%d fit %.3f carrots %d alive %.1fs" % [i + 1, int(row.get("genome_id", -1)), float(row.get("fitness", 0.0)), int(row_metrics.get("carrots_eaten", 0)), float(row_metrics.get("alive_time", 0.0))])
	if phase == Phase.BREEDING:
		lines.append("Crossovers + mutations:")
		for i in range(min(4, _last_breeding_lines.size())):
			lines.append("  %s" % _last_breeding_lines[i])
	return "\n".join(lines)

func _start_setup_phase() -> void:
	phase = Phase.SETUP
	review_locked = false
	emit_signal("phase_changed", get_phase_name())
	_reset_wolves_for_generation()
	if _current_genomes.is_empty():
		_current_genomes = _create_random_generation(population_size)
	_spawn_generation(_current_genomes)
	emit_signal("generation_started", generation)
	phase_delay = inter_phase_delay_seconds

func _continue_after_delay() -> void:
	if phase == Phase.SETUP:
		_start_running_phase()
	elif phase == Phase.BREEDING:
		generation += 1
		_start_setup_phase()

func _start_running_phase() -> void:
	phase = Phase.RUNNING
	review_locked = false
	time_remaining = generation_duration_seconds
	emit_signal("phase_changed", get_phase_name())

func _begin_evaluation() -> void:
	if phase == Phase.EVALUATION or phase == Phase.BREEDING:
		return
	phase = Phase.EVALUATION
	_collect_survivors_metrics()
	_last_ranked = _rank_population()
	_last_generation_report = {
		"generation": generation,
		"summary": _build_generation_summary(),
		"ranked": _last_ranked.duplicate(true),
		"breeding_iterations": [],
		"next_genomes": [],
	}
	_generation_history.append(_last_generation_report.get("summary", {}).duplicate(true))
	review_locked = true
	paused = false
	_apply_time_scale()
	emit_signal("phase_changed", get_phase_name())

func _begin_breeding() -> void:
	phase = Phase.BREEDING
	review_locked = true
	paused = false
	_apply_time_scale()
	var next_gen = _breed_next_generation()
	_current_genomes = next_gen
	if _last_generation_report.is_empty():
		_last_generation_report = {}
	_last_generation_report["breeding_iterations"] = _last_breeding_iterations.duplicate(true)
	_last_generation_report["next_genomes"] = _current_genomes.duplicate(true)
	emit_signal("phase_changed", get_phase_name())

func _create_random_generation(count: int) -> Array[Dictionary]:
	var genomes: Array[Dictionary] = []
	for _i in range(count):
		genomes.append(GAGenetics.random_genome(_rng, _take_genome_id(), generation))
	return genomes

func _spawn_generation(genomes: Array[Dictionary]) -> void:
	_fitness_records.clear()
	var manager = _get_rabbit_manager()
	if manager and manager.has_method("spawn_with_genomes"):
		manager.spawn_with_genomes(genomes)
	else:
		call_deferred("_spawn_generation", genomes)

func _collect_survivors_metrics() -> void:
	for node in get_tree().get_nodes_in_group("rabbit"):
		if node == null or not node.has_method("snapshot_fitness_data"):
			continue
		var data = node.snapshot_fitness_data()
		var gid = int(data.get("genome_id", -1))
		if gid >= 0:
			if not data.has("death_cause"):
				data["death_cause"] = "alive_at_timeout"
			_fitness_records[gid] = data

func _rank_population() -> Array[Dictionary]:
	var ranked: Array[Dictionary] = []
	for genome in _current_genomes:
		var gid = int(genome.get("genome_id", -1))
		var metrics: Dictionary = _fitness_records.get(gid, {
			"alive_time": 0.0,
			"carrots_eaten": 0,
			"predator_escapes": 0,
			"health": 0.0,
			"max_health": 100.0,
		})
		if not metrics.has("max_health"):
			metrics["max_health"] = 100.0
		var fitness = _calculate_fitness(metrics)
		_set_live_rabbit_fitness(gid, fitness)
		ranked.append({
			"genome": genome,
			"genome_id": gid,
			"fitness": fitness,
			"metrics": metrics,
		})
	ranked.sort_custom(func(a, b): return float(a.get("fitness", 0.0)) > float(b.get("fitness", 0.0)))
	return ranked

func _calculate_fitness(metrics: Dictionary) -> float:
	var survival = clamp(float(metrics.get("alive_time", 0.0)) / generation_duration_seconds, 0.0, 1.0)
	var carrots = min(float(metrics.get("carrots_eaten", 0.0)) / 8.0, 1.0)
	var escapes = min(float(metrics.get("predator_escapes", 0.0)) / 5.0, 1.0)
	var max_health = max(float(metrics.get("max_health", 100.0)), 1.0)
	var health_ratio = clamp(float(metrics.get("health", 0.0)) / max_health, 0.0, 1.0)
	return 0.25 * carrots + 0.40 * survival + 0.25 * escapes + 0.10 * health_ratio

func _breed_next_generation() -> Array[Dictionary]:
	_last_breeding_lines.clear()
	_last_breeding_iterations.clear()
	if _last_ranked.is_empty():
		return _create_random_generation(population_size)

	var next_gen: Array[Dictionary] = []
	var elites = min(elite_count, _last_ranked.size())
	for i in range(elites):
		var ranked_row: Dictionary = _last_ranked[i]
		var elite = (ranked_row.get("genome", {}) as Dictionary).duplicate(true)
		elite["generation"] = generation + 1
		elite["parent1_id"] = int(ranked_row.get("genome_id", -1))
		elite["parent2_id"] = -1
		elite["mutations"] = []
		next_gen.append(elite)
		_last_breeding_lines.append("Elite kept: #%d" % int(ranked_row.get("genome_id", -1)))

	var pool_size = max(2, int(ceil(_last_ranked.size() * 0.5)))
	var breeder_pool: Array[Dictionary] = []
	for i in range(pool_size):
		breeder_pool.append(_last_ranked[i])

	while next_gen.size() < population_size:
		var parent_a = _tournament_pick(breeder_pool)
		var parent_b = _tournament_pick(breeder_pool)
		var breeding_result = GAGenetics.breed_child(parent_a.get("genome", {}), parent_b.get("genome", {}), _take_genome_id(), generation + 1, _rng, mutation_rate, mutation_scale)
		var child: Dictionary = breeding_result.get("genome", {})
		next_gen.append(child)
		_last_breeding_iterations.append(breeding_result)

		var msg = "#%d + #%d -> #%d" % [int(breeding_result.get("parent1_id", -1)), int(breeding_result.get("parent2_id", -1)), int(breeding_result.get("child_id", -1))]
		var muts: Array = breeding_result.get("mutations", [])
		if not muts.is_empty():
			var names: Array[String] = []
			for m in muts:
				names.append(String(m.get("gene", "?")))
			msg += " (mut: %s)" % ", ".join(names)
		_last_breeding_lines.append(msg)

	if not _last_generation_report.is_empty():
		_last_generation_report["breeding_iterations"] = _last_breeding_iterations.duplicate(true)
		_last_generation_report["next_genomes"] = next_gen.duplicate(true)

	return next_gen

func _tournament_pick(pool: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = pool[_rng.randi_range(0, pool.size() - 1)]
	for _i in range(3):
		var candidate: Dictionary = pool[_rng.randi_range(0, pool.size() - 1)]
		if float(candidate.get("fitness", 0.0)) > float(best.get("fitness", 0.0)):
			best = candidate
	return best

func _living_rabbit_count() -> int:
	return get_tree().get_nodes_in_group("rabbit").size()

func _take_genome_id() -> int:
	var id = _next_genome_id
	_next_genome_id += 1
	return id

func _set_live_rabbit_fitness(genome_id: int, fitness: float) -> void:
	for node in get_tree().get_nodes_in_group("rabbit"):
		if not is_instance_valid(node):
			continue
		if int(node.get("genome_id")) == genome_id:
			node.set("fitness_score", fitness)
			return

func _get_rabbit_manager() -> Node:
	return get_tree().get_first_node_in_group("rabbit_manager")

func _reset_wolves_for_generation() -> void:
	var manager = get_tree().get_first_node_in_group("wolf_manager")
	if manager and manager.has_method("reset_for_generation"):
		manager.reset_for_generation()

func _apply_time_scale() -> void:
	if paused or review_locked:
		Engine.time_scale = 0.0
		return

	if fast_forward_enabled:
		Engine.time_scale = fast_forward_scale
	else:
		Engine.time_scale = 1.0

func get_generation_history() -> Array[Dictionary]:
	return _generation_history

func _build_generation_summary() -> Dictionary:
	var total_fitness := 0.0
	var best_fitness := 0.0
	var total_carrots := 0
	var total_speed := 0.0
	var survivors := 0
	for row in _last_ranked:
		var fitness = float(row.get("fitness", 0.0))
		total_fitness += fitness
		best_fitness = max(best_fitness, fitness)
		var metrics: Dictionary = row.get("metrics", {})
		total_carrots += int(metrics.get("carrots_eaten", 0))
		if String(metrics.get("death_cause", "")) == "" or String(metrics.get("death_cause", "")) == "alive_at_timeout":
			survivors += 1
		var genome: Dictionary = row.get("genome", {})
		total_speed += float(genome.get("speed", 0.0))
	var pop := _last_ranked.size()
	return {
		"generation": generation,
		"population": pop,
		"best_fitness": best_fitness,
		"avg_fitness": 0.0 if pop == 0 else total_fitness / float(pop),
		"total_carrots": total_carrots,
		"survivors": survivors,
		"survival_rate": 0.0 if pop == 0 else float(survivors) / float(pop),
		"avg_speed": 0.0 if pop == 0 else total_speed / float(pop),
	}
