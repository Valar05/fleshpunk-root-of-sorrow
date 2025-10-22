# res://ai/actions/ScanForEnemies.gd
class_name Idle
extends Action

func _ready(): blocking = false

func can_perform(actor, bb) -> bool:
	# always allowed when idle; low priority is fine
	return true
	
func tick(actor, bb, delta):
	if bb.has("target") and  bb.target != null:
		_face_player(actor, actor.player, delta)
	
func is_finished(actor, bb) -> bool:
	return true

func _face_player(actor, player, delta):
	var to = actor.global_transform.origin -  player.global_transform.origin 
	to.y = 0.0
	to = -to  # ← you asked to invert facing
	var yaw := atan2(to.x, to.z)
	var w = clamp(deg_to_rad(actor.turn_speed_deg) * delta, 0.0, 1.0)
	actor.rotation.y = lerp_angle(actor.rotation.y, yaw, w)
