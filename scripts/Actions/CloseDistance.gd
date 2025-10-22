# res://ai/actions/CloseDistance.gd
class_name CloseDistance
extends Action

@export var stop_range := 3.0
@export var move_speed := 4.0
@export var accel := 18.0
@export var turn_speed_deg := 540.0

var _target_pos: Vector3
var _has_target := false

func can_perform(actor, bb) -> bool:
	return bb.has("target") and actor.global_transform.origin.distance_to(bb.target.global_transform.origin) > stop_range + 0.25

func exit(actor, bb):  actor.set("is_moving", false)

func is_finished(actor, bb) -> bool:
	if not bb.has("target") or not is_instance_valid(bb.target):
		return true
	return actor.global_transform.origin.distance_to(bb.target.global_transform.origin) <= stop_range

func enter(actor, bb) -> void:
	var agent = actor.find_child("NavigationAgent3D")
	actor.is_moving = true

	# Optional signals for events
	agent.target_reached.connect(_on_target_reached)
	agent.path_changed.connect(_on_path_changed)
	agent.navigation_finished.connect(_on_nav_finished)

func go_to_point(point: Vector3, agent) -> void:
	_target_pos = point
	_has_target = true
	agent.set_target_position(point)

func stop() -> void:
	_has_target = false

func tick(actor, bb, delta: float) -> void:
	var agent = actor.find_child("NavigationAgent3D")
	
	var tp :Vector3 = bb.slot_mgr.get_target_point_for(actor)
	tp.y = 0.0
	go_to_point(tp,agent)
	if not _has_target:
		return

	# If path is impossible, bail early (e.g., target outside nav)
	if agent.is_navigation_finished() and not agent.is_target_reached():
		
		return

	# Steering toward the next corner on the path
	var next_pos: Vector3 = agent.get_next_path_position()
	var to_next: Vector3 = (next_pos - actor.global_transform.origin)
	to_next.y = 0.0
	var desired_vel := Vector3.ZERO

	if to_next.length() > 0.001:
		var dir := to_next.normalized()
		desired_vel = dir * move_speed

	# Smooth acceleration
	actor.velocity = actor.velocity.lerp(desired_vel, clamp(accel * delta, 0.0, 1.0))

	# Rotate toward movement (optional but nice)
	if actor.velocity.length() > 0.05:
		var facing := Vector3.FORWARD
		var target_basis := Basis().looking_at(-actor.velocity.normalized(), Vector3.UP)
		actor.global_transform.basis = actor.global_transform.basis.slerp(
			target_basis, deg_to_rad(turn_speed_deg) * delta
		)

	actor.move_and_slide()

	# If we reached the target, stop moving
	if agent.is_target_reached():
		stop()

func _on_target_reached() -> void:
	# Reached within target_desired_distance
	_has_target = false

func _on_path_changed() -> void:
	# Called when topology/obstacles change and the path is re-built
	pass

func _on_nav_finished() -> void:
	# Path fully consumed (at last corner); next frame target_reached may fire
	pass
