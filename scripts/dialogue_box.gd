class_name DialogueBox
extends CanvasLayer

signal dialogue_finished
signal choice_selected(next_node_id: String)
signal advance_requested

var is_open: bool = false
var _choices: Array = []

@onready var root_control: Control = $Root
@onready var card: PanelContainer = $Root/Card
@onready var speaker_label: Label = $Root/Card/Margin/VBox/Header/SpeakerBadge/SpeakerMargin/SpeakerLabel
@onready var body_label: Label = $Root/Card/Margin/VBox/BodyLabel
@onready var choices_box: VBoxContainer = $Root/Card/Margin/VBox/ChoicesBox
@onready var hint_label: Label = $Root/Card/Margin/VBox/FooterHint


func _ready() -> void:
	_apply_comic_theme()
	hide_dialogue()


func _apply_comic_theme() -> void:
	# Gen 5 comic speech bubble look: warm cream card with crisp dark brown outline
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#f6eedb")
	card_style.border_color = Color("#221914")
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(18)
	card_style.shadow_color = Color(0.06, 0.05, 0.04, 0.35)
	card_style.shadow_size = 6
	card_style.shadow_offset = Vector2(3, 4)
	card.add_theme_stylebox_override("panel", card_style)

	var badge: PanelContainer = $Root/Card/Margin/VBox/Header/SpeakerBadge
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#221914")
	badge_style.set_corner_radius_all(10)
	badge.add_theme_stylebox_override("panel", badge_style)

	speaker_label.add_theme_color_override("font_color", Color("#56e8f5"))
	speaker_label.add_theme_font_size_override("font_size", 18)

	body_label.add_theme_color_override("font_color", Color("#1e1612"))
	body_label.add_theme_font_size_override("font_size", 20)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	hint_label.add_theme_color_override("font_color", Color("#6c5947"))
	hint_label.add_theme_font_size_override("font_size", 14)


func show_node(node_data: Dictionary) -> void:
	is_open = true
	root_control.visible = true
	speaker_label.text = String(node_data.get("speaker", "Dr.Zone"))
	body_label.text = String(node_data.get("text", ""))

	# Clear previous choice buttons cleanly
	for child in choices_box.get_children():
		child.queue_free()

	_choices = node_data.get("choices", [])
	if _choices.size() > 0:
		choices_box.visible = true
		hint_label.text = "Velg med mus eller tast 1–%d" % _choices.size()
		for idx in range(_choices.size()):
			var choice: Dictionary = _choices[idx]
			var btn := Button.new()
			btn.text = "%d. %s" % [idx + 1, String(choice.get("label", ""))]
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.custom_minimum_size = Vector2(0, 38)
			_style_choice_button(btn)
			var next_id := String(choice.get("next", ""))
			btn.pressed.connect(func(): emit_signal("choice_selected", next_id))
			choices_box.add_child(btn)
	else:
		choices_box.visible = false
		hint_label.text = "[E / Mellomrom / Enter] Videre"


func _style_choice_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#e8dcc2")
	normal.border_color = Color("#3a2b20")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(8)

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color("#d7e9ee")
	hover.border_color = Color("#1d5868")
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(10)
	hover.set_content_margin_all(8)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Color("#1e1612"))
	btn.add_theme_color_override("font_hover_color", Color("#12313b"))
	btn.add_theme_font_size_override("font_size", 17)


func hide_dialogue() -> void:
	is_open = false
	_choices = []
	root_control.visible = false
	emit_signal("dialogue_finished")


func trigger_choice_index(index: int) -> bool:
	if not is_open or index < 0 or index >= _choices.size():
		return false
	var next_id := String(_choices[index].get("next", ""))
	emit_signal("choice_selected", next_id)
	return true


func has_choices() -> bool:
	return _choices.size() > 0


func get_card_rect() -> Rect2:
	return card.get_global_rect()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if _choices.size() > 0:
			if event.keycode == KEY_1:
				trigger_choice_index(0)
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_2:
				trigger_choice_index(1)
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_3:
				trigger_choice_index(2)
				get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact") or event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			emit_signal("advance_requested")
			get_viewport().set_input_as_handled()
