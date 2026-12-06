extends Area2D

@export_file("*.tscn") var destination_room_path: String
@export var spawn_path: NodePath = ^"PlayerSpawn"

var activated := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	

func _on_body_entered(body):
	print("go to next room")
	
	if body.is_in_group("player"):
		body.player_anim.play("walk")
		
		var tween = create_tween()
		
		if body.facing_direction == Vector2.RIGHT:
			tween.tween_property(body, "global_position", body.global_position + Vector2(25, 0), 0.4)
		else:
			tween.tween_property(body, "global_position", body.global_position + Vector2(-25, 0), 0.4)
		
		var main = get_tree().get_first_node_in_group("rooms")
		main.call("change_room", load(destination_room_path), spawn_path, true)
		body.player_anim.play("idle")
		
	# this is if player enters from left or right
	# add what happens if player is entering doorway from above and below later
