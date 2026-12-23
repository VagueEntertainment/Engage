extends "res://components/frame_panel.gd"

## Legacy DamageCounters panel: six green blocks in a row over black, between the frame brackets.

const BAR_COUNT := 6

func _init() -> void:
	pad_h = 16.0
	pad_v = 5.0
	inset = 0.18

func _ready() -> void:
	_build()
	super._ready()

func _build() -> void:
	var back := ColorRect.new()
	back.name = "Back"
	back.color = Color.BLACK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var bars := HBoxContainer.new()
	bars.name = "Bars"
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_theme_constant_override("separation", 6)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bars)
	for i in BAR_COUNT:
		var bar := ColorRect.new()
		bar.color = Color(0.05, 0.75, 0.15)
		bar.custom_minimum_size = Vector2(24, 10)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars.add_child(bar)
