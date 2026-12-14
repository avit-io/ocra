;;; sito.el --- Ocra's site: the language, shown with its own data  -*- lexical-binding: t; -*-

;;; Commentary:
;; The site is the pages in sito/*.org, written by Org's HTML export
;; through a backend of our own.  The prose is written by hand; every
;; colour, size, contrast ratio, face and token that a page shows is
;; computed here from ocra.eld and ocra-forma.eld, so that the site
;; cannot say one thing while the data says another.
;;
;; A page asks for what it shows in two ways:
;;
;;   #+OCRA: contrasto light        a table, a scale, a swatch: a function
;;                                  `ocra-sito-show-NAME' called with the arguments
;;   #+begin_export ocra            a specimen: the HTML inside, live in both
;;   <button class="btn">…</button> themes side by side, and its code below.
;;   #+end_export                   {{id}} becomes an id of its own in each copy.
;;
;; Source blocks are coloured by Emacs itself, with Ocra's table of
;; faces: Emacs Lisp with `ocra-lisp-mode', css, html, shell with their
;; modes.  The code on the site is coloured as the editor colours it.
;;
;;   emacs --batch -Q -L lisp -l tools/sito.el -f ocra-sito-build      (make site)
;;
;; It writes into _build/site.

;;; Code:

(require 'ox-html)
(require 'subr-x)
(require 'seq)
(require 'ocra)
(require 'ocra-theme)
(require 'ocra-lisp)
(require 'ucs-normalize)

(defconst ocra-sito-root
  (expand-file-name "../" (file-name-directory (or load-file-name buffer-file-name)))
  "The repository.")

(defvar ocra-sito-dest (expand-file-name "_build/site/" ocra-sito-root)
  "Where the site is written.")

(defconst ocra-sito-repo "https://github.com/avit-io/ocra")

;;;; The pages, in the order of the navigation

(defconst ocra-sito-pages
  '(("Ocra"
     (index "Inizio"))
    ("Fondamenta"
     (principi "Principi") (colore "Colore") (tipografia "Tipografia")
     (spazio "Spazio e griglia") (forma "Forma") (elevazione "Elevazione")
     (movimento "Movimento") (codice "Il codice") (accessibilita "Accessibilità")
     (scrittura "Scrittura"))
    ("Componenti"
     (pulsanti "Pulsanti") (campi "Campi") (schede "Schede") (repl "Codice e REPL")
     (esiti "Esiti") (navigazione "Navigazione") (tabelle "Tabelle")
     (etichette "Badge e chip") (dialoghi "Dialoghi"))
    ("Uscite"
     (web "Web: CSS e Tailwind") (emacs "Emacs") (neovim "Neovim")
     (terminali "Terminali e tmux") (claude "Claude Code") (token "Token") (nix "Nix")))
  "(GROUP (PAGE TITLE)...): every page is sito/PAGE.org, written as PAGE.html.")

(defun ocra-sito--flat ()
  "The pages in order: (PAGE TITLE GROUP)."
  (mapcan (lambda (g) (mapcar (lambda (p) (list (car p) (cadr p) (car g))) (cdr g)))
          ocra-sito-pages))

;;;; HTML from lists

(defun ocra-sito-esc (s)
  "S with the characters that HTML reads escaped."
  (replace-regexp-in-string
   "[&<>\"]" (lambda (m) (pcase m ("&" "&amp;") ("<" "&lt;") (">" "&gt;") (_ "&quot;")))
   (format "%s" s) t t))

(defun ocra-sito-h (node)
  "NODE as HTML text.
A string is text, escaped; (raw STRING) is HTML as it is; (TAG ATTRS
CHILD...) is an element, ATTRS a plist (:class \"x\" :data-theme \"dark\");
nil is nothing, and a list of nodes is each of them."
  (cond ((null node) "")
        ((stringp node) (ocra-sito-esc node))
        ((numberp node) (number-to-string node))
        ((eq (car-safe node) 'raw) (cadr node))
        ((and (consp node) (symbolp (car node)))
         (let* ((tag (symbol-name (car node)))
                (attrs (cadr node))
                (kids (cddr node))
                (void (member tag '("br" "hr" "img" "meta" "link" "input" "path" "rect" "circle" "line"))))
           (concat "<" tag
                   (let (out)
                     (while attrs
                       (let ((k (substring (symbol-name (pop attrs)) 1)) (v (pop attrs)))
                         (when v
                           (push (if (eq v t) (concat " " k) (format " %s=\"%s\"" k (ocra-sito-esc v))) out))))
                     (apply #'concat (nreverse out)))
                   (if (and void (null kids)) (if (member tag '("path" "rect" "circle" "line")) "/>" ">")
                     (concat ">" (mapconcat #'ocra-sito-h kids "") "</" tag ">")))))
        ((listp node) (mapconcat #'ocra-sito-h node ""))
        (t (error "Not HTML: %S" node))))

;;;; Code, coloured by Emacs with Ocra's table of faces

(defconst ocra-sito-modes
  '(("emacs-lisp" emacs-lisp-mode t) ("elisp" emacs-lisp-mode t) ("lisp-data" lisp-data-mode t)
    ("racket" racket-mode t) ("scheme" scheme-mode t)
    ("css" css-mode nil) ("html" mhtml-mode nil) ("sh" sh-mode nil) ("shell" sh-mode nil)
    ("js" js-mode nil) ("json" js-json-mode nil) ("toml" conf-toml-mode nil))
  "Language of a block → (MODE LISP-ROLES?).  Others are shown as ink.
racket-mode is not in Emacs: the site's build has it (flake.nix); without
it, a Racket block is shown as ink.")

(require 'racket-mode nil t)

(defun ocra-sito--face-row (face)
  "The row of `ocra-theme-faces' that colours FACE, following :inherit."
  (let ((seen nil) (row nil))
    (while (and face (not row) (not (memq face seen)))
      (push face seen)
      (setq row (assq face ocra-theme-faces))
      (unless row
        (let ((inherit (and (facep face) (face-attribute face :inherit nil nil))))
          (setq face (if (and inherit (not (eq inherit 'unspecified)))
                         (if (listp inherit) (car inherit) inherit)
                       nil)))))
    row))

(defun ocra-sito--style (faces)
  "The inline style of FACES (a face or a list), from Ocra's table, or nil."
  (let ((row (seq-some #'ocra-sito--face-row (ensure-list faces))))
    (when row
      (pcase-let ((`(,_ ,text ,_ . ,styles) row))
        (let ((parts (delq nil (list (and text (symbolp text) (not (eq text 'ink))
                                          (format "color:var(--%s)" text))
                                     (and (memq 'bold styles) "font-weight:700")
                                     (and (memq 'italic styles) "font-style:italic")))))
          (and parts (string-join parts ";")))))))

(defun ocra-sito-fontify (code lang)
  "CODE in LANG as HTML: spans styled by the faces Emacs gives it."
  (let ((mode (assoc lang ocra-sito-modes)))
    (if (not (and mode (fboundp (nth 1 mode))))
        (ocra-sito-esc code)
      (with-temp-buffer
        (insert code)
        (let ((inhibit-message t))
          (delay-mode-hooks (funcall (nth 1 mode)))
          (when (nth 2 mode) (ocra-lisp-mode 1))
          (font-lock-ensure))
        (let ((p (point-min)) (out nil))
          (while (< p (point-max))
            (let* ((n (next-single-property-change p 'face nil (point-max)))
                   (text (ocra-sito-esc (buffer-substring-no-properties p n)))
                   (style (ocra-sito--style (get-text-property p 'face))))
              (push (if style (format "<span style=\"%s\">%s</span>" style text) text) out)
              (setq p n)))
          (apply #'concat (nreverse out)))))))

(defun ocra-sito-code (code lang)
  "A block of CODE in LANG, as the site shows code."
  (format "<pre class=\"repl\" data-lang=\"%s\"><code>%s</code></pre>"
          (ocra-sito-esc lang) (ocra-sito-fontify (string-trim-right code) lang)))

;;;; Specimens: live in both themes, then their code

(defvar ocra-sito--specimen 0 "A counter, for ids of their own.")

(defun ocra-sito-specimen (html)
  "HTML, a component, live in Ocra and in Ocra Scura, with its code."
  (setq ocra-sito--specimen (1+ ocra-sito--specimen))
  (let ((copy (lambda (theme)
                (replace-regexp-in-string "{{id}}" (format "s%d-%s" ocra-sito--specimen theme)
                                          (string-trim html) t t))))
    (ocra-sito-h
     `(figure (:class "specimen")
              (div (:class "specimen__stage")
                   ,@(mapcar (lambda (theme)
                               `(div (:class "specimen__theme" :data-theme ,(symbol-name theme))
                                     (span (:class "specimen__label") ,(ocra--name theme))
                                     (div (:class "specimen__body") (raw ,(funcall copy theme)))))
                             '(light dark)))
              (details (:class "specimen__code")
                       (summary () "HTML")
                       (raw ,(ocra-sito-code (replace-regexp-in-string "{{id}}" "nome" (string-trim html) t t)
                                             "html")))))))

;;;; What a page shows, computed: #+OCRA: NAME ARGS

(defun ocra-sito--ratio (a b)
  "WCAG contrast of colours A and B, hex."
  (let ((lum (lambda (h)
               (let ((ch (lambda (i)
                           (let ((x (/ (string-to-number (substring h i (+ i 2)) 16) 255.0)))
                             (if (<= x 0.04045) (/ x 12.92) (expt (/ (+ x 0.055) 1.055) 2.4))))))
                 (+ (* 0.2126 (funcall ch 1)) (* 0.7152 (funcall ch 3)) (* 0.0722 (funcall ch 5)))))))
    (let ((x (funcall lum a)) (y (funcall lum b)))
      (/ (+ (max x y) 0.05) (+ (min x y) 0.05)))))

(defun ocra-sito--grade (r)
  (cond ((>= r 7) "AAA") ((>= r 4.5) "AA") (t "—")))

(defconst ocra-sito-color-groups
  '((grounds "Superfici" "Dove sta il testo: la pagina e i suoi livelli."
             surface surface-raised surface-sunken surface-lead surface-lead-strong)
    (texts "Inchiostri" "Il testo, e ciò che il testo dice con un colore."
           ink ink-muted primary on-primary focus)
    (fields "Campi" "Colori sotto l'inchiostro: la selezione, la ricerca, le righe."
            selection search line)
    (outcomes "Esiti" "Sempre accanto a una parola, mai da soli."
              cinabro terraverde)
    (code "Codice" "Ciò che il valutatore fa di ogni parola."
          syn-keyword syn-value syn-apply syn-type syn-special syn-member syn-comment syn-paren)
    (pigments "Pigmenti" "Uguali nei due temi: la materia di Ocra."
              ocra ocra-pastello ocra-terra nero))
  "Every colour of Ocra, once, in the group the site shows it in.")

(defun ocra-sito--ground-of (name)
  "The ground a colour NAME is read on, for its contrast: nil if it is a ground."
  (pcase name
    ((or 'surface 'surface-raised 'surface-sunken 'surface-lead 'surface-lead-strong
         'selection 'search 'line 'ocra 'ocra-pastello 'ocra-terra 'nero) nil)
    ('on-primary 'primary)
    ('primary 'surface)
    (_ 'surface)))

(defun ocra-sito--swatch (hex &optional label)
  `(span (:class "swatch" :style ,(format "background:%s" hex) :title ,hex)
         ,(and label `(span (:class "visually-hidden") ,label))))

(defun ocra-sito-show-colori (group)
  "The colours of GROUP in `ocra-sito-color-groups', a table in both themes."
  (let* ((g (assq group ocra-sito-color-groups)))
    `(table (:class "table colors")
            (thead () (tr () (th () "Ruolo") (th () "Ocra") (th () "Ocra Scura") (th () "Uso")))
            (tbody ()
                   ,@(mapcar
                      (lambda (name)
                        (let* ((row (assq name ocra-colors))
                               (ground (ocra-sito--ground-of name))
                               (cell (lambda (theme)
                                       (let ((hex (ocra-color name theme)))
                                         `(td (:class "colors__cell")
                                              ,(ocra-sito--swatch hex)
                                              (code () ,hex)
                                              ,(and ground
                                                    (let ((r (ocra-sito--ratio (substring hex 0 7) (ocra-color ground theme))))
                                                      `(span (:class "colors__ratio" :title ,(format "su %s" ground))
                                                             ,(format "%.1f:1 %s" r (ocra-sito--grade r))))))))))
                          `(tr () (td () (code () ,(symbol-name name)))
                               ,(funcall cell 'light) ,(funcall cell 'dark)
                               (td (:class "type-body-small") ,(ocra-usage row 'it)))))
                      (nthcdr 3 g))))))

(defun ocra-sito-show-gruppo-colori (group)
  "The title and the sentence of GROUP, then its table."
  (let ((g (assq group ocra-sito-color-groups)))
    `((h3 () ,(nth 1 g)) (p () ,(nth 2 g)) ,(ocra-sito-show-colori group))))

(defun ocra-sito-show-tavolozza ()
  "The palette at a glance: one band a theme, the grounds and the inks on them."
  `(div (:class "palette")
        ,@(mapcar
           (lambda (theme)
             `(div (:class "palette__theme" :data-theme ,(symbol-name theme))
                   (p (:class "palette__name type-label") ,(ocra--name theme))
                   (div (:class "palette__row")
                        ,@(mapcar (lambda (n)
                                    `(div (:class "palette__chip" :style ,(format "background:var(--%s)" n))
                                          (span (:class "type-caption") ,(symbol-name n))))
                                  '(surface-sunken surface surface-raised surface-lead selection search)))
                   (p (:class "palette__inks")
                      ,@(mapcar (lambda (n) `((span (:style ,(format "color:var(--%s)" n)) ,(symbol-name n)) " "))
                                '(ink ink-muted syn-keyword syn-apply syn-value syn-type syn-special syn-member
                                      syn-comment syn-paren cinabro terraverde)))))
           '(light dark))))

(defconst ocra-sito-text-roles
  '(ink ink-muted focus cinabro terraverde syn-keyword syn-value syn-apply syn-type
        syn-special syn-member syn-comment syn-paren)
  "The colours that are text, measured on every ground.")

(defun ocra-sito-show-contrasto (theme)
  "Every text colour on every surface of THEME: the ratio, measured."
  (let ((grounds '(surface surface-raised surface-sunken surface-lead)))
    `(table (:class "table table--dense contrast" :data-theme ,(symbol-name theme))
            (caption () ,(format "%s: il contrasto di ogni inchiostro su ogni superficie (WCAG 2)" (ocra--name theme)))
            (thead () (tr () (th () "Inchiostro")
                          ,@(mapcar (lambda (g) `(th () (code () ,(symbol-name g)))) grounds)))
            (tbody ()
                   ,@(mapcar
                      (lambda (text)
                        `(tr () (th (:scope "row") (code () ,(symbol-name text)))
                             ,@(mapcar
                                (lambda (g)
                                  (let ((r (ocra-sito--ratio (ocra-color text theme) (ocra-color g theme))))
                                    `(td (:class ,(concat "contrast__cell" (if (< r 4.5) " contrast__cell--low" ""))
                                             :style ,(format "background:var(--%s);color:var(--%s)" g text))
                                         ,(format "%.1f" r) " " (small () ,(ocra-sito--grade r)))))
                                grounds)))
                      ocra-sito-text-roles)))))

(defun ocra-sito-show-contrasto-sommario ()
  "How many pairs are measured, and the least of them."
  (let ((pairs 0) (least nil))
    (dolist (theme '(light dark))
      (dolist (text ocra-sito-text-roles)
        (dolist (g '(surface surface-raised surface-sunken))
          (let ((r (ocra-sito--ratio (ocra-color text theme) (ocra-color g theme))))
            (setq pairs (1+ pairs))
            (when (or (null least) (< r (car least)))
              (setq least (list r text g theme)))))))
    `(p (:class "summary")
        (strong () ,(format "%d coppie" pairs)) " di inchiostro e superficie, nei due temi. La più bassa è "
        (code () ,(symbol-name (nth 1 least))) " su " (code () ,(symbol-name (nth 2 least)))
        ,(subst-char-in-string ?. ?, (format " in %s: %.2f:1, sopra la soglia di 4,5:1" (ocra--name (nth 3 least)) (car least)))
        ".")))

(defun ocra-sito-show-ansi ()
  "The sixteen colours of the terminal, in both themes."
  (let ((names '("nero" "rosso" "verde" "giallo" "blu" "magenta" "ciano" "bianco")))
    `(div (:class "ansi")
          ,@(mapcar
             (lambda (theme)
               `(div (:class "ansi__theme" :data-theme ,(symbol-name theme))
                     (p (:class "type-label") ,(ocra--name theme))
                     ,@(mapcar
                        (lambda (half)
                          `(div (:class "ansi__row")
                                ,@(seq-map-indexed
                                   (lambda (hex i)
                                     `(div (:class "ansi__cell")
                                           ,(ocra-sito--swatch hex)
                                           (span (:class "type-caption")
                                                 ,(format "%d %s" (+ i (* 8 half)) (nth i names)))
                                           (code () ,hex)))
                                   (seq-subseq (ocra-ansi-of theme) (* 8 half) (* 8 (1+ half))))))
                        '(0 1))))
             '(light dark)))))

(defun ocra-sito--family-name (role)
  "The first name of the stack of the family ROLE, without its quotes."
  (string-trim (car (split-string (cadr (assq role (ocra-forma 'family))) ",")) "\"" "\""))

(defun ocra-sito-show-famiglie ()
  "The three hands of Ocra, each with its usage."
  `(div (:class "families")
        ,@(mapcar
           (lambda (r)
             `(div (:class "families__one")
                   (p (:class "families__sample" :style ,(format "font-family:var(--font-%s)" (car r)))
                      "Aa Bb Cc Gg Qq & ( ) 0123456789")
                   (p (:class "type-label") ,(format "%s" (car r)) " "
                      (span (:class "type-caption") ,(ocra-sito--family-name (car r))))
                   (p (:class "type-body-small") ,(ocra-usage r 'it))))
           (seq-remove (lambda (r) (eq (car r) 'serif)) (ocra-forma 'family)))))

(defun ocra-sito-show-scala-tipo ()
  "The type scale: each style as it is, and what it is made of."
  `(div (:class "typescale")
        ,@(mapcar
           (lambda (r)
             (pcase-let ((`(,name ,family ,size ,line ,weight . ,_) r) (usage (ocra-usage r 'it)))
               `(div (:class "typescale__row")
                     (div (:class "typescale__spec")
                          (code () ,(format "type-%s" name))
                          (span (:class "type-caption")
                                ,(format "%s %d/%d · %d" (ocra-sito--family-name family) size line weight)))
                     (div (:class "typescale__sample" :style ,(format "font:var(--type-%s)" name))
                          ,(pcase name
                             ('display "Ocra") ('headline "Terra e nero di vite")
                             ('title "Il valore e l'applicazione") ('subtitle "Una superficie sopra la pagina")
                             ((or 'code 'code-small) "(apply f (list 1 2 3))")
                             ('label "Salva il file") ('caption "Modificato 3 minuti fa")
                             (_ "L'intonaco si stende a giornate: quanto se ne dipinge prima che asciughi.")))
                     (p (:class "typescale__usage type-body-small") ,usage))))
           (ocra-forma 'type))))

(defun ocra-sito-show-spazi ()
  "The space scale: each step as a bar."
  `(table (:class "table spaces")
          (thead () (tr () (th () "Token") (th (:class "num") "px") (th () "") (th () "Uso")))
          (tbody ()
                 ,@(mapcar (lambda (r)
                             `(tr () (td () (code () ,(symbol-name (car r))))
                                  (td (:class "num") ,(cadr r))
                                  (td () (span (:class "spaces__bar" :style ,(format "width:var(--%s)" (car r)))))
                                  (td (:class "type-body-small") ,(ocra-usage r 'it))))
                           (ocra-forma 'space)))))

(defun ocra-sito-show-griglia ()
  "A paragraph on the grid of 4: the lines show it."
  `(div (:class "grid-demo")
        (p (:class "grid-demo__text")
           "Ogni riga di testo è alta un multiplo di 4: il corpo 32, le etichette 24, le didascalie 20. "
           "Anche gli spazi lo sono, così una scheda accanto a un paragrafo cade sulla stessa riga.")
        (div (:class "card grid-demo__card")
             (p (:class "card__title") "Scheda")
             (p (:class "card__meta") "padding space-6, gap space-4"))))

(defun ocra-sito-show-forme ()
  "The three shapes and what each means."
  `(div (:class "shapes")
        ,@(mapcar
           (lambda (r)
             `(div (:class "shapes__one")
                   (div (:class "shapes__figure" :style ,(format "border-radius:var(--%s)" (car r))))
                   (p (:class "type-label") (code () ,(symbol-name (car r))) " " ,(cadr r))
                   (p (:class "type-body-small") ,(ocra-usage r 'it))))
           (ocra-forma 'radius))))

(defun ocra-sito-show-elevazione ()
  "The four levels, one inside the other."
  `(div (:class "elevation")
        ,@(mapcar
           (lambda (r)
             `(div (:class "elevation__level" :style ,(format "background:var(--%s)" (nth 1 r)))
                   (p (:class "type-label") ,(format "%s" (car r))
                      (span (:class "type-caption") ,(format "  livello %+d · %s" (nth 2 r) (nth 1 r))))
                   (p (:class "type-body-small") ,(ocra-usage r 'it))))
           (ocra-forma 'elevation))))

(defun ocra-sito--bezier-path (css)
  "The SVG path of a css cubic-bezier, in a box of 100."
  (let* ((n (mapcar #'string-to-number
                    (split-string (replace-regexp-in-string "[^0-9., ]" "" css) "[, ]+" t))))
    (format "M0,100 C%s,%s %s,%s 100,0"
            (* 100 (nth 0 n)) (- 100 (* 100 (nth 1 n))) (* 100 (nth 2 n)) (- 100 (* 100 (nth 3 n))))))

(defun ocra-sito-show-movimento ()
  "Durations and curves, with a thing that moves by them."
  (let ((rows (ocra-forma 'motion)))
    `((table (:class "table")
             (thead () (tr () (th () "Token") (th () "Valore") (th () "Quando")))
             (tbody ()
                    ,@(mapcar (lambda (r) `(tr () (td () (code () ,(symbol-name (car r)))) (td () (code () ,(cadr r)))
                                               (td (:class "type-body-small") ,(ocra-usage r 'it))))
                              rows)))
      (div (:class "curves")
           ,@(mapcar
              (lambda (r)
                `(figure (:class "curves__one")
                         (svg (:viewBox "-4 -4 108 108" :class "curves__svg" :role "img"
                                        :aria-label ,(format "La curva %s" (car r)))
                              (rect (:x "0" :y "0" :width "100" :height "100" :class "curves__box"))
                              (path (:d ,(ocra-sito--bezier-path (cadr r)) :class "curves__path")))
                         (figcaption () (code () ,(symbol-name (car r))))
                         (div (:class "curves__track")
                              (span (:class "curves__dot"
                                            :style ,(format "transition-timing-function:var(--%s)" (car r)))))))
              (seq-filter (lambda (r) (string-prefix-p "easing-" (symbol-name (car r)))) rows))))))

(defun ocra-sito--core-group-p (group)
  "Non-nil if GROUP is Neovim's own, not a plugin's."
  (not (string-match-p "\\`\\(Neotest\\|Avante\\|GitSigns\\|Telescope\\|Lsp\\|Diagnostic\\)" (symbol-name group))))

(defun ocra-sito--role-faces (role)
  "The Emacs faces whose text is ROLE."
  (mapcar #'car (seq-filter (lambda (row) (eq (nth 1 row) role)) ocra-theme-faces)))

(defun ocra-sito-show-ruoli-codice ()
  "The roles of code: what each colours, in Emacs and in Neovim."
  (let ((rows '((syn-keyword "la struttura: forme speciali, macro" "defun let when")
                (syn-apply "ciò che si applica: l'operatore di una chiamata" "message mapcar")
                (syn-value "un valore, ciò che valuta a sé" "\"testo\" 42 'simbolo")
                (syn-type "un tipo" "string integer")
                (syn-special "il caso a parte: escape, etichette, avvisi" "\\n TODO")
                (syn-member "un campo, una proprietà" ".nome :campo")
                (syn-comment "ciò che non si valuta" ";; perché")
                (syn-paren "le parentesi, un passo indietro" "( ) [ ]"))))
    `(table (:class "table roles")
            (thead () (tr () (th () "Ruolo") (th () "Esempio") (th () "Che cosa") (th () "Facce di Emacs") (th () "Gruppi di Neovim")))
            (tbody ()
                   ,@(mapcar
                      (lambda (r)
                        (let ((role (car r)))
                          `(tr () (td () (code () ,(symbol-name role)))
                               (td () (code (:style ,(concat (format "color:var(--%s)" role)
                                                             (pcase role ('syn-keyword ";font-weight:700")
                                                               ((or 'syn-type 'syn-comment) ";font-style:italic") (_ ""))))
                                            ,(nth 2 r)))
                               (td (:class "type-body-small") ,(nth 1 r))
                               (td (:class "type-body-small")
                                   ,(string-join (mapcar (lambda (f) (string-remove-prefix "font-lock-" (string-remove-suffix "-face" (symbol-name f))))
                                                         (seq-filter (lambda (f) (string-prefix-p "font-lock" (symbol-name f)))
                                                                     (ocra-sito--role-faces role)))
                                                 ", "))
                               (td (:class "type-body-small")
                                   ,(string-join (mapcar (lambda (g) (symbol-name (car g)))
                                                         (seq-take (seq-filter (lambda (g) (and (eq (nth 1 g) role) (ocra-sito--core-group-p (car g))))
                                                                     ocra-nvim-groups)
                                                         6))
                                                 ", ")))))
                      rows)))))

(defun ocra-sito-show-facce-emacs ()
  "Every face of the Emacs themes, and the roles that colour it."
  (let ((role (lambda (x) (cond ((null x) "") ((symbolp x) (symbol-name x)) (t (format "%s" x))))))
    `(table (:class "table table--dense faces")
            (thead () (tr () (th () "Faccia") (th () "Testo") (th () "Fondo") (th () "Stile") (th () "Così")))
            (tbody ()
                   ,@(mapcar
                      (lambda (row)
                        (pcase-let ((`(,face ,text ,bg . ,styles) row))
                          `(tr () (td () (code () ,(symbol-name face)))
                               (td () ,(funcall role text)) (td () ,(funcall role bg))
                               (td () ,(mapconcat (lambda (s) (format "%s" s)) styles " "))
                               (td () (span (:class "faces__sample"
                                                    :style ,(string-join
                                                             (delq nil (list (and text (symbolp text) (format "color:var(--%s)" text))
                                                                             (and (consp text) (format "color:%s" (ocra-theme--color text 'light)))
                                                                             (and bg (symbolp bg) (format "background:var(--%s)" bg))
                                                                             (and (consp bg) (format "background:%s" (ocra-theme--color bg 'light)))
                                                                             (and (memq 'bold styles) "font-weight:700")
                                                                             (and (memq 'italic styles) "font-style:italic")
                                                                             (and (memq 'underline styles) "text-decoration:underline")
                                                                             (and (assq 'wave styles)
                                                                                  (format "text-decoration:underline wavy var(--%s)" (cadr (assq 'wave styles))))))
                                                             ";"))
                                                 "Abc")))))
                      ocra-theme-faces)))))

(defun ocra-sito-show-facce-di (prefix)
  "The rows of the Emacs table whose face begins with PREFIX, and their role."
  (let ((ocra-theme-faces (seq-filter (lambda (row) (string-prefix-p prefix (symbol-name (car row))))
                                      ocra-theme-faces)))
    (ocra-sito-show-facce-emacs)))

(defun ocra-sito-show-gruppi-nvim ()
  "Every highlight group of Neovim's colorscheme."
  `(table (:class "table table--dense faces")
          (thead () (tr () (th () "Gruppo") (th () "fg") (th () "bg") (th () "Stile") (th () "Così")))
          (tbody ()
                 ,@(mapcar
                    (lambda (g)
                      (pcase-let ((`(,name ,fg ,bg ,style) g))
                        `(tr () (td () (code () ,(symbol-name name)))
                             (td () ,(if fg (symbol-name fg) "")) (td () ,(if bg (symbol-name bg) ""))
                             (td () ,(if style (symbol-name style) ""))
                             (td () (span (:class "faces__sample"
                                                  :style ,(string-join
                                                           (delq nil (list (and fg (format "color:var(--%s)" fg))
                                                                           (and bg (format "background:var(--%s)" bg))
                                                                           (pcase style ('bold "font-weight:700") ('italic "font-style:italic"))))
                                                           ";"))
                                               "Abc")))))
                    ocra-nvim-groups))))

(defun ocra-sito-show-claude ()
  "The keys of the Claude Code theme, in both themes."
  `(table (:class "table table--dense colors")
          (thead () (tr () (th () "Chiave") (th () "Ocra") (th () "Ocra Scura")))
          (tbody ()
                 ,@(mapcar (lambda (o)
                             `(tr () (td () (code () ,(symbol-name (car o))))
                                  ,@(mapcar (lambda (theme)
                                              (let ((hex (ocra--pick o theme)))
                                                `(td (:class "colors__cell") ,(ocra-sito--swatch hex) (code () ,hex))))
                                            '(light dark))))
                           ocra-claude-overrides))))

(defun ocra-sito-show-token-css ()
  "Every css variable Ocra writes: the colours in both themes, then the form."
  (let ((form (with-temp-buffer
                (insert (ocra--form-decls))
                (mapcar (lambda (d) (split-string d ":" nil)) (split-string (buffer-string) ";" t)))))
    `((h3 () "Colore")
      (table (:class "table table--dense colors")
             (thead () (tr () (th () "Variabile") (th () "Ocra") (th () "Ocra Scura")))
             (tbody ()
                    ,@(mapcar (lambda (c)
                                `(tr () (td () (code () ,(format "--%s" (car c))))
                                     ,@(mapcar (lambda (theme) `(td (:class "colors__cell") ,(ocra-sito--swatch (ocra-color (car c) theme))
                                                                    (code () ,(ocra-color (car c) theme))))
                                               '(light dark))))
                              ocra-colors)))
      (h3 () "Forma")
      (table (:class "table table--dense")
             (thead () (tr () (th () "Variabile") (th () "Valore")))
             (tbody ()
                    ,@(mapcar (lambda (d) `(tr () (td () (code () ,(car d))) (td () (code () ,(string-join (cdr d) ":")))))
                              form))))))

(defconst ocra-sito-outputs
  '(("css" "css/ocra.css" "I siti: i token nei due temi e i componenti.")
    ("tailwind" "css/ocra-tailwind.css" "Una webapp con Tailwind v4: le utilità leggono le variabili.")
    ("tokens" "tokens/ocra.tokens.json" "I token, formato W3C (DTCG 2025.10), Ocra. tokens-dark: Ocra Scura.")
    ("nvim" "nvim/colors/ocra.lua" "Neovim: un colorscheme, chiaro o scuro secondo background.")
    ("tmux" "tmux/ocra.conf" "tmux: barra, selezione, messaggi. tmux-light: Ocra.")
    ("ghostty" "ghostty/themes/Ocra Scura" "Ghostty. ghostty-light: Ocra.")
    ("wezterm" "wezterm/colors/Ocra Scura.toml" "WezTerm. wezterm-light: Ocra.")
    ("osc" "osc/ocra-scura" "Sequenze che ricolorano il terminale che gira. osc-light: Ocra.")
    ("claude" "claude/themes/ocra.json" "Claude Code, chiaro. claude-dark: Ocra Scura."))
  "What `ocra-batch' writes, where the package puts it, and for whom.")

(defun ocra-sito-show-uscite ()
  `(table (:class "table")
          (thead () (tr () (th () "Uscita") (th () "Nel pacchetto") (th () "Per")))
          (tbody ()
                 ,@(mapcar (lambda (o) `(tr () (td () (code () ,(car o))) (td () (code () ,(concat "share/ocra/" (nth 1 o))))
                                            (td (:class "type-body-small") ,(nth 2 o))))
                           ocra-sito-outputs))))

(defun ocra-sito-show-estratto (what &optional lines lang)
  "The first LINES lines of the output WHAT, as it is written."
  (let* ((text (ocra-output what))
         (all (split-string text "\n"))
         (shown (seq-take all (or lines 12))))
    `(raw ,(ocra-sito-code (concat (string-join shown "\n")
                                   (if (> (length all) (length shown))
                                       (format "\n… (%d righe in tutto)" (length all)) ""))
                           (or lang "text")))))

(defun ocra-sito-show-sezioni ()
  "The index: a card for every group of pages."
  `(div (:class "sections")
        ,@(mapcar
           (lambda (g)
             `(div (:class "card sections__card")
                   (h2 (:class "card__title") ,(car g))
                   (ul (:class "sections__list")
                       ,@(mapcar (lambda (p) `(li () (a (:href ,(format "%s.html" (car p))) ,(cadr p)))) (cdr g)))))
           (cdr ocra-sito-pages))))

(defun ocra-sito-show-segno (&optional size)
  "Ocra's mark: a square field and a round end, eval and apply."
  `(raw ,(ocra-sito-mark (or size 96))))

(defun ocra-sito-mark (size)
  "The mark as SVG text, SIZE pixels: a field of ochre (eval) and a round of ink (apply)."
  (format "<svg class=\"mark\" width=\"%d\" height=\"%d\" viewBox=\"0 0 48 48\" role=\"img\" aria-label=\"Ocra\"><rect x=\"4\" y=\"4\" width=\"28\" height=\"28\" fill=\"%s\"/><circle cx=\"32\" cy=\"32\" r=\"12\" fill=\"currentColor\"/></svg>"
          size size (ocra-color 'ocra 'light)))

;;;; Values, computed while the site is built

(defun ocra-sito-show-misure (kind)
  "The rows of KIND in ocra-forma.eld: token, css value, what it is for."
  `(table (:class "table")
          (thead () (tr () (th () "Token") (th () "Valore") (th () "Dove")))
          (tbody ()
                 ,@(mapcar (lambda (r)
                             `(tr () (td () (code () ,(symbol-name (car r))))
                                  (td () (code () ,(format "%s" (cadr r))))
                                  (td (:class "type-body-small") ,(ocra-usage r 'it))))
                           (ocra-forma kind)))))

(defun ocra-sito-show-valuta (&rest forms)
  "FORMS evaluated now, as a REPL shows them: each form, then its value after ⇒.
The values on the site are the ones the code gives, not copies."
  `(pre (:class "repl" :data-lang "emacs-lisp")
        (code ()
              ,@(mapcar (lambda (form)
                          `((raw ,(ocra-sito-fontify (let ((print-quoted t)) (prin1-to-string form)) "emacs-lisp"))
                            (span (:class "val") ,(let ((print-quoted t) (print-length 6))
                                                    (prin1-to-string (eval form t))))))
                        forms))))

;;;; The backend: Org's HTML, with Ocra's specimens, keywords and code

(defun ocra-sito--keyword (keyword _contents info)
  (if (equal (org-element-property :key keyword) "OCRA")
      (let* ((value (org-element-property :value keyword))
             (form (car (read-from-string (concat "(" value ")"))))
             (fn (intern (format "ocra-sito-show-%s" (car form)))))
        (unless (fboundp fn) (error "Ocra's site has no `%s'" (car form)))
        (ocra-sito-h (apply fn (cdr form))))
    (org-html-keyword keyword nil info)))

(defun ocra-sito--export-block (block contents info)
  (if (equal (org-element-property :type block) "OCRA")
      (ocra-sito-specimen (org-element-property :value block))
    (org-html-export-block block contents info)))

(defun ocra-sito--src-block (block _contents _info)
  (ocra-sito-code (org-element-property :value block)
                  (or (org-element-property :language block) "text")))

(org-export-define-derived-backend 'ocra-sito 'html
  :translate-alist '((keyword . ocra-sito--keyword)
                     (export-block . ocra-sito--export-block)
                     (src-block . ocra-sito--src-block)))

(defun ocra-sito--slug (s)
  "S as an id: lower case, letters and digits, dashes between."
  (let ((s (downcase (ucs-normalize-NFD-string s))))
    (string-trim (replace-regexp-in-string "[^a-z0-9]+" "-" (replace-regexp-in-string "[^[:ascii:]]" "" s))
                 "-+" "-+")))

(defun ocra-sito--ids ()
  "Give every headline of this buffer an id from its title, so that links stay."
  (org-map-entries
   (lambda ()
     (unless (org-entry-get nil "CUSTOM_ID")
       (org-entry-put nil "CUSTOM_ID" (ocra-sito--slug (org-get-heading t t t t)))))))

(defun ocra-sito--body (file)
  "The page FILE as HTML: its body, and its subtitle."
  (with-temp-buffer
    (insert-file-contents file)
    (let ((default-directory (file-name-directory file))
          (org-export-use-babel nil)
          (org-html-checkbox-type 'html)
          (org-html-prefer-user-labels t)
          (org-html-toplevel-hlevel 2))
      (delay-mode-hooks (org-mode))
      (ocra-sito--ids)
      (let ((subtitle (cadr (assoc "SUBTITLE" (org-collect-keywords '("SUBTITLE"))))))
        ;; Org writes a bare <table> in html5: Ocra's tables are .table
        (list (replace-regexp-in-string
               "<table>" "<table class=\"table\">"
               (org-export-as 'ocra-sito nil nil t
                              '(:with-toc nil :section-numbers nil :with-title nil
                                :html-doctype "html5" :html-html5-fancy t))
               t t)
              subtitle)))))

;;;; The page around the body

(defun ocra-sito--nav (current)
  `(nav (:class "lead rail" :aria-label "Sezioni")
        ,@(mapcar
           (lambda (g)
             `((p (:class "lead__group") ,(car g))
               (ul ()
                   ,@(mapcar (lambda (p)
                               `(li () (a (:href ,(format "%s.html" (car p))
                                                 :aria-current ,(and (eq (car p) current) "page"))
                                          ,(cadr p))))
                             (cdr g)))))
           ocra-sito-pages)))

(defun ocra-sito--pager (page)
  (let* ((flat (ocra-sito--flat))
         (i (seq-position flat page (lambda (a b) (eq (car a) b))))
         (prev (and (> i 0) (nth (1- i) flat)))
         (next (nth (1+ i) flat)))
    `(nav (:class "pager" :aria-label "Pagine")
          ,(if prev `(a (:class "pager__prev" :href ,(format "%s.html" (car prev)))
                        (span (:class "type-caption") "Indietro") (span () ,(cadr prev)))
             '(span ()))
          ,(and next `(a (:class "pager__next" :href ,(format "%s.html" (car next)))
                         (span (:class "type-caption") "Avanti") (span () ,(cadr next)))))))

(defconst ocra-sito-script
  "(function(){var k='ocra-theme',r=document.documentElement,b=document.getElementById('theme');
function get(){try{return localStorage.getItem(k)}catch(e){return null}}
function set(v){try{v?localStorage.setItem(k,v):localStorage.removeItem(k)}catch(e){}}
function show(v){if(v)r.setAttribute('data-theme',v);else r.removeAttribute('data-theme');
b.textContent=v==='light'?'Tema: Ocra':v==='dark'?'Tema: Ocra Scura':'Tema: come il sistema';}
show(get());b.addEventListener('click',function(){var v=get(),n=v===null?'light':v==='light'?'dark':null;set(n);show(n);});
var d=document.querySelector('details.rail-box'),m=window.matchMedia('(min-width: {{breakpoint-wide}})');
function fit(){if(d)d.open=m.matches;}fit();m.addEventListener('change',fit);})();"
  "The theme button: as the system, Ocra, Ocra Scura, kept in the browser; and the rail.")

(defun ocra-sito--form-value (name)
  "The css value of the form token NAME, wherever it is in `ocra-forma'."
  (seq-some (lambda (kind) (cadr (assq name (cdr kind)))) ocra-forma))

(defun ocra-sito--fill (text)
  "TEXT with {{name}} replaced by the form token NAME: media queries cannot read var()."
  (replace-regexp-in-string
   "{{\\([a-z0-9-]+\\)}}"
   (lambda (m) (let ((v (ocra-sito--form-value (intern (match-string 1 m)))))
                 (or v (error "No form token %s" (match-string 1 m)))))
   text t t))

(defun ocra-sito--page (page title group body subtitle)
  (concat
   "<!DOCTYPE html>\n"
   (ocra-sito-h
    `(html (:lang "it")
           (head ()
                 (meta (:charset "utf-8"))
                 (meta (:name "viewport" :content "width=device-width, initial-scale=1"))
                 (title () ,(if (eq page 'index) "Ocra — il linguaggio grafico di avit-io" (format "%s — Ocra" title)))
                 (meta (:name "description" :content ,(or subtitle "Ocra, il linguaggio grafico di avit-io.")))
                 (link (:rel "icon" :href "segno.svg" :type "image/svg+xml"))
                 (link (:rel "stylesheet" :href "ocra.css"))
                 (link (:rel "stylesheet" :href "sito.css"))
                 ;; the chosen theme, before the first paint: no flash of the other one
                 (script () (raw "try{var t=localStorage.getItem('ocra-theme');if(t)document.documentElement.setAttribute('data-theme',t)}catch(e){}")))
           (body (:class ,(format "page-%s" page))
                 (a (:class "skip" :href "#main") "Vai al contenuto")
                 (header (:class "bar")
                         (a (:class "bar__home" :href "index.html")
                            (raw ,(ocra-sito-mark 28)) (span (:class "bar__name") "Ocra"))
                         (span (:class "bar__tag type-caption") "il linguaggio grafico di avit-io")
                         (span (:class "bar__space"))
                         (button (:class "btn btn--quiet btn--compact" :id "theme" :type "button") "Tema")
                         (a (:class "btn btn--text btn--compact" :href ,ocra-sito-repo) "GitHub"))
                 (div (:class "layout")
                      (details (:class "rail-box" :open t)
                               (summary (:class "rail-box__summary") "Sezioni")
                               ,(ocra-sito--nav page))
                      (main (:id "main" :class "main")
                            ,(and (not (eq page 'index))
                                  `(p (:class "main__group type-caption") ,group))
                            (h1 (:class ,(if (eq page 'index) "type-display" "type-headline"))
                                ,(if (eq page 'index) "Ocra" title))
                            ,(and subtitle `(p (:class "lede") ,subtitle))
                            (raw ,body)
                            ,(ocra-sito--pager page)
                            (footer (:class "foot type-caption")
                                    (p () "Ogni colore, misura e rapporto di contrasto di questa pagina è calcolato da "
                                       (a (:href ,(concat ocra-sito-repo "/blob/main/lisp/ocra.eld")) "ocra.eld")
                                       " e "
                                       (a (:href ,(concat ocra-sito-repo "/blob/main/lisp/ocra-forma.eld")) "ocra-forma.eld")
                                       " mentre il sito si costruisce. "
                                       (a (:href ,(format "%s/blob/main/sito/%s.org" ocra-sito-repo page)) "Il testo di questa pagina")
                                       "."))))
                 (script () (raw ,(ocra-sito--fill ocra-sito-script))))))
   "\n"))

(defun ocra-sito-build ()
  "Write the site: a page for every entry of `ocra-sito-pages', the styles, the mark."
  (make-directory ocra-sito-dest t)
  (setq ocra-sito--specimen 0)
  (dolist (p (ocra-sito--flat))
    (let* ((page (car p))
           (file (expand-file-name (format "sito/%s.org" page) ocra-sito-root)))
      (unless (file-exists-p file) (error "No page sito/%s.org" page))
      (pcase-let ((`(,body ,subtitle) (ocra-sito--body file)))
        (with-temp-file (expand-file-name (format "%s.html" page) ocra-sito-dest)
          (insert (ocra-sito--page page (nth 1 p) (nth 2 p) body subtitle))))
      (message "%s.html" page)))
  (let ((coding-system-for-write 'utf-8-unix))
    (with-temp-file (expand-file-name "ocra.css" ocra-sito-dest) (insert (ocra-css)))
    (with-temp-file (expand-file-name "sito.css" ocra-sito-dest)
      (insert (ocra-sito--fill (with-temp-buffer
                                 (insert-file-contents (expand-file-name "sito/sito.css" ocra-sito-root))
                                 (buffer-string)))))
    (with-temp-file (expand-file-name "segno.svg" ocra-sito-dest)
      (insert (replace-regexp-in-string "currentColor" (ocra-color 'nero 'light) (ocra-sito-mark 48) t t)))
    (dolist (o '(("tokens" "ocra.tokens.json") ("tokens-dark" "ocra-scura.tokens.json")))
      (with-temp-file (expand-file-name (cadr o) ocra-sito-dest) (insert (ocra-output (car o)))))))

(provide 'sito)
;;; sito.el ends here
