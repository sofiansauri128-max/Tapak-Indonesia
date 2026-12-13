extends Control
# Joystick (kiri), geser kamera (kanan), dan tombol aksi. Mendukung dua jari.

signal look_dragged(relative: Vector2)
signal action_pressed

const RADIUS := 110.0
const BUTTON_SIZE := Vector2(280, 100)

var stick := Vector2.ZERO
var _action_text := ""
var _stick_finger := -1
var _look_finger := -1
var _origin := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func set_action(text: String) -> void:
	if text != _action_text:
		_action_text = text
		queue_redraw()

func _button_rect() -> Rect2:
	return Rect2(size - BUTTON_SIZE - Vector2(60, 80), BUTTON_SIZE)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _action_text != "" and _button_rect().has_point(event.position):
				action_pressed.emit()
			elif event.position.x < size.x * 0.45 and _stick_finger == -1:
				_stick_finger = event.index
				_origin = event.position
			elif _look_finger == -1:
				_look_finger = event.index
		elif event.index == _stick_finger:
			_stick_finger = -1
			stick = Vector2.ZERO
		elif event.index == _look_finger:
			_look_finger = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			stick = ((event.position - _origin) / RADIUS).limit_length(1.0)
			queue_redraw()
		elif event.index == _look_finger:
			look_dragged.emit(event.relative)

func _draw() -> void:
	var base := _origin if _stick_finger != -1 else Vector2(200, size.y - 180)
	draw_circle(base, RADIUS, Color(1, 1, 1, 0.18))
	draw_circle(base + stick * RADIUS, 48, Color(1, 1, 1, 0.55))
	if _action_text != "":
		var rect := _button_rect()
		draw_rect(rect, Color(0, 0, 0, 0.6))
		var font := ThemeDB.fallback_font
		draw_string(font, rect.position + Vector2(0, 62), _action_text,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 34, Color.WHITE)
