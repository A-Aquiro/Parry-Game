extends Area2D
@onready var animations := $AnimatedSprite2D
@export var coins := 10
var can_open := true

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	animations.play("idle")

func _on_body_entered(body: Node2D) -> void:
	
	if body.is_in_group("player") and can_open:
		body.player_anim.play("open_chest")
		animations.play("open")
		body.coins += coins
		can_open = false
		Sounds.play_SFX("open_chest", 0.2)
