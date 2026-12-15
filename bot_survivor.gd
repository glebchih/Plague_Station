extends Survivor
# ИИ-союзник: чинит, спасает, лечит, кайтит, бежит к поезду

var match_node: Node3D
var goal: Vector3 = Vector3.ZERO
var think_t := 0.0
var kite_dir := Vector3.ZERO

func _physics_process(delta: float) -> void:
	if state == "escaped":
		return
	think_t -= delta
	if think_t <= 0.0:
		think_t = 0.4
		_decide()
	if state in ["downed", "hooked", "carried", "train"]:
		super._physics_process(delta)
		return
	# движение к цели
	var to_goal := goal - global_position
	to_goal.y = 0
	if to_goal.length() > 1.2:
		set_meta("bot_dir", to_goal.normalized())
	else:
		set_meta("bot_dir", Vector3.ZERO)
		# работа на цели
		if state == "repair" and work_target and work_target.has_method("repair"):
			work_target.repair(delta * 9.0 * gen_progress_gain, self)
	super._physics_process(delta)

func _nearest(hook: bool) -> Node3D:
	var best: Node3D = null
	var bd := 1e9
	for s in match_node.survivors:
		if s == self:
			continue
		if hook and s.state == "hooked":
			if s.global_position.distance_to(global_position) < bd:
				bd = s.global_position.distance_to(global_position); best = s
		elif not hook and s.state == "downed":
			if s.global_position.distance_to(global_position) < bd:
				bd = s.global_position.distance_to(global_position); best = s
	return best

func _decide() -> void:
	if state == "hooked" or state == "carried":
		return
	# спасение с крюка — приоритет
	var hooked = _nearest(true)
	if hooked:
		state = "rescue"
		goal = hooked.global_position
		if global_position.distance_to(hooked.global_position) < 2.2:
			hooked.state = "normal"
			hooked.hp = 1.0
			hooked.set_anim("idle")
			hooked.hook_timer = -1.0
			AudioGen.sfx("check_good")
		return
	# подъём лежащего и лечение
	var downed = _nearest(false)
	if downed and global_position.distance_to(downed.global_position) < 2.0:
		downed.state = "normal"
		downed.hp = max(downed.hp, 2.0)
		downed.set_anim("idle")
		AudioGen.sfx("check_good")
		return
	if downed:
		goal = downed.global_position
		return
	# если охотник рядом — кайт
	var h = match_node.hunter
	if h and h.state != "carry" and global_position.distance_to(h.global_position) < 9.0:
		kite_dir = (global_position - h.global_position)
		kite_dir.y = 0
		goal = global_position + kite_dir.normalized() * 12.0
		# прыжок через паллету при шансах
		return
	# иначе чиним генератор
	if state != "repair":
		var best_g: Node3D = null
		var bd := 1e9
		for g in match_node.generators:
			if g.done:
				continue
			var d: float = g.global_position.distance_to(global_position)
			if d < bd:
				bd = d; best_g = g
		if best_g:
			if bd < 2.0:
				state = "repair"
				work_target = best_g
			else:
				state = "walk_gen"
				goal = best_g.global_position
	if state == "walk_gen" and goal.length() > 0:
		if global_position.distance_to(goal) < 2.0:
			state = "repair"
	