extends Control

@export var max_distance: float = 50.0
@export var return_speed: float = 8.0
@export var hide_threshold: float = 2.0

var base
var pip

var input_vector: Vector2 = Vector2.ZERO
var origin_pos: Vector2 = Vector2.ZERO
var active_touch_id: int = -1

func _ready():
	base = $base
	pip = $base/JoystickPip
	base.visible = false
	pip.visible = false

func _input(event):
	#var pause_button = $"../CanvasLayer/PauseButton"
	if event is InputEventScreenTouch:
		#if (pause_button.position - event.position).length() < pause_button.click_radius:
			#return
		if event.pressed and event.position.x < get_viewport().get_visible_rect().size.x / 2.0 and active_touch_id == -1:
			# Begin joystick with this finger only
			active_touch_id = event.index
			origin_pos = event.position
			base.global_position = origin_pos
			pip.global_position = origin_pos
			base.visible = true
			pip.visible = true
		elif not event.pressed and event.index == active_touch_id:
			# Release only if it's the one we started with
			active_touch_id = -1

	elif event is InputEventScreenDrag and event.index == active_touch_id:
		var delta = event.position - origin_pos
		var clamped = delta.normalized() * min(delta.length(), max_distance)
		input_vector = clamped / max_distance
		pip.global_position = origin_pos + clamped

func _process(delta):
	if active_touch_id == -1:
		pip.global_position = pip.global_position.lerp(base.global_position, delta * return_speed)
		input_vector = input_vector.lerp(Vector2.ZERO, delta * return_speed)

		if pip.global_position.distance_to(base.global_position) < hide_threshold:
			base.visible = false
			pip.visible = false

func get_input_vector() -> Vector2:
	return input_vector
