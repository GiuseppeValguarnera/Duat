extends Enemy
## Assessore (Sala delle Due Verità, blocco 29): uno dei 42 giudici, mascherato, che non combatte con le mani.
## Pronuncia la SENTENZA: un anello rosso compare attorno a lui (raggio RING_R0, 0,55 s di avviso fermo) e poi
## si stringe verso di lui. Fa male a chi attraversa: chi è FUORI dall'anello è salvo; chi è dentro deve
## scattargli attraverso (lo scatto rende intoccabili) o stargli proprio addosso. Fragile da vicino.

const RING_R0 := 140.0
const RING_END := 14.0
const RING_HALF := 8.0               ## mezza larghezza della fascia che ferisce
const WARN_TIME := 0.55
const SHRINK := 1.5
const DMG := 10.0
const KEEP_MIN := 110.0
const KEEP_MAX := 200.0

var state := "move"
var st := 0.0
var ring_r := RING_R0
var hit_done := false
var rings_left := 0


func _ready() -> void:
	super._ready()
	st = randf_range(1.8, 3.0)


func _behave(delta: float, to: Vector2) -> Vector2:
	st -= delta
	if to == Vector2.ZERO:
		return Vector2.ZERO
	var d := to.length()
	var u := to / d
	match state:
		"move":
			if st <= 0.0 and d < 260.0:
				state = "warn"
				st = WARN_TIME
				ring_r = RING_R0
				hit_done = false
				rings_left = 1 if elite else 0
				Sfx.play_at("mummy_windup", global_position, 0.2)
				return Vector2.ZERO
			if d < KEEP_MIN:
				return _steer(-u * speed * 1.2, delta)
			if d > KEEP_MAX:
				return _steer(u * speed, delta)
			return _steer(u.orthogonal() * _side * speed * 0.5, delta)
		"warn":
			if st <= 0.0:
				state = "shrink"
				st = SHRINK
				Sfx.play_at("amheh_growl", global_position, 0.2)
			return Vector2.ZERO
		"shrink":
			var before := ring_r
			ring_r = lerpf(RING_END, RING_R0, clampf(st / SHRINK, 0.0, 1.0))
			var p = get_tree().get_first_node_in_group("player")
			if not hit_done and p != null and not p.dead:
				var pd: float = p.global_position.distance_to(global_position)
				# la fascia è passata sopra l'eroe in questo fotogramma (o ci sta sopra)
				if pd <= before + RING_HALF + Enemy.PLAYER_R and pd >= ring_r - RING_HALF - Enemy.PLAYER_R:
					if p.take_damage(DMG, global_position, self):
						hit_done = true
			if st <= 0.0:
				if rings_left > 0:
					rings_left -= 1
					state = "warn"
					st = WARN_TIME * 0.8
					ring_r = RING_R0
					hit_done = false
				else:
					state = "recover"
					st = 0.9
			return Vector2.ZERO
		"recover":
			if st <= 0.0:
				state = "move"
				st = randf_range(3.2, 4.6)
			return Vector2.ZERO
	return Vector2.ZERO


func bot_escape(pos: Vector2) -> Vector2:
	if state != "warn" and state != "shrink":
		return Vector2.ZERO
	var v := pos - global_position
	if v.length() < ring_r + 30.0:
		return v.normalized()            # fuori dall'anello
	return Vector2.ZERO


func _contact_damage() -> float:
	return 0.0


func _stagger_time() -> float:
	return 0.25 if state == "move" else 0.0


func _zones() -> void:
	if state == "warn" or state == "shrink":
		draw_arc(Vector2(0, -2), ring_r, 0.0, TAU, 64, Color(1, 0.3, 0.2, 0.8), RING_HALF * 2.0)


## Un giudice seduto su nulla: tunica bianca lunga, maschera d'oro con gli occhi neri, una piuma in mano.
## Quando pronuncia la sentenza alza la piuma e gli occhi si accendono di rosso.
func _draw_body(flash: bool) -> void:
	if state == "warn" or state == "shrink":
		var k := 1.0 - st / WARN_TIME if state == "warn" else 1.0
		var band := Color(Enemy.WARN, 0.25 + 0.3 * k) if state == "warn" else Color(Enemy.WARN, 0.75)
		draw_arc(Vector2(0, -2), ring_r, 0.0, TAU, 72, band, RING_HALF * 2.0 if state == "shrink" else 2.0 + 4.0 * k)
		if state == "warn":
			draw_arc(Vector2(0, -2), ring_r, 0.0, TAU, 72, Color(Enemy.WARN, 0.12), RING_HALF * 2.0)
	var robe := _f(Color(0.92, 0.9, 0.84), flash)
	var gold := _f(GOLD, flash)
	var bob := sin(t * 1.6 + seed_offset) * 1.2
	_op(PackedVector2Array([Vector2(-7, 0), Vector2(7, 0), Vector2(5, -18 + bob), Vector2(-5, -18 + bob)]), robe)
	draw_line(Vector2(-6, -6), Vector2(6, -6), _f(Color(0.2, 0.35, 0.7), flash), 1.6)
	_op(_ell(Vector2(0, -23 + bob), 5.0, 5.6, 12), gold)
	var eye := Color(1.0, 0.25, 0.15) if state != "move" and state != "recover" else Color(0.05, 0.04, 0.06)
	draw_rect(Rect2(-3.2, -24.5 + bob, 2.4, 1.4), eye)
	draw_rect(Rect2(0.8, -24.5 + bob, 2.4, 1.4), eye)
	draw_rect(Rect2(-5.5, -29 + bob, 11, 2.2), _f(Color(0.15, 0.2, 0.5), flash))
	var up := 1.0 if state == "warn" or state == "shrink" else 0.0
	var hand := Vector2(8, -12 - 10 * up + bob)
	_limb(Vector2(4, -15 + bob), hand, robe, 1.6)
	Maat.feather(self, hand + Vector2(1, -8), 0.75, _f(Color(0.98, 0.97, 0.9), flash))
