extends Control

var idx := 0
var card_names := ["Эйнштейн", "Ньютон", "Тесла", "Дарвин"]
var info: RichTextLabel
var name_lbl: Label
var passive_lbl: Label

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.custom_minimum_size = Vector2(760, 0)
	vb.position = Vector2(get_viewport_rect().size.x / 2 - 380, 40)
	add_child(vb)
	var t := Label.new()
	t.text = "ВЫБОР ВЫЖИВШЕГО"
	t.add_theme_font_size_override("font_size", 32)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	var prev := Button.new(); prev.text = "  <  "
	prev.pressed.connect(func(): idx = (idx + 3) % 4; _update())
	hb.add_child(prev)
	for i in 4:
		var b := Button.new()
		b.text = card_names[i]
		b.custom_minimum_size = Vector2(150, 56)
		b.add_theme_font_size_override("font_size", 18)
		var j := i
		b.pressed.connect(func(): idx = j; _update())
		hb.add_child(b)
	var nxt := Button.new(); nxt.text = "  >  "
	nxt.pressed.connect(func(): idx = (idx + 1) % 4; _update())
	hb.add_child(nxt)

	name_lbl = Label.new(); name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 28)
	vb.add_child(name_lbl)
	passive_lbl = Label.new(); passive_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	passive_lbl.add_theme_font_size_override("font_size", 16)
	passive_lbl.add_theme_color_override("font_color", Color(0.7, 0.8, 0.7))
	vb.add_child(passive_lbl)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.custom_minimum_size = Vector2(760, 220)
	vb.add_child(info)

	var go := Button.new()
	go.text = "В БОЙ!"
	go.custom_minimum_size = Vector2(300, 56)
	go.add_theme_font_size_override("font_size", 24)
	go.pressed.connect(func():
		GameState.selected_character = idx
		get_tree().change_scene_to_file("res://scenes/match.tscn"))
	var wrap := CenterContainer.new(); wrap.add_child(go)
	vb.add_child(wrap)
	_update()

func _update() -> void:
	var c = GameState.characters[idx]
	name_lbl.text = c["name"]
	name_lbl.add_theme_color_override("font_color", c["color"])
	passive_lbl.text = "Пассивно: " + c["passive"]
	var txt := ""
	for a in c["abilities"]:
		txt += "[color=#aaffaa][b]" + a["key"] + "[/b] — " + a["name"] + "[/color]\n" + a["desc"] + "\n\n"
	info.text = txt
