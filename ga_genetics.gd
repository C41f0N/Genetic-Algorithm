extends RefCounted
class_name GAGenetics

const GENE_BOUNDS := {
	"speed": Vector2(90.0, 200.0),
	"vision_distance": Vector2(160.0, 300.0),
	"vision_cone_angle": Vector2(70.0, 140.0),
	"health_decay_rate": Vector2(1.5, 3.5),
	"flee_speed_multiplier": Vector2(1.1, 1.7),
	"predator_detection_distance": Vector2(120.0, 260.0),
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
	for key in GENE_KEYS:
		var bounds: Vector2 = GENE_BOUNDS[key]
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
		var value = (float(parent_a[key]) + float(parent_b[key])) * 0.5
		child[key] = clamp_to_gene_bounds(key, value)
	return child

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
