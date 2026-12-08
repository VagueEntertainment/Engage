extends Panel

## One cell of a sea grid: empty space, an asteroid (blocked), part of a ship, a hit or a miss, and the target.

signal picked(cell:int)
signal hovered(cell:int)

const ASTEROID = Color(0.45, 0.35, 0.3, 0.9)

var cell := 0
var blocked := false

func load_cell(i:int, is_blocked:bool) -> void:
	cell = i
	blocked = is_blocked
	%Ship.visible = blocked
	%Ship.color = ASTEROID
	%Hit.hide()
	%Miss.hide()
	%Target.hide()
	tooltip_text = "Asteroids: nothing sits or flies here" if blocked else ""

## color: a ship's colour, or null for none.
func set_ship(color) -> void:
	if blocked:
		return
	%Ship.visible = color is Color
	if color is Color:
		%Ship.color = color

## result: "hit", "miss" or "".
func set_shot(result:String) -> void:
	%Hit.visible = result == "hit"
	%Miss.visible = result == "miss"

func set_target(on:bool) -> void:
	%Target.visible = on

func _on_gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(cell)

func _on_mouse_entered() -> void:
	hovered.emit(cell)
