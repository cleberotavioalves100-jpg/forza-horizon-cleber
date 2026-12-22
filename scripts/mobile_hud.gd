extends Control


class SpeedometerGauge extends Control:
	var speed_value: float = 0.0
	var rpm_value: float = 850.0
	var gear_value: String = "1"
	var manual_mode: bool = false
	var use_mph: bool = false

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.47
		draw_circle(center, radius, Color(0.008, 0.018, 0.032, 0.94))
		draw_arc(center, radius - 3.0, 0.0, TAU, 96, Color(0.22, 0.32, 0.42, 0.95), 2.0, true)
		draw_arc(center, radius - 10.0, deg_to_rad(135.0), deg_to_rad(405.0), 96, Color(0.12, 0.20, 0.29, 0.95), 7.0, true)
		var rpm_ratio := clampf(rpm_value / 8000.0, 0.0, 1.0)
		draw_arc(center, radius - 10.0, deg_to_rad(135.0), deg_to_rad(135.0 + 270.0 * rpm_ratio), 72, Color(0.12, 0.78, 1.0, 1.0), 7.0, true)
		for i in range(31):
			var angle := deg_to_rad(135.0 + float(i) * 270.0 / 30.0)
			var outer := center + Vector2(cos(angle), sin(angle)) * (radius - 7.0)
			var inner := center + Vector2(cos(angle), sin(angle)) * (radius - (20.0 if i % 3 == 0 else 14.0))
			draw_line(inner, outer, Color(0.70, 0.84, 0.94, 0.88), 1.7, true)
		var font := ThemeDB.fallback_font
		if font == null:
			return
		var speed_text := str(int(round(speed_value)))
		var speed_width := font.get_string_size(speed_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		draw_string(font, center + Vector2(-speed_width * 0.5, 5.0), speed_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(0.96, 0.99, 1.0))
		var unit := "mph" if use_mph else "km/h"
		var unit_width := font.get_string_size(unit, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, center + Vector2(-unit_width * 0.5, 23.0), unit, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.48, 0.76, 0.89))
		var gear_width := font.get_string_size(gear_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		draw_string(font, center + Vector2(-gear_width * 0.5, 53.0), gear_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(0.30, 0.88, 1.0))
		var rpm_text := "%d RPM" % int(rpm_value)
		var rpm_width := font.get_string_size(rpm_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, center + Vector2(-rpm_width * 0.5, size.y - 18.0), rpm_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.72, 0.82, 0.90))



var car: CharacterBody3D
class MiniMapDisplay extends Control:
	var player_position: Vector3 = Vector3.ZERO
	var cursor_position: Vector2 = Vector2.ZERO
	var show_cursor: bool = false

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.018, 0.045, 0.065, 0.88), true)
		draw_rect(rect, Color(0.20, 0.62, 0.82, 0.95), false, 2.0)
		var center := size * 0.5
		draw_rect(Rect2(Vector2(center.x - 5.0, 5.0), Vector2(10.0, size.y - 10.0)), Color(0.36, 0.42, 0.46, 1.0), true)
		draw_rect(Rect2(Vector2(5.0, center.y - 5.0), Vector2(size.x - 10.0, 10.0)), Color(0.36, 0.42, 0.46, 1.0), true)
		var px := center.x + clampf(player_position.x / 900.0, -0.42, 0.42) * size.x
		var py := center.y + clampf(player_position.z / 900.0, -0.42, 0.42) * size.y
		draw_circle(Vector2(px, py), 5.5, Color(0.20, 0.88, 1.0, 1.0))
		draw_circle(Vector2(px, py), 8.0, Color(0.20, 0.88, 1.0, 0.28))
		if show_cursor:
			var cursor := center + cursor_position
			draw_circle(cursor, 9.0, Color(1.0, 0.82, 0.18, 0.95), false, 2.5)
			draw_line(cursor + Vector2(-15, 0), cursor + Vector2(15, 0), Color(1.0, 0.82, 0.18), 2.0)
			draw_line(cursor + Vector2(0, -15), cursor + Vector2(0, 15), Color(1.0, 0.82, 0.18), 2.0)


var speedometer: SpeedometerGauge
var minimap: MiniMapDisplay
var full_map_panel: PanelContainer
var full_map_display: MiniMapDisplay
var currency_label: Label
var fps_label: Label
var _fps_update_timer: float = 0.0
var transmission_hud_button: Button
var car_label: Label
var menu_panel: PanelContainer
var settings_panel: PanelContainer
var graphics_option: OptionButton
var optimization_option: OptionButton
var world_option: OptionButton
var npc_option: OptionButton
var camera_option: OptionButton
var speed_unit_option: OptionButton
var language_option: OptionButton
var use_mph: bool = false
var _menu_open: bool = false
var garage_panel: PanelContainer
var _garage_open: bool = false
var _saved_car_position: Vector3
var _saved_car_rotation: Vector3
var _saved_camera_position: Vector3
var _garage_original_car: int = 0
var _garage_selected_car: int = 0
var _garage_owned: Array[bool] = []
var _garage_prices: Array[int] = [0,85000,110000,145000,175000,210000,245000,290000,320000,355000,420000,465000,510000,560000,610000,670000,730000,790000,850000,920000,990000,1080000,1180000,1280000,1400000,1530000,1670000,1820000,1980000,2200000]
var _garage_info_label: Label
var _garage_action_button: Button
var _garage_config := ConfigFile.new()
var _map_open: bool = false
var _map_cursor: Vector2 = Vector2.ZERO
var _map_destination_cursor: Vector2 = Vector2.ZERO
var _map_destination_selected: bool = false
var title_panel: Control
var _title_screen: bool = false
var _return_to_title_after_garage: bool = false
var _title_pulse_time: float = 0.0
var _is_mobile_platform: bool = false
var _controls_edit_mode: bool = false
var _dragging_control: Control
var _control_layout_config := ConfigFile.new()
var _control_layout_path: String = "user://mobile_controls.cfg"
var _garage_preview_root: Node3D
var _edit_controls_button: Button
var _on_foot_reticle: Label
var _menu_music_player: AudioStreamPlayer
var _menu_music_playback: AudioStreamGeneratorPlayback
var _menu_music_sample_index: int = 0
const MENU_MUSIC_RATE: float = 22050.0
const MENU_MUSIC_NOTES: Array[float] = [220.0, 277.18, 329.63, 440.0, 392.0, 329.63, 277.18, 246.94]


func _ready() -> void:
	_load_garage_ownership()
	# Escolhe a interface pelo sistema operacional, não pela presença de tela touch.
	_is_mobile_platform = OS.get_name() == "Android" or OS.get_name() == "iOS"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_hud()
	set_process(true)
	Localization.money_changed.connect(_update_money_label)
	_update_money_label()
	_build_menu()
	_build_settings()
	_build_garage()
	_build_title_menu()
	_setup_menu_music()

func set_car(value: CharacterBody3D) -> void:
	car = value
	_update_car_label()
	_update_transmission_hud_button()

	# Title screen stays responsive while gameplay is paused.
func _process(delta: float) -> void:
	_update_menu_music()
	if _on_foot_reticle != null and car != null:
		_on_foot_reticle.visible = bool(car.get("_on_foot")) and int(car.get("camera_view_mode")) == 2
	if _title_screen and title_panel != null:
		_title_pulse_time += delta
		var title_label := title_panel.find_child("HorizonTitle", true, false) as Label
		if title_label != null:
			title_label.scale = Vector2.ONE * (1.0 + sin(_title_pulse_time * 1.5) * 0.012)
	if _garage_open and _garage_preview_root != null:
		_garage_preview_root.rotate_y(delta * 0.42)
	_fps_update_timer += delta
	if _fps_update_timer >= 0.25 and fps_label != null:
		_fps_update_timer = 0.0
		var current_fps := Engine.get_frames_per_second()
		fps_label.text = "FPS: %d" % current_fps
		fps_label.add_theme_color_override("font_color", Color(0.35, 0.92, 0.58) if current_fps >= 50 else (Color(1.0, 0.78, 0.25) if current_fps >= 30 else Color(1.0, 0.38, 0.32)))
	if Input.is_action_just_pressed("toggle_transmission"):
		_toggle_transmission()
	if Input.is_action_just_pressed("toggle_map") and not _menu_open and not _garage_open:
		_toggle_full_map()
	if _map_open:
		# Analógico esquerdo move o cursor do mapa; X/Cross confirma o ponto.
		var map_axis := Vector2.ZERO
		var pads := Input.get_connected_joypads()
		if not pads.is_empty():
			map_axis.x = Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_X)
			map_axis.y = Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_Y)
		if map_axis.length() > 0.16:
			_map_cursor += map_axis.limit_length(1.0) * 260.0 * delta
			_map_cursor.x = clampf(_map_cursor.x, -205.0, 205.0)
			_map_cursor.y = clampf(_map_cursor.y, -145.0, 145.0)
	if Input.is_action_just_pressed("open_garage"):
		if _garage_open:
			_close_garage()
		elif not _menu_open:
			_open_garage()
	if _garage_open and car != null:
		car.rotate_y(delta * 0.42)
		var preview_camera = car.get("camera")
		if preview_camera != null:
			preview_camera.global_position = car.global_position + Vector3(0, 4.0, 9.5)
			preview_camera.look_at(car.global_position + Vector3(0, 0.8, 0), Vector3.UP)
	if car != null and minimap != null:
		minimap.player_position = car.global_position
		minimap.queue_redraw()
		if full_map_display != null:
			full_map_display.player_position = car.global_position
			full_map_display.show_cursor = _map_open
			full_map_display.cursor_position = _map_cursor
			full_map_display.queue_redraw()
	if car != null and speedometer != null:
		speedometer.visible = not bool(car.get("_on_foot"))
		speedometer.speed_value = float(car.get("speed_label_value")) * (0.621371 if use_mph else 1.0)
		speedometer.use_mph = use_mph
		var gear_number := int(car.get("current_gear"))
		if gear_number < 0:
			speedometer.gear_value = "R"
		else:
			speedometer.gear_value = ("M" if bool(car.get("manual_transmission")) else "A") + str(gear_number)
		speedometer.manual_mode = bool(car.get("manual_transmission"))
		speedometer.rpm_value = float(car.get("engine_rpm_value"))
		speedometer.queue_redraw()
	if Input.is_action_just_pressed("ui_cancel"):
		if _garage_open:
			_close_garage()
		elif settings_panel != null and settings_panel.visible:
			settings_panel.visible = false
			menu_panel.visible = true
		else:
			_toggle_menu()


func _setup_menu_music() -> void:
	# Trilha eletrônica original, sintetizada em tempo real para não depender
	# de arquivos grandes nem reproduzir músicas protegidas de outros jogos.
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = MENU_MUSIC_RATE
	generator.buffer_length = 0.6
	_menu_music_player = AudioStreamPlayer.new()
	_menu_music_player.name = "OriginalHorizonMenuMusic"
	_menu_music_player.stream = generator
	_menu_music_player.volume_db = -13.0
	_menu_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_menu_music_player)
	_menu_music_player.play()
	_menu_music_playback = _menu_music_player.get_stream_playback() as AudioStreamGeneratorPlayback


func _update_menu_music() -> void:
	if _menu_music_playback == null:
		return
	var frames_to_fill: int = mini(_menu_music_playback.get_frames_available(), 512)
	if frames_to_fill <= 0:
		return
	var menu_is_active: bool = _title_screen or _menu_open or (settings_panel != null and settings_panel.visible)
	var frames := PackedVector2Array()
	frames.resize(frames_to_fill)
	for i in range(frames_to_fill):
		var sample_value: float = 0.0
		if menu_is_active:
			var song_time: float = float(_menu_music_sample_index) / MENU_MUSIC_RATE
			var note_length: float = 0.34
			var note_index: int = int(floor(song_time / note_length)) % MENU_MUSIC_NOTES.size()
			var note_time: float = fmod(song_time, note_length)
			var frequency: float = MENU_MUSIC_NOTES[note_index]
			var attack: float = clampf(note_time / 0.035, 0.0, 1.0)
			var release: float = clampf((note_length - note_time) / 0.075, 0.0, 1.0)
			var envelope: float = minf(attack, release)
			var lead: float = sin(TAU * frequency * song_time) * 0.105
			var harmonic: float = sin(TAU * frequency * 2.0 * song_time) * 0.025
			var bass: float = sin(TAU * (frequency * 0.5) * song_time) * 0.045
			var pulse: float = 0.82 + 0.18 * sin(TAU * 2.0 * song_time)
			sample_value = (lead + harmonic + bass) * envelope * pulse
		frames[i] = Vector2(sample_value, sample_value)
		_menu_music_sample_index += 1
	_menu_music_playback.push_buffer(frames)

func _build_hud() -> void:
	# Cabeçalho compacto: nome do jogo e moeda, sem ocupar o centro da tela.
	var header := PanelContainer.new()
	header.name = "ForzaHudHeader"
	header.position = Vector2(20, 18)
	header.custom_minimum_size = Vector2(250, 42)
	var header_style := StyleBoxFlat.new()
	header_style.bg_color = Color(0.012, 0.035, 0.055, 0.82)
	header_style.border_color = Color(0.12, 0.48, 0.68, 0.9)
	header_style.set_border_width_all(1)
	header_style.set_corner_radius_all(9)
	header.add_theme_stylebox_override("panel", header_style)
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	header.add_child(header_row)
	var game_title := Label.new()
	game_title.text = "HORIZON  •  CLEBER"
	game_title.add_theme_font_size_override("font_size", 14)
	game_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(game_title)
	currency_label = Label.new()
	currency_label.text = Localization.get_money_text()
	currency_label.add_theme_color_override("font_color", Color(0.35, 0.88, 1.0))
	currency_label.add_theme_font_size_override("font_size", 17)
	header_row.add_child(currency_label)
	add_child(header)

	fps_label = Label.new()
	fps_label.name = "PerformanceFPS"
	fps_label.text = "FPS: --"
	fps_label.position = Vector2(22, 64)
	fps_label.add_theme_font_size_override("font_size", 15)
	fps_label.add_theme_color_override("font_color", Color(0.35, 0.92, 0.58))
	fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	fps_label.add_theme_constant_override("shadow_offset_x", 1)
	fps_label.add_theme_constant_override("shadow_offset_y", 1)
	fps_label.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fps_label)

	minimap = MiniMapDisplay.new()
	minimap.name = "ForzaMiniMap"
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-166, 18)
	minimap.size = Vector2(148, 112)
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap.gui_input.connect(_on_minimap_input)
	add_child(minimap)

	speedometer = SpeedometerGauge.new()
	speedometer.name = "ForzaStyleSpeedometer"
	speedometer.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	speedometer.position = Vector2(12, -360)
	speedometer.size = Vector2(180, 180)
	speedometer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(speedometer)

	var menu_button := Button.new()
	menu_button.name = "MenuCircleButton"
	menu_button.text = "☰"
	menu_button.position = Vector2(20, 96)
	menu_button.size = Vector2(48, 48)
	_style_circle_button(menu_button)
	menu_button.tooltip_text = "Menu (Start)"
	menu_button.pressed.connect(_toggle_menu)
	add_child(menu_button)
	if _is_mobile_platform:
		_register_movable_control(menu_button, "menu")

	var garage_button := Button.new()
	garage_button.name = "GarageCircleButton"
	garage_button.text = "▦"
	garage_button.position = Vector2(76, 96)
	garage_button.size = Vector2(48, 48)
	_style_circle_button(garage_button)
	garage_button.tooltip_text = "Garagem"
	garage_button.pressed.connect(_open_garage)
	add_child(garage_button)
	if _is_mobile_platform:
		_register_movable_control(garage_button, "garage")

	var respawn_button := Button.new()
	respawn_button.text = "REPOSICIONAR"
	respawn_button.position = Vector2(132, 96)
	respawn_button.size = Vector2(126, 48)
	_style_circle_button(respawn_button)
	respawn_button.add_theme_font_size_override("font_size", 12)
	respawn_button.pressed.connect(_respawn_car)
	add_child(respawn_button)
	respawn_button.visible = _is_mobile_platform
	if _is_mobile_platform:
		_register_movable_control(respawn_button, "respawn")

	transmission_hud_button = Button.new()
	transmission_hud_button.name = "TransmissionHudButton"
	transmission_hud_button.position = Vector2(266, 96)
	transmission_hud_button.size = Vector2(48, 48)
	_style_circle_button(transmission_hud_button)
	transmission_hud_button.tooltip_text = "Câmbio automático/manual"
	transmission_hud_button.pressed.connect(_toggle_transmission)
	add_child(transmission_hud_button)
	_update_transmission_hud_button()
	transmission_hud_button.visible = _is_mobile_platform
	if _is_mobile_platform:
		_register_movable_control(transmission_hud_button, "transmission")

	if _is_mobile_platform:
		# Direção e entrar/sair no lado esquerdo; pedais e câmbio à direita.
		var steer_left_button := _add_hold_button("◀", "steer_left", Vector2(16, -92), Vector2(72, 72), true)
		var steer_right_button := _add_hold_button("▶", "steer_right", Vector2(98, -92), Vector2(72, 72), true)
		var brake_button := _add_hold_button("FREIO", "brake", Vector2(-146, -88), Vector2(68, 64), false)
		var accelerate_button := _add_hold_button("ACEL.", "accelerate", Vector2(-72, -88), Vector2(68, 64), false)
		var enter_exit_button := _add_hold_button("ENTRAR / SAIR", "enter_exit_vehicle", Vector2(16, -166), Vector2(146, 56), true)
		enter_exit_button.add_theme_font_size_override("font_size", 16)
		for item in [[steer_left_button, "steer_left"], [steer_right_button, "steer_right"], [brake_button, "brake"], [accelerate_button, "accelerate"], [enter_exit_button, "enter_exit"]]:
			_register_movable_control(item[0], item[1])
		var camera_reset_button := Button.new()
		camera_reset_button.name = "ResetCameraButton"
		camera_reset_button.text = "CAM"
		camera_reset_button.position = Vector2(-68, -154)
		camera_reset_button.size = Vector2(64, 52)
		camera_reset_button.anchor_left = 1.0
		camera_reset_button.anchor_right = 1.0
		camera_reset_button.anchor_top = 1.0
		camera_reset_button.anchor_bottom = 1.0
		_style_circle_button(camera_reset_button)
		camera_reset_button.add_theme_font_size_override("font_size", 13)
		camera_reset_button.tooltip_text = "Alternar câmera: normal, superior e primeira pessoa"
		camera_reset_button.pressed.connect(_toggle_camera_view)
		add_child(camera_reset_button)
		_register_movable_control(camera_reset_button, "camera_reset")
		var camera_view_button := Button.new()
		camera_view_button.name = "CameraViewButton"
		camera_view_button.text = "VISÃO"
		camera_view_button.position = Vector2(-68, -214)
		camera_view_button.size = Vector2(64, 48)
		camera_view_button.anchor_left = 1.0
		camera_view_button.anchor_right = 1.0
		camera_view_button.anchor_top = 1.0
		camera_view_button.anchor_bottom = 1.0
		_style_circle_button(camera_view_button)
		camera_view_button.add_theme_font_size_override("font_size", 11)
		camera_view_button.tooltip_text = "Alternar câmera externa / interna"
		camera_view_button.pressed.connect(_toggle_camera_view)
		add_child(camera_view_button)
		camera_view_button.visible = false
		var camera_lock_button := Button.new()
		camera_lock_button.name = "CameraLockButton"
		camera_lock_button.text = "SEGUIR CAM"
		camera_lock_button.position = Vector2(-146, -214)
		camera_lock_button.size = Vector2(140, 48)
		camera_lock_button.anchor_left = 1.0
		camera_lock_button.anchor_right = 1.0
		camera_lock_button.anchor_top = 1.0
		camera_lock_button.anchor_bottom = 1.0
		_style_circle_button(camera_lock_button)
		camera_lock_button.add_theme_font_size_override("font_size", 11)
		camera_lock_button.tooltip_text = "Seguir a traseira do carro suavemente nas curvas e na ré"
		camera_lock_button.pressed.connect(_toggle_camera_lock.bind(camera_lock_button))
		add_child(camera_lock_button)
		_register_movable_control(camera_lock_button, "camera_lock")
		_on_foot_reticle = Label.new()
		_on_foot_reticle.name = "OnFootFirstPersonReticle"
		_on_foot_reticle.text = "⌄"
		_on_foot_reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_on_foot_reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_on_foot_reticle.anchor_left = 0.5
		_on_foot_reticle.anchor_right = 0.5
		_on_foot_reticle.anchor_top = 0.5
		_on_foot_reticle.anchor_bottom = 0.5
		_on_foot_reticle.offset_left = -8
		_on_foot_reticle.offset_right = 8
		_on_foot_reticle.offset_top = -9
		_on_foot_reticle.offset_bottom = 9
		_on_foot_reticle.add_theme_font_size_override("font_size", 12)
		_on_foot_reticle.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 0.82))
		_on_foot_reticle.visible = false
		add_child(_on_foot_reticle)
		var gear_down_button := _add_hold_button("− MARCHA", "shift_down", Vector2(-146, -270), Vector2(96, 50), false)
		var gear_up_button := _add_hold_button("+ MARCHA", "shift_up", Vector2(-42, -270), Vector2(96, 50), false)
		_register_movable_control(gear_down_button, "gear_down")
		_register_movable_control(gear_up_button, "gear_up")
		var edit_controls_button := Button.new()
		edit_controls_button.name = "EditControlsButton"
		edit_controls_button.text = "MAPEAR / MOVER"
		edit_controls_button.anchor_left = 1.0
		edit_controls_button.anchor_right = 1.0
		edit_controls_button.position = Vector2(-160, 70)
		edit_controls_button.size = Vector2(144, 40)
		_style_circle_button(edit_controls_button)
		edit_controls_button.add_theme_font_size_override("font_size", 11)
		edit_controls_button.pressed.connect(_toggle_controls_edit_mode.bind(edit_controls_button))
		add_child(edit_controls_button)
		_edit_controls_button = edit_controls_button

func _on_minimap_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_toggle_full_map()

func _on_full_map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and full_map_display != null:
		_map_cursor = (event.position - full_map_display.size * 0.5).clamp(Vector2(-205.0, -145.0), Vector2(205.0, 145.0))
		full_map_display.cursor_position = _map_cursor
		full_map_display.queue_redraw()
		get_viewport().set_input_as_handled()

func _toggle_full_map() -> void:
	if full_map_panel == null:
		full_map_panel = PanelContainer.new()
		full_map_panel.name = "FullMapPanel"
		full_map_panel.set_anchors_preset(Control.PRESET_CENTER)
		full_map_panel.position = Vector2(-260, -220)
		full_map_panel.size = Vector2(520, 440)
		full_map_panel.visible = false
		var layout := VBoxContainer.new()
		full_map_panel.add_child(layout)
		var heading := Label.new()
		heading.name = "MapHeading"
		heading.text = "MAPA — ANALÓGICO MOVE / X CONFIRMA / ↓ FECHA"
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		layout.add_child(heading)
		full_map_display = MiniMapDisplay.new()
		full_map_display.name = "FullMapView"
		full_map_display.custom_minimum_size = Vector2(500, 360)
		full_map_display.size_flags_vertical = Control.SIZE_EXPAND_FILL
		full_map_display.gui_input.connect(_on_full_map_input)
		layout.add_child(full_map_display)
		var close_button := Button.new()
		close_button.text = "FECHAR  (M)"
		close_button.pressed.connect(_toggle_full_map)
		layout.add_child(close_button)
		add_child(full_map_panel)
	full_map_panel.visible = not full_map_panel.visible
	_map_open = full_map_panel.visible
	if _map_open:
		_map_cursor = Vector2.ZERO
	get_tree().paused = _map_open

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and speedometer != null:
		var short_side := minf(size.x, size.y)
		var gauge_size := clampf(short_side * 0.25, 142.0, 180.0)
		speedometer.size = Vector2(gauge_size, gauge_size)
		# O velocímetro fica acima do conjunto de direção no canto inferior esquerdo.
		speedometer.position = Vector2(12.0, -gauge_size - 158.0)
		if minimap != null:
			var map_width := clampf(size.x * 0.19, 112.0, 148.0)
			minimap.size = Vector2(map_width, map_width * 0.76)
			minimap.position = Vector2(-map_width - 16.0, 18.0)


func _build_title_menu() -> void:
	title_panel = Control.new()
	title_panel.name = "AnimatedTitleMenu"
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.025, 0.045, 0.91)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_panel.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_panel.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(330, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.055, 0.085, 0.96)
	style.border_color = Color(0.08, 0.62, 0.88, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var eyebrow := Label.new()
	eyebrow.text = "BEM-VINDO AO FESTIVAL"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", Color(0.35, 0.78, 0.95))
	layout.add_child(eyebrow)
	var heading := Label.new()
	heading.name = "HorizonTitle"
	heading.text = "FORZA HORIZON\nCLEBER"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	layout.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "ESCOLHA SEU PRÓXIMO DESTINO"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.add_theme_color_override("font_color", Color(0.55, 0.72, 0.82))
	layout.add_child(subtitle)
	var play := _make_title_button("JOGAR", _start_from_title)
	layout.add_child(play)
	layout.add_child(_make_title_button("CARROS  •  VER MODELOS", _view_cars_from_title))
	layout.add_child(_make_title_button("COMPRAR CARROS", _buy_cars_from_title))
	layout.add_child(_make_title_button("CONFIGURAÇÕES", _open_title_settings))
	layout.add_child(_make_title_button("SAIR DO JOGO", _quit_game))
	var hint := Label.new()
	hint.text = "TOQUE / MOUSE  •  DIRECIONAL + X"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.48, 0.66, 0.75))
	layout.add_child(hint)
	add_child(title_panel)
	title_panel.visible = true
	_title_screen = true
	_menu_open = true
	get_tree().paused = true
	_focus_first_control.call_deferred(title_panel)

func _make_title_button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = "   " + caption
	button.custom_minimum_size = Vector2(270, 46)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.91, 0.95, 0.98))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 1.0))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.045, 0.055, 0.97)
	normal.border_color = Color(0.18, 0.21, 0.24, 0.95)
	normal.border_width_left = 4
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.border_color = Color(0.95, 0.39, 0.10, 0.95)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 8
	normal.content_margin_right = 12
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.15, 0.075, 0.035, 1.0)
	hover.border_color = Color(1.0, 0.48, 0.13, 1.0)
	hover.shadow_color = Color(0.95, 0.28, 0.04, 0.18)
	hover.shadow_size = 5
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.25, 0.10, 0.035, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)
	button.pressed.connect(callback)
	return button

func _start_from_title() -> void:
	_title_screen = false
	_menu_open = false
	title_panel.visible = false
	get_tree().paused = false

func _view_cars_from_title() -> void:
	_return_to_title_after_garage = true
	_open_garage()

func _buy_cars_from_title() -> void:
	_return_to_title_after_garage = true
	_open_garage()

func _open_title_settings() -> void:
	_title_screen = true
	title_panel.visible = false
	settings_panel.visible = true
	_focus_first_control.call_deferred(settings_panel)

func _build_menu() -> void:
	menu_panel = PanelContainer.new()
	menu_panel.position = Vector2(20, 146)
	menu_panel.custom_minimum_size = Vector2(250, 0)
	menu_panel.visible = false
	add_child(menu_panel)
	var layout := VBoxContainer.new()
	menu_panel.add_child(layout)
	var title := Label.new()
	title.text = Localization.get_text("paused")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	layout.add_child(title)
	_add_menu_button(layout, Localization.get_text("resume"), _resume_game)
	_add_menu_button(layout, Localization.get_text("settings"), _open_settings)
	_add_menu_button(layout, "REINICIAR TODAS AS MISSÕES", _reset_all_missions)
	_add_menu_button(layout, Localization.get_text("quit"), _quit_game)

func _build_settings() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.position = Vector2(285, 146)
	settings_panel.custom_minimum_size = Vector2(300, 0)
	settings_panel.visible = false
	add_child(settings_panel)
	var layout := VBoxContainer.new()
	settings_panel.add_child(layout)
	var title := Label.new()
	title.text = Localization.get_text("settings")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	layout.add_child(title)

	if _is_mobile_platform:
		var map_controls_button := Button.new()
		map_controls_button.text = "MAPEAR BOTÕES DA TELA"
		map_controls_button.custom_minimum_size = Vector2(220, 42)
		map_controls_button.focus_mode = Control.FOCUS_ALL
		map_controls_button.pressed.connect(_start_controls_mapping)
		layout.add_child(map_controls_button)

	language_option = OptionButton.new()
	language_option.focus_mode = Control.FOCUS_ALL
	language_option.add_item("Português (Brasil)", 0)
	language_option.add_item("English", 1)
	language_option.select(1 if Localization.language == "en" else 0)
	layout.add_child(_make_label("Idioma / Language"))
	layout.add_child(language_option)

	layout.add_child(_make_label("Qualidade gráfica"))
	graphics_option = OptionButton.new()
	graphics_option.focus_mode = Control.FOCUS_ALL
	graphics_option.add_item("Baixa", 0)
	graphics_option.add_item("Normal", 1)
	graphics_option.add_item("Alta", 2)
	graphics_option.select(0)
	layout.add_child(graphics_option)

	layout.add_child(_make_label("Modo de otimização"))
	optimization_option = OptionButton.new()
	optimization_option.focus_mode = Control.FOCUS_ALL
	optimization_option.add_item("Baixa (mais detalhes)", 0)
	optimization_option.add_item("Alta (equilibrado)", 1)
	optimization_option.add_item("Extrema (máximo desempenho)", 2)
	optimization_option.select(2)
	layout.add_child(optimization_option)

	var effects_note := _make_label("Sombras e efeitos visuais acompanham a qualidade gráfica.")
	effects_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(effects_note)

	layout.add_child(_make_label("Tamanho do mundo"))
	world_option = OptionButton.new()
	world_option.focus_mode = Control.FOCUS_ALL
	world_option.add_item("Pequeno", 0)
	world_option.add_item("Médio", 1)
	world_option.add_item("Grande", 2)
	world_option.select(0)
	layout.add_child(world_option)

	layout.add_child(_make_label("NPCs andando"))
	npc_option = OptionButton.new()
	npc_option.focus_mode = Control.FOCUS_ALL
	npc_option.add_item("Nenhum", 0)
	npc_option.add_item("5 NPCs", 5)
	npc_option.add_item("10 NPCs", 10)
	npc_option.select(0)
	layout.add_child(npc_option)

	layout.add_child(_make_label("Distância da câmera"))
	camera_option = OptionButton.new()
	camera_option.focus_mode = Control.FOCUS_ALL
	camera_option.add_item("Próxima", 0)
	camera_option.add_item("Média", 1)
	camera_option.add_item("Distante", 2)
	camera_option.select(1)
	layout.add_child(camera_option)

	layout.add_child(_make_label("Unidade de velocidade"))
	speed_unit_option = OptionButton.new()
	speed_unit_option.focus_mode = Control.FOCUS_ALL
	speed_unit_option.add_item("Quilômetros por hora (km/h)", 0)
	speed_unit_option.add_item("Milhas por hora (mph)", 1)
	speed_unit_option.select(0)
	layout.add_child(speed_unit_option)

	var apply_button := Button.new()
	apply_button.text = "APLICAR"
	apply_button.focus_mode = Control.FOCUS_ALL
	apply_button.pressed.connect(_apply_settings)
	layout.add_child(apply_button)
	var back_button := Button.new()
	back_button.text = "VOLTAR AO MENU"
	back_button.focus_mode = Control.FOCUS_ALL
	back_button.pressed.connect(_back_to_menu)
	layout.add_child(back_button)

func _build_garage() -> void:
	garage_panel = PanelContainer.new()
	garage_panel.anchor_left = 0.5
	garage_panel.anchor_right = 0.5
	garage_panel.anchor_top = 0.5
	garage_panel.anchor_bottom = 0.5
	garage_panel.offset_left = -minf(size.x * 0.47, 430.0)
	garage_panel.offset_right = minf(size.x * 0.47, 430.0)
	garage_panel.offset_top = -minf(size.y * 0.43, 300.0) + 24.0
	garage_panel.offset_bottom = minf(size.y * 0.43, 300.0) + 24.0
	garage_panel.visible = false
	add_child(garage_panel)
	var layout := VBoxContainer.new()
	garage_panel.add_child(layout)
	var header_row := HBoxContainer.new()
	header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(header_row)
	var heading := Label.new()
	heading.text = "GARAGEM 3D  •  ESCOLHA SEU CARRO"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size", 17)
	header_row.add_child(heading)
	var top_close_button := Button.new()
	top_close_button.name = "GarageCloseTop"
	top_close_button.text = "✕ FECHAR"
	top_close_button.custom_minimum_size = Vector2(104, 42)
	top_close_button.focus_mode = Control.FOCUS_ALL
	top_close_button.pressed.connect(_close_garage)
	header_row.add_child(top_close_button)
	var hint := Label.new()
	hint.text = "Cartões de carros • selecione para ver o modelo 3D"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(hint)
	var preview_container := SubViewportContainer.new()
	preview_container.name = "Garage3DPreview"
	preview_container.custom_minimum_size = Vector2(0, 176)
	preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_container.stretch = true
	var preview_viewport := SubViewport.new()
	preview_viewport.size = Vector2i(720, 300)
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_container.add_child(preview_viewport)
	var preview_world := Node3D.new()
	preview_viewport.add_child(preview_world)
	var preview_camera := Camera3D.new()
	preview_camera.position = Vector3(0, 2.7, 6.8)
	preview_camera.look_at(Vector3(0, 0.7, 0), Vector3.UP)
	preview_camera.current = true
	preview_world.add_child(preview_camera)
	var preview_light := DirectionalLight3D.new()
	preview_light.rotation_degrees = Vector3(-35, -25, 0)
	preview_light.light_energy = 1.5
	preview_world.add_child(preview_light)
	var preview_fill := DirectionalLight3D.new()
	preview_fill.rotation_degrees = Vector3(-15, 145, 0)
	preview_fill.light_energy = 0.7
	preview_world.add_child(preview_fill)
	_garage_preview_root = Node3D.new()
	_garage_preview_root.name = "GaragePreviewCar"
	preview_world.add_child(_garage_preview_root)
	layout.add_child(preview_container)
	_garage_info_label = Label.new()
	_garage_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_garage_info_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 230)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var car_names: Array[String] = ["Subaru Impreza WRX STI 2005", "Jeep Trailcat 2016", "Mazda MX-5 Miata 2016", "Mitsubishi Lancer Evolution IX 2006", "Ford F-150 Raptor 2017", "BMW M3 2008", "Jeep Wrangler Rubicon 2012", "Audi R8 V10 plus 2016", "Ford Ranger Raptor 2019", "Nissan 370Z 2010", "Toyota Supra RZ 1998", "Dodge Charger SRT Hellcat 2015", "Nissan Skyline GT-R V-Spec II 2002", "Lamborghini Huracán LP 610-4 2014", "Ferrari 488 GTB 2015", "Mercedes-AMG G 63 2017", "Land Rover Defender 90 1997", "McLaren 720S 2018", "Ford Bronco 2021", "Chevrolet Colorado ZR2 2017", "Toyota Land Cruiser 2016", "RAM 2500 Power Wagon 2014", "Porsche 911 GT3 RS 2019", "Bugatti Chiron 2018", "Chevrolet Camaro ZL1 2017", "Koenigsegg Agera RS 2017", "Pagani Huayra BC 2016", "McLaren P1 2013", "Aston Martin Vulcan 2016", "Ferrari LaFerrari 2013"]
	for i in range(30):
		var pick := Button.new()
		pick.name = "GarageCar_%d" % i
		pick.text = "%02d\n%s\n%s" % [i + 1, car_names[i], "ADQUIRIDO" if _garage_owned[i] else "US$ %d" % _garage_prices[i]]
		pick.custom_minimum_size = Vector2(112, 142)
		pick.focus_mode = Control.FOCUS_ALL
		pick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.91, 0.94, 0.97, 0.96)
		card_style.border_color = Color(0.20, 0.27, 0.35, 1.0)
		card_style.set_border_width_all(2)
		card_style.set_corner_radius_all(8)
		pick.add_theme_stylebox_override("normal", card_style)
		pick.add_theme_color_override("font_color", Color(0.06, 0.09, 0.14))
		pick.pressed.connect(_preview_garage_car.bind(i))
		grid.add_child(pick)
	_garage_action_button = Button.new()
	_garage_action_button.text = "COMPRAR"
	_garage_action_button.custom_minimum_size = Vector2(0, 46)
	_garage_action_button.focus_mode = Control.FOCUS_ALL
	_garage_action_button.pressed.connect(_buy_or_select_garage_car)
	layout.add_child(_garage_action_button)
	var transmission_button := Button.new()
	transmission_button.name = "TransmissionMode"
	transmission_button.text = "CÂMBIO: AUTOMÁTICO"
	transmission_button.pressed.connect(_toggle_transmission)
	layout.add_child(transmission_button)
	var close_button := Button.new()
	close_button.text = "VOLTAR A DIRIGIR"
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.custom_minimum_size = Vector2(0, 42)
	close_button.pressed.connect(_close_garage)
	layout.add_child(close_button)

func _load_garage_ownership() -> void:
	_garage_owned.clear()
	for i in range(30):
		_garage_owned.append(i == 0)
	if _garage_config.load("user://garage.cfg") == OK:
		for i in range(30):
			_garage_owned[i] = bool(_garage_config.get_value("garage", "car_%d" % i, i == 0))

func _save_garage_ownership() -> void:
	for i in range(30):
		_garage_config.set_value("garage", "car_%d" % i, _garage_owned[i])
	_garage_config.save("user://garage.cfg")

func _refresh_garage_preview() -> void:
	if _garage_preview_root == null or car == null:
		return
	for child in _garage_preview_root.get_children():
		child.queue_free()
	var source_visuals := car.get("_visual_root") as Node3D
	if source_visuals == null:
		return
	var preview_model := source_visuals.duplicate() as Node3D
	if preview_model == null:
		return
	preview_model.position = Vector3.ZERO
	preview_model.rotation = Vector3.ZERO
	_garage_preview_root.add_child(preview_model)

func _preview_garage_car(style_index: int) -> void:
	_garage_selected_car = clampi(style_index, 0, 29)
	if car != null and car.has_method("set_car_style"):
		car.call("set_car_style", _garage_selected_car)
	_refresh_garage_preview()
	var car_names: Array[String] = ["Subaru Impreza WRX STI 2005", "Jeep Trailcat 2016", "Mazda MX-5 Miata 2016", "Mitsubishi Lancer Evolution IX 2006", "Ford F-150 Raptor 2017", "BMW M3 2008", "Jeep Wrangler Rubicon 2012", "Audi R8 V10 plus 2016", "Ford Ranger Raptor 2019", "Nissan 370Z 2010", "Toyota Supra RZ 1998", "Dodge Charger SRT Hellcat 2015", "Nissan Skyline GT-R V-Spec II 2002", "Lamborghini Huracán LP 610-4 2014", "Ferrari 488 GTB 2015", "Mercedes-AMG G 63 2017", "Land Rover Defender 90 1997", "McLaren 720S 2018", "Ford Bronco 2021", "Chevrolet Colorado ZR2 2017", "Toyota Land Cruiser 2016", "RAM 2500 Power Wagon 2014", "Porsche 911 GT3 RS 2019", "Bugatti Chiron 2018", "Chevrolet Camaro ZL1 2017", "Koenigsegg Agera RS 2017", "Pagani Huayra BC 2016", "McLaren P1 2013", "Aston Martin Vulcan 2016", "Ferrari LaFerrari 2013"]
	var owned := _garage_owned[_garage_selected_car]
	var horsepower: Array[int] = [300,500,155,286,450,414,285,610,210,332,320,707,280,602,660,563,182,710,310,308,381,410,520,1479,650,1160,745,903,820,950]
	var zero_to_100: Array[float] = [5.0,4.5,7.3,5.7,5.5,4.8,8.0,3.2,7.0,5.2,4.6,3.7,4.9,3.2,3.0,5.4,10.0,2.9,6.0,5.8,6.7,6.5,3.2,2.4,3.7,2.8,3.0,2.8,2.9,2.6]
	var zero_to_60: Array[float] = []
	for seconds in zero_to_100:
		zero_to_60.append(snappedf(seconds * 0.94, 0.1))
	var max_speed_values: Array[int] = [255,180,190,250,170,250,160,330,190,250,285,320,300,325,330,220,160,340,200,210,210,180,310,420,320,440,380,350,360,350]
	_garage_info_label.text = "%s\n%d cv  •  0–100 km/h: %.1f s  •  0–60 mph: %.1f s\nVelocidade máxima estimada: %d km/h\n%s" % [car_names[_garage_selected_car], horsepower[_garage_selected_car], zero_to_100[_garage_selected_car], zero_to_60[_garage_selected_car], max_speed_values[_garage_selected_car], "JÁ É SEU" if owned else "PREÇO: US$ %d" % _garage_prices[_garage_selected_car]]
	_garage_action_button.text = "USAR ESTE CARRO" if owned else "COMPRAR POR US$ %d" % _garage_prices[_garage_selected_car]
	for i in range(30):
		var card := garage_panel.find_child("GarageCar_%d" % i, true, false) as Button
		if card != null:
			card.modulate = Color(0.68, 0.88, 1.0) if i == _garage_selected_car else Color.WHITE

func _open_garage() -> void:
	if car == null or _garage_open:
		return
	_saved_car_position = car.global_position
	_saved_car_rotation = car.global_rotation
	_garage_original_car = int(car.get("selected_car"))
	_garage_selected_car = _garage_original_car
	var preview_camera = car.get("camera")
	if preview_camera != null:
		_saved_camera_position = preview_camera.global_position
	var transmission_button := garage_panel.find_child("TransmissionMode", true, false) as Button
	if transmission_button != null:
		transmission_button.text = "CÂMBIO: MANUAL" if bool(car.get("manual_transmission")) else "CÂMBIO: AUTOMÁTICO"
	car.set("speed", 0.0)
	car.global_position = Vector3(0, 1.1, 30)
	car.global_rotation = Vector3.ZERO
	garage_panel.visible = true
	if title_panel != null:
		title_panel.visible = false
	_preview_garage_car(_garage_selected_car)
	_focus_first_control.call_deferred(garage_panel)
	_menu_open = true
	_garage_open = true
	get_tree().paused = true
	_update_car_label()

func _buy_or_select_garage_car() -> void:
	if _garage_selected_car < 0 or _garage_selected_car >= _garage_owned.size():
		return
	if not _garage_owned[_garage_selected_car]:
		var price := _garage_prices[_garage_selected_car]
		if not Localization.spend_money(price):
			_garage_info_label.text = "DINHEIRO INSUFICIENTE — complete missões para ganhar mais."
			return
		_garage_owned[_garage_selected_car] = true
		_save_garage_ownership()
	_preview_garage_car(_garage_selected_car)

func _select_garage_car(style_index: int) -> void:
	_select_car(style_index)

func _close_garage() -> void:
	if not _garage_open:
		return
	if car != null:
		if not _garage_owned[_garage_selected_car] and car.has_method("set_car_style"):
			car.call("set_car_style", _garage_original_car)
		car.global_position = _saved_car_position
		car.global_rotation = _saved_car_rotation
		var preview_camera = car.get("camera")
		if preview_camera != null:
			preview_camera.global_position = _saved_camera_position
	garage_panel.visible = false
	_garage_open = false
	_menu_open = false
	if _return_to_title_after_garage:
		_return_to_title_after_garage = false
		_title_screen = true
		_menu_open = true
		title_panel.visible = true
		get_tree().paused = true
		_focus_first_control.call_deferred(title_panel)
	else:
		get_tree().paused = false
	_update_car_label()

func _make_label(caption: String) -> Label:
	var label := Label.new()
	label.text = caption
	return label

func _input(event: InputEvent) -> void:
	if _map_open and event is InputEventJoypadButton and event.pressed:
		var map_button := (event as InputEventJoypadButton).button_index
		if map_button == 0:
			_map_destination_cursor = _map_cursor
			_map_destination_selected = true
			if full_map_panel != null:
				var map_heading := full_map_panel.find_child("MapHeading", true, false) as Label
				if map_heading != null:
					map_heading.text = "DESTINO SELECIONADO"
			_toggle_full_map()
			get_viewport().set_input_as_handled()
		return
	# Navegação explícita do DualShock: D-pad move o foco e X confirma.
	if not (_menu_open or _garage_open):
		return
	if not (event is InputEventJoypadButton) or not event.pressed:
		return
	var button_index: int = (event as InputEventJoypadButton).button_index
	if button_index == 11:
		_move_ui_focus(-1)
		get_viewport().set_input_as_handled()
	elif button_index == 12:
		_move_ui_focus(1)
		get_viewport().set_input_as_handled()
	elif button_index == 13 or button_index == 14:
		_adjust_focused_option(-1 if button_index == 13 else 1)
		get_viewport().set_input_as_handled()
	elif button_index == 0:
		_activate_focused_control()
		get_viewport().set_input_as_handled()


func _get_active_ui_controls() -> Array[Control]:
	if _title_screen and title_panel != null and title_panel.visible:
		return _get_controls_in(title_panel)
	var root: Control = garage_panel if _garage_open else (settings_panel if settings_panel.visible else menu_panel)
	return _get_controls_in(root)


func _get_controls_in(root: Control) -> Array[Control]:
	var controls: Array[Control] = []
	if root == null:
		return controls
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE:
			controls.append(control)
	return controls

func _focus_first_control(root: Control) -> void:
	if root == null:
		return
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE:
			control.grab_focus()
			return

func _move_ui_focus(direction: int) -> void:
	var controls := _get_active_ui_controls()
	if controls.is_empty():
		return
	var current := get_viewport().gui_get_focus_owner()
	var current_index := controls.find(current)
	var next_index := 0 if current_index < 0 else posmod(current_index + direction, controls.size())
	controls[next_index].grab_focus()

func _adjust_focused_option(direction: int) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused is OptionButton:
		var option := focused as OptionButton
		if option.item_count > 0:
			option.select(clampi(option.selected + direction, 0, option.item_count - 1))

func _activate_focused_control() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused is OptionButton:
		(focused as OptionButton).show_popup()
	elif focused is Button:
		(focused as Button).emit_signal("pressed")

func _add_menu_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(220, 42)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(callback)
	parent.add_child(button)


func _toggle_menu() -> void:
	if _title_screen:
		return
	_menu_open = not _menu_open
	menu_panel.visible = _menu_open
	settings_panel.visible = false
	get_tree().paused = _menu_open
	if _menu_open:
		_focus_first_control.call_deferred(menu_panel)

func _resume_game() -> void:
	_menu_open = false
	menu_panel.visible = false
	settings_panel.visible = false
	get_tree().paused = false

func _open_settings() -> void:
	menu_panel.visible = false
	settings_panel.visible = true
	_focus_first_control.call_deferred(settings_panel)

func _back_to_menu() -> void:
	settings_panel.visible = false
	if _title_screen:
		title_panel.visible = true
		_focus_first_control.call_deferred(title_panel)
	else:
		menu_panel.visible = true
		_focus_first_control.call_deferred(menu_panel)

func _apply_settings() -> void:
	use_mph = speed_unit_option.get_selected_id() == 1
	Localization.set_language("en" if language_option.get_selected_id() == 1 else "pt_BR")
	var main_scene := get_tree().current_scene
	if main_scene != null and main_scene.has_method("apply_settings"):
		main_scene.call("apply_settings", graphics_option.get_selected_id(), world_option.get_selected_id(), npc_option.get_selected_id(), camera_option.get_selected_id(), optimization_option.get_selected_id())
	_back_to_menu()

func _reset_all_missions() -> void:
	# Reinicia o progresso da carreira, mas preserva idioma e demais configurações.
	var mission_manager := get_tree().current_scene.get_node_or_null("MissionManager")
	if mission_manager != null and mission_manager.has_method("reset_missions"):
		mission_manager.call("reset_missions")
	Localization.reset_progress_money()
	_garage_owned.resize(30)
	for i in range(30):
		_garage_owned[i] = (i == 0)
	_save_garage_ownership()
	_garage_selected_car = 0
	_garage_original_car = 0
	if car != null and car.has_method("set_car_style"):
		car.call("set_car_style", 0)
	_update_money_label()
	_resume_game()

func _quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()

func _select_car(style_index: int) -> void:
	if car != null and car.has_method("set_car_style"):
		car.call("set_car_style", style_index)
		_update_car_label()

func _update_car_label() -> void:
	pass

func _respawn_car() -> void:
	if car == null:
		return
	if car.has_method("respawn_to"):
		car.call("respawn_to")

func _toggle_transmission() -> void:
	if car == null or not car.has_method("set_manual_transmission"):
		return
	var enabled: bool = not bool(car.get("manual_transmission"))
	car.call("set_manual_transmission", enabled)
	_update_transmission_hud_button()
	var button := garage_panel.find_child("TransmissionMode", true, false) as Button
	if button != null:
		button.text = "CÂMBIO: MANUAL" if enabled else "CÂMBIO: AUTOMÁTICO"

func _update_transmission_hud_button() -> void:
	if transmission_hud_button == null:
		return
	var is_manual: bool = car != null and bool(car.get("manual_transmission"))
	transmission_hud_button.text = "M" if is_manual else "A"

func _style_circle_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.10, 0.18, 0.90)
	normal.border_color = Color(0.15, 0.62, 0.92, 0.95)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(16)
	normal.content_margin_left = 4.0
	normal.content_margin_right = 4.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.08, 0.28, 0.48, 0.98)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.10, 0.46, 0.72, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_font_size_override("font_size", 23)

func _add_hold_button(caption: String, action: String, offset: Vector2, dimensions: Vector2, left_side: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = dimensions
	button.size = dimensions
	button.anchor_left = 0.0 if left_side else 1.0
	button.anchor_right = 0.0 if left_side else 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x
	button.offset_right = offset.x + dimensions.x
	button.offset_top = offset.y
	button.offset_bottom = offset.y + dimensions.y
	button.add_theme_font_size_override("font_size", 25 if left_side else 15)
	button.modulate = Color(1, 1, 1, 0.92)
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color(0.035, 0.12, 0.22, 0.82)
	button_style.border_color = Color(0.12, 0.55, 0.82, 0.95)
	button_style.set_border_width_all(2)
	button_style.set_corner_radius_all(33 if left_side and dimensions.x >= 64.0 else 14)
	button.add_theme_stylebox_override("normal", button_style)
	var down_style := button_style.duplicate() as StyleBoxFlat
	down_style.bg_color = Color(0.08, 0.38, 0.58, 0.98)
	button.add_theme_stylebox_override("pressed", down_style)
	button.button_down.connect(_press_action.bind(action))
	button.button_up.connect(_release_action.bind(action))
	add_child(button)
	return button

func _register_movable_control(button: Control, control_id: String) -> void:
	button.set_meta("control_layout_id", control_id)
	button.gui_input.connect(_on_movable_control_input.bind(button))
	if _control_layout_config.load(_control_layout_path) == OK:
		var saved_offset: Vector2 = _control_layout_config.get_value("positions", control_id, Vector2.INF)
		if saved_offset != Vector2.INF:
			button.offset_left = saved_offset.x
			button.offset_right = saved_offset.x + button.size.x
			button.offset_top = saved_offset.y
			button.offset_bottom = saved_offset.y + button.size.y

func _start_controls_mapping() -> void:
	settings_panel.visible = false
	menu_panel.visible = false
	_menu_open = false
	get_tree().paused = false
	_controls_edit_mode = true
	if _edit_controls_button != null:
		_edit_controls_button.visible = true
		_edit_controls_button.text = "SALVAR POSIÇÕES"
		_edit_controls_button.modulate = Color(1.0, 0.78, 0.25)

func _toggle_controls_edit_mode(button: Button) -> void:
	if _controls_edit_mode:
		# Grava todas as posições somente quando o botão fixo é pressionado.
		for node in get_children():
			if node is Control and node.has_meta("control_layout_id"):
				_save_movable_control_position(node as Control)
		_controls_edit_mode = false
		button.text = "MOVER BOTÕES"
		button.modulate = Color.WHITE
	else:
		_controls_edit_mode = true
		button.text = "SALVAR POSIÇÕES"
		button.modulate = Color(1.0, 0.78, 0.25)

func _on_movable_control_input(event: InputEvent, button: Control) -> void:
	if not _controls_edit_mode:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_dragging_control = button
		else:
			_dragging_control = null
	elif event is InputEventScreenDrag and _dragging_control == button:
		_move_movable_control(button, event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging_control = button
		else:
			_dragging_control = null
	elif event is InputEventMouseMotion and _dragging_control == button and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_move_movable_control(button, event.relative)
	if _controls_edit_mode:
		button.accept_event()

func _move_movable_control(button: Control, delta: Vector2) -> void:
	button.offset_left += delta.x
	button.offset_right += delta.x
	button.offset_top += delta.y
	button.offset_bottom += delta.y

func _save_movable_control_position(button: Control) -> void:
	var control_id := str(button.get_meta("control_layout_id", ""))
	if control_id.is_empty():
		return
	_control_layout_config.set_value("positions", control_id, Vector2(button.offset_left, button.offset_top))
	_control_layout_config.save(_control_layout_path)

func _toggle_camera_view() -> void:
	if car != null and car.has_method("toggle_camera_view"):
		car.call("toggle_camera_view")

func _reset_camera_position() -> void:
	if car != null and car.has_method("reset_camera_position"):
		car.call("reset_camera_position")

func _toggle_camera_lock(button: Button) -> void:
	if car == null or not car.has_method("toggle_camera_control_lock"):
		return
	var locked: bool = bool(car.call("toggle_camera_control_lock"))
	button.text = "SEGUIR CAM" if locked else "CAM LIVRE"

var _active_mobile_actions: Array[String] = []
const MAX_SIMULTANEOUS_MOBILE_BUTTONS: int = 4

func _press_action(action: String) -> void:
	if action in _active_mobile_actions:
		return
	if _active_mobile_actions.size() >= MAX_SIMULTANEOUS_MOBILE_BUTTONS:
		return
	_active_mobile_actions.append(action)
	Input.action_press(action)

func _release_action(action: String) -> void:
	_active_mobile_actions.erase(action)
	Input.action_release(action)

func _exit_tree() -> void:
	get_tree().paused = false
	for action in ["accelerate", "brake", "steer_left", "steer_right", "handbrake", "shift_up", "shift_down"]:
		Input.action_release(action)

func _update_money_label(_balance: int = 0) -> void:
	if currency_label != null:
		currency_label.text = Localization.get_money_text()
