extends SceneTree
## Il dialogo della Sfinge col dito: tocchi veri sullo schermo (InputEventScreenTouch + mouse emulato,
## come sul telefono) devono far andare avanti le righe fino al menu.
var frames := 0
var g = null
var taps := 0

func _talkbox():
	for n in g.find_children("*", "Control", true, false):
		if n.get_script() != null and n.has_method("_advance") and not n.closing:
			return n
	return null

func _initialize() -> void:
	root.get_node("Run").trial = true
	root.get_node("Meta").sphinx["visits"] = 0
	change_scene_to_file("res://scenes/game.tscn")

func _tap(at: Vector2, idx: int) -> void:
	var t := InputEventScreenTouch.new()
	t.position = at
	t.index = idx
	t.pressed = true
	Input.parse_input_event(t)
	var t2 := InputEventScreenTouch.new()
	t2.position = at
	t2.index = idx
	t2.pressed = false
	Input.parse_input_event(t2)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 30:
		g = current_scene
		root.get_node("Fx").device = "touch"
		root.get_node("Touch").active = true
		g.player.global_position = g.trial.statue.global_position + Vector2(0, 30)
		g.trial.open_menu()
	if frames > 40 and frames % 15 == 0:
		var tb = _talkbox()
		if tb == null:
			print("TALK OK: dialogo chiuso, gioco in pausa=", paused)
			quit()
			return true
		if tb.grid.visible:
			var b: Button = tb.grid.get_child(tb.grid.get_child_count() - 1)
			print("TALK menu dopo ", taps, " tocchi; tocco «", b.text, "» in ", b.get_global_rect())
			b.pressed.emit()
			taps = 0
			return false
		var vs: Vector2 = root.get_visible_rect().size
		_tap(Vector2(vs.x * 0.6, vs.y * 0.85), taps % 3)
		taps += 1
		if taps == 3:
			print("rect ", tb.get_global_rect(), " vis ", tb.is_visible_in_tree(), " filtro ", tb.mouse_filter, " vs ", vs)
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE_BUTTON_LEFT
			m.pressed = true
			m.position = Vector2(vs.x * 0.6, vs.y * 0.85)
			m.global_position = m.position
			Input.parse_input_event(m)
			var m2 := m.duplicate()
			m2.pressed = false
			Input.parse_input_event(m2)
		print("tocco ", taps, " riga ", tb.i, "/", tb.lines.size(), " car ", tb.text.visible_characters)
		if taps > 40:
			push_error("TALK BLOCCATO: i tocchi non fanno andare avanti il dialogo della Sfinge")
			quit()
			return true
	return false
