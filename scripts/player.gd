extends CharacterBody2D

# Pengaturan Movement
@export var walk_speed = 300.0
@export_range(0, 100) var acceleration = 10.0 # Menggunakan pengali yang lebih besar untuk delta
@export_range(0, 100) var friction = 15.0
@export var jump_force = -400.0
@export var jump_cut_multiplier = 0.5

# Wall Jump
@export var wall_jump_push = 400.0
@export var wall_jump_force = -400.0

# Dash
@export var dash_speed = 800.0
@export var dash_duration = 0.15
@export var dash_cooldown = 0.4

# Feel Improvements (Game Juice)
@export var coyote_time_duration = 0.1
@export var jump_buffer_duration = 0.1

var dash_timer = 0.0
var dash_cooldown_timer = 0.0
var dash_direction = 1.0
var is_dashing = false

var coyote_timer = 0.0
var jump_buffer_timer = 0.0

@onready var anim = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
	# 1. Update Timers
	if dash_timer > 0:
		dash_timer -= delta
	else:
		is_dashing = false

	if dash_cooldown_timer > 0:
		dash_cooldown_timer -= delta
		
	if jump_buffer_timer > 0:
		jump_buffer_timer -= delta
		
	if is_on_floor():
		coyote_timer = coyote_time_duration
	else:
		coyote_timer -= delta

	# 2. Input Handling
	var direction := Input.get_axis("move_left", "move_right")
	
	if Input.is_action_just_pressed("jumping"):
		jump_buffer_timer = jump_buffer_duration

	# 3. Dash Logic (Prioritas Utama)
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0:
		start_dash(direction)

	if is_dashing:
		velocity.x = dash_direction * dash_speed
		velocity.y = 0 # Dash melayang (opsional)
		move_and_slide()
		return # Keluar dari fungsi agar gravitasi tidak menarik saat dash

	# 4. Gravity & Wall Slide
	if not is_on_floor():
		var gravity_multiplier = 1.0
		# Wall sliding: jatuh lebih lambat saat di dinding
		if is_on_wall() and direction != 0:
			gravity_multiplier = 0.5
		velocity += get_gravity() * gravity_multiplier * delta

	# 5. Jump & Wall Jump Logic
	if jump_buffer_timer > 0:
		if is_on_floor() or coyote_timer > 0: # Normal Jump / Coyote
			velocity.y = jump_force
			jump_buffer_timer = 0
			coyote_timer = 0
		elif is_on_wall(): # Wall Jump
			var wall_normal = get_wall_normal()
			velocity.x = wall_normal.x * wall_jump_push
			velocity.y = wall_jump_force
			jump_buffer_timer = 0

	# Variable Jump Height (Jump Cut)
	if Input.is_action_just_released("jumping") and velocity.y < 0:
		velocity.y *= jump_cut_multiplier

	# 6. Horizontal Movement (Lantai & Udara)
	if direction != 0:
		velocity.x = lerp(velocity.x, direction * walk_speed, acceleration * delta)
		anim.flip_h = (direction < 0)
	else:
		velocity.x = lerp(velocity.x, 0.0, friction * delta)

	handle_animations(direction)
	move_and_slide()

func start_dash(dir):
	is_dashing = true
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	# Tentukan arah: gunakan input, jika tidak ada gunakan arah hadap sprite
	if dir != 0:
		dash_direction = dir
	else:
		dash_direction = -1.0 if anim.flip_h else 1.0
	anim.play("dash")

func handle_animations(direction):
	if is_dashing: return
	
	if is_on_floor():
		if direction != 0:
			anim.play("walk")
		else:
			anim.play("idle")
	else:
		if is_on_wall() and velocity.y > 0:
			anim.play("wall_side")
		elif velocity.y < 0:
			anim.play("jump")
		else:
			anim.play("fall")
