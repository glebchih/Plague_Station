extends Control

var panel: PanelContainer
var rules_panel: PanelContainer
var mode_survivor: Button
var mode_hunter: Button

func _ready() -> void:
	# Фон — фото Чумного доктора
	var bg := TextureRect.new()
	bg.texture = load("res://assets/menu_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.custom_minimum_size = Vector2(520, 0)
	vb.position = Vector2(get_viewport_rect().size.x / 2 - 260, 90)
	add_child(vb)

	var title := Label.new()
	title.text = "P L A G U E   S T A T I O N"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.75, 0.85, 0.70))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := Label.new()
	sub.text = "Мёртвая станция ждёт"
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.6, 0.7, 0.6))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	vb.add_child(HSeparator.new())

	mode_survivor = _mode_btn("Играть ЗА ВЫЖИВШЕГО (с командой ИИ)")
	mode_survivor.pressed.connect(func(): GameState.mode = "survivor"; get_tree().change_scene_to_file("res://scenes/character_select.tscn"))
	vb.add_child(mode_survivor)
	mode_hunter = _mode_btn("Играть ЗА ЧУМНОГО ДОКТОРА (боты-выжившие)")
	mode_hunter.pressed.connect(func(): GameState.mode = "hunter"; get_tree().change_scene_to_file("res://scenes/match.tscn"))
	vb.add_child(mode_hunter)

	var rules := _btn("Правила")
	rules.pressed.connect(func(): rules_panel.visible = true)
	vb.add_child(rules)

	rules_panel = PanelContainer.new()
	rules_panel.visible = false
	rules_panel.set_anchors_preset(Control.PRESET_CENTER)
	rules_panel.custom_minimum_size = Vector2(700, 0)
	add_child(rules_panel)
	var rl := Label.new()
	rl.text = """ПРАВИЛА

• Выжившие: почините 5 из 7 генераторов. Генераторы стоят у построек.
• После 5 генераторов включится электричество — поезда готовы.
• Сядьте на поезд (удерживайте E 15 сек), чтобы сбежать.
• Удар охотника — минус 4 HP. При 0 HP вы падаете.
• Охотник несёт вас на крюк. У команды 60 сек на спасение (E).
• Второе повешение — смерть персонажа.
• WASD — движение, мышь — камера, Ctrl — присед.
• Q — чинить генератор. E — взаимодействие (спасение, лечение, поезд).
• ПРОБЕЛ — опрокинуть паллету / перепрыгнуть паллету или окно.
  (Охотник ломает паллеты ПРОБЕЛОМ.)
• R, F, G, T — способности персонажа.
• Следите за проверкой навыка: ПРОБЕЛ, когда стрелка в зелёной зоне!
• Спрятаться можно присев за препятствием.

Управление охотника: ЛКМ — удар, E — поднять/повесить,
ПРОБЕЛ — сломать паллету, R/F/G/T — способности."""
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rl.add_theme_font_size_override("font_size", 16)
	rules_panel.add_child(rl)

func _btn(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(520, 48)
	b.add_theme_font_size_override("font_size", 20)
	return b

func _mode_btn(t: String) -> Button:
	var b := _btn(t)
	b.add_theme_color_override("font_color", Color(0.9, 0.9, 0.75))
	return b
