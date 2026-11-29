extends SceneTree
## Blocco 29: la Sala delle Due Verità. Il giocatore non muore (vita piena a ogni fotogramma). Passa per:
## le sei leggi (una stanza ciascuna, con i nemici della Sala), il Tribunale dei Tre (vite forzate: piuma che
## passa, troni dei caduti, l'ultimo infuriato), Ammit in quattro fasi (vita forzata alle soglie: piuma con
## schivata simulata e cuori spezzati, tuffo ed eruzione, la falsa, sopravvivenza e ginocchio), la vittoria.
var frames := 0
var g = null
var run = null
var step := 0
var mark := 0
var seen := {}
var laws_left: Array = []

func _initialize() -> void:
	change_scene_to_file("res://scenes/game.tscn")

func _process(_d: float) -> bool:
	frames += 1
	paused = false
	g = current_scene
	if g == null or not g.has_method("start_room"):
		return false
	if g.menu != null:
		g._close_choice()
	if g.player != null and is_instance_valid(g.player):
		g.player.hp = g.player.max_hp
		g.player.dead = false
	run = root.get_node("Run")
	if frames == 30:
		run.region = 4
		laws_left = run.LAWS.duplicate()
		step = 1
		mark = frames
	match step:
		1:
			# una stanza per legge
			if frames - mark == 1:
				if laws_left.is_empty():
					step = 10
					mark = frames
					return false
				var lw: String = laws_left.pop_front()
				OS.set_environment("DUAT_LAW", lw)
				run.room = 2 + (6 - laws_left.size())
				g.start_room({"kind": "boon", "god": "ra"})
			if frames - mark == 240:
				var l = g.get_tree().get_first_node_in_group("hall_laws")
				var kinds := {}
				for e in g.get_tree().get_nodes_in_group("enemies"):
					kinds[e.scene_file_path.get_file().get_basename()] = true
				print("sala: legge=%s nodo=%s nemici=%s bracieri=%d innocenti=%d" % [run.law, str(l != null), str(kinds.keys()), g.get_tree().get_nodes_in_group("hall_braziers").size(), g.get_tree().get_nodes_in_group("innocents").size()])
				# si infrange la legge apposta, dove si può
				if l != null:
					match run.law:
						"debole":
							for s in g.get_tree().get_nodes_in_group("innocents"):
								s.take_hit(5.0, Vector2.RIGHT, 0.0)
								break
						"pianto":
							for i in range(5):
								l.on_hurt()
						"fuga":
							for i in range(8):
								l.on_dash()
						"fiamma":
							for b in g.get_tree().get_nodes_in_group("hall_braziers"):
								b.light = 0.01
				# i nemici vicino ai bracieri li consumano: avviciniamone uno
				if run.law == "fiamma":
					var br = g.get_tree().get_first_node_in_group("hall_braziers")
					for e in g.get_tree().get_nodes_in_group("enemies"):
						if e.get("innocent") != true and br != null:
							e.global_position = br.global_position + Vector2(20, 0)
							break
			if frames - mark == 420:
				print("sala: cuore=%d dopo la legge %s" % [run.heart, run.law])
				for e in g.get_tree().get_nodes_in_group("enemies"):
					if e.get("innocent") != true:
						e.die()
			if frames - mark > 520:
				mark = frames
		10:
			if frames - mark == 1:
				OS.set_environment("DUAT_LAW", "")
				run.room = run.GUARDIAN_ROOM
				g.start_room({"kind": "guardian"})
			if frames - mark == 300:
				var js: Array = g.get_tree().get_nodes_in_group("judges")
				print("tribunale: giudici=%d piuma=%s" % [js.size(), str(js.map(func(j): return j.feather))])
				if js.size() != 3:
					print("tribunale: NON comparso")
					return true
				step = 11
				mark = frames
		11:
			var js: Array = g.get_tree().get_nodes_in_group("judges").filter(func(j): return not j.dead)
			for j in js:
				seen["giudice%d:%s:%s" % [j.who, j.state, j.move]] = true
			var court = g.get_tree().get_first_node_in_group("tribunal")
			if court != null:
				seen["fase%d" % court.phase] = true
				if not court.throne_casts.is_empty():
					seen["trono"] = true
			if frames - mark == 900 and js.size() == 3:
				js[0].die()
			if frames - mark == 1800 and js.size() >= 2:
				js[0].die()
			if frames - mark == 2800:
				for j in js:
					j.die()
			if frames - mark > 2900:
				var ks := seen.keys()
				ks.sort()
				print("tribunale visto: ", ks)
				print("tribunale: guardiano caduto=%s vittorie=%d" % [str(g.guardian_down), root.get_node("Meta").tribunal_wins])
				seen.clear()
				step = 20
				mark = frames
		20:
			if frames - mark == 1:
				run.room = run.ROOMS_PER_RUN + 1
				g.start_room({"kind": "boss"})
			if frames - mark == 400:
				var a = _ammit()
				if a == null:
					print("ammit: NON comparsa")
					return true
				print("ammit: vita %.0f fase %d" % [a.hp, a.phase])
				step = 21
				mark = frames
		21:
			var a = _ammit()
			if a == null:
				step = 30
				mark = frames
				return false
			seen["f%d:%s:%s" % [a.phase, a.state, a.move]] = true
			if g.get_tree().get_nodes_in_group("ammit_hearts").size() > 0:
				seen["cuori"] = true
				if a.phase == 1 and a.open_t <= 0.0:
					for h in g.get_tree().get_nodes_in_group("ammit_hearts"):
						h.take_hit(5.0, Vector2.RIGHT, 0.0)
			if a.open_t > 0.0:
				seen["bilancia_pende"] = true
			if a.fake != null and is_instance_valid(a.fake):
				seen["falsa"] = true
			var t := frames - mark
			if t == 1500:
				a.hp = a.max_hp * 0.69
			if t == 1520:
				a.take_hit(1.0, Vector2.RIGHT, 0.0)
			if t == 3200:
				a.hp = a.max_hp * 0.39
			if t == 3220:
				a.take_hit(1.0, Vector2.RIGHT, 0.0)
			if t == 4600:
				a.hp = a.max_hp * 0.09
			if t == 4620:
				a.take_hit(1.0, Vector2.RIGHT, 0.0)
			if a.state == "kneel" and not seen.has("colpo_finale"):
				seen["colpo_finale"] = true
				a.take_hit(a.hp / a.KNEEL_MULT + 5.0, Vector2.RIGHT, 0.0)
			if t > 7600:
				var ks := seen.keys()
				ks.sort()
				print("ammit visto: ", ks)
				print("ammit: non è caduta (fase %d, stato %s)" % [a.phase, a.state])
				return true
		30:
			if frames - mark > 900:
				var ks := seen.keys()
				ks.sort()
				print("ammit visto: ", ks)
				print("ammit: caduta, vittorie=%d, fine=%s" % [root.get_node("Meta").devourer_wins, str(g.finished)])
				return true
	return false

func _ammit():
	for e in g.get_tree().get_nodes_in_group("ammit"):
		if not e.dead and not e.is_fake:
			return e
	return null
