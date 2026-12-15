extends CharacterBody3D
class_name Hunter
# Чумной доктор по референсу: мантия, шляпа, клюв-маска, зелёная линза, мерцающий фонарь

enum State {NORMAL, CARRYING}
var state := State.NORMAL
var carrying: Node3D = null
var attack_cd := 0.0
var slow_timer := 0.0
var blind_timer := 0.0
var stun_timer := 0.0
var reveal_timer := 0.0
var cooldowns := [0.0,0.0,0.0,0.0]
var cam: Camera3D
var yaw := 0.0
var is_local := false
var anim_time := 0.0
var walk_phase := 0.0
var lantern: MeshInstance3D
var parts := {}
var gen: Node3D
var gravity := 18.0
var attack_anim := 0.0

func _ready():
	add_to_group("hunter")
	collision_layer = 1
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45; cap.height = 2.0
	cs.shape = cap
	add_child(cs)
	build_model()
	if is_local:
		cam = Camera3D.new()
		cam.fov = 70
		add_child(cam)
		cam.position = Vector3(0, 2.6, -4)
		cam.rotation.x = 0.2
		cam.current = true
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func build_model():
	var body := Node3D.new()
	add_child(body)
	parts["body"] = body
	var robe_mat := TextureGen.mat("cloth", 1.0)
	robe_mat.albedo_color = Color(0.12, 0.14, 0.12)
	# мантия (тёмный плащ с рваным воротом)
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.35; tm.bottom_radius = 0.65; tm.height = 1.6
	torso.mesh = tm
	torso.material_override = robe_mat
	torso.position.y = 1.0
	body.add_child(torso)
	parts["torso"] = torso
	# плащ-накидка
	var cape := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42; cm.bottom_radius = 0.55; cm.height = 0.6
	cape.mesh = cm
	cape.material_override = robe_mat
	cape.position.y = 1.6
	body.add_child(cape)
	# руки в перчатках
	for i in 2:
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new(); am.size = Vector3(0.16, 0.7, 0.16)
		arm.mesh = am
		arm.material_override = robe_mat
		arm.position = Vector3(0.42 if i==0 else -0.42, 1.35, 0.05)
		body.add_child(arm)
		parts["arm"+str(i)] = arm
	# голова: клюв-маска
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new(); hm.radius = 0.2; hm.height = 0.4
	head.mesh = hm
	var hat_mat := StandardMaterial3D.new(); hat_mat.albedo_color = Color(0.16, 0.15, 0.13); hat_mat.roughness = 0.6
	head.material_override = hat_mat
	head.position.y = 1.95
	body.add_child(head)
	# клюв (конус)
	var beak := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.05; bm.bottom_radius = 0.14; bm.height = 0.55
	beak.mesh = bm
	beak.material_override = hat_mat
	beak.rotation.x = -PI/2 * 0.85
	beak.position = Vector3(0, 1.92, 0.42)
	body.add_child(beak)
	# глаза-линзы (светятся зелёным)
	for i in 2:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new(); em.radius = 0.07; em.height = 0.07
		eye.mesh = em
		var emat := StandardMaterial3D.new()
		emat.albedo_color = Color(0.2, 1.0, 0.4)
		emat.emission_enabled = true
		emat.emission = Color(0.2, 1.0, 0.4)
		emat.emission_energy_multiplier = 3.0
		eye.material_override = emat
		eye.position = Vector3(0.1 if i==0 else -0.1, 2.0, 0.18)
		body.add_child(eye)
	# шляпа (широкие поля)
	var hat_top := MeshInstance3D.new()
	var htm := CylinderMesh.new(); htm.top_radius = 0.2; htm.bottom_radius = 0.2; htm.height = 0.2
	hat_top.mesh = htm
	hat_top.material_override = hat_mat
	hat_top.position.y = 2.2
	body.add_child(hat_top)
	var hat_brim := MeshInstance3D.new()
	var hbm := CylinderMesh.new(); hbm.top_radius = 0.42; hbm.bottom_radius = 0.46; hbm.height = 0.04
	hat_brim.mesh = hbm
	hat_brim.material_override = hat_mat
	hat_brim.position.y = 2.12
	body.add_child(hat_brim)
	# фонарь в руке (мерцает, как на фото)
	lantern = MeshInstance3D.new()
	var lm := CylinderMesh.new(); lm.top_radius = 0.1; lm.bottom_radius = 0.12; lm.height = 0.25
	lantern.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.6, 0.2)
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.55, 0.15)
	lmat.emission_energy_multiplier = 2.5
	lantern.material_override = lmat
	lantern.position = Vector3(0.5, 1.0, 0.3)
	body.add_child(lantern)
	var lamp_light := OmniLight3D.new()
	lamp_light.light_color = Color(1.0, 0.6, 0.2)
	lamp_light.omni_range = 6
	lamp_light.position = Vector3(0.5, 1.0, 0.3)
	body.add_child(lamp_light)
	parts["lamp"] = lamp_light
	# ремень с пряжкой
	var belt := MeshInstance3D.new()
	var btm := CylinderMesh.new(); btm.top_radius = 0.37; btm.bottom_radius = 0.37; btm.height = 0.08
	belt.mesh = btm
	var beltmat := StandardMaterial3D.new(); beltmat.albedo_color = Color(0.1, 0.08, 0.06)
	belt.material_override = beltmat
	belt.position.y = 1.35
	body.add_child(belt)

func _physics_process(dt):
	anim_time += dt
	attack_cd = maxf(0, attack_cd - dt)
	slow_timer = maxf(0, slow_timer - dt)
	blind_timer = maxf(0, blind_timer - dt)
	stun_timer = maxf(0, stun_timer - dt)
	for i in 4: cooldowns[i] = maxf(0, cooldowns[i]-dt)
	# мерцание фонаря
	parts["lamp"].light_energy = 1.5 + sin(anim_time*7)*0.4 + randf_range(-0.2,0.2)
	if stun_timer > 0:
		velocity = Vector3.ZERO
		move_and_slide()
		return
	_move(dt)
	_interactions(dt)
	_abilities(dt)
	move_and_slide()

func _move(dt):
	var input := Vector2.ZERO
	if is_local:
		if Input.is_key_pressed(KEY_W): input.y -= 1
		if Input.is_key_pressed(KEY_S): input.y += 1
		if Input.is_key_pressed(KEY_A): input.x -= 1
		if Input.is_key_pressed(KEY_D): input.x += 1
	var speed := 6.5 if slow_timer <= 0 else 3.2
	var fwd := Vector3(sin(yaw), 0, cos(yaw)).normalized()
	var right := Vector3(fwd.z, 0, -fwd.x)
	velocity.y -= gravity*dt
	if is_local:
		var dir := (right*input.x - fwd*input.y).normalized() * speed
		velocity.x = dir.x; velocity.z = dir.z
	if input.length() > 0.1:
		walk_phase += dt*6
		parts["arm0"].rotation.x = sin(walk_phase)*0.3
		parts["arm1"].rotation.x = -sin(walk_phase)*0.3
	if attack_anim > 0:
		attack_anim -= dt
		parts["arm0"].rotation.x = -2.0 + (2.0 - attack_anim*4)

func _input(event):
	if not is_local: return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0025
		parts["body"].rotation.y = yaw + PI
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_attack()

func _attack():
	if attack_cd > 0 or state == State.CARRYING: return
	attack_cd = 1.2
	attack_anim = 0.4
	AudioGen.play("hit", self)
	for s in get_tree().get_nodes_in_group("survivors"):
		if s.state == s.State.NORMAL and global_position.distance_to(s.global_position) < 2.2:
			s.hit(4)
			break

func _interactions(dt):
	if not is_local: return
	if Input.is_action_just_pressed("interact"):
		if state == State.CARRYING:
			# найти ближайший крюк и повесить
			var best: Node3D = null; var bd := 3.0
			for h in get_tree().get_nodes_in_group("hooks"):
				if h.victim: continue
				var d := global_position.distance_to(h.global_position)
				if d < bd: bd = d; best = h
			if best:
				best.hang(carrying)
				carrying = null
				state = State.NORMAL
		else:
			# поднять лежащего
			for s in get_tree().get_nodes_in_group("survivors"):
				if s.state == s.State.DOWNED and global_position.distance_to(s.global_position) < 2.2:
					carrying = s
					s.state = s.State.CARRIED
					s.carried_by = self
					state = State.CARRYING
					return
	if Input.is_action_just_pressed("action_space"):
		# сломать паллету
		for p in get_tree().get_nodes_in_group("pallets"):
			if not p.up and global_position.distance_to(p.global_position) < 2.5:
				p.break_pallet()
				return

func _abilities(dt):
	if not is_local: return
	var keys := ["ability1","ability2","ability3","ability4"]
	for i in 4:
		if Input.is_action_just_pressed(keys[i]) and cooldowns[i] <= 0:
			cooldowns[i] = [25.0, 20.0, 30.0, 60.0][i]
			_use_ability(i)

func use_ability_idx(i:int):
	if cooldowns[i] <= 0:
		cooldowns[i] = [25.0, 20.0, 30.0, 60.0][i]
		_use_ability(i)

func _use_ability(i:int):
	var fwd := -global_transform.basis.z
	match i:
		0: # облако чумы
			var cloud := Area3D.new()
			var cs := CollisionShape3D.new()
			var sp := SphereShape3D.new(); sp.radius = 5
			cs.shape = sp
			cloud.add_child(cs)
			get_tree().current_scene.add_child(cloud)
			cloud.global_position = global_position + fwd*4 + Vector3(0,1,0)
			_cloud_visual(cloud, 5)
			var t := get_tree().create_timer(6.0)
			t.timeout.connect(func():
				for s in get_tree().get_nodes_in_group("survivors"):
					if s.global_position.distance_to(cloud.global_position) < 5 and s.state == s.State.NORMAL:
						s.hit(2)
				cloud.queue_free())
			AudioGen.play("mor", self)
		1: # шприц: отложенный урон 8 сек
			for s in get_tree().get_nodes_in_group("survivors"):
				var d: Vector3 = s.global_position - global_position
				if d.length() < 15 and abs(d.normalized().dot(fwd)) > 0.7 and s.state == s.State.NORMAL:
					_delayed_hit(s)
					AudioGen.play("ding", self)
					break
		2: # барьер "Изоляция"
			var b := preload("res://scripts/barrier.gd").new()
			get_tree().current_scene.add_child(b)
			b.global_position = global_position + fwd*4
			AudioGen.play("zap", self)
		3: # МОР
			AudioGen.play("mor", self, 5)
			for s in get_tree().get_nodes_in_group("survivors"):
				if global_position.distance_to(s.global_position) < 12 and s.state == s.State.NORMAL:
					s.hit(2)

func _delayed_hit(s:Node3D):
	var t2 := get_tree().create_timer(8.0)
	t2.timeout.connect(func():
		if is_instance_valid(s):
			s.hit(4))

func _cloud_visual(root:Node3D, r:float):
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = r; sm.height = r*2
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.6, 0.2, 0.25)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.7, 0.2)
	mat.emission_energy_multiplier = 0.8
	m.material_override = mat
	root.add_child(m)

func stun(sec:float):
	stun_timer = maxf(stun_timer, sec)
	AudioGen.play("stun", global_position, get_tree().current_scene)

func is_visible_to_hunter() -> bool: return true
