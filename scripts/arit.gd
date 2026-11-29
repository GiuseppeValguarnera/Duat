extends Enemy
## Custode delle Porte (Arit del Libro delle Porte, Sala delle Due Verità, blocco 29): due coltelli e una
## guardia. Si avvicina con i coltelli incrociati (GUARDIA): i colpi che arrivano DAVANTI vengono parati e lui
## risponde subito con un fendente (0,45 s d'avviso). I colpi di lato o alle spalle passano; un colpo
## pesante (caricato, lancia lanciata, tiro carico, Arte) spezza la guardia. Poi attacca: tre fendenti a
## ventaglio, e dopo il terzo resta SCOPERTO (×1,3) per un attimo. Si legge: guardia → combo → scoperto.

const GUARD_TIME := 2.2
const CUT_WINDUP := 0.45
const CUT_RANGE := 36.0
const CUT_CONE := 70.0               ## gradi del ventaglio
const CUT_DMG := 8.0
const OPEN_TIME := 1.0
const BLOCK_DOT := 0.45              ## davanti = entro ~63° dal fronte

var state := "guard"
var st := 0.0
var facing := Vector2.RIGHT
var cuts_left := 0
var counter := false
var cut_dir := Vector2.RIGHT


func _ready() -> void:
	super._ready()
	st = GUARD_TIME


func _behave(delta: float, to: Vector2) -> Vector2:
	st -= delta
	if to == Vector2.ZERO:
		return Vector2.ZERO
	var d := to.length()
	var u := to / d
	match state:
		"guard":
			facing = facing.slerp(u, minf(1.0, delta * 5.0)).normalized()
			if st <= 0.0 and d < CUT_RANGE + 20.0:
				_start_cut(3)
				return Vector2.ZERO
			if st <= -2.5:
				st = GUARD_TIME            # troppo lontano: torna a guardare
			return _steer(u * speed * (0.55 if d < 60.0 else 1.0), delta)
		"windup":
			if st > CUT_WINDUP * 0.5:
				cut_dir = u
				facing = u
			if st <= 0.0:
				_cut()
			return Vector2.ZERO
		"open":
			if st <= 0.0:
				state = "guard"
				st = GUARD_TIME
			return Vector2.ZERO
		"broken":
			if st <= 0.0:
				state = "guard"
				st = GUARD_TIME * 0.6
			return Vector2.ZERO
	return Vector2.ZERO


func _start_cut(n: int) -> void:
	cuts_left = n
	state = "windup"
	st = CUT_WINDUP
	Sfx.play_at("mummy_windup", global_position, 0.25)


func _cut() -> void:
	cuts_left -= 1
	Sfx.play_at("swing", global_position, 0.2)
	var p = get_tree().get_first_node_in_group("player")
	if p != null and not p.dead:
		var v: Vector2 = p.global_position - global_position
		if v.length() < CUT_RANGE + Enemy.PLAYER_R and absf(cut_dir.angle_to(v)) <= deg_to_rad(CUT_CONE * 0.5):
			p.take_damage(CUT_DMG, global_position, self)
	if counter:
		counter = false
		state = "guard"
		st = GUARD_TIME * 0.5
	elif cuts_left > 0:
		state = "windup"
		st = CUT_WINDUP
	else:
		state = "open"
		st = OPEN_TIME


func take_hit(dmg: float, dir: Vector2, kb: float, can_burn: bool = false) -> void:
	if dead:
		return
	if state == "guard" and dir != Vector2.ZERO and facing.dot(-dir.normalized()) > BLOCK_DOT:
		if Run.heavy_strike or Run.art_striking:
			state = "broken"                 # il colpo pesante spezza la guardia
			st = 1.0
			Fx.float_text(global_position + Vector2(0, -30), Lang.t("GUARDIA SPEZZATA"), Color(1.0, 0.85, 0.45))
			super.take_hit(dmg, dir, kb, can_burn)
			return
		Sfx.play_at("hit", global_position, 0.3)
		Fx.burst(global_position + facing * 9.0 + Vector2(0, -12), Color(1.0, 0.85, 0.45), 8, 70.0)
		Fx.float_text(global_position + Vector2(0, -30), Lang.t("PARATO"), Color(0.95, 0.85, 0.55))
		flash_t = 0.05
		if not counter:
			counter = true                   # risponde subito, con l'avviso vero
			cuts_left = 1
			state = "windup"
			st = CUT_WINDUP
		return
	super.take_hit(dmg * (1.3 if state == "open" else 1.0), dir, kb * 0.6, can_burn)


func blocks(dir: Vector2) -> bool:
	return state == "guard" and dir != Vector2.ZERO and facing.dot(-dir.normalized()) > BLOCK_DOT and not Run.heavy_strike


func bot_escape(pos: Vector2) -> Vector2:
	if state != "windup" or st > 0.3:
		return Vector2.ZERO
	var v := pos - global_position
	if v.length() < CUT_RANGE + 14.0:
		return v.normalized()
	return Vector2.ZERO


func _contact_damage() -> float:
	return 0.0


func _stagger_time() -> float:
	return 0.2 if state == "open" or state == "broken" else 0.0


func _zones() -> void:
	_cone(0.0)


func _cone(k: float) -> void:
	var half := deg_to_rad(CUT_CONE * 0.5)
	var pts := PackedVector2Array([Vector2(0, -6)])
	for i in range(9):
		pts.append(Vector2(0, -6) + cut_dir.rotated(-half + 2.0 * half * i / 8.0) * (CUT_RANGE + Enemy.PLAYER_R))
	draw_colored_polygon(pts, Color(Enemy.WARN, 0.12 + 0.3 * k))
	pts.append(pts[0])
	draw_polyline(pts, Color(Enemy.WARN, 0.6 + 0.3 * k), 1.4)


## Un demone guardiano dalla pelle verde scura e la testa di leone, gonnellino bianco, due coltelli. In
## guardia li tiene incrociati davanti (scintillano d'oro); scoperto, le braccia cadono.
func _draw_body(flash: bool) -> void:
	if state == "windup":
		_cone(1.0 - st / CUT_WINDUP)
	var skin := _f(Color(0.24, 0.38, 0.28), flash)
	var mane := _f(Color(0.7, 0.45, 0.2), flash)
	var kilt := _f(Color(0.92, 0.9, 0.84), flash)
	var step := sin(t * 8.0) * 1.6 if state == "guard" and velocity.length() > 5.0 else 0.0
	_limb(Vector2(-2.8, -8), Vector2(-3 - step, 0), skin, 2.2)
	_limb(Vector2(2.8, -8), Vector2(3 + step, 0), skin, 2.2)
	_op(PackedVector2Array([Vector2(-6, -11), Vector2(6, -11), Vector2(7, -5), Vector2(-7, -5)]), kilt)
	_op(PackedVector2Array([Vector2(-5.5, -21), Vector2(5.5, -21), Vector2(5, -11), Vector2(-5, -11)]), skin)
	var fx := facing.x
	var guard := state == "guard"
	var down := state == "open" or state == "broken"
	for sx in [-1.0, 1.0]:
		var hand := Vector2(sx * 3.0 + fx * 5.0, -16.0) if guard else Vector2(sx * 8.0, -9.0 if down else -18.0)
		_limb(Vector2(sx * 5.0, -20), hand, skin, 1.8)
		var kd := Vector2(-sx * 0.7, -0.7).normalized() if guard else Vector2(sx * 0.2, -1.0).normalized()
		draw_line(hand, hand + kd * 8.0, _out(), 2.6)
		draw_line(hand, hand + kd * 7.5, Color(1.0, 0.86, 0.45) if guard else Color(0.88, 0.88, 0.95), 1.4)
	# testa di leone con la criniera
	var h := Vector2(fx * 1.5, -25.5)
	_op(_ell(h, 5.4, 5.0, 12), mane)
	_op(_ell(h + Vector2(fx * 1.2, 0.5), 3.4, 3.2, 10), _f(Color(0.85, 0.65, 0.35), flash))
	var eye := Color(1.0, 0.3, 0.15) if state == "windup" else Color(1.0, 0.9, 0.4)
	draw_circle(h + Vector2(fx * 1.2 - 1.2, -0.4), 0.8, eye)
	draw_circle(h + Vector2(fx * 1.2 + 1.2, -0.4), 0.8, eye)
