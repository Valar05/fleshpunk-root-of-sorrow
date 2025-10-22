# res://ai/actions/Action.gd
class_name Action
extends Resource

## Inspector knobs common to all actions
@export var name := "Action"
@export_range(0, 100, 1) var priority := 10         # for priority selector
@export var blocking := true                         # matches your design
@export var cooldown_sec := 0.0

var _cooldown_until := 0.0

func can_perform(actor, bb: Dictionary) -> bool:
	# override
	return true

func enter(actor, bb: Dictionary) -> void:
	# override
	pass

func tick(actor, bb: Dictionary, delta: float) -> void:
	# override
	pass

func is_finished(actor, bb: Dictionary) -> bool:
	# override
	return true

func exit(actor, bb: Dictionary) -> void:
	# override
	pass

func is_blocking() -> bool:
	return blocking

func on_cooldown(now: float) -> bool:
	return now < _cooldown_until

func start_cooldown(now: float) -> void:
	if cooldown_sec > 0.0:
		_cooldown_until = now + cooldown_sec
