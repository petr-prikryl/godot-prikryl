extends Node2D

const TOWER_SCENE: PackedScene = preload("res://scenes/tower.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")

const VIEW_SIZE := Vector2(900, 720)
const LASER_COST := 100
const CANNON_COST := 155
const REPAIR_COST := 75
const REPAIR_AMOUNT := 70
const BASE_INCOME := 4
const INCOME_UPGRADE := 3
const MAX_INCOME_LEVEL := 4
const EMP_COST := 150
const EMP_DAMAGE := 38
const EMP_SLOW_TIME := 3.0
const EMP_COOLDOWN := 10.0

@onready var towers_node: Node2D = $Towers
@onready var enemies_node: Node2D = $Enemies
@onready var base: CommanderBase = $Base
@onready var wave_manager: WaveManager = $WaveManager
@onready var ui: GameUI = $GameUI

var energy := 180
var income_level := 1
var energy_income := BASE_INCOME
var income_timer := 0.0
var game_over := false
var selected_tower_type := "laser"
var emp_cooldown := 0.0
var current_map_index := 0
var current_map_name := ""
var path_points: Array = []
var build_sites: Array = []
var map_time := 0.0
var hover_site_index := -1

var maps: Array = [
	{
		"name": "Vnější hřeben",
		"difficulty": 1.0,
		"waves": 5,
		"start_energy": 190,
		"base_health": 220,
		"first_prep": 8.0,
		"between_prep": 10.0,
		"bg": Color(0.065, 0.105, 0.105),
		"top": Color(0.09, 0.18, 0.19),
		"bottom": Color(0.11, 0.16, 0.09),
		"path": [
			Vector2(30, 112), Vector2(165, 112), Vector2(165, 592), Vector2(350, 592),
			Vector2(350, 246), Vector2(555, 246), Vector2(555, 506), Vector2(720, 506),
			Vector2(720, 360), Vector2(835, 360)
		],
		"sites": [
			Vector2(88, 218), Vector2(88, 432), Vector2(258, 94), Vector2(262, 320),
			Vector2(266, 522), Vector2(442, 150), Vector2(456, 392), Vector2(636, 150),
			Vector2(646, 362), Vector2(654, 608), Vector2(800, 238), Vector2(806, 490)
		],
	},
	{
		"name": "Železný průsmyk",
		"difficulty": 1.32,
		"waves": 6,
		"start_energy": 170,
		"base_health": 215,
		"first_prep": 7.0,
		"between_prep": 8.5,
		"bg": Color(0.105, 0.095, 0.088),
		"top": Color(0.17, 0.135, 0.105),
		"bottom": Color(0.095, 0.08, 0.072),
		"path": [
			Vector2(28, 620), Vector2(178, 620), Vector2(178, 122), Vector2(330, 122),
			Vector2(330, 492), Vector2(526, 492), Vector2(526, 214), Vector2(720, 214),
			Vector2(720, 372), Vector2(835, 372)
		],
		"sites": [
			Vector2(92, 532), Vector2(94, 324), Vector2(250, 210), Vector2(258, 416),
			Vector2(432, 116), Vector2(438, 596), Vector2(618, 326), Vector2(640, 118),
			Vector2(804, 274), Vector2(802, 500)
		],
	},
	{
		"name": "Jádrová brána",
		"difficulty": 1.68,
		"waves": 7,
		"start_energy": 160,
		"base_health": 205,
		"first_prep": 6.0,
		"between_prep": 7.0,
		"bg": Color(0.07, 0.075, 0.115),
		"top": Color(0.13, 0.085, 0.17),
		"bottom": Color(0.06, 0.09, 0.115),
		"path": [
			Vector2(30, 352), Vector2(148, 352), Vector2(148, 142), Vector2(312, 142),
			Vector2(312, 596), Vector2(478, 596), Vector2(478, 270), Vector2(638, 270),
			Vector2(638, 482), Vector2(835, 482)
		],
		"sites": [
			Vector2(82, 244), Vector2(236, 64), Vector2(236, 454), Vector2(398, 350),
			Vector2(408, 648), Vector2(558, 154), Vector2(728, 360), Vector2(780, 586)
		],
	},
]


func _ready() -> void:
	base.health_changed.connect(_on_base_health_changed)
	base.destroyed.connect(_on_base_destroyed)
	wave_manager.spawn_enemy_requested.connect(_on_spawn_enemy_requested)
	wave_manager.wave_started.connect(_on_wave_started)
	wave_manager.wave_cleared.connect(_on_wave_cleared)
	wave_manager.waiting_for_wave.connect(_on_waiting_for_wave)
	wave_manager.all_waves_completed.connect(_on_all_waves_completed)
	ui.repair_requested.connect(_on_repair_requested)
	ui.upgrade_income_requested.connect(_on_upgrade_income_requested)
	ui.tower_type_selected.connect(_on_tower_type_selected)
	ui.emp_requested.connect(_on_emp_requested)
	ui.restart_requested.connect(_on_restart_requested)

	_load_map(0)


func _process(delta: float) -> void:
	map_time += delta
	_update_hover_site()

	if game_over:
		queue_redraw()
		return

	emp_cooldown = max(emp_cooldown - delta, 0.0)

	var active_enemies := _get_active_enemy_count()
	if wave_manager.is_wave_active() or active_enemies > 0:
		income_timer += delta
		if income_timer >= 1.0:
			var ticks := int(income_timer)
			income_timer -= float(ticks)
			energy += energy_income * ticks
	else:
		income_timer = 0.0

	_check_wave_clear()
	_update_ui()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var mouse_position := get_global_mouse_position()
		if mouse_position.x < 0.0 or mouse_position.y < 0.0 or mouse_position.x > VIEW_SIZE.x or mouse_position.y > VIEW_SIZE.y:
			return

		for index in range(build_sites.size()):
			if mouse_position.distance_to(build_sites[index]["position"]) <= 42.0:
				if bool(build_sites[index]["occupied"]):
					_try_upgrade_tower(index)
				else:
					_try_build_tower(index)
				get_viewport().set_input_as_handled()
				return


func _draw() -> void:
	var top_color := _get_map_color("top", Color(0.07, 0.15, 0.18))
	var bg_color := _get_map_color("bg", Color(0.06, 0.11, 0.13))
	var bottom_color := _get_map_color("bottom", Color(0.1, 0.13, 0.09))
	_draw_vertical_gradient(Rect2(Vector2.ZERO, VIEW_SIZE), top_color, bottom_color, 32)
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), bg_color.darkened(0.08), false, 2.0)
	_draw_terrain_grid()
	_draw_terrain_details()

	_draw_scenery()

	_draw_path()
	_draw_base_plinth()

	for index in range(build_sites.size()):
		_draw_build_site(build_sites[index], index)

	_draw_map_frame()


func _try_build_tower(index: int) -> void:
	var tower_cost: int = _get_tower_cost(selected_tower_type)
	if energy < tower_cost:
		ui.show_message("Nemáš dost energie. %s stojí %d energie." % [_get_tower_name(selected_tower_type), tower_cost])
		return

	energy -= tower_cost
	var tower := TOWER_SCENE.instantiate() as DefenseTower
	towers_node.add_child(tower)
	tower.configure(selected_tower_type)
	tower.global_position = build_sites[index]["position"]

	var site: Dictionary = build_sites[index]
	site["occupied"] = true
	site["tower"] = tower
	build_sites[index] = site

	ui.show_message("%s postavena. Kliknutím ji později vylepšíš." % _get_tower_name(selected_tower_type))
	_update_ui()
	queue_redraw()


func _try_upgrade_tower(index: int) -> void:
	var tower: DefenseTower = build_sites[index]["tower"]
	if tower == null:
		ui.show_message("Toto stavební místo nemá platnou věž.")
		return

	if not tower.can_upgrade():
		ui.show_message("%s je už na maximální úrovni." % tower.get_display_name())
		return

	var upgrade_cost: int = tower.get_upgrade_cost()
	if energy < upgrade_cost:
		ui.show_message("Vylepšení na úroveň %d stojí %d energie." % [tower.level + 1, upgrade_cost])
		return

	energy -= upgrade_cost
	tower.upgrade()
	ui.show_message("%s vylepšena na úroveň %d." % [tower.get_display_name(), tower.level])
	_update_ui()
	queue_redraw()


func _on_spawn_enemy_requested(enemy_data: Dictionary) -> void:
	if game_over:
		return

	var enemy := ENEMY_SCENE.instantiate() as RaiderEnemy
	enemies_node.add_child(enemy)
	enemy.setup(
		path_points,
		int(enemy_data["health"]),
		float(enemy_data["speed"]),
		int(enemy_data["reward"]),
		int(enemy_data["damage"]),
		String(enemy_data.get("kind", "raider"))
	)
	enemy.died.connect(_on_enemy_died)
	enemy.reached_base.connect(_on_enemy_reached_base)
	_update_ui()


func _on_enemy_died(reward: int) -> void:
	if game_over:
		return

	energy += reward
	ui.show_message("Nepřítel zničen: +%d energie." % reward)
	call_deferred("_check_wave_clear")
	_update_ui()


func _on_enemy_reached_base(damage: int) -> void:
	if game_over:
		return

	base.take_damage(damage)
	if game_over:
		return

	ui.show_message("Nepřítel zasáhl základnu: -%d HP." % damage)
	call_deferred("_check_wave_clear")
	_update_ui()


func _on_repair_requested() -> void:
	if game_over:
		return

	if not base.is_damaged():
		ui.show_message("Základna je plně opravena.")
		return

	if energy < REPAIR_COST:
		ui.show_message("Nemáš dost energie. Oprava stojí %d energie." % REPAIR_COST)
		return

	energy -= REPAIR_COST
	var repaired := base.repair(REPAIR_AMOUNT)
	ui.show_message("Základna opravena o %d HP." % repaired)
	_update_ui()


func _on_upgrade_income_requested() -> void:
	if game_over:
		return

	var upgrade_cost := _get_generator_upgrade_cost()
	if upgrade_cost == 0:
		ui.show_message("Generátor je už na maximální úrovni.")
		return

	if energy < upgrade_cost:
		ui.show_message("Nemáš dost energie. Vylepšení stojí %d energie." % upgrade_cost)
		return

	energy -= upgrade_cost
	income_level += 1
	energy_income = BASE_INCOME + (income_level - 1) * INCOME_UPGRADE
	ui.show_message("Generátor L%d: během vln přibývá +%d energie/s." % [income_level, energy_income])
	_update_ui()


func _on_tower_type_selected(tower_type: String) -> void:
	if tower_type != "laser" and tower_type != "cannon":
		return

	selected_tower_type = tower_type
	ui.show_message("Vybráno: %s. Klikni na prázdné stavební místo." % _get_tower_name(selected_tower_type))
	_update_ui()


func _on_emp_requested() -> void:
	if game_over:
		return

	if emp_cooldown > 0.0:
		ui.show_message("EMP se dobíjí: %.1f s." % emp_cooldown)
		return

	if energy < EMP_COST:
		ui.show_message("Nemáš dost energie. EMP stojí %d energie." % EMP_COST)
		return

	var affected := 0
	for node in enemies_node.get_children():
		var enemy := node as RaiderEnemy
		if enemy != null and enemy.alive:
			enemy.apply_emp(EMP_DAMAGE, EMP_SLOW_TIME)
			affected += 1

	if affected == 0:
		ui.show_message("EMP nemá cíl. Na mapě nejsou nepřátelé.")
		return

	energy -= EMP_COST
	emp_cooldown = EMP_COOLDOWN
	ui.show_message("EMP zasáhlo %d nepřátel. Jsou poškozeni a zpomaleni." % affected)
	call_deferred("_check_wave_clear")
	_update_ui()


func _on_wave_started(wave_number: int, total_waves: int) -> void:
	ui.show_message("Vlna %d/%d začala. Generátor teď vyrábí energii." % [wave_number, total_waves])
	_update_ui()


func _on_wave_cleared(wave_number: int, total_waves: int) -> void:
	var bonus := _get_wave_clear_bonus(wave_number)
	energy += bonus
	if wave_number < total_waves:
		ui.show_message("Vlna %d přežita: +%d energie. Další vlna začne automaticky." % [wave_number, bonus])
	else:
		ui.show_message("Poslední vlna přežita.")
	_update_ui()


func _on_waiting_for_wave(wave_number: int, total_waves: int) -> void:
	ui.show_message("Příprava na vlnu %d/%d. Vylepši obranu před automatickým startem." % [wave_number, total_waves])
	_update_ui()


func _on_all_waves_completed() -> void:
	if current_map_index + 1 < maps.size():
		ui.show_message("Mapa %s přežita. Přesun na další mapu." % current_map_name)
		call_deferred("_load_map", current_map_index + 1)
	else:
		_end_game(true)


func _on_base_health_changed(_current: int, _maximum: int) -> void:
	_update_ui()


func _on_base_destroyed() -> void:
	_end_game(false)


func _on_restart_requested() -> void:
	get_tree().reload_current_scene()


func _check_wave_clear() -> void:
	if game_over:
		return

	if wave_manager.is_wave_spawning_done() and _get_active_enemy_count() == 0:
		wave_manager.notify_wave_cleared()


func _get_active_enemy_count() -> int:
	var count := 0
	for enemy in enemies_node.get_children():
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			count += 1
	return count


func _update_hover_site() -> void:
	var next_hover_site_index := -1
	var mouse_position := get_global_mouse_position()
	if mouse_position.x >= 0.0 and mouse_position.y >= 0.0 and mouse_position.x <= VIEW_SIZE.x and mouse_position.y <= VIEW_SIZE.y:
		for index in range(build_sites.size()):
			var site_position: Vector2 = build_sites[index]["position"]
			if mouse_position.distance_to(site_position) <= 44.0:
				next_hover_site_index = index
				break

	hover_site_index = next_hover_site_index


func _update_ui() -> void:
	if ui == null or base == null or wave_manager == null:
		return

	var active_enemies := _get_active_enemy_count()
	var generator_cost := _get_generator_upgrade_cost()
	ui.update_stats(
		current_map_name,
		current_map_index + 1,
		maps.size(),
		energy,
		energy_income,
		income_level,
		base.health,
		base.max_health,
		wave_manager.get_current_wave_number(),
		wave_manager.get_total_waves(),
		active_enemies,
		wave_manager.get_status_text(active_enemies)
	)
	ui.update_selected_tower(selected_tower_type, LASER_COST, CANNON_COST)
	ui.update_command_state(
		energy >= REPAIR_COST and base.is_damaged(),
		generator_cost > 0 and energy >= generator_cost,
		energy >= EMP_COST and emp_cooldown <= 0.0 and active_enemies > 0,
		game_over,
		emp_cooldown,
		generator_cost
	)


func _end_game(won: bool) -> void:
	if game_over:
		return

	game_over = true
	wave_manager.stop()

	for enemy in enemies_node.get_children():
		enemy.set_process(false)
	for tower in towers_node.get_children():
		tower.set_process(false)

	ui.show_game_over(won)
	ui.show_message("Vítězství: přežil jsi všechny vlny." if won else "Porážka: základna byla zničena.")
	_update_ui()


func _load_map(index: int) -> void:
	if index < 0 or index >= maps.size():
		return

	wave_manager.stop()
	_clear_level_nodes()

	current_map_index = index
	var map_data: Dictionary = maps[current_map_index]
	current_map_name = String(map_data["name"])
	path_points = (map_data["path"] as Array).duplicate()
	build_sites = _build_sites_from_positions(map_data["sites"] as Array)

	energy = int(map_data["start_energy"])
	income_level = 1
	energy_income = BASE_INCOME
	income_timer = 0.0
	emp_cooldown = 0.0
	selected_tower_type = "laser"
	game_over = false

	base.global_position = path_points[path_points.size() - 1]
	base.reset_health(int(map_data["base_health"]))

	wave_manager.configure_level(
		current_map_index + 1,
		int(map_data["waves"]),
		float(map_data["difficulty"]),
		float(map_data["first_prep"]),
		float(map_data["between_prep"])
	)
	wave_manager.start_game()

	ui.show_message("Mapa %d/%d: %s. Postav obranu před automatickou vlnou." % [current_map_index + 1, maps.size(), current_map_name])
	_update_ui()
	queue_redraw()


func _clear_level_nodes() -> void:
	for enemy in enemies_node.get_children():
		enemy.queue_free()
	for tower in towers_node.get_children():
		tower.queue_free()


func _build_sites_from_positions(site_positions: Array) -> Array:
	var sites: Array = []
	for position in site_positions:
		sites.append({"position": position, "occupied": false, "tower": null})
	return sites


func _get_tower_cost(tower_type: String) -> int:
	if tower_type == "cannon":
		return CANNON_COST
	return LASER_COST


func _get_tower_name(tower_type: String) -> String:
	if tower_type == "cannon":
		return "Dělová věž"
	return "Laserová věž"


func _get_generator_upgrade_cost() -> int:
	if income_level >= MAX_INCOME_LEVEL:
		return 0
	return 75 + (income_level - 1) * 65


func _get_wave_clear_bonus(wave_number: int) -> int:
	return 34 + wave_number * 12 + current_map_index * 10


func _get_map_color(key: String, fallback: Color) -> Color:
	if maps.is_empty():
		return fallback

	var map_data: Dictionary = maps[current_map_index]
	if map_data.has(key):
		return map_data[key]
	return fallback


func _draw_vertical_gradient(rect: Rect2, top_color: Color, bottom_color: Color, steps: int) -> void:
	var safe_steps: int = max(1, steps)
	for step in range(safe_steps):
		var top_ratio := float(step) / float(safe_steps)
		var bottom_ratio := float(step + 1) / float(safe_steps)
		var y := rect.position.y + rect.size.y * top_ratio
		var next_y := rect.position.y + rect.size.y * bottom_ratio
		var color := top_color.lerp(bottom_color, top_ratio)
		draw_rect(Rect2(Vector2(rect.position.x, y), Vector2(rect.size.x, next_y - y + 1.0)), color)


func _draw_terrain_grid() -> void:
	for x in range(0, int(VIEW_SIZE.x) + 1, 60):
		var alpha := 0.16 if x % 180 == 0 else 0.07
		draw_line(Vector2(x, 0), Vector2(x, VIEW_SIZE.y), Color(0.68, 0.82, 0.78, alpha), 1.0)
	for y in range(0, int(VIEW_SIZE.y) + 1, 60):
		var alpha := 0.14 if y % 180 == 0 else 0.06
		draw_line(Vector2(0, y), Vector2(VIEW_SIZE.x, y), Color(0.68, 0.82, 0.78, alpha), 1.0)


func _draw_terrain_details() -> void:
	for index in range(28):
		var detail_position := Vector2(
			fposmod(46.0 + float(index) * 151.0, VIEW_SIZE.x - 88.0) + 28.0,
			fposmod(82.0 + float(index) * 97.0, VIEW_SIZE.y - 110.0) + 38.0
		)
		var radius: float = 8.0 + fposmod(float(index) * 7.0, 18.0)
		var color_a := Color(0.12, 0.22, 0.18, 0.12)
		var color_b := Color(0.36, 0.28, 0.18, 0.09)
		var blend: float = fposmod(float(index) * 0.37, 1.0)
		draw_circle(detail_position, radius, color_a.lerp(color_b, blend))

	for index in range(18):
		var spark_position := Vector2(
			fposmod(96.0 + float(index) * 211.0, VIEW_SIZE.x - 120.0) + 44.0,
			fposmod(54.0 + float(index) * 137.0, VIEW_SIZE.y - 130.0) + 56.0
		)
		var spark_alpha: float = 0.08 + 0.04 * sin(map_time * 1.6 + float(index))
		draw_line(spark_position, spark_position + Vector2(16, -4), Color(0.85, 0.95, 0.82, spark_alpha), 1.0, true)


func _draw_path() -> void:
	for index in range(path_points.size() - 1):
		var start: Vector2 = path_points[index]
		var end: Vector2 = path_points[index + 1]
		var direction := (end - start).normalized()
		var normal := Vector2(-direction.y, direction.x)

		draw_line(start + Vector2(5, 7), end + Vector2(5, 7), Color(0.01, 0.015, 0.015, 0.38), 54.0, true)
		draw_line(start, end, Color(0.54, 0.44, 0.3), 48.0, true)
		draw_line(start, end, Color(0.2, 0.19, 0.17), 34.0, true)
		draw_line(start, end, Color(0.34, 0.3, 0.25), 27.0, true)
		draw_line(start + normal * 19.0, end + normal * 19.0, Color(0.86, 0.67, 0.36, 0.28), 2.0, true)
		draw_line(start - normal * 19.0, end - normal * 19.0, Color(0.08, 0.07, 0.06, 0.28), 2.0, true)

		var marker_count: int = int(start.distance_to(end) / 82.0)
		for marker_index in range(1, marker_count + 1):
			var marker_position := start.lerp(end, float(marker_index) / float(marker_count + 1))
			var marker_alpha: float = 0.34 + sin(map_time * 2.6 + float(marker_index) + float(index)) * 0.08
			draw_circle(marker_position, 3.0, Color(0.88, 0.68, 0.35, marker_alpha))

		var arrow_count: int = int(start.distance_to(end) / 118.0)
		for arrow_index in range(1, arrow_count + 1):
			var arrow_ratio: float = clampf(
				(float(arrow_index) + 0.12 * sin(map_time * 1.5 + float(index))) / float(arrow_count + 1),
				0.12,
				0.88
			)
			var arrow_position := start.lerp(end, arrow_ratio)
			var arrow_alpha: float = 0.22 + 0.08 * sin(map_time * 2.2 + float(arrow_index))
			_draw_path_arrow(arrow_position, direction, Color(0.92, 0.76, 0.42, arrow_alpha))

	for point in path_points:
		draw_circle(point + Vector2(3, 5), 26.0, Color(0.01, 0.012, 0.012, 0.24))
		draw_circle(point, 24.0, Color(0.47, 0.38, 0.26))
		draw_circle(point, 14.0, Color(0.22, 0.2, 0.18))
		draw_circle(point, 5.0, Color(0.86, 0.66, 0.35))


func _draw_path_arrow(center: Vector2, direction: Vector2, color: Color) -> void:
	var normal := Vector2(-direction.y, direction.x)
	var tip := center + direction * 12.0
	var tail := center - direction * 10.0
	draw_line(tip, tail + normal * 7.0, color, 2.0, true)
	draw_line(tip, tail - normal * 7.0, color, 2.0, true)


func _draw_build_site(site: Dictionary, site_index: int) -> void:
	var site_position: Vector2 = site["position"]
	var occupied: bool = site["occupied"]
	var fill_color := Color(0.16, 0.3, 0.36, 0.88) if occupied else Color(0.21, 0.5, 0.34, 0.9)
	var outline_color := Color(0.46, 0.86, 1.0, 0.92) if occupied else Color(0.76, 0.98, 0.62, 0.95)
	var is_hovered := site_index == hover_site_index
	var pulse_alpha: float = 0.1 + sin(map_time * 3.0 + float(site_index)) * 0.035

	draw_circle(site_position + Vector2(5, 7), 39.0, Color(0.01, 0.018, 0.018, 0.42))
	if is_hovered:
		draw_circle(site_position, 50.0, Color(outline_color.r, outline_color.g, outline_color.b, 0.13))
		draw_arc(site_position, 49.0, 0.0, TAU, 64, Color(outline_color.r, outline_color.g, outline_color.b, 0.72), 3.0, true)

	_draw_hex(site_position, 38.0, fill_color.darkened(0.08), outline_color.darkened(0.18))
	_draw_hex(site_position, 29.0, fill_color.lightened(0.08), outline_color)

	if not occupied:
		draw_arc(site_position, 18.0, 0.0, TAU, 36, Color(0.88, 1.0, 0.66, 0.35 + pulse_alpha), 3.0, true)
		draw_line(site_position + Vector2(-12, 0), site_position + Vector2(12, 0), Color(0.9, 1.0, 0.68), 2.0, true)
		draw_line(site_position + Vector2(0, -12), site_position + Vector2(0, 12), Color(0.9, 1.0, 0.68), 2.0, true)
	else:
		draw_circle(site_position, 12.0, Color(0.08, 0.14, 0.16, 0.56))
		var tower: DefenseTower = site["tower"]
		if tower != null and tower.can_upgrade():
			draw_arc(site_position, 43.0, 0.0, TAU, 56, Color(0.96, 0.84, 0.35, 0.44), 3.0, true)


func _draw_base_plinth() -> void:
	if path_points.is_empty():
		return

	var base_position: Vector2 = path_points[path_points.size() - 1]
	var pulse_alpha: float = 0.23 + sin(map_time * 1.8) * 0.06
	draw_circle(base_position + Vector2(7, 9), 83.0, Color(0.01, 0.015, 0.02, 0.4))
	draw_circle(base_position, 78.0, Color(0.08, 0.16, 0.19, 0.68))
	draw_arc(base_position, 85.0, 0.0, TAU, 96, Color(0.56, 0.86, 0.95, 0.34), 4.0, true)
	draw_arc(base_position, 61.0, 0.0, TAU, 80, Color(0.95, 0.78, 0.34, pulse_alpha), 3.0, true)


func _draw_map_frame() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color(0.82, 0.95, 0.94, 0.24), false, 2.0)
	draw_line(Vector2(VIEW_SIZE.x, 0), Vector2(VIEW_SIZE.x, VIEW_SIZE.y), Color(0.5, 0.78, 0.82, 0.45), 2.0)
	var corner_color := Color(0.82, 0.95, 0.94, 0.5)
	draw_line(Vector2(12, 12), Vector2(70, 12), corner_color, 3.0, true)
	draw_line(Vector2(12, 12), Vector2(12, 70), corner_color, 3.0, true)
	draw_line(Vector2(VIEW_SIZE.x - 12, 12), Vector2(VIEW_SIZE.x - 70, 12), corner_color, 3.0, true)
	draw_line(Vector2(VIEW_SIZE.x - 12, 12), Vector2(VIEW_SIZE.x - 12, 70), corner_color, 3.0, true)
	draw_line(Vector2(12, VIEW_SIZE.y - 12), Vector2(70, VIEW_SIZE.y - 12), corner_color, 3.0, true)
	draw_line(Vector2(12, VIEW_SIZE.y - 12), Vector2(12, VIEW_SIZE.y - 70), corner_color, 3.0, true)


func _draw_pine(position: Vector2, scale: float) -> void:
	var trunk_rect := Rect2(position + Vector2(-5.0, 10.0) * scale, Vector2(10.0, 20.0) * scale)
	draw_rect(trunk_rect, Color(0.19, 0.12, 0.08))
	draw_circle(position + Vector2(3.0, 8.0) * scale, 25.0 * scale, Color(0.01, 0.015, 0.01, 0.24))

	var points := PackedVector2Array()
	points.append(position + Vector2(0.0, -34.0) * scale)
	points.append(position + Vector2(-28.0, 14.0) * scale)
	points.append(position + Vector2(28.0, 14.0) * scale)
	draw_colored_polygon(points, Color(0.1, 0.29, 0.18))

	var inner_points := PackedVector2Array()
	inner_points.append(position + Vector2(0.0, -24.0) * scale)
	inner_points.append(position + Vector2(-20.0, 12.0) * scale)
	inner_points.append(position + Vector2(20.0, 12.0) * scale)
	draw_colored_polygon(inner_points, Color(0.16, 0.39, 0.22))


func _draw_rock(position: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	points.append(position + Vector2(-radius * 0.95, radius * 0.15))
	points.append(position + Vector2(-radius * 0.42, -radius * 0.75))
	points.append(position + Vector2(radius * 0.34, -radius * 0.62))
	points.append(position + Vector2(radius, radius * 0.12))
	points.append(position + Vector2(radius * 0.28, radius * 0.76))
	points.append(position + Vector2(-radius * 0.62, radius * 0.6))
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, color.lightened(0.22), 2.0, true)


func _draw_crystal(position: Vector2, scale: float, color: Color) -> void:
	var points := PackedVector2Array()
	points.append(position + Vector2(0.0, -32.0) * scale)
	points.append(position + Vector2(-15.0, -6.0) * scale)
	points.append(position + Vector2(-9.0, 22.0) * scale)
	points.append(position + Vector2(12.0, 24.0) * scale)
	points.append(position + Vector2(18.0, -8.0) * scale)
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, color.lightened(0.36), 2.0, true)
	draw_line(position + Vector2(0.0, -24.0) * scale, position + Vector2(4.0, 18.0) * scale, Color(1.0, 1.0, 1.0, 0.26), 2.0, true)


func _draw_supply_crate(position: Vector2) -> void:
	var rect := Rect2(position, Vector2(104, 48))
	draw_rect(Rect2(rect.position + Vector2(5, 6), rect.size), Color(0.01, 0.015, 0.012, 0.28))
	draw_rect(rect, Color(0.13, 0.19, 0.16))
	draw_rect(rect, Color(0.47, 0.68, 0.58), false, 2.0)
	draw_line(rect.position + Vector2(12, 15), rect.position + Vector2(92, 15), Color(0.78, 0.86, 0.6), 2.0, true)
	draw_line(rect.position + Vector2(12, 32), rect.position + Vector2(92, 32), Color(0.78, 0.86, 0.6), 2.0, true)


func _draw_scenery() -> void:
	if current_map_index == 1:
		_draw_rock(Vector2(120, 180), 38.0, Color(0.19, 0.16, 0.13))
		_draw_rock(Vector2(570, 112), 44.0, Color(0.18, 0.15, 0.13))
		_draw_rock(Vector2(470, 640), 48.0, Color(0.16, 0.12, 0.1))
		_draw_rock(Vector2(210, 686), 26.0, Color(0.21, 0.18, 0.14))
		_draw_supply_crate(Vector2(34, 52))
		draw_line(Vector2(620, 62), Vector2(742, 62), Color(0.78, 0.55, 0.32, 0.45), 3.0, true)
		draw_line(Vector2(620, 84), Vector2(742, 84), Color(0.78, 0.55, 0.32, 0.28), 2.0, true)
	elif current_map_index == 2:
		_draw_crystal(Vector2(126, 610), 1.2, Color(0.42, 0.28, 0.72, 0.72))
		_draw_crystal(Vector2(606, 92), 0.96, Color(0.34, 0.58, 0.86, 0.72))
		_draw_crystal(Vector2(770, 172), 0.72, Color(0.56, 0.34, 0.9, 0.76))
		draw_arc(Vector2(456, 362), 112.0, 0.0, TAU, 96, Color(0.55, 0.38, 0.9, 0.18), 4.0, true)
		draw_arc(Vector2(456, 362), 70.0, 0.0, TAU, 96, Color(0.38, 0.84, 0.95, 0.16), 3.0, true)
		_draw_rock(Vector2(690, 640), 34.0, Color(0.1, 0.11, 0.16))
	else:
		_draw_pine(Vector2(100, 300), 0.9)
		_draw_pine(Vector2(126, 326), 0.62)
		_draw_pine(Vector2(820, 112), 0.88)
		_draw_pine(Vector2(786, 96), 0.54)
		_draw_pine(Vector2(430, 640), 1.1)
		_draw_pine(Vector2(468, 620), 0.66)

	_draw_supply_crate(Vector2(48, 620))


func _draw_hex(center: Vector2, radius: float, fill_color: Color, outline_color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(6):
		var angle: float = PI / 6.0 + float(index) * TAU / 6.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)

	draw_colored_polygon(points, fill_color)
	points.append(points[0])
	draw_polyline(points, outline_color, 2.5, true)
