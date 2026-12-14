;; -*- mode: lisp-data; coding: utf-8 -*-
;; Ocra's form: everything that is not a colour, as data. ocra.eld says what colour a thing is;
;; this file says how big, how far, what shape, how it moves. ocra.el writes the css and the
;; tokens from both, and the site shows both. Every row ends with :it and its usage in Italian,
;; for the site; the usage before it is for the code and the tokens.
;;
;; The rules that hold every value here:
;; - Four pixels are the unit: every size, space and line height is a multiple of 4, so text
;;   and boxes share one rhythm.
;; - Shape says what a thing does: squared is eval (what you read), round is apply (what you
;;   press); slightly rounded is where you write.
;; - Depth is tone, not shadow: a surface goes up or down by its colour.
;; - Nothing moves by itself: motion shows the cause of a change, and short.
(
 ;; (NAME STACK USAGE): the families, by role. Alegreya for reading, Alegreya Sans for what is
 ;; pressed and labelled, IBM Plex Mono for code: the three are of one hand in weight and width.
 (family
  (display "\"Alegreya\", \"Iowan Old Style\", Palatino, Georgia, serif" "Titles: the voice of the page."
   :it "I titoli: la voce della pagina.")
  (serif   "\"Alegreya\", Charter, \"Iowan Old Style\", Georgia, serif" "Reading: paragraphs, lists, tables."
   :it "La lettura: paragrafi, elenchi, tabelle.")
  (sans    "\"Alegreya Sans\", \"Gill Sans\", system-ui, sans-serif" "Action and label: buttons, fields, navigation, captions."
   :it "Azione ed etichetta: pulsanti, campi, navigazione, didascalie.")
  (mono    "\"IBM Plex Mono\", ui-monospace, Menlo, Consolas, monospace" "Code, and what the machine says."
   :it "Il codice, e ciò che dice la macchina."))

 ;; (NAME FAMILY SIZE LINE WEIGHT STYLE USAGE), sizes in px. Line heights on the grid of 4.
 (type
  (display    display 40 48 800 normal "The name of a site or a work, once a page."
   :it "Il nome di un sito o di un'opera, una volta per pagina.")
  (headline   display 32 40 700 normal "The title of a page (h1)."
   :it "Il titolo di una pagina (h1).")
  (title      display 24 32 700 normal "A section (h2)."
   :it "Una sezione (h2).")
  (subtitle   display 20 28 700 normal "A subsection (h3)."
   :it "Una sottosezione (h3).")
  (body       serif   19 32 400 normal "Reading text."
   :it "Il testo da leggere.")
  (body-small serif   16 24 400 normal "Notes, dense tables, the side of a page."
   :it "Note, tabelle fitte, il margine di una pagina.")
  (label      sans    16 24 500 normal "Buttons, fields, navigation: what is pressed or named."
   :it "Pulsanti, campi, navigazione: ciò che si preme o si nomina.")
  (caption    sans    14 20 500 normal "Metadata under a figure or a row; never below 14."
   :it "Metadati sotto una figura o una riga; mai sotto i 14.")
  (code       mono    15 24 400 normal "Code blocks and the REPL."
   :it "Blocchi di codice e il REPL.")
  (code-small mono    13 20 400 normal "Code in a table or a margin."
   :it "Il codice in una tabella o in un margine."))

 ;; (NAME PX USAGE): the name is the multiple of 4.
 (space
  (space-1   4 "Inside a control: icon to label, label to value."
   :it "Dentro un controllo: dall'icona all'etichetta, dall'etichetta al valore.")
  (space-2   8 "Between controls in a row."
   :it "Tra i controlli di una riga.")
  (space-3  12 "Inside a compact row: a chip, a table cell."
   :it "Dentro una riga compatta: un chip, una cella di tabella.")
  (space-4  16 "The gutter on a small screen; between paragraphs."
   :it "Il margine su uno schermo piccolo; tra due paragrafi.")
  (space-6  24 "Inside a card or a code block."
   :it "Dentro una scheda o un blocco di codice.")
  (space-8  32 "Between groups of a section."
   :it "Tra i gruppi di una sezione.")
  (space-10 40 "Before a section title."
   :it "Prima del titolo di una sezione.")
  (space-12 48 "Between the parts of a page."
   :it "Tra le parti di una pagina.")
  (space-16 64 "The bottom of a page; around a hero."
   :it "Il fondo di una pagina; intorno a un'apertura."))

 ;; (NAME CSS USAGE)
 (radius
  (radius-0     "0"      "Eval: what you read, a field of colour. Cards, code, tables, the page."
   :it "Eval: ciò che si legge, un campo di colore. Schede, codice, tabelle, la pagina.")
  (radius-1     "3px"    "Where you write: inputs. Between reading and pressing."
   :it "Dove si scrive: i campi. Tra leggere e premere.")
  (radius-paren "9999px" "Apply: what you press. Buttons, chips that act: round ends, like a parenthesis."
   :it "Apply: ciò che si preme. Pulsanti, chip che agiscono: estremità tonde, come una parentesi."))

 ;; (NAME CSS USAGE)
 (border
  (border-1 "1px" "A control's edge, in ink."
   :it "Il bordo di un controllo, in inchiostro.")
  (border-2 "2px" "A button's edge, a heading's rule, the focus ring."
   :it "Il bordo di un pulsante, il filo di un titolo, l'anello del fuoco."))

 ;; (NAME SURFACE LEVEL USAGE): depth by tone. No shadow anywhere.
 (elevation
  (sunken surface-sunken -1 "Below the page: code, the REPL, where you type."
   :it "Sotto la pagina: il codice, il REPL, dove si scrive.")
  (ground surface         0 "The page: the plaster."
   :it "La pagina: l'intonaco.")
  (raised surface-raised  1 "Above the page: cards, menus, dialogs, the current line."
   :it "Sopra la pagina: schede, menu, dialoghi, la riga corrente.")
  (lead   surface-lead    0 "Beside the page, not above: navigation, a bar, a table's head. The second colour."
   :it "Accanto alla pagina, non sopra: la navigazione, una barra, la testa di una tabella. Il secondo colore."))

 ;; (NAME CSS USAGE)
 (motion
  (duration-instant "0ms"   "What follows a key: the text you type, the cursor."
   :it "Ciò che segue un tasto: il testo che si scrive, il cursore.")
  (duration-short   "120ms" "A state: hover, press, focus, a toggle."
   :it "Uno stato: il puntatore sopra, la pressione, il fuoco, un interruttore.")
  (duration-medium  "200ms" "A place: a panel that opens, a section that unfolds."
   :it "Un luogo: un pannello che si apre, una sezione che si dispiega.")
  (easing-standard  "cubic-bezier(0.2, 0, 0, 1)" "Things that arrive: fast, then settle."
   :it "Ciò che arriva: veloce, poi si posa.")
  (easing-exit      "cubic-bezier(0.3, 0, 1, 1)" "Things that leave: slow, then gone."
   :it "Ciò che se ne va: piano, poi sparisce."))

 ;; (NAME CSS USAGE)
 (layout
  (measure          "40em"   "The reading column: about 70 characters of body."
   :it "La colonna di lettura: circa settanta caratteri di corpo.")
  (rail             "16em"   "The navigation beside the page, on a wide screen."
   :it "La navigazione accanto alla pagina, su uno schermo largo.")
  (breakpoint-wide  "1000px" "From here the rail sits beside the page."
   :it "Da qui la navigazione sta accanto alla pagina.")
  (breakpoint-small "600px"  "Below here gutters are space-4 and rows wrap."
   :it "Sotto questa soglia i margini sono space-4 e le righe vanno a capo.")
  (focus-offset     "2px"    "The gap between a control and its focus ring."
   :it "Lo spazio tra un controllo e il suo anello del fuoco."))
)
