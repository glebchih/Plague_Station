extends Node3D
# Оркестратор матча: карта, генераторы у построек, 12 крюков, два режима, победа

var builders := {}
var survivors: Array = []
var hunter: Hunter = null
var generators: Array = []
var hooks: Array = []
var pallets: Array = []
var windows: Array = []
var trains: Array = []
var barriers: Array = []
var power := false
var gens_done := 0
var hud: CanvasLayer
var escape_count := 0
var match_over := false
var board_progress := 0.0
var board_target: Train = null

func _ready() -> void:
	add_to_group("match")
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.build_hud()
	var mb := preload("res://scripts/map_builder.gd").new()
	mb.match_node = self
	add_child(mb)
	mb.build()
	_place_generators()
	_place_hooks()
	_spawn_characters()
	hud.flash("Почините 5 из 7 генераторов!" if GameState.mode == "survivor" else "Не дайте выжившим починить 5 генераторов!", 3.0)

func _place_generators() -> void:
	# 7 генераторов строго у построек: 2 у вокзала, 1 у церкви, 3 у хижин, 1 у зоны кайта
	var spots := [
		Vector3(-14, 0, -12), Vector3(2, 0, -14),      # вокзал
		Vector3(31, 0, -12),                            # церковь
		Vector3(-36, 0, 24), Vector3(24, 0, 36), Vector3(-41, 0, -26),  # хижины
		Vector3(-30, 0, 9),                             # зона кайта
	]
	for pos in spots:
		var g := Generator.new()
		g.position = pos
		add_child(g)
		generators.append(g)

func _place_hooks() -> void:
	# 12 крюков: 2 у станции, 2 у кладбища, 6 у хижин, 2 в зонах кайта
	var spots := [
		Vector3(-16, 0, -8), Vector3(4, 0, -9),        # станция
		Vector3(-44, 0, 46), Vector3(-46, 0, 50),      # кладбище
		Vector3(-36, 0, 32), Vector3(-44, 0, 24),      # хижина 1
		Vector3(24, 0, 44), Vector3(16, 0, 44),        # хижина 2
		Vector3(-49, 0, -26), Vector3(-41, 0, -34),    # хижина 3
		Vector3(4, 0, 18), Vector3(34, 0, 9),          # зоны кайта
	]
	for pos in spots:
		var hk := Hook.new()
		hk.position = pos
		add_child(hk)
		hk.build()
		hooks.append(hk)

func _spawn_characters() -> void:
	if GameState.mode == "survivor":
		# игрок-выживший + 3 бота
		for i in 4:
			var s := Survivor.new()
			s.char_id = GameState.selected_character if i == 0 else (i if i < GameState.selected_character else (i + 1) % 4)
			s.is_bot = i > 0
			s.position = Vector3(-20 + i * 3, 1, 12)
			s.match_node = self
			add_child(s)
			survivors.append(s)
			if i == 0:
		# охотник-ИИ
		var h := HunterBot.new()
		h.is_bot = true
		h.position = Vector3(0, 1, -30)
		h.match_node = self
		add_child(h)
		hunter = h
		h.add_to_group("hunter")
	else:
		# игрок-охотник + 3 бота-выживших
		var h := Hunter.new()
		h.position = Vector3(0, 1, -30)
		add_child(h)
		hunter = h
		h.add_to_group("hunter")
		for i in 3:
			var s := preload("res://scripts/bot_survivor.gd").new()
			s.char_id = i
			s.is_bot = true
			s.position = Vector3(-20 + i * 3, 1, 12)
			s.match_node = self
			add_child(s)
			survivors.append(s)
	# неактивные боты-союзники при режиме охотника не нужны: survivors = 3 бота

func on_generator_done() -> void:
	gens_done += 1
	hud.flash("Генератор починен! (%d/5)" % gens_done)
	if gens_done >= 5 and not power:
		power = true
		AudioGen.sfx("siren")
		hud.flash("ЭЛЕКТРИЧЕСТВО! Поезд готов!", 4.0)
		for t in trains:
			t.set_ready()

func check_game_over() -> void:
	if match_over:
		return
	var alive := 0
	var escaped := 0
	for s in survivors:
		if s.dead:
			continue
		if s.state == "escaped":
			escaped += 1
		else:
			alive += 1
	if alive == 0:
		match_over = true
		hud.flash("ПОБЕДА ОХОТНИКА!" if true else "", 10.0)
		_end("ПОБЕДА ОХОТНИКА!")

func _end(text: String) -> void:
	match_over = true
	await get_tree().create_timer(4.0).timeout
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _process(delta: float) -> void:
	if match_over:
		return
	hud.hp_bar.value = survivors[0].hp if survivors.size() > 0 and GameState.mode == "survivor" else 10.0
	_check_input(delta)

func _check_input(delta: float) -> void:
	var s = survivors[0] if GameState.mode == "survivor" else null
	var h = hunter if GameState.mode == "hunter" else null
	if s and not s.dead:
		_survivor_input(delta, s)
	elif h and not h.is_bot:
		_hunter_input(delta, h)

func _survivor_input(delta: float, s: Survivor) -> void:
	# вращение камеры мышью
	var rel := Input.get_last_mouse_velocity()
	if rel.length() > 0:
		s.cam_pivot.rotate_y(-rel.x * 0.0001)
		s.cam_pitch = clamp(s.cam_pitch - rel.y * 0.0001, -1.2, 0.4)
		s.cam_pivot.rotation.x = s.cam_pitch
	# взаимодействие: ближайшая цель
	var best: Node3D = null
	var bd := 2.5
	for g in generators:
		if not g.done and s.global_position.distance_to(g.global_position) < 2.6:
			best = g; bd = s.global_position.distance_to(g.global_position)
	if best and Input.is_key_pressed(KEY_Q):
		if not s.state == "repair":
			s.state = "repair"
			hud.start_skill_check()
		best.repair(delta * 9.0 * s.gen_progress_gain, s)
		hud.show_prompt("Чините генератор... Q удерживать, ПРОБЕЛ — проверка навыка")
	elif not Input.is_key_pressed(KEY_Q):
		if s.state == "repair":
			s.state = "normal"
		# E — взаимодействие
		var e_target := _nearest_interact(s)
		if e_target:
			hud.show_prompt("E — " + e_target[1])
			if Input.is_key_pressed(KEY_E):
				_do_interact(s, e_target[0], delta)
		else:
			hud.show_prompt("")
	# ПРОБЕЛ: паллеты и окна
	if Input.is_key_pressed(KEY_SPACE):
		_space_action(s)
	# способности R/F/G/T
	_ability_keys(s, delta)

func _nearest_interact(s: Survivor) -> Array:
	# крюки (спасение), лежащие (подъём/лечение), поезда (побег)
	var best: Array = []
	var bd := 3.0
	for hk in hooks:
		if hk.survivor and not hk.survivor.dead:
			var d: float = hk.survivor.global_position.distance_to(s.global_position)
			if d < bd:
				bd = d; best = [hk.survivor, "спасти с крюка"]
	for o in survivors:
		if o != s and not o.dead and o.state == "downed":
			var d2: float = o.global_position.distance_to(s.global_position)
			if d2 < bd:
				bd = d2; best = [o, "поднять/лечить"]
	for t in trains:
		if t.ready_flag:
			var d3: float = t.global_position.distance_to(s.global_position)
			if d3 < bd + 2.0:
				bd = d3; best = [t, "сесть на поезд (15 сек)"]
	return best

func _do_interact(s: Survivor, target: Node3D, delta: float) -> void:
	if target is Train:
		board_progress += delta
		board_target = target
		hud.show_prompt("Посадка: %d%%" % int(board_progress / 15.0 * 100))
		if board_progress >= 15.0:
			s.state = "escaped"
			escape_count += 1
			board_progress = 0.0
			hud.flash("ПОБЕДА ВЫЖИВШИХ! Все сбежали!" if escape_count >= survivors.size() else "Сбежал выживший!", 4.0)
			if escape_count >= survivors.size():
				_end("ПОБЕДА ВЫЖИВШИХ!")
			else:
				check_game_over()
	elif target is Survivor:
		if target.state == "hooked":
			target.state = "normal"
			target.hook_timer = -1.0
			target.hp = 1.0
			AudioGen.sfx("check_good")
		elif target.state == "downed":
			target.heal(4.0)
			if target.hp >= 10.0:
				target.state = "normal"

func _space_action(s: Survivor) -> void:
	# опрокинуть паллету
	for p in pallets:
		if p.state == "standing" and s.global_position.distance_to(p.global_position) < 2.2:
			p.tip_over(s)
			return
	# перепрыгнуть упавшую паллету
	for p in pallets:
		if p.state == "fallen" and s.global_position.distance_to(p.global_position) < 1.8:
			var dir := (p.global_position - s.global_position).normalized()
			s.vault(p.global_position + dir * 2.2)
			return
	# перепрыгнуть окно
	for w in windows:
		if s.global_position.distance_to(w.global_position) < 1.8:
			var dir2 := (w.global_position - s.global_position).normalized()
			s.vault(w.global_position + dir2 * 2.4)
			return

func _ability_keys(s: Survivor, delta: float) -> void:
	var ab = GameState.characters[s.char_id]["abilities"]
	var keys := [KEY_R, KEY_F, KEY_G, KEY_T]
	for i in ab.size():
		if Input.is_key_pressed(keys[i]) and s.cds[i] <= 0.0:
			s.cds[i] = ab[i]["cd"]
			_apply_survivor_ability(s, i)
	# HUD
	hud._update_abilities(s.cds, ab)

func _apply_survivor_ability(s: Survivor, idx: int) -> void:
	var abil_name: String = GameState.characters[s.char_id]["abilities"][idx]["name"]
	hud.flash("Способность: " + abil_name)
	match abil_name:
		"Искра разума":
			for g in generators:
				if not g.done and g.global_position.distance_to(s.global_position) < 12.0:
					g.progress = min(g.progress + 12.0, 100.0)
		"Тахион":
			s.velocity += -s.transform.basis.z * 14.0
		"Поле искажения":
			if hunter:
				hunter.stun_t = max(hunter.stun_t, 3.0)
		"Релятивизм":
			for o in survivors:
				if o != s and not o.dead and o.state == "normal":
					s.global_position = o.global_position + Vector3(1, 0, 0)
					break
		"Отдача":
			if hunter:
				hunter.velocity += (hunter.global_position - s.global_position).normalized() * 12.0
		"Маятник":
			s.vault_t = -1.0  # сброс кулдауна окна
			s.gen_progress_gain = 1.0
		"Опора":
			s.shield = true
		"Разряд":
			if hunter and hunter.global_position.distance_to(s.global_position) < 8.0:
				hunter.stun_t = max(hunter.stun_t, 3.0)
				AudioGen.sfx("stun")
		"Цепь":
			for o in survivors:
				if o.global_position.distance_to(s.global_position) < 10.0:
					o.heal(3.0)
		"Электромагнит":
			if hunter:
				hunter.cds = [30.0, 30.0, 30.0, 30.0]
				hunter.stun_t = max(hunter.stun_t, 1.5)
		"Мимикрия":
			s.set_meta("mimicry", Time.get_ticks_msec() + 8000)
		"Инстинкт":
			s.set_meta("instinct", Time.get_ticks_msec() + 6000)
		"Регенерация":
			s.heal(6.0)

func _hunter_input(delta: float, h: Hunter) -> void:
	var rel := Input.get_last_mouse_velocity()
	if rel.length() > 0:
		h.cam_pivot.rotate_y(-rel.x * 0.0001)
	# ЛКМ — удар
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_hunter_swing(h)
	# E — поднять/повесить
	if Input.is_key_pressed(KEY_E):
		if h.state == "normal":
			for s in survivors:
				if s.state == "downed" and h.global_position.distance_to(s.global_position) < 2.0:
					h.carried = s; s.state = "carried"; h.state = "carry"
					AudioGen.sfx("hook")
					break
		elif h.carried:
			for hk in hooks:
				if hk.survivor == null and h.global_position.distance_to(hk.global_position) < 2.0:
					h.carried.hook_timer = 60.0
					h.carried.state = "hooked"
					h.carried.set_anim("hooked")
					h.carried.was_hooked = true
					hk.survivor = h.carried
					h.carried = null
					h.state = "normal"
					AudioGen.sfx("hook")
					break
	# Space — ломать паллеты
	if Input.is_key_pressed(KEY_SPACE):
		for p in pallets:
			if p.state == "fallen" and h.global_position.distance_to(p.global_position) < 2.0:
				p.break_pallet()
	# способности R/F/G/T охотника
	var keys := [KEY_R, KEY_F, KEY_G, KEY_T]
	var ab := [
		{"key": "R", "name": "Облако чумы", "cd": 20.0},
		{"key": "F", "name": "Шприц", "cd": 18.0},
		{"key": "G", "name": "Изоляция", "cd": 30.0},
		{"key": "T", "name": "МОР", "cd": 60.0},
	]
	for i in 4:
		if Input.is_key_pressed(keys[i]) and h.cds[i] <= 0.0:
			h.cds[i] = ab[i]["cd"]
			_apply_hunter_ability(h, ab[i]["name"])
	hud._update_abilities(h.cds, ab)

func _hunter_swing(h: Hunter) -> void:
	for s in survivors:
		if s.dead or s.state in ["hooked", "carried", "train", "escaped"]:
			continue
		if h.global_position.distance_to(s.global_position) < 2.4:
			s.take_damage(4)

func _apply_hunter_ability(h: Hunter, ab_name: String) -> void:
	hud.flash("Способность: " + ab_name)
	match ab_name:
		"Облако чумы":
			var area := Area3D.new()
			var cs := CollisionShape3D.new()
			var sph := SphereShape3D.new(); sph.radius = 4.0
			cs.shape = sph
			area.add_child(cs)
			area.position = h.global_position
			add_child(area)
			var vis := MeshInstance3D.new()
			var sm2 := SphereMesh.new(); sm2.radius = 4.0; sm2.height = 8.0
			vis.mesh = sm2
			var m := StandardMaterial3D.new(); m.albedo_color = Color(0.3, 0.8, 0.2, 0.3); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			vis.material_override = m
			area.add_child(vis)
			var tw := create_tween()
			tw.tween_interval(6.0)
			tw.tween_callback(area.queue_free)
			for s in survivors:
				if s.global_position.distance_to(h.global_position) < 4.0:
					s.hp = max(s.hp - 1.0, 0.0)
					if s.hp <= 0.0:
						s.take_damage(1)
		"Шприц":
			for s in survivors:
				if s.global_position.distance_to(h.global_position) < 20.0:
					# отложенный урон через 8 сек
					var tw := create_tween()
					tw.tween_interval(8.0)
					tw.tween_callback(func():
						if is_instance_valid(s) and not s.dead:
							s.take_damage(4))
					break
		"Изоляция":
			var b := Barrier.new()
			b.build()
			b.position = h.global_position + (-h.model.global_transform.basis.z if h.model else Vector3.FORWARD) * 3.0
			add_child(b)
			barriers.append(b)
		"МОР":
			AudioGen.sfx("mor")
			for s in survivors:
				s.hp = max(s.hp - 2.0, 0.0)
