extends Control
## Placeholder world screen for Stage 1. The real 100x100 world arrives in Stage 2.

signal exit_requested

const UI := preload("res://client/ui/ui_kit.gd")

var world: Dictionary = {}


func _ready() -> void:
	name = "WorldScreen"
	UI.full_rect(self)
	add_child(UI.full_rect(UI.color_rect(Color(0.38, 0.72, 0.95))))
	var center := CenterContainer.new()
	add_child(UI.full_rect(center))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	center.add_child(col)

	var title := UI.label("World: " + str(world.get("name", "?")), 64, Color(1, 0.95, 0.6))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var info := "New world created!" if world.get("created", false) else "Welcome back!"
	var info_label := UI.label(info, 34)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(info_label)
	var soon := UI.label("The real world (blocks, walking, building) comes in Stage 2–4.", 26, Color(1, 1, 1, 0.8))
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(soon)

	var exit := UI.button("Exit World", UI.COLOR_RED, 34)
	exit.name = "ExitButton"
	exit.pressed.connect(func() -> void: exit_requested.emit())
	col.add_child(exit)
