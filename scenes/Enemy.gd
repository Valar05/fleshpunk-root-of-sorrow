extends CharacterBody3D

@export var player : Node3D
@export var turn_speed_deg = 720
@export var health = 50
@export var is_damaged = false
@export var hitstun_time = 1.0
var is_moving = false
@onready var anim_tree : AnimationTree = $AnimationTree
func take_damage(amount : int) -> void:
	health -= amount
	if health <= 0:
		queue_free()
	else:
		$AIController.interrupt()
		is_damaged = true

func _ready():
	add_to_group("enemies")
