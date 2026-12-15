extends Control
# Главное меню: фон-аватарка (Чумной доктор), выбор режима, правила
var bg: TextureRect
var title: Label
var btn_surv: Button
var btn_hunt: Button
var btn_rules: Button
var rules_panel: Panel
var rules_label: Label

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	bg = TextureRect.new()
	bg.texture = load("res://assets/menu_bg.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# затемнение
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	title = Label.new()
	title.text = "PLAGUE  STATION"
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(0.8, 0.95, 0.85))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(340, 60)
	add_child(title)
	btn_surv = _btn("Играть за выжившего", Vector2(490, 300))
	btn_surv.pressed.connect(func():
		GameState.mode = "survivor"
		get_tree().change_scene_to_file("res://scenes/character_select.tscn"))
	btn_hunt = _btn("Играть за Чумного доктора", Vector2(490, 380))
	btn_hunt.pressed.connect(func():
		GameState.mode = "hunter"
		get_tree().change_scene_to_file("res://scenes/character_select.tscn"))
	btn_rules = _btn("Правила", Vector2(490, 460))
	btn_rules.pressed.connect(_toggle_rules)
	rules_panel = Panel.new()
	rules_panel.position = Vector2(190, 150)
	rules_panel.size = Vector2(900, 420)
	rules_panel.visible = false
	add_child(rules_panel)
	rules_label = Label.new()
	rules_label.text = """Правила:
• WASD — движение, мышь — камера, Ctrl — присед
• Q — чинить генератор (с проверкой навыка на ПРОБЕЛ)
• E — спасти с крюка, поднять/лечить, сесть на поезд; охотнику — поднять/повесить
• ПРОБЕЛ — опрокинуть паллету, перепрыгнуть паллету/окно; охотник ломает паллеты ПРОБЕЛОМ
• R, F, G, T — способности; ЛКМ — удар охотника
• Победа выживших: починить 5 из 7 генераторов и сесть на поезд (удерживать E 15 сек)
• На крюке 60 секунд; второе повешение — смерть
• Способности охотника: облако чумы, шприц, барьер «Изоляция», ультимейт «МОР»"""
	rules_label.position = Vector2(20, 20)
	rules_label.add_theme_font_size_override("font_size", 22)
	rules_panel.add_child(rules_label)

func _btn(text:String, pos:Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(300, 54)
	b.add_theme_font_size_override("font_size", 24)
	add_child(b)
	return b

func _toggle_rules():
	rules_panel.visible = not rules_panel.visible
