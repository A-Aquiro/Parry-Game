extends Node2D

var line_position: PackedVector2Array = [] 
var currently_drawing: bool = false
var line_length := 0.0
var draw_time := 1 # max time to draw in seconds

@onready var player := $"../Player"
@onready var line := $Line
@onready var draw_timer := $Timer

signal drawing_done(direction: String)

func _ready() -> void:
	line.hide()
	draw_timer.wait_time = draw_time 
	draw_timer.timeout.connect(finish_draw)

func _process(delta: float) -> void:
	if currently_drawing and player.current_state != player.player_states.PREATTACK:
		end_draw()

func _unhandled_input(event: InputEvent) -> void:
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					start_draw()
				elif currently_drawing:
					finish_draw()

	elif event is InputEventMouseMotion and currently_drawing:
		record_stroke(get_global_mouse_position())

func start_draw():
	if not player.drawing():
		return
	
	currently_drawing = true
	
	line_position.clear()
	line_position.append(get_global_mouse_position())
	line_length = 0.0
	line.clear_points()
	line.add_point(line.to_local(line_position[0]))
	line.show()
	draw_timer.start()
	

func finish_draw():
	if not currently_drawing:
		return
	
	currently_drawing = false
	draw_timer.stop()
	line.clear_points()
	line.hide()
	
	var direction := attack_direction()
	
	if direction == "invalid":
		player.end_draw()
		return
	
	player.set_current_attack(direction, line_position)
	line_position.clear()
	line_length = 0.0

func end_draw():
	currently_drawing = false
	draw_timer.stop()
	line_position.clear()
	line_length = 0.0
	line.clear_points()
	line.hide()
	player.end_draw()

func record_stroke(mouse_position: Vector2):
	var last := line_position[line_position.size() -1]
	var distance := mouse_position.distance_to(last)
	
	if distance < 3.0: # max length of line
		return
	
	var left: float = player.max_draw_length - (player.global_position.distance_to(line_position[0]) + line_length)
	
	if distance >= left:
		
		if left > 0.0:
			line_position.append(last + (mouse_position - last).normalized() * left)
		finish_draw()
		return
	
	line_length += distance
	line_position.append(mouse_position)
	line.add_point(line.to_local(mouse_position))

func _draw() -> void:
	if currently_drawing == false:
		line.hide()
	if currently_drawing == true:
		line.show()

func attack_direction() -> String:

	if line_position.size() < 2:
		return "invalid";

	var movement = line_position[-1] - line_position[0]

	if movement.length() < 30:
		return "invalid";

	if abs(movement.x) > abs(movement.y):
	
		if movement.x > 0:
			return "right";
		else:
			return "left";

	else:

		if movement.y > 0:
			return "down";
		else:
			return "up";
