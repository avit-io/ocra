;; -*- mode: lisp-data; coding: utf-8 -*-
;; Ocra's form: everything that is not a colour, as data. ocra.eld says what colour a thing is;
;; this file says how big, how far, what shape, how it moves. ocra.el writes the css and the
;; tokens from both, and the site shows both.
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
  (display "\"Alegreya\", \"Iowan Old Style\", Palatino, Georgia, serif" "Titles: the voice of the page.")
  (serif   "\"Alegreya\", Charter, \"Iowan Old Style\", Georgia, serif" "Reading: paragraphs, lists, tables.")
  (sans    "\"Alegreya Sans\", \"Gill Sans\", system-ui, sans-serif" "Action and label: buttons, fields, navigation, captions.")
  (mono    "\"IBM Plex Mono\", ui-monospace, Menlo, Consolas, monospace" "Code, and what the machine says."))

 ;; (NAME FAMILY SIZE LINE WEIGHT STYLE USAGE), sizes in px. Line heights on the grid of 4.
 (type
  (display    display 40 48 800 normal "The name of a site or a work, once a page.")
  (headline   display 32 40 700 normal "The title of a page (h1).")
  (title      display 24 32 700 normal "A section (h2).")
  (subtitle   display 20 28 700 normal "A subsection (h3).")
  (body       serif   19 32 400 normal "Reading text.")
  (body-small serif   16 24 400 normal "Notes, dense tables, the side of a page.")
  (label      sans    16 24 500 normal "Buttons, fields, navigation: what is pressed or named.")
  (caption    sans    14 20 500 normal "Metadata under a figure or a row; never below 14.")
  (code       mono    15 24 400 normal "Code blocks and the REPL.")
  (code-small mono    13 20 400 normal "Code in a table or a margin."))

 ;; (NAME PX USAGE): the name is the multiple of 4.
 (space
  (space-1   4 "Inside a control: icon to label, label to value.")
  (space-2   8 "Between controls in a row.")
  (space-3  12 "Inside a compact row: a chip, a table cell.")
  (space-4  16 "The gutter on a small screen; between paragraphs.")
  (space-6  24 "Inside a card or a code block.")
  (space-8  32 "Between groups of a section.")
  (space-10 40 "Before a section title.")
  (space-12 48 "Between the parts of a page.")
  (space-16 64 "The bottom of a page; around a hero."))

 ;; (NAME CSS USAGE)
 (radius
  (radius-0     "0"      "Eval: what you read, a field of colour. Cards, code, tables, the page.")
  (radius-1     "3px"    "Where you write: inputs. Between reading and pressing.")
  (radius-paren "9999px" "Apply: what you press. Buttons, chips that act: round ends, like a parenthesis."))

 ;; (NAME CSS USAGE)
 (border
  (border-1 "1px" "A control's edge, in ink.")
  (border-2 "2px" "A button's edge, a heading's rule, the focus ring."))

 ;; (NAME SURFACE LEVEL USAGE): depth by tone. No shadow anywhere.
 (elevation
  (sunken surface-sunken -1 "Below the page: code, the REPL, where you type.")
  (ground surface         0 "The page: the plaster.")
  (raised surface-raised  1 "Above the page: cards, menus, dialogs, the current line.")
  (lead   surface-lead    0 "Beside the page, not above: navigation, a bar, a table's head. The second colour."))

 ;; (NAME CSS USAGE)
 (motion
  (duration-instant "0ms"   "What follows a key: the text you type, the cursor.")
  (duration-short   "120ms" "A state: hover, press, focus, a toggle.")
  (duration-medium  "200ms" "A place: a panel that opens, a section that unfolds.")
  (easing-standard  "cubic-bezier(0.2, 0, 0, 1)" "Things that arrive: fast, then settle.")
  (easing-exit      "cubic-bezier(0.3, 0, 1, 1)" "Things that leave: slow, then gone."))

 ;; (NAME CSS USAGE)
 (layout
  (measure          "40em"   "The reading column: about 70 characters of body.")
  (rail             "16em"   "The navigation beside the page, on a wide screen.")
  (breakpoint-wide  "1000px" "From here the rail sits beside the page.")
  (breakpoint-small "600px"  "Below here gutters are space-4 and rows wrap.")
  (focus-offset     "2px"    "The gap between a control and its focus ring."))
)
