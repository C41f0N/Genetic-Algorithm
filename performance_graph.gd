extends PanelContainer

## Draws a multi-line performance graph from GAManager.get_generation_history().
## Lines: Best Fitness, Avg Fitness, Survival Rate, Avg Speed (normalised).

const PADDING := Vector2(60.0, 40.0)
const LINE_COLORS := {
	"best_fitness": Color(0.2, 1.0, 0.4),       # bright green
	"avg_fitness":  Color(0.3, 0.7, 1.0),        # sky blue
	"survival_rate": Color(1.0, 0.85, 0.2),      # gold
	"avg_speed":    Color(1.0, 0.4, 0.4),         # coral red
}
const LABELS := {
	"best_fitness": "Best Fitness",
	"avg_fitness":  "Avg Fitness",
	"survival_rate": "Survival %",
	"avg_speed":    "Avg Speed",
}
const SPEED_NORMALISER := 300.0  # speeds are 0-300, normalise to 0-1

var _default_font: Font
var _default_font_size: int = 14
var _small_font_size: int = 12

func _ready() -> void:
	_default_font = ThemeDB.fallback_font
	# Style the panel background
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.92)
	style.border_color = Color(0.3, 0.3, 0.45, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	if GAManager == null:
		return

	var history: Array = GAManager.get_generation_history()
	if history.size() < 2:
		_draw_placeholder()
		return

	var rect := _graph_rect()
	_draw_background_grid(rect, history.size())
	_draw_axes(rect, history.size())

	for key in LINE_COLORS.keys():
		_draw_data_line(rect, history, key, LINE_COLORS[key])

	_draw_legend(rect)

func _draw_placeholder() -> void:
	var center := size * 0.5
	draw_string(_default_font, center - Vector2(100, 0), "Waiting for generation data...",
		HORIZONTAL_ALIGNMENT_CENTER, -1, _default_font_size, Color(0.6, 0.6, 0.7))

func _graph_rect() -> Rect2:
	return Rect2(
		PADDING,
		size - PADDING * 2.0
	)

func _draw_background_grid(rect: Rect2, gen_count: int) -> void:
	var grid_color := Color(0.25, 0.25, 0.35, 0.4)

	# Horizontal grid lines (0%, 25%, 50%, 75%, 100%)
	for i in range(5):
		var ratio := float(i) / 4.0
		var y := rect.position.y + rect.size.y * (1.0 - ratio)
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), grid_color, 1.0)
		var label := "%d%%" % int(ratio * 100)
		draw_string(_default_font, Vector2(rect.position.x - 48, y + 5), label,
			HORIZONTAL_ALIGNMENT_RIGHT, 44, _small_font_size, Color(0.5, 0.5, 0.6))

	# Vertical grid lines per generation
	var max_gens: int = max(gen_count - 1, 1)
	for i in range(gen_count):
		var x := rect.position.x + (float(i) / float(max_gens)) * rect.size.x
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), grid_color, 1.0)

func _draw_axes(rect: Rect2, gen_count: int) -> void:
	var axis_color := Color(0.6, 0.6, 0.7)
	# X axis
	draw_line(Vector2(rect.position.x, rect.end.y), rect.end, axis_color, 2.0)
	# Y axis
	draw_line(rect.position, Vector2(rect.position.x, rect.end.y), axis_color, 2.0)

	# X axis labels (generation numbers)
	var max_gens: int = max(gen_count - 1, 1)
	for i in range(gen_count):
		var x := rect.position.x + (float(i) / float(max_gens)) * rect.size.x
		draw_string(_default_font, Vector2(x - 4, rect.end.y + 18), str(i),
			HORIZONTAL_ALIGNMENT_LEFT, -1, _small_font_size, Color(0.5, 0.5, 0.6))

	# Axis titles
	draw_string(_default_font, Vector2(rect.position.x + rect.size.x * 0.4, rect.end.y + 34),
		"Generation", HORIZONTAL_ALIGNMENT_CENTER, -1, _default_font_size, Color(0.7, 0.7, 0.8))

func _draw_data_line(rect: Rect2, history: Array, key: String, color: Color) -> void:
	var points := PackedVector2Array()
	var max_gens: int = max(history.size() - 1, 1)

	for i in range(history.size()):
		var entry: Dictionary = history[i]
		var value := _get_normalised_value(entry, key)
		var x := rect.position.x + (float(i) / float(max_gens)) * rect.size.x
		var y := rect.position.y + rect.size.y * (1.0 - value)
		points.append(Vector2(x, y))

	# Draw the line segments
	if points.size() >= 2:
		for i in range(points.size() - 1):
			draw_line(points[i], points[i + 1], color, 2.5, true)

	# Draw dots at each data point
	for pt in points:
		draw_circle(pt, 4.0, color)

func _draw_legend(rect: Rect2) -> void:
	var x := rect.position.x + 8
	var y := rect.position.y + 8
	var box_size := 12.0
	var spacing := 20.0
	var idx := 0

	for key in LINE_COLORS.keys():
		var yy := y + idx * spacing
		draw_rect(Rect2(x, yy, box_size, box_size), LINE_COLORS[key])
		draw_string(_default_font, Vector2(x + box_size + 6, yy + box_size - 1),
			LABELS[key], HORIZONTAL_ALIGNMENT_LEFT, -1, _small_font_size, Color(0.85, 0.85, 0.9))
		idx += 1

func _get_normalised_value(entry: Dictionary, key: String) -> float:
	var raw := float(entry.get(key, 0.0))
	if key == "avg_speed":
		return clamp(raw / SPEED_NORMALISER, 0.0, 1.0)
	# best_fitness, avg_fitness are already 0-1; survival_rate is 0-1
	return clamp(raw, 0.0, 1.0)
