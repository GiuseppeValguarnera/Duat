extends Enemy
## Un giudice del Tribunale dei Tre (guardiano della Sala delle Due Verità, blocco 29). Tre insieme, una sola
## barra; li regola scripts/tribunal.gd: SOLO CHI TIENE LA PIUMA DI MA'AT SI FERISCE (gli altri prendono
## l'8%), e gli attacchi si danno il turno. Ognuno ha due mosse, tutte con l'avviso vero:
##  0 Hept-shet, Abbraccia-Fiamma: RAGGIO (striscia lunga che smette di seguirti a metà) e FIAMME (tre cerchi).
##  1 Set-qesu, Spezza-Ossa: BALZO (cerchio, poi un'onda d'urto ad anello: si salta con lo scatto) e SPAZZATA
##    (ventaglio davanti).
##  2 Am-khaibit, Divoratore d'Ombre: SVANISCE (non si vede e non si colpisce) e riappare ALLE SPALLE con un
##    cerchio; OMBRE (tre dardi a ventaglio).
## Rimasto solo, prende la piuma per sempre e usa anche le mosse dei caduti, legate a coppie.

@warning_ignore("unused_signal")
signal summon(kinds: Array)        # il gioco lo collega a ogni guardiano (i giudici non chiamano rinforzi)

const NAMES := ["Hept-shet, Abbraccia-Fiamma", "Set-qesu, Spezza-Ossa", "Am-khaibit, Divoratore d'Ombre"]
const COLORS := [Color(0.95, 0.42, 0.15), Color(0.88, 0.84, 0.74), Color(0.45, 0.3, 0.65)]
const OFF_MULT := 0.08               ## danni a chi NON ha la piuma
const BoltScript := preload("res://scripts/enemy_bolt.gd")

# fuoco
const RAY_LEN := 330.0
const RAY_HALF := 12.0
const RAY_WARN := 0.8
const RAY_TIME := 0.35
const RAY_DMG := 14.0
const FLAME_R := 26.0
const FLAME_WARN := 0.85
const FLAME_DMG := 12.0
# ossa
const LEAP_R := 42.0
const LEAP_WARN := 0.8
const LEAP_DMG := 16.0
const WAVE_SPEED := 190.0
const WAVE_MAX := 115.0
const WAVE_HALF := 7.0
const WAVE_DMG := 10.0
const SWEEP_R := 62.0
const SWEEP_CONE := 120.0
const SWEEP_WARN := 0.6
const SWEEP_DMG := 14.0
# ombre
const VANISH_TIME := 1.1
const BACK_WARN := 0.6
const BACK_R := 28.0
const BACK_DMG := 14.0
const SHADE_WARN := 0.6
const SHADE_SPEED := 175.0
const SHADE_DMG := 9.0

var who := 0
var court: Node = null                ## il Tribunale (tribunal.gd)
var feather := false
var state := "idle"
var st := 0.0
var move := ""
var aim := Vector2.RIGHT
var target := Vector2.ZERO
var targets: Array = []
var hit_done := false
var wave_r := -1.0
var wave_at := Vector2.ZERO
var wave_hit := false
var hidden_now := false
var queue: Array = []                 ## mosse legate ancora da fare in questo turno
var fury := false
var since_feather := 0.0              ## danni presi da quando ha la piuma (per passarla presto)


func _ready() -> void:
	miniboss = true
	stun_immune = true
	super._ready()
	add_to_group("judges")
	st = 1.0 + who * 0.6


func _behave(delta: float, to: Vector2) -> Vector2:
	st -= delta
	_wave(delta)
	if to == Vector2.ZERO:
		return Vector2.ZERO
	var d := to.length()
	var u := to / d
	match state:
		"idle":
			aim = u
			if st <= 0.0 and court != null and court.call("may_attack", self):
				_next_move()
				return Vector2.ZERO
			var keep := 150.0 if who == 0 else (70.0 if who == 1 else 110.0)
			var sp := speed * (1.15 if fury else 1.0)
			if d > keep + 30.0:
				return _steer(u * sp, delta)
			if d < keep - 30.0:
				return _steer(-u * sp * 0.8, delta)
			return _steer(u.orthogonal() * _side * sp * 0.6, delta)
		"windup":
			return _windup(delta, to, d, u)
		"active":
			return _active(delta, to, d, u)
		"recover":
			if st <= 0.0:
				if not queue.is_empty():
					_start(queue.pop_front())
				else:
					state = "idle"
					st = randf_range(1.0, 1.6) * (0.7 if fury else 1.0)
					if court != null:
						court.call("done_attack", self)
			return Vector2.ZERO
	return Vector2.ZERO


## Le mosse di questo giudice (rimasto solo: anche quelle dei caduti).
func _moves() -> Array:
	var own := [["raggio", "fiamme"], ["balzo", "spazzata"], ["svanisce", "ombre"]]
	if fury:
		return own[0] + own[1] + own[2]
	return own[who]


func _next_move() -> void:
	var list := _moves()
	var first: String = list.pick_random()
	queue.clear()
	var chain := 1
	if court != null:
		chain = int(court.call("chain_len"))
	for i in range(chain - 1):
		queue.append(list.pick_random())
	_start(first)


func _start(m: String) -> void:
	move = m
	state = "windup"
	hit_done = false
	var p = get_tree().get_first_node_in_group("player")
	var pp: Vector2 = p.global_position if p != null else global_position
	aim = (pp - global_position).normalized()
	target = pp
	targets.clear()
	match m:
		"raggio":
			st = RAY_WARN
			Sfx.play_at("amheh_growl", global_position, 0.2)
		"fiamme":
			st = FLAME_WARN
			targets = [pp, pp + Vector2(randf_range(-60, 60), randf_range(-40, 40)), pp + Vector2(randf_range(-60, 60), randf_range(-40, 40))]
			Sfx.play_at("mummy_windup", global_position, 0.2)
		"balzo":
			st = LEAP_WARN
			Sfx.play_at("amheh_growl", global_position, 0.2)
		"spazzata":
			st = SWEEP_WARN
			Sfx.play_at("mummy_windup", global_position, 0.2)
		"svanisce":
			st = VANISH_TIME
			hidden_now = true
			Fx.burst(global_position + Vector2(0, -14), Color(0.2, 0.12, 0.3), 20, 80.0)
			Sfx.play_at("orb_pop", global_position, 0.2)
		"ombre":
			st = SHADE_WARN
			Sfx.play_at("mummy_windup", global_position, 0.2)


func _windup(_delta: float, to: Vector2, _d: float, u: Vector2) -> Vector2:
	match move:
		"raggio":
			if st > RAY_WARN * 0.5:
				aim = u                     # smette di seguirti a metà avviso
			if st <= 0.0:
				state = "active"
				st = RAY_TIME
				Sfx.play_at("serpent_strike", global_position, 0.1)
		"fiamme":
			if st <= 0.0:
				var p = get_tree().get_first_node_in_group("player")
				for q in targets:
					var c: Vector2 = q
					Fx.burst(c, Color(1.0, 0.5, 0.15), 14, 90.0)
					if p != null and not p.dead and p.global_position.distance_to(c) < FLAME_R + Enemy.PLAYER_R:
						p.take_damage(FLAME_DMG, c, self, "giudice_fiamme")
				_recover(0.6)
		"balzo":
			if st > LEAP_WARN * 0.5:
				target = global_position + to   # il cerchio si ferma a metà avviso
			if st <= 0.0:
				global_position = target
				reset_physics_interpolation()
				Fx.shake(5.0)
				Fx.burst(global_position, Color(0.85, 0.8, 0.7), 24, 120.0)
				Sfx.play_at("amheh_land", global_position, 0.05)
				var p = get_tree().get_first_node_in_group("player")
				if p != null and not p.dead and p.global_position.distance_to(global_position) < LEAP_R + Enemy.PLAYER_R:
					p.take_damage(LEAP_DMG, global_position, self, "giudice_balzo")
				wave_r = LEAP_R
				wave_at = global_position
				wave_hit = false
				_recover(0.9)
		"spazzata":
			if st > SWEEP_WARN * 0.5:
				aim = u
			if st <= 0.0:
				var p = get_tree().get_first_node_in_group("player")
				if p != null and not p.dead:
					var v: Vector2 = p.global_position - global_position
					if v.length() < SWEEP_R + Enemy.PLAYER_R and absf(aim.angle_to(v)) <= deg_to_rad(SWEEP_CONE * 0.5):
						p.take_damage(SWEEP_DMG, global_position, self)
				Sfx.play_at("swing", global_position, 0.1)
				_recover(0.7)
		"svanisce":
			if st <= 0.0:
				# riappare alle spalle: dove l'eroe NON guarda, a 34 px
				var p = get_tree().get_first_node_in_group("player")
				var behind := Vector2.DOWN
				if p != null:
					var face: Vector2 = p.get("facing") if p.get("facing") is Vector2 else Vector2.RIGHT
					behind = -face.normalized() if face != Vector2.ZERO else Vector2.DOWN
					target = p.global_position + behind * 34.0
				var g = get_tree().current_scene
				if g != null and g.has_method("_in_floor") and not g._in_floor(target, 10.0):
					target = p.global_position - behind * 34.0 if p != null else global_position
				move = "colpo_ombra"
				st = BACK_WARN
		"colpo_ombra":
			if st <= 0.0:
				global_position = target
				reset_physics_interpolation()
				hidden_now = false
				Fx.burst(global_position + Vector2(0, -14), Color(0.35, 0.2, 0.5), 20, 90.0)
				var p = get_tree().get_first_node_in_group("player")
				if p != null and not p.dead and p.global_position.distance_to(global_position) < BACK_R + Enemy.PLAYER_R:
					p.take_damage(BACK_DMG, global_position, self, "giudice_ombra")
				_recover(0.9)
		"ombre":
			if st > SHADE_WARN * 0.5:
				aim = u
			if st <= 0.0:
				for i in range(3):
					var dr := aim.rotated(deg_to_rad(-22.0 + 22.0 * i))
					var bolt: Area2D = BoltScript.new()
					bolt.direction = dr
					bolt.speed = SHADE_SPEED
					bolt.damage = SHADE_DMG
					bolt.shooter = self
					bolt.life = 1.6
					get_parent().add_child(bolt)
					bolt.global_position = global_position + Vector2(0, -12) + dr * 10.0
				Sfx.play_at("dart", global_position, 0.2)
				_recover(0.6)
	return Vector2.ZERO


func _active(_delta: float, _to: Vector2, _d: float, _u: Vector2) -> Vector2:
	if move == "raggio":
		var p = get_tree().get_first_node_in_group("player")
		if not hit_done and p != null and not p.dead:
			var v: Vector2 = p.global_position - global_position
			var along := v.dot(aim)
			if along > 0.0 and along < RAY_LEN and absf(v.dot(aim.orthogonal())) < RAY_HALF + Enemy.PLAYER_R:
				if p.take_damage(RAY_DMG, global_position, self, "giudice_raggio"):
					hit_done = true
		if st <= 0.0:
			_recover(0.7)
	return Vector2.ZERO


func _recover(secs: float) -> void:
	state = "recover"
	st = secs * (0.75 if fury else 1.0)


## L'onda d'urto dopo il balzo: un anello che si allarga; si salta con lo scatto.
func _wave(delta: float) -> void:
	if wave_r < 0.0:
		return
	var before := wave_r
	wave_r += WAVE_SPEED * delta
	var p = get_tree().get_first_node_in_group("player")
	if not wave_hit and p != null and not p.dead:
		var pd: float = p.global_position.distance_to(wave_at)
		if pd >= before - WAVE_HALF - Enemy.PLAYER_R and pd <= wave_r + WAVE_HALF + Enemy.PLAYER_R:
			if p.take_damage(WAVE_DMG, wave_at, self, "giudice_onda"):
				wave_hit = true
	if wave_r > WAVE_MAX:
		wave_r = -1.0


func set_feather(on: bool) -> void:
	feather = on
	since_feather = 0.0
	if on:
		Fx.burst(global_position + Vector2(0, -30), Maat.LAW_COL, 18, 70.0)


func take_hit(dmg: float, dir: Vector2, kb: float, can_burn: bool = false) -> void:
	if dead or hidden_now:
		return
	if not feather:
		dmg *= OFF_MULT
		if randf() < 0.3:
			Fx.float_text(global_position + Vector2(0, -34), Lang.t("NON HA LA PIUMA"), Color(0.8, 0.8, 0.75))
	else:
		since_feather += dmg
	super.take_hit(dmg, dir, kb * 0.2, can_burn)
	if feather and court != null and is_instance_valid(court):
		court.call("on_holder_hit", self)


func _stagger_time() -> float:
	return 0.0


func _contact_damage() -> float:
	return 0.0


func bot_escape(pos: Vector2) -> Vector2:
	var v := pos - global_position
	if state == "windup":
		match move:
			"raggio", "spazzata", "ombre":
				if absf(v.dot(aim.orthogonal())) < 30.0 and v.dot(aim) > 0.0:
					return aim.orthogonal() * (1.0 if v.dot(aim.orthogonal()) >= 0.0 else -1.0)
			"balzo":
				if pos.distance_to(target) < LEAP_R + 16.0:
					return (pos - target).normalized()
			"colpo_ombra":
				if pos.distance_to(target) < BACK_R + 16.0:
					return (pos - target).normalized()
			"fiamme":
				for q in targets:
					var c: Vector2 = q
					if pos.distance_to(c) < FLAME_R + 14.0:
						return (pos - c).normalized()
	if wave_r > 0.0:
		var pd := pos.distance_to(wave_at)
		if pd > wave_r and pd < wave_r + 40.0:
			return (pos - wave_at).normalized()
	return Vector2.ZERO


func _zones() -> void:
	pass


func _draw() -> void:
	if hidden_now and move != "colpo_ombra":
		return
	if hidden_now:
		Enemy.warn_circle(self, target - global_position, BACK_R, 1.0 - st / BACK_WARN)
		return
	super._draw()


func _draw_body(flash: bool) -> void:
	_draw_warn()
	if wave_r > 0.0:
		draw_arc(wave_at - global_position, wave_r, 0.0, TAU, 56, Color(Enemy.WARN, 0.7), WAVE_HALF * 2.0)
	var col: Color = COLORS[who]
	var robe := _f(col.darkened(0.15) if feather else col.darkened(0.45), flash)
	var gold := _f(GOLD if feather else Color(0.55, 0.48, 0.35), flash)
	var bob := sin(t * 1.5 + seed_offset) * 1.2
	if feather:
		draw_circle(Vector2(0, -2), 20.0, Color(Maat.LAW_COL, 0.12 + 0.06 * sin(t * 3.0)))
		draw_arc(Vector2(0, -2), 18.0, 0.0, TAU, 32, Color(Maat.LAW_COL, 0.7), 1.6)
	_op(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(7, -24 + bob), Vector2(-7, -24 + bob)]), robe)
	draw_line(Vector2(-8, -8), Vector2(8, -8), gold, 2.0)
	# la maschera del giudice: fuoco, osso o ombra
	var h := Vector2(0, -30 + bob)
	match who:
		0:
			_op(_ell(h, 6.5, 6.5, 12), _f(Color(0.9, 0.5, 0.2), flash))
			for i in range(5):
				var a := -PI * 0.9 + i * PI * 0.2
				draw_line(h + Vector2.from_angle(a) * 6.0, h + Vector2.from_angle(a) * (10.0 + sin(t * 8.0 + i) * 1.5), Color(1.0, 0.7, 0.2), 1.6)
		1:
			_op(_ell(h, 6.0, 7.0, 12), _f(Color(0.92, 0.9, 0.8), flash))
			draw_line(h + Vector2(-3, 3), h + Vector2(3, 3), _out(), 1.2)
		2:
			_op(_ell(h, 6.5, 6.5, 12), _f(Color(0.18, 0.12, 0.26), flash))
	var eye := Color(1.0, 0.25, 0.15) if state == "windup" or state == "active" else Color(1.0, 0.9, 0.5)
	draw_circle(h + Vector2(-2.4, -0.6), 1.1, eye)
	draw_circle(h + Vector2(2.4, -0.6), 1.1, eye)
	if feather:
		Maat.feather(self, Vector2(0, -48 + sin(t * 2.0) * 2.0), 1.2, Color(1.0, 0.97, 0.88))


func _draw_warn() -> void:
	if state != "windup" and state != "active":
		return
	match move:
		"raggio":
			var k := 1.0 - st / RAY_WARN if state == "windup" else 1.0
			Enemy.warn_strip(self, Vector2(0, -14), aim, RAY_LEN, RAY_HALF + Enemy.PLAYER_R, k)
			if state == "active":
				var side := aim.orthogonal() * RAY_HALF
				var a := Vector2(0, -14)
				var b := a + aim * RAY_LEN
				draw_colored_polygon(PackedVector2Array([a + side, b + side, b - side, a - side]), Color(1.0, 0.75, 0.3, 0.85))
		"fiamme":
			for q in targets:
				var c: Vector2 = q
				Enemy.warn_circle(self, c - global_position, FLAME_R, 1.0 - st / FLAME_WARN)
		"balzo":
			Enemy.warn_circle(self, target - global_position, LEAP_R, 1.0 - st / LEAP_WARN)
		"spazzata":
			var half := deg_to_rad(SWEEP_CONE * 0.5)
			var pts := PackedVector2Array([Vector2(0, -6)])
			for i in range(13):
				pts.append(Vector2(0, -6) + aim.rotated(-half + 2.0 * half * i / 12.0) * (SWEEP_R + Enemy.PLAYER_R))
			var k2 := 1.0 - st / SWEEP_WARN
			draw_colored_polygon(pts, Color(Enemy.WARN, 0.12 + 0.3 * k2))
		"ombre":
			for i in range(3):
				var dr := aim.rotated(deg_to_rad(-22.0 + 22.0 * i))
				Enemy.warn_strip(self, Vector2(0, -12) + dr * 10.0, dr, SHADE_SPEED * 1.6, 5.0, 1.0 - st / SHADE_WARN)
