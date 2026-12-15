extends CanvasLayer
class_name HUD
# HUD: HP, генераторы, способности, подсказки, проверка навыка
var hp_bar: ProgressBar
var gens_label: Label
var msg_label: Label
var ability_labels: Array = []
var player: Node3D
# проверка навыка
var skill_active := false
var skill_pos := 0.0
var skill_zone_start := 0.0
var skill_zone_len := 0.25
var skill_speed := 1.4
var skill_target: Node = null
var skill_panel: Panel
var skill_arrow: ColorRect
var skill_zone: ColorRect

func _ready():
	add_to_group("hud")
	# HP
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(30, 660)
	hp_bar.size = Vector2(250, 26)
	hp_bar.max_value = 8
	hp_bar.value = 8
	hp_bar.show_percentage = false
	add_child(hp_bar)
	# генераторы
	gens_label = Label.new()
	gens_label.position = Vector2(30, 20)
	gens_label.add_theme_font_size_override("font_size", 26)
	add_child(gens_label)
	# сообщение
	msg_label = Label.new()
	msg_label.position = Vector2(440, 90)
	msg_label.add_theme_font_size_override("font_size", 30)
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(msg_label)
	# способности R F G T
	for i in 4:
		var l := Label.new()
		l.position = Vector2(1000 + i*60, 640)
		l.add_theme_font_size_override("font_size", 22)
		add_child(l)
		ability_labels.append(l)
	# панель проверки навыка
	skill_panel = Panel.new()
	skill_panel.position = Vector2(490, 400)
	skill_panel.size = Vector2(300, 40)
	add_child(skill_panel)
	skill_zone = ColorRect.new()
	skill_zone.color = Color(0.2, 0.9, 0.3, 0.7)
	skill_zone.size = Vector2(60, 40)
	skill_panel.add_child(skill_zone)
	skill_arrow = ColorRect.new()
	skill_arrow.color = Color(1, 1, 1)
	skill_arrow.size = Vector2(6, 40)
	skill_panel.add_child(skill_arrow)
	skill_panel.visible = false

func _process(dt):
	var m = get_tree().get_first_node_in_group("match")
	if m:
		gens_label.text = "Генераторы: %d / %d" % [m.gens_done, m.GENS_TOTAL]
	if player and is_instance_valid(player) and "hp" in player:
		hp_bar.value = player.hp
		for i in 4:
			var cd: float = player.cooldowns[i]
			var maxcd: float = GameState.cur_char()["abilities"][i]["cd"] if player.is_local else 30.0
			ability_labels[i].text = ["R","F","G","T"][i] + (" готово" if cd <= 0 else " %.0f" % cd)
	if skill_active:
		skill_pos += skill_speed * dt
		if skill_pos > 1.0:
			skill_close(false)
		skill_arrow.position.x = skill_pos * 294

func show_skill_check(target:Node):
	if skill_active: return
	skill_active = true
	skill_target = target
	skill_pos = 0.0
	skill_zone_start = randf_range(0.2, 0.6)
	skill_zone_len = 0.25
	skill_zone.position.x = skill_zone_start * 300
	skill_zone.size.x = skill_zone_len * 300
	skill_panel.visible = true

func skill_close(ok:bool):
	skill_active = false
	skill_panel.visible = false
	if skill_target and is_instance_valid(skill_target) and skill_target.has_method("skill_check_result"):
		skill_target.skill_check_result(ok)
	skill_target = null

func _input(event):
	if skill_active and event is InputEventKey and event.pressed and event.physical_keycode == KEY_SPACE:
		var ok := skill_pos >= skill_zone_start and skill_pos <= skill_zone_start + skill_zone_len
		skill_close(ok)

func show_msg(text:String, dur:=2.5):
	msg_label.text = text
	var t := get_tree().create_timer(dur)
	t.timeout.connect(func(): if msg_label.text == text: msg_label.text = "")
