class_name DefenseTower
extends Node2D

@export var range: float = 155.0
@export var damage: int = 18
@export var attack_interval: float = 0.45

var cooldown := 0.0
var laser_timer := 0.0
var laser_target := Vector2.ZERO
var tower_type := "laser"
var level := 1
var max_level := 3
var splash_radius := 0.0
var body_color := Color(0.2, 0.42, 0.58)
var accent_color := Color(0.34, 0.7, 0.86)
var beam_color := Color(1.0, 0.85, 0.35)
var pulse := 0.0
var attack_pulse_timer := 0.0


func _ready() -> void:
	queue_redraw()


func configure(kind: String) -> void:
	tower_type = kind
	level = 1
	_refresh_stats()
	queue_redraw()


func can_upgrade() -> bool:
	return level < max_level


func get_upgrade_cost() -> int:
	if not can_upgrade():
		return 0
	if tower_type == "cannon":
		return 95 + level * 55
	return 70 + level * 45


func upgrade() -> bool:
	if not can_upgrade():
		return false

	level += 1
	_refresh_stats()
	queue_redraw()
	return true


func get_display_name() -> String:
	return "Dělová věž" if tower_type == "cannon" else "Laserová věž"


func _refresh_stats() -> void:
	if tower_type == "cannon":
		range = 128.0 + float(level - 1) * 16.0
		damage = 32 + (level - 1) * 17
		attack_interval = max(0.72, 0.95 - float(level - 1) * 0.08)
		splash_radius = 52.0 + float(level - 1) * 9.0
		body_color = Color(0.48, 0.32, 0.22)
		accent_color = Color(0.91, 0.58, 0.25)
		beam_color = Color(1.0, 0.5, 0.22)
	else:
		tower_type = "laser"
		range = 172.0 + float(level - 1) * 22.0
		damage = 17 + (level - 1) * 8
		attack_interval = max(0.24, 0.34 - float(level - 1) * 0.04)
		splash_radius = 0.0
		body_color = Color(0.16, 0.36, 0.58)
		accent_color = Color(0.28, 0.74, 0.96)
		beam_color = Color(0.55, 0.92, 1.0)


func _process(delta: float) -> void:
	cooldown = max(cooldown - delta, 0.0)
	laser_timer = max(laser_timer - delta, 0.0)
	attack_pulse_timer = max(attack_pulse_timer - delta, 0.0)
	pulse += delta

	if cooldown == 0.0:
		var target: RaiderEnemy = _find_target()
		if target != null:
			_attack(target)
			cooldown = attack_interval

	queue_redraw()


func _find_target() -> RaiderEnemy:
	var best_target: RaiderEnemy = null
	var best_distance: float = INF

	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue

		var enemy := node as RaiderEnemy
		if enemy == null or not enemy.alive:
			continue

		var distance: float = global_position.distance_to(enemy.global_position)
		if distance <= range and distance < best_distance:
			best_target = enemy
			best_distance = distance

	return best_target


func _attack(enemy: RaiderEnemy) -> void:
	var target_position: Vector2 = enemy.global_position

	if splash_radius > 0.0:
		for node in get_tree().get_nodes_in_group("enemies"):
			var other := node as RaiderEnemy
			if other != null and other.alive and target_position.distance_to(other.global_position) <= splash_radius:
				other.take_damage(damage)
	else:
		enemy.take_damage(damage)

	laser_target = to_local(target_position)
	laser_timer = 0.14 if splash_radius > 0.0 else 0.09
	attack_pulse_timer = 0.18


func _draw() -> void:
	var aim_direction := Vector2(0, -1)
	if laser_target.length() > 1.0:
		aim_direction = laser_target.normalized()

	var ring_alpha: float = 0.12 + sin(pulse * 2.2) * 0.035
	draw_arc(Vector2.ZERO, range, 0.0, TAU, 96, Color(accent_color.r, accent_color.g, accent_color.b, ring_alpha), 2.0, true)
	draw_arc(Vector2.ZERO, range + 8.0, 0.0, TAU, 96, Color(accent_color.r, accent_color.g, accent_color.b, 0.045), 6.0, true)
	if attack_pulse_timer > 0.0:
		var attack_ratio: float = attack_pulse_timer / 0.18
		draw_arc(Vector2.ZERO, 38.0 + (1.0 - attack_ratio) * 24.0, 0.0, TAU, 48, Color(beam_color.r, beam_color.g, beam_color.b, attack_ratio * 0.45), 3.0, true)
	draw_circle(Vector2(5, 7), 31.0, Color(0.01, 0.018, 0.022, 0.48))
	_draw_hex_body(Vector2.ZERO, 30.0, body_color.darkened(0.08), body_color.lightened(0.28))
	draw_circle(Vector2.ZERO, 22.0, body_color.lightened(0.08))
	draw_circle(Vector2.ZERO, 14.0, accent_color)
	draw_circle(Vector2.ZERO, 7.5, Color(0.95, 0.94, 0.78))

	if tower_type == "cannon":
		_draw_barrel(aim_direction, 43.0, 8.0, Color(0.2, 0.16, 0.14), Color(0.96, 0.63, 0.28))
		draw_arc(Vector2.ZERO, splash_radius, 0.0, TAU, 48, Color(1.0, 0.58, 0.22, 0.16), 2.0, true)
	else:
		_draw_barrel(aim_direction, 46.0, 4.5, Color(0.72, 0.9, 0.98), Color(0.45, 0.92, 1.0))
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 40, Color(0.55, 0.92, 1.0, 0.2), 2.0, true)

	for index in range(level):
		draw_circle(Vector2(-12 + index * 12, 34), 4.0, Color(0.07, 0.08, 0.06, 0.55))
		draw_circle(Vector2(-12 + index * 12, 33), 3.2, Color(0.96, 0.88, 0.42))

	if laser_timer > 0.0:
		var shot_ratio: float = laser_timer / (0.14 if splash_radius > 0.0 else 0.09)
		draw_line(Vector2.ZERO, laser_target, Color(beam_color.r, beam_color.g, beam_color.b, 0.22), 11.0, true)
		draw_line(Vector2.ZERO, laser_target, beam_color, 4.0, true)
		draw_circle(laser_target, 12.0 if splash_radius > 0.0 else 6.0, Color(beam_color.r, beam_color.g, beam_color.b, 0.55))
		draw_arc(laser_target, 24.0 - shot_ratio * 12.0, 0.0, TAU, 32, Color(beam_color.r, beam_color.g, beam_color.b, shot_ratio * 0.6), 2.0, true)


func _draw_barrel(direction: Vector2, length: float, half_width: float, base_color: Color, tip_color: Color) -> void:
	var normal := Vector2(-direction.y, direction.x) * half_width
	var start := direction * 7.0
	var end := direction * length
	var barrel_points := PackedVector2Array()
	barrel_points.append(start + normal)
	barrel_points.append(end + normal * 0.72)
	barrel_points.append(end - normal * 0.72)
	barrel_points.append(start - normal)
	draw_colored_polygon(barrel_points, base_color)
	barrel_points.append(barrel_points[0])
	draw_polyline(barrel_points, base_color.lightened(0.3), 1.6, true)
	draw_circle(end, half_width * 0.9, tip_color)
	draw_circle(end, half_width * 0.42, Color(1.0, 0.96, 0.72, 0.78))


func _draw_hex_body(center: Vector2, radius: float, fill_color: Color, outline_color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(6):
		var angle: float = PI / 6.0 + float(index) * TAU / 6.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)

	draw_colored_polygon(points, fill_color)
	points.append(points[0])
	draw_polyline(points, outline_color, 2.0, true)
