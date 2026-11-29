extends Node
## Bot di playtest: gioca davvero (niente invulnerabilità) con uno "stile" scelto da DUAT_PERSONA.
## Scrive una riga JSON con le metriche della discesa in DUAT_OUT.

const P := {
	"novizio":    {"reaction": 0.35, "dodge": 0.12, "eye": 0.2, "range": 26.0, "heal": 0.0, "set": 0.3, "heavy": 0.5, "pick": "first", "aim_err": 25.0, "panic": 0.25, "skill": 0.0},
	"casual":     {"reaction": 0.2, "dodge": 0.4, "eye": 0.5, "range": 28.0, "heal": 0.4, "set": 0.3, "heavy": 0.4, "pick": "random", "aim_err": 12.0, "panic": 0.1, "skill": 0.35},
	"veterano":   {"reaction": 0.08, "dodge": 0.85, "eye": 0.9, "range": 30.0, "heal": 0.55, "set": 0.4, "heavy": 0.5, "pick": "damage", "aim_err": 4.0, "panic": 0.0, "skill": 1.0},
	"speedrunner":{"reaction": 0.08, "dodge": 0.6, "eye": 0.9, "range": 24.0, "heal": 0.0, "set": 1.0, "heavy": 1.0, "pick": "damage", "aim_err": 6.0, "panic": 0.0, "skill": 0.7},
	"minmaxer":   {"reaction": 0.08, "dodge": 0.75, "eye": 0.9, "range": 30.0, "heal": 0.35, "set": 1.0, "heavy": 0.8, "pick": "value", "aim_err": 4.0, "panic": 0.0, "skill": 0.9},
	"prudente":   {"reaction": 0.1, "dodge": 0.7, "eye": 0.7, "range": 34.0, "heal": 0.9, "set": 0.0, "heavy": 0.0, "pick": "defense", "aim_err": 6.0, "panic": 0.0, "skill": 0.9},
	"cecchino":   {"reaction": 0.1, "dodge": 0.75, "eye": 1.0, "range": 120.0, "heal": 0.5, "set": 0.3, "heavy": 0.5, "pick": "eye", "aim_err": 5.0, "panic": 0.0, "skill": 0.9},
}

var persona := "veterano"
var cfg: Dictionary
var out_path := ""
var gt := 0.0                          # tempo di gioco
var decide_t := 0.0
var move_dir := Vector2.ZERO
var aim_dir := Vector2.RIGHT
var want_attack := false
var atk_flip := false                   # la combo si fa a colpetti (premi, rilascia): tenere premuto carica
var charge_hold := 0.0                  # attacco caricato: per quanto tenere ancora premuto
var charges_used := 0
var arts_used := 0                     ## Arte dell'arma lanciata (blocco 25)
var art_kills := 0
var tap_art := false
var dash_attacks := 0
var dash_now := false
var dash_release := false
var tap_special := false
var tap_super := false
var stuck_t := 0.0
var door_pick = null                     # la porta scelta: una volta decisa non si cambia (il bot esitava tra due porte uguali)
var last_pos := Vector2.ZERO
var unstick := Vector2.ZERO
var unstick_t := 0.0
var last_hp := -1.0
var dmg := {}
var rooms := []
var last_room := 0
var room_start := 0.0
var choices := []
var dodges := 0
var heals := 0.0
var boss_time := 0.0
var done := false
var skip := ""                        # "guardian" o "ammit": salta direttamente a quello scontro
var skipped := false
var start_room_n := 0
var serpent_mod := {}
var modded := false
var interact_release := false
var shop_buys := []
var force_anubi := ""
var force_pact := 0                    # stanza in cui prendere per forza un patto di Set (0 = mai)
var force_pact_done := false
var anubi_done := false
var force_god := ""
# --- apprendimento (DUAT_BRAIN): il tester ricorda le discese precedenti
var brain := {}
var brain_path := ""
var threat_kind := ""
var base_dodge := 0.5


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# DUAT_WEIGHTS=max: tutti i Pesi del Cuore al massimo (prova di difficoltà massima)
	if OS.get_environment("DUAT_WEIGHTS") == "max":
		Meta.ammit_wins = maxi(Meta.ammit_wins, 1)
		Meta.feather = false
		for id in Weights.ALL:
			Meta.weights[id] = int(Weights.ALL[id]["max"])
	# DUAT_TRIAL=1: il bot gioca la prova della Sfinge (accetta subito); DUAT_MODS=tough,fast: modificatori
	if OS.get_environment("DUAT_TRIAL") != "":
		Run.trial = true
		Meta.sphinx["open"] = true
		var ms: Array = []
		for m in OS.get_environment("DUAT_MODS").split(",", false):
			ms.append(m)
			var ow: Array = Meta.sphinx.get("owned", [])
			ow.append("m_" + m)
			Meta.sphinx["owned"] = ow
		Meta.sphinx["mods_on"] = ms
	persona = OS.get_environment("DUAT_PERSONA")
	if not P.has(persona):
		persona = "veterano"
	cfg = P[persona]
	out_path = OS.get_environment("DUAT_OUT")
	cfg = cfg.duplicate()
	# profilo su misura (beta tester): sovrascrive i parametri dello stile
	var custom := OS.get_environment("DUAT_CFG")
	if custom != "":
		var extra = JSON.parse_string(custom)
		if extra is Dictionary:
			for k in extra:
				cfg[k] = extra[k]
	var force_set := OS.get_environment("DUAT_SET")
	if force_set == "always":
		cfg["set"] = 1.0
	elif force_set == "never":
		cfg["set"] = 0.0
	var force_heavy := OS.get_environment("DUAT_HEAVY")
	if force_heavy == "always":
		cfg["heavy"] = 3.0
	elif force_heavy == "never":
		cfg["heavy"] = -3.0
	force_anubi = OS.get_environment("DUAT_ANUBI").replace("_", " ")   # gli spazi non passano negli elenchi di prove
	skip = OS.get_environment("DUAT_SKIP")
	force_pact = int(OS.get_environment("DUAT_FORCEPACT")) if OS.get_environment("DUAT_FORCEPACT") != "" else 0
	var sm := OS.get_environment("DUAT_SERPENT")
	if sm != "":
		serpent_mod = JSON.parse_string(sm)
	force_god = OS.get_environment("DUAT_GOD")
	if OS.get_environment("DUAT_GUIDE22") != "":      # confronto: la Guida delle Anime com'era (22 danni)
		Boons.ALL["anubi_guide"]["values"] = [22]
	var s := OS.get_environment("DUAT_SEED")
	seed(int(s) if s != "" else 1)
	var wpn := OS.get_environment("DUAT_WEAPON")
	if wpn != "":
		if not Meta.weapons_unlocked.has(wpn):
			Meta.weapons_unlocked.append(wpn)
		Meta.weapon = wpn
		if OS.get_environment("DUAT_EVO") != "":
			Meta.weapon_evo[wpn] = int(OS.get_environment("DUAT_EVO"))   # evoluzione dell'arma (0-3)
		var asp := OS.get_environment("DUAT_ASPECT")
		if asp != "":
			Meta.aspect_levels["%s:%s" % [wpn, asp]] = 1
			Meta.weapon_aspect[wpn] = asp
	brain_path = OS.get_environment("DUAT_BRAIN")
	if brain_path != "" and FileAccess.file_exists(brain_path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(brain_path))
		if parsed is Dictionary:
			brain = parsed
	if brain_path != "":
		_learn_apply()
		_hub_shopping()


## L'esperienza cambia il modo di giocare: riflessi e mira migliorano con la pratica (fino a un
## limite personale), la lettura dei boss e delle trappole cresce, e ogni nemico che ti ha
## colpito spesso viene schivato meglio.
func _learn_apply() -> void:
	var runs := float(brain.get("runs", 0))
	var lr := float(cfg.get("learn", 1.0))
	var k := pow(0.965, runs * lr)
	cfg["reaction"] = maxf(float(cfg.get("reaction_floor", 0.07)), float(cfg["reaction"]) * k)
	cfg["aim_err"] = maxf(2.0, float(cfg["aim_err"]) * k)
	cfg["skill"] = minf(float(cfg.get("skill_cap", 1.0)), float(cfg["skill"]) + 0.035 * lr * runs)
	cfg["dodge"] = minf(float(cfg.get("dodge_cap", 0.9)), float(cfg["dodge"]) + 0.012 * lr * runs)
	cfg["panic"] = float(cfg.get("panic", 0.0)) * k
	base_dodge = cfg["dodge"]
	# soglia di cura: chi muore spesso con poca vita impara a curarsi prima
	cfg["heal"] = clampf(float(cfg["heal"]) + float(brain.get("heal_shift", 0.0)), 0.0, 0.95)


func _dodge_chance(kind: String) -> float:
	var hits: Dictionary = brain.get("hits", {})
	var lr := float(cfg.get("learn", 1.0))
	var bonus := 0.05 * lr * log(1.0 + float(hits.get(kind, 0)) / 40.0)
	return minf(float(cfg.get("dodge_cap", 0.9)) + 0.03, base_dodge + bonus)


## Prima della discesa, nella Sala: compra capitoli e livelli con il Ka custodito, sceglie quali
## portare, compra posti con le Lacrime e, chi cerca la sfida, posa i pesi sulla bilancia.
func _hub_shopping() -> void:
	var pref: Array = cfg.get("chapters", ["c17", "c30", "c125", "c89", "c6", "c151", "c99", "c110", "c56", "c42", "c154", "c94", "c26", "c72"])
	var bought := []
	for _i in range(40):
		var best := ""
		var best_cost := 99999
		for id in pref:
			if not Chapters.ALL.has(id):
				continue
			var c := Chapters.next_cost(id)
			if c[0] < 0 or c[0] > Meta.ka_bank or c[1] > Meta.tears:
				continue
			# prima i capitoli nuovi in cima alle preferenze, poi i livelli
			var rank := pref.find(id) * 10 + Chapters.level(id) * 60
			if rank < best_cost:
				best_cost = rank
				best = id
		if best == "":
			break
		if Chapters.buy(best):
			bought.append(best)
	# lapislazzuli e Casa della Vita: prima si apre la Casa (30), poi premi, amuleti e restauri
	if not Meta.casa and Meta.lapis >= 30:
		Meta.lapis -= 30
		Meta.casa = true
	if Meta.casa:
		for cid in Challenges.ALL_IT:
			Challenges.claim(cid)
		for aid in Amulets.ALL_IT:
			Amulets.forge(aid)
		var am_pref: Array = cfg.get("amulets", ["was", "kheper", "ankh", "djed", "shen", "hathor", "iside", "udjat"])
		for aid in am_pref:
			if Amulets.owned(aid):
				Meta.amulet = aid
				break
		var cheapest := ""
		for rid in Restorations.ALL_IT:
			if Restorations.can_buy(rid) and (cheapest == "" or int(Restorations.ALL_IT[rid]["cost"]) < int(Restorations.ALL_IT[cheapest]["cost"])):
				cheapest = rid
		if cheapest != "":
			Restorations.buy(cheapest)
	Meta.save()
	if Chapters.slot_cost() > 0 and Meta.ka_bank >= Chapters.slot_cost() + 150 and randf() < 0.8:
		Chapters.buy_slot()
	Meta.chapters_equipped.clear()
	for id in pref:
		if Chapters.is_unlocked(id) and Meta.chapters_equipped.size() < Chapters.slots():
			Meta.chapters_equipped.append(id)
	if Weights.unlocked() and float(cfg.get("challenge", 0.0)) > 0.0:
		var want := mini(int(Meta.ammit_wins * float(cfg["challenge"])), 6)
		Meta.weights.clear()
		var ids := Weights.ALL.keys()
		var i := 0
		while Weights.total() < want and i < 30:
			var id: String = ids[i % ids.size()]
			if int(Meta.weights.get(id, 0)) < int(Weights.ALL[id]["max"]):
				Meta.weights[id] = int(Meta.weights.get(id, 0)) + 1
			i += 1
	Meta.save()
	brain["last_bought"] = bought


var sp_prev_alive := 0                  # Guida delle Anime: stanze finite dalla catena degli spiriti
var sp_scarab := false
var sp_rooms := 0
var sp_chain_end := 0
var sp_chain_end_scarab := 0
var music_odd := {}                     # stanze con nemici vivi ma senza musica da battaglia
var perf_max := 0.0                    # il fotogramma più pesante (logica + fisica), in ms
var perf_slow := 0                      # fotogrammi oltre 16 ms
var perf_frames := 0
var perf_enemies := 0                   # il massimo di nemici in scena insieme
var perf_room := ""                     # dove c'è stato il fotogramma più pesante


func _perf(g) -> void:
	var ms := (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	perf_frames += 1
	if ms > 16.6:
		perf_slow += 1
	if ms > perf_max:
		perf_max = ms
		perf_room = "%d.%d" % [Run.region, Run.room]
	perf_enemies = maxi(perf_enemies, get_tree().get_nodes_in_group("enemies").size())
	if g == null:
		return


func _process(delta: float) -> void:
	if done:
		return
	_perf(get_tree().current_scene)
	var g = get_tree().current_scene
	if g == null or g.name != "Game" or g.player == null or not is_instance_valid(g.player):
		return
	if g.trial != null:
		# la prova della Sfinge: accetta, chiudi la schermata dei comandi, ascolta il commento finale
		if not g.trial.started and not g.trial.ui_open:
			g.trial.accept()
			return
		for b in g.find_children("*", "Button", true, false):
			if b.text in ["Comincia", "Start"] and b.is_visible_in_tree():
				b.pressed.emit()
				return
		if g.trial.ended:
			_finish(g)
			return
	var real := delta / maxf(Engine.time_scale, 0.0001)
	gt += real
	var p = g.player
	Fx.device = "pad"
	_metrics(g, p)
	if g.alive > 0 and not sp_scarab:
		for e in get_tree().get_nodes_in_group("enemies"):
			if String(e.scene_file_path).contains("scarab"):
				sp_scarab = true
				break
	if sp_prev_alive > 0 and g.alive == 0 and g.waves.is_empty() and g.spawning <= 0 and Run.room <= Run.ROOMS_PER_RUN:
		sp_rooms += 1
		if Run.last_kill_depth >= 2:
			sp_chain_end += 1
			if sp_scarab:
				sp_chain_end_scarab += 1
		sp_scarab = false
	sp_prev_alive = g.alive
	if g.alive > 0 and not p.dead and not get_tree().paused and not (Music.current in ["room", "elite", "boss"]):
		var mk := "r%d s%d %s: %s" % [Run.region, Run.room, g.current_reward.get("kind", "?"), Music.current]
		music_odd[mk] = int(music_odd.get(mk, 0)) + 1
	# stallo: troppo tempo nella stessa stanza normale (non i boss): si chiude e si registra il perché
	if not g.finished and Run.room <= Run.ROOMS_PER_RUN and gt - room_start > float(OS.get_environment("DUAT_STALL") if OS.get_environment("DUAT_STALL") != "" else "1e9"):
		_finish(g, "stallo")
		return
	if g.finished or gt > (2400.0 if g.trial != null else 900.0):
		_finish(g)
		return
	if interact_release:
		Input.action_release("interact")
		interact_release = false
	if skip != "" and not skipped and g.menu == null and not Run.boons.is_empty():
		skipped = true
		var n := 3 if skip == "guardian" else 7
		if skip == "guardian" and Run.region == 2:
			n = 9                  # a Serket si arriva dopo tutta la Prima Ora e Am-heh: molti più doni
		if skip == "ammit" and Run.region == 2:
			n = 12                 # ad Aker si arriva in fondo a Sokar: la discesa più ricca
		if skip == "sokar":
			n = 12                 # discesa intera di Sokar con i doni di chi arriva dopo Am-heh
		if Run.region >= 3:
			n = {"guardian": 20, "ammit": 24}.get(skip, 17)      # al Banco di Apopi si arriva dopo due regioni
		if Run.region >= 4:
			n = {"guardian": 27, "ammit": 31}.get(skip, 24)      # alla Sala si arriva dopo tre regioni
		var pool := []
		for id in Boons.ALL:
			var gd: String = Boons.ALL[id].get("god", "")
			if gd in ["ra", "sekhmet", "thoth", "bastet", "sobek", "iside"] and not Boons.is_heavy(id) and Boons.fits_weapon(id) and not Boons.REQUIRES.has(id):
				pool.append(id)
		pool.shuffle()
		for i in range(n):
			Run.add_boon(pool[i % pool.size()])      # oltre la fine dell'elenco i doni salgono di livello
		if skip == "ammit":
			Run.add_boon(pool[0])
		var extra := OS.get_environment("DUAT_EXTRA")
		if extra != "":
			for i in range(n):
				if Run.has(extra):
					break
			if not Run.has(extra):
				Run.add_boon(extra)
		if skip == "sokar":
			Run.max_hp += 20.0 if Run.region >= 3 else 10.0          # dopo Am-heh (e Aker): cuori e cure in più
			Run.hp = Run.max_hp
			g.player.max_hp = Run.max_hp
			g.player.hp = Run.hp
			return
		if Run.region >= 3:
			# al Banco si arriva dopo due regioni: fontane, cuori e cure (un giocatore vero ha ~90-100 di vita)
			Run.max_hp += (25.0 if skip == "guardian" else 30.0) + (20.0 if Run.region >= 4 else 0.0)
			Run.hp = Run.max_hp
			g.player.max_hp = Run.max_hp
			g.player.hp = Run.hp
		Run.room = 4 if skip == "guardian" else 10
		g.start_room({"kind": "guardian"} if skip == "guardian" else {"kind": "none"})
		start_room_n = Run.room
		var frac := OS.get_environment("DUAT_START_HP")
		if frac != "":
			Run.hp = Run.max_hp * float(frac)
			g.player.hp = Run.hp
		return
	if skip == "guardian" and skipped and Run.room == start_room_n and g.cleared and not done:
		_finish(g, "cleared")
		return
	if not serpent_mod.is_empty() and not modded and g.boss != null and is_instance_valid(g.boss) and g.boss.miniboss:
		modded = true
		var b = g.boss
		for k in serpent_mod:
			if k == "max_hp":
				b.max_hp = float(serpent_mod[k]) * Run.enemy_hp_mult()
				b.hp = b.max_hp
			else:
				b.set(k, serpent_mod[k])
	if dash_release:
		Input.action_release("dash")
		dash_release = false
	if g.menu != null and is_instance_valid(g.menu):
		_release_all()
		_menu(g)
		return
	decide_t -= real
	if decide_t <= 0.0:
		decide_t = cfg["reaction"]
		_decide(g, p)
	_apply(p, real)


# ------------------------------------------------------------------ decisioni

func _decide(g, p) -> void:
	var pos: Vector2 = p.global_position
	var enemies := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.dead:
			enemies.append(e)
	# Serket sotto la sabbia esce dal gruppo dei nemici, ma il solco e le linee si vedono: il bot li legge
	var bs = g.boss if g.boss != null and is_instance_valid(g.boss) else null
	if bs != null and "breach_len" in bs and not bs.dead and not enemies.has(bs):
		enemies.append(bs)
	want_attack = false
	tap_special = false
	tap_super = false
	tap_art = false
	# 1. minacce
	var threat := _threat(g, pos, enemies)
	if threat != Vector2.ZERO and randf() < _dodge_chance(threat_kind) and p.can_dash():
		move_dir = threat
		dash_now = true
		dodges += 1
		return
	# pozze e pietre che cadono: anche senza scatto ci si allontana camminando (come fa chiunque)
	if threat != Vector2.ZERO and threat_kind in ["isfet", "torchio", "piastra", "vaso", "spira"] and randf() < 0.5 + 0.5 * float(cfg["skill"]):
		move_dir = threat
		return
	if cfg["panic"] > 0.0 and randf() < cfg["panic"] * cfg["reaction"] and not enemies.is_empty():
		move_dir = Vector2.RIGHT.rotated(randf() * TAU)
		dash_now = true
		return
	# 2. combattimento
	if not enemies.is_empty():
		var target = enemies[0]
		var best := 1e9
		for e in enemies:
			var d: float = pos.distance_to(e.global_position) * _target_weight(e)
			if d < best:
				best = d
				target = e
		var to: Vector2 = target.global_position - pos
		var dist := to.length()
		aim_dir = to.normalized().rotated(deg_to_rad(randf_range(-cfg["aim_err"], cfg["aim_err"])))
		var want_range: float = cfg["range"]
		# armi a distanza: l'arco tiene lontano, il flagello sta alla punta della frusta
		if Run.weapon == "arco":
			want_range = maxf(want_range, 130.0)
		elif Run.weapon == "flagello":
			want_range = maxf(want_range, 60.0)
		var skill: float = cfg["skill"]
		var crowd := 0
		for e in enemies:
			if pos.distance_to(e.global_position) < 44.0:
				crowd += 1
		if target.is_boss or target.miniboss:
			# con Ammit e con il Serpente: addosso solo quando è stordita o si sta riprendendo, altrimenti a distanza
			var open_window: bool = target.state in ["stunned", "recover", "intro", "furia", "dive", "exhausted", "stuck", "bound", "dizzy"]
			want_range = 34.0 if (open_window or randf() > skill) else 125.0
			if Run.weapon == "arco":
				want_range = 150.0 if not open_window else 110.0
			elif Run.weapon == "flagello" and open_window:
				want_range = 64.0
		# Am-heh: quando ulula si cerca una pozza (anche se si sta combattendo altro); dal fiato ci si sposta di lato
		var amh = g.boss if g.boss != null and is_instance_valid(g.boss) and "leap_to" in g.boss else null
		if amh != null and amh.state == "howl" and randf() < 0.35 + 0.65 * skill:
			if not Hazards.in_water(get_tree(), pos):
				var best_pool = null
				for w in get_tree().get_nodes_in_group("water"):
					if w.drying:
						continue
					if best_pool == null or pos.distance_to(w.global_position) < pos.distance_to(best_pool.global_position):
						best_pool = w
				if best_pool != null:
					move_dir = (best_pool.global_position - pos).normalized()
					if pos.distance_to(best_pool.global_position) > 120.0 and p.can_dash():
						dash_now = true
			else:
				move_dir = Vector2.ZERO
			return
		if "leap_to" in target:
			if target.state == "howl" and randf() < 0.35 + 0.65 * skill:
				if not Hazards.in_water(get_tree(), pos):
					var best_pool = null
					for w in get_tree().get_nodes_in_group("water"):
						if best_pool == null or pos.distance_to(w.global_position) < pos.distance_to(best_pool.global_position):
							best_pool = w
					if best_pool != null:
						move_dir = (best_pool.global_position - pos).normalized()
				else:
					move_dir = Vector2.ZERO
				return
			if target.state in ["breath", "breath_windup"] and dist < target.breath_range + 10.0 and absf(target.aim.angle_to(pos - target.global_position)) < deg_to_rad(target.breath_arc) * 0.6 and randf() < skill:
				var side: Vector2 = target.aim.orthogonal()
				if side.dot(pos - target.global_position) < 0.0:
					side = -side
				move_dir = side
				return
		# Apopi: chi è bravo si mette dietro un palo di Serket, così l'affondo ci finisce contro
		if target.has_method("bot_bait") and randf() < skill:
			var bait: Vector2 = target.bot_bait(pos)
			if bait != Vector2.INF:
				move_dir = (bait - pos).normalized() if pos.distance_to(bait) > 8.0 else Vector2.ZERO
				return
		if dist > want_range + 6.0:
			move_dir = to.normalized()
		elif dist < want_range - 18.0:
			move_dir = -to.normalized()
		else:
			move_dir = to.normalized().orthogonal() * (1.0 if int(gt) % 4 < 2 else -1.0) * 0.6
		# accerchiato: chi è bravo colpisce e indietreggia, o scatta fuori
		if crowd >= 3 and randf() < skill:
			var away := Vector2.ZERO
			for e in enemies:
				var rel: Vector2 = pos - e.global_position
				if rel.length() < 60.0:
					away += rel.normalized()
			move_dir = away.normalized()
			if crowd >= 4 and p.can_dash() and randf() < skill * 0.5:
				dash_now = true
		# fuoco a terra: chi è bravo ci gira intorno
		for f in get_tree().get_nodes_in_group("fire"):
			if pos.distance_to(f.global_position) < f.radius + 12.0 and randf() < skill:
				move_dir = (move_dir + (pos - f.global_position).normalized() * 1.5).normalized()
		# trappole: chi è bravo le evita sempre, gli altri solo quando si accendono
		for trap in get_tree().get_nodes_in_group("traps"):
			if not trap.has_method("phase"):
				continue
			var tc: Vector2 = trap.global_position
			if trap.has_method("centers"):
				for c in trap.centers():
					if pos.distance_to(c) < pos.distance_to(tc):
						tc = c
			var near_trap: bool = pos.distance_to(tc) < 26.0
			if near_trap and (randf() < skill or (trap.phase() != "idle" and randf() < cfg["dodge"])):
				move_dir = (move_dir + (pos - tc).normalized() * 1.5).normalized()
		var reach := 46.0
		if Run.weapon == "arco":
			reach = 280.0
		elif Run.weapon == "flagello":
			reach = 84.0
		if dist < reach and (not (target.is_boss or target.miniboss) or want_range < 100.0 or Run.weapon == "arco"):
			want_attack = true
		# attacco caricato: il khopesh quando ha attorno tre nemici o un boss vicino, la lancia quando
		# ne ha almeno due in fila davanti; solo se non c'è nessuno addosso (mentre carichi sei lento)
		if charge_hold <= 0.0 and p.charge_cd <= 0.0 and not p.charging and p.spear_thrown == null and randf() < 0.5 * skill + 0.1:
			var close := 0
			var line := 0
			var touching := false
			for e in enemies:
				var d: float = pos.distance_to(e.global_position)
				if d < 60.0:
					close += 1
				if d < 22.0:
					touching = true
				if d < 200.0 and absf(aim_dir.angle_to(e.global_position - pos)) < 0.25:
					line += 1
			var good: bool = (close >= 3 or (target.is_boss and dist < 55.0)) if Run.weapon != "lancia" else line >= 2
			if Run.weapon == "arco":
				good = line >= 2 or (target.is_boss and dist < 260.0)
			elif Run.weapon == "flagello":
				good = dist > 70.0 and p._hook_target(aim_dir) != null
			if good and not touching:
				charge_hold = 1.35
				charges_used += 1
		if dist < 300.0 and randf() < cfg["eye"]:
			tap_special = true
		if p.art_ready() and _art_good(p, pos, enemies, target) and randf() < 0.25 + 0.6 * skill:
			tap_art = true
			arts_used += 1
		if Run.sekhem_ready() and (enemies.size() >= 3 or target.is_boss):
			tap_super = true
		return
	# 3. fuori dal combattimento: la fonte dell'Oasi, negozio, ricompense, poi porte
	for o in g.oasis_nodes:
		if is_instance_valid(o) and o is Oasis.Spring and not o.used and Run.hp < Run.max_hp - 1.0:
			var spot: Vector2 = o.global_position + Vector2(0, 42)
			if pos.distance_to(o.global_position) < o.reach - 8.0:
				Input.action_press("interact")
				interact_release = true
				shop_buys.append("fonte")
			move_dir = (spot - pos).normalized()
			return
	# l'Oasi: niente porta del deserto, si parla con Mahaf e si sale sulla sua barca
	if g.current_reward.get("kind", "") == "oasis" and is_instance_valid(g.ferry) and not g.boarding:
		var bspot: Vector2 = g.ferry.global_position + Vector2(0, 40)
		if pos.distance_to(g.ferry.global_position + Vector2(0, 12)) < 48.0:
			if not interact_release:
				Input.action_press("interact")
				interact_release = true
		move_dir = (bspot - pos).normalized() if pos.distance_to(bspot) > 6.0 else Vector2.ZERO
		return
	if not g.shop_items.is_empty():
		var want = null
		for it in g.shop_items:
			if not is_instance_valid(it) or it.sold or Run.ka < it.price:
				continue
			if it.kind == "heal" and Run.hp / Run.max_hp < 0.6:
				want = it
				break
			if it.kind != "heal" and want == null and randf() < float(cfg.get("spend", 0.8)):
				want = it
		if want != null:
			if pos.distance_to(want.global_position) < 16.0:
				Input.action_press("interact")
				interact_release = true
				shop_buys.append(want.kind)
			move_dir = (want.global_position - pos).normalized()
			return
	for c in g.world.get_children():
		if c.has_signal("collected"):
			move_dir = (c.global_position - pos).normalized()
			return
	# esperimento: patto di Set forzato in una stanza precisa (DUAT_FORCEPACT=numero di stanza)
	if force_pact > 0 and not force_pact_done and not g.doors.is_empty() and Run.room == force_pact:
		force_pact_done = true
		Run.hp = maxf(1.0, Run.hp - 10.0)
		g.doors.clear()
		g.start_room.call_deferred({"kind": "set"})
		return
	if not g.doors.is_empty():
		if door_pick == null or not is_instance_valid(door_pick) or not door_pick.open or door_pick._used or not g.doors.has(door_pick):
			door_pick = _pick_door(g)
		var d = door_pick
		if d != null:
			var target_pos: Vector2 = d.global_position
			move_dir = (target_pos - pos).normalized()
			# si entra con "interagisci", accanto alla porta (come un giocatore)
			if pos.distance_to(target_pos) < g.DOOR_REACH - 6.0 and d.open_k >= 0.6:
				Input.action_press("interact")
				interact_release = true
			return
	move_dir = Vector2.ZERO


func _threat(g, pos: Vector2, enemies: Array) -> Vector2:
	threat_kind = "colpo"
	# statue dell'ureo: si esce dalla riga che sta per prendere fuoco
	for u in get_tree().get_nodes_in_group("uraeus"):
		var d: Rect2 = u.danger()
		if d.size != Vector2.ZERO and d.grow(8.0).has_point(pos):
			threat_kind = "ureo"
			return u.escape_dir(pos)
	# Aker: l'ombra delle pietre che cadono, e il raggio dell'alba che ruota
	for c in g.world.get_children():
		if c is Hazards.FallingStone and not c.landed and c.t > c.warn - 0.45 and c._under(pos, 10.0):
			threat_kind = "aker_pietra"
			var away: Vector2 = pos - c.global_position
			return away.normalized() if away != Vector2.ZERO else Vector2.RIGHT
		if c is Hazards.DawnRay and c.t > c.warn - 0.3:
			var o: Vector2 = c.global_position
			var e2: Vector2 = c.end_point() if c.active() else o + Vector2.from_angle(c.angle) * c.length
			var ab := e2 - o
			var kk := clampf((pos - o).dot(ab) / maxf(ab.length_squared(), 0.01), 0.0, 1.0)
			if pos.distance_to(o + ab * kk) < 26.0:
				threat_kind = "aker_raggio"
				# si esce dal lato già spazzato dal raggio (o lo si passa con lo scatto)
				var rr: Vector2 = (pos - o).normalized()
				return rr.orthogonal() * -signf(c.sweep)
	# il Banco di Apopi: pozze di Isfet (se ci sei dentro, fuori) e spire che stanno per uscire
	for c in get_tree().get_nodes_in_group("isfet"):
		if c.inside(pos):
			threat_kind = "isfet"
			var out_v: Vector2 = pos - c.global_position
			return out_v.normalized() if out_v != Vector2.ZERO else Vector2.RIGHT
	for c in g.world.get_children():
		if c is Chaos.Coil and c.state != "sleep" and pos.distance_to(c.global_position) < Chaos.COIL_R + 10.0:
			threat_kind = "spira"
			var cv: Vector2 = pos - c.global_position
			return cv.normalized() if cv != Vector2.ZERO else Vector2.RIGHT
	# Shezmu (blocco 28): piastre del torchio che stanno per scendere e vasi di vino in arrivo
	for c in g.world.get_children():
		if c.has_method("danger") and c.has_method("peril"):
			var dv: Vector2 = c.danger(pos)
			if dv != Vector2.ZERO:
				threat_kind = "piastra"
				return dv
	for sz in get_tree().get_nodes_in_group("enemies"):
		if not ("vases" in sz) or sz.dead:
			continue
		# il torchio: le pietre ti seguono una dopo l'altra, si schivano continuando a muoversi
		for sp in sz.press_spots:
			if float(sp[1]) > 0.0 and float(sp[1]) < 0.9 and not sp[2] and pos.distance_to(sp[0]) < 38.0:
				threat_kind = "torchio"
				var pv: Vector2 = pos - sp[0]
				return pv.normalized() if pv != Vector2.ZERO else Vector2.RIGHT
		for v in sz.vases:
			var vp: Vector2 = v[0]
			if pos.distance_to(vp) < 34.0:
				threat_kind = "vaso"
				var vv: Vector2 = pos - vp
				return vv.normalized() if vv != Vector2.ZERO else Vector2.RIGHT
	# sfere e dardi in arrivo
	for c in g.world.get_children():
		if c is Area2D and "direction" in c and "style" in c:
			var rel: Vector2 = pos - c.global_position
			var along: float = rel.dot(c.direction)
			if along > 0.0 and along < 90.0:
				var perp: float = absf(rel.dot(c.direction.orthogonal()))
				if perp < 12.0:
					return c.direction.orthogonal() * (1.0 if rel.dot(c.direction.orthogonal()) > 0.0 else -1.0)
	# la sfera di Khepri: si vede arrivare (frecce rosse sulla traiettoria), ci si toglie di lato
	for b in get_tree().get_nodes_in_group("khepri_balls"):
		var bd: Vector2 = b.vel.normalized()
		var brel: Vector2 = pos - b.global_position
		var balong: float = brel.dot(bd)
		if balong > -6.0 and balong < 110.0 and absf(brel.dot(bd.orthogonal())) < 22.0:
			threat_kind = "khepri_ball"
			return bd.orthogonal() * (1.0 if brel.dot(bd.orthogonal()) > 0.0 else -1.0)
	# le mosse di Sokar con l'avviso a terra (revisione del 12/11: il bot non le conosceva e i dati su
	# Sokar erano falsati): carica del guardiano, salto dello sciacallo, picchiata dell'avvoltoio, miccia del Ba
	for e in enemies:
		var rel2: Vector2 = pos - e.global_position
		var d2 := rel2.length()
		var path: String = e.scene_file_path
		if path.ends_with("sokar_guard.tscn") and e.state == "windup" and e.st < 0.42 and d2 < 130.0:
			if absf(rel2.dot(e.facing.orthogonal())) < 20.0 and rel2.dot(e.facing) > -6.0:
				threat_kind = "sokar_guard"
				return e.facing.orthogonal() * (1.0 if rel2.dot(e.facing.orthogonal()) > 0.0 else -1.0)
		elif path.ends_with("jackal.tscn") and e.state == "windup" and e.st < 0.22 and d2 < 85.0:
			if absf(rel2.dot(e.aim.orthogonal())) < 16.0 and rel2.dot(e.aim) > -4.0:
				threat_kind = "jackal"
				return e.aim.orthogonal() * (1.0 if rel2.dot(e.aim.orthogonal()) > 0.0 else -1.0)
		elif path.ends_with("vulture.tscn") and e.state == "warn" and e.st < 0.3 and pos.distance_to(e.target) < 26.0:
			threat_kind = "vulture"
			var av: Vector2 = pos - e.target
			return av.normalized() if av != Vector2.ZERO else Vector2.RIGHT
		elif path.ends_with("damned_ba.tscn") and e.state == "fuse" and e.st < 0.4 and d2 < e.blast_radius + 12.0:
			threat_kind = "damned_ba"
			return rel2.normalized() if d2 > 0.1 else Vector2.RIGHT
	var court = get_tree().get_first_node_in_group("tribunal")
	if court != null:
		var esc_c: Vector2 = court.bot_escape(pos)          # i troni vuoti del Tribunale
		if esc_c != Vector2.ZERO:
			threat_kind = "trono"
			return esc_c
	for e in enemies:
		var rel: Vector2 = pos - e.global_position
		var d := rel.length()
		if "lunge_dir" in e and e.state == "windup" and d < 90.0 and e.st < 0.25:
			threat_kind = "mummy"
			return e.lunge_dir.orthogonal()
		if "sting_dir" in e and e.state == "windup" and d < 48.0 and e.st < 0.25:
			threat_kind = "scorpion"
			return rel.normalized()
		if e.has_method("bot_escape"):
			# Aker (fase 1) e i suoi leoni: la direzione di fuga la dice lui
			threat_kind = "aker"
			var esc: Vector2 = e.bot_escape(pos)
			if esc != Vector2.ZERO:
				return esc
			continue
		if "swapped" in e and "breath_range" in e:
			# Aker, il leone doppio: esce dal cono del soffio (il raggio e le pietre sono sotto)
			threat_kind = "aker"
			if e.state == "breath_windup" and e.st < 0.3:
				var hp_o: Vector2 = e.head_pos(e.side)
				var rel_h: Vector2 = pos - hp_o
				if rel_h.length() < e.breath_range + 16.0 and absf(e.aim.angle_to(rel_h)) < deg_to_rad(e.breath_angle) * 0.5 + 0.2:
					return Vector2(0.0, 1.0 if rel.y > 0.0 else -1.0)      # verso il fianco
			continue
		if "charge_speed" in e and "kind" in e:
			# Ieri e Domani
			threat_kind = "aker"
			if e.state == "charge_windup" and e.st < 0.3:
				var a2: Vector2 = e.aim
				if e._charge_line_dist(pos) < 26.0:
					return a2.orthogonal() * (1.0 if rel.dot(a2.orthogonal()) > 0.0 else -1.0)
			if e.state == "wave_windup" and e.st < 0.3 and d < e.wave_range + 16.0:
				return rel.normalized() if rel != Vector2.ZERO else Vector2.RIGHT
			if e.state == "pounce_windup" and e.st < 0.3 and pos.distance_to(e.leap_to) < e.pounce_radius + 14.0:
				return (pos - e.leap_to).normalized() if pos != e.leap_to else Vector2.RIGHT
			continue
		if "breach_len" in e:
			# Serket: esce dallo spicchio del ventaglio, esce dalle linee della coda
			threat_kind = "serket"
			if e.state == "fan_windup" and e.st < 0.3 and d < e.fan_radius + 16.0:
				return rel.normalized() if rel != Vector2.ZERO else Vector2.RIGHT
			if e.state in ["line_warn", "breach_warn"] and e.st < 0.35:
				var ln: float = e.line_len if e.state == "line_warn" else e.breach_len
				if e._seg_dist(pos, e.global_position, e.global_position + e.aim * ln) < 26.0:
					return e.aim.orthogonal() * (1.0 if rel.dot(e.aim.orthogonal()) > 0.0 else -1.0)
			if e.enraged and not e.buried and d < e.aura_radius + 6.0 and e.state != "recover":
				return rel.normalized() if rel != Vector2.ZERO else Vector2.RIGHT
			continue
		if "strike_speed" in e and "aim" in e:
			threat_kind = "serpent"
			if e.state == "windup" and e.st < 0.3 and absf(rel.normalized().dot(e.aim.orthogonal())) < 0.4:
				return e.aim.orthogonal()
			if e.state == "warn" and d < e.erupt_radius + 12.0:
				return rel.normalized() if rel != Vector2.ZERO else Vector2.RIGHT
		if "leap_to" in e:
			threat_kind = "amheh"
			if e.state == "leap_windup" and e.st < 0.3 and pos.distance_to(e.leap_to) < e.leap_radius + 12.0:
				return (pos - e.leap_to).normalized() if pos != e.leap_to else Vector2.RIGHT
			if e.state == "bite" and e.st < 0.25 and d < 70.0:
				return rel.normalized()
			continue
		if e.is_boss:
			threat_kind = "ammit"
			if e.state == "windup" and e.st < 0.3 and absf(rel.normalized().dot(e.charge_dir.orthogonal())) < 0.35:
				return e.charge_dir.orthogonal()
			if e.state == "bite" and e.st < 0.25 and d < 75.0:
				return rel.normalized()
	# marea di fuoco di Am-heh: fuori dall'acqua, si scatta nell'istante della vampata
	for c in g.world.get_children():
		if "cells" in c and "warn" in c and "hit" in c and not c.hit and c.t < c.warn and c.warn - c.t < 0.15 and not Hazards.in_water(get_tree(), pos):
			threat_kind = "marea"
			return Vector2.RIGHT.rotated(randf() * TAU)
	# onde d'urto di Ammit: attraversale scattando verso il centro
	for c in g.world.get_children():
		if "max_r" in c and "r" in c and not c.hit:
			var d: float = pos.distance_to(c.global_position)
			if c.r < d and d - c.r < 34.0:
				return (c.global_position - pos).normalized()
	return Vector2.ZERO


func _pick_door(g):
	var hp_ratio: float = Run.hp / Run.max_hp
	var best = null
	var best_score := -1e9
	for d in g.doors:
		if not is_instance_valid(d) or not d.open or d._used:
			continue                         # le porte sigillate non si scelgono
		var k: String = d.reward.get("kind", "")
		var score := randf()
		match k:
			"heal":
				score += 3.0 if hp_ratio < cfg["heal"] else -1.0
			"set":
				score += 2.0 if randf() < cfg["set"] else -2.0
			"boon":
				score += 1.0
				if force_god != "" and d.reward.get("god", "") == force_god:
					score += 6.0
			"ka":
				score += 0.3
			"boss", "guardian":
				score += 10.0
			"shop":
				score += 1.2 if Run.ka >= 45 else -1.5
			"ptah":
				score += 1.4                 # l'incudine di Ptah (blocco 26): i bot la prendono volentieri
		if score > best_score:
			best_score = score
			best = d
	return best


# ------------------------------------------------------------------ menu dei doni

func _menu(g) -> void:
	var btns: Array = g.menu.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("text"))
	if btns.is_empty():
		if g.has_method("choice_advance"):
			g.choice_advance()             # la frase del dio, una pagina alla volta, poi le carte
		return
	var best = btns[0]
	var best_score := -1e9
	if force_anubi != "" and Run.room <= 1 and Run.boons.is_empty():
		if force_anubi == "nessuno" and not anubi_done:
			anubi_done = true
			choices.append("anubi:nessuno")
			g._close_choice()
			return
		for id in Boons.ALL:
			if Boons.ALL[id]["name"] == force_anubi:
				choices.append("anubi:" + force_anubi)
				g._choose_start_boon(id)
				return
	for b in btns:
		var s := _score_card(_card_text(b))
		if s > best_score:
			best_score = s
			best = b
	var lines := _card_text(best).split("\n")
	choices.append(lines[0] + " / " + (lines[1] if lines.size() > 1 else ""))
	best.pressed.emit()


func _boon_id(name: String) -> String:
	for id in Boons.ALL:
		if Boons.ALL[id]["name"] == name:
			return id
	return name


func _card_text(b: Button) -> String:
	return str(b.get_meta("text", b.text))


func _score_card(text: String) -> float:
	var pick: String = cfg["pick"]
	var low := text.to_lower()
	var heavy := low.begins_with("dono pesante")
	var s := randf() * 0.5
	# quello che l'esperienza gli ha insegnato su questo dono (media delle stanze raggiunte)
	var lines := text.split("\n")
	if lines.size() > 1 and brain.has("boons"):
		var id := _boon_id(lines[1])
		var rec = brain["boons"].get(id, null)
		var avg := float(brain.get("avg_room", 4.0))
		if rec is Array and rec[1] > 0:
			s += float(cfg.get("learn", 1.0)) * clampf((float(rec[0]) / float(rec[1]) - avg) / 3.0, -1.5, 1.5)
		elif randf() < 0.3:
			s += 0.6                         # curiosità: prova i doni che non conosce
	match pick:
		"first":
			return 0.0
		"random":
			return randf()
		"damage":
			for w in ["danni", "danno", "critic", "brucia", "fiamme"]:
				if low.find(w) >= 0:
					s += 1.0
		"defense":
			for w in ["vita", "cura", "scudo", "subisci", "meno"]:
				if low.find(w) >= 0:
					s += 1.0
		"eye":
			for w in ["occhio"]:
				if low.find(w) >= 0:
					s += 2.0
		"value":
			for w in ["danni", "%", "critic", "vita massima"]:
				if low.find(w) >= 0:
					s += 0.7
			if low.find("prezzo") >= 0:
				s -= 0.3
	if heavy:
		s += 2.0 * cfg["heavy"] - 0.8
	return s


# ------------------------------------------------------------------ input

func _apply(p, real: float) -> void:
	var pos: Vector2 = p.global_position
	var dir := move_dir
	if dir != Vector2.ZERO:
		if pos.distance_to(last_pos) < 0.6:
			stuck_t += real
		else:
			stuck_t = 0.0
		if stuck_t > 0.8:
			unstick = dir.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
			unstick_t = 0.5
			stuck_t = 0.0
	last_pos = pos
	if unstick_t > 0.0:
		unstick_t -= real
		dir = (dir * 0.3 + unstick).normalized()
	_axis("move_left", "move_right", dir.x)
	_axis("move_up", "move_down", dir.y)
	_axis("aim_left", "aim_right", aim_dir.x)
	_axis("aim_up", "aim_down", aim_dir.y)
	if charge_hold > 0.0:
		charge_hold -= real
		Input.action_press("attack")          # tiene premuto: carica (rilascia a carica piena)
		if p.charge_full or charge_hold <= 0.0:
			charge_hold = 0.0
			Input.action_release("attack")
	elif want_attack:
		atk_flip = not atk_flip               # colpetti: la combo, senza caricare
		if atk_flip:
			if p.after_dash_t > 0.0 or p.dash_t > 0.0:
				dash_attacks += 1
			Input.action_press("attack")
		else:
			Input.action_release("attack")
	else:
		Input.action_release("attack")
	if dash_now:
		Input.action_press("dash")
		dash_now = false
		dash_release = true
	if tap_special:
		Input.action_press("special")
		tap_special = false
	else:
		Input.action_release("special")
	if tap_super:
		Input.action_press("super")
		tap_super = false
	else:
		Input.action_release("super")
	if tap_art:
		Input.action_press("art")
		tap_art = false
	else:
		Input.action_release("art")


## L'Arte dell'arma (blocco 25): come la userebbe un giocatore. Le Arti attorno a te quando ne hai almeno
## tre nel raggio (o un boss, o sei chiuso: due addosso); quelle a distanza (lancia, arco) quando almeno due
## nemici o un boss stanno nel cerchio sul punto dove cadrebbe. Gli artigli anche per difendersi: per quasi
## un secondo sei intoccabile.
## Banco di Apopi (blocco 28): chi va colpito prima. Portatore del velo, Divoratore di luce e uova prima
## di tutto (tolgono la luce, chiudono le scaglie, fanno nascere serpi); chi ha le scaglie chiuse dopo
## (fa il 10% dei danni: si aspetta il fascio di Ra).
func _target_weight(e) -> float:
	if e.get("innocent") == true:
		return 50.0                       # la Sala: le anime innocenti non si toccano
	if e.is_in_group("ammit_hearts"):
		return 0.35                       # i cuori sputati da Ammit: un punto di piuma ciascuno
	if e.is_in_group("judges") and e.get("feather") != true:
		return 3.5                        # il Tribunale: si colpisce chi ha la piuma
	if e.get("is_fake") == true:
		return 6.0                        # la falsa Ammit non ha ombra
	if e.is_in_group("grapes"):
		return 0.3                        # i dannati del torchio: abbatterli prima che Shezmu li sprema
	if e.is_in_group("veils") or e.is_in_group("light_eaters"):
		return 0.45
	if e.get_script() != null and String(e.get_script().resource_path).ends_with("apep_egg.gd"):
		return 0.6
	if e.has_method("scales_closed") and e.scales_closed():
		return 2.6
	return 1.0


func _art_good(p, pos: Vector2, enemies: Array, target) -> bool:
	var w: String = Run.weapon
	var r := {"khopesh": WeaponArt.KHOPESH["r"], "flagello": WeaponArt.FLAIL["r"], "scettro": WeaponArt.SCEPTRE["r"], "artigli": WeaponArt.CLAWS["r"]}.get(w, 0.0) as float
	var center := pos
	if w == "lancia" or w == "arco":
		var reach: float = WeaponArt.SPEAR["reach"] if w == "lancia" else WeaponArt.BOW["reach"]
		r = WeaponArt.SPEAR["r"] if w == "lancia" else WeaponArt.BOW["r"]
		center = pos + aim_dir * minf(reach, pos.distance_to(target.global_position))
	var inside := 0
	var close := 0
	var boss_in := false
	for e in enemies:
		var d: float = center.distance_to(e.global_position)
		if d < r * 0.85 + e.radius:
			inside += 1
			if e.is_boss or e.miniboss:
				boss_in = true
		if pos.distance_to(e.global_position) < 26.0:
			close += 1
	if w == "artigli" and close >= 2:
		return true
	return inside >= 3 or boss_in or (close >= 2 and w != "lancia" and w != "arco")


func _axis(neg: String, pos_action: String, v: float) -> void:
	if v < -0.05:
		Input.action_press(neg, -v)
		Input.action_release(pos_action)
	elif v > 0.05:
		Input.action_press(pos_action, v)
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos_action)


func _release_all() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "aim_left", "aim_right", "aim_up", "aim_down", "attack", "special", "super", "dash", "art"]:
		Input.action_release(a)


# ------------------------------------------------------------------ metriche

func _metrics(g, _p) -> void:
	if last_hp >= 0.0 and Run.hp < last_hp - 0.01:
		var src: String = Run.last_hit if Run.last_hit != "" else "?"
		if src == "serpent" and g.boss != null and is_instance_valid(g.boss):
			src = "serpent_" + str(g.boss.state)
		if src == "amheh" and g.boss != null and is_instance_valid(g.boss):
			src = "amheh_" + str(g.boss.state)
		if src in ["aker", "aker_lion", "apep", "shezmu", "serket"] and g.boss != null and is_instance_valid(g.boss) and "state" in g.boss:
			src = src + "_" + str(g.boss.state)
		if src == "ammit" and g.boss != null and is_instance_valid(g.boss):
			var kind: String = g.boss.state
			for c in g.world.get_children():
				if "max_r" in c and "r" in c:
					kind = "ruggito"
				elif c is Area2D and "style" in c and c.global_position.distance_to(_p.global_position) < 20.0:
					kind = "sputo"
			src = "ammit_" + kind
		dmg[src] = float(dmg.get(src, 0.0)) + (last_hp - Run.hp)
	elif last_hp >= 0.0 and Run.hp > last_hp + 0.01:
		heals += Run.hp - last_hp
	last_hp = Run.hp
	if Run.room != last_room:
		if last_room > 0:
			rooms.append({"room": last_room, "time": snappedf(gt - room_start, 0.1), "hp_end": int(Run.hp), "next": str(g.current_reward.get("kind", "")) + ":" + str(g.current_reward.get("god", "")),
				"mem": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1), "obj": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
				"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
				"res": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "region": Run.region})
		last_room = Run.room
		room_start = gt
	if Run.room > Run.ROOMS_PER_RUN:
		boss_time += get_process_delta_time() / maxf(Engine.time_scale, 0.0001)


func _finish(g, forced: String = "") -> void:
	done = true
	var result := "timeout"
	if g.finished:
		result = "win" if not g.player.dead else "death"
	if forced != "":
		result = forced
	var boss_hp := -1.0
	if g.trial != null and (g.boss == null or not is_instance_valid(g.boss)):
		g.boss = null
	if g.boss != null and is_instance_valid(g.boss):
		boss_hp = snappedf(g.boss.hp / g.boss.max_hp, 0.01)
	else:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.miniboss and not e.dead:
				boss_hp = snappedf(e.hp / e.max_hp, 0.01)      # i guardiani non stanno in g.boss
	var data := {
		"persona": persona, "exp": OS.get_environment("DUAT_EXP"), "tester": OS.get_environment("DUAT_TESTER"), "run_n": OS.get_environment("DUAT_RUN"), "seed": OS.get_environment("DUAT_SEED"), "result": result, "room": Run.room,
		"music_odd": music_odd, "charged": charges_used, "arts": arts_used, "dash_atk": dash_attacks, "spirit": {"dmg": Run.val("anubi_guide") if Run.has("anubi_guide") else 0.0, "kills": Run.spirit_kills, "rooms": sp_rooms, "chain_end": sp_chain_end, "chain_end_scarab": sp_chain_end_scarab}, "region": Run.region, "time": snappedf(gt, 0.1), "boss_time": snappedf(boss_time, 0.1), "boss_hp_left": boss_hp,
		"max_hp": Run.max_hp, "hp": Run.hp, "dmg_taken": dmg, "healed": snappedf(heals, 1),
		"kills": Run.kills, "dmg_dealt": int(Run.damage_dealt), "ka": Run.ka,
		"boons": Run.boons, "blessings": Run.blessings, "incisions": Run.incisions, "alloys": Run.alloys, "curses_left": Run.curses, "choices": choices,
		"rooms": rooms, "dodges": dodges, "shop": shop_buys, "killer": Run.last_hit,
		"trial": ({"wave": g.trial.wave, "score": g.trial.total_score(), "seals": g.trial.seals_got, "clean": g.trial.clean, "hard": g.trial.hard_taken, "weapon": Run.weapon} if g.trial != null else {}),
	}
	if result in ["timeout", "stallo"]:
		var es := []
		for e in get_tree().get_nodes_in_group("enemies"):
			es.append({"tipo": e.scene_file_path.get_file().get_basename(), "stato": str(e.get("state")), "pos": [roundi(e.global_position.x), roundi(e.global_position.y)], "vita": roundi(e.hp), "morto": e.dead})
		var hidden := 0
		for c in g.world.get_children():
			if c is Enemy and not c.is_in_group("enemies") and not c.dead:
				hidden += 1
				es.append({"tipo": c.scene_file_path.get_file().get_basename(), "stato": str(c.get("state")) + " (fuori dal gruppo)", "pos": [roundi(c.global_position.x), roundi(c.global_position.y)], "vita": roundi(c.hp)})
		var picks := []
		for c in g.world.get_children():
			if c.has_signal("collected"):
				picks.append([roundi(c.global_position.x), roundi(c.global_position.y), str(c.get("kind"))])
		var jars := []
		for j in get_tree().get_nodes_in_group("breakables"):
			jars.append([roundi(j.global_position.x), roundi(j.global_position.y)])
		data["stallo_extra"] = {"ricompense": picks, "giare": jars}
		data["stallo"] = {"alive": g.alive, "spawning": g.spawning, "cleared": g.cleared, "waves": g.waves.size(), "menu": g.menu != null, "porte": g.doors.size(), "giocatore": [roundi(g.player.global_position.x), roundi(g.player.global_position.y)], "nemici": es, "nascosti": hidden, "stanza": g.current_reward,
			"porte_aperte": g.doors.map(func(d): return [d.open, d._used, snappedf(d.open_k, 0.1), d.reward.get("kind", "")] if is_instance_valid(d) else ["morta"]),
			"pausa": get_tree().paused, "doors_after_boon": g.doors_after_boon, "scelte": choices.slice(-3), "panel": g.panel != null, "pause_menu": g.pause_menu != null,
			"figli": g.world.get_children().filter(func(c): return c.has_signal("collected")).size()}
	data["perf"] = {"max_ms": snappedf(perf_max, 0.1), "lenti": perf_slow, "fotogrammi": perf_frames, "nemici_max": perf_enemies, "dove": perf_room}
	data["meta"] = {"lapis": Meta.lapis, "casa": Meta.casa, "sfide": Meta.challenges, "amuleto": Run.amulet, "amuleti": Meta.amulets, "restauri": Meta.restorations, "serpent_wins": Meta.serpent_wins, "ka_bank": Meta.ka_bank, "tears": Meta.tears, "wins": Meta.ammit_wins, "chapters": Meta.chapter_levels, "equipped": Meta.chapters_equipped, "weight": Weights.total(), "bought": brain.get("last_bought", [])}
	data["cfg_now"] = {"reaction": snappedf(float(cfg["reaction"]), 0.001), "dodge": snappedf(base_dodge, 0.01), "skill": snappedf(float(cfg["skill"]), 0.01), "aim_err": snappedf(float(cfg["aim_err"]), 0.1), "heal": snappedf(float(cfg["heal"]), 0.01)}
	if brain_path != "":
		_learn_store(data)
	var f := FileAccess.open(out_path, FileAccess.READ_WRITE if FileAccess.file_exists(out_path) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(JSON.stringify(data))
	f.close()
	get_tree().quit()



## Dopo la discesa il tester ricorda: chi lo ha colpito, quali doni aveva e dove è arrivato.
func _learn_store(data: Dictionary) -> void:
	brain["runs"] = int(brain.get("runs", 0)) + 1
	var hits: Dictionary = brain.get("hits", {})
	for src in dmg:
		var key: String = String(src).split("_")[0]
		hits[key] = float(hits.get(key, 0.0)) + float(dmg[src])
	brain["hits"] = hits
	var reached: float = float(Run.room) + (1.0 if data["result"] == "win" else 0.0)
	var boons: Dictionary = brain.get("boons", {})
	for id in Run.boons:
		var rec = boons.get(id, [0.0, 0])
		boons[id] = [float(rec[0]) + reached, int(rec[1]) + 1]
	brain["boons"] = boons
	var n := float(brain["runs"])
	brain["avg_room"] = (float(brain.get("avg_room", reached)) * (n - 1.0) + reached) / n
	# morto con poca cura alle spalle: la prossima volta si cura un po' prima
	if data["result"] == "death" and Run.room <= Run.ROOMS_PER_RUN:
		brain["heal_shift"] = minf(0.4, float(brain.get("heal_shift", 0.0)) + 0.03 * float(cfg.get("learn", 1.0)))
	var f := FileAccess.open(brain_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(brain))
	f.close()
