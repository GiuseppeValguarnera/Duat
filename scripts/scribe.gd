extends Enemy
## Babbuino scriba di Thoth (Sala delle Due Verità, blocco 29). Il registro del giudizio: scrive sul pavimento
## QUATTRO geroglifi uno dopo l'altro dove stai tu, e ognuno esplode 1,1 s dopo essere stato scritto, NELLO
## STESSO ORDINE. Ogni geroglifo ha il suo numero di tacche (1-4): si legge la sequenza e si passa dove è già
## esploso. Tiene le distanze; da vicino è fragile.

const GLYPHS := 4
const WRITE_GAP := 0.32
const FUSE := 1.1
const GLYPH_R := 20.0
const DMG := 9.0
const KEEP_MIN := 120.0
const KEEP_MAX := 200.0

var state := "move"
var st := 0.0
var written := 0


func _ready() -> void:
	super._ready()
	st = randf_range(1.5, 2.8)


func _behave(delta: float, to: Vector2) -> Vector2:
	st -= delta
	if to == Vector2.ZERO:
		return Vector2.ZERO
	var d := to.length()
	var u := to / d
	match state:
		"move":
			if st <= 0.0 and d < 240.0:
				state = "write"
				st = 0.0
				written = 0
				return Vector2.ZERO
			if d < KEEP_MIN:
				return _steer(-u * speed * 1.2, delta)
			if d > KEEP_MAX:
				return _steer(u * speed, delta)
			return _steer(u.orthogonal() * _side * speed * 0.6, delta)
		"write":
			if st <= 0.0:
				var p = get_tree().get_first_node_in_group("player")
				if p != null and not p.dead:
					var gl := Glyph.new()
					gl.order = written + 1
					gl.fuse = FUSE
					gl.shooter = self
					get_parent().add_child(gl)
					gl.global_position = p.global_position
					Sfx.play_at("ui", global_position, 0.2)
				written += 1
				st = WRITE_GAP
				if written >= GLYPHS + (1 if elite else 0):
					state = "recover"
					st = 1.2
			return Vector2.ZERO
		"recover":
			if st <= 0.0:
				state = "move"
				st = randf_range(3.6, 5.0)
			return Vector2.ZERO
	return Vector2.ZERO


func _contact_damage() -> float:
	return 0.0


func _stagger_time() -> float:
	return 0.3


## Un geroglifo del registro: un cerchio rosso che si riempie e il numero di tacche del suo turno; poi esplode.
class Glyph extends Node2D:
	var order := 1
	var fuse := 1.1
	var t := 0.0
	var shooter: Node = null
	var boom := false

	func _ready() -> void:
		add_to_group("ground_hazards")
		add_to_group("scribe_glyphs")
		z_index = 0

	func peril(p: Vector2) -> bool:
		return p.distance_to(global_position) < 20.0 + 10.0

	func _process(delta: float) -> void:
		t += delta
		if not boom and t >= fuse:
			boom = true
			Fx.burst(global_position, Color(0.4, 0.85, 0.8), 18, 100.0)
			Sfx.play_at("orb_pop", global_position, 0.1)
			var p = get_tree().get_first_node_in_group("player")
			if p != null and not p.dead and p.global_position.distance_to(global_position) < 20.0 + Enemy.PLAYER_R:
				p.take_damage(9.0, global_position, shooter if is_instance_valid(shooter) else null, "scriba")
		if boom and t >= fuse + 0.25:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		if boom:
			var k := (t - fuse) / 0.25
			draw_circle(Vector2.ZERO, 20.0 * (1.0 + 0.3 * k), Color(0.5, 0.95, 0.9, 0.5 * (1.0 - k)))
			return
		Enemy.warn_circle(self, Vector2.ZERO, 20.0, t / fuse)
		# le tacche del turno (quale esplode prima): 1, 2, 3, 4
		for i in range(order):
			var x := (i - (order - 1) / 2.0) * 4.0
			draw_line(Vector2(x, -6), Vector2(x, 6), Color(0.1, 0.06, 0.04), 2.6)
			draw_line(Vector2(x, -6), Vector2(x, 6), Color(0.45, 0.95, 0.88), 1.4)


## Un babbuino di Thoth seduto con la tavolozza dello scriba e il calamo; il disco della luna sul capo.
func _draw_body(flash: bool) -> void:
	var fur := _f(Color(0.62, 0.62, 0.55), flash)
	var face := _f(Color(0.85, 0.55, 0.5), flash)
	var writing := state == "write"
	_op(_ell(Vector2(0, -6), 7.0, 6.0, 12), fur)
	_op(_ell(Vector2(0, -15), 5.0, 4.6, 12), fur)
	_op(_ell(Vector2(0, -14), 3.0, 2.6, 10), face)
	draw_circle(Vector2(-1.2, -15), 0.7, Color(0.05, 0.03, 0.02))
	draw_circle(Vector2(1.2, -15), 0.7, Color(0.05, 0.03, 0.02))
	# la luna di Thoth
	draw_circle(Vector2(0, -22), 3.0, _out())
	draw_circle(Vector2(0, -22), 2.4, _f(Color(0.9, 0.9, 0.75), flash))
	# tavolozza e calamo
	draw_rect(Rect2(-7, -9, 6, 2.4), _f(Color(0.85, 0.75, 0.5), flash))
	var pen := Vector2(6, -10 - (sin(t * 20.0) * 2.0 if writing else 0.0))
	_limb(Vector2(4, -10), pen, fur, 1.4)
	draw_line(pen, pen + Vector2(2, -4), Color(0.35, 0.95, 0.85) if writing else Color(0.3, 0.2, 0.1), 1.2)
