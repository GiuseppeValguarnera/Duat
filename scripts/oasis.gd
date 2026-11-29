class_name Oasis
extends RefCounted
## L'Oasi della quarta ora: la sosta tra Wernes e il deserto di Sokar. Una sola stanza, di notte,
## senza nemici. Qui la discesa si ferma un momento: la fonte guarisce un poco (una volta sola),
## l'altare di Imhotep permette di cambiare amuleto, la statua di Sokar parla e Mahaf, che qui non
## vende nulla, parla del viaggio ed è lui a portarti con la barca nella terra di Sokar. Con la
## Seconda Barca (grazia degli dèi, favors.gd) sull'acqua ne aspetta un'altra: scambia un dono.

const STARS := Color(0.85, 0.92, 1.0)

const SOKAR_LINES := [
	"«Io dimoro nel sepolto. Ciò che discende fin qui non si perde: muta forma, come il seme sotto la sabbia.»",
	"«Nella quarta ora il sole attraversa il mio corpo e non vi porta luce. Anche la luce, per rinascere, ha bisogno del buio.»",
	"«Hai varcato l'acqua, ora varchi la terra. Dopo la terra non resta che il cielo.»",
	"«Chi cammina verso l'orizzonte porta con sé la propria alba. Custodiscila: qui nessuno potrà dartene un'altra.»",
	"«Le acque ti hanno ricordato. La sabbia ti metterà alla prova. Quale delle due sia più clemente, lo dirà la fine del viaggio.»",
]


## La Grotta di Mehen (la sesta ora, tra Sokar e il Banco di Apopi): la stessa sosta dell'Oasi, in un
## altro luogo. Mehen è il serpente BUONO, «l'Avvolgente», che ogni notte arrotola le sue spire attorno
## alla cabina di Ra per proteggerlo: l'ultimo riparo prima del serpente che non lo è.
const MEHEN_LINES := [
	"«Io sono Mehen, l'Avvolgente. Le mie spire stanno attorno al dio perché nulla lo tocchi. Oltre questa grotta c'è un altro serpente. Non confonderci.»",
	"«Apopi non ha occhi per vedere: ha occhi per addormentare. Non restare mai fermo davanti alla sua testa.»",
	"«Nessuno lo ha mai ucciso. Serket lo lega, e i nodi tengono una notte. Cerca i suoi pali sul banco di sabbia: lì il serpente si impiglia.»",
	"«Quando beve il fiume, non fuggire dritto: la corrente è più forte di te. Di lato, piccolo scriba. Sempre di lato.»",
	"«Le sue scaglie non si aprono. Colpiscilo quando è legato. Ma il nodo di Serket tiene poco: quando la corda si sfilaccia, allontanati e cerca un altro palo.»",
	"«Io avvolgo per custodire, lui per stringere. Quando vedrai le sue spire chiudersi in cerchio, cerca il varco: c'è sempre.»",
	"«I suoi figli portano scaglie come le sue. Le apre solo la luce di Ra, quando il fascio attraversa la caverna. Aspettala, e colpisci chi ne è toccato: hai tre respiri.»",
	"«Dove vedi tre pali attorno a un cerchio, impara: porta lì chi ha le scaglie. Così si lega un serpente piccolo. Quello grande si lega allo stesso modo.»",
	"«C'è chi inghiotte la luce e chi le stende sopra un velo. Abbatti loro per primi, piccolo scriba, o colpirai la pietra.»",
]
const MAHAF_LINES_2 := [
	"«La sesta ora. Il punto più basso. Da qui il Fiume non scende più: risale. Se ci arrivi.»",
	"«Quel serpente lì è buono. Lo so, è difficile fidarsi. Ma ha tenuto in vita un dio per più notti di quante io ne abbia remate.»",
	"«Bevi. È acqua di Nun, quella che c'era prima di tutto. Non ha sapore perché il sapore è venuto dopo.»",
	"«Oltre c'è il banco di sabbia. Io ti porto fin dove l'acqua è acqua. Dove diventa nera, la barca la spingi tu.»",
]


## Il Lago dei Giusti (la dodicesima ora, prima della Sala delle Due Verità, blocco 29): l'acqua arde ma brucia
## solo i colpevoli. Qui parla Ma'at, la dea della giustizia: spiega le leggi dei giudici e Ammit.
const MAAT_LINES := [
	"«Io sono Ma'at, la misura. Nella Sala ogni giudice ha una legge. Non ti chiedono di essere buono: ti chiedono di essere esatto.»",
	"«Il tuo cuore andrà sulla bilancia, contro la mia piuma. Ogni legge che infrangi è un granello. I granelli si sommano, e i giudici colpiscono più forte chi pesa.»",
	"«Due sale senza colpa e la bilancia dimentica un granello. Non è perdono. È misura.»",
	"«Il Tribunale dei Tre tiene una sola piuma. Solo chi la regge può essere ferito. Guarda la piuma, non la spada.»",
	"«Ammit non odia nessuno. Mangia ciò che pesa. Finché la bilancia non pende dalla tua parte, i tuoi colpi le scivolano addosso come pioggia sul granito.»",
	"«Quando Ammit si scaglia, non fuggire lontano: passale attraverso all'ultimo istante. La bilancia ama chi non trema.»",
	"«Lei sputa i cuori dei dannati sul pavimento e poi li riprende. Spezzali prima: ogni cuore che le togli è un granello sulla tua piuma.»",
	"«Quando l'acqua nera sale, Ammit si nasconde e divora. Non lasciarle i suoi cuccioli: se li mangia, guarisce.»",
	"«Alla fine la vedrai due volte. Una è vera e una è una menzogna. La menzogna non ha ombra.»",
	"«E quando starà per cadere proverà a mangiare il tuo cuore. Resisti. Più il cuore è leggero, più breve sarà la notte.»",
]
const MAHAF_LINES_3 := [
	"«La dodicesima ora. L'ultima. Da qui la mia barca non va oltre: davanti alla Sala si arriva a piedi. Lo hanno fatto tutti. Anche i re.»",
	"«Quest'acqua brucia i colpevoli. Tu ci hai messo le mani e non urli. Interessante.»",
	"«Ti ho portato per tutta la notte, e non mi hai mai detto il tuo nome. Forse non lo sai. Forse lo saprai di là.»",
	"«Quando un re moriva, ero io a portarlo qui. Uno, una volta, salì sulla mia barca senza volto. Mi pagò il doppio perché non facessi domande. Non le feci.»",
	"«Se vinci, non ci rivedremo. Il sole non ha bisogno di traghettatori. Non dirlo come se fosse una cosa triste.»",
]


## Mahaf nell'Oasi: non vende, racconta il viaggio. Le prime le dice in ordine, una per discesa
## finché non le ha dette tutte, poi a caso.
const MAHAF_LINES := [
	"«Qui la mia barca si ferma. Non per stanchezza: anche il Fiume, a quest'ora, trattiene il respiro prima della sabbia.»",
	"«Oltre quella duna l'acqua finisce. La barca la trascineranno, come trascinarono quella di Ra quando il dio era vecchio. Sali quando sei pronto.»",
	"«Ho portato re e ladri, scribi e sacerdoti. Ognuno credeva che il viaggio finisse all'altra riva. Nessuno ha mai chiesto dove finisce il Fiume.»",
	"«La quarta ora non ha luce, scriba. Ha solo strade. Io conosco quella che passa sopra la sabbia senza annegarvi.»",
	"«Bevi alla fonte, se vuoi. Ma non guardarti troppo a lungo nell'acqua: qui riflette quello che eri, non quello che sei.»",
	"«Ricorda: io guardo sempre indietro. Tu guarda avanti. Così, in due, non perderemo la strada.»",
]


## Il centro e i semiassi dello specchio d'acqua (a sinistra, sotto l'altare di Imhotep).
static func pool_center(r: Rect2, top: float) -> Vector2:
	return Vector2(r.size.x * 0.23, top + (r.size.y - top) * 0.6)


const POOL_RADII := Vector2(62.0, 30.0)


static func _oval(c: Vector2, rx: float, ry: float, n: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Il pavimento: sabbia scura sotto le stelle, l'acqua con il cielo riflesso, palme e giunchi.
static var no_palms := false          ## la Grotta di Mehen: sotto terra non crescono palme

static func paint(ci: CanvasItem, r: Rect2, top: float, wall: float) -> void:
	var floor_r := Rect2(wall, top, r.size.x - wall * 2.0, r.size.y - wall - top)
	ci.draw_rect(floor_r, Color(0.3, 0.27, 0.36))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	# dune basse, rischiarate dalla luna da un lato
	var yy := top + 8.0
	while yy < floor_r.end.y - 4.0:
		var pts := PackedVector2Array()
		var ph := rng.randf() * TAU
		var x := wall
		while x <= floor_r.end.x:
			pts.append(Vector2(x, yy + sin(x * 0.04 + ph) * 3.0))
			x += 8.0
		ci.draw_polyline(pts, Color(0.2, 0.18, 0.28, 0.55), 1.2)
		var hi := pts.duplicate()
		for i in range(hi.size()):
			hi[i] = hi[i] + Vector2(0, -1.5)
		ci.draw_polyline(hi, Color(0.55, 0.52, 0.66, 0.3), 1.0)
		yy += rng.randf_range(14.0, 22.0)
	for i in range(60):
		var p := Vector2(rng.randf_range(floor_r.position.x + 6, floor_r.end.x - 6), rng.randf_range(floor_r.position.y + 6, floor_r.end.y - 6))
		ci.draw_circle(p, rng.randf_range(0.7, 1.8), Color(0.18, 0.16, 0.24, 0.7))
	# lo specchio d'acqua: bordo di pietra, acqua scura, il cielo stellato riflesso
	var pc := pool_center(r, top)
	ci.draw_colored_polygon(_oval(pc + Vector2(2, 5), POOL_RADII.x + 8.0, POOL_RADII.y + 8.0), Color(0, 0, 0, 0.25))
	ci.draw_colored_polygon(_oval(pc, POOL_RADII.x + 7.0, POOL_RADII.y + 7.0), Color(0.16, 0.13, 0.17))
	ci.draw_colored_polygon(_oval(pc, POOL_RADII.x + 4.0, POOL_RADII.y + 4.0), Color(0.5, 0.45, 0.4))
	ci.draw_colored_polygon(_oval(pc, POOL_RADII.x, POOL_RADII.y), Color(0.06, 0.12, 0.26))
	ci.draw_colored_polygon(_oval(pc + Vector2(-6, -3), POOL_RADII.x * 0.72, POOL_RADII.y * 0.6), Color(0.08, 0.17, 0.34))
	for i in range(14):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 0.85
		ci.draw_circle(pc + Vector2(cos(a) * POOL_RADII.x * d, sin(a) * POOL_RADII.y * d), rng.randf_range(0.6, 1.3), Color(STARS, 0.8))
	var rim := _oval(pc, POOL_RADII.x + 1.0, POOL_RADII.y + 1.0, 40)
	rim.append(rim[0])
	ci.draw_polyline(rim, Color(0.22, 0.7, 0.68, 0.55), 1.4)
	# fiori di loto sull'acqua, aperti alla notte
	for lp in [Vector2(-30, -8), Vector2(22, 10), Vector2(38, -12)]:
		var q: Vector2 = pc + lp
		ci.draw_colored_polygon(_oval(q + Vector2(1, 1), 7.0, 3.5, 12), Color(0.08, 0.26, 0.18))
		ci.draw_colored_polygon(_oval(q, 6.5, 3.2, 12), Color(0.2, 0.48, 0.3))
		for k in range(5):
			var pa := -PI / 2.0 + (k - 2) * 0.45
			ci.draw_circle(q + Vector2(cos(pa) * 2.6, sin(pa) * 2.6 - 1.5), 1.6, Color(0.95, 0.7, 0.8))
		ci.draw_circle(q + Vector2(0, -1.5), 1.1, Color(0.98, 0.85, 0.4))
	# giunchi di papiro sul bordo
	for i in range(9):
		var a := PI * 0.1 + i * PI * 0.14 + rng.randf() * 0.1
		var base := pc + Vector2(cos(a) * (POOL_RADII.x + 5.0), -sin(a) * (POOL_RADII.y + 5.0))
		_reed(ci, base, rng)
	# palme: tre intorno all'acqua, una per angolo in fondo
	for p in [pc + Vector2(-82, -8), pc + Vector2(78, -34), Vector2(r.size.x - wall - 28.0, top + 120.0), Vector2(wall + 26.0, r.size.y - wall - 22.0)]:
		_palm(ci, p, rng)
	# due bracieri di pietra ai lati della porta (il fuoco è un nodo a parte: Flame)
	for b in brazier_spots(r, top):
		_brazier(ci, b)
	# la stuoia con i cuscini accanto all'acqua: qui si riposa
	var mat := Rect2(pc + Vector2(POOL_RADII.x - 6.0, POOL_RADII.y + 4.0), Vector2(46, 22))
	ci.draw_rect(mat.grow(1.0), Color(0.12, 0.08, 0.05))
	ci.draw_rect(mat, Color(0.62, 0.22, 0.16))
	for k in range(3):
		ci.draw_line(Vector2(mat.position.x, mat.position.y + 5.0 + k * 6.0), Vector2(mat.end.x, mat.position.y + 5.0 + k * 6.0), [Color(0.94, 0.72, 0.3), Color(0.2, 0.36, 0.8), Color(0.94, 0.72, 0.3)][k], 1.2)
	for cu in [Vector2(10, 7), Vector2(32, 12)]:
		ci.draw_colored_polygon(_oval(mat.position + cu, 7.5, 4.5, 14), Color(0.12, 0.08, 0.05))
		ci.draw_colored_polygon(_oval(mat.position + cu, 6.8, 3.8, 14), Color(0.2, 0.55, 0.55))
	# giare d'acqua e d'olio ai piedi della statua di Sokar
	for jp in [Vector2(r.size.x * 0.5 + 92.0, top + 60.0), Vector2(r.size.x * 0.5 + 100.0, top + 70.0), Vector2(r.size.x * 0.5 + 86.0, top + 72.0)]:
		_jar(ci, jp)


## La Grotta di Mehen: sopra il disegno dell'Oasi, la notte viola della sesta ora e le spire d'oro del
## serpente buono attorno alla fonte (l'acqua di Nun).
static func paint_mehen(ci: CanvasItem, r: Rect2, top: float, wall: float) -> void:
	no_palms = true
	paint(ci, r, top, wall)
	no_palms = false
	var floor_r := Rect2(wall, top, r.size.x - wall * 2.0, r.size.y - wall - top)
	ci.draw_rect(floor_r, Color(0.1, 0.04, 0.22, 0.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6606
	# stalattiti d'ombra lungo la parete e cristalli viola a terra
	for i in range(14):
		var x := rng.randf_range(floor_r.position.x + 8.0, floor_r.end.x - 8.0)
		var h := rng.randf_range(10.0, 26.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, top), Vector2(x + 5, top), Vector2(x, top + h)]), Color(0.06, 0.04, 0.1))
	for i in range(9):
		var c := Vector2(rng.randf_range(floor_r.position.x + 14.0, floor_r.end.x - 14.0), rng.randf_range(top + 40.0, floor_r.end.y - 10.0))
		if c.distance_to(pool_center(r, top)) < 90.0:
			continue
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-3, 0), c + Vector2(0, -9), c + Vector2(3, 0)]), Color(0.45, 0.25, 0.7))
		ci.draw_line(c + Vector2(0, -9), c + Vector2(-1, -2), Color(0.8, 0.65, 1.0), 1.0)
	# Mehen: due giri di spire d'oro e lapis attorno alla fonte, la testa a destra che veglia
	var pc := pool_center(r, top)
	for k in range(2):
		var rx := POOL_RADII.x + 12.0 + k * 11.0
		var ry := POOL_RADII.y + 9.0 + k * 8.0
		var ring := _oval(pc + Vector2(0, 2.0 * k), rx, ry, 44)
		ring.append(ring[0])
		ci.draw_polyline(ring, Color(0.1, 0.07, 0.04), 9.0)
		ci.draw_polyline(ring, Color(0.8, 0.6, 0.22), 6.5)
		for i in range(0, 44, 2):
			ci.draw_circle(ring[i], 1.5, Color(0.2, 0.36, 0.8))
		var hi := _oval(pc + Vector2(0, 2.0 * k - 2.0), rx, ry, 44)
		ci.draw_polyline(hi.slice(22, 44), Color(1.0, 0.9, 0.6, 0.5), 1.2)
	var hp := pc + Vector2(POOL_RADII.x + 30.0, -4.0)
	ci.draw_colored_polygon(_oval(hp, 9.5, 7.0, 14), Color(0.1, 0.07, 0.04))
	ci.draw_colored_polygon(_oval(hp, 8.5, 6.0, 14), Color(0.85, 0.66, 0.26))
	ci.draw_circle(hp + Vector2(2.5, -1.5), 1.6, Color(0.2, 0.75, 0.7))
	ci.draw_line(hp + Vector2(8, 1), hp + Vector2(13, 0), Color(0.75, 0.15, 0.15), 1.2)


## Dove stanno i bracieri accanto alla porta.
static func brazier_spots(r: Rect2, top: float) -> Array:
	return [Vector2(r.size.x * 0.5 - 70.0, top + 26.0), Vector2(r.size.x * 0.5 + 70.0, top + 26.0)]


static func _jar(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_colored_polygon(_oval(p + Vector2(2, 6), 6.0, 2.5, 12), Color(0, 0, 0, 0.3))
	ci.draw_colored_polygon(_oval(p, 6.0, 7.5, 14), Color(0.12, 0.08, 0.05))
	ci.draw_colored_polygon(_oval(p, 5.2, 6.7, 14), Color(0.62, 0.36, 0.22))
	ci.draw_rect(Rect2(p.x - 2.5, p.y - 10.0, 5, 4), Color(0.12, 0.08, 0.05))
	ci.draw_rect(Rect2(p.x - 2, p.y - 9.5, 4, 3), Color(0.7, 0.42, 0.26))
	ci.draw_line(Vector2(p.x - 4.5, p.y - 1), Vector2(p.x + 4.5, p.y - 1), Color(0.2, 0.36, 0.8), 1.0)
	ci.draw_circle(p + Vector2(-2, -3), 1.2, Color(1, 0.9, 0.7, 0.35))


static func _reed(ci: CanvasItem, base: Vector2, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(9.0, 16.0)
	var lean := rng.randf_range(-3.0, 3.0)
	ci.draw_line(base, base + Vector2(lean, -h), Color(0.12, 0.3, 0.22), 1.5)
	ci.draw_line(base + Vector2(lean, -h), base + Vector2(lean + 3.0, -h - 3.0), Color(0.2, 0.45, 0.3), 1.2)
	ci.draw_line(base + Vector2(lean, -h), base + Vector2(lean - 3.0, -h - 3.0), Color(0.2, 0.45, 0.3), 1.2)


static func _palm(ci: CanvasItem, p: Vector2, rng: RandomNumberGenerator) -> void:
	if no_palms:
		return
	ci.draw_colored_polygon(_oval(p + Vector2(4, 2), 14.0, 5.0, 12), Color(0, 0, 0, 0.28))
	var top_p := p + Vector2(rng.randf_range(-6.0, 6.0), -62.0)
	var trunk := PackedVector2Array([p, p.lerp(top_p, 0.4) + Vector2(3, 0), p.lerp(top_p, 0.75) + Vector2(-2, 0), top_p])
	ci.draw_polyline(trunk, Color(0.1, 0.07, 0.05), 6.0)
	ci.draw_polyline(trunk, Color(0.42, 0.3, 0.2), 4.0)
	for k in range(1, 6):
		var q := p.lerp(top_p, k / 6.0)
		ci.draw_line(q + Vector2(-2, 0), q + Vector2(2, 0), Color(0.28, 0.2, 0.14), 1.0)
	for i in range(8):
		var a := -PI + (i + 0.5) * PI / 8.0 - 0.1
		var tip := top_p + Vector2(cos(a) * 34.0, sin(a) * 14.0 + 12.0 + absf(cos(a)) * 8.0)
		var mid := top_p + Vector2(cos(a) * 20.0, sin(a) * 18.0 - 2.0)
		ci.draw_polyline(PackedVector2Array([top_p, mid, tip]), Color(0.05, 0.12, 0.1), 3.4)
		ci.draw_polyline(PackedVector2Array([top_p, mid, tip]), Color(0.16, 0.42, 0.3), 2.0)
		ci.draw_polyline(PackedVector2Array([mid, tip]), Color(0.3, 0.6, 0.4, 0.6), 0.8)


static func _brazier(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_rect(Rect2(p.x - 5.5, p.y - 2.5, 11, 14), Color(0.12, 0.08, 0.05))
	ci.draw_rect(Rect2(p.x - 5, p.y - 2, 10, 13), Color(0.5, 0.42, 0.34))
	ci.draw_rect(Rect2(p.x - 8.5, p.y - 6.5, 17, 6), Color(0.12, 0.08, 0.05))
	ci.draw_rect(Rect2(p.x - 8, p.y - 6, 16, 5), Color(0.62, 0.52, 0.4))
	ci.draw_line(Vector2(p.x - 4, p.y + 4), Vector2(p.x + 4, p.y + 4), Color(0.22, 0.7, 0.68), 1.0)


## Il fuoco dei bracieri: tre lingue che si muovono e qualche scintilla.
class Flame extends Node2D:
	var t := 0.0

	func _ready() -> void:
		t = randf() * 5.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2(0, -6), 9.0, Color(1.0, 0.55, 0.2, 0.12))
		for k in range(3):
			var h := 9.0 + 3.0 * sin(t * 9.0 + k * 2.1)
			var x := (k - 1) * 3.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3.0, -6), Vector2(x + 3.0, -6), Vector2(x + sin(t * 7.0 + k) * 1.5, -6 - h)]), Color(1.0, 0.5 + 0.1 * k, 0.15, 0.9))
		draw_colored_polygon(PackedVector2Array([Vector2(-2, -6), Vector2(2, -6), Vector2(sin(t * 8.0) * 1.0, -12 - sin(t * 11.0) * 2.0)]), Color(1.0, 0.92, 0.6))
		var ph := fmod(t * 0.8, 1.0)
		draw_circle(Vector2(sin(t * 3.0) * 4.0, -10.0 - ph * 16.0), 0.9, Color(1.0, 0.75, 0.3, 1.0 - ph))


## La fonte: si usa una volta sola. Cura il 25% della vita.
class Spring extends Node2D:
	var reach := 80.0
	var used := false
	var t := 0.0
	var title := ""
	var desc := ""

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		if used:
			return
		# una colonna di luce lenta sopra l'acqua e qualche scintilla che sale
		var a := 0.12 + 0.05 * sin(t * 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(18, 0), Vector2(10, -64), Vector2(-10, -64)]), Color(0.5, 0.85, 1.0, a))
		UiStyle.sparkle(self, Vector2(0, -22), 26.0, t, false, position.x * 0.05)
		for i in range(3):
			var ph := fmod(t * 0.4 + i * 0.33, 1.0)
			draw_circle(Vector2(sin(i * 2.4 + t) * 10.0, -ph * 40.0), 1.4 * (1.0 - ph), Color(0.8, 0.95, 1.0, 0.8 * (1.0 - ph)))


## La Seconda Barca: una piccola barca di papiro ormeggiata alla riva dello specchio d'acqua.
## Si usa una volta sola: scambia un dono con un altro dello stesso dio (game.gd, _open_swap).
class Barque extends Node2D:
	var reach := 40.0
	var used := false
	var t := 0.0
	var title := ""
	var desc := ""

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var bob := sin(t * 1.6) * 1.0
		var hull := PackedVector2Array()
		for i in range(13):
			var u := -1.0 + i / 6.0
			hull.append(Vector2(u * 20.0, bob - 2.0 + u * u * -7.0))
		var bottom := hull.duplicate()
		bottom.reverse()
		for i in range(bottom.size()):
			bottom[i] = Vector2(bottom[i].x * 0.85, bob + 3.0)
		var shape := hull + bottom
		draw_colored_polygon(shape, Color(0.12, 0.09, 0.05))
		draw_polyline(hull, Color(0.66, 0.6, 0.34), 3.0)
		for i in range(5):
			var x := -12.0 + i * 6.0
			draw_line(Vector2(x, bob - 3.0), Vector2(x, bob + 2.5), Color(0.4, 0.34, 0.16), 1.0)
		# la cabina a baldacchino e una piccola lanterna d'oro
		draw_rect(Rect2(-5, bob - 12.0, 10, 8), Color(0.82, 0.74, 0.5, 0.9))
		draw_line(Vector2(-5, bob - 12.0), Vector2(5, bob - 12.0), Color(0.94, 0.72, 0.3), 1.2)
		draw_circle(Vector2(8, bob - 10.0), 1.6, Color(1.0, 0.8, 0.4, 0.9))
		draw_arc(Vector2(0, bob + 4.0), 24.0, 0.2, PI - 0.2, 16, Color(0.6, 0.85, 1.0, 0.25), 1.0)
		if not used:
			UiStyle.sparkle(self, Vector2(0, bob - 20.0), 18.0, t, false, position.x * 0.05)


## L'altare di Imhotep: un blocco di pietra con gli amuleti. Si usa una volta sola.
class Altar extends Node2D:
	var reach := 40.0
	var used := false
	var t := 0.0
	var title := ""
	var desc := ""

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var out := Color(0.12, 0.08, 0.05)
		draw_rect(Rect2(-22.5, -6.5, 45, 16), out)
		draw_rect(Rect2(-22, -6, 44, 15), Color(0.52, 0.45, 0.4))
		draw_rect(Rect2(-26.5, -12.5, 53, 8), out)
		draw_rect(Rect2(-26, -12, 52, 7), Color(0.68, 0.6, 0.5))
		draw_line(Vector2(-20, 2), Vector2(20, 2), Color(0.2, 0.45, 0.7), 1.2)
		draw_line(Vector2(-20, 5), Vector2(20, 5), Color(0.94, 0.72, 0.3, 0.7), 1.0)
		var shown: Array = []
		for id in Amulets.ALL_IT:
			if Amulets.owned(id):
				shown.append(id)
		if shown.is_empty():
			return
		var n := mini(shown.size(), 3)
		for i in range(n):
			var id: String = shown[i]
			var c := Vector2((i - (n - 1) / 2.0) * 16.0, -19.0 + sin(t * 2.0 + i) * 1.2)
			Amulets.draw_icon(self, id, Vector2(c.x * 1.3, c.y), 0.5, used)
		if not used:
			UiStyle.sparkle(self, Vector2(0, -24), 20.0, t, false, position.x * 0.05)


## La statua di Sokar: un uomo mummiforme con la testa di falco, in piedi sul suo piedistallo.
class Statue extends Node2D:
	var mehen := false              ## la Grotta di Mehen: non Sokar ma il serpente avvolto attorno al sole
	var maat := false               ## il Lago dei Giusti: Ma'at seduta con la piuma sul capo
	var reach := 40.0
	var used := false
	var title := ""
	var desc := ""
	var t := 0.0
	var near := false

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var out := Color(0.12, 0.08, 0.05)
		var stone := Color(0.55, 0.5, 0.45)
		var light := Color(0.72, 0.66, 0.56)
		draw_rect(Rect2(-17.5, 0.5, 35, 9), out)
		draw_rect(Rect2(-17, 1, 34, 8), stone)
		if maat:
			# Ma'at seduta: abito bianco, ali dorate aperte, la piuma di struzzo sul capo
			var gl := 0.5 + 0.3 * sin(t * 1.2)
			draw_circle(Vector2(0, -26), 24.0, Color(1.0, 0.9, 0.6, 0.08 * gl))
			for sx in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(sx * 4, -26), Vector2(sx * 22, -34), Vector2(sx * 20, -20), Vector2(sx * 6, -14)]), out)
				draw_colored_polygon(PackedVector2Array([Vector2(sx * 5, -25), Vector2(sx * 20.5, -32.5), Vector2(sx * 18.8, -21), Vector2(sx * 6, -15.5)]), Color(0.9, 0.7, 0.3))
				for k in range(3):
					draw_line(Vector2(sx * (8 + k * 4), -28 + k * 1.2), Vector2(sx * (7 + k * 4), -18 + k), Color(0.2, 0.4, 0.75), 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, 1), Vector2(-6, -24), Vector2(6, -24), Vector2(7, 1)]), out)
			draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(-5, -23), Vector2(5, -23), Vector2(6, 0)]), Color(0.95, 0.93, 0.86))
			draw_circle(Vector2(0, -28), 5.0, out)
			draw_circle(Vector2(0, -28), 4.2, Color(0.75, 0.55, 0.35))
			draw_rect(Rect2(-4.6, -32, 9.2, 4), Color(0.12, 0.12, 0.3))
			Maat.feather(self, Vector2(1, -40), 0.8, Color(0.98, 0.97, 0.9))
			if near:
				UiStyle.sparkle(self, Vector2(0, -34), 22.0, t, false, position.x * 0.05)
			return
		if mehen:
			# il disco del sole avvolto da tre giri di serpente d'oro: Mehen che custodisce Ra
			var gm := 0.5 + 0.3 * sin(t * 1.4)
			draw_circle(Vector2(0, -26), 20.0, Color(1.0, 0.75, 0.3, 0.1 * gm))
			draw_circle(Vector2(0, -26), 11.0, out)
			draw_circle(Vector2(0, -26), 10.0, Color(0.95, 0.55, 0.2))
			draw_circle(Vector2(-2, -28), 5.0, Color(1.0, 0.8, 0.4, 0.7))
			for k in range(3):
				var rr := 13.0 + k * 3.6
				draw_arc(Vector2(0, -26 + k * 1.5), rr, t * 0.15 + k, t * 0.15 + k + TAU * 0.86, 28, out, 4.4)
				draw_arc(Vector2(0, -26 + k * 1.5), rr, t * 0.15 + k, t * 0.15 + k + TAU * 0.86, 28, Color(0.85, 0.66, 0.26), 3.0)
			var ha := t * 0.15 + 2.0 + TAU * 0.86
			var hh := Vector2(0, -23) + Vector2.from_angle(ha) * 20.2
			draw_circle(hh, 4.2, out)
			draw_circle(hh, 3.4, Color(0.9, 0.72, 0.3))
			draw_circle(hh + Vector2(1, -1), 0.9, Color(0.2, 0.75, 0.7))
			if near:
				UiStyle.sparkle(self, Vector2(0, -34), 22.0, t, false, position.x * 0.05)
			return
		# corpo avvolto
		draw_colored_polygon(PackedVector2Array([Vector2(-10, 1), Vector2(-9, -26), Vector2(-6, -38), Vector2(6, -38), Vector2(9, -26), Vector2(10, 1)]), out)
		draw_colored_polygon(PackedVector2Array([Vector2(-8.6, 0), Vector2(-7.6, -26), Vector2(-4.8, -37), Vector2(4.8, -37), Vector2(7.6, -26), Vector2(8.6, 0)]), stone)
		draw_line(Vector2(-6, -14), Vector2(6, -14), Color(0.4, 0.35, 0.3), 1.0)
		draw_line(Vector2(-7, -8), Vector2(7, -8), Color(0.4, 0.35, 0.3), 1.0)
		draw_line(Vector2(-4, -26), Vector2(4, -26), Color(0.94, 0.72, 0.3), 2.0)
		# testa di falco con la parrucca azzurra
		draw_circle(Vector2(0, -44), 8.5, out)
		draw_circle(Vector2(0, -44), 7.5, light)
		draw_colored_polygon(PackedVector2Array([Vector2(3, -47), Vector2(13, -44), Vector2(4, -41)]), out)
		draw_colored_polygon(PackedVector2Array([Vector2(3.6, -46.2), Vector2(11, -44), Vector2(4.2, -42.2)]), Color(0.85, 0.64, 0.26))
		draw_circle(Vector2(1.5, -46), 1.6, Color(0.94, 0.72, 0.3))
		draw_polyline(PackedVector2Array([Vector2(-6, -48), Vector2(-9, -40), Vector2(-8, -33)]), Color(0.2, 0.36, 0.8), 3.0)
		# il disco d'oro sul capo, che brilla appena
		var g := 0.5 + 0.2 * sin(t * 1.6)
		draw_circle(Vector2(0, -55), 4.2, Color(0.94, 0.72, 0.3, 0.9))
		draw_circle(Vector2(0, -55), 7.0, Color(0.94, 0.72, 0.3, 0.12 * g))
		if near:
			UiStyle.sparkle(self, Vector2(0, -34), 22.0, t, false, position.x * 0.05)
