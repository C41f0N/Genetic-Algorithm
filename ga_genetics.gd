extends RefCounted
class_name GAGenetics

const GENE_BOUNDS := {
	"speed": Vector2(20.0, 300.0),
	"vision_distance": Vector2(10.0, 300.0),
	"vision_cone_angle": Vector2(15.0, 80.0),
	"health_decay_rate": Vector2(0, 0),
	"flee_speed_multiplier": Vector2(1.0, 2.5),
	"predator_detection_distance": Vector2(30.0, 280.0),
}

## Narrow bounds used only for generation 0 — ensures rabbits start weak.
const INITIAL_BOUNDS := {
	"speed": Vector2(20.0, 80.0),
	"vision_distance": Vector2(10.0, 60.0),
	"vision_cone_angle": Vector2(15.0, 30.0),
	"health_decay_rate": Vector2(0, 0),
	"flee_speed_multiplier": Vector2(1.0, 1.2),
	"predator_detection_distance": Vector2(30.0, 70.0),
}

const GENE_KEYS := [
	"speed",
	"vision_distance",
	"vision_cone_angle",
	"health_decay_rate",
	"flee_speed_multiplier",
	"predator_detection_distance",
]

static func random_genome(rng: RandomNumberGenerator, genome_id: int, generation: int) -> Dictionary:
	var g: Dictionary = {
		"genome_id": genome_id,
		"generation": generation,
		"parent1_id": -1,
		"parent2_id": -1,
		"mutations": [],
	}
	# Gen 0 uses narrow initial bounds; later gens use full bounds.
	var bounds_table: Dictionary = INITIAL_BOUNDS if generation == 0 else GENE_BOUNDS
	for key in GENE_KEYS:
		var bounds: Vector2 = bounds_table[key]
		g[key] = rng.randf_range(bounds.x, bounds.y)
	return g

static func blend_crossover(parent_a: Dictionary, parent_b: Dictionary, child_id: int, generation: int) -> Dictionary:
	var child: Dictionary = {
		"genome_id": child_id,
		"generation": generation,
		"parent1_id": int(parent_a.get("genome_id", -1)),
		"parent2_id": int(parent_b.get("genome_id", -1)),
		"mutations": [],
	}
	for key in GENE_KEYS:
		# Pick the BETTER (higher) gene from each parent — averaging kills progress.
		var value = max(float(parent_a[key]), float(parent_b[key]))
		child[key] = clamp_to_gene_bounds(key, value)
	return child

static func breed_child(parent_a: Dictionary, parent_b: Dictionary, child_id: int, generation: int, rng: RandomNumberGenerator, mutation_rate: float, mutation_scale: float) -> Dictionary:
	var child = blend_crossover(parent_a, parent_b, child_id, generation)
	var gene_rows: Array[Dictionary] = []
	for key in GENE_KEYS:
		var parent_a_value = float(parent_a.get(key, 0.0))
		var parent_b_value = float(parent_b.get(key, 0.0))
		var crossover_value = float(child.get(key, 0.0))
		gene_rows.append({
			"gene": key,
			"parent_a": parent_a_value,
			"parent_b": parent_b_value,
			"crossover": crossover_value,
			"mutation_delta": 0.0,
			"final": crossover_value,
			"mutated": false,
		})

	var mutations: Array[Dictionary] = []
	for key in GENE_KEYS:
		if rng.randf() > mutation_rate:
			continue

		var bounds: Vector2 = GENE_BOUNDS[key]
		var range_size = bounds.y - bounds.x
		# Bias mutations upward (70% positive) to accelerate evolution.
		var raw_delta = rng.randf_range(0.0, range_size * mutation_scale)
		var delta = raw_delta if rng.randf() < 0.7 else -raw_delta
		var old_value = float(child[key])
		var new_value = clamp_to_gene_bounds(key, old_value + delta)
		child[key] = new_value
		var mutation = {
			"gene": key,
			"from": old_value,
			"to": new_value,
			"delta": new_value - old_value,
		}
		mutations.append(mutation)
		for row in gene_rows:
			if row.get("gene", "") == key:
				row["mutation_delta"] = mutation.get("delta", 0.0)
				row["final"] = new_value
				row["mutated"] = true
				row["mutation_from"] = old_value
				row["mutation_to"] = new_value
				break

	child["mutations"] = mutations
	return {
		"child_id": child_id,
		"generation": generation,
		"parent1_id": int(parent_a.get("genome_id", -1)),
		"parent2_id": int(parent_b.get("genome_id", -1)),
		"genome": child,
		"gene_rows": gene_rows,
		"mutations": mutations,
	}

static func mutate_genome(genome: Dictionary, rng: RandomNumberGenerator, mutation_rate: float, mutation_scale: float) -> void:
	var mutations: Array = []
	for key in GENE_KEYS:
		if rng.randf() > mutation_rate:
			continue
		var bounds: Vector2 = GENE_BOUNDS[key]
		var range_size = bounds.y - bounds.x
		var delta = rng.randf_range(-range_size * mutation_scale, range_size * mutation_scale)
		var old_value = float(genome[key])
		genome[key] = clamp_to_gene_bounds(key, old_value + delta)
		mutations.append({
			"gene": key,
			"from": old_value,
			"to": float(genome[key]),
		})
	genome["mutations"] = mutations

static func clamp_to_gene_bounds(key: String, value: float) -> float:
	var bounds: Vector2 = GENE_BOUNDS[key]
	return clamp(value, bounds.x, bounds.y)
