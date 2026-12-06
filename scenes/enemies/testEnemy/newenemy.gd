extends CharacterBody2D
class_name Enemy

enum State{IDLE, COOLDOWN, ATTACKING, DAMAGED, DEAD}

const SPEED = 300.0

@export var movement_speed: float = 50.0
@export var enemy_name := "goblin"
@export var health := 10;
@export var attack_damage := 10;

@export var swing_duration := 2
@export var stun_duration := 3.0

@onready var sprite_animation := $EnemyAnimations
@onready var collision_animation := $Sword/AnimationPlayer
@onready var sword_collison: Area2D = $Sword
@onready var timer := $AttackCooldown
@onready var player = get_tree().get_first_node_in_group("player")

var state := State.IDLE

var sword_scale: Vector2

func _ready() -> void:
	sword_scale = sword_collison.scale
	sword_collison.monitoring = false
	sword_collison.add_to_group("enemy_swords")
	add_to_group("enemies") 
	
	sword_collison.body_entered.connect(_on_sword_body_entered)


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
	

func _on_sword_body_entered(body: Node2D):
	
	if body.is_in_group("player"):
		body.health -= 10
		

func update_sword_position():
	
	if sprite_animation.flip_h:
		sword_collison.scale.x = -abs(sword_scale.x)
	else:
		sword_collison.scale.x = abs(sword_scale.x)
	
func attack():
	if state == State.DEAD:
		return
	
	state = State.ATTACKING
	collision_animation.play("attack")
	await get_tree().create_timer(swing_duration).timeout
	
	sword_collison.monitoring = false
	sprite_animation.play("idle")
	state = State.COOLDOWN


func _on_FOV_entered(body: Node2D) -> void:
	if body.is_in_group("player") and state != State.ATTACKING and state != State.COOLDOWN:
		state = State.ATTACKING
