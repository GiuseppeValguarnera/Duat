class_name Tribunal
extends Node2D
## Il Tribunale dei Tre (guardiano della Sala delle Due Verità, blocco 29): tiene la piuma di Ma'at e i turni.
##
## - La piuma passa al giudice successivo ogni FEATHER_TIME secondi, o subito quando chi la tiene ha perso un
##   terzo della sua vita da quando l'ha presa (non si può "sciogliere" un giudice solo in una finestra).
## - Fase 1 (tre vivi): attacca UN giudice alla volta, una mossa per turno. Si impara chi fa cosa.
## - Fase 2 (due vivi): il trono del caduto lancia la sua mossa più forte ogni THRONE_EVERY secondi; i due vivi
##   legano due mosse per turno.
## - Fase 3 (uno solo): prende la piuma per sempre, si infuria (più rapido) e usa anche le mosse dei caduti, a coppie.
## Scegliere chi abbattere per primo cambia le fasi dopo (il suo trono resta in gioco).

const FEATHER_TIME := 9.0
const FEATHER_SHARE := 0.34           ## frazione della vita massima dopo cui la piuma passa
const THRONE_EVERY := 7.0
const THRONE_WARN := 0.9
const THRONE_DMG := 13.0

var judges: Array = []
var seats: Array = []                 ## dove sta il trono di ciascuno
var holder := -1
var feather_t := 0.0
var attacking: Node = null
var phase := 1
var throne_t := THRONE_EVERY
var throne_casts: Array = []          ## [tipo, posizione, tempo, dir]
var fallen: Array = []
var t := 0.0


func _ready() -> void:
	add_to_group("tribunal")
	z_index = 0


func setup(list: Array, seat_list: Array) -> void:
	judges = list
	seats = seat_list
	for j in judges:
		j.court = self
	_give_feather(0)


func alive_judges() -> Array:
	return judges.filter(func(j) -> bool: return is_instance_valid(j) and not j.dead)


func may_attack(j: Node) -> bool:
	if attacking != null and is_instance_valid(attacking) and not attacking.dead and attacking != j:
		return false
	attacking = j
	return true


func done_attack(j: Node) -> void:
	if attacking == j:
		attacking = null


func chain_len() -> int:
	return 1 if phase == 1 else 2


func on_holder_hit(j: Node) -> void:
	if phase >= 3:
		return
	if float(j.get("since_feather")) >= float(j.get("max_hp")) * FEATHER_SHARE:
		_pass_feather()


func _give_feather(idx: int) -> void:
	holder = idx
	feather_t = FEATHER_TIME
	for i in range(judges.size()):
		var j = judges[i]
		if is_instance_valid(j) and not j.dead:
			j.set_feather(i == idx)
	if idx >= 0 and idx < judges.size() and is_instance_valid(judges[idx]):
		Fx.float_text(judges[idx].global_position + Vector2(0, -56), Lang.t("LA PIUMA"), Maat.LAW_COL)


func _pass_feather() -> void:
	var n := judges.size()
	for k in range(1, n + 1):
		var idx := (holder + k) % n
		var j = judges[idx]
		if is_instance_valid(j) and not j.dead:
			_give_feather(idx)
			return


func _process(delta: float) -> void:
	t += delta
	var alive := alive_judges()
	if alive.is_empty():
		queue_redraw()
		return
	# un giudice è caduto: cambia la fase
	for i in range(judges.size()):
		var j = judges[i]
		if (not is_instance_valid(j) or j.dead) and not fallen.has(i):
			fallen.append(i)
			_on_fallen(i)
	if phase < 3:
		feather_t -= delta
		var h = judges[holder] if holder >= 0 and holder < judges.size() else null
		if feather_t <= 0.0 or h == null or not is_instance_valid(h) or h.dead:
			_pass_feather()
	if phase >= 2:
		throne_t -= delta
		if throne_t <= 0.0 and not fallen.is_empty():
			throne_t = THRONE_EVERY
			_throne_cast(fallen.pick_random())
	for c in throne_casts:
		c[2] -= delta
		if c[2] <= 0.0 and not c[4]:
			c[4] = true
			_throne_strike(c)
	throne_casts = throne_casts.filter(func(c) -> bool: return c[2] > -0.3)
	queue_redraw()


func _on_fallen(i: int) -> void:
	var alive := alive_judges()
	Fx.shake(6.0)
	if alive.size() == 2:
		phase = 2
		throne_t = 3.0
		get_tree().current_scene.call("_banner", Lang.t("Un trono è vuoto"), Lang.t("Ma la sua legge resta: il trono colpisce ancora"), Maat.LAW_COL, 2.6)
	elif alive.size() == 1:
		phase = 3
		var last = alive[0]
		last.fury = true
		holder = judges.find(last)
		for j in judges:
			if is_instance_valid(j) and not j.dead:
				j.set_feather(j == last)
		get_tree().current_scene.call("_banner", Lang.t("L'ultimo giudice"), Lang.t("Tiene la piuma e tutte e tre le leggi"), Maat.LAW_COL, 2.6)
	if holder == i and phase < 3:
		_pass_feather()


## Il trono vuoto lancia la mossa del suo giudice: fuoco = raggio dal trono, ossa = cerchio sotto di te,
## ombre = un colpo alle tue spalle. Avviso THRONE_WARN.
func _throne_cast(i: int) -> void:
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	var seat: Vector2 = seats[i]
	var pp: Vector2 = p.global_position
	match i:
		0:
			throne_casts.append([0, seat, THRONE_WARN, (pp - seat).normalized(), false])
		1:
			throne_casts.append([1, pp, THRONE_WARN, Vector2.ZERO, false])
		2:
			var face: Vector2 = p.facing if p.facing != Vector2.ZERO else Vector2.RIGHT
			throne_casts.append([2, pp - face.normalized() * 30.0, THRONE_WARN, Vector2.ZERO, false])
	Sfx.play_at("mummy_windup", seat, 0.2)


func _throne_strike(c: Array) -> void:
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	var kind: int = c[0]
	var at: Vector2 = c[1]
	var hit := false
	if kind == 0:
		var dir: Vector2 = c[3]
		var v: Vector2 = p.global_position - at
		hit = v.dot(dir) > 0.0 and v.dot(dir) < 400.0 and absf(v.dot(dir.orthogonal())) < 12.0 + Enemy.PLAYER_R
		Fx.burst(at + dir * 60.0, Color(1.0, 0.6, 0.2), 16, 90.0)
	else:
		hit = p.global_position.distance_to(at) < 34.0 + Enemy.PLAYER_R
		Fx.burst(at, Color(0.85, 0.8, 0.7) if kind == 1 else Color(0.35, 0.2, 0.5), 18, 90.0)
	Sfx.play_at("amheh_land", at, 0.1)
	if hit:
		p.take_damage(THRONE_DMG, at, null, "trono")


func bot_escape(pos: Vector2) -> Vector2:
	for c in throne_casts:
		if c[4]:
			continue
		var at: Vector2 = c[1]
		if c[0] == 0:
			var dir: Vector2 = c[3]
			var v := pos - at
			if v.dot(dir) > 0.0 and absf(v.dot(dir.orthogonal())) < 30.0:
				return dir.orthogonal() * (1.0 if v.dot(dir.orthogonal()) >= 0.0 else -1.0)
		elif pos.distance_to(at) < 48.0:
			return (pos - at).normalized()
	return Vector2.ZERO


func _draw() -> void:
	# i troni dei caduti (spezzati) sopra il pavimento cotto
	for i in fallen:
		Maat.throne(self, seats[i], Judge_COLORS[i], true)
	for c in throne_casts:
		if c[4]:
			continue
		var k := 1.0 - float(c[2]) / THRONE_WARN
		var at: Vector2 = c[1]
		if c[0] == 0:
			Enemy.warn_strip(self, at, c[3], 400.0, 12.0 + Enemy.PLAYER_R, k)
		else:
			Enemy.warn_circle(self, at, 34.0, k)


const Judge_COLORS := [Color(0.95, 0.42, 0.15), Color(0.88, 0.84, 0.74), Color(0.45, 0.3, 0.65)]
