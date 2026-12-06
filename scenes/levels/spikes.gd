extends TileMapLayer

@onready var player = get_tree().get_first_node_in_group("player")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	
	var tile_position := local_to_map(to_local(player.global_position))
	print("tile position: ", tile_position)
	var tile_data := get_cell_tile_data(tile_position)
	print("tile data: ", tile_data)
	
	if tile_data == null:
		return
	
	if tile_data.get_custom_data("spikes"):
		player.current_state = player.player_states.TRANSITION
		player.player_anim.play("death")
		print("touching spikes")
		
		var main = get_tree().get_first_node_in_group("rooms")
		await main.call("fade_in", 0.2)
		player.current_state = player.player_states.DEAD
		
		main.call("fade_out", 0.4)
		
		return
