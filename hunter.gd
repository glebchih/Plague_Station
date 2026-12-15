extends CharacterBody3D
class_name Hunter
# Чумной доктор: клюв-маска, зелёная линза, фонарь; удар ЛКМ, E перенос, Space ломает паллеты

const SPEED := 7.0
var state := "normal"  # normal|carry
var carried: Survivor = null
var cds := [0.0, 0.0, 0.0, 0.0]
var stun_t := 0.0
var is_bot := false
var model: Node3D
var lantern: OmniLight3D
var arm_r: MeshInstance3D
var anim_t := 0.0
var cam_pivot: Node3D
var cam: Camera3D

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.85
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	_build_model()
	if not is_bot:
		cam_pivot = Node3D.new(); add_child(cam_pivot)
		cam_pivot.position.y = 1.65
		cam = Camera3D.new(); cam_pivot.add_child(cam)
		cam.position.z = 4.5; cam.rotation.x = -0.2; cam.current = true

func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	var coat := TextureGen.mat("cloth"); coat.albedo_color = Color(0.10, 0.13, 0.11)
	var leather := TextureGen.mat("bark"); leather.albedo_color = Color(0.14, 0.12, 0.09)
	# мантия
	var coat_mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.72, 1.35, 0.42)
	coat_mi.mesh = bm; coat_mi.material_override = coat; coat_mi.position.y = 1.0
	model.add_child(coat_mi)
	# голова-маска
	var head := MeshInstance3D.new()
	var hb := BoxMesh.new(); hb.size = Vector3(0.3, 0.32, 0.3)
	head.mesh = hb; head.material_override = leather; head.position.y = 1.86
	model.add_child(head)
	# клюв
	var beak := MeshInstance3D.new()
	var cone := CylinderMesh.new(); cone.top_radius = 0.02; cone.bottom_radius = 0.11; cone.height = 0.5
	cone.rotation = Vector3(0,0,0)
	beak.mesh = cone
	beak.material_override = leather
	beak.position = Vector3(0, 1.80, -0.42)
	beak.rotation.x = -PI / 2.0
	model.add_child(beak)
	# шляпа
	var hat := MeshInstance3D.new()
	var cyl := CylinderMesh.new(); cyl.top_radius = 0.20; cyl.bottom_radius = 0.44; cyl.height = 0.16
	hat.mesh = cyl; hat.material_override = leather; hat.position.y = 2.08
	model.add_child(hat)
	# зелёная линза
	var lens := MeshInstance3D.new()
	var ls := SphereMesh.new(); ls.radius = 0.055; ls.height = 0.1
	lens.mesh = ls; lens.position = Vector3(0.0, 1.84, -0.30)
	var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.1, 1.0, 0.3); lm.emission_enabled = true
	lm.emission = Color(0.1, 1.0, 0.3); lm.emission_energy_multiplier = 3.0
	lens.material_override = lm
	model.add_child(lens)
	# руки
	arm_r = MeshInstance3D.new()
	var ab := BoxMesh.new(); ab.size = Vector3(0.13, 0.6, 0.13)
	arm_r.mesh = ab; arm_r.material_override = coat; arm_r.position = Vector3(0.36, 1.25, 0)
	model.add_child(arm_r)
	var arm_l2 := MeshInstance3D.new()
	arm_l2.mesh = ab; arm_l2.material_override = coat; arm_l2.position = Vector3(-0.36, 1.25, 0)
	model.add_child(arm_l2)
	# фонарь в руке с мерцанием
	lantern = OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.75, 0.4)
	lantern.omni_range = 7.0
	lantern.position = Vector3(0.5, 1.1, -0.25)
	model.add_child(lantern)
	var lamp_body := MeshInstance3D.new()
	var lb := BoxMesh.new(); lb.size = Vector3(0.14, 0.24, 0.14)
	lamp_body.mesh = lb
	var rust := TextureGen.mat("rust")
	lamp_body.material_override = rust
	lamp_body.position = lantern.position + Vector3(0, -0.2, 0)
	model.add_child(lamp_body)

func _physics_process(delta: float) -> void:
	for i in 4:
		cds[i] = max(cds[i] - delta, 0.0)
	stun_t = max(stun_t - delta, 0.0)
	# мерцание фонаря
	lantern.light_energy = 1.2 + sin(Time.get_ticks_msec() / 137.0) * 0.25 + randf() * 0.1
	# анимация ходьбы
	anim_t += delta
	var spd := SPEED
	if state == "carry":
		spd *= 0.75
	if carried:
		carried.global_position = global_position + Vector3(0, 1.4, 0)
		carried.state = "carried"
	if is_bot:
		var d = get_meta("bot_dir", Vector3.ZERO)
		velocity = d * (spd if stun_t <= 0 else spd * 0.4)
	else:
		var dir := Vector3.ZERO
		var fwd := -cam_pivot.basis.z; var right := cam_pivot.basis.x
		fwd.y = 0; right.y = 0; fwd = fwd.normalized(); right = right.normalized()
		if Input.is_key_pressed(KEY_W): dir += fwd
		if Input.is_key_pressed(KEY_S): dir -= fwd
		if Input.is_key_pressed(KEY_D): dir += right
		if Input.is_key_pressed(KEY_A): dir -= right
		velocity = dir.normalized() * spd if dir.length() > 0.01 else Vector3.ZERO
		if dir.length() > 0.01:
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 10.0)
	velocity.y -= 18 * delta
	move_and_slide()
