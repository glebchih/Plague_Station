extends CanvasLayer
# HUD: HP, способности с откатом, подсказки, проверка навыка, счётчик генераторов

var hp_bar: ProgressBar
var gen_label: Label
var prompt: Label
var msg: Label
var ability_labels: Array = []
var sc_panel: PanelContainer
var sc_needle: ColorRect
var sc_zone: ColorRect
var sc_active := false
var sc_angle := 0.0
var sc_zone_start := 0.0
var sc_zone_size := 0.55
var sc_speed := 4.5
var on_check_result: Callable

func build_hud() -> void:
	# HP
	var hp_panel := PanelContainer.new()
	hp_panel.position = Vector2(20, 20)
	add_child(hp_panel)
	hp_bar = ProgressBar.new()
	hp_bar.max_value = 10.0
	hp_bar.value = 10.0
	hp_bar.custom_minimum_size = Vector2(240, 26)
	hp_bar.show_percentage = false
	hp_bar.modulate = Color(0.9, 0.2, 0.2)
	hp_panel.add_child(hp_bar)

	gen_label = Label.new()
	gen_label.position = Vector2(20, 60)
	gen_label.add_theme_font_size_override("font_size", 22)
	add_child(gen_label)

	prompt = Label.new()
	prompt.position = Vector2(440, 620)
	prompt.add_theme_font_size_override("font_size", 20)
	prompt.add_theme_color_override("font_color", Color(0.9, 0.9, 0.6))
	add_child(prompt)

	msg = Label.new()
	msg.position = Vector2(440, 120)
	msg.add_theme_font_size_override("font_size", 26)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.custom_minimum_size = Vector2(400, 40)
	add_child(msg)

	# способности
	var char_data = GameState.characters[GameState.selected_character] if GameState.mode == "survivor" else null
	var keys := ["R", "F", "G", "T"] if char_data and char_data["abilities"].size() == 4 else ["R", "F", "G"]
	for i in keys.size():
		var l := Label.new()
		l.position = Vector2(1050 + i * 70, 620)
		l.add_theme_font_size_override("font_size", 24)
		add_child(l)
		ability_labels.append(l)
	_update_abilities([0.0, 0.0, 0.0, 0.0], char_data["abilities"] if char_data else [])

func _update_abilities(cds: Array, ab: Array) -> void:
	for i in ability_labels.size():
		if i < ab.size():
			var cd_text = "✓" if cds[i] <= 0.0 else str(int(cds[i]))
			ability_labels[i].text = "[" + ab[i]["key"] + "] " + cd_text

func show_prompt(t: String) -> void:
	prompt.text = t

func flash(t: String, dur := 2.0) -> void:
	msg.text = t
	var tw := create_tween()
	tw.tween_interval(dur)
	tw.tween_property(msg, "modulate:a", 0.0, 0.5)
	msg.modulate.a = 1.0

# Проверка навыка: круг, стрелка, зелёная зона
func start_skill_check() -> void:
	if sc_active:
		return
	sc_active = true
	sc_angle = -PI / 2
	sc_zone_start = rng_zone()
	sc_zone_size = rng.randf_range(0.5, 0.9)
	sc_speed = randf_range(4.0, 6.5)
	if sc_panel == null:
		sc_panel = PanelContainer.new()
		sc_panel.custom_minimum_size = Vector2(160, 160)
		sc_panel.position = Vector2(560, 300)
		add_child(sc_panel)
		sc_panel.visible = false
		# кольцо
		var ring := Control.new()
		sc_panel.add_child(ring)
		sc_zone = ColorRect.new()
		sc_zone.color = Color(0.2, 0.9, 0.3, 0.7)
		sc_zone.size = Vector2(8, 44)
		ring.add_child(sc_zone)
		sc_needle = ColorRect.new()
		sc_needle.color = Color(1, 1, 1)
		sc_needle.size = Vector2(4, 60)
		ring.add_child(sc_needle)
	sc_panel.visible = true
	sc_panel.modulate.a = 1.0

var rng := RandomNumberGenerator.new()

func rng_zone() -> float:
	return randf_range(-PI + 0.3, PI - 1.2)

func _process(delta: float) -> void:
	if sc_active and sc_panel:
		sc_angle += sc_speed * delta
		var r := 70.0
		var cx := 80.0; var cy := 80.0
		sc_needle.position = Vector2(cx + cos(sc_angle) * r - 2, cy + sin(sc_angle) * r - 30)
		sc_needle.rotation = sc_angle + PI / 2
		sc_zone.position = Vector2(cx + cos(sc_zone_start) * r - 4, cy + sin(sc_zone_start) * r - 22)
		sc_zone.rotation = sc_zone_start + PI / 2
		# автопровал, если проскочил
		var a := wrapf(sc_angle, -PI, PI)
		var zs := wrapf(sc_zone_start, -PI, PI)
		if a > zs + sc_zone_size + 0.15 and a > -PI + 0.2:
			stop_skill_check(false)

func try_skill_check() -> void:
	if not sc_active:
		return
	var a := wrapf(sc_angle, -PI, PI)
	var zs := wrapf(sc_zone_start, -PI, PI)
	stop_skill_check(a >= zs - 0.05 and a <= zs + sc_zone_size)

func stop_skill_check(success: bool) -> void:
	sc_active = false
	if sc_panel:
		sc_panel.visible = false
	AudioGen.sfx("check_good" if success else "check_bad")
	if on_check_result.is_valid():
		on_check_result.call(success)
