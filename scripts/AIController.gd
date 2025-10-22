# res://ai/AIController.gd
class_name AIController
extends Node

@export var actions: Array[Action] = []   # assign in Inspector
@export var _current: Action = null
var _bb := {}                              # blackboard dict (targets, timers, etc.)

func _ready() -> void:
	# Optional: sort once by priority; if priorities are static.
	actions.sort_custom(func(a, b): return a.priority > b.priority)

func interrupt():
	if _current != null:
		_current.exit(owner, _bb)
		_current = null

func _physics_process(delta: float) -> void:
	if owner == null or owner.is_queued_for_deletion() or not is_instance_valid(owner):
		return
	if Time.get_ticks_msec() < 3500:
		return
	var now =  Time.get_ticks_msec()

	# If we have a current blocking action, keep ticking it
	if _current and _current.is_blocking():
		_current.tick(owner, _bb, delta)
		if _current.is_finished(owner, _bb):
			_current.exit(owner, _bb)
			_current.start_cooldown(now)
			_current = null
		return

	# No blocking action holding us: reselect from the top
	var chosen: Action = null
	for a in actions:
		if a.on_cooldown(now):
			print("on cooldown")
			continue
		if a.can_perform(owner, _bb):
			if a.is_blocking():
				chosen = a
				break
			else:
				a.enter(owner,_bb)
				a.tick(owner,_bb,delta)
				a.exit(owner,_bb)
	# If we found one:
	if chosen:
		# If a non-blocking was running, let it exit if finished.
		if _current and not _current.is_blocking() and _current.is_finished(owner, _bb):
			_current.exit(owner, _bb)
			_current.start_cooldown(now)

		_current = chosen
		
		_current.enter(owner, _bb)

	# Tick whichever action is current (blocking or not)
	if _current:
		_current.tick(owner, _bb, delta)
		if _current.is_finished(owner, _bb):
			_current.exit(owner, _bb)
			_current.start_cooldown(now)
			_current = null
