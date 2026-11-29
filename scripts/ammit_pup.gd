extends Enemy
## Cucciolo di Ammit (Sala delle Due Verità, blocco 29): testa di coccodrillo, corpo di leonessa, piccolo e
## veloce. Ti gira attorno, poi si acquatta (striscia rossa = la zona vera del balzo, 0,5 s) e balza in linea.
## Dopo il balzo resta fermo a riprendere fiato: è il momento di colpirlo. Ammit, nella seconda fase, li
## chiama e li divora per guarire.

const WINDUP := 0.5
const LEAP_SPEED := 290.0
const LEAP_TIME := 0.33
const LEAP_FROM := 100.0
const LEAP_HALF := 9.0
const BITE := 9.0

var state := "chase"
var st := 0.0
var aim := Vector2.RIGHT
var bit := false


func _ready() -> void:
	super._ready()
	add_to_group("ammit_pups")
	st = randf_range(0.6, 1.4)


func _behave(delta: float, to: Vector2) -> Vector2:
	st -= delta
	if to == Vector2.ZERO:
		return Vector2.ZERO
	var d := to.length()
	var u := to / d
	match state:
		"chase":
			aim = u
			if st <= 0.0 and d < LEAP_FROM:
				state = "windup"
				st = WINDUP
				Sfx.play_at("amheh_growl", global_position, 0.3)
				return Vector2.ZERO
			if d < 60.0:
				return _steer(u.orthogonal() * _side * speed, delta)    # gira attorno prima di balzare
			return _steer(u * speed, delta)
		"windup":
			if st > WINDUP * 0.5:
				aim = u
			if st <= 0.0:
				state = "leap"
				st = LEAP_TIME
				bit = false
			return Vector2.ZERO
		"leap":
			var p = get_tree().get_first_node_in_group("player")
			if not bit and p != null and touches(p):
				bit = true
				p.take_damage(BITE, global_position, self)
			if st <= 0.0:
				state = "recover"
				st = 0.8
			return aim * LEAP_SPEED
		"recover":
			if st <= 0.0:
				state = "chase"
				st = randf_range(1.0, 1.8)
			return Vector2.ZERO
	return Vector2.ZERO


func bot_escape(pos: Vector2) -> Vector2:
	var v := pos - global_position
	if (state == "windup" and st < 0.3) or state == "leap":
		if absf(v.dot(aim.orthogonal())) < touch_dist() + 6.0 and v.dot(aim) > -6.0 and v.length() < LEAP_SPEED * LEAP_TIME + 30.0:
			return aim.orthogonal() * (1.0 if v.dot(aim.orthogonal()) >= 0.0 else -1.0)
	return Vector2.ZERO


func _contact_damage() -> float:
	return 0.0


func _stagger_time() -> float:
	return 0.25


func _zones() -> void:
	Enemy.warn_strip(self, Vector2(0, -4), aim, LEAP_SPEED * LEAP_TIME, LEAP_HALF + Enemy.PLAYER_R, 0.0)


func _draw_body(flash: bool) -> void:
	if state == "windup":
		Enemy.warn_strip(self, Vector2(0, -4), aim, LEAP_SPEED * LEAP_TIME, LEAP_HALF + Enemy.PLAYER_R, 1.0 - st / WINDUP)
	var fur := _f(Color(0.78, 0.6, 0.3), flash)
	var croc := _f(Color(0.32, 0.5, 0.3), flash)
	var side := 1.0 if aim.x >= 0.0 else -1.0
	var crouch := 2.0 if state == "windup" else 0.0
	var step := sin(t * 14.0) * 1.6 if state == "chase" else 0.0
	for k in [-1.0, 1.0]:
		_limb(Vector2(k * 4.5, -4 + crouch), Vector2(k * 4.5 + step * k, 0), fur, 1.8)
	_op(_ell(Vector2(0, -6 + crouch), 8.0, 4.0, 12), fur)
	# coda di leonessa
	draw_line(Vector2(-side * 7, -6 + crouch), Vector2(-side * 12, -10 + sin(t * 5.0) * 2.0), _out(), 2.2)
	draw_line(Vector2(-side * 7, -6 + crouch), Vector2(-side * 12, -10 + sin(t * 5.0) * 2.0), fur, 1.2)
	# testa di coccodrillo: muso lungo con i denti
	var h := Vector2(side * 7.5, -9 + crouch)
	_op(PackedVector2Array([h + Vector2(-side * 3, -3), h + Vector2(side * 8, -1.5), h + Vector2(side * 8, 1.5), h + Vector2(-side * 3, 3)]), croc)
	var open := 1.5 if state == "leap" else 0.0
	draw_line(h + Vector2(0, 0.5 + open), h + Vector2(side * 7.5, 0.5 + open), Color(0.95, 0.95, 0.85), 1.0)
	draw_circle(h + Vector2(0, -2), 1.0, Color(1.0, 0.85, 0.2) if state != "windup" else Color(1.0, 0.3, 0.2))
