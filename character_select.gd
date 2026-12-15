extends Control
# Экран выбора персонажа: 4 карточки со способностями
var cards: Array = []
var start_btn: Button
var back_btn: Button
var title: Label

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	title = Label.new()
	title.text = "Выбор персонажа"
	title.add_theme_font_size_override("font_size", 40)
	title.position = Vector2(480, 30)
	add_child(title)
	for i in 4:
		var card := Panel.new()
		card.position = Vector2(60 + i*300, 100)
		card.size = Vector2(280, 400)
		add_child(card)
		var c = GameState.chars[i]
		var name_l := Label.new()
		name_l.text = c["name"]
		name_l.position = Vector2(20, 15)
		name_l.add_theme_font_size_override("font_size", 24)
		card.add_child(name_l)
		var desc := Label.new()
		desc.text = c["desc"]
		desc.position = Vector2(20, 55)
		desc.size = Vector2(240, 60)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 18)
		card.add_child(desc)
		var abil := Label.new()
		var txt := ""
		for a in c["abilities"]:
			txt += a["key"] + " — " + a["name"] + "\n" + a["desc"] + "\n\n"
		abil.text = txt
		abil.position = Vector2(20, 120)
		abil.size = Vector2(245, 270)
		abil.add_theme_font_size_override("font_size", 15)
		card.add_child(abil)
		var sel := Button.new()
		sel.text = "Выбрать"
		sel.position = Vector2(70, 350)
		sel.size = Vector2(140, 40)
		card.add_child(sel)
		var idx := i
		sel.pressed.connect(func():
			GameState.selected = idx
			_highlight())
		cards.append(card)
	_highlight()
	# в режиме охотника выбор не нужен
	if GameState.mode == "hunter":
		for c2 in cards: c2.visible = false
		GameState.selected = 0
		title.text = "Вы играете за Чумного доктора"
	start_btn = Button.new()
	start_btn.text = "В БОЙ!"
	start_btn.position = Vector2(540, 540)
	start_btn.size = Vector2(200, 60)
	start_btn.add_theme_font_size_override("font_size", 28)
	start_btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/match.tscn"))
	add_child(start_btn)
	back_btn = Button.new()
	back_btn.text = "Назад"
	back_btn.position = Vector2(60, 540)
	back_btn.size = Vector2(140, 50)
	back_btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	add_child(back_btn)

func _highlight():
	for i in 4:
		var pnl: Panel = cards[i]
		pnl.modulate = Color(1,1,1) if i == GameState.selected else Color(0.6,0.6,0.6)
