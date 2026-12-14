;; -*- mode: lisp-data; coding: utf-8 -*-
;; Ocra's palette: (NAME LIGHT DARK USAGE :it USO), the roles first, then the fixed pigments.
;; USAGE is for the code and the tokens; USO, in Italian, for the site.
;; The one source of avit-io's colours: ocra.el writes every output from it (the sites' css,
;; Neovim, tmux, the terminals, Claude Code), ocra-theme.el the two Emacs themes. The dark theme
;; is Ocra in the dark, not black: grounds of burnt ochre and umber, and the light ground
;; becomes the ink.
(
 (surface        "#efe0b4" "#2a2418" "The page: the plaster."
                :it "La pagina: l'intonaco.")
 (surface-raised "#f7eed6" "#342c1e" "One level up: cards, dialogs. Elevation is tone, not shadow."
                :it "Un livello sopra: schede, dialoghi. L'elevazione è tono, non ombra.")
 (surface-sunken "#e4d094" "#201b11" "One level down: code, the REPL, input fields."
                :it "Un livello sotto: il codice, il REPL, i campi.")
 (ink            "#15130f" "#efe0b4" "Text on the three surfaces (10:1 and up)."
                :it "Il testo sulle tre superfici (10:1 e oltre).")
 (ink-muted      "#594c33" "#b5a57e" "Metadata and captions on the three surfaces (5.4:1 and up)."
                :it "Metadati e didascalie sulle tre superfici (5,4:1 e oltre).")
 (line           "#15130f2e" "#efe0b42e" "Decorative rules; control borders use ink."
                :it "Righe decorative; i bordi dei controlli sono in ink.")
 (primary        "#15130f" "#d6b866" "Apply: buttons, active links. Highest contrast on the ground."
                :it "Apply: pulsanti, collegamenti attivi. Il contrasto più alto sul fondo.")
 (on-primary     "#efe0b4" "#15130f" "Text on primary."
                :it "Il testo su primary.")
 (selection      "#d6b866" "#5a4b2a" "Selected text, under ink: ochre, not black."
                :it "Il testo selezionato, sotto ink: ocra, non nero.")
 (focus          "#6e4f12" "#f2d37a" "Focus ring, 2px solid with 2px offset."
                :it "L'anello del fuoco, 2 px pieno a 2 px di distanza.")
 (cinabro        "#9a3220" "#ee8f78" "Error, always with a word."
                :it "Errore, sempre con una parola.")
 (terraverde     "#43603a" "#a9c592" "Success, a closed proof, always with a word."
                :it "Riuscita, una prova chiusa, sempre con una parola.")
 ;; Code is coloured by what the evaluator does with it, not by the kind of word (the doc
 ;; "Ocra eval/apply"). Step 1: the roles that come free; where a role is not known, today's colour.
 (syn-keyword    "#15130f" "#f6ebc8" "Code: structure, special forms and macros, bold."
                :it "Codice: la struttura, forme speciali e macro, in grassetto.")
 (syn-value      "#38641f" "#a9c592" "Code: a value, what evaluates to itself: strings, numbers, booleans, quoted data (terra verde)."
                :it "Codice: un valore, ciò che valuta a sé: stringhe, numeri, booleani, dati quotati (terra verde).")
 (syn-apply      "#2b5582" "#9fb4c2" "Code: what is applied, the operator of a call (blu di Prussia). Bold where a procedure is born."
                :it "Codice: ciò che si applica, l'operatore di una chiamata (blu di Prussia). In grassetto dove una procedura nasce.")
 (syn-type       "#1b5f58" "#9cc1b4" "Code: types, italic (verdacqua)."
                :it "Codice: i tipi, in corsivo (verdacqua).")
 (syn-special    "#86490a" "#e0bd6a" "Code: escapes, labels, warnings (ocra bruciata)."
                :it "Codice: escape, etichette, avvisi (ocra bruciata).")
 (syn-member     "#6a4a2a" "#bfa887" "Code: fields and properties, a warm umber."
                :it "Codice: campi e proprietà, una terra d'ombra calda.")
 (search         "#cbd2bd" "#3b4632" "Search matches: a pale green field, so search and selection never look alike."
                :it "Le corrispondenze di una ricerca: un campo verde pallido, perché ricerca e selezione non si somiglino mai.")
 (surface-lead   "#d5dfe7" "#1d2a35" "What leads, beside the page: a side menu, a bar, a table's head. A light blu di Prussia, the second colour."
                :it "Ciò che guida, accanto alla pagina: un menu laterale, una barra, la testa di una tabella. Un blu di Prussia chiaro, il secondo colore.")
 (surface-lead-strong "#b3c6d6" "#2c4252" "The current place on a lead surface, and the rule under a heading."
                :it "Il posto corrente su una superficie che guida, e il filo sotto un titolo. Vi va solo ink.")
 (syn-comment    "#62553a" "#a6977a" "Code: comments, not evaluated, italic."
                :it "Codice: i commenti, ciò che non si valuta, in corsivo.")
 (syn-paren      "#655535" "#a0957a" "Code: parentheses, dimmed as Lisp likes them, still 4.5:1 on every surface."
                :it "Codice: le parentesi, attenuate come piace a Lisp, sempre a 4,5:1 su ogni superficie.")
 (ocra           "#d6b866" "#d6b866" "The pigment: fields of colour, never text on the light theme."
                :it "Il pigmento: campi di colore, mai testo nel tema chiaro.")
 (ocra-pastello  "#efe0b4" "#efe0b4" "Ochre let down: the light ground and the dark ink."
                :it "L'ocra stemperata: il fondo chiaro e l'inchiostro scuro.")
 (ocra-terra     "#8c6b27" "#8c6b27" "Burnt ochre: marks of 24px and up."
                :it "Ocra bruciata: segni di 24 px e oltre.")
 (nero           "#15130f" "#15130f" "Nero di vite: the light ink."
                :it "Nero di vite: l'inchiostro del chiaro.")
)
