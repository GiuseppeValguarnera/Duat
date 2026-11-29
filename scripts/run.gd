extends Node
## Stato della discesa in corso: vita, doni, patti di Set, Sekhem.
## Qui c'è anche l'effetto di ogni dono, così è tutto in un posto solo.
## Il Ka non si azzera tra una run e l'altra: è la valuta permanente.

signal blessing_granted(id: String)

const ROOMS_PER_RUN := 10             ## stanze della Prima Ora; poi c'è la stanza del boss
const GUARDIAN_ROOM := 5              ## a metà discesa: il Serpente della Porta
const MIN_DASH_CD := 0.6              ## la pausa dello scatto non scende mai sotto questa, con tutti i doni
const SEKHEM_MAX := 100.0

## Le tappe della notte: 1 = le acque di Wernes (Am-heh), 2 = il deserto di Sokar (Aker). La
## discesa continua da una all'altra, come in Hades. Sokar è in costruzione: si gioca solo con
## DUAT_REGION2=1 (per le prove) finché non è completa.
const SOKAR_READY := true
## La terza regione, il Banco di Apopi (12/11/2026): aperta. Ci si arriva solo dopo Aker.
const APEP_TYPES := ["barca", "pozze", "pali", "torchio"]
const APEP_HP := 0.82                ## blocco 21: più nemici per ondata (×1,3), ognuno con il 18% di vita in meno


## Il tipo della stanza del Banco: i quattro tipi a rotazione, in un ordine mescolato a ogni discesa
## (così ogni discesa ne vede almeno tre, e due stanze di fila non sono mai uguali).
func next_apep_type() -> String:
	if apep_order.size() != APEP_TYPES.size() or room <= 1:
		apep_order = APEP_TYPES.duplicate()
		apep_order.shuffle()
	if OS.get_environment("DUAT_APEP_ROOM") != "":
		return OS.get_environment("DUAT_APEP_ROOM")
	return apep_order[(room - 1) % apep_order.size()]


const APEP_READY := true
## La quarta regione, la Sala delle Due Verità (blocco 29): la dodicesima ora, il giudizio. Ci si arriva solo
## dopo Apopi. Regole tutte sue: in ogni stanza un giudice pronuncia una LEGGE; chi la infrange appesantisce
## il cuore (Run.heart), e ogni punto di peso dà ai nemici il 4% di danni in più (solo qui). Il cuore leggero
## aiuta contro Ammit (scripts/ammit.gd). Leggi e pericoli in scripts/maat.gd.
const HALL_READY := true
const HALL_DAMAGE := 1.75             ## danni subiti nella Sala (il Banco ×1,5)
const HALL_KA := 1.25
const HALL_HP := 0.62                 ## la curva delle regioni qui arriverebbe a 10 volte Wernes: la vita si ridimensiona
const HEART_DMG := 0.04               ## ogni punto di peso del cuore: +4% di danni ai nemici della Sala
const HEART_MAX := 10
const LAWS := ["debole", "pianto", "attesa", "fuga", "fiamma", "soglia"]
var heart := 0                        ## il peso del cuore (Sala delle Due Verità): 0 = leggero
var heart_clean := 0                  ## stanze di fila senza leggi infrante (due tolgono un peso)
var law := ""                         ## la legge della stanza di adesso ("" fuori dalla Sala)
var law_order: Array = []


## La legge della stanza: le sei a rotazione, in ordine mescolato a ogni discesa (come i tipi del Banco).
func next_law() -> String:
	if law_order.size() != LAWS.size() or room <= 1:
		law_order = LAWS.duplicate()
		law_order.shuffle()
	if OS.get_environment("DUAT_LAW") != "":
		return OS.get_environment("DUAT_LAW")
	return law_order[(room - 1) % law_order.size()]


## Nella Sala delle Due Verità (non nella Sfinge).
func in_hall() -> bool:
	return region >= 4 and not trial


## Nel Banco di Apopi (non nella Sfinge).
func in_apep() -> bool:
	return region == 3 and not trial


## Il cuore si appesantisce (una legge infranta) o si alleggerisce; il segnale lo dice all'HUD e al gioco.
signal heart_changed(delta: int, why: String)

func add_heart(delta: int, why: String = "") -> void:
	var before := heart
	heart = clampi(heart + delta, 0, HEART_MAX)
	if heart != before:
		heart_changed.emit(heart - before, why)


const APEP_DAMAGE := 1.5              ## danni subiti nel Banco (Sokar ×1,25)
const APEP_KA := 1.2                         ## blocco 26c: era 1,5 (troppo Ka a fine gioco)
var apep_order: Array = []            ## Banco di Apopi: l'ordine dei quattro tipi di stanza di questa discesa
var apep_type := ""                  ## il tipo della stanza di adesso: barca, pozze, pali, torchio ("" altrove)
var region := 1


## La profondità totale della discesa, in piani: (regione - 1) × 10 + stanza. Sokar stanza 4 = 14.
## La usano Anubi (dialogue.gd), il registro nella Sala e il riepilogo di fine discesa.
func depth(reg: int = -1, rm: int = -1) -> int:
	if reg < 0:
		reg = region
	if rm < 0:
		rm = room
	return (reg - 1) * ROOMS_PER_RUN + rm


func max_region() -> int:
	if HALL_READY and APEP_READY and SOKAR_READY:
		return 4
	if APEP_READY and (SOKAR_READY or OS.get_environment("DUAT_REGION2") != ""):
		return 3
	return 2 if SOKAR_READY or OS.get_environment("DUAT_REGION2") != "" else 1


## Il nome della tappa, per l'HUD e i banner.
func region_name() -> String:
	if region >= 4:
		return Lang.t("Due Verità")
	if region >= 3:
		return Lang.t("Apopi")
	return Lang.t("Wernes") if region == 1 else Lang.t("Sokar")


var max_hp := 60.0
var hp := 60.0
var ka := 0
var room := 0
var boons := {}                       # id -> livello
var blessings: Array[String] = []     # benedizioni di Set ottenute
var curses: Array = []                # [{"curse", "rooms", "blessing"}]
var sekhem := 0.0
var divine := false                   # true durante la Forma Divina
var revived := false                  # Protezione di Bastet già usata in questa run
var sf_second_used := false           # Secondo Sguardo (dono della Sfinge) già usato
var word_ready := false               # Peso della Parola (Sfinge): il primo colpo dell'ondata
var trial_first := false              # modificatore della Sfinge «Primo sangue»
var trial_noheal := false             # modificatore della Sfinge «Digiuno»: nessuna cura
var sphinx_reopen := false            # «Riprova»: la prova si riapre col dialogo della Sfinge
var blood_kills := 0
var nefti_room_heal := 0.0             # Nefti: quanto ha già curato in questa stanza (c'è un tetto)
var nefti_hits := 0                    # Veglia Funebre: colpi a segno contati sotto un terzo della vita
var spirit_kills := 0                 # statistiche (bot): nemici finiti dagli spiriti di Anubi
var last_kill_depth := 0              # statistiche (bot): l'ultimo abbattuto, da te (0) o da uno spirito (n)
var kills := 0                        # statistiche per il riepilogo di fine run
var damage_dealt := 0.0
var start_msec := 0
const HEAL_BUDGET := 0.22                ## cure dei doni ed effetti a piena resa per stanza (frazione della vita massima)
const HEAL_OVER := 0.25                  ## oltre il tetto le cure rendono un quarto
var heal_room := 0.0                     ## cura già ricevuta in questa stanza (dai doni e dagli effetti)
var weigh_shield := 0.0              ## Pesatura del Cuore: scudo per la stanza dopo una stanza senza colpi
var embalm_used := false             ## Imbalsamazione: già usata in questa stanza
const WEIGH_SHIELD := 6.0
signal weighed                       ## la Pesatura è riuscita (il gioco mostra la scritta)
var mask_used := false                ## Capitolo 151: il primo colpo della stanza è già stato attutito
var heart_used := false               # Capitolo 30 già usato in questa discesa
var in_hub := false                   # true nella Sala del Giudizio
var training := false                 # nel Cortile di Neith: non si muore
var tutorial_replay := false          # blocco 27: l'addestramento rifatto dalla porta della Sala
var from_training := false            # di ritorno dall'addestramento: l'eroe riappare davanti alla sua porta
## La prova della Sfinge (blocco 15, sphinx.gd): equipaggiamento fisso, niente meta-progressione.
## trial_hp/speed/dmg li imposta sphinx_trial.gd a ogni ondata.
var trial := false
var trial_hp := 1.0
var trial_speed := 1.0
var trial_dmg := 1.0
var from_sphinx := false              # si torna nella Sala dalla porta della Sfinge
## Registro dei colpi (blocco 12, Opzioni → "Ultimi colpi"): gli ultimi HIT_LOG_MAX danni subiti,
## dal più recente. Ogni voce: fonte, danno, distanza dal centro della fonte, stato dell'attacco,
## secondi di volo per i proiettili (-1 se non è un proiettile). Resta tra una discesa e l'altra.
const HIT_LOG_MAX := 15
var heavy_strike := false               ## un attacco caricato sta colpendo (scudo dei guardiani: danno ×2)
var last_arrow_dmg := 0.0
var arrow_hit := false                  ## sta colpendo una freccia (gli avvoltoi in volo la prendono)               ## i danni della freccia che sta per essere parata
var hit_log: Array = []


func log_hit(entry: Dictionary) -> void:
	hit_log.push_front(entry)
	if hit_log.size() > HIT_LOG_MAX:
		hit_log.resize(HIT_LOG_MAX)


## "Mostra aree di danno" (Opzioni): i nemici disegnano le loro zone vere.
func show_zones() -> bool:
	return bool(Meta.options.get("zones", false))
var from_armory := false              # si torna nella Sala dalla porta del Cortile
var from_restore := false             # la Sala si è appena rinnovata (restauro): si riappare alla cassa
var from_casa := false                # si torna nella Sala dalla porta della Casa della Vita
var rebirth := ""                     # "death" o "win": nella Sala l'eroe riemerge dal disco solare (rebirth.gd)
var last_hit := ""                    # chi ti ha colpito per ultimo (per i commenti di Anubi)
var resume := {}                      # discesa salvata da riprendere (la imposta la Sala all'avvio)
var hold_descent := false             # web: "Esci" torna alla Sala; la discesa salvata riprende dal cancello

const DESCENT_PATH := "user://duat_discesa.cfg"   ## salvataggio a metà discesa


## L'arma della discesa e il suo aspetto (scelti nel Cortile di Neith).
var weapon := "khopesh"
var aspect := "faraone"
var aspect_level := 1
# l'amuleto della Casa della Vita (amulets.gd) e ciò che serve alle sfide (challenges.gd)
var amulet := ""
var amulet_level := 1
var amulet2 := ""                      ## il secondo amuleto (Collana a due amuleti)
var amulet2_level := 1
var voices_left := 0                   ## Voce degli Dèi: cambi delle scelte rimasti in questa discesa
var room_hit := false                  ## in questa stanza hai perso vita
var room_dashed := false               ## in questa stanza hai scattato
var ka_spent := 0                      ## Ka spesi dal Traghettatore in questa discesa
var was_stacks := 0                    ## Scettro Was: stanze pulite contate
var kheper_left := 0                   ## Scarabeo Kheper: doni che arrivano ancora al livello 2
var decoy_pos := Vector2.ZERO          ## Pilastro Djed: dove sta la statua che attira i nemici
var decoy_t := 0.0
# l'acqua alta dell'arena della Porta (arenas.gd): rallenta, scioglie il veleno, il Serpente ci si tuffa
var deep_center := Vector2.ZERO
var deep_radii := Vector2.ZERO


func in_deep(p: Vector2) -> bool:
	if deep_radii == Vector2.ZERO:
		return false
	return ((p - deep_center) / deep_radii).length() < 1.0


func aspect_val(id: String) -> float:
	if aspect != id or not Weapons.ALL[weapon]["aspects"].has(id):
		return 0.0
	return float(Weapons.ALL[weapon]["aspects"][id]["values"][clampi(aspect_level, 1, Weapons.MAX_LEVEL) - 1])


func new_run() -> void:
	weapon = Meta.weapon if Weapons.is_unlocked(Meta.weapon) else "khopesh"
	if Weapons.ALL.has(OS.get_environment("DUAT_WEAPON")):
		weapon = OS.get_environment("DUAT_WEAPON")       # prove: un'arma qualsiasi, anche non sbloccata
	aspect = Weapons.chosen_aspect(weapon)
	aspect_level = Weapons.aspect_level(weapon, aspect)
	max_hp = 60.0
	hp = max_hp
	room = 0
	region = 1
	boons.clear()
	blessings.clear()
	curses.clear()
	sekhem = 0.0
	divine = false
	revived = false
	sf_second_used = false
	word_ready = false
	blood_kills = 0
	ka = 0
	kills = 0
	incisions = ["", "", ""]
	alloys = []
	inc_hits = 0
	inc_volo = []
	ptah_doors = {}
	ptah_last_room = -99
	ptah_misses = 0
	heart = 0
	heart_clean = 0
	law = ""
	law_order = []
	nefti_room_heal = 0.0
	nefti_hits = 0
	hourglass_t = 0.0
	hourglass_used = false
	glyph_hits = 0
	lesson_regions.clear()
	spirit_kills = 0
	last_kill_depth = 0
	damage_dealt = 0.0
	start_msec = Time.get_ticks_msec()
	heart_used = false
	last_hit = ""
	mask_used = false
	weigh_shield = 0.0
	embalm_used = false
	amulet = Meta.amulet if Amulets.owned(Meta.amulet) else ""
	amulet_level = Amulets.level(amulet) if amulet != "" else 1
	if OS.get_environment("DUAT_AMULET") != "":       # per le prove: un amuleto al livello 3
		amulet = OS.get_environment("DUAT_AMULET")
		amulet_level = 3
	amulet2 = Meta.amulet2 if Favors.has("collana") and Amulets.owned(Meta.amulet2) and Meta.amulet2 != amulet else ""
	amulet2_level = Amulets.level(amulet2) if amulet2 != "" else 1
	voices_left = Favors.voices()
	room_hit = false
	room_dashed = false
	ka_spent = 0
	was_stacks = 0
	kheper_left = int(Amulets.value("kheper", amulet_lvl("kheper"))) if wears("kheper") else 0
	decoy_t = 0.0
	deep_radii = Vector2.ZERO
	if trial:
		_trial_setup()
		return
	if OS.get_environment("DUAT_INC") != "":        # per le prove: tre incisioni già fatte (es. sole,occhio,falco)
		set_incisions(Array(OS.get_environment("DUAT_INC").split(",")))
	Challenges.on_run_start()
	if chap("c17"):
		max_hp += Chapters.value("c17")
		hp = max_hp
	ka = int(Chapters.value("c110"))         # Campi di Iaru: Ka per il Traghettatore


## La prova della Sfinge: l'arma del giorno con il primo aspetto al livello 1, vita standard,
## niente amuleti, voci, Ka o capitoli (chap() e Chapters.is_equipped sono spenti).
func _trial_setup() -> void:
	weapon = Sphinx.weapon_of_day()
	aspect = Weapons.first_aspect(weapon)
	aspect_level = 1
	amulet = ""
	amulet_level = 1
	amulet2 = ""
	amulet2_level = 1
	voices_left = 0
	kheper_left = 0
	ka = 0
	trial_hp = 1.0
	trial_speed = 1.0
	trial_dmg = 1.0
	max_hp = 60.0
	hp = max_hp


# --- salvataggio a metà discesa ---------------------------------------------------
# All'inizio di ogni stanza la discesa viene salvata. Se il gioco si chiude (o il telefono
# chiude la pagina), al prossimo avvio si riparte dall'inizio di quella stanza.
# A fine discesa (morte, vittoria, abbandono) il salvataggio viene cancellato.

func save_descent(reward: Dictionary, extra: Dictionary) -> void:
	if trial:
		return                                # la prova della Sfinge non tocca la discesa salvata
	var d := {
		"max_hp": max_hp, "hp": hp, "ka": ka, "room": room, "boons": boons.duplicate(),
		"blessings": Array(blessings), "curses": curses.duplicate(true), "sekhem": sekhem,
		"revived": revived, "blood_kills": blood_kills, "kills": kills, "damage_dealt": damage_dealt,
		"elapsed": Time.get_ticks_msec() - start_msec, "heart_used": heart_used, "reward": reward,
		"ka_spent": ka_spent, "was": was_stacks, "kheper": kheper_left, "region": region,
		"amulet": amulet, "amulet2": amulet2, "voices": voices_left, "lesson": lesson_regions.duplicate(),
		"incisions": incisions.duplicate(), "ptah": ptah_doors.duplicate(), "ptah_last": ptah_last_room,
		"heart": heart, "heart_clean": heart_clean,
	}
	d.merge(extra)
	var cfg := ConfigFile.new()
	cfg.set_value("discesa", "stato", d)
	cfg.save(DESCENT_PATH)


func has_saved_descent() -> bool:
	return FileAccess.file_exists(DESCENT_PATH)


func load_descent() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(DESCENT_PATH) != OK:
		return {}
	return cfg.get_value("discesa", "stato", {})


func clear_descent() -> void:
	if has_saved_descent():
		DirAccess.remove_absolute(DESCENT_PATH)


func apply_descent(d: Dictionary) -> void:
	max_hp = d.get("max_hp", max_hp)
	hp = d.get("hp", hp)
	ka = d.get("ka", 0)
	room = d.get("room", 1)
	boons = clean_boons(d.get("boons", {}))
	blessings.assign(d.get("blessings", []))
	curses = d.get("curses", []).duplicate(true)
	sekhem = d.get("sekhem", 0.0)
	revived = d.get("revived", false)
	blood_kills = d.get("blood_kills", 0)
	kills = d.get("kills", 0)
	damage_dealt = d.get("damage_dealt", 0.0)
	start_msec = Time.get_ticks_msec() - int(d.get("elapsed", 0))
	heart_used = d.get("heart_used", false)
	ka_spent = d.get("ka_spent", 0)
	region = d.get("region", 1)
	was_stacks = d.get("was", 0)
	kheper_left = d.get("kheper", 0)
	voices_left = d.get("voices", voices_left)
	lesson_regions.assign(d.get("lesson", []))
	incisions = (d.get("incisions", ["", "", ""]) as Array).duplicate()
	while incisions.size() < Incisions.SLOTS:
		incisions.append("")
	alloys = Incisions.alloys_of(incisions)
	ptah_doors = (d.get("ptah", {}) as Dictionary).duplicate()
	ptah_last_room = int(d.get("ptah_last", -99))
	heart = int(d.get("heart", 0))
	heart_clean = int(d.get("heart_clean", 0))
	if d.has("amulet"):
		amulet = d["amulet"]
		amulet_level = Amulets.level(amulet) if amulet != "" else 1
		amulet2 = d.get("amulet2", "")
		amulet2_level = Amulets.level(amulet2) if amulet2 != "" else 1


## Porti questo amuleto (al primo o al secondo sigillo)?
func wears(id: String) -> bool:
	return id != "" and (amulet == id or amulet2 == id)


## Il livello dell'amuleto che porti con questo id.
func amulet_lvl(id: String) -> int:
	return amulet2_level if amulet2 == id and amulet != id else amulet_level


## Imposta le tre incisioni (prove e salvataggi) e ricalcola le leghe.
func set_incisions(arr: Array) -> void:
	incisions = arr.duplicate()
	alloys = Incisions.alloys_of(incisions)


func level(id: String) -> int:
	return boons.get(id, 0)


func has(id: String) -> bool:
	return boons.has(id) or blessings.has(id)


## Hai il dono E agisce su questo tipo di colpo? (Boons.acts_on: "occhio", "freccia", "khopesh"...)
func hit_has(id: String, origin: String) -> bool:
	return has(id) and Boons.acts_on(id, origin)


## Doni rinominati o passati a un altro dio (blocco 10): i salvataggi vecchi li ritrovano.
## Gli id che non esistono più (Calcolo di Thoth, Parola dello Scriba, Conoscenza Proibita…) si
## lasciano cadere senza errori.
const BOON_ALIASES := {"thoth_tri": "horus_multi", "thoth_pierce": "horus_pierce", "duo_ra_thoth": "duo_ra_horus",
	"duo_thoth_bastet": "duo_horus_bastet", "arco_horus": "arco_ricochet"}


static func clean_boons(src: Dictionary) -> Dictionary:
	var out := {}
	for k in src:
		var id := String(BOON_ALIASES.get(String(k), String(k)))
		if Boons.ALL.has(id):
			out[id] = clampi(int(src[k]), 1, Boons.MAX_LEVEL)
	return out


## Il numero del dono al livello attuale (0 se non lo hai).
func val(id: String) -> float:
	var l := level(id)
	if l == 0 or Boons.is_heavy(id):
		return 0.0
	var v: Array = Boons.ALL[id]["values"]
	return float(v[mini(l, v.size()) - 1])


func add_boon(id: String) -> void:
	var god := String(Boons.ALL[id].get("god", ""))
	# Scarabeo Kheper: i primi doni nuovi della discesa arrivano già al livello 2
	if kheper_left > 0 and level(id) == 0 and not (god in ["anubi", "duo", "set"]) and not Boons.is_heavy(id) \
			and Boons.ALL[id].has("values") and (Boons.ALL[id]["values"] as Array).size() >= 2:
		kheper_left -= 1
		boons[id] = 1
	boons[id] = level(id) + 1
	Challenges.on_boon(god)
	if id == "anubi_stone":
		max_hp += val(id)
		hp += val(id)
	if id == "bastet_heavy":
		max_hp = maxf(20.0, max_hp - 15.0)
		hp = minf(hp, max_hp)
	if id == "anubi_canopic":
		max_hp -= 10.0
		hp = minf(hp, max_hp)
	if id == "anubi_tribute":
		max_hp -= 5.0
		hp = minf(hp, max_hp)
	if id == "anubi_dread":
		max_hp -= 5.0
		hp = minf(hp, max_hp)
	if id == "anubi_granite":
		max_hp += val(id)
		hp += val(id)
	if id == "anubi_light":
		max_hp -= 5.0
		hp = minf(hp, max_hp)
	if id == "sf_sandstone":
		max_hp += val(id)                       # Pelle d'Arenaria (Sfinge)
		hp += val(id)
	if id == "nefti_heavy":
		max_hp = maxf(20.0, max_hp - 20.0)      # Fame dei Defunti: il prezzo
		hp = minf(hp, max_hp)


# --- patti di Set -----------------------------------------------------------------

func add_pact(curse: String, blessing: String) -> void:
	curses.append({"curse": curse, "rooms": Boons.SET_CURSES[curse]["rooms"], "blessing": blessing})


## Davanti ai guardiani, ai boss e al Traghettatore Set tace: la maledizione non agisce
## e non conta la stanza. Così il patto non ti lascia maledetto nello scontro più duro.
var curse_paused := false


func cursed(curse: String) -> bool:
	if curse_paused:
		return false
	for c in curses:
		if c["curse"] == curse:
			return true
	return false


## Da chiamare a ogni stanza ripulita: le maledizioni scadono e arrivano le benedizioni.
## Una stanza della discesa è finita (anche quelle senza maledizioni da contare): le sfide "di
## fila", lo Scettro Was e i livelli dell'amuleto al collo.
func room_done() -> void:
	if training:
		return
	Challenges.on_room_done(room_hit, room_dashed)
	if wears("was") and not room_hit:
		was_stacks = mini(5, was_stacks + 1)
	for a in [amulet, amulet2]:
		if a != "":
			Meta.amulet_rooms[a] = Amulets.rooms(a) + 1
	if not trial and weapon != "":
		Meta.weapon_rooms[weapon] = int(Meta.weapon_rooms.get(weapon, 0)) + 1     # le evoluzioni dell'arma
	weigh_shield = 0.0
	if has("anubi_tribute") and not room_hit and not trial:
		ka += int(val("anubi_tribute"))           # Pesatura del Cuore (blocco 28): stanza senza colpi
		weigh_shield = WEIGH_SHIELD
		weighed.emit()
	room_hit = false
	room_dashed = false


func room_cleared() -> void:
	if curse_paused:
		return
	var still := []
	for c in curses:
		c["rooms"] -= 1
		if c["rooms"] <= 0:
			grant_blessing(c["blessing"])
		else:
			still.append(c)
	curses = still


func grant_blessing(id: String) -> void:
	blessings.append(id)
	if id == "set_vigor":
		max_hp += 15.0
		hp += 12.0
	blessing_granted.emit(id)


# --- Sekhem -----------------------------------------------------------------------

## Il Sekhem è il dono di Am-heh: si sblocca per sempre la prima volta che lo sconfiggi.
func sekhem_unlocked() -> bool:
	return Meta.sekhem_unlocked and not trial


func add_sekhem(amount: float) -> void:
	if divine or not sekhem_unlocked():
		return
	var m := 1.5 if has("set_sekhem") else 1.0
	m *= 1.0 + val("iside_word") / 100.0
	sekhem = minf(SEKHEM_MAX, sekhem + amount * m)


func sekhem_ready() -> bool:
	return sekhem >= SEKHEM_MAX


# --- effetti ----------------------------------------------------------------------

## Un capitolo del Libro dei Morti è attivo in questa discesa?
func chap(id: String) -> bool:
	return Meta.chapters_equipped.has(id) and not trial


func all_damage_mult() -> float:
	var m := 1.25 if has("set_might") else 1.0
	if wears("was"):
		m *= 1.0 + was_stacks * Amulets.val_of("was") / 100.0     # Scettro Was: le stanze pulite
	if has("anubi_stone"):
		m *= 0.95                # Cuore di Pietra: più vita, colpi un po' più deboli
	if has("anubi_feast"):
		m *= 0.95                # Banchetto Funebre: il prezzo
	if has("thoth_stolen"):
		m *= 0.8                 # Tempo Rubato: il prezzo
	if has("shu_heavy"):
		m *= 0.8                 # Il Cielo Cade: il prezzo
	if chap("c125") and hp > max_hp * 0.8:
		m *= 1.0 + Chapters.value("c125") / 100.0
	m *= 1.0 + val("sf_fang") / 100.0       # Zanna del Custode (Sfinge)
	return m


func khopesh_mult() -> float:
	var m := 1.0 + val("sekhmet_fury") / 100.0
	if has("sekhmet_heavy"):
		m *= 1.5
	if has("sobek_heavy"):
		m *= 1.4
	if has("iside_heavy"):
		m *= 0.75
	if has("horus_heavy"):
		m *= 0.6
	return m * all_damage_mult()


func eye_damage_mult() -> float:
	var m := (1.0 + val("ra_eye") / 100.0) * all_damage_mult()
	if has("anubi_mouth"):
		m *= 0.9
	m *= 1.0 + val("horus_seek") / 100.0
	if has("horus_heavy"):
		m *= 2.0
	m *= 1.0 + Chapters.value("c42") / 100.0
	return m


## Il Sole e la Luna (Horus): quante volte di fila si può lanciare l'Occhio.
func eye_charges() -> int:
	return maxi(1, int(val("horus_twin")))


func eye_cooldown_mult() -> float:
	var m := 1.0
	if has("ra_heavy"):
		m *= 1.5
	if has("anubi_mouth"):
		m *= 1.0 - val("anubi_mouth") / 100.0
	if chap("c89"):
		m *= 1.0 - Chapters.value("c89") / 100.0
	m *= 1.0 - val("sf_eye") / 100.0        # Occhio Sfrontato (Sfinge)
	return m


## Quanti nemici in più l'Occhio di Horus può attraversare. Senza doni: nessuno.
func eye_pierce() -> int:
	if has("horus_heavy"):
		return 99
	return int(val("horus_pierce"))


func eye_rays() -> int:
	return maxi(1, int(val("horus_multi")))


func khopesh_burns() -> bool:
	return has("ra_burn") or has("ra_heavy") or has("arco_ra")


func eye_burns() -> bool:
	return has("ra_eye") or has("ra_heavy")


func burn_tick_damage() -> float:
	var b := maxf(maxf(val("ra_burn"), val("arco_ra")), val("flagello_ra"))
	b = maxf(b, art_val("ra"))
	if b <= 0.0:
		b = 5.0
	return b * (1.6 if has("ra_heavy") else 1.0)


## Doni dell'Arte (blocco 24): il valore del dono del dio `god` per l'Arte dell'arma impugnata (0 se non c'è).
func art_val(god: String) -> float:
	return val("arte_%s_%s" % [weapon, god])


func art_has(god: String) -> bool:
	return has("arte_%s_%s" % [weapon, god])


## CAOS (blocco 25): dalla stanza 6 di Wernes le stanze si riempiono sempre di più. Restituisce i nemici
## in più per ondata (0,35 = +35%). Wernes +7% a stanza dalla 6 (+35% alla 10); Sokar e il Banco partono
## da +15% e salgono del 3% a stanza (sopra la loro densità di regione, ×1,3).
const CHAOS_FROM := 6
const CHAOS_STEP_1 := 0.07
const CHAOS_BASE_2 := 0.15
const CHAOS_STEP_2 := 0.03
## Da quando c'è il caos, l'ondata dopo arriva quando della prima resta un quarto (non più a stanza vuota).
const CHAOS_OVERLAP := 0.25


func chaos() -> float:
	if trial or OS.get_environment("DUAT_NOCHAOS") != "":
		return 0.0
	if trial:
		return 0.0
	if region <= 1:
		return CHAOS_STEP_1 * maxf(0.0, room - CHAOS_FROM + 1)
	return CHAOS_BASE_2 + CHAOS_STEP_2 * room


func chaos_on() -> bool:
	return OS.get_environment("DUAT_NOCHAOS") == "" and not trial and (region >= 2 or room >= CHAOS_FROM)


func move_mult() -> float:
	var m := 1.15 if has("set_swift") else 1.0
	if has("anubi_light"):
		m *= 1.12
	if has("sobek_heavy"):
		m *= 0.85
	if has("anubi_linen"):
		m *= 0.95
	if has("anubi_granite"):
		m *= 0.9
	return m * Incisions.speed_mult()


func dash_cooldown_mult() -> float:
	var m := 1.0
	if has("anubi_light"):
		m *= 1.0 - val("anubi_light") / 100.0
	if has("anubi_shroud"):
		m *= 1.2                 # Sudario: il prezzo
	m *= 1.0 - val("bastet_step") / 100.0
	if has("ra_dawn"):
		m *= 1.4
	m *= 1.0 - Chapters.value("c56") / 100.0
	m *= 1.0 - val("sf_sand") / 100.0       # Sabbia sotto i Piedi (Sfinge)
	return m


func damage_taken_mult() -> float:
	var m := 1.3 if cursed("fragile") else 1.0
	if trial:
		m *= trial_dmg
	if region >= 4:
		m *= HALL_DAMAGE * (1.0 + HEART_DMG * heart)   # il cuore pesante: i nemici della Sala colpiscono più forte
	elif region >= 3:
		m *= APEP_DAMAGE
	elif region >= 2:
		m *= SOKAR_DAMAGE
	m *= 1.0 + 0.2 * Weights.rank("zanne")
	m *= 1.0 - val("sobek_skin") / 100.0
	m *= low_hp_guard()
	m *= 1.0 - feather_guard()
	return m


## Piuma di Ma'at: 10% di danni in meno, +2% a ogni morte, fino al 30%.
func feather_guard() -> float:
	if not Meta.feather or trial:
		return 0.0
	return minf(0.3, 0.1 + 0.02 * Meta.feather_deaths)


## Piuma di Ma'at: le ricompense della discesa (tranne il Ka, che vale il 40% a casa) a metà,
## arrotondate per difetto: lapislazzuli, cuori, premi del serdab, Lacrime delle sfide.
func feather_half(n: int) -> int:
	return floori(n / 2.0) if Meta.feather else n


func feather_halff(x: float) -> float:
	return floorf(x / 2.0) if Meta.feather else x


## Vita dei nemici: +6% per ogni stanza dopo la prima, più l'eventuale prezzo di Anubi.
## Sokar è la seconda tappa: colpisce più forte e lascia più Ka. La vita dei nemici segue la curva
## delle regioni (region_hp_curve).
const SOKAR_DAMAGE := 1.25
const SOKAR_KA := 1.1                        ## blocco 26c: era 1,25
## La curva della vita dei nemici, uguale per tutte le regioni (anche future): Wernes parte da 1 e
## sale di REGION_STEP a stanza; ogni regione dopo parte dall'ultima stanza della precedente
## +REGION_JUMP e sale con un passo doppio. Wernes 1,00 → 1,54; Sokar 1,77 → 2,85.
const REGION_STEP := 0.06
const REGION_JUMP := 1.15


## Profondità per le trappole: in Sokar sono già quelle della terza stanza.
func trap_depth() -> int:
	return room + (2 if region >= 2 else 0)


static func region_hp_curve(reg: int, rm: int) -> float:
	var base := 1.0
	var step := REGION_STEP
	for i in range(1, reg):
		base = (base + step * (ROOMS_PER_RUN - 1)) * REGION_JUMP
		step *= 2.0
	return base + step * (clampi(rm, 1, ROOMS_PER_RUN) - 1)


## --- La bilancia nascosta (blocco 26c) ------------------------------------------------------------
## Più doni accumuli OLTRE il normale per la profondità, più i nemici crescono, in silenzio (niente HUD,
## niente testi). Chi sta nella media non sente nulla. Nemici normali: vita e danni; boss e guardiani:
## solo vita e della metà (così una stanza normale non diventa più dura del suo guardiano).
const HIDDEN_PER_DEPTH := 0.8          ## "punti di potere" attesi per ogni stanza di profondità
const HIDDEN_FREE := 1.0               ## margine prima che conti
const HIDDEN_HP := 0.02                ## +2% di vita per punto in più
const HIDDEN_HP_MAX := 0.25
const HIDDEN_DMG := 0.01               ## +1% di danni per punto in più
const HIDDEN_DMG_MAX := 0.12
const HIDDEN_BIG := 0.5                ## boss e guardiani: metà della vita in più, niente danni in più


## I punti di potere: 1 a dono (1,5 se doppio, pesante o raro), +0,5 a livello in più, 1 a incisione,
## 1 a lega. I patti di Set e i doni della Sfinge non contano.
func power_points() -> float:
	var pts := 0.0
	for id in boons:
		if not Boons.ALL.has(id):
			continue
		var b: Dictionary = Boons.ALL[id]
		var special: bool = b.get("god", "") == "duo" or b.get("heavy", false) or Boons.is_rare(id)
		pts += 1.5 if special else 1.0
		pts += 0.5 * maxf(0.0, float(boons[id]) - 1.0)
	for g in incisions:
		if g != "":
			pts += 1.0
	pts += float(alloys.size())
	return pts


func power_excess() -> float:
	if trial or in_hub:
		return 0.0
	return maxf(0.0, power_points() - HIDDEN_PER_DEPTH * depth(region, room) - HIDDEN_FREE)


func hidden_hp(big: bool) -> float:
	var k := minf(HIDDEN_HP_MAX, HIDDEN_HP * power_excess())
	return k * HIDDEN_BIG if big else k


func hidden_dmg() -> float:
	return minf(HIDDEN_DMG_MAX, HIDDEN_DMG * power_excess())


func enemy_hp_mult() -> float:
	if trial:
		return trial_hp
	var m := region_hp_curve(region, room)
	if region >= 4:
		m *= HALL_HP
	if has("anubi_guide"):
		m *= 1.05
	if cursed("tough"):
		m *= 1.25
	m *= 1.0 + 0.2 * Weights.rank("piombo")
	return m


## Ira del Deserto: il khopesh attacca più rapidamente.
func attack_speed_mult() -> float:
	return 0.8 if has("set_rage") else 1.0


## Sentenza dello Sciacallo: il prezzo, -5% ai danni (la sentenza vera è in after_player_hit).
func jackal_mult(_hp_ratio: float) -> float:
	if not has("anubi_jackal"):
		return 1.0
	return 0.95                  # blocco 28: Sentenza dello Sciacallo, il prezzo (l'effetto è in after_player_hit)


## Shu: lo schianto di un nemico spinto contro un muro, una colonna o un altro nemico. Il Soffio di
## Shu lo porta a 8/12/16; senza, le spinte di Shu fanno uno schianto da 6.
func shu_slam_damage() -> float:
	var base := maxf(val("shu_breath"), val("arco_shu"))      # Soffio di Shu o Freccia del Vento
	return (base if base > 0.0 else 6.0) * all_damage_mult()


# --- Thoth: tempo, parole e misura (blocco 10) -------------------------------------------

const HOURGLASS_SLOW := 0.6            ## Clessidra: nemici e proiettili -60%
const STOLEN_SLOW := 0.2               ## Tempo Rubato: -20%, sempre
const MIN_ENEMY_SPEED := 0.35          ## mai sotto il 35%, con tutte le fonti di rallentamento insieme
const GLYPH_EVERY := 8                 ## Geroglifo Scritto: ogni quanti colpi a segno
const JUDGMENT := 0.12                 ## Giudizio di Thoth: sotto questa frazione di vita, i normali muoiono
const TRUE_NAME_SHIELD := 4.0          ## Nome Vero: scudo della Prima Parola (fino a 12)
var hourglass_t := 0.0                 ## Clessidra: secondi di rallentamento rimasti
var hourglass_used := false            ## Clessidra: già scattata in questa stanza
var glyph_hits := 0
## Incisioni di Ptah (blocco 26, incisions.gd): i tre posti dell'arma, le leghe attive e lo stato degli effetti.
var incisions: Array = ["", "", ""]
var alloys: Array = []
var inc_finisher_frame := -1            ## il fotogramma in cui sta colpendo un colpo finale
var last_crit_frame := -1               ## il fotogramma dell'ultimo critico (Sole: i critici incendiano)
var inc_dart_hit := false               ## sta colpendo un effetto delle incisioni (non conta per gli altri)
var inc_pool_msec := 0
var inc_pool_hits := 0
var inc_piena_frame := -1
var inc_hits := 0
var inc_volo: Array = []
var inc_mattino := 0.0                  ## Loto del mattino: quanto ha già restituito l'Arte in corso
var art_striking := false               ## l'Arte sta colpendo (weapon_art.gd)
var ptah_doors := {}                    ## regione -> incudini già comparse
var ptah_last_room := -99
var ptah_misses := 0
var streak := 0                      ## colpi di fila senza essere colpiti (solo da vedere, blocco 23)
var streak_msec := 0                 ## quando è arrivato l'ultimo colpo (la serie si spegne dopo STREAK_GAP)
var streak_best := 0
const STREAK_GAP := 2200
var lesson_regions: Array = []         ## Lezione dello Scriba: regioni in cui un dono è già salito


## Velocità di nemici e proiettili nemici per Thoth (Clessidra, Tempo Rubato), già col minimo.
func thoth_time() -> float:
	var k := 1.0
	if hourglass_t > 0.0:
		k -= HOURGLASS_SLOW
	if has("thoth_stolen"):
		k -= STOLEN_SLOW
	return maxf(k, MIN_ENEMY_SPEED)


## Clessidra di Thoth: la prima volta nella stanza che il giocatore viene colpito (player.gd).
func on_player_hurt() -> void:
	streak = 0                            # la serie di colpi finisce quando ti colpiscono
	if in_hall():
		Maat.on_player_hurt(get_tree())   # «Non ho lasciato che il mio sangue bagnasse la Sala»
	if has("thoth_hourglass") and not hourglass_used:
		hourglass_used = true
		hourglass_t = val("thoth_hourglass")
		var p = get_tree().get_first_node_in_group("player")
		if p != null:
			Fx.burst(p.global_position + Vector2(0, -10), Boons.god_color("thoth"), 24, 140.0)
			Fx.float_text(p.global_position + Vector2(0, -26), Lang.t("Il tempo rallenta"), Boons.god_color("thoth"))


## Prima Parola: il moltiplicatore del primo colpo a questo nemico (sui boss una volta per fase:
## sopra e sotto metà vita). Lo usano i colpi del giocatore e, col Registro dei Morti, gli spiriti.
func first_word(e: Node) -> float:
	if not has("thoth_first") or e == null or not is_instance_valid(e):
		return 1.0
	var key := "fw"
	if e.is_boss or e.miniboss:
		key = "fw%d" % (1 if e.hp <= e.max_hp * 0.5 else 0)
	if e.has_meta(key):
		return 1.0
	e.set_meta(key, true)
	Fx.float_text(e.global_position + Vector2(0, -30), Lang.t("PRIMA PAROLA"), Boons.god_color("thoth"))
	if has("duo_thoth_iside"):
		var p = get_tree().get_first_node_in_group("player")
		if p != null:
			p.shield = maxf(p.shield, minf(p.shield + TRUE_NAME_SHIELD, 12.0))      # Nome Vero
	return 1.0 + val("thoth_first") / 100.0


## Un colpo del giocatore sta per andare a segno (armi e Occhio): Prima Parola, Geroglifo,
## Fame dei Defunti. `fx` = gli effetti possono scattare (le frecce: una volta ogni 0,5 s per nemico).
## Restituisce il moltiplicatore dei danni.
func player_hit(e: Node, fx: bool = true) -> float:
	var m := first_word(e)
	if e.has_meta("art_mark") and Time.get_ticks_msec() < int(e.get_meta("art_mark")):
		m *= 1.0 + art_val("horus") / 100.0          # marchio del Falco (dono dell'Arte di Horus)
	if fx and not training:
		var now := Time.get_ticks_msec()
		streak = (streak + 1) if now - streak_msec < STREAK_GAP else 1
		streak_msec = now
		streak_best = maxi(streak_best, streak)
	if has("thoth_glyph"):
		glyph_hits += 1
		if glyph_hits >= GLYPH_EVERY:
			glyph_hits = 0
			_glyph.call_deferred()
	if fx and has("nefti_heavy"):
		nefti_heal(1.0)                       # Fame dei Defunti
	if word_ready and has("sf_word") and e != null and is_instance_valid(e):
		word_ready = false                    # Peso della Parola (Sfinge): il primo colpo dell'ondata
		m *= 1.0 + val("sf_word") / 100.0
		Fx.float_text(e.global_position + Vector2(0, -30), Lang.t("PESO DELLA PAROLA"), Boons.color_of("sf_word"))
	return m * Incisions.hit_mult(e)


## Dopo il colpo (il nemico ha già preso i danni): Il Cielo Cade spinge, il Giudizio di Thoth finisce.
func after_player_hit(e: Node, dir: Vector2, fx: bool = true) -> void:
	if e != null and is_instance_valid(e):
		Incisions.after_hit(e, dir, fx)
	if e == null or not is_instance_valid(e) or e.dead:
		return
	if has("anubi_jackal") and not (e.is_boss or e.miniboss) and e.hp < e.max_hp * val("anubi_jackal") / 100.0 * (0.5 if e.elite else 1.0):
		Fx.float_text(e.global_position + Vector2(0, -24), Lang.t("SENTENZA"), Boons.god_color("anubi"))
		e.die()                    # Sentenza dello Sciacallo (blocco 28)
		return
	if has("thoth_judgment") and not (e.is_boss or e.miniboss or e.elite) and e.hp < e.max_hp * JUDGMENT:
		Fx.float_text(e.global_position + Vector2(0, -24), Lang.t("GIUDIZIO"), Boons.god_color("thoth"))
		e.die()
		return
	if fx and has("shu_heavy") and dir != Vector2.ZERO:
		e.shu_push(dir.normalized(), 260.0)   # Il Cielo Cade: ogni colpo spinge
	if has("sf_gaze") and heavy_strike:
		e.slow_t = maxf(e.slow_t, 2.0)        # Sguardo di Pietra (Sfinge)


## Geroglifo Scritto: colpisce i tre nemici più vicini al giocatore.
func _glyph() -> void:
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	var list: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.dead and e.get("innocent") != true:
			list.append(e)
	list.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
	var dmg := val("thoth_glyph") * all_damage_mult()
	for e in list.slice(0, 3):
		Fx.burst(e.global_position + Vector2(0, -14), Boons.god_color("thoth"), 12, 80.0)
		e.take_hit(dmg, (e.global_position - p.global_position).normalized(), 40.0)


## Lezione dello Scriba: un dono a caso sale di un livello, una volta per regione. Restituisce
## l'id del dono salito ("" se niente).
func scribe_lesson() -> String:
	if not has("thoth_lesson") or lesson_regions.has(region):
		return ""
	var pool: Array = []
	for id in boons:
		var b: Dictionary = Boons.ALL[id]
		if id == "thoth_lesson" or Boons.is_heavy(id) or not b.has("values") or (b["values"] as Array).size() < 2:
			continue
		if b["god"] in ["anubi", "duo", "set"] or level(id) >= Boons.MAX_LEVEL:
			continue
		pool.append(id)
	if pool.is_empty():
		return ""
	lesson_regions.append(region)
	var pick: String = pool[randi() % pool.size()]
	boons[pick] = level(pick) + 1
	return pick


## Shu, Signore delle Tempeste: la raffica è attiva (la aggiorna player.gd ogni fotogramma).
var shu_gust := false


func enemy_speed_mult() -> float:
	return (1.2 if cursed("fast_enemies") else 1.0) * (trial_speed if trial else 1.0)


## Moltiplicatore dei tesori di Ka (porte "Tesoro di Ka").
func treasure_mult() -> float:
	return ka_mult() * (1.0 + Chapters.value("c99") / 100.0)


## Quanto cura l'Acqua del Nilo, in frazione della vita massima.
## La cura del Traghettatore (blocco 13): il 60% della stanza di cura, così quella resta una scelta.
const FERRY_HEAL_SHARE := 0.6

func ferry_heal() -> float:
	return nile_heal() * FERRY_HEAL_SHARE


func nile_heal() -> float:
	var h := Chapters.value("c154") / 100.0 if chap("c154") else 0.3
	if Weights.rank("avarizia") > 0:
		h *= 0.5
	return h


func ka_mult() -> float:
	var m := 1.5 if has("set_greed") else 1.0
	if region >= 4:
		m *= HALL_KA
	elif region >= 3:
		m *= APEP_KA
	elif region >= 2:
		m *= SOKAR_KA
	if has("anubi_scale"):
		m *= 0.85                # Bilancia Giusta: il prezzo è nel Ka, non nella difesa
	return m


## Custode della Necropoli: il terzo colpo della combo pesa di più, i primi due di meno.
func combo_mult(index: int) -> float:
	if not has("anubi_guardian"):
		return 1.0
	if index == 3:
		return 1.0                 # l'attacco in scatto non è un colpo della combo
	return 1.0 + val("anubi_guardian") / 100.0 if index == 2 else 0.9


# --- Bastet, Sobek, Iside ---------------------------------------------------------

## Moltiplicatore del colpo: 1 se normale, 2 (o 3) se critico.
func roll_crit(chance: float) -> float:
	if has("bastet_heavy"):
		chance = maxf(chance, 0.1)
	if chance > 0.0 and randf() < chance:
		last_crit_frame = Engine.get_physics_frames()
		return 3.0 if has("bastet_heavy") else 2.0
	return 1.0


func khopesh_crit_chance() -> float:
	return val("bastet_claws") / 100.0 + Incisions.crit_bonus()


func eye_crit_chance() -> float:
	return val("bastet_eyes") / 100.0


## Nodo di Iside (l'amuleto tyet): protegge quando sei sotto un terzo della vita.
func low_hp_guard() -> float:
	if has("iside_knot") and hp < max_hp / 3.0:
		return 1.0 - val("iside_knot") / 100.0
	return 1.0


# --- Nefti: le cure che vengono dai nemici che cadono ----------------------------------

## Tetto delle cure di Nefti in una stanza: 12, e 3 in più per ogni livello oltre il primo del suo
## dono più alto (12 / 15 / 18).
func nefti_cap() -> float:
	var lvl := 0
	for id in boons:
		if id.begins_with("nefti_"):
			lvl = maxi(lvl, level(id))
	if has("nefti_heavy"):
		return 20.0                       # Fame dei Defunti: il tetto sale a 20
	return 12.0 + 3.0 * maxi(0, lvl - 1)


## Una cura di Nefti: entro il tetto della stanza; quello che va oltre la vita piena diventa scudo
## con la Signora della Casa.
func nefti_heal(amount: float) -> void:
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead or amount <= 0.0:
		return
	var left := nefti_cap() - nefti_room_heal
	if left <= 0.0:
		return
	amount = minf(amount, left)
	nefti_room_heal += amount
	var missing: float = p.max_hp - p.hp
	var excess: float = amount * heal_mult() - missing
	p.heal(amount)
	if excess > 0.0 and has("nefti_house"):
		p.shield = maxf(p.shield, minf(p.shield + excess, val("nefti_house")))
	Fx.burst(p.global_position + Vector2(0, -12), Boons.god_color("nefti"), 8, 50.0)


## Un nemico è caduto (enemy.gd, die): il Lutto, il Banchetto, l'Ala del Nibbio.
func nefti_on_kill(e: Node) -> void:
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	var marked: bool = e.mourn_t > 0.0
	if marked and (has("nefti_veil") or has("arco_nefti") or has("flagello_nefti")):
		var h := maxf(maxf(val("nefti_veil"), val("arco_nefti")), val("flagello_nefti"))   # Velo, Freccia o Pastorale del Lutto
		if has("duo_nefti_iside") and p.hp < p.max_hp / 3.0:
			h *= 2.0                          # Le Due Sorelle
		nefti_heal(h)
	if e.elite and has("nefti_feast"):
		nefti_heal(val("nefti_feast"))
	if has("sf_breath") and (e.is_boss or e.miniboss or e.has_meta("sphinx_guard")):
		p.heal(val("sf_breath"))              # Respiro dell'Orizzonte (Sfinge)
	if marked and has("nefti_kite"):
		p.refill_dash()


## Un colpo d'attacco a segno (player.gd): la Veglia Funebre conta i colpi sotto un terzo della vita.
func nefti_on_hit() -> void:
	if has("sf_hand"):
		var pl = get_tree().get_first_node_in_group("player")      # Mano Sicura (Sfinge): l'Occhio torna prima
		if pl != null and pl.eye_cd > 0.0:
			pl.eye_cd = maxf(0.0, pl.eye_cd - val("sf_hand"))
	if not has("nefti_vigil"):
		return
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.hp >= p.max_hp / 3.0:
		return
	nefti_hits += 1
	if nefti_hits >= 4:
		nefti_hits = 0
		nefti_heal(val("nefti_vigil"))


func heal_mult() -> float:
	var m := 1.0 + val("iside_tears") / 100.0
	if cursed("thirst"):
		m *= 0.6
	return m


func knock_mult() -> float:
	return 2.0 if has("sobek_heavy") else 1.0

