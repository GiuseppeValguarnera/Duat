# Duat — "Kheper: Reborn in the Duat" · note per Claude (passaggio di consegne)

Roguelike stile Hades nell'antico Egitto, Godot 4.7.2, GDScript. Nome interno del progetto: **Duat**.
Repo: GiuseppeValguarnera/Duat · versione web di sviluppo: https://giuseppevalguarnera.github.io/Duat/
Proprietario: Skizzo (Giuseppe), alle prime armi con il game dev.

## Regole di lavoro (fisse, chieste dal proprietario)
- Rispondi **sempre in italiano**, come un **game developer senior**.
- **Prima di ogni modifica** (sua o tua) discutine e dai considerazioni da esperto; **dalle di nuovo dopo**.
- È un **brainstorming**: non essere sempre d'accordo. Dì SEMPRE cosa ti convince e cosa no, e proponi alternative. "Sei tu l'esperto, io sono alle prime armi."
- Solo asset **gratuiti**. Deve funzionare su **PC e telefono** (touch + pad + tastiera).
- Bot e screenshot solo se il proprietario li chiede (test grandi, se richiesti, **solo di notte**).
- Sicurezza: la chiave API di itch.io **non va mai** scritta nel codice o nel progetto.
- Dopo ogni modifica: controllo che il progetto si avvii senza errori → commit → push → deploy. Niente screenshot né bot,
  salvo richiesta esplicita del proprietario: le prove le fa lui giocando. Poi resoconto in italiano con considerazioni.

## Ambiente (container nuovo)
```bash
bash tools/dev/setup.sh                       # scarica Godot 4.7.2 + modelli Web (in tools/dev/.godot_bin, ignorato da git)
G=tools/dev/.godot_bin/Godot_v4.7.2-stable_linux.x86_64
bash tools/dev/check.sh                       # controllo d'avvio dopo ogni modifica: "OK" o gli errori di script
bash tools/deploy_web.sh $G                   # pubblica la versione web (ramo gh-pages)
```
- Commit con le righe di attribuzione richieste dalla sessione. Push su `main`.
- **Prove severe con screenshot**: `tools/dev/shot.sh NOME [L A] [scena] [mobile]` (script in `tools/dev/shots/`,
  `override.cfg` rende errori gli avvisi: shadowing, inferenza da Variant, ternari isolati, divisione intera…).
  Immagini in `/tmp/duat_shots`. Hub di default; `res://scenes/game.tscn` per una partita.
  Variabili utili: `DUAT_REGION2=1` (attiva Sokar), `DUAT_START_REGION=2`, `DUAT_AMULET=<id>` (amuleto al liv. 3),
  `DUAT_SERDAB=always`, `DUAT_NOTUT=1` (già messo), `DUAT_LANG=en`.
  Le coordinate del canvas sono in unità 640x360: ×2 per lo screenshot 1280x720.
- **Bot**: `printf "nome persona seed [VAR=val]\n" | tools/dev/bots.sh out.jsonl [processi]` → `/tmp/duat_bots/`.
  Persone: casual, abituale, veterano… (vedi `tools/playtest/bot.gd`).
  **Learners** (giocatori che imparano, salvataggi persistenti, acquisti nell'hub):
  `python3 tools/playtest/learners.py $G OUTDIR testers runs procs` → `OUTDIR/runs/*.jsonl`, `OUTDIR/quit`;
  analisi con `tools/playtest/analyze_learners.py`. Processi in background con `run_in_background`, non nohup.
- **Traduzioni**: `python3 i18n/extract.py` poi `--check` (elenca le stringhe senza inglese);
  `python3 tools/dev/fill_i18n.py it.txt en.txt` (una frase per riga, stesso ordine).
  I valori dei dizionari (es. KILLER_NAMES) non vengono estratti: aggiungerli a mano al CSV.
- Mai `git add -A` mentre girano le prove severe: `shot.sh` mette `autotest.gd`, `override.cfg` e la riga
  `AutoTest=` in `project.godot` (i primi due ora sono in .gitignore). Prima del commit: `grep -c AutoTest project.godot` deve dare 0.
- Non usare `pkill/pgrep -f` con un pattern che compare nel tuo stesso comando (uccide la shell): usa ps+awk.

## Trappole di GDScript già incontrate
- Le classi interne non possono chiamare funzioni statiche della classe esterna: dare un `class_name` (es. `Courtyard._leaf`, `Hazards.VenomPuddle`).
- Impostare `position` **prima** di `add_child` se `_ready` la controlla.
- Prima di cambiare scena: `get_viewport().set_input_as_handled()`.
- I nodi con z_index -1 finiscono sotto il pavimento: aggiungerli dopo il decoro.
- I poligoni sottili (foglie) falliscono la triangolazione: disegnarli con linee.
- Un Control figlio diretto di un CanvasLayer con solo `set_anchors_preset(FULL_RECT)` può restare 0×0: dargli
  `size` a mano (successo all'HUD nel blocco 18 e al dialogo della Sfinge, dove nessun tocco arrivava). Per "tocca per
  continuare" leggere tocco e clic in `_input` (con 150 ms di filtro: sul telefono arrivano tocco e clic finto insieme).
- Il carattere ▼ non c'è nel font (si vede un riquadro "25BC"): usare `UiStyle.ContinueMark` o triangoli disegnati.

## Stato del gioco (ottobre 2026)
**Regione 1 – Acque di Wernes** (coerenza: acqua, coccodrilli, Lago di Fuoco, Porta allagata).
Guardiano: **Serpente della Porta** (combatte in acqua: scia a V sott'acqua, stati seek_deep/rain, pozze di veleno che l'acqua profonda scioglie, -25% vita finché non lo batti la prima volta).
Boss: **Am-heh** sull'isola del Lago di Fuoco (prosciuga la vasca più vicina al giocatore con 1,5 s di avviso; babbuini che versano acqua; ira con doppio balzo e anello di fuoco).
Acqua profonda rallenta (×0,75). Colonne di papiro nell'acqua. Elite = patina e bordo d'oro, più grandi (niente aura gialla).
Coccodrillo: imboscata dall'acqua, riemerge spazientito dopo 6 s (2 s se è l'ultimo).

**Meta-progressione**
- Lapislazzuli: porta lapis 4-5, Serpente 4-5, Am-heh 10-12. Serdab: UN premio a caso (cuore, 2-3 lapis o 10-15 Ka).
- Restauri della Sala/Armeria: 6–18 lapis.
- **Casa della Vita** (porta est della Sala): costa **30 lapis**. Dentro: **Imhotep** (PNG, storia e consigli),
  banco dell'orafo (amuleti), muro di Thoth con 10 **sfide**; il secondo muro si apre dopo **7 sfide**.
  Le sfide contano solo dopo aver aperto la Casa.
- **8 amuleti**, solo bonus (niente maledizioni), uno alla volta, forgiati con i lapis, livelli a 0/20/50 stanze:
  iside, ankh, djed (statua esca), was, shen, hathor (sconto 10/25/40%), udjat, kheper. Vedi `scripts/amulets.gd`.
- **Pesi del Cuore**: due nuovi pesi danno 2 attacchi extra a Serpente e Am-heh.
- **Rinascita** (`scripts/rebirth.gd`): ba che sale, scarabeo che spinge il sole (saltabile dopo la prima volta), emersione nella Sala.
- **Piuma di Ma'at** (modalità aiuto, nelle Opzioni): ondate -25%, nemici -10% velocità, -10% danni +2% a morte fino al 30%;
  Ka al 40%, lapis/cuori/serdab/Lacrime a metà, niente Lacrime "prima volta con l'arma", Peso del Cuore spento.
  Anubi la **offre** una volta dopo 3 sconfitte di fila col Serpente (`piuma1`) e una dopo 3 morti di fila entro la stanza 4
  (`piuma3`, `Meta.early_streak`); popup in hub.gd `_offer_feather`.

**Regione 2 – Sokar** (aperta dal 1/11/2026: `const SOKAR_READY := true` in `scripts/run.gd`; ci si arriva solo dopo Am-heh).
Dopo Am-heh la partita continua (porta "regione"). Fatti: passaggio con titolo e barca-serpente, pavimento di sabbia,
sabbie mobili (×0,6), tempeste di sabbia, giare; nemici: sciacallo (branco: esca + fianchi), avvoltoio di Nekhbet
(ombra a terra, picchiata), guardiano di Sokar (scudo frontale, carica), ba dannato (esplode, fragile). Gli scorpioni appartengono a Sokar.
Guardiana: **Serket** (`scripts/serket.gd`) nel **tempio** (`Arenas.paint_temple`): sabbia, piano di pietra al centro dove NON
scava (`DAIS_RADII`), 6 cumuli da cui escono gli scorpioni, statue della dea. Mosse: ventaglio di coda (spicchio rosso: si schiva
uscendone, non di lato); sotto la sabbia con **solco visibile**, scorpioni dai cumuli (max 4 vivi, 2-3 a scavo), a volte colpo di
coda in linea dalla sabbia, riemerge con un balzo in linea (blocco 11: max 4 scorpioni vivi, tuffi ed evocazioni +15% più radi, `SUMMON_SLOW`). Sotto metà vita: aura di veleno, ventaglio doppio, nube
(`Hazards.VenomCloud`) dove riemerge. Vita 560 × curva delle regioni (≈1260 alla stanza 5 di Sokar, tarata per chi arriva con 12-13 doni), niente sconto al primo incontro. Premio: dono +2, 5-6 lapis,
`Meta.serket_wins`. Il guardiano dipende dalla regione (`_start_guardian`, premio, testo di morte); serie della Piuma e sfida
"Due mani" restano solo del Serpente. `guardian_down`: caduto il guardiano, i rinforzi annunciati non escono più.
Prova: `DUAT_REGION2=1 tools/dev/shot.sh serketshot 1280 720 res://scenes/game.tscn [mobile]`. Bot: `DUAT_SKIP=guardian
DUAT_REGION2=1 DUAT_START_REGION=2` (entrano con 9 doni). Prima prova, 8 partite: veterani 6/6 in 26-60 s, casual 0/2.

Boss: **Aker** (riscritto nel blocco 9; `scripts/aker.gd`, `scripts/aker_lion.gd`, disegno `scripts/aker_art.gd`; tutte le
costanti in cima ai file) alla **porta dell'orizzonte** (`Arenas.paint_horizon`: akhet, strada del sole ovest→est, rocce
negli angoli, NIENTE colonne). Mito: Ieri (ovest, sabbia) e Domani (est, fuoco). **Fase 1**, un corpo e due teste, vita
1500 (`HP`; barra unica che include i due leoni: `bar_extra`, totale 2500): ti **caccia** a 78 px/s (60% del giocatore) e ruota
lento (`TURN_RATE` 70°/s) per tenerti davanti a una testa (`fire_dir` = asse, fuoco +, sabbia −); fianchi ×1,35, teste ×0,8
(cono 35°). Mosse con avviso 0,45-0,65 s: **morso** (3 colpi da 11 che ti seguono), **carica** (340 px/s, 22, scia di sabbie
mobili, rimbalza sul muro e ricarica verso di te), **soffio doppio** (il corpo ruota di 80°: sabbia 8 e fuoco 16, spinta 220),
**balzo** (ombra, 24 nel raggio 46, anello d'urto 10), **ruggito → raggio dell'alba** (`Hazards.DawnRay` 1,8 s, 110°, 10 a
colpo ogni 0,6 s, cammina a metà velocità; ricarica 8 s; max 2 `FallingStone` che si sgretolano al 3° passaggio del raggio,
`ray_pass`). Dopo una mossa grande 1,2 s fermo (`PUNISH`); sotto metà vita le mosse si legano a due (`_chain_next`, pausa
0,5 s). A 0 trema 1,8 s (invulnerabile, `die()` sovrascritto) e si divide (`_split`, musica "elite", battute
«Io sono Ieri…» «Io sono Domani…»): **Ieri** (carica 430 px/s da 20 con scia, onda a cono 12 con spinta) e **Domani**
(balzo 20, raggio), 500 ciascuno, **insieme** (aspettano solo 0,35 s se l'altro ha appena iniziato un avviso; avviso mai sotto
0,45 s). **Tenaglia** (ogni 11 s, decide Ieri): si piazzano ai lati opposti di te e caricano insieme (scritta TENAGLIA).
Caduto uno, l'altro prende la sua mossa e si infuria (+25% velocità e danni, `fury`; battute proprie). Peso del Cuore
`ira_aker` (la rinascita a 8 s è stata tolta): leoni già a +10% alla divisione, furia del sopravvissuto +50%.
Vittoria: la telecamera sale (`Fx.look`) e il sole **tremola ma non sorge**. `Meta.aker_wins`, Lacrime come ogni boss,
10-12 lapis. Boss per regione: `_boss_kind()`; due boss insieme: `boss_group`, `_on_boss_split`, `_bosses_alive()`.
Bot: `bot_escape(pos)` su Aker e leoni. Test: `tools/dev/akersmoke.gd` (nel controllo d'avvio, `--fixed-fps 60`,
`DUAT_REGION2=1`): tutte le mosse, divisione, tenaglia, furia, vittoria. Prova: `DUAT_REGION2=1 tools/dev/shot.sh akershot
1280 720 res://scenes/game.tscn [mobile]`. Bot: `DUAT_SKIP=ammit DUAT_REGION2=1 DUAT_START_REGION=2` (13 doni).
**Blocco 11 – servitori e arena** (`scripts/aker_arena.gd`, class_name `AkerArena`, costanti in cima; `Arenas.horizon_*`):
metà ovest sabbia con 2 sabbie mobili fisse (`Hazards.Quicksand`, ora rallentano anche i nemici normali), metà est
terreno spaccato con 2 **crepe di fuoco** (`AkerArena.FireCrack`: ogni 6 s, avviso 1 s rosso, fiammata 0,4 s da 12,
`aker_crepa`); rocce degli angoli rimpicciolite e 4 **stele** (`AkerArena.Stele`, strato 1, gruppo `aker_stones`: fermano
raggio, colpi e frecce; si spezzano al 3° passaggio del raggio o a una carica di Ieri, gruppo `horizon_stele`).
**Servitori** (`AkerArena.Gates` evoca con `game._on_boss_summon`, cerchio d'avviso e bagliore della porta): Ombra di
Sabbia `aker_shade` (porta del tramonto, ovest: lenta 42, vita 24 con la curva, contatto 8, scia di sabbie mobili) e
Scintilla dell'Alba `aker_spark` (porta dell'alba, est: veloce 118, vita 8, a 18 px si accende 0,3 s ed esplode 10 nel
raggio 26, macchia di fuoco r15 per 4 s, al massimo 2 macchie insieme; abbattuta prima non esplode). Fase 1 ogni porta
ogni 10 s, max 2 vivi; fase 2 ogni 7 s, max 3, Ieri = ovest, Domani = est; caduto un leone la sua porta crolla.
`Enemy.no_reward` (niente Ka né cuori); caduto Aker i servitori annunciati non escono.
**Difficoltà NON ancora verificata** coi bot (obiettivo: 10-15% al primo tentativo con 12-13 doni, ~3 minuti).

Prime prove della Sokar più dura (bot, pochi): Serket 650 veterani 8/8 casual 0/4; Aker 1550 veterani 3/8 casual 0/4;
da Am-heh a Sokar (8 veterani con 13 doni): 4 battono Am-heh, poi 1 vince Sokar e 3 muoiono nelle stanze 6-7 (prima 15/18).
Bot: il campo `result` vale "win"/"cleared"/"death" (attenzione: non esiste "won").

**Blocco 1 (1/11/2026)**: guardiani con la musica del boss (siti di musica gratuita bloccati dal container: per un brano
nuovo serve che il proprietario lo alleghi); stanze con élite senza cambio di musica ("Frozen Desert" era calmo come la
Sala); colonne a `z_index` 1 e `_pillar_depth()` (chi passa dietro è coperto, avvoltoi z 3), ba dannato bloccato da muri e
colonne; coccodrillo immerso fuori dall'acqua esce a terra (`_inside_home`, `_relocate` lo rimette in acqua); mira
automatica sul telefono anche camminando (raggio 180, fermo 260); tasto d'azione del telefono con etichetta del contesto
(`_interact_label`); sul web "Esci" torna alla Sala (`Run.hold_descent`, la discesa riprende dal cancello) e l'opzione
"Esci dal gioco" non c'è; occhi dell'Ushabti senza doni doppi dell'Occhio (`eye.from_player`); Scettro Was: contatore
nell'HUD; Guida delle Anime 15; scarabei 90,25. Prove: `crocfloor`, `pillardepth`, `autoaimshot`, `shopbtn`, `blocco1shot`
(con `DUAT_WEBQUIT=1`). Bot: `music_odd` (stanze con nemici senza musica da battaglia), `spirit` (catene di Anubi),
`DUAT_ANUBI=Guida_delle_Anime`, `DUAT_GUIDE22=1` (valore vecchio, per confronto).
Guida delle Anime, 24 partite per versione (stessi semi): a 15 la catena chiude da sola il 10,6% delle stanze (10/94,
tutte con scarabei) e gli spiriti fanno il 43% delle uccisioni; a 22 l'11,0% e il 44%. Il danno conta poco: gli scarabei
(12 vita) muoiono comunque e la catena continua. Musica: 0 stanze con nemici senza musica da battaglia in 24 partite.

**Blocco 2 (1/11/2026)**:
- *Piuma di Ma'at*: ondate ×0,75, nemici normali −10% velocità, sconto danni 10% +2%/morte fino al 30%, Ka 40%,
  `Run.feather_half()` dimezza per difetto lapis (`Restorations.gain`), cuori, serdab, Lacrime delle sfide; `claim_boss`
  non dà Lacrime con la Piuma. Offerte di Anubi: `piuma1` (3 sconfitte col Serpente), `piuma3` (`Meta.early_streak`,
  3 morti di fila entro la stanza 4); tolta `piuma2`. Prova `feathershot`.
- *Opzioni*: `scripts/ui/options_menu.gd` (OptionsMenu), dalla pausa della partita, da Esc nella Sala (con voci extra),
  dalla pausa di Casa e Armeria. Volume musica / effetti (`Sfx` ha il cursore "effetti" per tutto tranne la musica),
  mira automatica (telefono e pad, mai col mouse), vibrazione (`Fx.vibrate`), grandezza del testo (`Fx.apply_text_scale`,
  `Fx.base_ui`), lingua, tutorial, Piuma, scossa, pausa d'impatto. Prova `optionsshot`.
- *Porte*: `_seal_doors()` mette 3 porte chiuse in ogni stanza di combattimento; `_add_door` apre quella del lato (o ne
  crea una) con `open_door()` (battenti animati, `open_k`); si entra solo con interagisci (`door.enter()`,
  `DOOR_REACH` 46, pulsante ENTRA sul telefono). Prova `doorpush`.
- *Tutorial*: pergamena a sinistra sotto la barra della vita, 72% di opacità, 5% dello schermo (9% sul telefono). `tutshot`.
- *Attacchi*: `_attack_input()` in player.gd: tocco = combo (con buffer), tenere premuto oltre 0,25 s carica 1 s
  (velocità ×0,5, cerchio sopra la testa), rilascio a pieno = attacco caricato, poi 2 s di ricarica. Khopesh: giro
  (58, ×3); lancia: `scripts/thrown_spear.gd` (×2,4 andata, ×1,2 ritorno, disarmato finché non torna). Attacco in scatto
  (`after_dash_t`, `swing_index` 3, direzione dello scatto senza levetta/mouse): khopesh 210°/50/×1,5, lancia affondo
  in corsa. Wepwawet e Balzo della Leonessa potenziano l'attacco in scatto. Bot: combo a colpetti (`atk_flip`), carica
  con `charge_hold`; risultati `charged`, `dash_atk`. Prova `chargeshot`.
- `shot.sh` pulisce con un trap anche se interrotto. Nelle prove dei bot dare nomi diversi a righe con stessa persona
  e seme (condividono cartella e log).

Dialoghi (Anubi, Imhotep, Neith): `UiStyle.next_talk_page` divide le battute lunghe in pagine a fine frase (≈3 righe sul
telefono), il riquadro cresce verso l'alto, e un triangolo che pulsa (`UiStyle.ContinueMark`) dice "tocca per continuare".
Prova: `tools/dev/shot.sh talkshot 1300 600 "" mobile`.

**Blocco 4 (1/11/2026) – Shu**, dio dell'aria (bianco perla e oro; `Meta.shu_met`: la prima volta in Sokar, poi ovunque;
presentazione in `Lore.GODS["shu"]`, ritratto `_shu` in god_portrait.gd). Meccanica: `Enemy.shu_push(dir, forza)` (boss,
guardiani ed élite ×0,2 e niente schianto); per 0,5 s il nemico "vola" (`shu_t`): se sbatte (muro, colonna, nemico) subisce lo
**schianto** `Run.shu_slam_damage()` (6, o 8/12/16 con il Soffio); spinto nella sabbia nera o in una buca ci cade dentro.
Un colpo normale azzera `shu_t`: la combo non spinge. Doni: Soffio (colpo finale), Colonna d'Aria (`scripts/shu_vortex.gd`
sull'attacco caricato), Vento del Nord (eye.gd), Ali del Cielo (scatto +20/30/40% e spinge di lato), Muro di Vento
(enemy_bolt.gd `_deflect`, `player.wind_wall_cd`), Separatore del Cielo (`shu_pushed_t`), Signore delle Tempeste
(`Run.shu_gust`, sempre attiva se c'è una `Hazards.Sandstorm`, gruppo "sandstorm"), raro Sopra la Terra (`Boons.is_rare`,
compare come i pesanti); doppi: Vento Ardente (Ra), Ali del Falco (Horus, l'Occhio torna).

**Blocco 5 (1/11/2026) – armi e Arco di Satet**. Sblocco: khopesh subito; lancia gratis da Neith alla prima visita
del Cortile (come prima, i salvataggi la tengono); **arco** dopo `Meta.serpent_wins >= 3` per **20 lapis**
(`Weapons.UNLOCK_COST`, `requirement_met`, `buy`): si compra al piedistallo (gemma che pulsa) o da **Neith nella Sala**
(`hub.gd` `_neith_here`, `_start_neith`, `_offer_bow`; disegno condiviso in `scripts/neith_art.gd`, `talk_who`).
Arco (`player.gd` `_bow_shot`, `_bow_aim`,
`_spawn_arrow`; frecce in `scripts/arrow.gd`, disegno in `scripts/arrow_art.gd`): freccia ogni 0,4 s da 8 di danno base
(`BOW_ARROW` 8/12 di un fendente, blocco 13; +20% oltre 120 px, `arrow.gd` `FAR_DIST`/`FAR_BONUS`), gittata 235 px, si ferma al primo nemico, muri e colonne la fermano (raggio sullo
strato 1); tiro carico ×3,5 una freccia, gittata 306, che trapassa tutto, carica 1 s, movimento ×0,65, ricarica **4 s** (eccezione alla regola delle armi); mentre tiri
×0,9 (`BOW_FIRE_SLOW`); ventaglio di 3 frecce corte (±18°, 120 px, 38%) alla fine dello scatto; mira: **quasi nessuna assistenza**
(blocco 11; blocco 12: ±6° `BOW_ASSIST` solo con la levetta del telefono e col pad): la freccia parte dove punti (mouse, levetta destra; sul telefono il tasto dell'arco è una levetta di mira,
`touch_controls.gd` `aim_touch`/`_set_aim`, `player.gd` `_touch_bow_input`: trascinare = frecce, dito fermo 0,25 s =
carica, rilascio a carica piena = tiro carico, tocco rapido = una freccia; `last_stick` tiene la direzione 0,2 s). Effetti dei doni al massimo una volta ogni 0,5 s per nemico (`arrow.gd` `FX_GAP`, meta
`arrow_fx`); lo scudo del guardiano di Sokar para le frecce (`blocks(dir)`, "PARATO"). Unico aspetto: Satet (+5/10/15%).
Doni `arco_*` (campo `weapon`): Ra fuoco (sostituisce `ra_burn`), Sekhmet tiro carico +30/45/60%, Thoth trapassa 1 (dietro
60/80/100%), Bastet critico del tiro carico 35/50/65%, Sobek rallenta 20/28/36% per 2 s (`Enemy.slow_t`, conta per
la Forza del Fiume), Iside scudo 5/7/9 a carica piena (non si somma), Horus **Ricochet del Falco** (`arco_ricochet`, `RICOCHET` in player.gd:
1 rimbalzo al 60% / 1 all'80% / 2 all'80%, sul più vicino non colpito entro ¼ dello schermo con visuale libera; con la
Freccia Sapiente parte quando la freccia si ferma; niente sul tiro carico), Anubi
(bilancia) 2 frecce a ventaglio −35% ciascuna, Nefti il tiro carico marchia col Lutto (cura 2/3/4), Shu il tiro carico
spinge (schianto 8/12/16). `Boons.NOT_FOR["arco"]`: niente doni della combo (Ruggito, Morso di Sobek, Custode, Soffio di
Shu) né Colpo Solare. Battute: ogni dio commenta l'arco la prima volta (`Lore.bow_line`, id `arco_<dio>`), Anubi
`arco1`, Neith `arco_preso` e `arco_amheh`. Lacrime della prima vittoria con l'arco: automatiche (`claim_boss`).
Prove: `DUAT_WEAPON=arco` (o `flagello`) forza l'arma; `tools/dev/weaponsmoke.gd` (nel controllo d'avvio, per arco e
flagello) colpisce con tutti i doni dell'arma, un nemico è élite.

**Regola comune dell'attacco caricato** (tutte le armi): carica 1 s, movimento ×0,65 (`CHARGE_SLOW`, prima ×0,5 per
khopesh e lancia), ricarica 2 s (`_charge_cd_max`) col cerchio sopra la testa.

**Blocco 6 (1/11/2026) – Flagello di Osiride** (id `flagello`, aspetto unico `osiride` +5/10/15%; disegno
`scripts/flail_art.gd`: flagello a strisce oro/blu con tre code di perline, pastorale col ricciolo). Sblocco: prima vittoria
su Am-heh **o** 15 discese, **35 lapis**, al piedistallo del Cortile (`Weapons.requirement_met/UNLOCK_COST`); Anubi lo
annuncia (`flagello0`). Frustate (`player.gd` `_flail_swing`, `_in_lash`, `FLAIL`): 80 px in linea (mezza larghezza 9)
×0,80, cd 0,32 (blocco 13); terza a ventaglio 55°/86 px ×1,4, cd 0,46; colpisce **tutti** i nemici sulla linea; danni ×0,5 addosso al
corpo che salgono fino a ×1 al 70% della portata (`FLAIL_BODY`). Dopo lo scatto (`FLAIL_DASH`): 118 px ×1,3, slancio 110,
spinta 300 nella direzione del colpo (i nemici vengono trascinati con te). Attacco caricato = **pastorale** (`_hook`,
`HOOK`): cono 28° (×1,4 sul telefono) fino a 150 px (blocco 13, la mira usa il raggio vero), ×1,6 danni; i nemici normali vengono lanciati verso di te (o 150 px
dove ti muovi) con `Enemy.shu_push(dir, forza, true)` → volano, si schiantano, cadono in sabbia nera e trappole;
élite/guardiani/boss: **voli tu** da loro (560 px/s, max 0,6 s, invulnerabile, `_hook_pulling`). Mentre carichi una linea
tratteggiata e un cerchio indicano il bersaglio: **oro** = lo tiri, **rosso** = voli tu (`_draw_hook`).
Doni `flagello_*`: Ra la 3ª frustata incendia (4/5/6), Sekhmet punta +25/35/45%, Thoth +15/22/30% di portata, Bastet
aggancio critico sicuro +20/35/50%, Sobek rallenta 15/22/30% (`Enemy.slow_t`, rinominato da `arrow_slow_t`), Iside scudo
6/9/12 all'aggancio, Horus l'aggancio ricarica l'Occhio, Anubi (bilancia) frustate +30% rapide e −20% di portata, Nefti
l'agganciato è marchiato (cura 2/3/4), Shu schianto del lanciato 12/18/24 (`Enemy.hook_slam`). Battute: ogni dio la prima
volta (`Lore.flail_line`, id `flagello_<dio>`), Anubi `flagello1`, Imhotep `imh_flagello`, Neith `flagello_preso`.

**Blocco 7 (1/11/2026) – grazie degli dèi e Mahaf**. `scripts/favors.gd` (`Meta.favors`, sezione "grazie"): acquisti coi
lapis che **non danno potenza**. Alla cassa dello scalpellino, sezione "Grazie degli dèi" sotto i restauri (tolta la
parola "Comodità"): **Voce degli Dèi** 15 (`voce`; pulsante nel menu dei doni, `_open_choice(..., reroll)`,
`Run.voices_left`, salvato nella discesa), seconda eco 30 (`voce2`, due volte), **Seconda Barca** 25 (`barca`;
`Oasis.Barque` sull'acqua dell'Oasi, `_open_swap` → `_swap_choices` → `_do_swap`: un dono di un dio normale, non pesante né
raro né di Anubi, scambiato con un altro dello stesso dio allo stesso livello; non si scambia un dono da cui dipende un
altro, `_needed_by_other`), **Sigillo di Thoth** 22 (`sigillo`; `Boons.duo_chance()` 0,45→0,7, raro al posto del pesante
e 35%→65%). Al banco dell'orafo: **Collana a due amuleti** 40 (`collana`; `Meta.amulet2`, `Run.amulet2`,
`Run.wears(id)`, `Run.amulet_lvl(id)`, `Amulets.val_of(id)`, `equip/unequip/worn`; due icone nell'HUD; l'altare
dell'Oasi riempie il secondo sigillo se è libero, altrimenti sostituisce il primo). Battute all'acquisto (`lines`,
`speaker`): Anubi (Voce, Barca), Thoth (Sigillo, `talk_who` "thoth" nella Sala), Imhotep (Collana).
**Mahaf nell'Oasi** non vende più: parla (`Oasis.MAHAF_LINES`, id `mahaf_oasi_N`) e, dopo, "Sali sulla barca di Mahaf"
(`_board_mahaf`: l'eroe sale, la barca scivola a nord, prima stanza di Sokar; niente più porta "desert"). In Sokar il
Traghettatore col negozio c'era già nelle stanze prima di Serket e di Aker (`_open_doors`, stessa regola di Wernes); le
porte di Sokar ora nominano Serket e Aker. Prova: `tools/dev/favorsmoke.gd` (nel controllo d'avvio).

**Blocco 8 (2/11/2026) – telefono: crash, prestazioni, schermate, aggiornamento**.
- *Memoria (crash su iPhone)*: `tools/dev/memsoak.gd` (Sala → Casa → Cortile → 10 stanze di Wernes + Am-heh → 10 di
  Sokar + Aker → Sala, 6 giri): memoria statica 76 MB piatta, oggetti +1 a giro, nodi orfani 0 prima di ogni cambio
  stanza (i ~100 "orfani" subito dopo `start_room` sono la stanza vecchia in `queue_free`). I bot (ogni stanza registra
  mem/obj/nodes/orphans/res in `rooms`) danno lo stesso: 72→75 MB in 16 stanze. **Nessuna perdita trovata nella logica.**
  Asset leggeri (8 MB, musiche in streaming, suoni in pool). **Ancora sospetto** (non misurabile qui): memoria della
  scheda grafica su iPhone (texture cotte di stanza e colonne, SubViewport) e la risoluzione di disegno: ora il
  `devicePixelRatio` è limitato a 2 in `web/shell.html` (prima ~2500×1200 sugli iPhone a 3×).
  *Registro*: `scripts/diag.gd` (`Diag.record` a ogni stanza, boss, guardiano, Sala, Casa, Cortile) scrive
  `localStorage.duat_diag_live`; `web/shell.html` segna `duat_alive` (visibile/aperta), errori JS e `webglcontextlost`;
  se all'avvio la pagina risultava ancora aperta → `duat_diag_last` → Opzioni "Ultimo problema" (si cancella premendo).
- *Prestazioni* (xvfb + opengl3, `tools/dev/perfprobe.gd`, `tools/dev/perfsplit.gd` che nasconde un gruppo di nodi alla
  volta): chiamate di disegno Sokar stanza 8 721 → 422, Wernes 638 → 472 (con più nemici). Le colonne costavano ~117
  chiamate: ora `Pillars.bake()` le disegna una volta in una texture (anche dopo un crollo); le porte ~44 l'una: ora
  rettangoli e `draw_primitive` (≈3 l'una) e si ridisegnano solo da aperte. `Fx.burst`: tetto di 28 esplosioni, niente
  fuori schermo, 60% delle particelle sul telefono. Logica (senza grafica): ~4 ms + fisica ~5 ms nella stanza piena.
  Restano care: i nemici disegnati a mano (20-40 chiamate l'uno: cerchi e poligoni), Am-heh e i suoi babbuini.
- *Schermate a carte* (`_open_choice`, `scripts/ui/choice_card.gd`): frase del dio a pagine con il triangolo, le carte
  dopo l'ultima pagina (`choice_advance`, anche per il bot); carte adattate a larghezza e altezza (testo fino a 7, titolo
  fino a 10, poi la parte centrale scorre con ▲ ▼); sul telefono primo tocco = selezione, secondo o "Scegli" = conferma;
  pad/tastiera: sinistra/destra selezione, azione conferma, su/giù scorrono (`ChoiceCard.Keys` → `_choice_input`).
  Dietro la finestra niente banner né HUD. Prova `tools/dev/choicesmoke.gd`.
- *Trascinamento col dito*: autoload `DragScroll` (`scripts/ui/drag_scroll.gd`) per tutti gli ScrollContainer: soglia
  7 px, il rilascio dopo un trascinamento non preme il pulsante.
- *Aggiorna gioco*: la causa era il service worker della PWA di Godot (cache-first di index.js/wasm/pck). Ora
  `tools/deploy_web.sh` mette la versione nei nomi dei file (`index-<build>.wasm/.pck/.js`), toglie il service worker
  dalla configurazione e pubblica `web/service_worker_reset.js` al posto del vecchio (svuota le cache, si cancella,
  ricarica). La pagina all'avvio cancella service worker e cache rimasti.
- Neith nella Sala tra la porta del Cortile e Anubi (`spots["neith"]` x 148, y 236, rivolta al centro). Descrizioni dei
  doni nuovi accorciate. Bot: `DUAT_SKIP=sokar` (12 doni e +10 vita, discesa intera di Sokar), arco e flagello a distanza,
  nell'Oasi salgono sulla barca di Mahaf.
- *Test armi × regioni* (bot, 64 + 32 partite, nessun valore cambiato): vedi "Dati dei test".

**Blocco 9 (2/11/2026) – Aker, arco, mira assistita, Anubi**. Aker: vedi sopra (Regione 2). Arco: vedi blocco 5.
*Mira assistita* (rivista nel blocco 10, vedi sotto): arco e Occhio `_assisted` (cono `ASSIST_BOW` 12°, entro il 70%
dello schermo, visibile, senza muri/colonne in mezzo, mai dietro, bersaglio appiccicoso); mischia `_melee_aim`.
*Anubi*: profondità `Run.depth(regione, stanza)` = (regione−1)×10 + stanza, usata nelle battute, nel record della Sala
("Il piano più profondo", `Meta.best_room` ora è la profondità, `Meta.last_region`) e nel riepilogo ("piano %d").
Battute di morte in tabella: `dialogue.gd` `death_table()` per regione e fascia (Sokar 1-3, 4-6, 7-9, guardiano, boss,
consiglio del boss, pericoli `HAZARD_KILLERS` fiume/buca/falco, vittoria), almeno 3 varianti; `death_line(reg, rm,
killer, boss)`. Per una regione nuova basta aggiungere righe alla tabella.

**Blocco 10 (2/11/2026) – danni in Sokar, mira, arco, Occhio, Thoth, pesanti di Nefti e Shu**.
- *Registro dei danni* (player.gd `log_damage`, `top_damage`, `LOG_WINDOW` 10 s su `log_clock`): ogni danno con la sua
  fonte (`Run.last_hit`, veleno con `poison_key`: `scorpion_veleno`, `serket_aura`, `serket_nube`, `serpent_veleno`);
  alla morte le prime tre fonti (`game.gd` `_damage_sources`, nomi da `KILLER_NAMES`). Anello di fuoco di Am-heh ora
  `amheh_anello`. *Danno da terreno* (`TERRAIN_KINDS`: fiume, fuoco di Am-heh, olio; e i tick del veleno):
  `terrain_signal` → bordi colorati e icona al posto dell'ankh (hud_bars.gd `_terrain_edges`, `_terrain_icon`), suono
  "hurt" basso; niente scossa né pausa d'impatto. Fiume: bordo chiaro che pulsa (`RIM`), contro corrente il
  trascinamento cala fino al 60% (`RIVER_AGAINST`), all'arrivo di uno scatto niente tick immediato. Valori di danno
  invariati: fiume 2 ogni 0,5 s (×1,25 = 5/s). Veleno (blocco 11): 2 ogni 0,9 s (`POISON_TICK`), 3 s a puntura, massimo
  5 s (`POISON_MAX`), un tempo per fonte (`poisons`), niente veleno se lo scudo ha preso tutto il colpo (`absorbed_frame`).
  Scorpione: puntura ±45° (`STING_CONE`), 10 px sempre (`STING_CLOSE`), cono rosso d'avviso, velocità 72.
- *Mira della mischia* (`_melee_aim`, `_melee_pick`, `_attack_base`; rivista nel blocco 11): SEMPRE il nemico più vicino
  a 360° entro portata ×1,5 (`MELEE_ASSIST_REACH`), a pari distanza (±15%) quello verso cui guardi; visuale libera;
  bersaglio stabile; nessuno a portata → dove ti muovi/guardi. L'arco escluso; l'Occhio a 12° solo al lancio. Vale per fendenti, frustate, attacco caricato e
  pastorale (`_hook_target`). Col mouse spenta; opzione "Mira assistita" attiva di base.
- *Origine dei colpi* (`Boons.ORIGINS`, `Boons.acts_on(id, origine)`, `Run.hit_has`): origini khopesh, lancia, flagello,
  occhio, freccia; i doni con `weapon` valgono per la loro arma; le frecce (`arrow.gd`, `O := "freccia"`) ricevono solo i
  doni dell'arco e quelli generali. Occhio Moltiplicato `horus_multi` e Occhio Penetrante `horus_pierce` sono di Horus;
  tolti Calcolo di Thoth e Parola dello Scriba; doppi `duo_ra_horus`, `duo_horus_bastet`. Id vecchi: `Run.BOON_ALIASES`
  e `Run.clean_boons` (gli sconosciuti cadono senza errori).
- *Thoth* (turchese): Prima Parola `thoth_first` 40/60/80% (`Run.first_word`, meta `fw`, boss `fw0`/`fw1` per fase),
  Clessidra `thoth_hourglass` 1,2/1,6/2 s di -60% (`Run.on_player_hurt`, `hourglass_t`; anche se lo scudo para),
  Geroglifo Scritto `thoth_glyph` ogni 8 colpi 12/18/24 ai tre più vicini, Lezione dello Scriba `thoth_lesson`
  (`Run.scribe_lesson`, `lesson_regions` salvato nella discesa; stanza 1 di una regione ≥2 e dopo Am-heh/Aker), raro
  Giudizio `thoth_judgment` (<12%), pesante Tempo Rubato `thoth_stolen` (-20% nemici e proiettili, -20% danni). Doppi
  Registro dei Morti `duo_thoth_anubi` (`REQUIRES_ALL`) e Nome Vero `duo_thoth_iside` (scudo 4 fino a 12).
  `Run.thoth_time()` rallenta `enemy_bolt.gd` e la sfera di Khepri; in enemy.gd tutti i rallentamenti insieme non
  scendono sotto `MIN_ENEMY_SPEED` 0,35. Colpi del giocatore: `Run.player_hit(e, fx)` (moltiplicatore) e
  `Run.after_player_hit(e, dir, fx)` in tutti i punti di colpo (fendenti, giro, frustate, pastorale, lancia lanciata,
  frecce, Occhio).
- *Pesanti*: Nefti **Fame dei Defunti** `nefti_heavy` (+1 vita a colpo, per le frecce col tetto di 0,5 s; tetto di Nefti
  20; -20 vita massima), Shu **Il Cielo Cade** `shu_heavy` (ogni colpo spinge a 260, schianti ×2; costo semplice -20% a
  tutti i danni). Raro e pesante di un dio condividono un posto (`Boons.offers`, `specials` a caso; col Sigillo il raro).

**Blocco 11 (3/11/2026)**: veleno e scorpioni, arco senza mira assistita e levetta sul telefono, mira della mischia
sempre sul più vicino, **Tempo Giusto** (Thoth `thoth_timing`: ricarica del caricato -15/22/30%, mai sotto 1,8 s,
`CHARGE_CD_MIN`; con khopesh, lancia e flagello arriva al massimo a -10% per il minimo), testi degli acquisti
(`favors.gd`, campo `sub` mostrato nella cassa; tasto "Altre scelte (N rimaste)"), Collana a due amuleti, Aker con
servitori e arena nuova (vedi Regione 2).

**Blocco 12 (3/11/2026) – leggibilità dei danni in Sokar** (valori di danno dei nemici invariati).
- *Diagnosi*: `Run.hit_log` (15 voci: fonte, danno, distanza dal centro della fonte, stato dell'attacco, secondi di volo
  dei proiettili via `player.hit_age`; `player._note_hit`) → Opzioni "Ultimi colpi" (`options_menu.gd` `_show_hits`,
  `STATE_NAMES`). Opzione "Mostra aree di danno" (`Meta.options.zones`, `Run.show_zones()`): `Enemy._draw_zones` (corpo
  azzurro, contatto rosso) + `_zones()` dei nemici (salto, carica, cono, esplosioni), sagoma del giocatore, proiettili.
- *Regola unica* (`Enemy.PLAYER_R` 6, `TOUCH_PAD` 2, `touch_dist()`, `touches(p, r, at)`): i colpi di corpo vanno a segno
  solo se le sagome si toccano; le zone (coni, strisce, cerchi) usano esattamente le misure dell'avviso. Avvisi con
  `Enemy.warn_strip` / `Enemy.warn_circle` (rosso `Enemy.WARN` che si riempie). Ogni attacco sopra il 10% della vita ha
  almeno 0,45 s di avviso: scorpione 0,45, Serket secondo ventaglio `SECOND_FAN` 0,63 (0,45 s), Scintille 0,45, Miraggio
  non lancia da meno di 72 px (`MIN_THROW`). Serket: ventaglio senza margine, coda in linea `LINE_HALF` 12 e balzo
  `BREACH_HALF` 16 larghi quanto l'avviso. Aker: morso su un punto fisso (`bite_at`, `_bite_center`) che smette di seguirti
  a metà preparazione, carica `CHARGE_HALF` 32, onda con la fascia vera. Leoni: carica = contatto, balzo senza margine.
- *Sciacallo*: salto 260 × 0,23 s = 60 px, pericolo ~75 (`LEAP_DANGER`, parte solo da lì), preparazione 0,45 s, direzione
  bloccata a metà, striscia vera. *Guardiano*: carica 230 × 0,435 = 100 px, parte entro 110 (`CHARGE_FROM`), preparazione
  0,9 s con direzione bloccata a metà; **scudo con resistenza** (`SHIELD_FRAC` 0,4 della vita; danno pieno dei colpi parati,
  ×2 se `Run.heavy_strike` – attacco caricato, lancia lanciata, tiro carico –; spinta di Shu = 2 × schianto; contro colonna
  o nemico −1/3): crepato sotto metà, rotto → barcolla 0,8 s e resta scoperto 6 s (`SHIELD_DOWN`), poi torna intero.
- *Proiettili*: giavellotto 1,1 s (`BOLT_LIFE`, ~300 px) con striscia vera (`BOLT_HALF` 9); sfera di Khepri R 12, alone,
  frecce rosse sulla traiettoria, ferisce a R + 6; statue-falco esattamente la striscia (niente +4).
- *Avvoltoi*: a terra 1,9 s, in volo 1,6-2,6 s (`SOAR_TIME`), atterraggio con polvere e suono, picchiata = contatto; le
  frecce li colpiscono in volo al 60% (`ARROW_AIR`, `Run.arrow_hit`). La mira della mischia ignora chi è in volo.
- *Ba dannati*: miccia in secondi reali (`fuse_left`), niente spinte/Shu/stordimento/anti-incastro durante la miccia.
- *Mira*: corpo del giocatore girato verso il colpo durante l'attacco; prova `tools/dev/aimsmoke.gd` nel controllo
  d'avvio (davanti, dietro camminando all'indietro, due nemici, nessuno).

**Blocco 13 (4/11/2026)**:
- *Strato a terra*: `Hazards.ground(n)` (gruppo `ground_hazards`, z 0, subito dopo il nodo con `rebake`) per sabbie mobili,
  pozze di veleno, fuoco a terra, crepe di fuoco, fiume di sabbia nera e lastre: sopra il pavimento, sotto le creature.
- *Armi*: pastorale 150 px; frustate ×0,80 / 0,32 s; arco 8, 0,4 s, ×0,9 tirando, gittata 235, tiro carico 3,5 frecce con
  ricarica 4 s, +20% oltre 120 px (vale anche per i rimbalzi del Ricochet).
- *Ba dannati*: l'esplosione ferisce anche i nemici (`ENEMY_BLAST` 24, spinta 220; boss e guardiani immuni) e accende gli
  altri Ba nel raggio (`chain_ignite`, `CHAIN_DELAY` 0,3 s: reazione a catena).
- *Schermo intero*: `Fx.fs_supported/fs_on/fs_request/fs_hint`; Opzioni (riga `fullscreen`, `button_down`) e pausa; sul web
  il gioco arma `window.duatWantFS` e `web/shell.html` esegue la richiesta al rilascio (pointerup/touchend/keyup/click);
  tasto F gestito dalla pagina (sul PC scaricato da `Fx._unhandled_key_input`); niente su iPhone/iPad; suggerimento
  "Premi F" una volta (`Meta.options.fs_hint`). La pagina non scorre (rotella, frecce, Spazio, PagSu/Giù, Inizio/Fine),
  il canvas prende il focus al primo clic, `refit()` con debounce e solo se la misura cambia.
- *Seconda Barca*: scheda del dono a destra (`_boon_card`), tocco = evidenzia, secondo tocco = conferma; nelle carte il
  confronto "Prima (…)". *Altare di Imhotep*: lista completa degli amuleti forgiati con descrizione, che scorre.
- *Prima di boss e mini boss* (corretto nel blocco 14): vedi sotto. *Cura del Traghettatore*: `Run.ferry_heal()` = 60%
  di `nile_heal()` (18% di base).

**Blocco 14 (7/11/2026)**: Occhio di Horus 18 di danno base (`eye_damage`, default di `eye.gd` allineato) e 3,2 s di
ricarica (`eye_cooldown`); l'Occhio dell'Ushabti ha il suo danno (6). **Prima di boss e mini boss** (stanza G-2 e 9,
`_open_doors`): 2-3 porte, TUTTE verso stanze senza nemici: Traghettatore, sala con la cura e sala con un dono
(`{"calm": true}` nella ricompensa → `start_room` con `quiet`, `_start_quiet_room`: niente ondate, trappole né colonne,
musica della Sala, ricompensa già a terra, non conta come stanza ripulita); dopo, una porta sola verso la prova. Porte con
" · sala tranquilla, senza nemici". Prova `tools/dev/quietsmoke.gd` nel controllo d'avvio.

**Blocco 15 (8/11/2026)**:
- *Sfinge, «La scala dell'enigma»* (`scripts/sphinx.gd` class_name `Sphinx`: regole, dati, enigmi; `scripts/sphinx_trial.gd`
  class_name `SphinxTrial`: la partita). Porta nella parete nord della Sala a x 616 (`hub.gd` `SPHINX_X`), 28 lapislazzuli
  (`Sphinx.COST`; lucchetto e prezzo sulla lastra), E = classifica e premi (`_show_sphinx_board`), ci si entra camminando.
  `Run.trial` → game.gd riusa tutto: `start_room({"kind": "sphinx"})` (arena grande, due colonne `TRIAL_PILLARS`, statua
  della Sfinge), `_room_cleared` → `trial.on_wave_cleared`, `_on_player_died` → `trial.finish`, pausa con
  "Ritirati". Spenti nella prova: capitoli (`Run.chap`, `Chapters.is_equipped`), Pesi, Piuma, amuleti, Sekhem, Ka dei
  nemici, sfide, salvataggio della discesa (`Run.save_descent`). Arma del giorno e ondate dal seme del giorno UTC
  (`Sphinx.day()`, `DUAT_SPHINX_DAY` per le prove; `DUAT_WEAPON` forza l'arma). Ondate: `Sphinx.wave_list` (nemici di
  Wernes, quelli di Sokar dalla 11ª; élite con "@e"), vita/danni/velocità con `Run.trial_hp/trial_dmg/trial_speed`
  (`hp_mult` come Wernes fino alla 25, danni fino a ×1,25, dopo la 25 solo numero e velocità +2%/ondata fino a +30%).
  Guardiani ogni 5 (`GUARDS`: guardiano di Sokar élite, Ombra di Ieri `aker_lion@ieri` 260, grande scarabeo di Khepri
  `khepri@g` ×3 élite (blocco 16, al posto di Serket: nell'arena di pietra le sue regole di sabbia non si leggevano),
  Ombra di Domani 420; +30% a giro). Sabbie mobili dalla 11ª, crepe di fuoco dalla 16ª. **Pausa della Sfinge** ogni 3
  ondate (blocco 16, `_sphinx_pause`): enigma (`riddles()`, 17, ordine del giorno, nessuna ripetizione nella prova
  finché ce ne sono) poi tre doni (`boon_offers`: dèi diversi, solo nuovi, niente pesanti/rari/doppi/Set/Anubi); se cade
  insieme alla cura (ondata 15) prima la cura, poi la pausa. Risposta prudente (short −2, gift, heal, slow, shield) o
  audace (tough +30%, fast, noheal, fragile, horde +3, elite, sting): l'effetto dura 3 ondate (`active`,
  `active_left`, `Sphinx.EFFECT_WAVES`), nell'HUD accanto all'ondata (`effect_short`). Cura 15% ogni 5. Punti: 10 a
  ondata, +3 senza colpi, +1 sotto 25 s, +4 (`PTS_HARD`) per ogni ondata superata con un effetto audace attivo.
  *Schermata dei comandi* (`show_controls`, `WeaponIcon`, `_keys` per dispositivo, `_moves` per arma, `_fit_panel`
  rimpicciolisce sul telefono): prima dell'ondata 1 una volta per arma (`Meta.sphinx.intro`), poi da «Comandi
  dell'arma» nella pausa. *Protezione della data* (`Sphinx.touch_clock` a ogni avvio in `Meta._ready`, a ogni prova e
  a ogni premio; `clock_ok` con 10 minuti di tolleranza; `last_seen`): orologio indietro → niente premi settimanali,
  riga neutra nella bacheca e nel riepilogo; le soglie riscosse si azzerano solo quando la settimana va avanti. `Meta.sphinx`: open, scores (10, con giorno/seme/arma/regole per una classifica online futura), week/claimed
  (premi `WEEKLY` 5/10/15/20 → 15+1, 25+2, 35+3, 50+4; settimana dal lunedì 00:00 UTC). Prova `tools/dev/sphinxsmoke.gd`
  (nel controllo d'avvio).
- *Frecce e nomi* (`hub.gd` `HubDoorArrows`, `_draw_door_names`): chevron a terra verso cancello (due tratti, più
  evidenti), Sfinge, Cortile, Casa; di pietra con lucchetto e prezzo se chiuse. Spariscono dopo `Meta.use_door(id)`
  (`Meta.doors_used`), opzione "Mostra le frecce" (`Meta.options.arrows`). Sul telefono ×1,45 e contorno chiaro.
- *Grafica della Sala*: `HubCat` nero lucido senza pelo (`_head`), `_draw_scale` (base a gradini, geroglifi,
  `_scale_balance()` dai guardiani/boss battuti e dai restauri, Pesi che riappesantiscono, `scale_glow`), vasca del Nilo
  `HubArt._pool` in `spots["vasca"]` (solida, bordo scolpito, onde, luna, pesce ogni 9 s, papiri, lampade; secca senza
  restauro). *Racconti dell'acqua* (`scripts/tales.gd` class_name `Tales`, 12 miti con condizione; `Meta.tales_read`,
  punto esclamativo sulla vasca; `hub.gd` `_open_tales`, una pagina per racconto con ◀ ▶ e tastiera).

**Blocco 17 (9/11/2026) – la Sfinge personaggio**:
- *Luogo e dialogo*: entrando dalla porta della Sala si arriva nell'arena e la prova NON parte. `scripts/sphinx_statue.gd`
  (class_name `SphinxStatue`, vista di fronte, `process_mode` sempre attivo): occhi che seguono piano il giocatore entro
  `ZONE` 240, palpebre, polvere e occhi accesi quando parla (`speak`), rumore sordo (`amheh_land` basso), fumetto `say()`
  che non ferma il gioco, ornamenti dal Tesoro (collare, gioielli, loti, bracieri, stendardi). Solida: 164×116 dalla
  parete. `SphinxTrial.near_statue()` → prompt e tasto PARLA (touch_controls) → `open_menu()`: dialogo
  `SphinxUI.TalkBox` (macchina da scrivere 80 caratteri/s, tocco o tasto completa) con menu Accetta la prova /
  Modificatori / Il Tesoro della Sfinge / Comandi / Ascolta (con «Ricordi») / Vai via. Prima visita: discorso lungo
  (`first`); poi 1-2 righe per situazione (assenza > 3 giorni, premi già presi, record, ritorno) + arma del giorno.
  Reazioni senza dialogo: fermo davanti 7 s → `idle`, te ne vai senza menu → `walk_off` (45%, attesa 10-14 s).
- *Battute* (`scripts/sphinx_lines.gd`, `SphinxLines.table()`/`pick()`: a caso senza ripetere l'ultima, salvata in
  `Meta.sphinx.last_line`): first, enter_back/long/claimed/record, weapon, accept, shop, mods, leave, idle, walk_off,
  record, near, early, normal, retired, cause_* (da `Run.last_hit`, mappa `CAUSES`; altrimenti `cause_generic`), memories.
- *Sconfitta*: `_outcome` (record se supera il migliore, vicino ≥ 85%, precoce se < metà della media delle ondate dopo 3
  prove), `_death_talk` (esito + causa) poi riepilogo con modificatori, sigilli, premi; «Riprova» = `Run.sphinx_reopen` e
  ricarica la scena col menu già aperto; il pausa prima della prova dice «Torna alla Sala».
- *Modificatori* (`scripts/sphinx_shop.gd` `MODS_IT`, massimo 3, `mods_on`, salvati): Pietra Dura, Vento del Deserto,
  Digiuno (`Run.trial_noheal`: `player.heal` non cura), Pelle Sottile (gratis); Sciame, Primo Sangue (`Run.trial_first`:
  primo colpo dell'ondata ×1,5 in `take_damage`), Corte d'Oro, Morso del Deserto (dal Tesoro). Punteggio ×(1 + somma
  dei bonus) (`total_score`); la classifica salva mods, mult, raw, titolo. Premi settimanali invariati (ondata).
- *Doni della Sfinge* (boons.gd, dio "sfinge", un livello, campo `color`, `Boons.is_sphinx/color_of/sphinx_pool`): nella
  prova sostituiscono gli dèi (`Sphinx.boon_offers`); effetti in run.gd/player.gd (`sf_*`); `sf_coin` solo nella prova.
  Esclusi da `gods_with_boons`, Lezione dello Scriba, Kheper, Seconda Barca, Inchiostro di Thoth, `_max_level` 1.
- *Sigilli e Tesoro* (`SphinxShop.seals/add_seals/buy`, `ITEMS_IT`, `SphinxUI.open_shop` con anteprima `Preview` e doppio
  tocco): 1 a ondata, +2 guardiano, +1 senza colpi (+1 Moneta); oggetti 20-80, Favore 450. Enigmi extra
  `_riddles_river/_riddles_sky`, racconti `harmachis` e `thutmose` in tales.gd, titolo e cornice nella bacheca della Sala.
- *Favore della Sfinge* (`favore_sfinge` in favors.gd con `seals`, visibile alla cassa ma si prende nel Tesoro):
  `Sphinx.favor_roll` (12,5% per scelta, al massimo un dono della Sfinge per discesa, mai con doppio/pesante/raro) in
  `game._show_boon_menu`, carta «Dono della Sfinge · raro».

**Revisione del 12/11/2026** (carta bianca del proprietario: controllo generale con screenshot e bot, niente contenuti nuovi).
- *Sala*: `HubFront` (classe interna di hub.gd, aggiunta prima di frecce e giocatore) disegna porta della Sfinge, nomi
  delle porte e bilancia SOPRA il decoro (fregio e rosone le coprivano): `_draw_sphinx_door(ci, pulse)`,
  `_draw_door_names(ci)`, `_draw_scale(ci, p)` prendono il CanvasItem. Porta della Sfinge larga 40 con cornice d'oro,
  bagliore e cono di luce; frecce più chiare con sotto-tratto scuro.
- *Sokar si vede deserto*: pavimento ridipinto in game.gd (`sokar := Run.region == 2 and not set_altar and not Run.trial`:
  sabbia chiara, lastre solo a "isole", onde del vento, fregio ocra); `decor.SHADE` 0,34 in Sokar, 0,46 altrove (era 0,52),
  0,18 nelle arene; luce `Color(1.0, 0.94, 0.82)`. Sciacalli **neri** con collare d'oro (sulla sabbia non si vedevano);
  ombra a terra dei nemici alfa 0,5 dalla regione 2.
- *HUD*: sotto il 30% di vita bordi rosso scuro che pulsano (hud_bars.gd). Prova della Sfinge: `hud_line()` "Ondata N ·
  P punti", seconda riga `hud_extra()` (moltiplicatore, effetto dell'enigma, sigilli).
- *Bilanciamento*: lancia affondi ×1,15 e cono 40° (erano ×1,0 / 34°). Ombre dei leoni nella Sfinge: `aker_lion.gd`
  `shadow` (`SHADOW_DMG` 0,65, `SHADOW_SPEED` 0,8), vita Ieri 220, Domani 380 (14 prove su 24 finivano all'ondata 10).
  **Sokar NON alleggerita**: lo 0/12 dei veterani era ignoranza del bot.
- *Strumenti*: `tools/dev/watch.sh NOME persona seme [VAR=val]` (bot con grafica sotto xvfb + `tools/playtest/snap.gd`:
  uno screenshot ogni `DUAT_SNAP_EVERY` s in `/tmp/duat_watch/NOME/`, `DUAT_TIMEOUT`), `tools/dev/sheet.py DIR [col righe]`
  (provini), prove `hubtour` (`DUAT_FRESH=1`), `sphinxtour` (`DUAT_ORN=1`), `touchshot`; `DUAT_SHOTS` sceglie la cartella
  (i comandi a tocco NON compaiono negli screenshot senza schermo). Bot: schiva sfera di Khepri, carica del guardiano,
  salto dello sciacallo, picchiata, miccia dei Ba; porta scelta una volta (`door_pick`: l'indecisione tra porte uguali
  sembrava uno stallo); `DUAT_TRIAL=1` (+ `DUAT_MODS=a,b`) gioca la prova della Sfinge, campo `trial` nel risultato.
- *Dati*: Sokar con bot corretto (12 veterani, 12 doni): 1 vittoria, 5 arrivano ad Aker (gli resta 37-77%): vicino
  all'obiettivo. Sfinge (24 prove): ondate 5-23, mediana ≈10, sigilli mediana ≈15 (Favore 450 ≈ 28 prove). Wernes
  (24 partite senza meta, veterani e abituali): 1 vittoria (arco), quasi tutti cadono tra Serpente e stanza 8; fonti di danno:
  veleno del Serpente, scarabei, coccodrilli, mummie. **Lancia ancora ultima** (5 su 6 morti con gli scarabei prima
  fonte): prossimo ritocco da valutare (cono degli affondi o spinta), dopo le impressioni del proprietario.
- *Terza regione*: rimandata di proposito (Sokar ha ancora poche vittorie e nessuna impressione dal proprietario).

**Blocco 18 (12/11/2026, sera) – terza regione, musica, HUD, armi nuove, pad**.
- *Regione 3 – il Banco di Apopi* (la settima ora; `Run.APEP_READY`, `max_region()` 3, ci si arriva dalla porta dopo Aker:
  `_next_region` con titolo «La settima ora», niente oasi, +25% vita; `DUAT_START_REGION=3` per le prove). Danni subiti
  ×1,5 (`APEP_DAMAGE`), Ka ×1,5, ondate ×1,15, élite 16% +2%/stanza fino al 30% (valori del blocco 19), vita dalla regola delle regioni (3,28 → 5,44).
  Pavimento `ApepArena.paint_cave_floor` (roccia nera-viola, vene di caos, pozzanghere AZZURRE: le nere sono Isfet), muri
  viola, `decor.SHADE` 0,3, luce fredda. Pericoli in `scripts/apep_world.gd` (class_name `Chaos`): `Isfet` (pozza di caos:
  3 danni ogni 0,5 s, danno da terreno `isfet` → bordi viola `caos`; fissa o a tempo), `Coil` (spira di Apopi: cerchio
  rosso 1 s, raggio 30, 12 danni, `spira`), `Darkness` (anello di buio attorno all'eroe). Stanze: `room_builder._place_apep`
  (2-4 pozze, 1-3 spire dalla stanza 2, spuntoni dalla 4). Nemici (`APEP_KINDS` in game.gd, stessa macchina delle ondate di
  Sokar via `_region_kinds()`): **Figlio di Apopi** `apep_spawn` (serpe, affondo in linea, morendo lascia Isfet 4 s),
  **Sheut** `sheut` (ombra: sparisce e riaffiora alle spalle, cerchio 0,6 s, raggio 26), **Portatore di coltelli** `knifer`
  (3 coltelli a ventaglio, 5 se élite; stile `knife` in enemy_bolt.gd), **Shetyu** `shetyu` (tartaruga: guscio = metà danni,
  trottola con 3 rimbalzi, poi 1,8 s sul dorso a ×1,5); tornano Ba dannati e scarabei di Khepri.
  Guardiano **Shezmu** (`scripts/shezmu.gd`, arena `press` = `ApepArena.paint_press`; vita 480 × curva ≈ 2035): mannaia che
  va e torna (classe interna `Cleaver`), torchio (3 pietre, 5 in sequenza da infuriato), vino a ventaglio che lascia Isfet,
  carica (contro il muro resta stordito). Premio 6-7 lapis, `Meta.shezmu_wins`.
  Boss **Apopi** (`scripts/apep.gd`, arena `bank` = `ApepArena.paint_bank` con la barca di Ra arenata; vita 2200 fissa,
  costanti in cima): si combatte la testa, il corpo sono le posizioni passate (`trail`). Affondo (striscia 420×44, 22 danni,
  poi ESPOSTO 1,3 s a ×1,25), beve il fiume (risucchio 2,4 s a 80 px/s con `move_and_collide`, morso vicino alla bocca, poi
  sputo di 7 sfere `isfet`), coda (cerchio 46, 20 danni, lascia Isfet), Figli (max 3 vivi, segnale `summon`). Sotto metà
  vita: buio a intervalli (7 s sì, 9 no; il boss sale a z 6 così lui e gli avvisi restano sopra), due affondi, tre code.
  `_apep_defeated`: «Apopi è legato», 12-14 lapis, `Meta.apep_wins`, Lacrime `claim_boss("apep", 3)`, poi vittoria.
  Storia (tappa 3, docs/storia.md): Ricordo V «La mano della regina» (la regina ora si chiama **Meritneith**: nome scelto
  da Claude, da confermare col proprietario), Anubi `apep0`/`apep1`/`name3_apep`, terzo segno del cartiglio (pane), Mahaf
  `LINES_APEP`, battute di morte regione 3 in `death_table()`, racconti `apopi` e `shezmu`.
  Bot: `DUAT_START_REGION=3` + `DUAT_SKIP=guardian|ammit|sokar` (20/24/17 doni); non conoscono ancora le mosse dei
  nemici nuovi (Shezmu e Apopi hanno `bot_escape`). Primo campione (10 partite di veterani, bot che non conoscono i nemici nuovi): discesa intera con 17 doni 0/6, 5 muoiono
  da Shezmu con lui al 4-15% (uno arriva alla stanza 6); Shezmu da solo 1/2; Apopi a 3200 0/2 con il 51-69% di vita rimasta dopo
  107-166 s (oltre 5 minuti per finirlo): portato a 2200, Shezmu da 540 a 480. **Da rimisurare** e da sentire giocando.
  Armi in Wernes (3 veterani a testa, prima del ritocco): khopesh stanze 6-7-11, lancia 6-5-6, arco 11-7 e una partita fino alla
  stanza 9 del Banco, flagello 7-6-5, artigli 3-5-3, scettro 5-5-3 → artigli e scettro alzati, spazzata della lancia 1,75.
- *Musica*: un tema per boss e per regione, caricati al bisogno (`Music.LAZY`, `Music.room_track()`): `boss_amheh`,
  `boss_serket`, `boss_aker` + `boss_aker2`, `room_sokar`, `room_r3`, `guard_r3`, `boss_r3`; il Serpente e i guardiani
  della Sfinge tengono `boss` (Arabesque). Tutti di Kevin MacLeod, **CC BY 4.0**: citazione obbligatoria, ora in Opzioni →
  **Crediti** (`options_menu.gd` `CREDITS`, `page_kind`) e in `assets/music/CREDITS.md`. Fonte dei file: il repo GitHub
  `Sayshal/minstrel-packs-music-01` (ogg) e `dinglegames/dingle-radio` (Tabuk); i siti di musica restano bloccati, ma
  GitHub si raggiunge (i file LFS no). Ricodificati a ~80 kbps, −16 LUFS, i lunghi tagliati a ~3 min: +12 MB al gioco.
- *HUD* (`hud_bars.gd`): **`size` del Control era 0×0** (sotto un CanvasLayer): i bordi colorati del danno da terreno
  (blocco 10) e della vita bassa non si sono mai visti; ora `_vs()`. Barra di boss e guardiani in alto al centro
  (`_boss_bar`: cartiglio, scia del danno, tacca a metà; legge `boss_bar/boss_fill/boss_name` di game.gd, che restano
  invisibili per la logica), gemme dei doni (`_boon_row`) al posto di "Doni: N", tacche delle stanze (`_room_pips`), riga
  dei comandi solo nelle prime 3 discese o nella prima stanza.
- *Pad*: `follow_focus` sulle liste della Sfinge (Modificatori, Tesoro) e delle Opzioni; la levetta destra scorre la lista
  più in alto ovunque (`DragScroll._process`, tolto il doppione in casa.gd). Prova `tools/dev/padmenu.gd`.
- *Armi nuove* (i due piedistalli coperti del Cortile; `Weapons.FUTURE_IT` ora è vuoto): **Artigli di Bastet** `artigli`
  (Serket battuta o 25 discese, 40 lapis; `CLAWS` 32 px ×0,7 ogni 0,14 s, terzo ×1,4; dopo lo scatto giro `CLAW_DASH`;
  caricato = Balzo della Gatta `_pounce`: 112 px, intoccabile, onda r 46 ×2,7) e **Scettro di Ptah** `scettro` (Aker
  battuto o 40 discese, 50 lapis; si chiama così perché "Scettro Was" è già un amuleto; `SCEPTRE` 46 px ×0,95 ogni 0,26 s, terzo =
  raggio 132 px ×1,5 che trapassa; dopo lo scatto spazzata; caricato = Cerchio del Dominio `scripts/was_circle.gd`: r 62,
  4 s, scariche ×0,42 ogni 0,5 s, −35% velocità (`Enemy.slow_pct`), dentro +15% ai tuoi colpi). Disegno `scripts/arms_art.gd`
  (`ArmsArt`). Quattro doni per arma (`artigli_*`, `scettro_*`), aspetto unico, Neith `artigli_preso`/`scettro_preso`,
  Anubi `artigli0`/`scettro0`. Passano dal ramo generico di `_swing()` (tabelle). Mancano: battute degli dèi alla prima
  volta, risposta di Ammit, bot dedicato. Sono anche tra le armi del giorno della Sfinge.
- *Strumenti*: `tools/dev/shots/roomshot.gd` (foto di una stanza), `tools/dev/check.sh` prova anche la regione 3 e le armi nuove.

**Blocco 19 (12/11/2026, notte) – bilanciamento deciso da Claude coi bot, HUD dei luoghi, battute degli dèi**.
Il proprietario ha chiesto di decidere noi e di tenere la terza regione **difficile ma non stressante**: stress = logorio
che non si può evitare (pavimento pieno, folla, danni a sfioramento, buio lungo); difficoltà = mosse con l'avviso che puniscono l'errore.
- *Regola nuova per tutti i boss e i guardiani* (`Enemy.RESTING`, `_resting()`): mentre riprendono fiato (`recover`,
  `stuck`, `dizzy`…) **non feriscono al contatto**. Nota per leggere i dati: `X_recover` nei bot NON è il contatto ma i
  proiettili lanciati prima (sputo del Serpente, mannaia di Shezmu, sputo di Apopi); il bot ora etichetta per stato anche
  Aker, Serket, Shezmu, Apopi.
- *Aker* (0 vittorie in ~22 tentativi dei bot tra ieri e oggi; storico 3/8 e 8/30 prima dei blocchi 11-12): niente danni
  a toccarlo mentre ti caccia (`hunt`), contatto 8; morso: avvisi 0,6 s tutti e tre (erano 0,6/0,45/0,45: la zona si ferma a
  metà avviso e in 0,22 s da un cerchio di 42 non si usciva a piedi), raggio 36, danno 10; soffio 150 px (era 175) e fuoco 14;
  vita 1350 + leoni 450 (2250 in tutto). Dopo: 0/6 ma col 24-70% rimasto in 31-73 s (prima 71-84% in 19 s). I bot muoiono
  ancora di soffio e morso (non leggono il verso della rotazione): **da sentire giocando prima di toccarlo ancora**.
- *Banco di Apopi*: ondate ×1,15 (erano ×1,4), élite 16% +2% fino al 30%, pozza delle serpi 2,5 s e raggio 13, ombre più
  rade (3,5-5 s), coltelli 6 e ogni 2,6-3,6 s, buio 5 s sì / 11 no e più largo e chiaro (`inner` 96, alfa 0,7). Shezmu: vita
  440, mannaia 11, torchio 15, vino 10, carica 14. Apopi: vita 2000, affondo 20, coda 18, sputo 5 sfere da 7, Figli al
  massimo 2. Misure finali (veterani): Shezmu 3/4 in 68-80 s, Apopi 1/4 in 3,5 min (gli altri col 20-31%), regione intera
  con 17 doni 1 vittoria su 8, 4 muoiono da Shezmu (arrivano feriti), gli altri alle stanze 6-9.
- *Armi* (24 partite, 4 veterani per arma, Wernes da zero, dopo i ritocchi): khopesh stanze 3-6-6-5, lancia 3-7-3-5,
  arco 6-11-6-9, flagello 8-5-8-8, artigli 6-6-7-6, scettro 6-6-6-5; danni/s 16,6 / 16,1 / 19,2 / 15,1 / 16,1 / 14,6.
  Lancia: affondi ×1,25 e spazzata ×1,75. L'arco NON è stato toccato: il 35 danni/s del primo campione era una sola
  partita lunghissima; in media è +15% e i bot giocano meglio a distanza.
- *Wernes*: Serpente 3/4, Am-heh 0/8 col 12-38% rimasto (storico 7/30): lasciato com'è. *Sokar intera* (4): stanze 6, 7, 8 e
  una fino ad Aker.
- *HUD dei luoghi* (`scripts/ui/hub_hud.gd`, `HubHud`): Sala, Casa della Vita e Cortile hanno lo stesso riquadro egizio
  della discesa: nome del luogo, Ka / lapislazzuli / Lacrime / sigilli con il loro segno (scattano quando cambiano) e una
  riga piccola (discese e vittorie, amuleto, arma). La vecchia riga di testo `hud.text` resta vuota.
- *Battute degli dèi* (`lore.gd`): `claws_line`, `sceptre_line` (11 dèi per arma, id `artigli_<dio>`/`scettro_<dio>`) e
  `apep_line` (la prima volta che ogni dio ti parla nel Banco di Apopi, id `apep_<dio>`).
- Bot: `bot_escape` su serpi, ombre e tartaruga; evita Isfet e spire. Attenzione: `bots.sh` usa una sola cartella di
  lavoro (`/tmp/duat_bots/work`): mai due `bots.sh` insieme; per una prova in parallelo usare `watch.sh`.

**Blocco 20 (15/11/2026) – il Banco di Apopi reso unico, Apopi "muro", Shezmu aggressivo, sosta tra Sokar e il Banco**.
Richiesta del proprietario: ogni regione unica (la terza "sembrava un misto"), Apopi troppo semplice (deve essere un muro
da studiare, tattico), Shezmu più aggressivo (il suo preferito è Serket), mancava la sosta tra seconda e terza regione.
(Le voci del blocco 18-19 su Apopi, Shezmu e `APEP_KINDS` sono superate da queste.)
- *Solo cose sue*: tolti dal Banco Ba dannati, scarabei di Khepri, spuntoni e giare. `APEP_KINDS`: `apep_spawn`, `sheut`,
  `shetyu`, `knifer` + due nuovi: **Uovo di Apopi** `apep_egg` (fermo, vita 50: ogni 5,5 s fa nascere una serpe, max 2 vive,
  4 schiuse poi si svuota: bersaglio da scegliere per primo) e **il Capovolto** `inverted` (dannato a testa in giù: sta
  SEMPRE specchiato a te rispetto al centro della stanza, un filo d'ombra lo lega al centro; lancia la sua ombra in linea;
  si prende andando al centro, non inseguendolo). Decoro: `RoomDecor.cave` (niente mosaici, maioliche, statue, sarcofagi,
  pannelli dipinti; stalattiti, bracieri freddi), colonne viola (`pillar_art.modulate`).
- *Sosta*: **la Grotta di Mehen** (sesta ora) = la stanza `oasis` con `Run.region >= 3`: `Oasis.paint_mehen` (notte viola,
  spire d'oro di Mehen attorno alla fonte, `no_palms`), `Statue.mehen`, acqua di Nun (+25%), altare di Imhotep, Seconda
  Barca, Mahaf (`MAHAF_LINES_2`, id `mahaf_mehen_N`) che poi ti porta al Banco. Mehen (`MEHEN_LINES`, id `mehen_N`, in
  ordine) spiega Apopi: pali, sguardo, varco, risucchio. Prova `tools/dev/shots/mehenshot.gd`.
- *Apopi riscritto* (`scripts/apep.gd`, costanti in cima): **scaglie** = i colpi fanno il 50% (`ARMOR`); 4 **pali di Serket**
  (`Chaos.Stake`, gruppo `apep_stakes`, `STAKE_AT`): se l'AFFONDO finisce contro un palo → **LEGATO** 3,2 s a ×1,7
  (`_bind`); il palo brilla e una linea d'oro lo indica quando la striscia dell'affondo lo prende (`_stake_on_line`); un
  palo serve una volta, ricrescono a ogni fase. Senza palo: sbatte e riparte dopo 0,7 s (niente più "ESPOSTO").
  Tre fasi (66% e 33%, `_next_phase`: ruggito 2 s intoccabile): 1 affondo, coda, beve il fiume + sputo, Figli (max 2);
  2 + **STRETTA** (anello di spire che si allarga dalla testa a 135 px/s, 16 danni, VARCO di 60° segnato d'oro, si passa
  di lì o con lo scatto), due affondi, due code; 3 + **SGUARDO** (cono 52° × 250 px, 1,1 s: 8 danni e INCANTATO =
  `player.charm_t`, cammini al 45% per 2 s), buio 5 s sì / 10 no, due anelli con varchi diversi, tre code. Vita 2800.
  Bot: `bot_bait(pos)` (si mette dietro un palo) e `bot_escape`. Misure (veterani con 24 doni che CONOSCONO il trucco):
  2 vittorie su 8 in 2,5-2,8 min, gli altri col 2-44% rimasto.
- *Shezmu aggressivo*: velocità 80, pausa tra le mosse 0,35-0,7 s, infuriato dal 60%; mosse LEGATE (`combo_next`): mannaia →
  carica (anche con la mannaia in volo), torchio → vino o balzo, balzo → vino; nuovo **BALZO** (`leap_warn`: cerchio 40,
  0,8 s, 15 danni); torchio 4 pietre (6 infuriato) una dopo l'altra che ti seguono. Vita 500. Misure: 3/4 da solo in 79-100 s;
  nella discesa intera resta il muro (chi arriva ferito ci muore col 24-47% rimasto).
- Bot: finestre aperte anche `stuck`/`bound`/`dizzy`. Le pozze di Isfet sono la prima fonte di danno dei bot nelle stanze
  (36-81 a discesa): da guardare se il proprietario le sente come logorio.

**Blocco 21 (16/11/2026, arrivato e fatto DOPO il 22) – Morso di Sobek, schermo intero, il Banco di Apopi rifatto**.
Il proprietario ha giocato la regione 3 dopo il blocco 20: «piattissima: pochi nemici, stanze solo un po' diverse».
Principio: difficile, non frustrante; il danno viene solo da zone visibili e schivabili. Niente bot né screenshot:
**numeri NON misurati**. (Le voci dei blocchi 18-20 su ondate, `APEP_KINDS` e `_place_apep` sono superate da queste.)
- *Morso di Sobek* (`Enemy.sobek_stun(secs)`, `gift_stun(secs)`, `STUN_GAP` 4 s, `BIG_STUN` 0,15): boss, mini boss e
  guardiani immuni (`_big()`: `sobek_stun_t` non si accende, quindi niente Forza del Fiume); un nemico normale al massimo
  una volta ogni 4 s (`sobek_cd`); valori 0,5/0,7/0,9 s; il segno dura quanto lo stordimento vero. Khonsu e Arpione del
  Coccodrillo passano da `gift_stun`: sui grossi mai oltre 0,15 s e una volta ogni 4 s (`stun_cd`).
- *Schermo intero* (`fx.gd` `fs_request(by_page)`, `_fs_watch`, `toast`; `web/shell.html` `window.duatFS`,
  `duatArmFS`): una sola azione per pressione (blocco 400 ms nel gioco e nella pagina), richiesta armata annullata dopo
  2 s senza gesto, se la pagina non cambia lo stato entro ~0,45 s si prova `DisplayServer.window_set_mode` (il ripiego di
  Godot), se anche quello fallisce messaggio in basso e `Diag.problem(...)` → Opzioni «Ultimo problema» (con l'errore
  del browser). Il tasto F sul web passa anche dal gioco (solo per il controllo). **Causa vera non trovata**: se il
  proprietario lo riprova, chiedergli cosa dice «Ultimo problema».
- *Luce di Ra* (`scripts/ra_light.gd`, class_name `RaLight`, costanti in cima; solo regione 3, `Run.apep_type != ""`):
  `RaLight.Beam` (gruppo `ra_beam`, creato in `room_builder._place_apep`): fascia 90 px, avviso 1,2 s sul bordo da cui
  entra, 3 s per attraversare, ogni 12 s; direzione che alterna O→E, N→S, E→O, S→N (`step`). Non ferisce nessuno.
  **Scaglie** (`Enemy.scales`, `scale_open_t`, `_update_scales`, `scales_closed()`): chiuse = 10% dei colpi (`SCALE_MULT`,
  scritta SCAGLIE), aperte nel fascio e per 3 s dopo (`OPEN_TIME`); disegno `RaLight.draw_scales` (scaglie scure e scudo
  viola / anello d'oro e sole con l'arco del tempo). Le hanno ombre, Capovolti ed élite, ma mai più di un terzo dei nemici
  della stanza (`game.gd` `SCALED_KINDS`, `room_spawned`, `room_scaled` in `_do_spawn`). HUD: `hud_bars._ra_light` (riga
  col sole: apre le scaglie / arriva / colpisci chi è nel fascio / inghiottita). Anubi: banner una volta alla prima
  stanza (`Meta.intros_seen` "luce_ra") e battuta nella Sala `apep_luce`.
- *Quattro tipi di stanza* (`Run.APEP_TYPES`, `Run.next_apep_type()`: ordine mescolato a ogni discesa, a rotazione;
  `DUAT_APEP_ROOM=barca|pozze|pali|torchio` per le prove): **Corridoio della barca** (stanza grande, niente colonne, fascio
  avanti e indietro ogni 6,5 s), **Pozze di Isfet** (`RaLight.Shifting`: 3-4 pozze che cambiano posto ogni 8 s con 1 s di
  avviso, mai sotto i piedi; ferme a stanza ripulita), **Anello dei pali** (3 `RaLight.RingStake`, gruppo `ra_stakes`:
  chi ha le scaglie e ci arriva a 16 px resta legato 2,6 s con le scaglie aperte; il palo ricresce in 8 s), **Camera del
  torchio** (`ApepArena.Plates` con `spots = GRID` 2×3, ferme a stanza ripulita). Luce diversa per tipo
  (`decor.ambient.color`) e segno sul pavimento (`ApepArena.paint_room_type`); colonne tolte dal centro per pali e torchio.
- *Nemici*: serpi a **sciami di 5-7** (vita 12, velocità 88); **Divoratore di luce** `light_eater` (gruppo
  `light_eaters`: finché vive `Beam.blocked`; davanti ×0,5, da dietro ×1,5; morso in linea 0,55 s e carica corta 0,5 s,
  poi 1,1 s fermo) e **Portatore del velo** `veil` (gruppo `veils`, raggio `VEIL_R` 70: lì le scaglie non si aprono mai;
  non attacca, vita 20): uno solo dei due per stanza e non nella prima (`ROOM_UNIQUE`, `room_unique`). Scelta mia:
  Divoratore e Portatore NON hanno le scaglie della luce (sarebbero stati quasi invulnerabili).
- *Densità*: ondate ×1,3 (erano ×1,15), vita dei nemici normali ×0,82 (`Run.APEP_HP`, in `_do_spawn`); nessuna comparsa
  dentro un pericolo a terra (`room_builder.in_ground_hazard`, metodo `peril(p)` su Isfet, Coil, Plates, Shifting).
- *Testi*: Mehen (tre battute nuove in coda a `MEHEN_LINES`, quella sulla corda aggiornata al blocco 22).
- Prova `tools/dev/bancosmoke.gd` nel controllo d'avvio. I bot NON conoscono ancora luce, scaglie, Divoratore e velo.

**Blocco 22 (16/11/2026) – Apopi e Shezmu: MURI da imparare, non spugne di vita** (le voci del blocco 20 su vita,
scaglie e legatura sono superate da queste). Principio: ogni attacco ha l'avviso con le misure vere (≥ 0,45 s), dopo
una mossa grande c'è una finestra, mai più di DUE cose da leggere insieme. Niente bot né screenshot in questo blocco:
**durate e percentuali NON misurate**.
- *Apopi* (`scripts/apep.gd`; mosse invariate): `ARMOR` 0,35, `BOUND_MULT` 1,4, `BOUND_TIME` 2,6 s. **Tetto per
  legatura** `BIND_CAP` 9% della vita massima: oltre, il danno non conta e la corda cede (stato `fray`, `FRAY_TIME` 0,6 s
  con cerchio rosso `SNAP_R` 44, poi schiocco da `SNAP_DMG` 8, fonte `corda`; la corda disegnata si assottiglia e si
  sfilaccia man mano). **Soglie di fase** (`PHASES` 66% e 33%, `PHASE_BINDS` [2, 2], `binds_phase`): la vita non scende
  sotto la soglia finché non hai fatto le legature della fase (scritta «SOLO LA CORDA LO FERISCE»). Fase 3: coda e
  anello **spezzano i pali** (`Chaos.Stake.doomed` rosso 1 s prima, `shatter()`), al massimo `STAKE_BREAKS` 2 per fase;
  i pali ricrescono a ogni cambio di fase (4 all'inizio della terza). Conti: 9% × 1,4 ≈ 11 legature utili in tutto
  → obiettivo 3-4 minuti con 12-13 doni, ~10% al primo tentativo.
- *Shezmu* (`scripts/shezmu.gd`, costanti in cima; vita 460 × curva): **arena viva** `ApepArena.Plates` (6 piastre,
  `SPOTS`, una alla volta, mai la stessa due volte, la prima dopo 5 s, ogni `PLATE_EVERY` 3 s / 2,4 infuriato, avviso 0,9 s,
  12 danni, fonte `piastra`; ferme con i dannati: `paused`). **Dannati del torchio** (`scripts/grape.gd` class_name
  `Grape`, `scenes/grape.tscn`, vita 14 × curva, pugno 6 con cerchio 0,5 s, gruppo `grapes`, `no_reward`): tre all'80% e
  al 45% (`GRAPE_AT`, `_call_grapes`, stato `call`). Finché ce n'è uno vivo Shezmu è `aloof`: arretra sotto 130 px e
  tira UNA cosa ogni `SHOT_EVERY` 2,5 s, mannaia in linea (0,55 s, `shot_kind`) o vaso di vino (`vases`, cerchio
  `VASE_R` 26, 0,8 s, 10, fonte `vaso`). **Spremitura**: un dannato vivo da 8 s (`Grape.SQUEEZE_AT`; rosso da 6,5 s; il
  2° e il 3° maturano 1,5 e 3 s dopo, `GRAPE_STAGGER`) → stato `squeeze` 0,7 s (se lo abbatti prima, niente), +3% vita,
  furia breve `FURY_TIME` 6 s a un tiro ogni 1,8 s; al massimo `SQUEEZE_MAX` 3 in tutto lo scontro. Sotto il 35%
  (`CHAIN_AT`): `CHAIN_MOVES` 3 mosse legate poi stato `breath` 0,6 s (non ferisce: è la finestra). `Enemy.stun_immune`:
  il Morso di Sobek non lo stordisce. Mannaia = fonte `mannaia`. `RESTING` ora ha anche breath, aloof, call, squeeze.
  Obiettivo 60-90 s con 12-13 doni, ~25% al primo tentativo.
- *Controlli*: `KILLER_NAMES` (corda, grape, vaso, mannaia, piastra), `STATE_NAMES` in options_menu.gd con gli stati di
  Shezmu e Apopi (valori di dizionario: righe a mano nel CSV). Prova `tools/dev/shezmusmoke.gd` nel controllo d'avvio
  (negli script `--script` non nominare classi che usano gli autoload, es. `ApepArena.Plates`: non compilano).
- Nota: `chaos.gd` non esiste (la classe `Chaos` è in `apep_world.gd`). Il blocco 22 è stato fatto PRIMA del 21: le
  piastre sono nate qui e la «Camera del torchio» del blocco 21 le riusa.

**Blocco 23 (22/11/2026) – Arte dell'arma, evoluzioni, cose usabili visibili, dialoghi, rifiniture** (carta bianca del
proprietario: «controlla tutto, PC e telefono, rendilo più bello e divertente»; screenshot permessi stavolta).
- *Arte dell'arma* (`scripts/weapon_art.gd`, class_name `WeaponArt`, costanti in cima; azione `art`: **B del pad** – in
  battaglia non faceva nulla –, **C / U / rotella premuta**, pulsante **ARTE** sul telefono a sinistra dello scatto,
  `touch_controls.gd` `_draw_art_button`). Colpo ad area, ricarica `ART_CD` 9 s (`player.art_cd`, `art_ready()`,
  `try_art()`; non parte col B che ha appena chiuso un menu: `_last_phys_frame`). Danno = base dell'arma (doni, aspetto,
  Forma Divina) × moltiplicatore; conta come colpo pesante (scudi ×2), con critici, fuoco e doni del colpo.
  Khopesh **Mezzaluna del Faraone** (onda r 18→104 in 0,32 s, ×3,0, spinta 260), lancia **Pioggia di Neith** (cerchio
  d'oro r 64 fino a 115 px sulla mira, 0,42 s, ×3,0, rallenta 50% per 1,6 s), arco **Cielo di Satet** (cerchio r 58 fino
  a 170 px, 3 raffiche ×1,15 ogni 0,3 s, prende gli avvoltoi in volo), flagello **Mietitura di Osiride** (r 100, ×2,6,
  trascina i nemici normali ai tuoi piedi), artigli **Furia delle Nove Vite** (0,9 s intoccabile, 6 colpi ×0,75 in r 52),
  scettro **Parola di Ptah** (onda r 124, ×2,8, stordisce i normali 0,9 s; sui grossi `gift_stun` 0,15 s). Icona con la
  ricarica accanto al riquadro dell'HUD (`hud_bars._art_icon`, col tasto sotto), anello sul personaggio quando torna
  pronta (`art_pop`). Nella Sfinge c'è (quarta riga dei comandi) ma senza evoluzioni. Prova `tools/dev/artsmoke.gd` nel
  controllo d'avvio (ogni arma, base, evo II e III). Foto: `tools/dev/shots/tour23.gd` (`DUAT_WEAPON`, `DUAT_EVO`),
  `armorytour.gd`.
- *Evoluzioni* (`Weapons.evo/evo_up/evo_ready/evo_cost/evo_text`; `EVO_ROOMS` 8/20/40 stanze ripulite con l'arma –
  `Meta.weapon_rooms`, contate in `Run.room_done` fuori dalla Sfinge –; `EVO_COST` 15/30/50 lapislazzuli;
  `Meta.weapon_evo`): I **Temprata** Arte +25% e −1,5 s; II **Consacrata** forma piena dell'Arte (khopesh: l'onda torna e
  ricolpisce ×1,2 tirando dentro; lancia: le lance restano 2,5 s e feriscono ×0,35 ogni 0,5 s; arco: quarta raffica e
  rallentamento; flagello: i trascinati restano storditi 0,6 s; artigli: ogni graffio a segno cura 0,6, max 4; scettro:
  lascia il Cerchio del Dominio); III **Risvegliata** +8% a tutti i colpi dell'arma (`_aspect_damage`), Arte altri
  −1,5 s, bagliore d'oro sulla mano. Si comprano all'altare del Cortile (`armory._evo_section`, sopra gli aspetti; punto
  esclamativo e luce azzurra anche per le evoluzioni). **Corretto**: gli aspetti di Osiride, Bastet e Ptah (+5/10/15%)
  non venivano mai applicati.
- *Cose usabili* (`scripts/ui/interact_cue.gd`, class_name `InteractCue`): anello d'oro a terra e bolla col tasto (E,
  Y gialla, mano sul telefono) sulla cosa vicina che si usa: Sala (`hub._update_cue`), Cortile, Casa, stanze (negozio,
  Oasi, barca di Mahaf, porta aperta accanto). Le ricompense hanno una colonna di luce, raggi a terra e la scritta col
  contorno (`pickup.gd`).
- *Serie di colpi* (`Run.streak`, `STREAK_GAP` 2,2 s, si azzera quando ti colpiscono; `hud_bars._streak`): da 5 colpi
  un «×N colpi di fila» accanto al riquadro. Solo da vedere, nessun premio.
- *Dialoghi*: Anubi 2-3 frasi in più per fascia di morte nelle tre regioni, frasi per le trappole di Wernes e per le
  piastre (`HAZARD_KILLERS` allargato), reazioni a tutti i nemici del Banco, 12 frasi d'attesa nuove, storia `arte0`,
  `evo0`, `evo1`, consiglio su Apopi aggiornato alla corda; Neith `arte`, `evo_pronta`, `evo_fatta`, `evo_tre` e 5 frasi
  brevi; Imhotep `imh_arte`, `imh_evo`, `imh_banco` e 4 frasi d'attesa; Mahaf 2 frasi in più per ogni gruppo.
- *Rifiniture viste negli screenshot*: il sole del pavimento abbagliava con le luci vere (`RoomDecor.mosaic_k`, ×0,7
  ovunque, 0,6 nella Sala sotto la bilancia); Opzioni senza la riga tagliata a metà sotto la riga d'oro; righe dei
  comandi con l'Arte. `Run.aspect_val` non va in errore se l'aspetto non è dell'arma.
- **Non misurato coi bot**: i bot NON usano l'Arte (da insegnare prima di misurare). Nella prova senza grafica l'Arte fa
  ~35-80 a nemico in Wernes, circa tre colpi normali a testa su tutto il gruppo, ogni 9 s.

**Blocco 24 (22/11/2026) – doni dell'Arte**: 60 doni `arte_<arma>_<dio>` in `boons.gd` (campo `"art": true` e `"weapon"`:
si offrono solo quelli dell'arma impugnata, 10 per arma, uno per dio), nome e testo propri per ogni arma, generati da
uno script (le liste italiane e inglesi stanno insieme). Effetti comuni per dio (`Run.art_val(dio)` / `art_has`,
costanti in cima a `weapon_art.gd`): **Ra** fuoco 5/7/9 per 3 s (`burn_tick_damage`), **Sekhmet** +30/45/60% danni,
**Thoth** ricarica −15/22/30%, **Bastet** critico +20/30/40%, **Sobek** rallenta 25/35/45% per 3 s (vale per la Forza
del Fiume), **Iside** scudo 6/9/12 all'uso (non si somma), **Horus** ricarica l'Occhio e marchia 4 s: +15/22/30% dei tuoi
danni (`Run.player_hit`, meta `art_mark`), **Anubi** (bilancia) +70% danni ma +3 s di ricarica, **Nefti** +1 vita per
nemico colpito fino a 3/5/7, **Shu** scaglia via (spinta 300), schianto 8/12/16 (`Enemy.art_slam`). `artsmoke.gd` ha un
quarto giro con tutti e dieci i doni dell'arma insieme. Bilanciamento NON misurato.

**Blocco 25 (22/11/2026) – i bot usano l'Arte, caos dalla stanza 6**.
- *Bot* (`tools/playtest/bot.gd` `_art_good`, `tap_art`, campo `arts` nel risultato): Arte attorno a sé con ≥3 nemici entro
  0,85 del raggio, un boss dentro o 2 addosso; Arti a distanza (lancia, arco) centrate sulla mira; probabilità 0,25 + 0,6 × abilità.
- *Caos* (`Run.chaos()`, `Run.chaos_on()`, costanti `CHAOS_*` in cima a run.gd): ondate più piene in Wernes dalla stanza 6
  (+7% a stanza, +35% alla 10ª), in Sokar e nel Banco +15% +3% a stanza sopra i loro moltiplicatori; niente nella Sfinge.
  *Ondate sovrapposte* (`game.gd` `chaos_room`, `wave_size`, `_on_enemy_killed`): nelle stanze col caos l'ondata dopo entra
  quando restano vivi ≤ 25% (`CHAOS_OVERLAP`) di quella prima, senza aspettare che la stanza si svuoti.
- *Misura* (8 partite in Wernes, un veterano per arma + 2 casual): veterani stanze khopesh 6, lancia 7, arco 7, flagello 6,
  artigli 3, scettro 5; casual 3 e 6; 5-8 Arti a partita (circa una ogni 15-20 s). In linea col blocco 19 (campione piccolo).

**Blocco 26 (22/11/2026) – incisioni di Ptah, emblemi delle porte, ricompense al centro**.
- *Incisioni* (`scripts/incisions.gd`, class_name `Incisions`, costanti in cima): dopo la prima vittoria sul Serpente
  (`Incisions.unlocked()`, `DUAT_PTAH=1` per le prove, `DUAT_PTAH=door` porta sempre) una porta può avere il **martello di
  Ptah** (reward `ptah`): SEMPRE a caso (`game._ptah_door_roll`: 10% +3% a ogni scelta senza, dalla stanza 2, max 2 per
  regione, almeno 2 stanze di distanza; prende `pool[0]` così si vede sempre). A stanza ripulita l'incudine:
  `_show_ptah_menu` (1 su 3, `Incisions.offers`) → `_ptah_slot_menu` (posto 1-3 con anteprima delle leghe, «???» se nuove)
  → `_do_engrave`. `Run.incisions` (3 posti), `Run.alloys` (coppie VICINE, `Incisions.alloys_of`, chiave alfabetica
  "a+b"), salvati nella discesa; niente nella Sfinge. 8 incisioni (leone, acqua, occhio, sole, scarabeo, serpente, falco,
  loto) e 12 leghe (`ALLOYS_IT` con nome, testo, indizio). Agganci: `Run.player_hit` (× `Incisions.hit_mult`),
  `Run.after_player_hit` (`Incisions.after_hit`, anche se il nemico è morto), `Run.roll_crit` (`last_crit_frame`),
  `khopesh_crit_chance` (+Sole), `move_mult` (Volo dell'anima), player `_swing`/`_flail_swing` (portata del Falco, colpo
  finale `Incisions.mark_finisher()` a fotogramma), frecce (`arrow.finisher` ogni terza, `bow_count`), `_start_dash`
  (`Incisions.start_trail`), `game._on_enemy_killed` (`Incisions.on_kill`), `weapon_art._hit` (`Run.art_striking`).
  Nodi interni: `Pool`, `Dart` (dritto, muri lo fermano), `Trail`, `Manager` (veleno a tick e Fiore del Nilo; uno in game).
  Acqua = una pozza ogni 5 colpi, Occhio = un dardo ogni 4 (3 col Falco), contano anche le frecce senza effetti.
  *Registro della bottega* nell'altare del Cortile (`armory._registry_section`): `Meta.alloys_found`, 5 lapislazzuli a lega
  nuova, 30 a registro completo (`Meta.alloys_done`). HUD: placca di bronzo con i tre posti e un tratto d'oro tra due segni
  in lega (`hud_bars._incision_plate`). Prova `tools/dev/ptahsmoke.gd` (nel controllo d'avvio). Bot: prendono il martello
  (+1,4), il risultato ha `incisions` e `alloys`. `DUAT_INC=a,b,c` per le prove (tre incisioni dall'inizio).
  *Misura* (Wernes da zero, un veterano per arma, 3 incisioni e 2 leghe dalla stanza 1): base 21,3 danni/s, stanza 7,2.
  Prima versione +18/+37% e due discese fino a Sokar/Banco → ritocchi: Leone 30%, Balzo 1,45, dardo 30% (esplosione
  35%, trapassa al massimo 2), Sole +6%, Falco +15%, Loto 0,25 s, Mattino 10%/30%. Dopo: sole-occhio-falco +20%,
  falco-leone-sole +8%, acqua-serpente-scarabeo +18%, falco-loto-sole +8% (stanza media 7,2-9). Nel gioco vero i 3 posti
  pieni arrivano solo in Sokar (max 2 incudini per regione).
- *Emblemi* (`scripts/door_emblem.gd`, class_name `DoorEmblem`): davanti alle porte una stele col simbolo (disco di Ra,
  udjat, sciacallo, leonessa, luna di Thoth, gatta, fauci di Sobek, trono di Iside, casa di Nefti, piuma di Shu, scettro di
  Set, Ka, ankh della cura, gemma, barca, fauci del boss, ureo del guardiano, akhet, martello); le ricompense a terra hanno
  il medaglione (`draw_medal`). Colore unico in `DoorEmblem.color_of`. Nome della porta nord sotto la stele.
- *Ricompense*: `room_builder.reward_spot()` (centro della stanza o il punto libero più vicino; se no accanto all'eroe;
  mai più `free_spot()` lontano).

**Blocco 26c (22/11/2026) – economia, bilancia nascosta, riepilogo finale**.
- *Lacrime*: `Meta.claim_boss` dà UN gradino a vittoria (il primo mancante permesso dal Peso; prima tutti insieme:
  +9 con Apopi), `Meta.next_tear_tier`; Am-heh 1, Aker 2, Apopi 3 a gradino. *Ka*: `Weights.KA_PER_WEIGHT` 0,05 (era
  0,10), `SOKAR_KA` 1,1 (1,25), `APEP_KA` 1,2 (1,5), `Enemy.KA_DROP_CHANCE` 0,3 (0,4): circa −55% di Ka a discesa.
- *Bilancia nascosta* (**SEGRETA per scelta del proprietario: mai nei testi del gioco né nell'HUD**; `run.gd`
  `HIDDEN_*`, `power_points`, `power_excess`, `hidden_hp(big)`, `hidden_dmg`): punti di potere = 1 a dono (1,5 doppi,
  pesanti, rari), +0,5 a livello in più, 1 a incisione, 1 a lega; eccesso = punti − 0,8 × profondità − 1. Nemici normali
  +2% vita e +1% danni a punto (tetti 25% e 12%: `Enemy._hidden_scale` differito dopo i `_ready`, `player.take_damage`
  solo se `attacker` è un Enemy non `_big()`); boss e guardiani metà della vita, niente danni. Non vale nella Sfinge.
- *Porta del martello*: 15% +5% a scelta, e sicura dalla stanza 6 se nella regione non è ancora uscita (`DOOR_SURE_ROOM`).
- *Riepilogo della vittoria*: velo scuro dietro il testo, HUD spento (`hud_bars` esce se `game.finished`), dati in tre
  righe con spazi non divisibili (`_end_run_summary`), testo delle Lacrime generico (`_victory_boss`).
- Il CSV delle traduzioni va scritto con `lineterminator='\n'` (con `csv.writer` di default diventa `\r\n` e il diff esplode).

**Blocco 27 (22/11/2026) – addestramento completo e porta per rifarlo**.
- *Passi* (`scripts/tutorial.gd`, `STEPS` 10): cammino, combo, attacco caricato (avanza quando riparte `player.charge_cd`),
  scatto e colpo in corsa, Occhio, Arte (avanza quando riparte `player.art_cd`), Ka, lapislazzuli (raccolta finta: niente
  pietre vere), Lacrime di Iside (solo da leggere: attacco/interagisci o 14 s, `INFO_TIME`), porte (con le steli). Comandi
  nuovi in `ctl()`: charge, art, next; sul telefono "il pulsante d'attacco" (non più KHOPESH).
- *Porta della Sala* (`hub.gd` `TRAIN_X` 240, tra gli stendardi di Thoth e Horus; `_training_door()` = opzione
  `Meta.options.tut_door` (di base sì) e almeno una discesa fatta; `_draw_training_door` in HubFront, nome «Addestramento»):
  `Run.tutorial_replay` → game.gd parte con la stanza `tutorial`; porta sud `hub_back` (torna alla Sala, `Run.from_training`,
  nessuna discesa contata) subito, porta nord `tutorial_end` all'ultimo passo. «Salta» nel rifatto porta all'ultimo passo.
  Rifatto: niente Ka. Opzione «Porta dell'addestramento» in `options_menu.gd` (`tut_door`). Steli: `hub_back` = sciacallo,
  `tutorial_end` = akhet. Prova `tools/dev/tutsmoke.gd` nel controllo d'avvio.

**Blocco 28 (28/11/2026) – Ka per chi cade presto, Sfinge coi bot**. *Ka*: `Enemy.KA_DROP_CHANCE` 0,4 (era 0,3), stanza
col Ka `game.ROOM_KA` 30 (era 25), **Ka del cammino** a fine discesa (`game.PATH_KA` 3 per piano superato, dimezzato dalla
Piuma come il resto; nel riepilogo «Ka raccolto N + M del cammino»). Learners 15×8: livelli del Libro alla discesa 4 1,3
(prima 0,6), alla 7 3,2 (prima 2,1). *Sfinge coi bot* (28 prove): casual ondate 5-14 (mediana 9), veterani 9-24
(mediana 17,5, sigilli 34), veterani con Pietra Dura+Sciame+Primo Sangue mediana 11 ma più punti; lancia la più debole
(5-10), arco il migliore (14-24); l'Ombra di Ieri (ondata 10) e mummie/scarabei/cobra le prime cause.

**Blocco 28 B (28/11/2026, carta bianca) – Shezmu, Anubi, Banco, lancia, Favore**.
- *Shezmu* (`shezmu.gd`, `scenes/shezmu.tscn`): vita 560 (era 460), danni +~20% (mannaia 13, torchio 18, vino 12, carica 17,
  balzo 18, vaso 12), coi dannati tira ogni 1,8 s (`SHOT_EVERY`, furia 1,3) e le piastre continuano ogni 4,5 s
  (`PLATE_EVERY_ALOOF`), mosse legate dal 50% (`CHAIN_AT`). Bot: da solo 15/18 (con 20 doni, ~85 s); Banco intero con
  17 doni: 5 su 12 cadono da Shezmu, 7 passano, 3 arrivano ad Apopi, **1 vittoria della regione** (la prima). Provati anche
  600 vita (8/12 morti da lui: troppo) e 520 (10/11 lo passano: troppo poco).
- *Anubi* (stessi id, effetti nuovi): `anubi_jackal` **Sentenza dello Sciacallo** (normali sotto il 15% muoiono al colpo,
  élite sotto il 7,5%, mai boss e guardiani; prezzo −5% danni; in `Run.after_player_hit`), `anubi_linen` **Imbalsamazione**
  (una volta per stanza, colpo mortale → 4 s di bende intoccabile, `player.embalm_t`; abbatti un nemico → torni col 20%,
  `player.on_enemy_killed` chiamato da `game._on_enemy_killed`; se no `_die_now()`; `Run.embalm_used`), `anubi_tribute`
  **Pesatura del Cuore** (stanza senza colpi: +12 Ka in `Run.room_done` e scudo 6 nella stanza dopo, `Run.weigh_shield`,
  segnale `Run.weighed`). **Custode della Necropoli** tolto dalle offerte (`Boons.RETIRED`, resta per i salvataggi).
- *Banco, una regola per stanza*: niente pozze di Isfet fisse in nessun tipo (pozze solo da serpi, vino e stanza «pozze»),
  spire solo dalla stanza 5-6 e una sola; Divoratore di luce solo nella «barca», Portatore del velo solo tra i «pali»
  (`game.UNIQUE_ROOM`). Ora chi arriva a Shezmu ci arriva sano.
- *Lancia*: più portata, non più danni (affondi 58 px, spazzata 50 px e 240°). Bot (6 veterani, 6 casual): veterani stanze
  3-6, casual 3-6: ancora tra le più deboli coi bot.
- *Favore della Sfinge*: 300 sigilli (era 450).

**Blocco 28 C (29/11/2026) – lancia rifatta, Anubi a rotazione, serdab che respira, progetto della regione 4**.
- *Lancia* (`player.gd` `SPEAR`, `THRUST_HALF` 12, `TIP_FROM` 0,6, `TIP_MULT` 1,4, `SHAFT_MULT` 0,8, `TIP_KNOCK` 150): due
  **affondi in linea** da 66 px che trapassano la fila (prova a striscia nel ciclo dei colpi di `_swing`, variabile `thrust`):
  la **punta** (ultimo 40%) fa ×1,4 e respinge, scritta PUNTA; il fusto ×0,8. Terzo colpo = **Turbine** 360°, r 54, ×1,6,
  spinta 230 (`sweep`, anello di polvere). Lancia lanciata: **tenendo premuto attacco** si richiama (`thrown_spear.recall`,
  ritorno ×1,35). Testi in weapons.gd, sphinx_trial.gd `_moves3`, Colpo di Coda e Khonsu ora parlano del turbine.
  Bot (8 veterani per arma, stessi semi): lancia stanze 5-8 (media 6,4, 22 danni/s) contro khopesh 5-9 (6,6, 22,6);
  Sfinge con la lancia ondate 10-20 (prima 5-10).
- *Anubi*: 13 doni (9 + `anubi_feast` Banchetto Funebre, `anubi_dread` Terrore della Necropoli, `anubi_granite` Cuore di
  Granito, `anubi_shroud` Sudario). **Rotazione**: `Boons.anubi_offers(owned, Meta.anubi_last)` sceglie 3 a caso evitando i
  tre della discesa prima (`Meta.anubi_last`, salvato). Effetti: Banchetto e Terrore in `player.on_enemy_killed(e)`, Sudario
  in `_start_dash` (invuln_t), Granito in `add_boon` e `move_mult`.
- *Serdab* (`serdab.gd`): il muro «respira» ogni 7-11 s (`BREATH_MIN/MAX`): rumore sordo posizionale (`amheh_land` con
  `Sfx.play_at`), scroscio di polvere, tremito e luce dorata che filtra dalla crepa (`glow_k`); polvere da 120 px. Se resta
  murato `Meta.serdab_missed` +1 (`_exit_tree`), aperto `Meta.serdab_opened`; Anubi lo accenna una volta (`serdab0`).
- *Regione 4*: solo progetto in `docs/regione4.md` (Sala delle Due Verità, Peso del Cuore e 42 leggi, Tribunale dei Tre,
  Ammit in quattro fasi). **Da approvare col proprietario prima di scrivere codice.**

**Blocco 29 (29/11/2026) – REGIONE 4, la Sala delle Due Verità (la dodicesima ora, il finale)**. Approvata dal
proprietario («regole tutte sue, anche particolari e difficili», tre guardiani complicati, Ammit «tosta come il boss di
un souls»). Progetto in `docs/regione4.md`. **Numeri NON misurati coi bot** (solo la prova automatica): da tarare di notte.
- *Base* (`run.gd`): `HALL_READY`, `max_region()` 4, `in_hall()`/`in_apep()`, `HALL_DAMAGE` 1,75, `HALL_KA` 1,25, `HALL_HP`
  0,62 (la curva delle regioni qui sarebbe 6,3 → 10,6), élite 20% +2% fino al 35%, ondate ×1,3 (come il Banco). Dopo Apopi
  la porta «region» (`_apep_defeated` non chiude più la discesa). Molti `region >= 3` di game.gd ora sono `== 3`.
  `DUAT_START_REGION=4` per le prove. Musica nuova (Kevin MacLeod, CC BY 4.0, dal repo `Sayshal/minstrel-packs-music-01`):
  `room_r4` Rites, `guard_r4` Unholy Knight, `boss_r4` Failing Defense, `boss_r4b` Crossing the Chasm (fasi 3-4),
  `rest_r4` Ossuary 6 - Air (sosta); crediti aggiornati.
- *Sosta*: **il Lago dei Giusti** = stanza `oasis` con `Run.region >= 4` (`Maat.paint_rest`: l'acqua che arde d'oro),
  statua di **Ma'at** (`Oasis.Statue.maat`, `Oasis.MAAT_LINES` in ordine: leggi, Tribunale, Ammit), Mahaf
  `Oasis.MAHAF_LINES_3` (id `mahaf_giusti_N`, l'addio), Traghettatore della Sala `ferryman.gd` `LINES_HALL`.
- *Peso del cuore e leggi* (`scripts/maat.gd`, class_name `Maat`): `Run.heart` 0-10, `Run.add_heart(d, why)` → segnale
  `heart_changed` (game `_on_heart_changed`: scritta, suono, scossa). Danni subiti ×(1 + 0,04 × peso) in `damage_taken_mult`.
  Sei leggi a rotazione (`Run.LAWS`, `Run.next_law()`, `DUAT_LAW`), banner all'ingresso col nome del giudice
  (`Maat.LAW_TEXT`): **debole** (anime innocenti `scripts/innocent.gd`: colpirle +1; la mira assistita, l'Occhio, i rimbalzi,
  gli spiriti e il Geroglifo le ignorano), **pianto** (più di 3 colpi subiti, via `Run.on_player_hurt`), **attesa**
  (finisci entro 48 s + 2/stanza: −1), **fuga** (dal sesto scatto, max 2 a stanza, via `player._start_dash`), **fiamma**
  (`Maat.Brazier`: i nemici entro 46 px la consumano, tu la ravvivi), **soglia** (`Maat.Threshold`: 1 s fermo sopra).
  Nodo `Maat.Laws` (gruppo `hall_laws`) creato da `room_builder._place_hall`; `finish()` a stanza ripulita: due stanze
  pulite di fila −1. HUD: `Maat.draw_hud` (bilancia col cuore e la piuma + riga della legge) chiamata da hud_bars.
  Pavimenti `Maat.paint_hall_floor` (calcare, basalto, corsia a scacchi), pareti chiare e fregio rosso/oro.
- *Nemici* (`HALL_KINDS`): **Assessore** `assessor` (anello che si stringe verso di lui: fuori sei salvo, dentro lo
  attraversi con lo scatto), **Cucciolo di Ammit** `ammit_pup` (balzo in linea, gruppo `ammit_pups`), **Babbuino scriba**
  `scribe` (4 geroglifi con le tacche 1-4 che esplodono in ordine, `Scribe.Glyph`), **Custode delle porte** `arit` (guardia:
  davanti para e risponde, i pesanti la spezzano; combo di tre; poi scoperto ×1,3; `blocks()` per le frecce).
- *Guardiano – il Tribunale dei Tre* (`scripts/judge.gd`, `scripts/tribunal.gd` class_name `Tribunal`, arena `tribunal`,
  `game._start_tribunal`): Hept-shet (raggio, fiamme), Set-qesu (balzo + onda ad anello, spazzata), Am-khaibit (svanisce e
  riappare alle spalle, tre ombre). Vita 300 × curva ciascuno, una barra (boss_group). **Solo chi tiene la piuma si ferisce**
  (gli altri l'8%); la piuma passa ogni 9 s o quando chi la tiene perde un terzo della vita. Fasi per giudici vivi: 3 = un
  attacco alla volta, 2 = il trono del caduto colpisce ogni 7 s e i vivi legano due mosse, 1 = l'ultimo prende la piuma per
  sempre e tutte le mosse (`fury`). Premio 8-9 lapis, `Meta.tribunal_wins`.
- *Boss – Ammit, la Divoratrice* (`scripts/ammit.gd` riscritto, scena `ammit.tscn` 3600, arena `judgment`): fase 1 la
  Pesatura (corazza 15%; punti di piuma con la **schivata perfetta** = scattare dentro un suo colpo grande, o spezzando i
  **cuori** che sputa, `Ammit.Heart`; 3 punti = 6 s vulnerabile; cuore leggero ≤ 2: 1 punto la prima volta, poi 2), fase 2
  la Fame (acqua nera `Ammit.BlackWater` che rallenta, tuffo/ombra/eruzione e poi esposta ×1,25, corazza 0,6, cuccioli che
  divora per guarire, **risposta all'arma** in `_walk`/`_choose`), fase 3 le Due Verità (una falsa senza ombra che non si
  ferisce, scambio ogni 10 s, metà arena chiara e metà scura, tornano due anime innocenti), fase 4 il Nome (intoccabile,
  12-22 s di sopravvivenza secondo il peso del cuore, poi **in ginocchio** 8 s a ×2,5; se resiste ci riprova, più breve).
  La vita non scende sotto la soglia di fase prima del cambio. Vittoria: `_ammit_defeated` (il sole sorge, 16-18 lapis,
  Lacrime `claim_boss("ammit", 4)`, `Meta.devourer_wins`). **Attenzione**: `Meta.ammit_wins` resta il contatore di Am-heh
  (nome storico).
- *Storia*: Ricordo VI «Il mio nome» (prima persona: lo scriba era Neferhat, il re è Akhet; restituisce il nome di Ra),
  Anubi `hall0`, `hall1`, `ammit_fin` («Bentornato, Akhet»), morte regione 4 in `death_table()`, nomi in `KILLER_NAMES`.
- *Prove*: `tools/dev/hallsmoke.gd` nel controllo d'avvio (sei leggi, Tribunale nelle tre fasi, Ammit nelle quattro fasi
  fino alla vittoria). Bot: sanno di anime, cuori, piuma, falsa e troni (`_target_weight`, `Tribunal.bot_escape`), salti
  `DUAT_START_REGION=4 DUAT_SKIP=guardian|ammit|sokar` (27/31/24 doni). Non conoscono ancora le leggi.

**Prova grossa coi bot (28/11/2026, nessun valore del gioco cambiato)**. Bot: `_target_weight` (dannati, velo, Divoratore,
uova e nemici con le scaglie chiuse vengono dopo), schivano piastre, torchio e vasi di Shezmu, nei salti col `DUAT_SKIP`
della regione 3 prendono la vita che avrebbero. `DUAT_NOCHAOS=1` spegne il caos (solo per le prove). **Attenzione**: coi
`DUAT_SKIP` il guardiano battuto dà `result` = "cleared", non "win" (contarli entrambi: l'errore ha fatto credere Shezmu 0/12).
Dati: Shezmu da solo 16/18 (bot nuovi); Apopi da solo 1/12 col 2-56% rimasto in 95-206 s; Banco intero con 17 doni 0/24
(11 muoiono da Shezmu arrivando feriti). Learners 30×15 (383 discese): stanza media 6,4 (curva 5,2 → 7,5), Ka raccolto
39 a discesa, Am-heh 22 tentativi e 0 vittorie (rimasto 0-56%, mediana ~0,3), abbandoni casual 83-100%, uccisori Serpente
110, coccodrillo 57, mummia 51, cobra 40; morti soprattutto alle stanze 5-7; doni peggiori tutti di Anubi. Caos acceso/spento
(72 partite): costa ~0,5 stanze, non è lui il muro.

**Blocco 28 D (29/11/2026) – HUD, tetto alle cure, Sekhem, economia del Ka** (dopo una partita del proprietario: «nelle
stanze non muoio mai, sempre a vita piena»; «il Sekhem si ricarica troppo in fretta»; «la merce costa troppo poco»).
- *HUD*: la barra di boss e guardiani non va più sopra il riquadro e le sue icone (`hud_bars.left_edge`: se al centro non
  c'è posto si sposta a destra e si stringe; nome centrato sulla barra). Nomi delle porte di lato (`door.gd`) allineati verso
  la stanza (a ovest «Martello di Ptah» finiva oltre il muro).
- *Tetto alle cure* (`player.heal(amount, capped := true)`, `Run.HEAL_BUDGET` 0,22 della vita massima per stanza,
  `Run.HEAL_OVER` 0,25, `Run.heal_room` azzerato in `start_room`): oltre il tetto le cure dei doni/effetti rendono un quarto e
  il numero è grigio. Cure piene (`false`): stanza della cura, Traghettatore, fonte delle soste, serdab. Niente tetto nella
  Sfinge. Scelta mia: **visibile** (numero grigio), non nascosto.
- *Sekhem*: `Enemy.SEKHEM_FROM_HIT` 0,08 (era 0,15) dai danni fatti; dai danni subiti invariato.
- *Ka*: `Enemy.KA_DROP_CHANCE` 0,3 (torna come prima del blocco 28; il Ka del cammino resta per la meta). Traghettatore
  35/70/55 (Hathor 70) × `game.SHOP_REGION` [1; 1,4; 1,8; 2,2]. Battuta di Mahaf sui prezzi aggiornata.
- **Non misurato coi bot**. Di notte, se il proprietario lo chiede: armi ed evoluzioni, poi nerf dell'eroe e nemici più
  pericolosi coi numeri.

**Blocco 28 E (29/11/2026, sera)**: Tesoro della Sfinge, si compra SOLO col tasto «Compra» (più grande sul telefono; la riga
mostra e basta, col pad la riga porta il fuoco sul tasto): prima il doppio tocco sulla riga comprava, e la prima riga era già
selezionata (bastava un tocco). Bot: `DUAT_EVO=0-3` forza l'evoluzione dell'arma.
*Prova a metà (36 partite di veterani, dopo il blocco 28 D)*: Wernes da zero, 2 per arma a evo 0 e 2 a evo 3: tutti morti
tra le stanze 5 e 9, nessuno ad Am-heh; stanza media evo 0 7,1, evo 3 6,5 (l'evo 3 alza i danni/s del 5-40%, la lancia di
più, ma non la sopravvivenza); evo 0 per arma: arco 9-8, flagello 9-8, lancia 8-6, artigli 7-7, khopesh 6-6, scettro 5-6.
Uccisori in Wernes: cobra 7, coccodrillo 6, mummia 3, Serpente 3, trappole 3. I bot curano poco (0-54 a partita): il tetto
alle cure non li tocca. Sokar intera (12 doni): stanze 6-8, una ad Aker (52% rimasto). Banco (17 doni): 2 muoiono da
Shezmu (3% e 38% rimasto), 2 arrivano ad Apopi (37-54%). Sala delle Due Verità (24 doni): stanze 1-5, il **Custode delle
porte** (`arit`) è il primo uccisore in tutte e 4 (40-72 danni; i bot non conoscono la guardia). Nessun valore cambiato.

## Regola delle regioni (vale per ogni regione futura)
La vita dei nemici segue `Run.region_hp_curve(regione, stanza)`: Wernes parte da 1,00 e sale di 0,06 a stanza (1,54 alla
decima); **ogni regione parte dall'ultima stanza della precedente +15% e sale con un passo doppio** di quella prima
(Sokar 1,77 → 2,85, passo 0,12; una terza regione partirebbe da ≈3,28 con passo 0,24). Ogni regione ha anche il suo
moltiplicatore dei danni subiti (Sokar ×1,25), ondate più piene ed élite più frequenti. I mini boss prendono la curva
(tarare la loro vita di base); i boss no (vita fissa nella scena, tarata sui doni con cui si arriva).

## Prossimi passi (in ordine)
1. ~~Serket~~ e ~~Aker~~ fatti; ~~storia di Sokar~~ fatta (ottobre 2026).
2. **Seconda regione più dura (concordato col proprietario, in corso)**:
   - ~~Base~~ (rivista nel blocco 3 F): curva della vita `Run.region_hp_curve`, `SOKAR_DAMAGE` ×1,25,
     `SOKAR_KA` ×1,25 (lapis invariati: "non esageriamo"), ondate ×1,3 (più nemici, NON una terza ondata),
     élite dalla prima stanza (14% +2%/stanza, fino al 32%; mummia, guardiano, avvoltoio, sciacallo, lanciatore),
     trappole come due stanze più avanti (`Run.trap_depth`). Boss: Serket 560 (≈1260 con la curva; 5 scorpioni vivi),
     Aker 1700 (leoni 425, rinascita 210). Am-heh invariato. `SOKAR_READY = true`.
   - ~~Oasi della quarta ora~~ (`scripts/oasis.gd`, stanza "oasis" tra Wernes e Sokar, non conta come stanza):
     fonte (+25% vita, una volta), altare di Imhotep (cambia amuleto tra i forgiati, solo per la discesa),
     statua di Sokar che parla, Mahaf con il negozio, porta "desert". Prova: `oasisshot`.
   - ~~Fiumi di sabbia nera, lastre che crollano, statue-falco~~ (blocco 3 A), ~~4 nemici nuovi~~ (lanciatore, sacerdote di
     Sokar, scarabeo di Khepri, Miraggio: blocco 3 B), ~~ondate con limiti~~ (C), ~~Nefti~~ (dea del lifesteal, D),
     ~~dialoghi aulici~~ (E), ~~apertura e curva di difficoltà~~ (F).
   - ~~Shu~~ (blocco 4): il dio dell'aria, spinte e schianti.
   - Le prove le fa il proprietario giocando: raccogliere le sue impressioni su Sokar (durezza della curva, Serket,
     Aker, nemici nuovi) e ritarare. Mega test con i bot solo se lo chiede, di notte.
3. Raccogliere le impressioni su arco e flagello (danni, tiro carico, aggancio del pastorale, mira automatica col mouse)
   e ritarare; aspetti in più per arco e flagello.
4. Raccogliere le impressioni sulla Sfinge (durezza delle ondate e dei guardiani, enigmi, premi) e ritarare.
5. **Sala delle Due Verità** (blocco 29): misura notturna coi bot (Tribunale ~15-20% al primo tentativo con 16-18 doni,
   Ammit 3-5% con 20+ doni), impressioni del proprietario sulle leggi (stress?) e su Ammit; insegnare le leggi ai bot.
6. **Banco di Apopi e armi nuove** (blocchi 21 e 22: luce di Ra, scaglie, tipi di stanza, Apopi a legature e Shezmu coi dannati NON misurati; i bot vanno istruiti su luce e scaglie prima di misurare, di notte): raccogliere le impressioni (durezza, leggibilità di Shezmu e Apopi, buio), misurare coi
   bot, ritarare; confermare il nome della regina; battute degli dèi per artigli e scettro; poi la tappa 4 (Ammit, il finale).
6. **Arte dell'arma ed evoluzioni** (blocco 23): impressioni del proprietario (ricarica 9 s giusta? AoE troppo forte o
   debole? costi delle evoluzioni), insegnare l'Arte ai bot, poi misurare.
7. **Incisioni di Ptah** (blocco 26): impressioni del proprietario (frequenza della porta, forza delle leghe), poi
   misura coi bot; eventuali battute di Neith e Anubi sulle leghe.
8. Dopo: abbellimenti del Cortile (armeria); pagina itch.io e modulo feedback (il proprietario fornisce `FEEDBACK_URL`);
   se segnalato, lo stesso fix dello scorrimento col pad (`_settle_entries` in casa.gd) in altre finestre.

## Dati dei test (per confronto)
Learners 40×25 (629 partite): il Serpente era il muro (30/40 abbandoni, 13 mai battuto), coccodrillo 2° killer.
Dopo i fix (40×12, prime 12 partite): mai battuto il Serpente 13→10, morti da coccodrillo 102→63, abbandoni 13→14 (non migliorati → Piuma offerta da Anubi).

Mega test (27/10/2026, Sokar aperta, versione con ponte e nemici alleggeriti), learners 40×20 = 584 discese:
battono il Serpente 80%, Am-heh 12% dei tester (18 vittorie su 34 scontri), abbandonano 70% (mediana dopo 13 discese).
Killer: Serpente 201, coccodrillo 108, mummia 82, scarabeo 59. Sokar: 18 discese, 15 vittorie complete (campione
piccolo: 12 di due tester "prudenti"). Boss mirati (30 partite, forza giusta): Serpente 21/30, Serket 17/30, Am-heh 7/30,
Aker 8/30; per i bravi il raggio dell'alba è la prima fonte di danni.
Difficoltà massima (tutti i Pesi, peso 14): 40 partite intere e prova di carico (`stressshot`), zero crash.
Prestazioni (logica+fisica, server): stanza normale ~5 ms, boss 2-3 ms; ~0,1 ms per corpo nel motore; disegno su
telefono non misurabile qui (stanza piena ~800 chiamate di disegno). Caccia agli stalli (`DUAT_STALL=150`): 0 da nemici.

Armi × regioni (2/11/2026, bot senza meta-progressione, salvataggio vuoto): Wernes veterani (12 a testa) oltre il
Serpente: khopesh 6, lancia 2, arco 12, flagello 9; Am-heh battuto: arco 2, flagello 2, gli altri 0. Danni/s: arco 22,9,
gli altri ~17. Sokar con 12 doni (8 a testa): nessuno arriva ad Aker; stanza media khopesh 3,4, lancia 3,6, arco 6,6,
flagello 4,4. Attacco caricato del khopesh quasi mai usato dai bot (2-4 a partita). I bot giocano meglio a distanza:
parte del vantaggio dell'arco è dei bot.

Documenti: `README.md` (panoramica e sistemi), `docs/storia.md` (storia e personaggi), `CHANGELOG.md`.
