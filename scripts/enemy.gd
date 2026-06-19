class_name RaiderEnemy
extends Node2D

signal died(reward)
signal reached_base(damage)

var path_points: Array = []
var waypoint_index := 0
var max_health := 45
var health := 45
var speed := 70.0
var reward := 12
var base_damage := 8
var alive := true
var enemy_kind := "raider"
var slow_timer := 0.0
var slow_multiplier := 0.45
var radius := 15.0
var body_color := Color(0.75, 0.25, 0.22)
var outline_color := Color(1.0, 0.55, 0.42)
var hit_flash_timer := 0.0
var anim_time := 0.0


func _ready() -> void:
	add_to_group("enemies")
	queue_redraw()


func setup(points: Array, start_health: int, move_speed: float, energy_reward: int, damage: int, kind: String = "raider") -> void:
	path_points = points.duplicate()
	max_health = start_health
	health = start_health
	speed = move_speed
	reward = energy_reward
	base_damage = damage
	alive = true
	enemy_kind = kind
	_apply_kind_visuals()

	if not path_points.is_empty():
		global_position = path_points[0]
		waypoint_index = 1

	queue_redraw()


func _process(delta: float) -> void:
	if not alive or path_points.is_empty():
		return

	anim_time += delta
	slow_timer = max(slow_timer - delta, 0.0)
	hit_flash_timer = max(hit_flash_timer - delta, 0.0)

	if waypoint_index >= path_points.size():
		_hit_base()
		return

	var target: Vector2 = path_points[waypoint_index]
	var to_target: Vector2 = target - global_position
	var distance: float = to_target.length()
	var current_speed: float = speed * (slow_multiplier if slow_timer > 0.0 else 1.0)
	var step: float = current_speed * delta

	if distance <= step:
		global_position = target
		waypoint_index += 1
		if waypoint_index >= path_points.size():
			_hit_base()
	else:
		global_position += to_target.normalized() * step
		rotation = to_target.angle()

	queue_redraw()


func apply_emp(emp_damage: int, slow_time: float) -> void:
	if not alive:
		return

	slow_timer = max(slow_timer, slow_time)
	take_damage(emp_damage)


func take_damage(amount: int) -> void:
	if not alive or amount <= 0:
		return

	health -= amount
	hit_flash_timer = 0.12
	queue_redraw()

	if health <= 0:
		alive = false
		died.emit(reward)
		queue_free()


func _hit_base() -> void:
	if not alive:
		return

	alive = false
	reached_base.emit(base_damage)
	queue_free()


func _apply_kind_visuals() -> void:
	if enemy_kind == "brute":
		radius = 20.0
		body_color = Color(0.49, 0.19, 0.14)
		outline_color = Color(0.98, 0.48, 0.25)
	elif enemy_kind == "scout":
		radius = 12.0
		body_color = Color(0.86, 0.43, 0.22)
		outline_color = Color(1.0, 0.78, 0.32)
	else:
		radius = 15.0
		body_color = Color(0.75, 0.25, 0.22)
		outline_color = Color(1.0, 0.55, 0.42)


func _draw() -> void:
	var health_ratio: float = clampf(float(health) / float(max_health), 0.0, 1.0)
	_draw_motion_trail()

	draw_circle(Vector2(4, 5), radius + 3.0, Color(0.03, 0.02, 0.02, 0.42))
	_draw_body_shape()
	draw_circle(Vector2(-radius * 0.2, 0), radius * 0.34, body_color.lightened(0.16))

	if hit_flash_timer > 0.0:
		var flash_alpha: float = hit_flash_timer / 0.12
		draw_circle(Vector2.ZERO, radius * 0.86, Color(1.0, 0.95, 0.75, flash_alpha * 0.55))

	var nose_points := PackedVector2Array()
	nose_points.append(Vector2(radius + 6.0, 0))
	nose_points.append(Vector2(radius * 0.2, -radius * 0.48))
	nose_points.append(Vector2(radius * 0.2, radius * 0.48))
	draw_colored_polygon(nose_points, Color(0.98, 0.74, 0.34))

	if enemy_kind == "brute":
		draw_line(Vector2(-radius * 0.52, -radius * 0.52), Vector2(radius * 0.32, -radius * 0.16), Color(1.0, 0.55, 0.32, 0.7), 2.0, true)
		draw_line(Vector2(-radius * 0.52, radius * 0.52), Vector2(radius * 0.32, radius * 0.16), Color(1.0, 0.55, 0.32, 0.7), 2.0, true)
	elif enemy_kind == "scout":
		draw_line(Vector2(-radius * 0.8, -radius * 0.45), Vector2(radius * 0.2, -radius * 0.8), Color(1.0, 0.9, 0.48, 0.8), 2.0, true)
		draw_line(Vector2(-radius * 0.8, radius * 0.45), Vector2(radius * 0.2, radius * 0.8), Color(1.0, 0.9, 0.48, 0.8), 2.0, true)

	if slow_timer > 0.0:
		var slow_alpha: float = 0.55 + 0.18 * sin(anim_time * 8.0)
		draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 32, Color(0.45, 0.9, 1.0, slow_alpha), 3.0, true)

	var bar_width: float = max(38.0, radius * 2.7)
	var bar_rect := Rect2(Vector2(-bar_width * 0.5, -radius - 14.0), Vector2(bar_width, 6))
	draw_rect(Rect2(bar_rect.position + Vector2(2, 2), bar_rect.size), Color(0.02, 0.01, 0.01, 0.45))
	draw_rect(bar_rect, Color(0.14, 0.07, 0.07))
	draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * health_ratio, bar_rect.size.y)), Color(0.95, 0.2, 0.16).lerp(Color(0.35, 0.94, 0.42), health_ratio))
	draw_rect(bar_rect, Color(0.95, 0.83, 0.68, 0.7), false, 1.0)


func _draw_motion_trail() -> void:
	var trail_color := Color(1.0, 0.42, 0.18, 0.0)
	if slow_timer > 0.0:
		trail_color = Color(0.42, 0.9, 1.0, 0.0)

	for index in range(3):
		var trail_alpha: float = 0.16 - float(index) * 0.045
		var trail_radius: float = max(3.0, radius * (0.52 - float(index) * 0.11))
		var offset := Vector2(-radius - 9.0 - float(index) * 9.0, sin(anim_time * 9.0 + float(index)) * 1.8)
		draw_circle(offset, trail_radius, Color(trail_color.r, trail_color.g, trail_color.b, trail_alpha))


func _draw_body_shape() -> void:
	var points := PackedVector2Array()
	if enemy_kind == "brute":
		points.append(Vector2(radius * 0.62, 0))
		points.append(Vector2(radius * 0.24, -radius * 0.86))
		points.append(Vector2(-radius * 0.62, -radius * 0.72))
		points.append(Vector2(-radius, 0))
		points.append(Vector2(-radius * 0.62, radius * 0.72))
		points.append(Vector2(radius * 0.24, radius * 0.86))
	elif enemy_kind == "scout":
		points.append(Vector2(radius, 0))
		points.append(Vector2(-radius * 0.35, -radius * 0.78))
		points.append(Vector2(-radius * 0.72, 0))
		points.append(Vector2(-radius * 0.35, radius * 0.78))
	else:
		points.append(Vector2(radius * 0.88, 0))
		points.append(Vector2(radius * 0.18, -radius * 0.78))
		points.append(Vector2(-radius * 0.85, -radius * 0.48))
		points.append(Vector2(-radius * 0.78, radius * 0.48))
		points.append(Vector2(radius * 0.18, radius * 0.78))

	draw_colored_polygon(points, body_color)
	points.append(points[0])
	draw_polyline(points, outline_color, 2.2, true)
