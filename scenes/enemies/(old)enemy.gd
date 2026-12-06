extends CharacterBody2D

enum State{ ATTACKING, PARRIED, RESETTING, STUNNED, DEAD}

const SPEED = 300.0

@export var movement_speed: float = 50.0
@export var enemy_name := "goblin"
@export var health := 10;
@export var attack_damage := 10;
var attack_pattern: Array[String] = ["up","down","left"]

@export var swing_duration := 2
@export var recovery_duration := 2
@export var parry_feedback_duration := 0.4
@export var reset_delay := 0.5
@export var stun_duration := 3.0

@onready var sprite_animation := $EnemyAnimations
@onready var collision_animation := $Sword/AnimationPlayer
@onready var enemy_sword: Area2D = $Sword
@onready var timer := $AttackCooldown
@onready var player = get_tree().get_first_node_in_group("player")

var state := State.ATTACKING

var pattern_index := 0
var current_attack := ""
var opposite_direction := ""

var sequence_id := 0
var swing_hit_player := false
var sword_scale: Vector2

func _ready() -> void:
	sword_scale = enemy_sword.scale
	enemy_sword.monitoring = false
	enemy_sword.add_to_group("enemy_swords")
	add_to_group("enemies") 
	
	enemy_sword.body_entered.connect(_on_sword_body_entered)
	
	start_attack_sequence()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta;
		
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	
	if player != null: 
		var should_flip = player.global_position.x < global_position.x;
		
		if sprite_animation.flip_h != should_flip:
			sprite_animation.flip_h = should_flip
			update_sword_position()
			
	move_and_slide()
	
	var direction = sign(player.global_position.x - global_position.x)
	
	if state == State.ATTACKING:
		velocity.x = direction * movement_speed
		
	else:
		velocity.x = 0
	

func start_attack_sequence():
	if state == State.DEAD:
		return
	
	sequence_id += 1
	var current_sequence := sequence_id
	
	state = State.ATTACKING
	
	current_attack = attack_pattern[pattern_index]
	opposite_direction = get_opposite_direction(current_attack)
	
	run_attack_loop(current_sequence)

func run_attack_loop(id: int):
	while id == sequence_id and state == State.ATTACKING:
		
		swing_hit_player = false
		
		enemy_sword.monitoring = true
		sprite_animation.play(current_attack)
		collision_animation.play("attack")
		
		await get_tree().create_timer(swing_duration).timeout
		
		if id != sequence_id or state != State.ATTACKING:
			return
		
		enemy_sword.monitoring = false
		sprite_animation.play("idle")
		state = State.RESETTING
		
		await get_tree().create_timer(recovery_duration).timeout
		
		if id != sequence_id or state != State.ATTACKING:
			return
			
		

func receive_parry(direction: String, player: Node):
	
	if state != State.ATTACKING or !enemy_sword.monitoring:
		return
	
	if direction == opposite_direction:
		successful_parry()
		sprite_animation.play("parried")
	else:
		reset_after_hit(player)
		

func successful_parry():
	sequence_id += 1
	enemy_sword.monitoring = false
	
	state = State.PARRIED
	sprite_animation.play("parried")
	print("parry successful!!")
	
	await get_tree().create_timer(parry_feedback_duration).timeout
	
	if state != State.PARRIED:
		return;
	
	pattern_index += 1
	
	if pattern_index >= attack_pattern.size():
		enter_stunned()
	else:
		start_attack_sequence()
	
func reset_after_hit(player: Node):
	
	if state != State.ATTACKING:
		return
		
	sequence_id += 1;
	state = State.RESETTING
	enemy_sword.monitoring = false
	
	player.take_damage(global_position, attack_damage)

	if state != State.RESETTING:
		return
	
	pattern_index = 0
	start_attack_sequence()
	
func enter_stunned():
	sequence_id += 1
	state = State.STUNNED
	
	enemy_sword.monitoring = false
	sprite_animation.play("stunned")
	
	await get_tree().create_timer(stun_duration).timeout
	
	if state != State.STUNNED:
		return
	
	pattern_index = 0
	start_attack_sequence()
	
func _on_sword_body_entered(body: Node2D):
	
	if state != State.ATTACKING || swing_hit_player:
		return
	
	if body.is_in_group("player"):
		swing_hit_player = true
		reset_after_hit(body)
		

func receive_player_attack(amount: int):
	if state != State.STUNNED or state == State.DEAD:
		return
	
	health -= amount
	
	if health <= 0:
		die()
		print(enemy_name, "died")

func die():
	queue_free()

func get_opposite_direction(direction: String) -> String:
	
	if direction == "up":
		return "down";
	elif direction == "down":
		return "up";
	elif direction == "left":
		return "right";
	elif direction == "right":
		return "left";
	else:
		return "error"

func update_sword_position():
	
	if sprite_animation.flip_h:
		enemy_sword.scale.x = -abs(sword_scale.x)
	else:
		enemy_sword.scale.x = abs(sword_scale.x)	
	
