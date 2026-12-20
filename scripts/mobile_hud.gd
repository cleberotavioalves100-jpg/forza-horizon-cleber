extends Control

var car: CharacterBody3D
var speed_label: Label
var car_label: Label
var _buttons: Array[Button] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_hud()

func set_car(value: CharacterBody3D) -> void:
	car = value
	_update_car_label()

func _process(_delta: float) -> void:
	if car != null and speed_label != null:
		var current_speed: float = float(car.get("speed_label_value"))
		speed_label.text = "%03d km/h" % int(current_speed)

func _build_hud() -> void:
	speed_label = Label.new()
	speed_label.text = "000 km/h"
	speed_label.add_theme_font_size_override("font_size", 26)
	speed_label.anchor_left = 1.0
	speed_label.anchor_right = 1.0
	speed_label.offset_left = -190
	speed_label.offset_right = -20
	speed_label.offset_top = 22
	speed_label.offset_bottom = 62
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(speed_label)

	car_label = Label.new()
	car_label.text = "CARRO 1"
	car_label.add_theme_font_size_override("font_size", 18)
	car_label.anchor_left = 0.5
	car_label.anchor_right = 0.5
	car_label.offset_left = -85
	car_label.offset_right = 85
	car_label.offset_top = 20
	car_label.offset_bottom = 48
	car_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(car_label)

	_add_car_button("CARRO 1", 0, Vector2(-165, 58))
	_add_car_button("CARRO 2", 1, Vector2(-55, 58))
	_add_car_button("CARRO 3", 2, Vector2(55, 58))

	if DisplayServer.is_touchscreen_available():
		_add_hold_button("◀", "steer_left", Vector2(24, -116), Vector2(92, 92), true)
		_add_hold_button("▶", "steer_right", Vector2(124, -116), Vector2(92, 92), true)
		_add_hold_button("FREIO", "brake", Vector2(-220, -116), Vector2(92, 92), false)
		_add_hold_button("ACELERAR", "accelerate", Vector2(-116, -116), Vector2(108, 92), false)
		_add_hold_button("HAND", "handbrake", Vector2(-116, -220), Vector2(108, 78), false)

func _add_car_button(caption: String, style_index: int, offset: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.position = Vector2(640 + offset.x, 58)
	button.size = Vector2(104, 42)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(_select_car.bind(style_index))
	add_child(button)
	_buttons.append(button)

func _select_car(style_index: int) -> void:
	if car != null and car.has_method("set_car_style"):
		car.call("set_car_style", style_index)
		_update_car_label()

func _update_car_label() -> void:
	if car_label == null or car == null:
		return
	car_label.text = "CARRO %d" % (int(car.get("selected_car")) + 1)

func _add_hold_button(caption: String, action: String, offset: Vector2, dimensions: Vector2, left_side: bool) -> void:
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
	button.add_theme_font_size_override("font_size", 18)
	button.modulate = Color(1, 1, 1, 0.86)
	button.button_down.connect(_press_action.bind(action))
	button.button_up.connect(_release_action.bind(action))
	add_child(button)
	_buttons.append(button)

func _press_action(action: String) -> void:
	Input.action_press(action)

func _release_action(action: String) -> void:
	Input.action_release(action)

func _exit_tree() -> void:
	for action in ["accelerate", "brake", "steer_left", "steer_right", "handbrake"]:
		Input.action_release(action)
