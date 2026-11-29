class_name Maat
extends RefCounted
## La Sala delle Due Verità (quarta regione, blocco 29): la dodicesima ora, dove Anubi pesa i cuori davanti ai
## 42 giudici e Ammit aspetta sotto la bilancia.
##
## La regola della regione: in ogni stanza un giudice pronuncia una LEGGE (una delle confessioni negative del
## Libro dei Morti). Infrangerla appesantisce il cuore (Run.heart, da 0 a 10): ogni punto dà ai nemici della
## Sala il 4% di danni in più. Due stanze di fila senza leggi infrante tolgono un peso, e «Non ho fatto
## attendere» rispettata ne toglie uno. Il cuore leggero aiuta contro Ammit.
##
## Qui: le sei leggi (nodo Laws), i loro pezzi (Brazier, Threshold), la bilancia dell'HUD e i pavimenti.

const WHITE := Color(0.84, 0.8, 0.7)          ## calcare
const BASALT := Color(0.13, 0.11, 0.12)       ## basalto
const GOLD := Color(0.95, 0.76, 0.32)
const LAW_COL := Color(0.98, 0.88, 0.55)
const SIN := Color(0.85, 0.22, 0.18)          ## il colore della legge infranta

## Le sei leggi: testo della confessione, giudice che la pronuncia, spiegazione breve (HUD e banner).
const LAW_TEXT := {
	"debole": ["«Non ho fatto del male al debole.»", "Hetch-abhu, Denti Bianchi", "Non colpire le anime bianche"],
	"pianto": ["«Non ho lasciato che il mio sangue bagnasse la Sala.»", "Am-senf, Mangiatore di Sangue", "Più di 3 colpi subiti: il cuore pesa"],
	"attesa": ["«Non ho fatto attendere chi aspettava.»", "Usekh-nemmet, Dai Lunghi Passi", "Finisci in tempo: il cuore si alleggerisce"],
	"fuga": ["«Non sono fuggito davanti al dovere.»", "Set-qesu, Spezza-Ossa", "Dal sesto scatto, ogni scatto pesa"],
	"fiamma": ["«Non ho spento la fiamma che doveva ardere.»", "Hept-shet, Abbraccia-Fiamma", "Tieni i nemici lontani dai bracieri"],
	"soglia": ["«Non ho calpestato ciò che è sacro.»", "Fenti, il Naso", "Non fermarti sulle lastre d'oro"],
}
const PIANTO_MAX := 3                 ## colpi subiti tollerati da «pianto»
const ATTESA_BASE := 48.0             ## secondi per «attesa» (più qualche secondo a stanza)
const ATTESA_STEP := 2.0
const FUGA_FREE := 5                  ## scatti liberi con «fuga»
const FUGA_MAX := 2                   ## pesi al massimo per stanza da «fuga»
const SOGLIA_TIME := 1.0              ## secondi fermi su una lastra d'oro prima che pesi
const FLAME_DRAIN := 0.22             ## un nemico vicino al braciere ne consuma la fiamma (al secondo)
const FLAME_RELIGHT := 0.3            ## tu vicino al braciere la ravvivi
const FLAME_R := 46.0


## Il testo tradotto di una legge (0 = confessione, 1 = giudice, 2 = regola breve).
static func law_line(law: String, i: int) -> String:
	if not LAW_TEXT.has(law):
		return ""
	return Lang.t(LAW_TEXT[law][i])


## --- Le leggi --------------------------------------------------------------------------------------
## Un nodo per stanza (game.gd lo aggiunge nelle stanze a ondate della Sala). Tiene il conto della legge e
## appesantisce il cuore quando la infrangi. A stanza ripulita `finish()`.
class Laws extends Node2D:
	var law := ""
	var room_rect := Rect2()
	var broken := 0                   ## quante volte infranta in questa stanza
	var hits := 0                     ## «pianto»
	var dashes := 0                   ## «fuga»
	var time_left := 0.0              ## «attesa»
	var done := false
	var t := 0.0

	func _ready() -> void:
		add_to_group("hall_laws")
		if law == "attesa":
			time_left = Maat.ATTESA_BASE + Maat.ATTESA_STEP * Run.room

	func _process(delta: float) -> void:
		if done:
			return
		t += delta
		if law == "attesa" and time_left > 0.0:
			time_left = maxf(0.0, time_left - delta)

	func breach(why: String) -> void:
		if done:
			return
		broken += 1
		Run.add_heart(1, why)

	func on_hurt() -> void:
		if done or law != "pianto":
			return
		hits += 1
		if hits == Maat.PIANTO_MAX + 1:
			breach("pianto")

	func on_dash() -> void:
		if done or law != "fuga":
			return
		dashes += 1
		if dashes > Maat.FUGA_FREE and broken < Maat.FUGA_MAX:
			breach("fuga")

	## A stanza ripulita: «attesa» rispettata alleggerisce; due stanze pulite di fila alleggeriscono.
	func finish() -> void:
		if done:
			return
		done = true
		if law == "attesa" and time_left > 0.0:
			Run.add_heart(-1, "attesa")
		if broken == 0:
			Run.heart_clean += 1
			if Run.heart_clean >= 2:
				Run.heart_clean = 0
				Run.add_heart(-1, "leggero")
		else:
			Run.heart_clean = 0

	## La riga dell'HUD sotto la bilancia.
	func status() -> String:
		match law:
			"pianto":
				return Lang.t("Colpi subiti: %d su %d") % [hits, Maat.PIANTO_MAX]
			"attesa":
				if done:
					return ""
				return Lang.t("Tempo: %d s") % ceili(time_left) if time_left > 0.0 else Lang.t("Tempo scaduto")
			"fuga":
				return Lang.t("Scatti: %d su %d") % [dashes, Maat.FUGA_FREE]
		return Maat.law_line(law, 2)


## La legge della stanza in corso (o null).
static func laws_of(tree: SceneTree) -> Laws:
	var n := tree.get_first_node_in_group("hall_laws")
	return n as Laws


static func on_player_hurt(tree: SceneTree) -> void:
	var l := laws_of(tree)
	if l != null:
		l.on_hurt()


static func on_dash(tree: SceneTree) -> void:
	var l := laws_of(tree)
	if l != null:
		l.on_dash()


## «Non ho spento la fiamma»: un braciere che i nemici vicini consumano e tu ravvivi stando lì accanto.
## Se si spegne, il cuore pesa (una volta per braciere).
class Brazier extends Node2D:
	var light := 1.0
	var out := false
	var draining := false
	var t := 0.0

	func _ready() -> void:
		add_to_group("hall_braziers")

	func _process(delta: float) -> void:
		t += delta
		var l := Maat.laws_of(get_tree())
		if out or l == null or l.done:
			queue_redraw()
			return
		var n := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.dead and e.get("innocent") != true and e.global_position.distance_to(global_position) < Maat.FLAME_R:
				n += 1
		draining = n > 0
		light -= Maat.FLAME_DRAIN * n * delta
		var p := get_tree().get_first_node_in_group("player")
		if p != null and not p.dead and p.global_position.distance_to(global_position) < Maat.FLAME_R and n == 0:
			light = minf(1.0, light + Maat.FLAME_RELIGHT * delta)
		if light <= 0.0:
			light = 0.0
			out = true
			Fx.burst(global_position + Vector2(0, -16), Color(0.3, 0.3, 0.32), 20, 70.0)
			Sfx.play_at("orb_pop", global_position, 0.05)
			Fx.float_text(global_position + Vector2(0, -34), Lang.t("La fiamma si spegne"), Maat.SIN)
			l.breach("fiamma")
		queue_redraw()

	func _draw() -> void:
		var o := Color(0.12, 0.08, 0.05)
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.4))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# il raggio entro cui i nemici la consumano: tenue, rosso se la stanno consumando
		draw_arc(Vector2.ZERO, Maat.FLAME_R, 0.0, TAU, 40, Color(Maat.SIN, 0.55) if draining else Color(Maat.GOLD, 0.22), 1.4 if draining else 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(5, -12), Vector2(-5, -12)]), o)
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -1), Vector2(7, -1), Vector2(4.4, -11), Vector2(-4.4, -11)]), Color(0.62, 0.48, 0.28))
		draw_rect(Rect2(-9, -15, 18, 4), o)
		draw_rect(Rect2(-8.5, -14.5, 17, 3), Maat.GOLD)
		if out:
			draw_line(Vector2(-2, -16), Vector2(1, -26 - sin(t * 2.0) * 2.0), Color(0.4, 0.4, 0.42, 0.6), 1.5)
			return
		var h := 6.0 + 12.0 * light + sin(t * 9.0) * 1.5
		var fl := Color(1.0, 0.55, 0.15).lerp(Color(1.0, 0.85, 0.4), light)
		draw_colored_polygon(PackedVector2Array([Vector2(-6 * light - 1, -15), Vector2(6 * light + 1, -15), Vector2(0, -15 - h)]), fl)
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -15), Vector2(3, -15), Vector2(0, -15 - h * 0.55)]), Color(1.0, 0.95, 0.75))
		# la barra della fiamma
		draw_rect(Rect2(-10, 4, 20, 3), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-10, 4, 20 * light, 3), fl)


## «Non ho calpestato ciò che è sacro»: una lastra d'oro. Restarci sopra più di un secondo la profana.
class Threshold extends Node2D:
	const HALF := Vector2(22, 16)
	var on_t := 0.0
	var spent := false
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		var l := Maat.laws_of(get_tree())
		if spent or l == null or l.done:
			queue_redraw()
			return
		var p := get_tree().get_first_node_in_group("player")
		var inside: bool = p != null and not p.dead and absf(p.global_position.x - global_position.x) < HALF.x and absf(p.global_position.y - global_position.y) < HALF.y
		on_t = on_t + delta if inside else maxf(0.0, on_t - delta * 2.0)
		if on_t >= Maat.SOGLIA_TIME:
			spent = true
			Fx.burst(global_position, Maat.SIN, 18, 80.0)
			Fx.float_text(global_position + Vector2(0, -20), Lang.t("Hai calpestato il sacro"), Maat.SIN)
			l.breach("soglia")
		queue_redraw()

	func peril(_p: Vector2) -> bool:
		return false

	func _draw() -> void:
		var r := Rect2(-HALF, HALF * 2.0)
		if spent:
			draw_rect(r, Color(0.25, 0.12, 0.1, 0.85))
			draw_rect(r, Color(0.5, 0.2, 0.15), false, 1.2)
			return
		var k := on_t / Maat.SOGLIA_TIME
		draw_rect(r, Color(0.9, 0.7, 0.28, 0.75).lerp(Color(Maat.SIN, 0.85), k))
		draw_rect(r.grow(-3.0), Color(1.0, 0.9, 0.55, 0.35 + 0.15 * sin(t * 2.0)), false, 1.0)
		draw_rect(r, Color(0.45, 0.3, 0.08), false, 1.4)
		# la piuma di Ma'at incisa
		draw_line(Vector2(0, 10), Vector2(0, -10), Color(0.45, 0.3, 0.08), 1.2)
		for i in range(5):
			var y := -8.0 + i * 3.6
			draw_line(Vector2(0, y), Vector2(-5.0 + i * 0.4, y - 2.0), Color(0.45, 0.3, 0.08), 0.9)
			draw_line(Vector2(0, y), Vector2(5.0 - i * 0.4, y - 2.0), Color(0.45, 0.3, 0.08), 0.9)
		if k > 0.0:
			draw_arc(Vector2.ZERO, 14.0, -PI / 2.0, -PI / 2.0 + TAU * k, 24, Maat.SIN, 2.0)


## I pezzi della legge della stanza (room_builder.place_elements). Le anime innocenti le fa uscire game.gd
## (sono nemici speciali: scenes/innocent.tscn).
static func place(rb, law: String) -> void:
	var g = rb.g
	var floor_r := Rect2(g.WALL, g.TOP, g.ROOM.size.x - g.WALL * 2.0, g.ROOM.size.y - g.WALL - g.TOP)
	match law:
		"fiamma":
			for fx in [0.25, 0.75]:
				var b := Brazier.new()
				b.position = Vector2(lerpf(floor_r.position.x, floor_r.end.x, fx), floor_r.position.y + floor_r.size.y * 0.52)
				g.world.add_child(b)
				g.rooms.solid(Rect2(b.position + Vector2(-8, -6), Vector2(16, 8)))
		"soglia":
			var spots := [Vector2(0.22, 0.35), Vector2(0.78, 0.35), Vector2(0.5, 0.62), Vector2(0.3, 0.82), Vector2(0.7, 0.82)]
			spots.shuffle()
			for i in range(3):
				var f: Vector2 = spots[i]
				var th := Threshold.new()
				th.position = Vector2(lerpf(floor_r.position.x + 30.0, floor_r.end.x - 30.0, f.x), lerpf(floor_r.position.y + 30.0, floor_r.end.y - 30.0, f.y))
				g.world.add_child(th)
				Hazards.ground(th)


## --- La bilancia dell'HUD --------------------------------------------------------------------------
## A sinistra il cuore, a destra la piuma: pende verso il cuore quanto più pesa. Sotto, la legge della stanza.
static func draw_hud(ci: CanvasItem, at: Vector2, u: float, font: Font, tree: SceneTree) -> void:
	if not Run.in_hall():
		return
	var w := 46.0 * u
	var tilt := clampf(float(Run.heart) / 6.0, 0.0, 1.0) * 0.32
	var ink := Color(0.1, 0.07, 0.04, 0.9)
	var gold := GOLD
	var c := at + Vector2(w * 0.5, 4.0 * u)
	# il piede e il fusto
	ci.draw_line(c, c + Vector2(0, 16 * u), ink, 3.6 * u)
	ci.draw_line(c, c + Vector2(0, 16 * u), gold, 2.0 * u)
	ci.draw_line(c + Vector2(-6 * u, 16 * u), c + Vector2(6 * u, 16 * u), gold, 2.0 * u)
	# il giogo, inclinato verso il cuore
	var arm := Vector2(cos(tilt), sin(tilt)) * w * 0.5
	var left := c - arm
	var right := c + arm
	ci.draw_line(left, right, ink, 3.4 * u)
	ci.draw_line(left, right, gold, 1.8 * u)
	for side in [left, right]:
		var pan: Vector2 = side + Vector2(0, 9 * u)
		ci.draw_line(side, pan + Vector2(-5 * u, 0), Color(gold, 0.7), 1.0 * u)
		ci.draw_line(side, pan + Vector2(5 * u, 0), Color(gold, 0.7), 1.0 * u)
		ci.draw_line(pan + Vector2(-6 * u, 0), pan + Vector2(6 * u, 0), gold, 2.0 * u)
	# il cuore (rosso, più grande se pesa) e la piuma
	var hc := left + Vector2(0, 5 * u)
	var hr := (3.0 + 0.35 * Run.heart) * u
	ci.draw_circle(hc + Vector2(-hr * 0.45, 0), hr * 0.6, Color(0.8, 0.15, 0.15))
	ci.draw_circle(hc + Vector2(hr * 0.45, 0), hr * 0.6, Color(0.8, 0.15, 0.15))
	ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-hr, 0.2 * hr), hc + Vector2(hr, 0.2 * hr), hc + Vector2(0, hr * 1.2)]), Color(0.8, 0.15, 0.15))
	var fc := right + Vector2(0, 2 * u)
	ci.draw_line(fc + Vector2(0, 6 * u), fc + Vector2(0, -6 * u), Color(0.95, 0.95, 0.88), 1.4 * u)
	for i in range(4):
		var y := (-4.0 + i * 2.6) * u
		ci.draw_line(fc + Vector2(0, y), fc + Vector2(-3.4 * u, y - 1.4 * u), Color(0.95, 0.95, 0.88), 1.0 * u)
		ci.draw_line(fc + Vector2(0, y), fc + Vector2(3.4 * u, y - 1.4 * u), Color(0.95, 0.95, 0.88), 1.0 * u)
	var fs := int(9 * u)
	var head := Lang.t("Peso del cuore: %d") % Run.heart
	ci.draw_string_outline(font, at + Vector2(w + 6 * u, 10 * u), head, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(3 * u), ink)
	ci.draw_string(font, at + Vector2(w + 6 * u, 10 * u), head, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, SIN.lerp(LAW_COL, 1.0 - clampf(Run.heart / 6.0, 0.0, 1.0)))
	var l := laws_of(tree)
	if l != null and not l.done:
		var line := l.status()
		var col := SIN if l.broken > 0 else LAW_COL
		ci.draw_string_outline(font, at + Vector2(w + 6 * u, 22 * u), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * u), int(3 * u), ink)
		ci.draw_string(font, at + Vector2(w + 6 * u, 22 * u), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * u), col)


## --- Pavimenti -------------------------------------------------------------------------------------

## La Sala: grandi lastre di calcare con le fughe di basalto, una corsia centrale a scacchi bianchi e neri
## (le due verità) e piume d'oro intarsiate.
static func paint_hall_floor(ci: CanvasItem, floor_r: Rect2, room: int) -> void:
	ci.draw_rect(floor_r, BASALT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + room * 31
	var tile := 40.0
	var y := floor_r.position.y
	var row := 0
	while y < floor_r.end.y:
		var x := floor_r.position.x - (tile * 0.5 if row % 2 == 1 else 0.0)
		while x < floor_r.end.x:
			var r := Rect2(x + 1.5, y + 1.5, tile - 3.0, tile - 3.0).intersection(floor_r)
			if r.size.x > 2.0 and r.size.y > 2.0:
				var tone := WHITE.darkened(rng.randf_range(0.0, 0.14))
				ci.draw_rect(r, tone)
				ci.draw_line(r.position, Vector2(r.end.x, r.position.y), tone.lightened(0.12), 1.0)
				ci.draw_line(Vector2(r.position.x, r.end.y), r.end, tone.darkened(0.2), 1.0)
				if rng.randf() < 0.12:
					ci.draw_line(r.position + Vector2(rng.randf_range(4, 30), 3), r.position + Vector2(rng.randf_range(4, 30), rng.randf_range(10, 34)), tone.darkened(0.25), 0.8)
			x += tile
		y += tile
		row += 1
	# la corsia delle due verità: scacchi bianchi e neri dal fondo alla porta nord
	var cx := floor_r.get_center().x
	var cw := 44.0
	var sq := 22.0
	var yy := floor_r.position.y
	var k := 0
	while yy < floor_r.end.y:
		for i in range(2):
			var c := Color(0.92, 0.9, 0.84) if (k + i) % 2 == 0 else Color(0.08, 0.07, 0.08)
			ci.draw_rect(Rect2(cx - cw / 2.0 + i * sq, yy, sq, minf(sq, floor_r.end.y - yy)), c)
		yy += sq
		k += 1
	ci.draw_line(Vector2(cx - cw / 2.0 - 2, floor_r.position.y), Vector2(cx - cw / 2.0 - 2, floor_r.end.y), GOLD, 1.4)
	ci.draw_line(Vector2(cx + cw / 2.0 + 2, floor_r.position.y), Vector2(cx + cw / 2.0 + 2, floor_r.end.y), GOLD, 1.4)
	# piume d'oro intarsiate ai lati
	for i in range(6):
		var p := Vector2(rng.randf_range(floor_r.position.x + 30.0, floor_r.end.x - 30.0), rng.randf_range(floor_r.position.y + 30.0, floor_r.end.y - 30.0))
		if absf(p.x - cx) < 60.0:
			continue
		feather(ci, p, 1.0, Color(GOLD, 0.55))


## Una piuma di Ma'at (decoro).
static func feather(ci: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	ci.draw_line(p + Vector2(0, 9) * s, p + Vector2(0, -9) * s, col, 1.2 * s)
	for i in range(5):
		var y := (-7.0 + i * 3.4) * s
		ci.draw_line(p + Vector2(0, y), p + Vector2((-5.0 + i * 0.5) * s, y - 2.4 * s), col, 0.9 * s)
		ci.draw_line(p + Vector2(0, y), p + Vector2((5.0 - i * 0.5) * s, y - 2.4 * s), col, 0.9 * s)
	ci.draw_arc(p + Vector2(0, -9) * s, 2.2 * s, PI, TAU, 8, col, 1.0 * s)


## L'aula del Tribunale dei Tre: la Sala con tre troni su un gradino in alto e un tappeto rosso.
static func paint_tribunal(ci: CanvasItem, r: Rect2, top: float, wall: float) -> void:
	var floor_r := Rect2(wall, top, r.size.x - wall * 2.0, r.size.y - wall - top)
	paint_hall_floor(ci, floor_r, 77)
	var dais := Rect2(floor_r.position.x + 60.0, floor_r.position.y, floor_r.size.x - 120.0, 54.0)
	ci.draw_rect(dais, Color(0.3, 0.24, 0.2))
	ci.draw_rect(Rect2(dais.position.x, dais.end.y - 6.0, dais.size.x, 6.0), Color(0.18, 0.14, 0.12))
	ci.draw_line(Vector2(dais.position.x, dais.end.y), Vector2(dais.end.x, dais.end.y), GOLD, 1.5)
	for i in range(3):
		throne(ci, tribunal_seat(r, top, wall, i), [Color(0.9, 0.35, 0.15), Color(0.85, 0.8, 0.7), Color(0.35, 0.25, 0.5)][i], false)


## Dove siede ciascuno dei tre giudici (0 fuoco, 1 ossa, 2 ombre).
static func tribunal_seat(r: Rect2, top: float, wall: float, i: int) -> Vector2:
	var floor_r := Rect2(wall, top, r.size.x - wall * 2.0, r.size.y - wall - top)
	return Vector2(lerpf(floor_r.position.x + 120.0, floor_r.end.x - 120.0, i / 2.0), floor_r.position.y + 30.0)


## Un trono di pietra col segno del giudice; `broken` = il suo giudice è caduto.
static func throne(ci: CanvasItem, p: Vector2, col: Color, broken: bool) -> void:
	var o := Color(0.12, 0.08, 0.05)
	ci.draw_rect(Rect2(p + Vector2(-14, -26), Vector2(28, 30)), o)
	ci.draw_rect(Rect2(p + Vector2(-13, -25), Vector2(26, 28)), Color(0.42, 0.36, 0.3) if not broken else Color(0.25, 0.2, 0.18))
	ci.draw_rect(Rect2(p + Vector2(-13, -25), Vector2(26, 5)), col.darkened(0.3 if not broken else 0.7))
	ci.draw_rect(Rect2(p + Vector2(-10, -6), Vector2(20, 9)), Color(0.32, 0.27, 0.22))
	if broken:
		ci.draw_line(p + Vector2(-8, -24), p + Vector2(4, 2), o, 1.5)


## L'aula del giudizio di Ammit: la Sala grande con la bilancia scolpita sul fondo e il pozzo della
## Divoratrice al centro (solo disegno).
static func paint_judgment(ci: CanvasItem, r: Rect2, top: float, wall: float) -> void:
	var floor_r := Rect2(wall, top, r.size.x - wall * 2.0, r.size.y - wall - top)
	paint_hall_floor(ci, floor_r, 99)
	var c := floor_r.get_center()
	# il grande cerchio della pesatura
	for k in range(3):
		ci.draw_arc(c, 130.0 - k * 8.0, 0.0, TAU, 72, Color(GOLD, 0.35 - k * 0.08), 2.0)
	ci.draw_circle(c, 40.0, Color(0.1, 0.06, 0.06, 0.55))
	ci.draw_arc(c, 40.0, 0.0, TAU, 40, Color(0.5, 0.15, 0.12), 2.0)
	# la bilancia scolpita sulla parete di fondo
	var b := Vector2(c.x, floor_r.position.y + 14.0)
	ci.draw_line(b + Vector2(-70, 0), b + Vector2(70, 0), Color(0.4, 0.3, 0.12), 3.0)
	ci.draw_line(b + Vector2(-70, 0), b + Vector2(70, 0), GOLD, 1.6)
	ci.draw_line(b, b + Vector2(0, 20), GOLD, 2.0)


## Il Lago dei Giusti, la sosta prima della Sala: l'oasi con l'acqua che arde d'oro (brucia solo i colpevoli).
static func paint_rest(ci: CanvasItem, r: Rect2, top: float, wall: float) -> void:
	Oasis.no_palms = true
	Oasis.paint(ci, r, top, wall)
	Oasis.no_palms = false
	var floor_r := Rect2(wall, top, r.size.x - wall * 2.0, r.size.y - wall - top)
	ci.draw_rect(floor_r, Color(0.35, 0.12, 0.04, 0.32))
	var pc := Oasis.pool_center(r, top)
	var rx := Oasis.POOL_RADII.x
	var ry := Oasis.POOL_RADII.y
	for k in range(4):
		var pts := PackedVector2Array()
		for i in range(40):
			var a := TAU * i / 40.0
			pts.append(pc + Vector2(cos(a) * (rx - k * 9.0), sin(a) * (ry - k * 5.0)))
		ci.draw_colored_polygon(pts, Color(1.0, 0.45 + k * 0.1, 0.12, 0.28 + k * 0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	for i in range(10):
		var p := Vector2(rng.randf_range(floor_r.position.x + 20.0, floor_r.end.x - 20.0), rng.randf_range(top + 40.0, floor_r.end.y - 12.0))
		if p.distance_to(pc) < 100.0:
			continue
		feather(ci, p, 0.9, Color(GOLD, 0.5))
