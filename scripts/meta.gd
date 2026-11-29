extends Node
## Progressi che restano tra una run e l'altra, salvati su disco.
## Per ora: cosa hai sbloccato sconfiggendo i boss.
## Il file è in user://duat_save.cfg (su Windows: %APPDATA%\Godot\app_userdata\Duat).

const PATH := "user://duat_save.cfg"

var sekhem_unlocked := false          ## si sblocca la prima volta che sconfiggi Ammit
var ammit_wins := 0				  ## vittorie sul boss della Prima Ora (oggi Am-heh; il nome resta per i salvataggi)
var ka_bank := 0                      ## Ka custodito tra una run e l'altra (servirà nella Sala del Giudizio)
var runs := 0
var audio := {}                       ## volumi delle categorie di suoni (0..1), vedi sfx.gd
var chapter_levels := {}             ## livello di ogni capitolo comprato del Libro dei Morti
var tears := 0                        ## Lacrime di Iside: la moneta rara dei boss
var extra_slots := 0                  ## posti in più nel Libro dei Morti
var weapon := "khopesh"               ## arma scelta nel Cortile di Neith
var weapons_unlocked: Array = []      ## armi sbloccate oltre al khopesh
var weapon_aspect := {}               ## arma -> aspetto scelto
var aspect_levels := {}               ## "arma:aspetto" -> livello (il primo aspetto di ogni arma è libero)
var first_kills := {}                 ## "boss|arma|peso" già premiati con le Lacrime di Iside
var intros_seen: Array = []           ## boss già presentati (la seconda volta la presentazione è corta)
var serpent_wins := 0                 ## volte che hai battuto il Serpente della Porta
var sokar_seen := false               ## sei arrivato almeno una volta nella terra di Sokar
var aker_wins := 0                    ## volte che hai battuto Aker (boss di Sokar)
var apep_seen := false                ## sei arrivato almeno una volta al Banco di Apopi
var devourer_wins := 0                 ## volte che hai vinto Ammit, la Divoratrice (il finale, quarta regione)
var tribunal_wins := 0                 ## volte che hai sciolto il Tribunale dei Tre (guardiano della quarta regione)
var hall_seen := false                 ## sei arrivato almeno una volta alla Sala delle Due Verità
var apep_wins := 0                    ## volte che hai respinto Apopi (boss della terza regione)
var shezmu_wins := 0                  ## volte che hai battuto Shezmu (guardiano della terza regione)
var serket_wins := 0                  ## volte che hai battuto Serket (guardiana di Sokar)
var shu_met := false                  ## Shu si è già mostrato (la prima volta in Sokar, poi ovunque)
var nefti_met := false                ## Nefti si è già mostrata (la prima volta in Sokar, poi anche in Wernes)
var early_streak := 0                 ## morti di fila entro la stanza 4 (Anubi offre la Piuma di Ma'at)
var serpent_streak := 0               ## sconfitte di fila contro il Serpente (Anubi offre la Piuma di Ma'at)
var neith_seen: Array = []            ## battute di Neith già ascoltate
var chapters_equipped: Array = []     ## capitoli attivi (limitati da Chapters.slots())
var dialogue_seen: Array = []         ## battute di Anubi già ascoltate
var last_end := ""                    ## com'è finita l'ultima discesa: "room", "ammit", "win"
var last_room := 0
var last_region := 1                  ## la regione dell'ultima discesa (con last_room dà il piano: Run.depth)
var last_killer := ""                 ## chi ti ha ucciso l'ultima volta: "mummy", "scarab", "priest", "ammit", "trappola"
var last_god := ""                    ## il dio da cui hai preso più doni nell'ultima discesa
var last_pacts := 0                   ## quanti patti di Set hai stretto nell'ultima discesa
var weights := {}                     ## Peso del Cuore: livello di ogni peso (vedi weights.gd)
var best_weight := -1                 ## il Peso più alto con cui hai battuto Ammit
var options := {"shake": true, "hitstop": true, "autoaim": true, "lang": "auto"}   ## opzioni di gioco ("lang": auto, it o en)
var tutorial_done := false            ## addestramento della prima stanza già fatto
var feather := false                  ## Piuma di Ma'at (modalità aiuto) attiva
var feather_deaths := 0               ## morti da quando la Piuma è attiva
var lapis := 0                        ## lapislazzuli: la moneta dei restauri della Sala (restorations.gd)
var restorations: Array = []          ## restauri della Sala già fatti
var killers := {}                     ## chi ti ha fermato e quante volte (registro dello scriba)
var god_picks := {}                   ## doni presi da ogni dio, in tutte le discese
var total_kills := 0
var best_room := 0                    ## il piano più profondo raggiunto (Run.depth: Sokar stanza 4 = 14)
var best_time := -1                   ## la vittoria più rapida su Am-heh, in secondi
var casa := false                     ## la Casa della Vita è aperta (30 lapislazzuli, vedi casa.gd)
var amulets: Array = []               ## amuleti forgiati (amulets.gd)
var amulet_recipes: Array = []        ## amuleti che si possono forgiare (premi delle sfide)
var amulet := ""                      ## l'amuleto al collo
var amulet2 := ""                     ## il secondo, con la Collana a due amuleti (favors.gd)
var favors: Array = []                ## le grazie degli dèi comprate con i lapislazzuli (favors.gd)
var amulet_rooms := {}                ## amuleto -> stanze portate al collo (i livelli)
var weapon_rooms := {}                ## arma -> stanze ripulite impugnandola (le evoluzioni, blocco 23)
var weapon_evo := {}                  ## arma -> evoluzione comprata (0-3, vedi Weapons.evo)
var serdab_missed := 0                 ## serdab comparsi e lasciati murati (Anubi ne parla una volta)
var serdab_opened := 0                 ## serdab aperti
var anubi_last: Array = []             ## i doni che Anubi ha offerto a inizio dell'ultima discesa (blocco 28 C)
var alloys_found: Array = []           ## leghe di Ptah scoperte (incisions.gd), nel Registro della bottega
var alloys_done := false               ## registro completo: premio già dato
var challenges := {}                  ## sfida -> 1 compiuta, 2 premio riscosso (challenges.gd)
var stats := {}                       ## contatori delle sfide
var doors_used: Array = []            ## porte della Sala già attraversate (le frecce a terra spariscono): cancello, cortile, casa, sfinge
var tales_read: Array = []            ## «Racconti dell'acqua» già letti alla vasca (tales.gd)
var sphinx := {}                      ## la prova della Sfinge (sphinx.gd): porta aperta, classifica, premi della settimana


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		sekhem_unlocked = cfg.get_value("sblocchi", "sekhem", false)
		ammit_wins = cfg.get_value("boss", "ammit", 0)
		ka_bank = cfg.get_value("progressi", "ka", 0)
		runs = cfg.get_value("progressi", "run", 0)
		audio = cfg.get_value("impostazioni", "audio", {})
		chapter_levels = cfg.get_value("libro", "livelli", {})
		for id in cfg.get_value("libro", "comprati", []):       # salvataggi vecchi: livello 1
			if not chapter_levels.has(id):
				chapter_levels[id] = 1
		tears = cfg.get_value("libro", "lacrime", 0)
		extra_slots = cfg.get_value("libro", "posti", 0)
		weapon = cfg.get_value("armi", "scelta", "khopesh")
		weapons_unlocked = cfg.get_value("armi", "sbloccate", [])
		weapon_aspect = cfg.get_value("armi", "aspetto", {})
		aspect_levels = cfg.get_value("armi", "livelli", {})
		first_kills = cfg.get_value("armi", "prime_vittorie", {})
		serpent_wins = cfg.get_value("boss", "serpente", 0)
		serpent_streak = cfg.get_value("boss", "serpente_di_fila", 0)
		early_streak = cfg.get_value("piuma", "morti_presto_di_fila", 0)
		nefti_met = cfg.get_value("storia", "nefti", false)
		shu_met = cfg.get_value("storia", "shu", false)
		serket_wins = cfg.get_value("boss", "serket", 0)
		aker_wins = cfg.get_value("boss", "aker", 0)
		sokar_seen = cfg.get_value("storia", "sokar", false)
		apep_seen = cfg.get_value("storia", "apep", false)
		apep_wins = cfg.get_value("boss", "apep", 0)
		devourer_wins = cfg.get_value("boss", "ammit_finale", 0)
		tribunal_wins = cfg.get_value("boss", "tribunale", 0)
		hall_seen = cfg.get_value("storia", "sala", false)
		shezmu_wins = cfg.get_value("boss", "shezmu", 0)
		intros_seen = cfg.get_value("boss", "presentati", [])
		neith_seen = cfg.get_value("storia", "neith", [])
		chapters_equipped = cfg.get_value("libro", "attivi", [])
		dialogue_seen = cfg.get_value("storia", "battute", [])
		last_end = cfg.get_value("storia", "ultima_fine", "")
		last_room = cfg.get_value("storia", "ultima_stanza", 0)
		last_region = cfg.get_value("storia", "ultima_regione", 1)
		last_killer = cfg.get_value("storia", "ucciso_da", "")
		last_god = cfg.get_value("storia", "dio_preferito", "")
		last_pacts = cfg.get_value("storia", "patti", 0)
		weights = cfg.get_value("bilancia", "pesi", {})
		best_weight = cfg.get_value("bilancia", "record", -1)
		var saved_opts: Dictionary = cfg.get_value("impostazioni", "opzioni", {})
		for k in saved_opts:
			options[k] = saved_opts[k]
		tutorial_done = cfg.get_value("storia", "addestramento", runs > 0)
		feather = cfg.get_value("piuma", "attiva", false)
		feather_deaths = cfg.get_value("piuma", "morti", 0)
		lapis = cfg.get_value("sala", "lapislazzuli", 0)
		restorations = cfg.get_value("sala", "restauri", [])
		killers = cfg.get_value("registro", "uccisori", {})
		god_picks = cfg.get_value("registro", "doni", {})
		total_kills = cfg.get_value("registro", "nemici", 0)
		best_room = cfg.get_value("registro", "stanza", 0)
		best_time = cfg.get_value("registro", "tempo", -1)
		casa = cfg.get_value("casa", "aperta", false)
		amulets = cfg.get_value("casa", "amuleti", [])
		amulet_recipes = cfg.get_value("casa", "ricette", [])
		amulet = cfg.get_value("casa", "al_collo", "")
		amulet2 = cfg.get_value("casa", "al_collo2", "")
		favors = cfg.get_value("grazie", "prese", [])
		amulet_rooms = cfg.get_value("casa", "stanze", {})
		weapon_rooms = cfg.get_value("armi", "stanze", {})
		weapon_evo = cfg.get_value("armi", "evoluzioni", {})
		alloys_found = cfg.get_value("armi", "leghe", [])
		anubi_last = cfg.get_value("progressi", "anubi_last", [])
		serdab_missed = cfg.get_value("progressi", "serdab_missed", 0)
		serdab_opened = cfg.get_value("progressi", "serdab_opened", 0)
		alloys_done = cfg.get_value("armi", "leghe_complete", false)
		challenges = cfg.get_value("casa", "sfide", {})
		stats = cfg.get_value("casa", "contatori", {})
		sphinx = cfg.get_value("sfinge", "dati", {})
		doors_used = cfg.get_value("sala", "porte", [])
		tales_read = cfg.get_value("sala", "racconti", [])
		if not cfg.has_section_key("sala", "porte"):
			# salvataggi di prima delle frecce: le porte già usate di sicuro
			if runs > 0:
				doors_used.append("cancello")
			if weapons_unlocked.has("lancia"):
				doors_used.append("cortile")
		# le sfide contano solo da quando la Casa è aperta: i salvataggi di prima ne avevano già
		# compiute alcune a Casa murata, si ripulisce
		if not casa and not challenges.is_empty():
			challenges = {}
			stats = {"rinascite": stats.get("rinascite", 0)}
	Lang.apply(String(options.get("lang", "auto")))
	Fx.apply_text_scale()
	Sphinx.touch_clock()                  # l'ultima data vista: protegge i premi settimanali della Sfinge                 # la grandezza del testo scelta nelle Opzioni


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sblocchi", "sekhem", sekhem_unlocked)
	cfg.set_value("boss", "ammit", ammit_wins)
	cfg.set_value("progressi", "ka", ka_bank)
	cfg.set_value("progressi", "run", runs)
	cfg.set_value("impostazioni", "audio", audio)
	cfg.set_value("libro", "livelli", chapter_levels)
	cfg.set_value("libro", "lacrime", tears)
	cfg.set_value("libro", "posti", extra_slots)
	cfg.set_value("armi", "scelta", weapon)
	cfg.set_value("armi", "sbloccate", weapons_unlocked)
	cfg.set_value("armi", "aspetto", weapon_aspect)
	cfg.set_value("armi", "livelli", aspect_levels)
	cfg.set_value("armi", "prime_vittorie", first_kills)
	cfg.set_value("boss", "serpente", serpent_wins)
	cfg.set_value("boss", "serpente_di_fila", serpent_streak)
	cfg.set_value("piuma", "morti_presto_di_fila", early_streak)
	cfg.set_value("storia", "nefti", nefti_met)
	cfg.set_value("storia", "shu", shu_met)
	cfg.set_value("boss", "serket", serket_wins)
	cfg.set_value("boss", "aker", aker_wins)
	cfg.set_value("storia", "sokar", sokar_seen)
	cfg.set_value("storia", "apep", apep_seen)
	cfg.set_value("boss", "apep", apep_wins)
	cfg.set_value("boss", "ammit_finale", devourer_wins)
	cfg.set_value("boss", "tribunale", tribunal_wins)
	cfg.set_value("storia", "sala", hall_seen)
	cfg.set_value("boss", "shezmu", shezmu_wins)
	cfg.set_value("boss", "presentati", intros_seen)
	cfg.set_value("storia", "neith", neith_seen)
	cfg.set_value("libro", "attivi", chapters_equipped)
	cfg.set_value("storia", "battute", dialogue_seen)
	cfg.set_value("storia", "ultima_fine", last_end)
	cfg.set_value("storia", "ultima_stanza", last_room)
	cfg.set_value("storia", "ultima_regione", last_region)
	cfg.set_value("storia", "ucciso_da", last_killer)
	cfg.set_value("storia", "dio_preferito", last_god)
	cfg.set_value("storia", "patti", last_pacts)
	cfg.set_value("bilancia", "pesi", weights)
	cfg.set_value("bilancia", "record", best_weight)
	cfg.set_value("impostazioni", "opzioni", options)
	cfg.set_value("storia", "addestramento", tutorial_done)
	cfg.set_value("piuma", "attiva", feather)
	cfg.set_value("piuma", "morti", feather_deaths)
	cfg.set_value("sala", "lapislazzuli", lapis)
	cfg.set_value("sala", "restauri", restorations)
	cfg.set_value("registro", "uccisori", killers)
	cfg.set_value("registro", "doni", god_picks)
	cfg.set_value("registro", "nemici", total_kills)
	cfg.set_value("registro", "stanza", best_room)
	cfg.set_value("registro", "tempo", best_time)
	cfg.set_value("casa", "aperta", casa)
	cfg.set_value("casa", "amuleti", amulets)
	cfg.set_value("casa", "ricette", amulet_recipes)
	cfg.set_value("casa", "al_collo", amulet)
	cfg.set_value("casa", "al_collo2", amulet2)
	cfg.set_value("grazie", "prese", favors)
	cfg.set_value("casa", "stanze", amulet_rooms)
	cfg.set_value("armi", "stanze", weapon_rooms)
	cfg.set_value("armi", "evoluzioni", weapon_evo)
	cfg.set_value("armi", "leghe", alloys_found)
	cfg.set_value("progressi", "anubi_last", anubi_last)
	cfg.set_value("progressi", "serdab_missed", serdab_missed)
	cfg.set_value("progressi", "serdab_opened", serdab_opened)
	cfg.set_value("armi", "leghe_complete", alloys_done)
	cfg.set_value("casa", "sfide", challenges)
	cfg.set_value("casa", "contatori", stats)
	cfg.set_value("sfinge", "dati", sphinx)
	cfg.set_value("sala", "porte", doors_used)
	cfg.set_value("sala", "racconti", tales_read)
	cfg.save(PATH)


## Una porta della Sala usata per la prima volta: la sua freccia a terra sparisce.
func use_door(id: String) -> void:
	if not doors_used.has(id):
		doors_used.append(id)
		save()


## Lacrime di Iside per un boss battuto: una sola volta per ogni arma, e di nuovo con il
## Peso del Cuore a 4 e a 8. Restituisce quante Lacrime sono arrivate (0 = già prese con quest'arma).
const TEAR_TIERS := [0, 4, 8]

## Blocco 26c: UN gradino a vittoria (il primo che manca e che il Peso attuale permette). Prima, vincendo
## la prima volta con il Peso già a 8, arrivavano tutti e tre i gradini insieme (+9 con Apopi).
func claim_boss(boss: String, per_tier: int) -> int:
	if feather:
		return 0                # con la Piuma di Ma'at niente Lacrime "prima volta con quest'arma" (resta da prendere dopo)
	var w := Weights.total()
	for tier in TEAR_TIERS:
		var key := "%s|%s|%d" % [boss, Run.weapon, tier]
		if first_kills.has(key):
			continue
		if w < tier:
			break
		first_kills[key] = true
		tears += per_tier
		save()
		return per_tier
	return 0


## Il Peso del Cuore che serve per le prossime Lacrime di questo boss con l'arma di ora (-1 = prese tutte).
func next_tear_tier(boss: String) -> int:
	for tier in TEAR_TIERS:
		if not first_kills.has("%s|%s|%d" % [boss, Run.weapon, tier]):
			return tier
	return -1
