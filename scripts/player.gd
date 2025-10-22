extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const Y_SENSITIVITY = .5

var camera_vector = Vector2.ZERO
var sprint_modifier = 0.0
var target_input = Vector2.ZERO
var current_input = Vector2.ZERO

var current_weapon = "staff"
var current_attack = null
var attacks_data = {}
var hip_idx
var hip_local = Vector3.ZERO
var root_idx
var last_root_global : Vector3 = Vector3.ZERO
var attack_timer = 0.0
var light_attack_buffered = false
var did_slash = false
var did_stab = false
var light_press_start = 0.0
var light_attack_pressed = false

@export var damage = 10
@export var special_attack_time = 1.0

@onready var camera = $CameraBoom/Camera3D
@onready var camera_boom = $CameraBoom

@onready var joystick = $"CanvasLayer/Joystick"
@onready var anim_tree : AnimationTree = $AnimationTree
@onready var anim_player = $Jared/AnimationPlayer
@onready var skeleton : Skeleton3D = $Jared/Armature/Skeleton3D
@onready var staff_idx = skeleton.find_bone("Weapon.R")
var hitbox_active = false
var hit_targets = []

func _ready() -> void:
	$Slash/StaffHitbox.monitoring = false
	# Set hip_idx to the index of the bone named 'Hips'
	hip_idx = skeleton.find_bone("Hips")
	# Set root_idx to the index of the root bone (change name if needed)
	root_idx = skeleton.find_bone("Root")
	# Load attacks.json as a dictionary
	var file = FileAccess.open("res://data/attacks.json", FileAccess.READ)
	if file:
		var json_text = file.get_as_text()
		var result = JSON.parse_string(json_text)
		if typeof(result) == TYPE_DICTIONARY:
			attacks_data = result
		else:
			push_error("attacks.json did not parse as a dictionary!")
		file.close()
	else:
		push_error("Could not open attacks.json!")

func _process(_delta: float) -> void:
	# Apply camera_vector: x rotation to camera, y rotation to self
	if camera_vector.length() != 0:
		# X rotation (pitch) on camera
		camera_boom.rotation_degrees.x = clamp(camera_boom.rotation_degrees.x - camera_vector.y * Y_SENSITIVITY, -30, 50) 
		# Y rotation (yaw) on player
		var stuck_multi = 0.3 if attack_timer > 0.0 else 1.0
		rotation_degrees.y -= camera_vector.x * stuck_multi
		# Reset camera_vector after applying
		camera_vector = Vector2.ZERO

	
func _physics_process(delta: float) -> void:
	anim_tree.advance(delta)
	anim_player.advance(delta)
	attack_timer -= delta
	if light_attack_pressed and Time.get_ticks_msec() / 1000.0 - light_press_start >= special_attack_time:
		light_attack_pressed = false
		do_special_attack()
	if attack_timer < 0.0:
		attack_timer = 0.0
		current_attack = null
	if light_attack_buffered and (current_attack == null or current_attack.can_move / 30.0 - attack_timer >= current_attack.can_attack / 30.0):
		do_light_attack()
	if current_attack != null and current_attack.has("slash_start") and current_attack.can_move / 30.0 - attack_timer  > current_attack.slash_start / 30.0 and not did_slash:
		$Slash.position = Vector3(current_attack.slash_pos.x, current_attack.slash_pos.y, current_attack.slash_pos.z)
		$Slash.rotation_degrees = Vector3(current_attack.slash_rot.x, current_attack.slash_rot.y, current_attack.slash_rot.z)
		$Slash/AnimationPlayer.stop()
		$Slash/AnimationPlayer.play("Slash")
		did_slash = true
	if current_attack != null and current_attack.has("stab_start") and current_attack.can_move / 30.0 - attack_timer  > current_attack.stab_start / 30.0 and not did_stab:
		$Jared/Armature/Skeleton3D/Weapon_R/Stab/AnimationPlayer.stop()
		$Jared/Armature/Skeleton3D/Weapon_R/Stab/AnimationPlayer.play("stab")
		did_stab = true
	
	if  current_attack != null and  (current_attack.can_move / 30.0 - attack_timer) > current_attack.active / 30.0 and not hitbox_active:
		hitbox_active = true
		hit_targets.clear()
		print("first clear")
		$Slash/StaffHitbox.monitoring = true
		for body in $Slash/StaffHitbox.get_overlapping_bodies():
			# Handle as if body just entered
			_on_staff_hitbox_body_entered(body)
	if hitbox_active and ( current_attack.can_move / 30.0 - attack_timer > current_attack.inactive / 30.0 or attack_timer <= 0):
		hitbox_active = false
		hit_targets.clear()
		$Slash/StaffHitbox.monitoring = false
	# Add the gravity.
	if current_attack == null:
		if not is_on_floor():
			velocity += get_gravity() * delta

		# Handle jump.
		if Input.is_action_just_pressed("ui_accept") and is_on_floor():
			velocity.y = JUMP_VELOCITY

		# Get the input direction and handle the movement/deceleration.
		var input_dir :Vector2 = joystick.get_input_vector()
		if input_dir.y < -.9:
			sprint_modifier += delta / 4
			input_dir.y -= clamp(sprint_modifier , 0.0, .5)
		else:
			sprint_modifier = 0.0
		target_input = input_dir
		current_input.x = move_toward(current_input.x, target_input.x, delta * 2)
		current_input.y = move_toward(current_input.y, target_input.y, delta * 2)
		anim_tree["parameters/Locomotion/blend_position"].x = current_input.x
		anim_tree["parameters/Locomotion/blend_position"].y = -current_input.y
		var direction := (transform.basis * Vector3(current_input.x, 0, current_input.y))
		if direction and direction.length() > 0:
			velocity.x = direction.x * SPEED
			velocity.z = direction.z * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			velocity.z = move_toward(velocity.z, 0, SPEED)

		move_and_slide()
	else:
		# Extract root motion from the Root bone (Z only)
		
		var local_step: Vector3 = anim_tree.get_root_motion_position() * -7000
		var intensity = 1.0
		if local_step.length() > 0.0 and hit_targets.size() > 0:
			intensity = 0.5
		var world_step: Vector3 = global_transform.basis * local_step * intensity

		# 4) Convert to velocity and move
		velocity = world_step
		move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x / 2.0:
		camera_vector = event.screen_relative


func _on_light_attack_button_pressed() -> void:
	light_attack_pressed = true
	light_press_start = Time.get_ticks_msec() / 1000.0

func do_special_attack():
	var input_dir :Vector2 = joystick.get_input_vector()
	if input_dir.y < -.8:
		current_attack = attacks_data.get(current_weapon).get("lash")
		attack_setup()
		return
	do_light_attack()

func do_light_attack():
	hitbox_active = false
	hit_targets.clear()
	$Slash/StaffHitbox.monitoring = false
	if current_attack != null and current_attack.has("next_light"):
		current_attack = attacks_data.get(current_weapon, {}).get(current_attack.next_light, null)
	elif current_attack == null: 
		if sprint_modifier > 0.2:
			current_attack = attacks_data.get(current_weapon, {}).get("runLight", null)
		else:
			current_attack = attacks_data.get(current_weapon, {}).get("light1", null)
	else:
		light_attack_buffered = false
		return
	attack_setup()
func attack_setup():
	did_slash = false
	did_stab = false
	light_attack_buffered = false
	attack_timer = current_attack.can_move / 30.0
	var playback = anim_tree.get("parameters/playback")
	playback.travel(current_attack.name)
	hitbox_active = false
	hit_targets.clear()
	velocity = Vector3.ZERO
	current_input = Vector2.ZERO
	hip_local = to_local(skeleton.get_bone_global_pose(hip_idx).origin)

func _on_animation_tree_animation_finished(anim_name: StringName) -> void:
	if current_attack and anim_name == current_attack.path:
		current_attack = null

func freeze_staff():
	var staff_global = skeleton.get_bone_global_pose(staff_idx)
	skeleton.set_bone_global_pose_override(staff_idx, staff_global, 1.0, true)
	await spin_staff(staff_global)

func freeze_spear():
	var spear_global = skeleton.get_bone_global_pose(staff_idx)
	skeleton.set_bone_global_pose_override(staff_idx, spear_global, 1.0, true)
	await get_tree().create_timer(0.3).timeout
	unfreeze_staff()

func spin_staff(staff_global):
	$Slash/AnimationPlayer.stop()
	$Slash/AnimationPlayer.play("Slash_circle")
	var delta = 1.0 / 60.0
	var time_passed = 0
	while time_passed < 0.5:
		# Always start with identity (no rotation)
		staff_global.basis = Basis()
		# Rotate 90 degrees around X to make it upright (if needed)
		staff_global.basis = staff_global.basis.rotated(Vector3.RIGHT, deg_to_rad(99))
		# Spin around world up (Y axis)
		staff_global.basis = staff_global.basis.rotated(Vector3.FORWARD, deg_to_rad(-time_passed * 360))
		skeleton.set_bone_global_pose_override(staff_idx, staff_global, 1.0, true)
		time_passed += delta
		await get_tree().physics_frame
	unfreeze_staff()

func unfreeze_staff():
	skeleton.clear_bones_global_pose_override()


func _on_staff_hitbox_body_entered(body: Node3D) -> void:
	if hitbox_active and body.is_in_group("enemies") and body not in hit_targets:
		hit_targets.append(body)
		print("hit")
		var hitstop = 3
		if current_attack.has("hitstop"):
			hitstop = current_attack.hitstop
		do_hitstop(hitstop)
		if body.has_method("take_damage"):
			body.take_damage(int(current_attack.damage_multi * damage))


func _on_light_attack_button_released() -> void:
	light_attack_pressed = false
	if Time.get_ticks_msec() / 1000.0 - light_press_start < special_attack_time:
		light_attack_buffered = true

func do_hitstop(frames: int) -> void:
	var seconds = frames / 30.0
	Engine.time_scale = 0.01
	await get_tree().create_timer(seconds, false, false, true).timeout # last arg is 'process_always', so it's real time
	Engine.time_scale = 1.0
