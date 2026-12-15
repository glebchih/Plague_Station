extends Node3D
class_name Match
# Оркестратор матча: 7 генераторов (5 для победы), 12 крюков, два режима
const GENS_TOTAL := 7
const GENS_TO_WIN := 5
var gens_done := 0
var survivors: Array = []
var player: Node3D
var hud: HUD
var map: MapBuilder
var over := false
var timer := 0.0

func _ready():
	add_to_group("match")
	map = MapBuilder.new()
	add_child(map)
	hud = HUD.new()
	add_child(hud)
	spawn_everyone()

func spawn_everyone():
	# выжившие
	var spawn_points := [Vector3(0, 0.2, 42), Vector3(-8, 0.2, 42), Vector3(8, 0.2, 42), Vector3(-16, 0.2, 40)]
	if GameState.mode == "survivor":
		for i in 4:
			var s := Survivor.new()
			s.char_idx = GameState.selected if i == 0 else i
			s.is_local = (i == 0)
			if i == 0:
				s.set_script(load("res://scripts/survivor.gd"))
			else:
				s.set_script(load("res://scripts/bot_survivor.gd"))
			add_child(s)
			s.global_position = spawn_points[i]
			s.gen = self
			survivors.append(s)
			if i == 0: player = s; hud.player = s
		# охотник-ИИ
		var h := HunterBot.new()
		add_child(h)
		h.global_position = Vector3(0, 0.2, -40)
		h.gen = self
	else:
		# игрок — охотник
		var h2 := Hunter.new()
		add_child(h2)
		h2.global_position = Vector3(0, 0.2, -40)
		h2.gen = self
		player = h2; hud.player = h2
		for i in 3:
			var s2 := BotSurvivor.new()
			s2.char_idx = i + 1 if i < 3 else 0
			add_child(s2)
			s2.global_position = spawn_points[i]
			s2.gen = self
			survivors.append(s2)

func on_gen_done():
	gens_done += 1
	if gens_done >= GENS_TO_WIN:
		for t in get_tree().get_nodes_in_group("trains"):
			t.set_ready(true)
		hud.show_msg("ЭЛЕКТРИЧЕСТВО ВКЛЮЧЕНО! Поезд готов — удерживайте E у вагона!", 6.0)

func check_end():
	if over: return
	# победа охотника: все выжившие мертвы
	var alive := 0
	var escaped := 0
	for s in survivors:
		if is_instance_valid(s):
			if s.state != s.State.DEAD: alive += 1
			if s.state == s.State.ESCAPED: escaped += 1
	if alive == 0:
		over = true
		if escaped >= 1:
			hud.show_msg("ПОБЕДА ВЫЖИВШИХ! Уехало: %d" % escaped, 10.0)
		else:
			hud.show_msg("ПОБЕДА ОХОТНИКА!", 10.0)
		end_game()

func _process(dt):
	timer += dt
	if over: return
	for s in survivors:
		if is_instance_valid(s) and s.state == s.State.ESCAPED:
			pass
	if int(timer*2) % 4 == 0:
		check_end()
	# сердцебиение для выжившего
	if player and is_instance_valid(player) and player is Survivor:
		var h := get_tree().get_first_node_in_group("hunter")
		if h:
			var d: float = player.global_position.distance_to(h.global_position)
			if d < 20 and randf() < dt * clamp(2.0 - d/10, 0.2, 2.0):
				AudioGen.play("heartbeat", self)

func end_game():
	await get_tree().create_timer(4.0).timeout
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
