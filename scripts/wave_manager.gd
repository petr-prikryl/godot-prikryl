class_name WaveManager
extends Node

signal spawn_enemy_requested(enemy_data)
signal wave_started(wave_number, total_waves)
signal wave_cleared(wave_number, total_waves)
signal waiting_for_wave(wave_number, total_waves)
signal all_waves_completed

var base_waves: Array = [
	{"count": 5, "health": 46, "speed": 72.0, "reward": 10, "damage": 8, "spawn_interval": 1.08},
	{"count": 7, "health": 60, "speed": 80.0, "reward": 11, "damage": 9, "spawn_interval": 0.95},
	{"count": 8, "health": 76, "speed": 86.0, "reward": 12, "damage": 10, "spawn_interval": 0.86},
	{"count": 10, "health": 94, "speed": 92.0, "reward": 13, "damage": 12, "spawn_interval": 0.78},
	{"count": 12, "health": 116, "speed": 98.0, "reward": 14, "damage": 14, "spawn_interval": 0.71},
	{"count": 14, "health": 142, "speed": 104.0, "reward": 16, "damage": 16, "spawn_interval": 0.66},
	{"count": 16, "health": 172, "speed": 110.0, "reward": 18, "damage": 18, "spawn_interval": 0.6},
]

var waves: Array = []
var current_wave_index := -1
var spawned_in_wave := 0
var spawn_timer := 0.0
var spawning := false
var waiting_for_start := true
var prep_timer := 0.0
var first_prep_time := 8.0
var between_prep_time := 10.0
var stopped := false
var level_number := 1
var difficulty := 1.0


func _ready() -> void:
	set_process(false)


func configure_level(new_level_number: int, wave_count: int, new_difficulty: float, first_prep: float, between_prep: float) -> void:
	level_number = new_level_number
	difficulty = new_difficulty
	first_prep_time = first_prep
	between_prep_time = between_prep
	waves.clear()

	for index in range(wave_count):
		var template: Dictionary = base_waves[min(index, base_waves.size() - 1)]
		var wave_scale: float = difficulty + float(index) * 0.16
		var wave: Dictionary = {
			"count": int(float(template["count"]) + float(level_number - 1) * 1.7 + float(index) * 0.7),
			"health": int(float(template["health"]) * wave_scale),
			"speed": float(template["speed"]) * (1.0 + float(level_number - 1) * 0.045 + float(index) * 0.012),
			"reward": max(7, int(float(template["reward"]) * (0.95 + float(level_number - 1) * 0.05))),
			"damage": int(float(template["damage"]) * (0.95 + difficulty * 0.18)),
			"spawn_interval": max(0.44, float(template["spawn_interval"]) - float(level_number - 1) * 0.07 - float(index) * 0.025),
		}
		waves.append(wave)


func start_game() -> void:
	current_wave_index = -1
	spawned_in_wave = 0
	spawning = false
	waiting_for_start = true
	prep_timer = first_prep_time
	stopped = false
	set_process(true)
	waiting_for_wave.emit(1, waves.size())


func stop() -> void:
	stopped = true
	spawning = false
	waiting_for_start = false
	set_process(false)


func _process(delta: float) -> void:
	if stopped:
		return

	if waiting_for_start:
		prep_timer -= delta
		if prep_timer <= 0.0:
			_start_wave(current_wave_index + 1)
		return

	if not spawning:
		return

	spawn_timer -= delta
	if spawn_timer <= 0.0 and spawned_in_wave < int(waves[current_wave_index]["count"]):
		_spawn_one()
		spawn_timer = float(waves[current_wave_index]["spawn_interval"])

	if spawned_in_wave >= int(waves[current_wave_index]["count"]):
		spawning = false


func notify_wave_cleared() -> void:
	if stopped or current_wave_index < 0 or waiting_for_start:
		return

	wave_cleared.emit(current_wave_index + 1, waves.size())

	if current_wave_index + 1 >= waves.size():
		all_waves_completed.emit()
	else:
		waiting_for_start = true
		prep_timer = between_prep_time
		waiting_for_wave.emit(current_wave_index + 2, waves.size())


func is_wave_spawning_done() -> bool:
	return current_wave_index >= 0 and not spawning and not waiting_for_start


func is_wave_active() -> bool:
	return current_wave_index >= 0 and not waiting_for_start and not stopped


func get_current_wave_number() -> int:
	if current_wave_index < 0:
		return 0
	return current_wave_index + 1


func get_next_wave_number() -> int:
	return min(current_wave_index + 2, waves.size())


func get_total_waves() -> int:
	return waves.size()


func get_status_text(active_enemy_count: int) -> String:
	if stopped:
		return "Konec hry"
	if waiting_for_start:
		return "Vlna %d za %.1f s" % [get_next_wave_number(), max(prep_timer, 0.0)]
	if spawning:
		return "Vlna probíhá"
	if active_enemy_count > 0:
		return "Dohra vlny"
	return "Vlna vyčištěna"


func _start_wave(index: int) -> void:
	if index >= waves.size():
		all_waves_completed.emit()
		return

	current_wave_index = index
	spawned_in_wave = 0
	spawn_timer = 0.0
	spawning = true
	waiting_for_start = false
	wave_started.emit(current_wave_index + 1, waves.size())


func _spawn_one() -> void:
	var enemy_data: Dictionary = waves[current_wave_index].duplicate()
	enemy_data["wave_number"] = current_wave_index + 1
	enemy_data["enemy_number"] = spawned_in_wave + 1

	var wave_number: int = current_wave_index + 1
	var enemy_number: int = spawned_in_wave + 1
	enemy_data["kind"] = "raider"

	if wave_number >= 4 and enemy_number % 4 == 0:
		enemy_data["kind"] = "brute"
		enemy_data["health"] = int(float(enemy_data["health"]) * (1.75 + float(level_number) * 0.08))
		enemy_data["speed"] = float(enemy_data["speed"]) * 0.68
		enemy_data["reward"] = int(enemy_data["reward"]) + 7
		enemy_data["damage"] = int(enemy_data["damage"]) + 5 + level_number
	elif wave_number >= 2 and enemy_number % 3 == 0:
		enemy_data["kind"] = "scout"
		enemy_data["health"] = int(float(enemy_data["health"]) * 0.68)
		enemy_data["speed"] = float(enemy_data["speed"]) * (1.28 + float(level_number) * 0.03)
		enemy_data["reward"] = int(enemy_data["reward"]) + 2

	spawn_enemy_requested.emit(enemy_data)
	spawned_in_wave += 1
