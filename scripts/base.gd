class_name CommanderBase
extends Node2D

signal health_changed(current, maximum)
signal destroyed

@export var max_health: int = 220

var health: int = max_health
var anim_time := 0.0


func _ready() -> void:
	health = max_health
	queue_redraw()


func _process(delta: float) -> void:
	anim_time += delta
	queue_redraw()


func reset_health(new_max_health: int) -> void:
	max_health = new_max_health
	health = max_health
	health_changed.emit(health, max_health)
	queue_redraw()


func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0:
		return

	health = max(health - amount, 0)
	health_changed.emit(health, max_health)
	queue_redraw()

	if health == 0:
		destroyed.emit()


func repair(amount: int) -> int:
	if amount <= 0 or health <= 0:
		return 0

	var previous_health := health
	health = min(health + amount, max_health)

	if health != previous_health:
		health_changed.emit(health, max_health)
		queue_redraw()

	return health - previous_health


func is_damaged() -> bool:
	return health < max_health


func _draw() -> void:
	var body_color := Color(0.22, 0.48, 0.62)
	var outline_color := Color(0.72, 0.9, 0.98)
	var core_color := Color(0.98, 0.83, 0.38)
	var core_pulse: float = 0.22 + 0.07 * sin(anim_time * 3.0)

	draw_circle(Vector2(6, 8), 55.0, Color(0.01, 0.018, 0.02, 0.42))
	_draw_octagon(Vector2.ZERO, 48.0, body_color.darkened(0.05), outline_color)
	draw_rect(Rect2(Vector2(-29, -57), Vector2(58, 26)), Color(0.15, 0.32, 0.42))
	draw_rect(Rect2(Vector2(-29, -57), Vector2(58, 26)), outline_color, false, 2.0)
	draw_line(Vector2(-39, -24), Vector2(-58, -46), outline_color.darkened(0.18), 3.0, true)
	draw_line(Vector2(39, -24), Vector2(58, -46), outline_color.darkened(0.18), 3.0, true)
	draw_circle(Vector2(-60, -48), 4.0, Color(0.95, 0.78, 0.34))
	draw_circle(Vector2(60, -48), 4.0, Color(0.95, 0.78, 0.34))
	draw_circle(Vector2.ZERO, 29.0, Color(core_color.r, core_color.g, core_color.b, core_pulse))
	draw_circle(Vector2.ZERO, 22.0, Color(core_color.r, core_color.g, core_color.b, 0.18))
	draw_circle(Vector2.ZERO, 17.0, core_color)
	draw_circle(Vector2.ZERO, 8.0, Color(1.0, 0.96, 0.68))
	draw_line(Vector2(-32, 28), Vector2(32, 28), Color(0.14, 0.27, 0.34), 6.0, true)
	draw_line(Vector2(-26, 37), Vector2(26, 37), Color(0.14, 0.27, 0.34), 5.0, true)

	var health_ratio := float(health) / float(max_health)
	var bar_rect := Rect2(Vector2(-54, -76), Vector2(108, 10))
	draw_rect(Rect2(bar_rect.position + Vector2(2, 2), bar_rect.size), Color(0.02, 0.01, 0.01, 0.45))
	draw_rect(bar_rect, Color(0.16, 0.08, 0.08))
	draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * health_ratio, bar_rect.size.y)), Color(0.95, 0.2, 0.14).lerp(Color(0.33, 0.86, 0.45), health_ratio))
	draw_rect(bar_rect, Color(0.95, 0.95, 0.95, 0.82), false, 1.0)


func _draw_octagon(center: Vector2, radius: float, fill_color: Color, outline_color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(8):
		var angle := PI / 8.0 + float(index) * TAU / 8.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)

	draw_colored_polygon(points, fill_color)
	points.append(points[0])
	draw_polyline(points, outline_color, 3.0, true)
