class_name GameUI
extends CanvasLayer

signal repair_requested
signal upgrade_income_requested
signal tower_type_selected(tower_type)
signal emp_requested
signal restart_requested

var energy_label: Label
var base_label: Label
var wave_label: Label
var enemy_label: Label
var status_label: Label
var message_label: Label
var laser_button: Button
var cannon_button: Button
var repair_button: Button
var upgrade_button: Button
var emp_button: Button
var restart_button: Button
var result_panel: PanelContainer
var result_title: Label
var result_detail: Label
var map_label: Label


func _ready() -> void:
	_build_ui()


func update_stats(
	map_name: String,
	map_number: int,
	map_total: int,
	energy: int,
	income: int,
	income_level: int,
	base_health: int,
	base_max_health: int,
	wave_number: int,
	total_waves: int,
	active_enemies: int,
	status_text: String
) -> void:
	map_label.text = "Mapa %d/%d: %s" % [map_number, map_total, map_name]
	energy_label.text = "Energie: %d" % energy
	base_label.text = "Základna: %d/%d HP" % [base_health, base_max_health]
	wave_label.text = "Vlna: %d/%d" % [wave_number, total_waves]
	enemy_label.text = "Nepřátelé: %d" % active_enemies
	status_label.text = "%s | příjem +%d/s L%d" % [status_text, income, income_level]


func update_command_state(
	can_repair: bool,
	can_upgrade: bool,
	can_emp: bool,
	game_over: bool,
	emp_cooldown: float,
	generator_cost: int
) -> void:
	repair_button.disabled = game_over or not can_repair
	upgrade_button.disabled = game_over or not can_upgrade
	emp_button.disabled = game_over or not can_emp
	restart_button.visible = game_over

	upgrade_button.text = "Generátor (%d)" % generator_cost if generator_cost > 0 else "Generátor MAX"
	emp_button.text = "EMP %.1f s" % emp_cooldown if emp_cooldown > 0.0 else "EMP (150)"


func update_selected_tower(tower_type: String, laser_cost: int, cannon_cost: int) -> void:
	laser_button.text = "Laser (%d)" % laser_cost
	cannon_button.text = "Dělo (%d)" % cannon_cost
	_apply_button_style(laser_button, Color(0.14, 0.42, 0.62), tower_type == "laser")
	_apply_button_style(cannon_button, Color(0.56, 0.35, 0.2), tower_type == "cannon")


func show_message(text: String) -> void:
	message_label.text = text


func show_game_over(won: bool) -> void:
	result_panel.visible = true
	result_title.text = "Vítězství" if won else "Porážka"
	result_detail.text = "Přežili jste všechny vlny nepřátel." if won else "Základna byla zničena."
	restart_button.visible = true


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var side_panel := PanelContainer.new()
	side_panel.name = "CommandPanel"
	side_panel.anchor_left = 1.0
	side_panel.anchor_top = 0.0
	side_panel.anchor_right = 1.0
	side_panel.anchor_bottom = 1.0
	side_panel.offset_left = -280.0
	side_panel.offset_top = 0.0
	side_panel.offset_right = 0.0
	side_panel.offset_bottom = 0.0
	side_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.055, 0.07, 0.078, 0.98), Color(0.45, 0.72, 0.76, 0.86)))
	root.add_child(side_panel)

	var panel_box := VBoxContainer.new()
	panel_box.add_theme_constant_override("separation", 12)
	side_panel.add_child(panel_box)

	var title := Label.new()
	title.text = "OBRANA\nZDROJŮ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.94, 0.98, 0.96))
	panel_box.add_child(title)

	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 6)
	panel_box.add_child(stats_box)

	map_label = _make_stat_label("Mapa 1/1")
	energy_label = _make_stat_label("Energie: 0")
	base_label = _make_stat_label("Základna: 0/0 HP")
	wave_label = _make_stat_label("Vlna: 0/0")
	enemy_label = _make_stat_label("Nepřátelé: 0")
	status_label = _make_stat_label("Příprava")
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	stats_box.add_child(map_label)
	stats_box.add_child(energy_label)
	stats_box.add_child(base_label)
	stats_box.add_child(wave_label)
	stats_box.add_child(enemy_label)
	stats_box.add_child(status_label)

	var tower_title := _make_section_label("Stavba")
	panel_box.add_child(tower_title)

	laser_button = _make_command_button("Laser (100)", "Rychlá věž s dlouhým dosahem.", Color(0.14, 0.42, 0.62))
	laser_button.pressed.connect(func() -> void: tower_type_selected.emit("laser"))
	panel_box.add_child(laser_button)

	cannon_button = _make_command_button("Dělo (155)", "Pomalejší věž s plošným poškozením.", Color(0.56, 0.35, 0.2))
	cannon_button.pressed.connect(func() -> void: tower_type_selected.emit("cannon"))
	panel_box.add_child(cannon_button)

	var economy_title := _make_section_label("Akce")
	panel_box.add_child(economy_title)

	repair_button = _make_command_button("Oprava (75)", "Opraví základnu za energii.", Color(0.18, 0.48, 0.34))
	repair_button.pressed.connect(func() -> void: repair_requested.emit())
	panel_box.add_child(repair_button)

	upgrade_button = _make_command_button("Generátor (75)", "Zvýší příjem během vln.", Color(0.42, 0.37, 0.16))
	upgrade_button.pressed.connect(func() -> void: upgrade_income_requested.emit())
	panel_box.add_child(upgrade_button)

	emp_button = _make_command_button("EMP (150)", "Poškodí a zpomalí všechny nepřátele na mapě.", Color(0.26, 0.3, 0.68))
	emp_button.pressed.connect(func() -> void: emp_requested.emit())
	panel_box.add_child(emp_button)

	var message_title := _make_section_label("Hlášení")
	panel_box.add_child(message_title)

	message_label = Label.new()
	message_label.text = "Postav obranu. Vlny začínají automaticky po odpočtu."
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.custom_minimum_size = Vector2(230, 108)
	message_label.add_theme_color_override("font_color", Color(0.86, 0.91, 0.9))
	message_label.add_theme_font_size_override("font_size", 14)
	message_label.add_theme_stylebox_override("normal", _make_soft_box(Color(0.07, 0.1, 0.11, 0.78), Color(0.25, 0.42, 0.44, 0.75)))
	panel_box.add_child(message_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_box.add_child(spacer)

	restart_button = _make_command_button("Restart", "Restartuje hru.", Color(0.36, 0.4, 0.44))
	restart_button.visible = false
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	panel_box.add_child(restart_button)

	result_panel = PanelContainer.new()
	result_panel.name = "ResultPanel"
	result_panel.visible = false
	result_panel.set_anchors_preset(Control.PRESET_CENTER)
	result_panel.offset_left = -210.0
	result_panel.offset_top = -82.0
	result_panel.offset_right = 70.0
	result_panel.offset_bottom = 82.0
	result_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.11, 0.12, 0.97), Color(0.74, 0.86, 0.88, 0.9)))
	root.add_child(result_panel)

	var result_box := VBoxContainer.new()
	result_box.alignment = BoxContainer.ALIGNMENT_CENTER
	result_box.add_theme_constant_override("separation", 10)
	result_panel.add_child(result_box)

	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 28)
	result_box.add_child(result_title)

	result_detail = Label.new()
	result_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_box.add_child(result_detail)


func _make_stat_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(230, 30)
	label.add_theme_color_override("font_color", Color(0.88, 0.94, 0.94))
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_stylebox_override("normal", _make_soft_box(Color(0.065, 0.09, 0.1, 0.72), Color(0.18, 0.35, 0.37, 0.55)))
	return label


func _make_section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.73, 0.86, 0.84))
	return label


func _make_command_button(text: String, tooltip: String, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(230, 36)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 14)
	_apply_button_style(button, color, false)
	return button


func _make_panel_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	style.shadow_size = 6
	return style


func _make_soft_box(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func _apply_button_style(button: Button, color: Color, selected: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color.lightened(0.18 if selected else 0.0)
	normal.border_color = Color(0.86, 0.95, 0.96, 0.95) if selected else color.lightened(0.35)
	normal.set_border_width_all(2 if selected else 1)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = color.lightened(0.24)

	var disabled: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.17, 0.18, 0.19, 0.75)
	disabled.border_color = Color(0.32, 0.34, 0.35, 0.65)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color(0.95, 0.97, 0.96))
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.58))
