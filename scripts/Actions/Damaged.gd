# res://ai/actions/ScanForEnemies.gd
class_name Damaged
extends Action

var damage_time = 0

func can_perform(actor, bb) -> bool:
	# always allowed when idle; low priority is fine
	return actor.is_damaged

func enter(actor, bb):
	damage_time = 0
	var target = bb.get("target", null)
	_face_player(actor, target, 0.016)  # small delta to init facing
	var playback :AnimationNodeStateMachinePlayback= actor.anim_tree.get("parameters/playback")
	playback.start("Damaged", true)  # rely on transition reset (see below)
	
func tick(actor, bb, delta):
	var local_step: Vector3 = actor.anim_tree.get_root_motion_position() * -50
	if local_step.y > 0.0:
		local_step.y = 0.0  # don't hop when hit
	print("actor pos")
	print(actor.global_position)
	print(local_step)
	
	var world_step: Vector3 = actor.global_transform.basis * Vector3(0, 0, local_step.y)

	# 4) Convert to velocity and move
	actor.velocity = world_step
	actor.move_and_slide()
	damage_time += delta

func exit(actor, bb):
	actor.is_damaged = false
	
func is_finished(actor, bb) -> bool:
	return damage_time >= actor.hitstun_time

func _face_player(actor, player, delta):
	var to = actor.global_transform.origin -  player.global_transform.origin 
	to.y = 0.0
	to = -to  # ← you asked to invert facing
	var yaw := atan2(to.x, to.z)
	actor.rotation.y = yaw
