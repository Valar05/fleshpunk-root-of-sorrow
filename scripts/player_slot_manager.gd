# PlayerSlotManager.gd (Node3D on the player)
extends Node3D

@export var base_radius := 3.0          # ring radius
@export var max_probe_steps := 4        # how many times to expand radius if slot is off-nav
@export var probe_step := 1.5
@export var reassign_hz := 4.0          # how often to recompute assignments

var _enemies: Array[Node3D] = []
var _assignments := {}                  # enemy_instance_id -> slot_index
var _slot_points: Array[Vector3] = []
var _t_accum := 0.0
var _map_rid := RID()

func _ready() -> void:
	_map_rid = get_world_3d().get_navigation_map()

func register_enemy(e: Node3D) -> void:
	if e and not _enemies.has(e):
		_enemies.append(e)

func unregister_enemy(e: Node3D) -> void:
	_enemies.erase(e)
	_assignments.erase(e.get_instance_id())

func _physics_process(delta: float) -> void:
	_t_accum += delta
	if _t_accum >= (1.0 / reassign_hz):
		_recompute()
		_t_accum = 0.0

func _recompute() -> void:
	_enemies = _enemies.filter(func(e): return is_instance_valid(e))
	var k := _enemies.size()
	if k == 0:
		_slot_points.clear()
		_assignments.clear()
		return

	# pick a ring orientation (use player's facing so one slot is "front")
	var forward := -global_transform.basis.z
	var base_angle := atan2(forward.x, forward.z) # yaw around Y (Godot: x,z)
	var angle_step := TAU / float(k)

	# build raw slot points
	_slot_points.resize(k)
	for i in k:
		var ang := base_angle + i * angle_step
		var dir := Vector3(sin(ang), 0.0, cos(ang))  # x,z from yaw
		_slot_points[i] = _probe_on_nav(dir)

	# greedy assignment: each enemy picks nearest slot not taken
	var taken := {}
	_assignments.clear()
	for e in _enemies:
		var pos := e.global_transform.origin
		var best_i := -1
		var best_d := INF
		for i in k:
			if taken.has(i): continue
			var d := pos.distance_squared_to(_slot_points[i])
			if d < best_d:
				best_d = d; best_i = i
		if best_i != -1:
			_assignments[e.get_instance_id()] = best_i
			taken[best_i] = true

func _probe_on_nav(dir: Vector3) -> Vector3:
	var origin := global_transform.origin
	var r := base_radius
	for _i in max_probe_steps:
		var p := origin + dir * r
		# clamp to navmesh
		var on_nav := NavigationServer3D.map_get_closest_point(_map_rid, p)
		if on_nav != Vector3.INF:
			return on_nav
		r += probe_step
	# fallback: stand a bit away in that direction anyway
	return origin + dir * (base_radius + probe_step * max_probe_steps)

func get_target_point_for(enemy: Node3D) -> Vector3:
	var idx :int = _assignments.get(enemy.get_instance_id(), -1)
	return global_transform.origin if  idx == -1 else _slot_points[idx]

func debug_draw(gizmo: ImmediateMesh) -> void:
	# optional: draw slots
	pass
