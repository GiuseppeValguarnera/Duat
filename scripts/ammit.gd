extends Enemy
## AMMIT, LA DIVORATRICE (boss finale, Sala delle Due Verità, blocco 29). Testa di coccodrillo, corpo di
## leonessa, zampe posteriori d'ippopotamo. Mangia i cuori che pesano più della piuma. Quattro fasi, tutte con
## gli avvisi veri (≥ 0,45 s) e una finestra dopo ogni mossa grande; mai più di due cose da leggere insieme.
##
##  FASE 1 – La Pesatura (100% → 70%). Ha la CORAZZA: i colpi fanno il 15%. La bilancia pende dalla tua parte
##    (6 s di vulnerabilità, lei barcolla) quando raccogli FEATHER_NEED punti di piuma: una SCHIVATA PERFETTA
##    (scattare attraverso un suo colpo grande mentre ti avrebbe preso) o un CUORE spezzato (lei li sputa sul
##    pavimento e dopo HEART_LIFE secondi torna a mangiarli, e guarisce). Col cuore leggero (Run.heart ≤ 2)
##    la prima volta basta un punto.
##  FASE 2 – La Fame (70% → 40%). L'acqua nera sale al centro (rallenta). Si TUFFA: non si vede e non si
##    colpisce, la sua ombra ti segue e poi ERUTTA sotto di te (cerchio); riemersa resta ESPOSTA (×1,25).
##    Chiama i suoi cuccioli: se ne raggiunge uno lo DIVORA e guarisce. Qui RISPONDE ALL'ARMA che impugni.
##  FASE 3 – Le Due Verità (40% → 10%). Si sdoppia: la vera ha l'ombra a terra, la falsa no (la falsa non si
##    ferisce, ma i suoi colpi fanno male). Ogni SWAP_EVERY secondi si scambiano di posto in un lampo. Tornano
##    le anime innocenti: colpirle appesantisce il cuore.
##  FASE 4 – Il Nome (≤ 10%). Prova a divorarti il cuore: è intoccabile, e per SURVIVE secondi (meno se il cuore
##    è leggero) attacca senza sosta. Se resisti cade IN GINOCCHIO per KNEEL secondi (×2,5): finiscila. Se no,
##    si rialza e ci riprova (più breve).

signal summon(kinds: Array)

const ARMOR := 0.15
const OPEN_TIME := 6.0
const FEATHER_NEED := 3
const HEART_LIFE := 6.0
const HEART_HEAL := 0.02
const PHASES := [0.7, 0.4, 0.1]
const ROAR_TIME := 2.0
# fase 1
const BITE_LEN := 150.0
const BITE_HALF := 16.0
const BITE_WARN := 0.6
const BITE_SPEED := 420.0
const BITE_DMG := 22.0
const POUNCE_R := 46.0
const POUNCE_WARN := 0.75
const POUNCE_DMG := 24.0
const STOMP_WARN := 0.7
const STOMP_SPEED := 210.0
const STOMP_MAX := 160.0
const STOMP_HALF := 8.0
const STOMP_DMG := 12.0
const SPIT_EVERY := 12.0
# fase 2
const DIVE_TIME := 1.7
const ERUPT_WARN := 0.6
const ERUPT_R := 44.0
const ERUPT_DMG := 26.0
const EXPOSED := 1.6
const EXPOSED_MULT := 1.25
const P2_ARMOR := 0.6
const PUP_EVERY := 14.0
const EAT_HEAL := 0.03
const CHARGE_LEN := 260.0
const CHARGE_HALF := 18.0
const CHARGE_WARN := 0.65
const CHARGE_SPEED := 460.0
const CHARGE_DMG := 24.0
const SWEEP_R := 72.0
const SWEEP_CONE := 150.0
const SWEEP_WARN := 0.55
const SWEEP_DMG := 18.0
# fase 3
const SWAP_EVERY := 10.0
# fase 4
const SURVIVE_MAX := 22.0
const SURVIVE_MIN := 12.0
const KNEEL := 8.0
const KNEEL_MULT := 2.5
const RAIN_R := 24.0
const RAIN_WARN := 0.8
const RAIN_DMG := 12.0

var is_fake := false
var real: Node = null                  ## la falsa sa chi è la vera
var fake: Node = null
var arena := Rect2()
var phase := 1
var state := "intro"
var st := 0.0
var move := ""
var aim := Vector2.RIGHT
var target := Vector2.ZERO
var hit_done := false
var dodge_checked := false
var feather_pts := 0
var opened_once := false
var open_t := 0.0
var spit_t := 6.0
var pup_t := 5.0
var swap_t := SWAP_EVERY
var wave_r := -1.0
var wave_at := Vector2.ZERO
var wave_hit := false
var submerged := false
var exposed_t := 0.0
var survive_t := 0.0
var survive_len := 0.0
var p4_tick := 0.0
var p4_step := 0
var rain: Array = []                   ## [posizione, tempo rimasto, colpito]
var water: Node2D = null
var overlay: Node2D = null
var tries4 := 0


func _ready() -> void:
	if not is_fake:
		is_boss = true
	super._ready()
	add_to_group("ammit")
	if is_fake:
		max_hp = 1.0e9
		hp = max_hp
	state = "intro"
	st = 1.6


func _rage() -> float:
	return 0.85 if phase >= 3 else 1.0


# ---------------------------------------------------------------- comportamento

func _behave(delta: float, to: Vector2) -> Vector2:
	st -= delta
	open_t = maxf(0.0, open_t - delta)
	exposed_t = maxf(0.0, exposed_t - delta)
	_wave(delta)
	_rain(delta)
	if to == Vector2.ZERO:
		return Vector2.ZERO
	if not is_fake:
		_phase_check()
		_timers(delta)
	var d := to.length()
	var u := to / d
	match state:
		"intro", "roar", "dizzy":
			if st <= 0.0:
				_idle(0.6)
			return Vector2.ZERO
		"kneel":
			if st <= 0.0:
				# si rialza: ci riprova, più breve
				Fx.float_text(global_position + Vector2(0, -50), Lang.t("SI RIALZA"), Color(1.0, 0.4, 0.3))
				tries4 += 1
				_start_p4()
			return Vector2.ZERO
		"survive":
			return _survive(delta, to, u)
		"idle":
			aim = u
			if st <= 0.0:
				_choose(d)
				return Vector2.ZERO
			return _walk(delta, d, u)
		"windup":
			return _windup(delta, to, d, u)
		"active":
			return _active(delta, to, d, u)
		"dive":
			# sott'acqua: l'ombra insegue, poi si ferma (ERUPT_WARN) ed erutta
			if st > ERUPT_WARN:
				target = target.move_toward(global_position + to, 150.0 * delta)
			if st <= 0.0:
				_erupt()
			return Vector2.ZERO
		"recover":
			if st <= 0.0:
				_idle(randf_range(0.7, 1.1) * _rage())
			return Vector2.ZERO
	return Vector2.ZERO


func _idle(secs: float) -> void:
	state = "idle"
	st = secs


## Come si muove tra una mossa e l'altra (in fase 2 dipende dall'arma che impugni).
func _walk(delta: float, d: float, u: Vector2) -> Vector2:
	var keep := 70.0
	var sp := speed
	if phase == 2:
		match Run.weapon:
			"lancia":
				keep = 30.0                  # contro la lancia ti sta addosso
				sp *= 1.4
			"khopesh":
				keep = 140.0                 # contro il khopesh resta a distanza e carica
			"flagello":
				keep = 115.0                 # appena fuori dalla frusta
			"arco":
				keep = 60.0
				sp *= 1.2
	if d > keep + 20.0:
		return _steer(u * sp, delta)
	if d < keep - 20.0:
		return _steer(-u * sp * 0.8, delta)
	return _steer(u.orthogonal() * _side * sp * 0.5, delta)


func _choose(d: float) -> void:
	var list := ["morso", "balzo", "pestata"]
	if phase == 2:
		list = ["tuffo", "tuffo", "morso", "pestata"]
		match Run.weapon:
			"lancia":
				list = ["morso", "morso", "tuffo", "pestata"]
			"arco":
				list = ["tuffo", "tuffo", "tuffo", "morso"]
			"khopesh":
				list = ["carica", "carica", "tuffo", "pestata"]
			"flagello":
				list = ["morso", "carica", "tuffo"]
			"artigli":
				list = ["spazzata", "spazzata", "tuffo", "morso"]
			"scettro":
				list = ["tuffo", "morso", "pestata", "carica"]
				# nel Cerchio del Dominio non resta: si tuffa per uscirne
				for c in get_tree().get_nodes_in_group("was_circle"):
					if c.global_position.distance_to(global_position) < 70.0:
						list = ["tuffo"]
	elif phase == 3:
		list = ["morso", "balzo", "pestata", "carica", "spazzata"]
	if d > 200.0 and list.has("balzo"):
		list.append("balzo")
	_start(list.pick_random())


func _start(m: String) -> void:
	move = m
	hit_done = false
	dodge_checked = false
	var p = get_tree().get_first_node_in_group("player")
	var pp: Vector2 = p.global_position if p != null else global_position
	aim = (pp - global_position).normalized()
	target = pp
	state = "windup"
	match m:
		"morso":
			st = BITE_WARN
			Sfx.play_at("amheh_growl", global_position, 0.1)
		"balzo":
			st = POUNCE_WARN
			Sfx.play_at("amheh_growl", global_position, 0.1)
		"pestata":
			st = STOMP_WARN
			Sfx.play_at("mummy_windup", global_position, 0.1)
		"carica":
			st = CHARGE_WARN
			Sfx.play_at("amheh_growl", global_position, 0.1)
		"spazzata":
			st = SWEEP_WARN
			Sfx.play_at("mummy_windup", global_position, 0.1)
		"tuffo":
			state = "dive"
			st = DIVE_TIME
			submerged = true
			target = pp
			Fx.burst(global_position, Color(0.1, 0.1, 0.12), 26, 110.0)
			Sfx.play_at("splash", global_position, 0.05)


func _windup(_delta: float, to: Vector2, _d: float, u: Vector2) -> Vector2:
	match move:
		"morso":
			if st > BITE_WARN * 0.5:
				aim = u
			if st <= 0.0:
				state = "active"
				st = BITE_LEN / BITE_SPEED
		"carica":
			if st > CHARGE_WARN * 0.5:
				aim = u
			if st <= 0.0:
				state = "active"
				st = CHARGE_LEN / CHARGE_SPEED
		"balzo":
			if st > POUNCE_WARN * 0.5:
				target = global_position + to
			if st <= 0.0:
				var big := _player_in_circle(target, POUNCE_R)
				global_position = target
				reset_physics_interpolation()
				Fx.shake(7.0)
				Fx.burst(global_position, Color(0.75, 0.6, 0.4), 26, 130.0)
				Sfx.play_at("amheh_land", global_position, 0.05)
				_strike(big, POUNCE_DMG, "ammit_balzo")
				_recover(1.0)
		"pestata":
			if st <= 0.0:
				Fx.shake(6.0)
				Sfx.play_at("amheh_land", global_position, 0.05)
				wave_r = 10.0
				wave_at = global_position
				wave_hit = false
				_recover(0.9)
		"spazzata":
			if st > SWEEP_WARN * 0.5:
				aim = u
			if st <= 0.0:
				var p = get_tree().get_first_node_in_group("player")
				var inside := false
				if p != null and not p.dead:
					var v: Vector2 = p.global_position - global_position
					inside = v.length() < SWEEP_R + Enemy.PLAYER_R and absf(aim.angle_to(v)) <= deg_to_rad(SWEEP_CONE * 0.5)
				_strike(inside, SWEEP_DMG, "ammit_spazzata")
				Sfx.play_at("swing", global_position, 0.1)
				_recover(0.8)
	return Vector2.ZERO


func _active(_delta: float, _to: Vector2, _d: float, _u: Vector2) -> Vector2:
	var sp := BITE_SPEED if move == "morso" else CHARGE_SPEED
	var half := BITE_HALF if move == "morso" else CHARGE_HALF
	var dmg := BITE_DMG if move == "morso" else CHARGE_DMG
	var p = get_tree().get_first_node_in_group("player")
	if not hit_done and p != null and not p.dead:
		var v: Vector2 = p.global_position - global_position
		if v.length() < radius + half + Enemy.PLAYER_R and v.dot(aim) > -radius:
			hit_done = true
			_strike(true, dmg, "ammit_morso" if move == "morso" else "ammit_carica")
	if st <= 0.0:
		_recover(1.0)
	return aim * sp


func _recover(secs: float) -> void:
	state = "recover"
	st = secs * _rage()


## Un colpo grande: se l'eroe sta scattando DENTRO la zona è una schivata perfetta (un punto di piuma, fase 1).
func _strike(inside: bool, dmg: float, kind: String) -> void:
	if not inside:
		return
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	if float(p.get("dash_t")) > 0.0:
		if phase == 1 and not is_fake and not dodge_checked:
			dodge_checked = true
			_add_feather(Lang.t("SCHIVATA PERFETTA"), p.global_position)
		return
	p.take_damage(dmg, global_position, real if is_fake and is_instance_valid(real) else self, kind)


func _player_in_circle(c: Vector2, r: float) -> bool:
	var p = get_tree().get_first_node_in_group("player")
	return p != null and not p.dead and p.global_position.distance_to(c) < r + Enemy.PLAYER_R


## Un punto di piuma (fase 1): schivata perfetta o cuore spezzato. Al numero giusto la bilancia pende.
func _add_feather(why: String, at: Vector2) -> void:
	var src: Node = real if is_fake and is_instance_valid(real) else self
	if src != self:
		src.call("_add_feather", why, at)
		return
	if phase != 1 or open_t > 0.0:
		return
	feather_pts += 1
	Fx.float_text(at + Vector2(0, -30), why, Maat.LAW_COL)
	Fx.burst(at + Vector2(0, -10), Maat.LAW_COL, 14, 70.0)
	var need := FEATHER_NEED
	if Run.heart <= 2:
		need = 1 if not opened_once else 2
	if feather_pts >= need:
		feather_pts = 0
		opened_once = true
		open_t = OPEN_TIME
		state = "dizzy"
		st = 1.2
		Fx.shake(6.0)
		Sfx.play("pickup", 0.0)
		get_tree().current_scene.call("_banner", Lang.t("La bilancia pende"), Lang.t("Per un attimo il suo cuore pesa più del tuo: colpisci!"), Maat.LAW_COL, 2.0)


## L'onda della pestata: un anello che si allarga, si salta con lo scatto (e vale come schivata perfetta).
func _wave(delta: float) -> void:
	if wave_r < 0.0:
		return
	var before := wave_r
	wave_r += STOMP_SPEED * delta
	var p = get_tree().get_first_node_in_group("player")
	if not wave_hit and p != null and not p.dead:
		var pd: float = p.global_position.distance_to(wave_at)
		if pd >= before - STOMP_HALF - Enemy.PLAYER_R and pd <= wave_r + STOMP_HALF + Enemy.PLAYER_R:
			wave_hit = true
			_strike(true, STOMP_DMG, "ammit_onda")
	if wave_r > STOMP_MAX:
		wave_r = -1.0


## Fase 2: erutta dove è la sua ombra; poi resta esposta.
func _erupt() -> void:
	submerged = false
	global_position = target
	reset_physics_interpolation()
	Fx.shake(8.0)
	Fx.burst(global_position, Color(0.15, 0.15, 0.18), 30, 150.0)
	Sfx.play_at("serpent_erupt", global_position, 0.05)
	_strike(_player_in_circle(target, ERUPT_R), ERUPT_DMG, "ammit_eruzione")
	exposed_t = EXPOSED * (0.75 if Run.weapon == "arco" else 1.0)
	state = "recover"
	st = exposed_t
	_eat_pups()


func _eat_pups() -> void:
	for e in get_tree().get_nodes_in_group("ammit_pups"):
		if not e.dead and e.global_position.distance_to(global_position) < 46.0:
			e.die()
			hp = minf(max_hp, hp + max_hp * EAT_HEAL)
			Fx.float_text(global_position + Vector2(0, -50), Lang.t("DIVORA"), Color(1.0, 0.35, 0.3))
			Sfx.play_at("amheh_bite", global_position, 0.05)


func _timers(delta: float) -> void:
	if phase == 1:
		spit_t -= delta
		if spit_t <= 0.0 and state == "idle":
			spit_t = SPIT_EVERY
			_spit_hearts()
	elif phase == 2:
		pup_t -= delta
		if pup_t <= 0.0:
			pup_t = PUP_EVERY
			summon.emit(["ammit_pup", "ammit_pup"])
		if not submerged and state == "idle":
			_eat_pups()
	elif phase == 3:
		swap_t -= delta
		if swap_t <= 0.0 and fake != null and is_instance_valid(fake) and state != "windup" and state != "active":
			swap_t = SWAP_EVERY
			_swap()


## Fase 1: sputa tre cuori dei dannati. Spezzali prima che lei torni a mangiarli.
func _spit_hearts() -> void:
	Sfx.play_at("amheh_bite", global_position, 0.1)
	for i in range(3):
		var h := Heart.new()
		h.owner_ammit = self
		var a := randf() * TAU
		var pos := global_position + Vector2.from_angle(a) * randf_range(70.0, 130.0)
		if arena.size.x > 0.0:
			pos = pos.clamp(arena.position + Vector2(20, 20), arena.end - Vector2(20, 20))
		h.position = pos
		get_parent().add_child(h)


func _swap() -> void:
	var a := global_position
	global_position = fake.global_position
	fake.global_position = a
	reset_physics_interpolation()
	fake.reset_physics_interpolation()
	Fx.burst(global_position + Vector2(0, -20), Color(1, 1, 1), 20, 120.0)
	Fx.burst(fake.global_position + Vector2(0, -20), Color(1, 1, 1), 20, 120.0)
	Sfx.play("divine", 0.0)


# ---------------------------------------------------------------- fasi

func _phase_check() -> void:
	if state == "roar" or state == "survive" or state == "kneel":
		return
	if phase <= PHASES.size() and hp <= max_hp * PHASES[phase - 1]:
		_next_phase()


func _next_phase() -> void:
	phase += 1
	wave_r = -1.0
	submerged = false
	open_t = 0.0
	state = "roar"
	st = ROAR_TIME
	Fx.shake(10.0)
	Sfx.play("roar", 0.0)
	var g = get_tree().current_scene
	match phase:
		2:
			_flood()
			g.call("_banner", Lang.t("La Fame"), Lang.t("L'acqua nera sale. Non lasciarle i suoi cuccioli"), Color(0.85, 0.25, 0.2), 3.0)
		3:
			if water != null and is_instance_valid(water):
				water.queue_free()
			_split()
			Music.play("boss_r4b")
			g.call("_banner", Lang.t("Le Due Verità"), Lang.t("Una è vera e una è menzogna. La menzogna non ha ombra"), Maat.LAW_COL, 3.0)
		4:
			if fake != null and is_instance_valid(fake):
				Fx.burst(fake.global_position + Vector2(0, -20), Color(1, 1, 1), 30, 140.0)
				fake.queue_free()
			fake = null
			if overlay != null and is_instance_valid(overlay):
				overlay.queue_free()
			g.call("_banner", Lang.t("Il Nome"), Lang.t("Vuole il tuo cuore. Resisti finché la piuma non si riempie"), Color(1.0, 0.85, 0.45), 3.0)
			_start_p4()


func _flood() -> void:
	water = BlackWater.new()
	water.center = arena.get_center() if arena.size.x > 0.0 else global_position
	water.radii = Vector2(170.0, 80.0)
	get_parent().add_child(water)
	Hazards.ground(water)


func _split() -> void:
	overlay = TwoTruths.new()
	overlay.area = arena
	get_parent().add_child(overlay)
	Hazards.ground(overlay)
	var f = load("res://scenes/ammit.tscn").instantiate()
	f.is_fake = true
	f.real = self
	f.phase = 3
	f.arena = arena
	var side := -1.0 if global_position.x > arena.get_center().x else 1.0
	f.position = Vector2(arena.get_center().x + side * 120.0, global_position.y)
	get_parent().add_child(f)
	f.state = "idle"
	f.st = 1.2
	fake = f
	# le anime innocenti tornano: colpirle appesantisce il cuore
	for i in range(2):
		var soul: Enemy = load("res://scenes/innocent.tscn").instantiate()
		soul.position = arena.get_center() + Vector2(randf_range(-160, 160), randf_range(-60, 80))
		get_parent().add_child(soul)


func _start_p4() -> void:
	state = "survive"
	var light := clampi(6 - Run.heart, 0, 6)
	survive_len = clampf(SURVIVE_MAX - light * 1.5, SURVIVE_MIN, SURVIVE_MAX) * (0.6 if tries4 > 0 else 1.0)
	survive_t = survive_len
	p4_tick = 1.2
	p4_step = 0
	if arena.size.x > 0.0:
		global_position = arena.get_center()
		reset_physics_interpolation()


func _survive(delta: float, to: Vector2, u: Vector2) -> Vector2:
	survive_t -= delta
	p4_tick -= delta
	aim = u
	if p4_tick <= 0.0:
		p4_tick = 1.15
		p4_step += 1
		var pp := global_position + to
		match p4_step % 3:
			0:
				wave_r = 10.0
				wave_at = global_position
				wave_hit = false
				Sfx.play_at("amheh_land", global_position, 0.05)
			1:
				for i in range(3):
					rain.append([pp + Vector2(randf_range(-50, 50), randf_range(-35, 35)) if i > 0 else pp, RAIN_WARN, false])
				Sfx.play_at("mummy_windup", global_position, 0.1)
			2:
				rain.append([pp, RAIN_WARN, false])
				rain.append([pp + u.orthogonal() * 50.0, RAIN_WARN + 0.2, false])
				rain.append([pp - u.orthogonal() * 50.0, RAIN_WARN + 0.2, false])
	if survive_t <= 0.0:
		state = "kneel"
		st = KNEEL
		rain.clear()
		wave_r = -1.0
		Fx.shake(10.0)
		Sfx.play("roar", 0.0)
		get_tree().current_scene.call("_banner", Lang.t("In ginocchio"), Lang.t("La piuma è piena. Ora!"), Maat.LAW_COL, 2.0)
	return Vector2.ZERO


func _rain(delta: float) -> void:
	if rain.is_empty():
		return
	var p = get_tree().get_first_node_in_group("player")
	for r in rain:
		r[1] -= delta
		if r[1] <= 0.0 and not r[2]:
			r[2] = true
			var c: Vector2 = r[0]
			Fx.burst(c, Color(0.85, 0.2, 0.2), 14, 90.0)
			if p != null and not p.dead and p.global_position.distance_to(c) < RAIN_R + Enemy.PLAYER_R:
				p.take_damage(RAIN_DMG, c, self, "ammit_cuori")
	rain = rain.filter(func(r) -> bool: return r[1] > -0.2)


# ---------------------------------------------------------------- danni

func take_hit(dmg: float, dir: Vector2, _kb: float, can_burn: bool = false) -> void:
	if dead:
		return
	if is_fake:
		flash_t = 0.05
		if randf() < 0.35:
			Fx.float_text(global_position + Vector2(0, -50), Lang.t("MENZOGNA"), Color(0.85, 0.85, 0.95))
		return
	if submerged or state == "roar" or state == "survive" or state == "intro":
		return
	dmg *= _armor()
	# la vita non scende sotto la soglia della fase finché la fase non cambia
	var floor_hp := 0.0
	if phase <= PHASES.size():
		floor_hp = max_hp * PHASES[phase - 1] - 1.0
	if hp - dmg < floor_hp and phase <= PHASES.size():
		dmg = maxf(0.0, hp - floor_hp)
	super.take_hit(dmg, dir, 0.0, can_burn)


func _armor() -> float:
	match phase:
		1:
			return 1.0 if open_t > 0.0 else ARMOR
		2:
			return EXPOSED_MULT if exposed_t > 0.0 else P2_ARMOR
		4:
			return KNEEL_MULT if state == "kneel" else 0.0
	return 1.0


func _stagger_time() -> float:
	return 0.0


func _contact_damage() -> float:
	return 0.0


func die() -> void:
	if is_fake:
		queue_free()
		return
	if water != null and is_instance_valid(water):
		water.queue_free()
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	if fake != null and is_instance_valid(fake):
		fake.queue_free()
	for h in get_tree().get_nodes_in_group("ammit_hearts"):
		h.queue_free()
	super.die()


func bot_escape(pos: Vector2) -> Vector2:
	var v := pos - global_position
	if state == "windup":
		match move:
			"morso", "carica":
				var reach := BITE_LEN if move == "morso" else CHARGE_LEN
				if absf(v.dot(aim.orthogonal())) < 40.0 and v.dot(aim) > -10.0 and v.dot(aim) < reach + 30.0:
					return aim.orthogonal() * (1.0 if v.dot(aim.orthogonal()) >= 0.0 else -1.0)
			"balzo":
				if pos.distance_to(target) < POUNCE_R + 18.0:
					return (pos - target).normalized()
			"spazzata":
				if v.length() < SWEEP_R + 20.0:
					return v.normalized()
	if state == "dive" and st < ERUPT_WARN + 0.2 and pos.distance_to(target) < ERUPT_R + 18.0:
		return (pos - target).normalized()
	for r in rain:
		var c: Vector2 = r[0]
		if not r[2] and pos.distance_to(c) < RAIN_R + 14.0:
			return (pos - c).normalized()
	if wave_r > 0.0:
		var pd := pos.distance_to(wave_at)
		if pd > wave_r and pd < wave_r + 40.0:
			return (pos - wave_at).normalized()
	return Vector2.ZERO


## Il bot sa quando può colpire: bilancia che pende, esposta, in ginocchio.
func bot_window() -> bool:
	return not is_fake and ((phase == 1 and open_t > 0.0) or (phase == 2 and exposed_t > 0.0) or phase == 3 or state == "kneel")


# ---------------------------------------------------------------- disegno

func _draw() -> void:
	if submerged:
		# l'ombra sott'acqua che ti segue, poi il cerchio dell'eruzione
		var c := target - global_position
		draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if st <= ERUPT_WARN:
			Enemy.warn_circle(self, c, ERUPT_R, 1.0 - st / ERUPT_WARN)
		return
	if is_fake:
		_draw_body(flash_t > 0.0)        # la menzogna non ha ombra
		return
	super._draw()


func _draw_body(flash: bool) -> void:
	_draw_warn()
	if wave_r > 0.0:
		draw_arc(wave_at - global_position, wave_r, 0.0, TAU, 64, Color(Enemy.WARN, 0.75), STOMP_HALF * 2.0)
	for r in rain:
		if not r[2]:
			Enemy.warn_circle(self, r[0] - global_position, RAIN_R, 1.0 - float(r[1]) / RAIN_WARN)
	var fur := _f(Color(0.82, 0.62, 0.32), flash)
	var hippo := _f(Color(0.55, 0.42, 0.42), flash)
	var croc := _f(Color(0.3, 0.46, 0.28), flash)
	var side := 1.0 if aim.x >= 0.0 else -1.0
	var crouch := 3.0 if state == "windup" else 0.0
	if open_t > 0.0 and phase == 1:
		draw_circle(Vector2(0, -14), 30.0, Color(Maat.LAW_COL, 0.1 + 0.08 * sin(t * 6.0)))
	if state == "kneel":
		draw_circle(Vector2(0, -14), 32.0, Color(Maat.LAW_COL, 0.16))
	# zampe posteriori d'ippopotamo, anteriori di leonessa
	var step := sin(t * 8.0) * 2.0 if state == "idle" else 0.0
	for k in [-1.0, 1.0]:
		_limb(Vector2(-side * 9 + k * 3, -8 + crouch), Vector2(-side * 9 + k * 3 + step * k, 0), hippo, 4.2)
		_limb(Vector2(side * 8 + k * 2.5, -10 + crouch), Vector2(side * 8 + k * 2.5 - step * k, 0), fur, 3.0)
	_op(_ell(Vector2(-side * 7, -13 + crouch), 11.0, 8.0, 14), hippo)
	_op(_ell(Vector2(side * 4, -15 + crouch), 11.0, 7.5, 14), fur)
	# criniera e collare
	_op(_ell(Vector2(side * 12, -20 + crouch), 7.0, 7.5, 12), _f(Color(0.62, 0.4, 0.18), flash))
	# testa di coccodrillo, la bocca si apre nel morso
	var h := Vector2(side * 16, -22 + crouch)
	var open := 4.0 if state == "active" or (state == "windup" and move == "morso") else 1.0
	_op(PackedVector2Array([h + Vector2(-side * 4, -4), h + Vector2(side * 16, -2.5 - open * 0.5), h + Vector2(side * 16, -0.5), h + Vector2(-side * 4, 0)]), croc)
	_op(PackedVector2Array([h + Vector2(-side * 4, 1), h + Vector2(side * 15, 1 + open * 0.3), h + Vector2(side * 15, 3 + open), h + Vector2(-side * 4, 4)]), croc)
	for i in range(5):
		var x := side * (2.0 + i * 3.0)
		draw_line(h + Vector2(x, -0.4), h + Vector2(x, 0.8), Color(0.95, 0.95, 0.85), 1.0)
	var eye := Color(1.0, 0.25, 0.15) if state == "windup" or state == "survive" else Color(1.0, 0.85, 0.2)
	draw_circle(h + Vector2(0, -4), 1.6, eye)
	# la bilancia della fase 1: i punti di piuma sopra la testa
	if phase == 1 and not is_fake:
		var need := FEATHER_NEED if Run.heart > 2 else (1 if not opened_once else 2)
		for i in range(need):
			var c := Vector2((i - (need - 1) / 2.0) * 10.0, -48)
			if i < feather_pts:
				Maat.feather(self, c, 0.6, Maat.LAW_COL)
			else:
				draw_arc(c, 3.0, 0.0, TAU, 10, Color(0.6, 0.55, 0.45, 0.7), 1.0)
	if state == "survive":
		var k := 1.0 - survive_t / maxf(1.0, survive_len)
		draw_arc(Vector2(0, -20), 38.0, -PI / 2.0, -PI / 2.0 + TAU * k, 48, Maat.LAW_COL, 3.0)
		Maat.feather(self, Vector2(0, -62), 1.2, Color(1.0, 0.97, 0.88, 0.4 + 0.6 * k))


func _draw_warn() -> void:
	if state != "windup":
		return
	match move:
		"morso":
			Enemy.warn_strip(self, Vector2.ZERO, aim, BITE_LEN, BITE_HALF + Enemy.PLAYER_R, 1.0 - st / BITE_WARN)
		"carica":
			Enemy.warn_strip(self, Vector2.ZERO, aim, CHARGE_LEN, CHARGE_HALF + Enemy.PLAYER_R, 1.0 - st / CHARGE_WARN)
		"balzo":
			Enemy.warn_circle(self, target - global_position, POUNCE_R, 1.0 - st / POUNCE_WARN)
		"pestata":
			Enemy.warn_circle(self, Vector2.ZERO, 22.0, 1.0 - st / STOMP_WARN)
		"spazzata":
			var half := deg_to_rad(SWEEP_CONE * 0.5)
			var pts := PackedVector2Array([Vector2(0, -8)])
			for i in range(15):
				pts.append(Vector2(0, -8) + aim.rotated(-half + 2.0 * half * i / 14.0) * (SWEEP_R + Enemy.PLAYER_R))
			draw_colored_polygon(pts, Color(Enemy.WARN, 0.12 + 0.3 * (1.0 - st / SWEEP_WARN)))


# ---------------------------------------------------------------- pezzi

## Un cuore dei dannati sputato sul pavimento (fase 1). Si spezza con un colpo: un punto di piuma. Se resta lì
## HEART_LIFE secondi Ammit lo riprende e guarisce.
class Heart extends Enemy:
	var owner_ammit: Node = null
	var life := 6.0

	func _ready() -> void:
		radius = 6.0
		no_reward = true
		super._ready()
		max_hp = 1.0
		hp = 1.0
		ka_value = 0
		add_to_group("ammit_hearts")
		collision_layer = 0
		collision_mask = 0

	func _hidden_scale() -> void:
		pass

	func _physics_process(delta: float) -> void:
		t += delta
		life -= delta
		queue_redraw()
		if life <= 0.0 and not dead:
			dead = true
			if owner_ammit != null and is_instance_valid(owner_ammit) and not owner_ammit.dead:
				owner_ammit.hp = minf(owner_ammit.max_hp, owner_ammit.hp + owner_ammit.max_hp * 0.02)
				Fx.float_text(owner_ammit.global_position + Vector2(0, -50), Lang.t("RIPRENDE UN CUORE"), Color(1.0, 0.35, 0.3))
			Fx.burst(global_position, Color(0.7, 0.1, 0.1), 10, 60.0)
			queue_free()

	func take_hit(_dmg: float, _dir: Vector2, _kb: float, _can_burn: bool = false) -> void:
		if dead:
			return
		dead = true
		Fx.burst(global_position, Color(0.95, 0.2, 0.2), 16, 90.0)
		Sfx.play_at("jar_break", global_position, 0.1)
		if owner_ammit != null and is_instance_valid(owner_ammit):
			owner_ammit.call("_add_feather", Lang.t("CUORE SPEZZATO"), global_position)
		queue_free()

	func _draw() -> void:
		var beat := 1.0 + 0.15 * sin(t * 8.0)
		var c := Color(0.8, 0.12, 0.12)
		var r := 4.0 * beat
		draw_circle(Vector2(-r * 0.45, -6), r * 0.6, c)
		draw_circle(Vector2(r * 0.45, -6), r * 0.6, c)
		draw_colored_polygon(PackedVector2Array([Vector2(-r, -5.8), Vector2(r, -5.8), Vector2(0, -6 + r * 1.2)]), c)
		draw_arc(Vector2(0, -6), 9.0, -PI / 2.0, -PI / 2.0 + TAU * (life / 6.0), 20, Color(1.0, 0.85, 0.5, 0.7), 1.2)


## L'acqua nera della fase 2: rallenta (come l'acqua alta), si vede ondeggiare.
class BlackWater extends Node2D:
	var center := Vector2.ZERO
	var radii := Vector2(170, 80)
	var t := 0.0

	func _ready() -> void:
		add_to_group("water")

	func contains(p: Vector2) -> bool:
		var q := (p - center) / radii
		return q.length() < 1.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in range(48):
			var a := TAU * i / 48.0
			var w := 1.0 + 0.03 * sin(a * 5.0 + t * 2.0)
			pts.append(center + Vector2(cos(a) * radii.x * w, sin(a) * radii.y * w))
		draw_colored_polygon(pts, Color(0.06, 0.05, 0.08, 0.75))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.4, 0.15, 0.15, 0.8), 2.0)


## Le Due Verità (fase 3): metà arena chiara e metà scura.
class TwoTruths extends Node2D:
	var area := Rect2()

	func _draw() -> void:
		if area.size.x <= 0.0:
			return
		var half := area.size.x / 2.0
		draw_rect(Rect2(area.position, Vector2(half, area.size.y)), Color(1.0, 0.95, 0.8, 0.12))
		draw_rect(Rect2(area.position + Vector2(half, 0), Vector2(half, area.size.y)), Color(0.05, 0.03, 0.08, 0.3))
		draw_line(area.position + Vector2(half, 0), area.position + Vector2(half, area.size.y), Color(Maat.GOLD, 0.6), 2.0)
