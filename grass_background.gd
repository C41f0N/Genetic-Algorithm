extends Node2D

## Procedurally generates a lush grass background that tiles across the entire world.

const TILE_SIZE := 128
const GRASS_BASE := Color(0.22, 0.55, 0.15)       # rich green
const GRASS_LIGHT := Color(0.30, 0.65, 0.18)       # lighter blades
const GRASS_DARK := Color(0.14, 0.40, 0.10)        # shadows / darker patches
const GRASS_ACCENT := Color(0.35, 0.70, 0.22)      # bright highlight blades

var _grass_texture: ImageTexture

func _ready() -> void:
	_grass_texture = _create_grass_tile()
	z_index = -100   # render behind everything
	queue_redraw()

func _draw() -> void:
	if _grass_texture == null:
		return

	var world_min: Vector2 = WorldConfig.world_min
	var world_max: Vector2 = WorldConfig.world_max
	var tile_size_v := Vector2(TILE_SIZE, TILE_SIZE)

	# Tile the grass texture across the entire world area
	var x := world_min.x
	while x < world_max.x:
		var y := world_min.y
		while y < world_max.y:
			draw_texture_rect(_grass_texture, Rect2(Vector2(x, y), tile_size_v), false)
			y += TILE_SIZE
		x += TILE_SIZE

# ---------------------------------------------------------------------------
# Procedural grass tile generation
# ---------------------------------------------------------------------------
func _create_grass_tile() -> ImageTexture:
	var img := Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGB8)

	# 1. Fill base colour
	img.fill(GRASS_BASE)

	var rng := RandomNumberGenerator.new()
	rng.seed = 42   # deterministic so it looks the same every run

	# 2. Paint soft blotches for colour variation
	for _i in range(60):
		var cx := rng.randi_range(0, TILE_SIZE - 1)
		var cy := rng.randi_range(0, TILE_SIZE - 1)
		var radius := rng.randi_range(6, 20)
		var col: Color = [GRASS_LIGHT, GRASS_DARK][rng.randi_range(0, 1)]
		_paint_circle(img, cx, cy, radius, col, 0.35, rng)

	# 3. Scatter individual grass blade dots / short strokes
	for _i in range(400):
		var bx := rng.randi_range(0, TILE_SIZE - 1)
		var by := rng.randi_range(0, TILE_SIZE - 1)
		var col: Color = [GRASS_ACCENT, GRASS_LIGHT, GRASS_DARK][rng.randi_range(0, 2)]
		var alpha := rng.randf_range(0.25, 0.65)
		# short vertical stroke (1-3 px)
		var length := rng.randi_range(1, 3)
		for dy in range(length):
			var py := (by + dy) % TILE_SIZE
			var existing := img.get_pixel(bx, py)
			img.set_pixel(bx, py, existing.lerp(col, alpha))

	# 4. A few bright specks to add life
	for _i in range(80):
		var sx := rng.randi_range(0, TILE_SIZE - 1)
		var sy := rng.randi_range(0, TILE_SIZE - 1)
		var existing := img.get_pixel(sx, sy)
		img.set_pixel(sx, sy, existing.lerp(GRASS_ACCENT, 0.45))

	var tex := ImageTexture.create_from_image(img)
	return tex

func _paint_circle(img: Image, cx: int, cy: int, radius: int,
		col: Color, strength: float, rng: RandomNumberGenerator) -> void:
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			if dx * dx + dy * dy > radius * radius:
				continue
			var px := (cx + dx) % TILE_SIZE
			var py := (cy + dy) % TILE_SIZE
			if px < 0:
				px += TILE_SIZE
			if py < 0:
				py += TILE_SIZE
			var dist_ratio := sqrt(float(dx * dx + dy * dy)) / float(radius)
			var alpha := strength * (1.0 - dist_ratio) * rng.randf_range(0.7, 1.0)
			var existing := img.get_pixel(px, py)
			img.set_pixel(px, py, existing.lerp(col, alpha))
