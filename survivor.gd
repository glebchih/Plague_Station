extends CharacterBody3D
class_name Survivor
# Выживший: WASD, Ctrl-присед, Q-починка, E-взаимодействие, Space-паллета/окно, R/F/G/T-способности

signal died
signal escaped_sig
signal downed_sig

enum State {NORMAL, DOWNED, CARRIED, HOOKED, DEAD, ESCAPED}
var state:int = State.NORMAL
var hp := 8
var char_idx := 0
var is_local := false
var cooldowns := [0.0,0.0,0.0,0.0]
var cam: Camera3D
var yaw := 0.0
var pitch := -0.3
var crouching := false
var hooked_hook: Node3D = null
var carried_by: Node3D = null
var repairing: Node3D = null
var repair_time := 0.0
var walk_phase := 0.0
var anim_time := 0.0
var invisible_timer := 0.0
var speedup_timer := 0.0
var inertia_timer := 0.0
var regen_timer := 0.0
var grav_dir := Vector3.ZERO
var gen: Node3D # ссылка на GameGen контроллер матча
var parts := {} # части тела для анимации
var billboard: Label3D
var hook_timer := 60.0
var gravity := 18.0

func _ready():
	add_to_group("survivors")
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35; cap.height = 1.7
	cs.shape = cap
	add_child(cs)
	build_model()
	if is_local:
		cam = Camera3D.new()
		cam.fov = 75
		add_child(cam)
		cam.position = Vector3(0, 2.2, -3.2)
		cam.rotation.x = 0.25
		cam.current = true
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	# табличка с именем
	billboard = Label3D.new()
	billboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	billboard.position = Vector3(0, 2.3, 0)
	billboard.font_size = 40
	billboard.pixel_size = 0.004
	add_child(billboard)

func build_model():
	var c = GameState.cur_char() if is_local else GameState.chars[char_idx]
	var suit: Color = c["color"]
	var skin := Color(0.85, 0.68, 0.55)
	var body := Node3D.new()
	add_child(body)
	parts["body"] = body
	# ноги
	for i in 2:
		var leg := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.16, 0.8, 0.16)
		leg.mesh = bm
		leg.material_override = TextureGen.mat("cloth", 0.95)
		leg.position = Vector3(0.12 if i==0 else -0.12, 0.4, 0)
		body.add_child(leg)
		parts["leg"+str(i)] = leg
	# ботинки (чёрные)
	for i in 2:
		var sh := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.18, 0.1, 0.28)
		sh.mesh = bm; sh.material_override = TextureGen.mat("metal", 0.8)
		sh.position = Vector3(0.12 if i==0 else -0.12, 0.05, 0.05)
		body.add_child(sh)
	# торс: пиджак тёмный
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new(); tm.size = Vector3(0.5, 0.65, 0.28)
	torso.mesh = tm
	torso.material_override = TextureGen.mat("cloth", 0.95)
	torso.position.y = 1.15
	body.add_child(torso)
	parts["torso"] = torso
	# жилет (серый, светлей) с пуговицами
	var vest := MeshInstance3D.new()
	var vm := BoxMesh.new(); vm.size = Vector3(0.42, 0.5, 0.06)
	vest.mesh = vm
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.45, 0.47, 0.5)
	vest.material_override = vmat
	vest.position = Vector3(0, 1.13, 0.14)
	body.add_child(vest)
	for r in 2:
		for col in 2:
			var btn := MeshInstance3D.new()
			var s := SphereMesh.new(); s.radius = 0.02; s.height = 0.02
			btn.mesh = s
			var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.9,0.9,0.95); bmat.metallic = 0.8
			btn.material_override = bmat
			btn.position = Vector3(0.06 - 0.12*col, 1.25 - 0.15*r, 0.18)
			body.add_child(btn)
	# галстук (бордовый)
	var tie := MeshInstance3D.new()
	var tim := BoxMesh.new(); tim.size = Vector3(0.06, 0.35, 0.02)
	tie.mesh = tim
	var tmat := StandardMaterial3D.new(); tmat.albedo_color = Color(0.45, 0.1, 0.12)
	tie.material_override = tmat
	tie.position = Vector3(0, 1.22, 0.16)
	body.add_child(tie)
	# руки
	for i in 2:
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new(); am.size = Vector3(0.13, 0.6, 0.13)
		arm.mesh = am
		arm.material_override = TextureGen.mat("cloth", 0.95)
		arm.position = Vector3(0.31 if i==0 else -0.31, 1.15, 0)
		body.add_child(arm)
		parts["arm"+str(i)] = arm
	# шея + голова
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new(); hm.radius = 0.16; hm.height = 0.32
	head.mesh = hm
	head.material_override = _skin(skin)
	head.position.y = 1.62
	body.add_child(head)
	parts["head"] = head
	# волосы (тёмные, короткие)
	var hair := MeshInstance3D.new()
	var haim := SphereMesh.new(); haim.radius = 0.17; haim.height = 0.3
	hair.mesh = haim
	var hmat := StandardMaterial3D.new(); hmat.albedo_color = Color(0.12, 0.1, 0.09)
	hair.material_override = hmat
	hair.position = Vector3(0, 1.68, -0.02)
	body.add_child(hair)
	# усы (у Эйнштейна — большие)
	var mus := MeshInstance3D.new()
	var mm := BoxMesh.new(); mm.size = Vector3(0.14, 0.03, 0.04)
	mus.mesh = mm
	mus.material_override = hmat
	mus.position = Vector3(0, 1.58, 0.14)
	body.add_child(mus)
	if not is_local:
		billboard.text = c["name"]

func _skin(col:Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 0.8
	return m

func _physics_process(dt):
	anim_time += dt
	match state:
		State.NORMAL:
			_move(dt)
			_interactions(dt)
			_abilities(dt)
			if regen_timer > 0:
				regen_timer -= dt
				hp = mini(hp + 1, 8)
		State.DOWNED:
			velocity = Vector3.ZERO
			parts["body"].rotation.x = -PI/2 * 0.9
		State.CARRIED:
			if carried_by: global_position = carried_by.global_position + Vector3(0, 1.6, 0)
		State.HOOKED:
			velocity = Vector3.ZERO
			hook_timer -= dt
			if hook_timer <= 0: die()
		State.DEAD, State.ESCAPED:
			visible = false
	for i in 4:
		cooldowns[i] = maxf(0, cooldowns[i]-dt)
	if invisible_timer > 0: invisible_timer -= dt
	if speedup_timer > 0: speedup_timer -= dt
	if inertia_timer > 0: inertia_timer -= dt
	move_and_slide()

func _move(dt):
	var input := Vector2.ZERO
	if is_local:
		if Input.is_key_pressed(KEY_W): input.y -= 1
		if Input.is_key_pressed(KEY_S): input.y += 1
		if Input.is_key_pressed(KEY_A): input.x -= 1
		if Input.is_key_pressed(KEY_D): input.x += 1
		if Input.is_action_just_pressed("crouch"):
			crouching = not crouching
			parts["body"].scale.y = 0.65 if crouching else 1.0
	var speed := 4.5
	if crouching: speed = 2.2
	if speedup_timer > 0: speed *= 1.5
	if repairing: speed = 0
	var fwd := Vector3(sin(yaw), 0, cos(yaw)).normalized()
	var right := Vector3(fwd.z, 0, -fwd.x)
	velocity.y -= gravity*dt
	if is_local:
		var dir := (right * input.x - fwd * input.y).normalized() * speed
		velocity.x = dir.x
		velocity.z = dir.z
	else:
		velocity.x *= 1.0
		velocity.z *= 1.0
	# мышь
	if is_local:
		yaw -= get_viewport().get_mouse_position().x * 0.0 # мышь через _input
	move_and_slide()
	# анимация походки
	var moving := input.length() > 0.1
	if moving:
		walk_phase += dt * 8
		parts["leg0"].rotation.x = sin(walk_phase) * 0.5
		parts["leg1"].rotation.x = -sin(walk_phase) * 0.5
		parts["arm0"].rotation.x = -sin(walk_phase) * 0.4
		parts["arm1"].rotation.x = sin(walk_phase) * 0.4
	else:
		for k in ["leg0","leg1","arm0","arm1"]:
			parts[k].rotation.x = lerp(parts[k].rotation.x, 0.0, dt*8)
	# дрожь рук при починке
	if repairing:
		parts["arm0"].rotation.x = -1.2 + sin(anim_time*30)*0.1
		parts["arm1"].rotation.x = -1.2 - sin(anim_time*30)*0.1

func _input(event):
	if not is_local or state != State.NORMAL: return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0025
		pitch = clamp(pitch - event.relative.y*0.002, -1.2, 0.6)
		parts["body"].rotation.y = yaw + PI
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pass

func _interactions(dt):
	# Q — починка
	if repairing:
		repairing.repair(dt * (1.0 if is_local else 0.0))
		if is_local and randf() < dt*0.4:
			hud_skill_check()
	# Проверка нажатий
	if not is_local: return
	if Input.is_action_just_pressed("repair"):
		var g := _nearest("generators", 2.8)
		if g: repairing = g
	elif Input.is_key_pressed(KEY_Q) == false and repairing:
		repairing = null
	if Input.is_action_just_pressed("interact"):
		_do_interact()
	if Input.is_action_just_pressed("action_space"):
		_do_space()

func hud_skill_check():
	var hud = get_tree().get_first_node_in_group("hud")
	if hud: hud.show_skill_check(self)

func skill_check_result(ok:bool):
	if ok:
		if repairing: repairing.repair(0.05)
		AudioGen.play("ding", self)
	else:
		repairing and repairing.fail()
		AudioGen.play("bad", self)

func _do_interact():
	# приоритеты: снять с крюка > поднять лежащего > поезд
	for h in get_tree().get_nodes_in_group("hooks"):
		if h.victim and global_position.distance_to(h.global_position) < 2.5:
			h.rescue(self)
			return
	for s in get_tree().get_nodes_in_group("survivors"):
		if s != self and s.state == State.DOWNED and global_position.distance_to(s.global_position) < 2.0:
			s.revive()
			return
	for t in get_tree().get_nodes_in_group("trains"):
		if global_position.distance_to(t.global_position) < 5:
			t.board(self)
			return

func _do_space():
	# паллеты и окна
	for p in get_tree().get_nodes_in_group("pallets"):
		var d := global_position.distance_to(p.global_position)
		if d < 2.2 and p.up:
			if global_position.distance_to(p.landing_side()) > 2.2 or global_position.distance_to(p.flip_side()) < 2.2:
				p.flip(self) # опрокинуть
			else:
				p.vault(self) # перепрыгнуть
			return
	for w in get_tree().get_nodes_in_group("windows"):
		if global_position.distance_to(w.global_position) < 2.2:
			w.vault(self)
			return

func _abilities(dt):
	if not is_local: return
	var c = GameState.cur_char()
	var keys := ["ability1","ability2","ability3","ability4"]
	for i in 4:
		if Input.is_action_just_pressed(keys[i]) and cooldowns[i] <= 0:
			_use_ability(i, c)

func use_ability_idx(i:int): # для ботов
	if cooldowns[i] <= 0: _use_ability(i, GameState.chars[char_idx])

func _use_ability(i:int, c:Dictionary):
	cooldowns[i] = c["abilities"][i]["cd"]
	var hunter := _nearest("hunter", 100) as Node3D
	match char_idx:
		0: # Эйнштейн
			match i:
				0:
					if hunter: hunter.slow_timer = 4.0; AudioGen.play("teleport", self)
				1:
					var fwd := -global_transform.basis.z
					global_position += fwd * 10; velocity = Vector3.ZERO
					AudioGen.play("teleport", self)
				2:
					if hunter:
						var push := (hunter.global_position - global_position).normalized() * 8
						hunter.global_position += push; AudioGen.play("stun", self)
				3:
					if hunter: hunter.blind_timer = 3.0; AudioGen.play("ding", self)
		1: # Ньютон
			match i:
				0:
					if hunter:
						var push2 := (hunter.global_position - global_position).normalized() * 10
						hunter.global_position += push2; hunter.velocity = push2 * 2; AudioGen.play("pallet", self)
				1: speedup_timer = 5.0; AudioGen.play("ding", self)
				2: inertia_timer = 6.0; AudioGen.play("ding", self)
				3:
					if hunter: hunter.stun(3.0); AudioGen.play("stun", self)
		2: # Тесла
			match i:
				0:
					if hunter: hunter.stun(2.0); AudioGen.play("zap", self)
				1:
					velocity = -global_transform.basis.z * 20; AudioGen.play("zap", self)
				2:
					if gen: gen.spawn_coil(global_position)
				3:
					if hunter: hunter.stun(4.0); AudioGen.play("zap", self)
		3: # Дарвин
			match i:
				0: invisible_timer = 6.0; AudioGen.play("ding", self)
				1:
					if hunter: hunter.reveal_timer = 8.0
				2: regen_timer = 10.0; AudioGen.play("ding", self)
				3:
					for g2 in get_tree().get_nodes_in_group("generators"):
						if g2.global_position.distance_to(global_position) < 15:
							g2.repair(0.15 * g2.max_progress)

func hit(dmg:int):
	if state != State.NORMAL: return
	if inertia_timer > 0: return
	hp -= dmg
	AudioGen.play3d("scream", global_position, get_tree().current_scene)
	if hp <= 0:
		state = State.DOWNED
		parts["body"].rotation.x = -PI/2
		downed_sig.emit()

func revive():
	if state != State.DOWNED: return
	state = State.NORMAL
	hp = 4
	parts["body"].rotation.x = 0

func hook_at(h:Node3D):
	if hooked_hook != null: die() # второе повешение — смерть
	hooked_hook = h
	state = State.HOOKED
	hook_timer = 60.0
	global_position = h.global_position + Vector3(0, 2.2, 0)
	parts["body"].position.y = 0.8
	AudioGen.play3d("hook", global_position, get_tree().current_scene)

func rescue_from_hook():
	hooked_hook = null
	parts["body"].position.y = 0
	state = State.NORMAL
	hp = 3

func die():
	state = State.DEAD
	died.emit()
	if is_local:
		var m = get_tree().get_first_node_in_group("match")
		if m: m.check_end()

func escape():
	state = State.ESCAPED
	escaped_sig.emit()

func is_visible_to_hunter() -> bool:
	return invisible_timer <= 0

func _nearest(group:String, dist:float) -> Node3D:
	var best: Node3D = null
	var bd := dist
	for n in get_tree().get_nodes_in_group(group):
		if not n is Node3D: continue
		if n.has_method("is_active") and not n.is_active(): continue
		var d := global_position.distance_to(n.global_position)
		if d < bd: bd = d; best = n
	return best
