extends Area2D

@export_file("*.tscn") var destination_room_path: String
@export var spawn_path: NodePath = ^"PlayerSpawn"

var activated := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	

func _on_body_entered(body):
	print("go to next room")
	
	if body.is_in_group("player"):
		body.current_state = body.player_states.TRANSITION
		body.player_anim.play("idle")
		
		var main = get_tree().get_first_node_in_group("rooms")
		main.call("change_room", load(destination_room_path), spawn_path, true)
		

func _process(delta: float) -> void:
	
	pass
