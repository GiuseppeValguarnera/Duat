extends Enemy
## Anima innocente (Sala delle Due Verità, legge «Non ho fatto del male al debole», blocco 29). Un'anima
## bianca che vaga tra i nemici senza attaccare. Colpirla appesantisce il cuore (una volta per anima); poi fugge
## e svanisce. Non si mira mai da sola (mira assistita, Occhio, rimbalzi, spiriti la ignorano): la colpisce
## solo chi colpisce alla cieca, con un colpo ad area o una freccia lanciata male. A stanza ripulita se ne va.

var innocent := true
var fled := false
var guilty := false                    ## fugge perché colpita (rossa) o se ne va in pace (bianca)
var wander := Vector2.ZERO
var wt := 0.0
var fade := 1.0


func _ready() -> void:
	super._ready()
	add_to_group("innocents")
	ka_value = 0
	no_reward = true
	if contact != null:
		contact.monitoring = false


func _hidden_scale() -> void:
	pass


func _physics_process(delta: float) -> void:
	if fled:
		fade -= delta * 1.3
		modulate.a = maxf(0.0, fade)
		position.y -= 22.0 * delta
		t += delta
		queue_redraw()
		if fade <= 0.0:
			queue_free()
		return
	super._physics_process(delta)


func _behave(delta: float, to: Vector2) -> Vector2:
	wt -= delta
	if wt <= 0.0:
		wt = randf_range(1.4, 2.8)
		wander = Vector2.from_angle(randf() * TAU) * speed
	if to != Vector2.ZERO and to.length() < 46.0:
		return _steer(-to.normalized() * speed * 1.2, delta)       # si scosta dall'eroe
	return _steer(wander, delta)


func take_hit(_dmg: float, _dir: Vector2, _kb: float, _can_burn: bool = false) -> void:
	if fled or dead:
		return
	guilty = true
	_leave()
	Fx.float_text(global_position + Vector2(0, -26), Lang.t("UN INNOCENTE!"), Maat.SIN)
	Fx.burst(global_position + Vector2(0, -10), Color(1.0, 0.85, 0.85), 18, 80.0)
	Sfx.play_at("orb_pop", global_position, 0.1)
	var l := Maat.laws_of(get_tree())
	if l != null:
		l.breach("debole")
	else:
		Run.add_heart(1, "debole")


## A stanza ripulita: se ne va in pace (niente peso).
func depart() -> void:
	if fled:
		return
	_leave()
	Fx.burst(global_position + Vector2(0, -10), Color(1.0, 1.0, 0.95), 12, 50.0)


func _leave() -> void:
	fled = true
	dead = true                          # da ora nessuno la colpisce più
	remove_from_group("enemies")
	collision_layer = 0


func _contact_damage() -> float:
	return 0.0


func _stagger_time() -> float:
	return 0.0


## Una figura bianca e trasparente, senza volto, con un piccolo ankh luminoso sul petto.
func _draw_body(_flash: bool) -> void:
	var body := Color(0.95, 0.95, 1.0, 0.72) if not guilty else Color(1.0, 0.6, 0.6, 0.75)
	var bob := sin(t * 2.4 + seed_offset) * 1.5
	draw_circle(Vector2(0, -8 + bob), 10.0, Color(1.0, 1.0, 0.95, 0.12))
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 0 + bob), Vector2(5, 0 + bob), Vector2(4, -10 + bob), Vector2(-4, -10 + bob)]), body)
	draw_circle(Vector2(0, -13 + bob), 3.6, body)
	# l'ankh sul petto: il segno della vita (non si toccano i vivi del cuore)
	var a := Vector2(0, -6 + bob)
	draw_arc(a + Vector2(0, -2.2), 1.4, 0.0, TAU, 8, Maat.GOLD, 1.0)
	draw_line(a + Vector2(0, -0.8), a + Vector2(0, 2.5), Maat.GOLD, 1.0)
	draw_line(a + Vector2(-1.6, 0.0), a + Vector2(1.6, 0.0), Maat.GOLD, 1.0)
