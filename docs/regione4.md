# Regione 4 – La Sala delle Due Verità (proposta, 29/11/2026)

Stato: **approvato e costruito nel blocco 29** (29/11/2026). Numeri ancora da tarare coi bot. Differenze dal progetto:
il cuore si alleggerisce anche rispettando «attesa»; le leggi sono sei; Ammit in fase 4 dà 12-22 s secondo il peso del cuore.
Richiesta: «quasi un inferno, ma divertente»; il guardiano difficile quasi quanto Apopi; il boss finale
«veramente tosto», almeno tre fasi, tanta tattica. Si arriva alla fine dopo un po' di tentativi.

## Il principio
Difficile non vuol dire più vita e più danni. La quarta regione chiede di **giocare pulito**: ogni stanza
ha una legge da rispettare, ogni errore pesa sul cuore, e il cuore pesante rende più dura la fine.
Resta la regola di sempre: il danno viene solo da zone visibili con l'avviso vero (≥ 0,45 s), mai più di
due cose da leggere insieme.

## Dove siamo nella storia
È la dodicesima ora: la Sala delle Due Verità, dove Anubi pesa i cuori davanti ai 42 giudici e Ammit
aspetta sotto la bilancia. Qui il protagonista scopre di essere Akhet (tappa 4 di `docs/storia.md`).
Sosta prima della regione (come l'Oasi e la Grotta di Mehen): **il Lago di Fuoco dei Giusti**, dove le
acque bruciano solo i colpevoli. Mahaf ti lascia sulla riva: l'ultima volta che lo vedi.

## La meccanica della regione: il Peso del Cuore e le 42 leggi
- Nell'HUD una **bilancia**: a sinistra il tuo cuore, a destra la piuma di Ma'at. Il peso parte da 0.
- In ogni stanza un **giudice** (uno dei 42 assessori, ognuno col suo nome vero dalla Confessione
  negativa) pronuncia una **legge** all'ingresso. Esempi:
  - «Non ho alzato la mano sul debole»: tra i nemici vagano anime bianche innocenti. Colpirle = +1 peso.
  - «Non ho fatto piangere»: se ti colpiscono più di 3 volte nella stanza, +1 peso.
  - «Non ho fatto attendere»: finisci entro il tempo e il cuore si alleggerisce di 1.
  - «Non sono fuggito»: dal sesto scatto in poi, ogni scatto +1 peso.
  - «Non ho spento la fiamma»: due bracieri; i nemici cercano di spegnerli. Se ne cade uno, +1 peso.
  - «Non ho calpestato la soglia»: lastre d'oro sacre; restarci sopra più di 1 s, +1 peso.
- **Effetto del peso** (solo in questa regione): ogni punto dà ai nemici +4% di danni. Un cuore leggero
  (0-2) all'arrivo da Ammit le toglie la prima difesa (vedi sotto).
- Si vede, si capisce, e si può sempre recuperare: due stanze pulite di fila tolgono 1 peso.

## Nemici (tutti nuovi, solo di questa regione)
- **Assessore**: giudice mascherato che non si muove. Pronuncia una sentenza: un anello rosso che si
  stringe verso di lui (si esce correndo verso l'esterno, non scattando dentro).
- **Cucciolo di Ammit**: coccodrillo-leone piccolo e veloce, balzo con avviso, poi resta fermo 0,8 s.
- **Babbuino scriba di Thoth**: scrive geroglifi sul pavimento che esplodono nell'ordine in cui li ha
  scritti (si legge la sequenza e si passa dove è già esploso).
- **Custode delle Porte** (gli Arit del Libro delle Porte): due coltelli, combo di tre colpi; mentre para,
  i colpi tornano indietro. Si colpisce dopo la combo, alle spalle o con un colpo pesante.
- **Anima innocente**: non attacca. Serve alla legge del debole.

## Il guardiano: il Tribunale dei Tre (difficile quasi quanto Apopi)
Tre assessori su tre troni: **Occhio di Fiamma** (raggi e fuoco), **Frantumatore d'Ossa** (balzi e onde),
**Divoratore d'Ombre** (sparisce e riappare, colpi alle spalle). Combattono INSIEME, ma **solo chi tiene
la piuma di Ma'at può essere ferito**. La piuma passa all'assessore successivo ogni 9 s, oppure subito
quando gli togli un terzo della vita. Gli altri due intanto attaccano a turno.
- Fase 1: un attacco alla volta, la piuma gira lenta. Si impara chi fa cosa.
- Fase 2 (caduto il primo): il suo trono resta e lancia la sua mossa più forte ogni tanto; i due vivi
  legano le mosse a due.
- Fase 3 (resta uno): prende la piuma per sempre e usa tutte e tre le mosse, a coppie.
La tattica: scegliere chi abbattere per primo (cambia le fasi dopo) e stare dove chi NON ha la piuma non
ti raggiunge. Obiettivo: 15-20% al primo tentativo con 16-18 doni, 2-3 minuti.

## Il boss finale: Ammit, la Divoratrice (quattro fasi)
Testa di coccodrillo, corpo di leone, zampe posteriori d'ippopotamo. Al centro dell'arena la **bilancia**:
quando pende dalla tua parte Ammit è vulnerabile (come scritto in `docs/storia.md`).
- **Fase 1 – La Pesatura.** Ammit ha la corazza: i colpi fanno pochissimo. Per far pendere la bilancia
  bisogna **schivare all'ultimo** i suoi attacchi grandi (scatto dentro la finestra di 0,25 s prima del
  colpo: «schivata perfetta», si vede una piuma d'oro) e colpire i **cuori** che lei sputa sul pavimento
  prima che li riprenda. Tre schivate perfette = la bilancia pende, Ammit vulnerabile per 6 s. Con un
  cuore leggero dalla regione la prima volta basta una schivata.
- **Fase 2 – La Fame.** L'arena si allaga di acqua nera (la parte coccodrillo). Ammit si tuffa e riemerge
  sotto di te (ombra e cerchio), divora i nemici che evoca e i cuori a terra per curarsi: bisogna
  romperli prima. Qui arriva la **risposta all'arma**: contro la lancia ti sta addosso, contro l'arco
  si tuffa e riemerge accanto, contro il khopesh resta a distanza e carica, e così via (una per arma).
- **Fase 3 – Le Due Verità.** L'arena si divide: metà luce (Ma'at), metà buio (Isfet). Ammit si sdoppia:
  la vera ha l'ombra a terra, la falsa no. Entrambe attaccano, solo la vera si ferisce. Le leggi della
  regione tornano una alla volta (le anime innocenti, i bracieri…).
- **Fase 4 – Il Nome.** Sotto il 10% Ammit prova a divorare il tuo cuore: 20 secondi di sopravvivenza
  nella bilancia che crolla (anelli, balzi, acqua) mentre la piuma si riempie. Più il cuore è leggero,
  meno dura. Poi la pesatura, il nome restituito, il sole che sorge.
Obiettivo: 3-5% al primo tentativo con 20+ doni; si vince dopo diversi tentativi, imparando le fasi.

## Numeri di partenza (da tarare coi bot)
- Vita dei nemici dalla regola delle regioni (partenza ≈ 6,3, passo 0,48), danni subiti ×1,75, ondate
  ×1,3, élite dal 20% (+2%/stanza fino al 35%).
- Tribunale: 3 × 260 di base con la curva (≈ 2400 in tutto). Ammit: 3600 fissi, corazza al 15% fuori
  dalle finestre.

## Ordine di lavoro proposto
1. Sosta e regione: pavimento, luce, HUD della bilancia, leggi (due o tre per cominciare).
2. Quattro nemici.
3. Il Tribunale.
4. Ammit, una fase alla volta (ogni fase provata coi bot prima della successiva).
5. Storia: ricordi, battute, finale.
