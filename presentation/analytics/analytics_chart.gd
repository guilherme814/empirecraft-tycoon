class_name AnalyticsChart
extends Control
## Renderizador gráfico reutilizável: linhas, área e barras, com escala, grade, rótulos e legenda.

const PALETTE := [
	Color(0.20, 0.82, 0.88),
	Color(0.34, 0.79, 0.54),
	Color(0.98, 0.69, 0.29),
	Color(0.68, 0.56, 0.96),
	Color(0.96, 0.43, 0.51),
	Color(0.48, 0.70, 0.95)
]
const GRID_COLOR := Color(0.65, 0.78, 0.82, 0.15)
const TEXT_COLOR := Color(0.80, 0.88, 0.91, 0.82)
const MUTED_COLOR := Color(0.62, 0.72, 0.76, 0.70)

var chart: Dictionary = {}

func _init() -> void:
	custom_minimum_size = Vector2(0, 190)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_chart(definition: Dictionary) -> void:
	chart = definition.duplicate(true)
	queue_redraw()

func _draw() -> void:
	var font := get_theme_default_font()
	if font == null or size.x < 80.0 or size.y < 80.0:
		return
	var series: Array = chart.get("series", [])
	var count := 0
	var min_value := 0.0
	var max_value := 0.0
	var has_negative := false
	for item in series:
		var values: Array = item.get("values", [])
		count = maxi(count, values.size())
		for point in values:
			var value := float(point.get("value", 0.0))
			min_value = minf(min_value, value)
			max_value = maxf(max_value, value)
			if value < 0.0:
				has_negative = true
	if count == 0 or series.is_empty():
		draw_string(font, Vector2(14, size.y * 0.55), "Sem dados históricos neste período.", HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, 13, MUTED_COLOR)
		return
	if not has_negative:
		min_value = 0.0
	if is_equal_approx(max_value, min_value):
		max_value = min_value + 1.0
	var span := maxf(0.001, max_value - min_value)
	var plot_left := 66.0
	var plot_right := size.x - 14.0
	var plot_top := 34.0
	var plot_bottom := size.y - 32.0
	var plot_width := maxf(1.0, plot_right - plot_left)
	var plot_height := maxf(1.0, plot_bottom - plot_top)
	var zero_y := plot_bottom - ((0.0 - min_value) / span) * plot_height
	for tick in 5:
		var fraction := float(tick) / 4.0
		var value := max_value - span * fraction
		var y := plot_top + plot_height * fraction
		draw_line(Vector2(plot_left, y), Vector2(plot_right, y), GRID_COLOR, 1.0, true)
		var label := _format_value(value, String(chart.get("format", "integer")))
		draw_string(font, Vector2(3.0, y + 4.0), label, HORIZONTAL_ALIGNMENT_RIGHT, plot_left - 10.0, 11, MUTED_COLOR)
	if min_value < 0.0 and max_value > 0.0:
		draw_line(Vector2(plot_left, zero_y), Vector2(plot_right, zero_y), Color(0.82, 0.90, 0.92, 0.35), 1.4, true)
	var kind := String(chart.get("kind", "line"))
	var group_width := plot_width / float(maxi(1, count))
	for series_index in series.size():
		var item: Dictionary = series[series_index]
		var values: Array = item.get("values", [])
		var color: Color = PALETTE[series_index % PALETTE.size()]
		if kind == "bar":
			var bar_group_width := group_width * 0.76
			var bar_width := maxf(2.0, bar_group_width / float(series.size()))
			for point_index in values.size():
				var value := float(values[point_index].get("value", 0.0))
				var x := plot_left + group_width * float(point_index) + (group_width - bar_group_width) * 0.5 + bar_width * float(series_index)
				var y := plot_bottom - ((value - min_value) / span) * plot_height
				var top_y := minf(y, zero_y)
				var height := maxf(1.0, absf(zero_y - y))
				draw_rect(Rect2(x, top_y, maxf(1.5, bar_width - 2.0), height), color, true)
		else:
			var points := PackedVector2Array()
			for point_index in values.size():
				var value := float(values[point_index].get("value", 0.0))
				var x := plot_left + (plot_width * 0.5 if count <= 1 else group_width * float(point_index) + group_width * 0.5)
				var y := plot_bottom - ((value - min_value) / span) * plot_height
				points.append(Vector2(x, y))
			if kind == "area" and points.size() >= 2:
				var area := PackedVector2Array()
				area.append(Vector2(points[0].x, zero_y))
				for point in points:
					area.append(point)
				area.append(Vector2(points[points.size() - 1].x, zero_y))
				draw_colored_polygon(area, Color(color.r, color.g, color.b, 0.13))
			for point_index in range(1, points.size()):
				draw_line(points[point_index - 1], points[point_index], color, 2.4, true)
			for point in points:
				draw_circle(point, 3.0, color)
	_draw_x_labels(font, series, count, plot_left, plot_width, plot_bottom)
	_draw_legend(font, series)

func _draw_x_labels(font: Font, series: Array, count: int, left: float, width: float, y: float) -> void:
	if count <= 0 or series.is_empty():
		return
	var first_values: Array = series[0].get("values", [])
	var indices: Array[int] = [0]
	if count > 2:
		indices.append(int(floor(float(count - 1) * 0.5)))
	if count > 1:
		indices.append(count - 1)
	for index in indices:
		if index >= first_values.size():
			continue
		var label := String(first_values[index].get("label", ""))
		if label.length() > 10:
			label = label.substr(0, 10)
		var x := left + (width * 0.5 if count <= 1 else width * float(index) / float(count - 1))
		var text_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, Vector2(x - text_width * 0.5, y + 17.0), label, HORIZONTAL_ALIGNMENT_LEFT, text_width + 4.0, 10, MUTED_COLOR)

func _draw_legend(font: Font, series: Array) -> void:
	var x := 68.0
	for index in series.size():
		var label := String(series[index].get("label", "Série %d" % (index + 1)))
		var color: Color = PALETTE[index % PALETTE.size()]
		draw_rect(Rect2(x, 8.0, 8.0, 8.0), color, true)
		draw_string(font, Vector2(x + 13.0, 16.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, TEXT_COLOR)
		x += 23.0 + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x
		if x > size.x - 90.0:
			break

static func _format_value(value: float, value_format: String) -> String:
	match value_format:
		"money":
			var magnitude := absf(value)
			var suffix := ""
			if magnitude >= 1000000000.0:
				value /= 1000000000.0
				suffix = " bi"
			elif magnitude >= 1000000.0:
				value /= 1000000.0
				suffix = " mi"
			elif magnitude >= 1000.0:
				value /= 1000.0
				suffix = " mil"
			return ("-US$ " if value < 0.0 else "US$ ") + ("%.1f" % absf(value)) + suffix
		"percent":
			return "%.0f%%" % value
		"rating":
			return "%.1f" % value
		"decimal":
			return "%.1f" % value
		_:
			return "%.0f" % value
