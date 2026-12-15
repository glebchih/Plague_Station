extends Survivor
class_name BotSurvivor
# ИИ выжившего: чинит, спасает с крюка (один спасатель), лечит, кайтит через паллеты/окна, едет на поезде
enum AI {REPAIR, FLEE, RESCUE, HEAL, BOARD, IDLE}
var ai_state := AI.IDLE
var ai_timer := 0.0
var target: Node3D = null
var think_t := 0.0
var strafe_dir := 1.0
var strafe_t := 0.0

func _ready():
	super._ready()
	is_local = false

func _physics_process(dt):
	think_t -= dt
	strafe_t -= dt
	if strafe_t <= 0:
		strafe_dir = -strafe_dir
		strafe_t = randf_range(0.6, 1.6)
	if think_t <= 0:
		think_t = randf_range(0.3, 0.7)
		_think()
	match ai_state:
		AI.REPAIR:
			if target and is_instance_valid(target) and not target.done:
				var d := global_position.distance_to(target.global_position)
				if d > 2.2:
					_move_to(target.global_position)
				else:
					repairing = target
					target.repair(dt * 0.12)
					_walk_anim(dt)
			else: ai_state = AI.IDLE
		AI.RESCUE:
			if target and is_instance_valid(target):
				var d2 := global_position.distance_to(target.global_position)
				if d2 > 2.2: _move_to(target.global_position)
				else:
					target.rescue(self)
					ai_state = AI.REPAIR
					target = null
			else: ai_state = AI.IDLE
		AI.HEAL:
			if target and is_instance_valid(target):
				var d3 := global_position.distance_to(target.global_position)
				if d3 > 1.8: _move_to(target.global_position)
				else: target.revive(); ai_state = AI.REPAIR; target = null
			else: ai_state = AI.IDLE
		AI.BOARD:
			for tr in get_tree().get_nodes_in_group("trains"):
				if tr.ready_state:
					var d4 := global_position.distance_to(tr.global_position)
					if d4 > 4: _move_to(tr.global_position)
					else: tr.board(self)
		AI.FLEE:
			_flee(dt)
		AI.IDLE:
			repairing = null
	super._physics_process(dt)

func _think():
	# приоритет: убегать при близком охотнике > спасать > лечить > чинить > поезд
	var hunter := get_tree().get_first_node_in_group("hunter")
	if hunter and global_position.distance_to(hunter.global_position) < 12:
		ai_state = AI.FLEE
		target = hunter
		return
	for h in get_tree().get_nodes_in_group("hooks"):
		if h.victim:
			ai_state = AI.RESCUE
			target = h
			return
	for s in get_tree().get_nodes_in_group("survivors"):
		if s.state == State.DOWNED:
			ai_state = AI.HEAL
			target = s
			return
	# способности ИИ
	if randf() < 0.15:
		use_ability_idx(randi() % 4)
	var m = get_tree().get_first_node_in_group("match")
	if m and m.gens_done >= m.GENS_TO_WIN:
		ai_state = AI.BOARD
		return
	# ближайший недоделанный генератор
	var best: Node3D = null; var bd := 1e9
	for g in get_tree().get_nodes_in_group("generators"):
		if g.done: continue
		var d := global_position.distance_to(g.global_position)
		if d < bd: bd = d; best = g
	if best:
		ai_state = AI.REPAIR
		target = best
	else:
		ai_state = AI.IDLE

func _flee(dt):
	var hunter := target as Node3D
	if not hunter: ai_state = AI.IDLE; return
	var away := (global_position - hunter.global_position).normalized()
	# искать паллету/окно рядом для кайта
	var wp: Node3D = null; var wd := 10.0
	for p in get_tree().get_nodes_in_group("pallets"):
		if p.up and global_position.distance_to(p.global_position) < wd: wd = global_position.distance_to(p.global_position); wp = p
	for w in get_tree().get_nodes_in_group("windows"):
		if global_position.distance_to(w.global_position) < wd: wd = global_position.distance_to(w.global_position); wp = w
	if wp:
		_move_to(wp.global_position)
		if global_position.distance_to(wp.global_position) < 2.0:
			if wp is WindowFrame: wp.vault(self)
			elif wp.up: wp.flip(self)
			ai_state = AI.IDLE
	else:
		_move_to(global_position + (away * 5 + Vector3(away.z, 0, -away.x) * strafe_dir * 3))

func _move_to(pos:Vector3):
	var dir := (pos - global_position)
	dir.y = 0
	if dir.length() > 0.2:
		velocity.x = dir.normalized().x * 4.2
		velocity.z = dir.normalized().z * 4.2
		parts["body"].rotation.y = atan2(dir.x, dir.z) + PI

func _walk_anim(dt):
	walk_phase += dt*8
	parts["leg0"].rotation.x = sin(walk_phase)*0.5
	parts["leg1"].rotation.x = -sin(walk_phase)*0.5
