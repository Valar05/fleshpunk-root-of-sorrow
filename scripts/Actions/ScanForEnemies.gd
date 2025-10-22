# res://ai/actions/ScanForEnemies.gd
class_name ScanForEnemies
extends Action

@export var radius := 20.0
@export var team_mask := 0

func _ready(): blocking = false

func can_perform(actor, bb) -> bool:
	# always allowed when idle; low priority is fine
	return true

func tick(actor, bb, delta):
	var found := _find_target(actor.global_transform.origin, actor)
	if found:
		bb.target = found
		bb.slot_mgr = found.find_child("PlayerSlotManager")
		bb.slot_mgr.register_enemy(actor)

func is_finished(actor, bb) -> bool:
	# non-blocking background: treat as “finishes each frame”
	return true

func _find_target(origin: Vector3, actor: Node3D) -> Node3D:
	var target = actor.player.global_transform.origin
	if (origin - target).length() < radius:
		return actor.player 
	return null
