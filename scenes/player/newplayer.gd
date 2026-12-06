extends CharacterBody2D

const SPEED = 175.0
const JUMP_VELOCITY = -350.0

# player stats
@export var max_health_points := 20
@export var attack_damage := 25

@export var knockback := 100
@export var knockback_lift := 50

# animations 
@onready var player_anim := $PlayerAnimations
@onready var sword_anim := $Sword/SwordAnimations
@onready var player_sword := $Sword
@onready var camera := $Camera2D

var current_state = player_states.MOVE
enum player_states {MOVE, PREATTACK, ATTACKING, TRANSITION, DEAD}

var coins := 0
var health_points := 20;
var spawn : Vector2
var knockback_time := 0.0
var attack_animation_id := 0
var facing_direction := Vector2.RIGHT
var sword_offset: Vector2

# attacking
var slash_move_speed = 1000
var air_slash_used := false
var max_draw_length := 200.0
var min_draw_length := 30.0

var slash_gap := 0.0 # slash_gap between the player and the start of the slash
var slash_origin := Vector2.ZERO
var slash_curve := Curve2D.new()
var slash_length := 0.0
var slash_distance := 0.0
var slash_time := 0.0
var slash_targets : Array[Node] = []

func _ready():
	sword_offset = player_sword.position
	add_to_group("player")
	player_sword.monitoring = true
	sword_anim.hide()

func _physics_process(delta: float) -> void:
	
	if not is_on_floor():
		velocity += get_gravity() * delta;
	
	if current_state == player_states.TRANSITION:
		return
		
	if current_state == player_states.DEAD:
		velocity = Vector2.ZERO
		current_state = player_states.MOVE
		health_points = max_health_points
		air_slash_used = false
		facing_direction = Vector2.RIGHT
		player_anim.play("idle")
		global_position = spawn
		return
	
	if current_state == player_states.ATTACKING:
		follow_slash(delta)
		return
		

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	elif Input.is_action_just_released("jump") and velocity.y < 0:
		velocity.y *= 0.45
		
	if knockback_time > 0:
		knockback_time -= delta
	else:
			 
		var direction := Input.get_axis("backward","forward")
		
		if direction:
			velocity.x = direction * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			
		if direction != 0:
			if direction > 0:
				facing_direction = Vector2.RIGHT 
			else:
				facing_direction = Vector2.LEFT
				
			sword_anim.flip_h = direction < 0;
			player_anim.flip_h = direction < 0
			update_sword_position()
	
	if current_state != player_states.ATTACKING:
		update_player_anim()
	move_and_slide();


func set_current_attack(direction: String, stroke: PackedVector2Array) -> void:
	if current_state != player_states.PREATTACK:
		return
		
	slash_origin = global_position
	slash_curve = Curve2D.new()
	slash_curve.bake_interval = 4.0
	slash_curve.add_point(Vector2.ZERO)
	
	for point in stroke:
		var offset = point - slash_origin
		var last = slash_curve.get_point_position(slash_curve.point_count - 1)
		if offset.distance_to(last) >= 2.0:
			slash_curve.add_point(offset)
	
	slash_gap = (stroke[0] - slash_origin).length()
	slash_length = minf(slash_curve.get_baked_length(), max_draw_length)
	
	if slash_length - slash_gap < min_draw_length:
		current_state = player_states.MOVE
		return
	
	if not is_on_floor():
		air_slash_used = true
	
	slash_distance = 0.0
	slash_time = 0.0
	slash_targets.clear()
	velocity = Vector2.ZERO
	current_state = player_states.ATTACKING
	
	if direction == "left":
		facing_direction = Vector2.LEFT
	elif direction == "right":
		facing_direction = Vector2.RIGHT
	
	player_anim.flip_h = false
	player_anim.play("slash_" + direction)
	update_sword_position()
	
	sword_anim.flip_v = direction == "up"
	if direction == "up":
		sword_anim.play("down")
	else:
		sword_anim.play(direction)
	
	sword_anim.show()
	player_sword.show()
	player_sword.monitoring = true
	
	Sounds.play_SFX("slash", 1)


func take_damage(enemy_position: Vector2, damage: int):
	var direction = global_position - enemy_position
	
	if direction.length_squared() == 0:
		direction = Vector2.RIGHT
	else:
		direction = direction.normalized()
	
	velocity.x = direction.x * knockback
	velocity.y -= knockback_lift
	
	knockback_time = 0.2
	health_points -= damage
	print("-", damage)
	if health_points <= 0:
		current_state = player_states.DEAD

func update_player_anim():
	
	if current_state != player_states.DEAD:
		if velocity.x == 0:
			player_anim.play("idle")
		elif current_state == player_states.TRANSITION:
			player_anim.play("death")
		else:
			player_anim.play("walk")
	
func update_sword_position():
	if facing_direction == Vector2.RIGHT:
		player_sword.position = sword_offset
	else:
		player_sword.position = Vector2(-sword_offset.x, sword_offset.y)

func drawing() -> bool:
	if current_state != player_states.MOVE:
		return false
	
	current_state = player_states.PREATTACK
	return true

func end_draw():
	if current_state == player_states.PREATTACK:
		current_state = player_states.MOVE

func follow_slash(delta: float):
	var speed = slash_move_speed 
	
	if slash_distance >= slash_gap: 
		slash_time += delta
		
		var remaining_dist = slash_length - slash_distance
		var accel = slash_time / 0.1 # 0.1 is accel time (how long to accelerate for)
		var decel = remaining_dist / speed / delta 
		var line := minf(accel, decel)
		
		speed = speed * clampf(line, 0.1, 1.0)
	
	var next = slash_distance + speed * delta
	if slash_distance < slash_gap and next > slash_gap:
		next = slash_gap
	slash_distance = minf(next, slash_length)
	
	var next_point = slash_origin + slash_curve.sample_baked(slash_distance)
	var motion = next_point - global_position
	var wall_blocking = false
	var ending_speed = 180
	
	for i in range (3):
		if motion.length_squared() < 0.0001:
			break
		
		var collision = move_and_collide(motion)
		if collision == null:
			break
		
		var normal = collision.get_normal()
		
		if abs(normal.x) > 0.5:
			velocity.x = normal.x * ending_speed 
			velocity.y = -ending_speed
			wall_blocking = true
			break
			
		motion = motion.slide(normal)
	
	if slash_distance >= slash_length:
		var head = slash_curve.sample_baked(slash_length)
		var tail = slash_curve.sample_baked(slash_length - 12)
		velocity = (head - tail).normalized() * ending_speed
		current_state = player_states.MOVE
