extends WorldEnvironment
@export var enemy_scenes: Array[PackedScene] = []
@export var enemy_spawn_interval = 5.0
var enemy_spawn_timer = 0.0

var player_scene = preload("res://scenes/Player.tscn")
var player : Node3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player = player_scene.instantiate()
	add_child(player)
	spawn_enemy()
	enemy_spawn_timer = enemy_spawn_interval
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	enemy_spawn_timer -= delta
	if enemy_spawn_timer <= 0:
		spawn_enemy()
		enemy_spawn_timer = enemy_spawn_interval

func spawn_enemy() -> void:
	if enemy_scenes.size() == 0:
		return
	var scene = enemy_scenes[randi() % enemy_scenes.size()]
	var enemy = scene.instantiate()
	var radius = 20.0
	var angle = randf() * PI * 2.0
	var x = radius * cos(angle)
	var z = radius * sin(angle)
	enemy.global_transform.origin = Vector3(x, 0, z)
	get_tree().current_scene.add_child(enemy)
	enemy.player = player
	var ai = enemy.find_child("AIController")
	ai._bb.target = player
	ai._bb.slot_mgr = player.find_child("PlayerSlotManager")
	ai._bb.slot_mgr.register_enemy(enemy)
