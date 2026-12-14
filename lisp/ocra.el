;;; ocra.el --- Ocra: the visual system of avit-io, as data  -*- lexical-binding: t; -*-

;;; Commentary:
;; Ochre and nero di vite; eval is the field (squared surfaces, what you
;; read), apply is the action (round ends, what you press).  The palette
;; in ocra.eld is the one source: a page's stylesheet, the Tailwind theme
;; of a webapp, the editors and the terminals come from it.  It lived in
;; bottega until it had users of its own; now it is a repository, and a
;; flake whose package carries every output already written.
;;
;;   emacs --batch -L lisp -l ocra -f ocra-batch css
;;
;;   css        the stylesheet: tokens in both themes, then the classes
;;   tailwind   a Tailwind v4 @theme block over the same variables
;;   nvim       colors/ocra.lua for Neovim, both themes
;;   wezterm    a WezTerm scheme, Ocra Scura (wezterm-light: Ocra)
;;   ghostty    a Ghostty theme, Ocra Scura (ghostty-light: Ocra)
;;   tmux       tmux colours, Ocra Scura (tmux-light: Ocra)
;;   osc        escape sequences that recolour the running terminal (osc-light)
;;   claude     a Claude Code theme, for ~/.claude/themes/ocra.json
;;              (claude-dark: ocra-scura.json)
;;   tokens     the design tokens, W3C format (DTCG 2025.10), Ocra (tokens-dark: Ocra Scura)
;;
;; test/ocra-test.el measures the contrast: every text colour reads 4.5:1 on
;; its grounds, in both themes.
;; ponytail: the blog's main.css is still copied by hand.
;; ponytail: as a bottega library the tokens would be typed data and the
;; contrast a theorem, when bottega has the arithmetic (luminance needs
;; more than Nat).

;;; Code:

(require 'subr-x)
(require 'seq)
(require 'json)

(defconst ocra--directory
  (file-name-directory (or load-file-name buffer-file-name))
  "Where Ocra's palette lives: beside this file.")

(defun ocra-read (&optional file)
  "Ocra's palette, read from FILE (ocra.eld beside this file).
A list of (NAME LIGHT DARK USAGE)."
  (with-temp-buffer
    (insert-file-contents (or file (expand-file-name "ocra.eld" ocra--directory)))
    (read (current-buffer))))

;; The data files sit beside this one, compiled or not: ocra.eld (colour), ocra-forma.eld (form),
;; ocra-componenti.css (the components). A package carries the three with the code.
(defconst ocra-colors (ocra-read)
  "Ocra's palette: (NAME LIGHT DARK USAGE), the roles first, then the pigments.")

(defconst ocra-forma (ocra-read (expand-file-name "ocra-forma.eld" ocra--directory))
  "Ocra's form: (KIND ROW...), KIND one of family, type, space, radius,
border, elevation, motion, layout.")

(defun ocra-forma (kind)
  "The rows of KIND in `ocra-forma': family, type, space, radius, …"
  (or (cdr (assq kind ocra-forma)) (error "Ocra has no form `%s'" kind)))

(defconst ocra-fonts
  (mapcar (lambda (row) (list (car row) (cadr row))) (ocra-forma 'family))
  "The families: (ROLE STACK), from `ocra-forma'.")

(defconst ocra-font-url "https://fonts.googleapis.com/css2?family=Alegreya:ital,wght@0,400;0,700;0,800;1,400&family=Alegreya+Sans:wght@500;700&family=IBM+Plex+Mono:ital,wght@0,400;0,600;1,400&display=swap")

;;;; A row's usage, in English for the code, in Italian for the site

(defun ocra-usage (row &optional lang)
  "The usage of ROW, a row of ocra.eld or ocra-forma.eld, in LANG.
LANG `it' is the :it text, if the row has one; otherwise the English,
the last string before it."
  (let ((tail (memq :it row)))
    (if (and (eq lang 'it) tail)
        (cadr tail)
      (car (last (seq-filter #'stringp (seq-take row (- (length row) (length tail)))))))))

;;;; A theme is `light' or `dark'

(defun ocra--pick (row theme)
  "ROW is (NAME LIGHT DARK ...): the column of THEME."
  (nth (if (eq theme 'light) 1 2) row))

(defun ocra-color (name theme)
  "The colour NAME of Ocra in THEME, `light' or `dark'."
  (ocra--pick (assq name ocra-colors) theme))

(defun ocra--name (theme)
  (if (eq theme 'light) "Ocra" "Ocra Scura"))

(defun ocra--each (f list)
  "The texts of F on each element of LIST, one after another."
  (mapconcat f list ""))

;;;; css: the tokens, generated; then the components, a stylesheet that only reads tokens

(defun ocra--decls (theme)
  (mapconcat (lambda (c) (format "--%s:%s" (car c) (ocra--pick c theme)))
             ocra-colors ";"))

(defun ocra-type-css (row)
  "The `font' shorthand of a ROW of type: WEIGHT [italic] SIZE/LINE FAMILY."
  (pcase-let ((`(,_ ,family ,size ,line ,weight ,style . ,_) row))
    (format "%s%d %dpx/%dpx var(--font-%s)"
            (if (eq style 'italic) "italic " "") weight size line family)))

(defun ocra--form-decls ()
  "The tokens that do not change with the theme.
Families, type, space, shape, motion, layout."
  (string-join
   (append
    (mapcar (lambda (f) (format "--font-%s:%s" (car f) (cadr f))) ocra-fonts)
    (mapcar (lambda (r) (format "--type-%s:%s" (car r) (ocra-type-css r))) (ocra-forma 'type))
    (mapcar (lambda (r) (format "--%s:%dpx" (car r) (cadr r))) (ocra-forma 'space))
    (mapcar (lambda (r) (format "--%s:%s" (car r) (cadr r)))
            (append (ocra-forma 'radius) (ocra-forma 'border) (ocra-forma 'motion)
                    (ocra-forma 'layout))))
   ";"))

(defun ocra-components ()
  "The stylesheet of the components, beside this file.
It reads tokens and names no colour."
  (with-temp-buffer
    (insert-file-contents (expand-file-name "ocra-componenti.css" ocra--directory))
    (buffer-string)))

(defun ocra-css ()
  (concat
   (format "@import url(\"%s\");\n" ocra-font-url)
   ":root{color-scheme:light;" (ocra--decls 'light) ";" (ocra--form-decls) "}\n"
   "@media (prefers-color-scheme: dark){:root:not([data-theme=\"light\"]){color-scheme:dark;"
   (ocra--decls 'dark) "}}\n"
   ;; data-theme on any element: the page, or a panel that wears the other theme
   "[data-theme=\"light\"]{color-scheme:light;" (ocra--decls 'light) "}\n"
   "[data-theme=\"dark\"]{color-scheme:dark;" (ocra--decls 'dark) "}\n"
   (ocra-components)))

;;;; tailwind: the utilities read the variables, so the themes switch by themselves

(defun ocra-tailwind ()
  "A Tailwind v4 theme over Ocra's variables.
The spacing unit is 4px, as Ocra's: p-4 is space-4, 16px, and the names agree."
  (concat
   "@theme inline {\n"
   (ocra--each (lambda (c) (format "  --color-%s: var(--%s);\n" (car c) (car c))) ocra-colors)
   (ocra--each (lambda (f) (format "  --font-%s: var(--font-%s);\n" (car f) (car f))) ocra-fonts)
   "  --spacing: 4px;\n"
   (ocra--each (lambda (r)
                 (pcase-let ((`(,name ,_ ,size ,line ,weight . ,_) r))
                   (format "  --text-%s: %dpx;\n  --text-%s--line-height: %dpx;\n  --text-%s--font-weight: %d;\n"
                           name size name line name weight)))
               (ocra-forma 'type))
   (ocra--each (lambda (r) (format "  --%s: %s;\n" (car r) (cadr r))) (ocra-forma 'radius))
   (ocra--each (lambda (r) (format "  --ease-%s: %s;\n" (string-remove-prefix "easing-" (symbol-name (car r))) (cadr r)))
               (seq-filter (lambda (r) (string-prefix-p "easing-" (symbol-name (car r)))) (ocra-forma 'motion)))
   "}\n"
   "@custom-variant dark (&:where([data-theme=\"dark\"], [data-theme=\"dark\"] *));\n"))

;;;; Design tokens: the W3C format (DTCG 2025.10), one document a theme

;; A theme is a whole document: colour and form together, so that a tool reads one file. The
;; colours carry their role's usage as $description; form tokens are the same in both.
;; ponytail: one document with a resolver (the DTCG Resolver Module) when the tools read it.

(defconst ocra-tokens-schema "https://www.designtokens.org/schemas/2025.10/format.json")

(defun ocra--hex-components (hex)
  "HEX, #rrggbb or #rrggbbaa, as (COMPONENTS ALPHA).
The components are sRGB in 0..1, rounded to 4 places."
  (let ((c (lambda (i) (/ (round (* 10000 (/ (string-to-number (substring hex i (+ i 2)) 16) 255.0)))
                          10000.0))))
    (list (vector (funcall c 1) (funcall c 3) (funcall c 5))
          (if (= (length hex) 9) (funcall c 7) 1))))

(defun ocra--token (type value &optional description)
  (append `(("$type" . ,type) ("$value" . ,value))
          (and description `(("$description" . ,description)))))

(defun ocra--px (n) `(("value" . ,n) ("unit" . "px")))

(defun ocra--css-length (css)
  "A css length of Ocra (\"3px\", \"40em\", \"0\") as a DTCG dimension, or nil."
  (cond ((equal css "0") (ocra--px 0))
        ((string-match "\\`\\([0-9.]+\\)\\(px\\|rem\\)\\'" css)
         `(("value" . ,(string-to-number (match-string 1 css))) ("unit" . ,(match-string 2 css))))))

(defun ocra--stack (stack)
  "A css font stack as a list of names, quotes taken off."
  (vconcat (mapcar (lambda (s) (string-trim s "[ \"]+" "[ \"]+")) (split-string stack ","))))

(defun ocra-tokens-data (theme)
  "Ocra in THEME as a DTCG document: an alist ready for `json-encode'."
  `(("$schema" . ,ocra-tokens-schema)
    ("$description" . ,(format "%s: the tokens of avit-io/ocra, written by ocra.el." (ocra--name theme)))
    ("color"
     ,@(mapcar (lambda (c)
                 (let* ((hex (ocra--pick c theme)) (parts (ocra--hex-components hex)))
                   (cons (symbol-name (car c))
                         (ocra--token "color" `(("colorSpace" . "srgb") ("components" . ,(car parts))
                                                ("alpha" . ,(cadr parts)) ("hex" . ,(substring hex 0 7)))
                                      (nth 3 c)))))
               ocra-colors))
    ("font"
     ("family" ,@(mapcar (lambda (r) (cons (symbol-name (car r)) (ocra--token "fontFamily" (ocra--stack (cadr r)) (nth 2 r))))
                         (ocra-forma 'family))))
    ("type"
     ,@(mapcar (lambda (r)
                 (pcase-let ((`(,name ,family ,size ,line ,weight . ,_) r) (usage (ocra-usage r)))
                   (cons (symbol-name name)
                         (ocra--token "typography"
                                      `(("fontFamily" . ,(format "{font.family.%s}" family))
                                        ("fontSize" . ,(ocra--px size))
                                        ("fontWeight" . ,weight)
                                        ("letterSpacing" . ,(ocra--px 0))
                                        ("lineHeight" . ,(/ (round (* 10000 (/ line (float size)))) 10000.0)))
                                      usage))))
               (ocra-forma 'type)))
    ("space" ,@(mapcar (lambda (r) (cons (symbol-name (car r)) (ocra--token "dimension" (ocra--px (cadr r)) (nth 2 r))))
                       (ocra-forma 'space)))
    ("radius" ,@(mapcar (lambda (r) (cons (symbol-name (car r)) (ocra--token "dimension" (ocra--css-length (cadr r)) (nth 2 r))))
                        (ocra-forma 'radius)))
    ("border" ,@(mapcar (lambda (r) (cons (symbol-name (car r)) (ocra--token "dimension" (ocra--css-length (cadr r)) (nth 2 r))))
                        (ocra-forma 'border)))
    ("motion"
     ,@(mapcar (lambda (r)
                 (let ((css (cadr r)))
                   (cons (symbol-name (car r))
                         (if (string-match "\\`\\([0-9]+\\)ms\\'" css)
                             (ocra--token "duration" `(("value" . ,(string-to-number (match-string 1 css))) ("unit" . "ms")) (nth 2 r))
                           (ocra--token "cubicBezier"
                                        (vconcat (mapcar #'string-to-number
                                                         (split-string (replace-regexp-in-string "[^0-9., ]" "" css) "[, ]+" t)))
                                        (nth 2 r))))))
               (ocra-forma 'motion)))
    ;; measure and rail are in em, relative to the text: DTCG has no em, so they stay css only
    ("layout" ,@(mapcar (lambda (r) (cons (symbol-name (car r)) (ocra--token "dimension" (ocra--css-length (cadr r)) (nth 2 r))))
                        (seq-filter (lambda (r) (ocra--css-length (cadr r))) (ocra-forma 'layout))))))

(defun ocra-tokens (theme)
  "Ocra in THEME as DTCG JSON, pretty and in a stable order."
  (let ((json-encoding-pretty-print t) (json-encoding-default-indentation "  "))
    (concat (json-encode (ocra-tokens-data theme)) "\n")))

;;;; The editor and the terminal: the same roles, as a colorscheme

;; A terminal needs sixteen colours and Ocra has four hues; blue, magenta and cyan are muted
;; earths. Every entry reads at 4.5:1 or more on its ground, except black on the dark ground,
;; which is the ground by convention. On the light ground the brights are darker, not lighter:
;; bright is emphasis. (light dark), in ANSI order: black red green yellow blue magenta cyan
;; white, then the brights.
(defconst ocra-ansi
  '(("#15130f" "#15130f") ("#9a3220" "#ee8f78") ("#43603a" "#a9c592") ("#6e4f12" "#d6b866")
    ("#3d5566" "#82b8db") ("#7a3f55" "#d29aad") ("#3f665b" "#8dc5b2") ("#594c33" "#b5a57e")
    ("#594c33" "#b5a57e") ("#7d2716" "#f4a894") ("#33502b" "#bcd6a6") ("#57400e" "#f2d37a")
    ("#2c4252" "#9fcbe8") ("#622f44" "#e0b2c2") ("#2f5048" "#a6d7c6") ("#15130f" "#efe0b4")))

;; The code roles, in a terminal that can only say an ANSI colour (a line editor): the slot of
;; the palette above that carries each one, by its index. Identifiers are ink, the terminal's
;; own text.
(defconst ocra-ansi-roles
  '((syn-value 2) (syn-apply 4) (syn-type 6) (syn-special 3) (syn-paren 7) (syn-comment 7) (cinabro 1)))

(defun ocra-ansi-of (theme)
  "The sixteen terminal colours of THEME."
  (mapcar (lambda (pair) (if (eq theme 'light) (car pair) (cadr pair))) ocra-ansi))

(defun ocra--lua-list (l)
  (mapconcat (lambda (h) (format "%S" h)) l ", "))

;; WezTerm: a TOML scheme for the colors/ directory beside wezterm.lua
(defun ocra-wezterm (theme)
  (let* ((c (lambda (n) (format "\"%s\"" (ocra-color n theme))))
         (all (mapcar (lambda (h) (format "\"%s\"" h)) (ocra-ansi-of theme)))
         (ansi8 (seq-take all 8))
         (bright8 (seq-drop all 8)))
    (concat
     (format "# Ocra %s, generated by avit-io/ocra\n[metadata]\nname = \"%s\"\n\n[colors]\n"
             (if (eq theme 'light) "(light)" "Scura (dark)") (ocra--name theme))
     (format "background = %s\nforeground = %s\ncursor_bg = %s\ncursor_fg = %s\ncursor_border = %s\n"
             (funcall c 'surface) (funcall c 'ink) (funcall c 'primary) (funcall c 'on-primary)
             (funcall c 'primary))
     (format "selection_bg = %s\nselection_fg = %s\n" (funcall c 'selection) (funcall c 'ink))
     (format "ansi = [%s]\nbrights = [%s]\n" (string-join ansi8 ", ") (string-join bright8 ", ")))))

;; tmux: the palette as user options, read by the status formats (#{@ocra-ink}), and the styles.
;; Pills: ground on accent or on muted, ink on sunken; the current window is ink on selection.
(defun ocra-tmux (theme)
  (let ((c (lambda (n) (ocra-color n theme))))
    (concat
     (format "# %s for tmux, generated by avit-io/ocra\n" (ocra--name theme))
     (ocra--each
      (lambda (v) (format "set -g @ocra-%s \"%s\"\n" (car v) (funcall c (cadr v))))
      '((ground surface) (ink ink) (muted ink-muted) (accent focus) (sunken surface-sunken)
        (sel selection)))
     (format "set -g status-style \"bg=default,fg=%s\"\n" (funcall c 'ink-muted))
     (format "set -g mode-style \"fg=%s,bg=%s\"\n" (funcall c 'ink) (funcall c 'selection))
     (format "set -g message-style \"fg=%s,bg=%s\"\n" (funcall c 'ink) (funcall c 'surface-sunken)))))

;; The running terminal, recoloured in place (OSC 4 palette, 10 text, 11 ground, 12 cursor):
;; WezTerm and Ghostty both obey, whatever their config says.
(defun ocra-osc (theme)
  (let ((osc (lambda (&rest xs) (concat "\e]" (apply #'concat xs) "\a")))
        (i -1))
    (concat
     (ocra--each (lambda (h) (funcall osc "4;" (number-to-string (setq i (1+ i))) ";" h))
                         (ocra-ansi-of theme))
     (funcall osc "10;" (ocra-color 'ink theme))
     (funcall osc "11;" (ocra-color 'surface theme))
     (funcall osc "12;" (ocra-color 'primary theme)))))

;; Ghostty: a file for ~/.config/ghostty/themes/, chosen with theme = <its file name>
(defun ocra-ghostty (theme)
  (let ((c (lambda (n) (ocra-color n theme)))
        (i -1))
    (concat
     (format "# %s, generated by avit-io/ocra\n" (ocra--name theme))
     (ocra--each (lambda (h) (format "palette = %d=%s\n" (setq i (1+ i)) h))
                         (ocra-ansi-of theme))
     (format "background = %s\nforeground = %s\ncursor-color = %s\ncursor-text = %s\n"
             (funcall c 'surface) (funcall c 'ink) (funcall c 'primary) (funcall c 'on-primary))
     (format "selection-background = %s\nselection-foreground = %s\n"
             (funcall c 'selection) (funcall c 'ink)))))

;;;; Neovim: one colors/ocra.lua, Nero when background=dark, Ocra when light

;; Few colours, on purpose: keywords stand out by weight, parentheses step back, as on the page.
;; (group fg bg style), colour names from the palette, nil for none
(defconst ocra-nvim-groups
  '((Normal ink surface nil) (NormalFloat ink surface-raised nil) (FloatBorder ink-muted surface-raised nil)
    (Comment syn-comment nil italic) (String syn-value nil nil) (Character syn-value nil nil)
    (Number syn-value nil nil) (Boolean syn-value nil nil) (Constant syn-value nil nil)
    (Identifier ink nil nil) (Call syn-apply nil nil) (Member syn-member nil nil) (Born ink nil bold) (Function syn-apply nil bold) (Statement syn-keyword nil bold) (Keyword syn-keyword nil bold)
    (Conditional syn-keyword nil bold) (Repeat syn-keyword nil bold) (Operator ink nil nil)
    (PreProc syn-special nil nil) (Type syn-type nil italic) (Special syn-special nil nil) (Delimiter syn-paren nil nil)
    (Title syn-keyword nil bold) (Directory ink nil bold) (Todo on-primary primary bold)
    (Error cinabro nil bold) (ErrorMsg cinabro nil bold) (WarningMsg syn-special nil bold)
    (LineNr syn-paren nil nil) (CursorLineNr ink nil bold) (CursorLine nil surface-raised nil) (ColorColumn nil surface-raised nil)
    (SignColumn ink-muted surface nil) (NonText syn-paren nil nil) (Whitespace syn-paren nil nil)
    (Visual ink selection nil) (Search ink search nil) (IncSearch on-primary primary bold) (CurSearch on-primary primary bold)
    (MatchParen ink surface-sunken bold)
    (Pmenu ink surface-raised nil) (PmenuSel on-primary primary bold) (PmenuSbar nil surface-raised nil) (PmenuThumb nil ink-muted nil)
    (StatusLine ink surface-raised nil) (StatusLineNC ink-muted surface nil) (WinSeparator syn-paren nil nil)
    (TabLine ink-muted surface-raised nil) (TabLineSel on-primary primary bold) (TabLineFill nil surface nil)
    (DiagnosticError cinabro nil nil) (DiagnosticWarn syn-special nil nil) (DiagnosticInfo ink-muted nil nil) (DiagnosticHint ink-muted nil nil)
    (DiffAdd terraverde nil nil) (DiffChange syn-special nil nil) (DiffDelete cinabro nil nil) (DiffText syn-special surface-sunken bold)
    (Added terraverde nil nil) (Changed syn-special nil nil) (Removed cinabro nil nil)
    (TelescopeBorder ink-muted nil nil) (TelescopeSelection on-primary primary nil)
    ;; Neovim's own greys, and the messages
    (Conceal ink-muted nil nil) (SpecialKey ink-muted nil nil) (MsgArea ink nil nil) (ModeMsg ink nil bold)
    (MoreMsg terraverde nil bold) (Question terraverde nil bold) (QuickFixLine nil surface-sunken bold)
    (Folded ink-muted surface-raised nil) (FoldColumn ink-muted nil nil) (EndOfBuffer syn-paren nil nil)
    (LspInlayHint ink-muted surface-raised italic) (LspReferenceText nil surface-sunken nil)
    (LspReferenceRead nil surface-sunken nil) (LspReferenceWrite nil surface-sunken bold)
    (DiagnosticOk terraverde nil nil) (DiagnosticUnnecessary ink-muted nil italic)
    ;; plugins that bring colours made for dark grounds
    (GitSignsAdd terraverde nil nil) (GitSignsChange syn-special nil nil) (GitSignsDelete cinabro nil nil)
    (GitSignsStagedAdd terraverde nil nil) (GitSignsStagedChange syn-special nil nil) (GitSignsStagedChangedelete syn-special nil nil)
    (GitSignsStagedDelete cinabro nil nil) (GitSignsStagedTopdelete cinabro nil nil) (GitSignsStagedUntracked terraverde nil nil)
    (NeotestPassed terraverde nil nil) (NeotestFailed cinabro nil bold) (NeotestRunning syn-special nil nil)
    (NeotestSkipped ink-muted nil nil) (NeotestWatching syn-special nil nil) (NeotestMarked syn-keyword nil bold)
    (NeotestTarget cinabro nil nil) (NeotestAdapterName syn-keyword nil bold) (NeotestNamespace ink nil nil)
    (NeotestDir ink nil nil) (NeotestFile ink nil nil) (NeotestIndent syn-paren nil nil) (NeotestExpandMarker syn-paren nil nil)
    (NeotestWinSelect on-primary primary bold)
    (AvanteTitle on-primary primary bold) (AvanteSubtitle on-primary primary nil) (AvanteThirdTitle ink surface-sunken nil)
    (AvanteReversedTitle ink surface-raised bold) (AvanteReversedSubtitle ink-muted surface-raised nil)
    (AvanteReversedThirdTitle ink-muted nil nil) (AvanteSidebarWinSeparator syn-paren surface-raised nil)
    (AvanteSidebarWinHorizontalSeparator syn-paren surface-raised nil)
    (AvanteTaskCompleted terraverde nil nil) (AvanteTaskFailed cinabro nil nil) (AvanteTaskRunning syn-special nil nil)
    (AvanteThinking syn-special nil italic)))

;; treesitter and lsp captures, by link
(defconst ocra-nvim-links
  '((@keyword Keyword) (@keyword.function Keyword) (@keyword.return Keyword) (@conditional Conditional)
    (@string String) (@number Number) (@boolean Boolean) (@constant Constant) (@constant.builtin Constant)
    (@comment Comment) (@function Function) (@function.call Call) (@function.builtin Function)
    (@variable Identifier) (@variable.builtin Identifier) (@type Type) (@type.builtin Type) (@operator Operator)
    (@punctuation.bracket Delimiter) (@punctuation.delimiter Delimiter) (@punctuation.special Delimiter)
    (@tag Keyword) (@function.macro Keyword) (@keyword.import PreProc) (@string.special String) (@string.special.symbol String) (@variable.parameter Born) (@markup.heading Title) (@markup.raw String)
    (@variable.member Member) (@property Member)
    (@function.method Function) (@function.method.call Call) (@constructor Type)
    (@keyword.operator Keyword) (@string.escape Special) (@module Type) (@label Special)
    ;; the language server's semantic tokens, over treesitter: the role when the server knows it.
    ;; A call is applied, not born, so it is not bold: in Racket every list head stops shouting.
    (@lsp.type.function Call) (@lsp.type.method Call) (@lsp.type.macro Keyword) (@lsp.type.keyword Keyword)
    (@lsp.typemod.function.definition Function) (@lsp.typemod.function.declaration Function)
    (@lsp.typemod.method.definition Function) (@lsp.typemod.method.declaration Function)
    (@lsp.type.parameter Identifier) (@lsp.type.variable Identifier)
    (@lsp.typemod.parameter.definition Born) (@lsp.typemod.parameter.declaration Born)
    (@lsp.typemod.variable.definition Born) (@lsp.typemod.variable.declaration Born)
    (@lsp.type.string String) (@lsp.type.number String) (@lsp.type.comment Comment) (@lsp.type.property Member)
    (@lsp.type.type Type) (@lsp.type.class Type) (@lsp.type.struct Type) (@lsp.type.interface Type) (@lsp.type.namespace Type)))

;; gitsigns derives these from colours made for dark grounds: they follow the plain ones instead
(defconst ocra-gitsigns-links
  (mapcan (lambda (k)
            (mapcar (lambda (v)
                      (list (intern (concat "GitSignsStaged" k v)) (intern (concat "GitSignsStaged" k))))
                    '("Cul" "Nr" "Ln")))
          (list "Add" "Change" "Changedelete" "Delete" "Topdelete" "Untracked")))

(defun ocra-nvim ()
  (let ((palette
         (lambda (theme)
           (mapconcat (lambda (c) (format "  [%S] = %S," (symbol-name (car c)) (ocra--pick c theme)))
                      ocra-colors "\n")))
        (spec
         (lambda (g)
           (let ((part (lambda (k v) (and v (format "%s = p[%S]" k (symbol-name v))))))
             (string-join (delq nil (list (funcall part "fg" (nth 1 g)) (funcall part "bg" (nth 2 g))
                                          (and (nth 3 g) (format "%s = true" (nth 3 g)))))
                          ", ")))))
    (concat
     "-- Ocra for Neovim, generated by avit-io/ocra: Ocra Scura when background=dark, Ocra when light.\n"
     "local palettes = {\n light = {\n" (funcall palette 'light) "\n },\n dark = {\n"
     (funcall palette 'dark) "\n },\n}\n"
     "vim.cmd('hi clear')\nif vim.fn.exists('syntax_on') == 1 then vim.cmd('syntax reset') end\n"
     "vim.g.colors_name = 'ocra'\nlocal p = palettes[vim.o.background] or palettes.dark\n"
     "vim.g.ocra = p  -- for the plugins that take colours, not groups (lualine)\n"
     "local set = function(g, s) vim.api.nvim_set_hl(0, g, s) end\n"
     (ocra--each (lambda (g) (format "set(%S, { %s })\n" (symbol-name (car g)) (funcall spec g)))
                         ocra-nvim-groups)
     (ocra--each (lambda (l) (format "set(%S, { link = %S })\n"
                                             (symbol-name (car l)) (symbol-name (cadr l))))
                         (append ocra-nvim-links ocra-gitsigns-links))
     (format "local ansi = { light = { %s },\n               dark = { %s } }\n"
             (ocra--lua-list (ocra-ansi-of 'light))
             (ocra--lua-list (ocra-ansi-of 'dark)))
     "for i, c in ipairs(ansi[vim.o.background] or ansi.dark) do vim.g['terminal_color_' .. (i - 1)] = c end\n")))

;;;; Claude Code: a custom theme, ~/.claude/themes/ocra.json, chosen with "theme": "custom:ocra"

;; Light on the light base: muted ochre, nero for text. Dark on the dark base: ochre in the dark,
;; the pastel for text. Diff lines are tints of terraverde and cinabro over the ground (ink reads
;; 7:1 or more on each). Keys the theme leaves out keep the base's colour. (key light dark)
(defconst ocra-claude-overrides
  '((text "#15130f" "#efe0b4") (inverseText "#efe0b4" "#2a2418") (inactive "#594c33" "#b5a57e")
    (inactiveShimmer "#7d6c48" "#cbbb92") (subtle "#655535" "#a0957a")
    (claude "#6e4f12" "#d6b866") (claudeShimmer "#8c6b27" "#f2d37a") (clawd_body "#8c6b27" "#d6b866")
    (clawd_background "#efe0b4" "#2a2418")
    (claudeBlue_FOR_SYSTEM_SPINNER "#3d5566" "#82b8db") (claudeBlueShimmer_FOR_SYSTEM_SPINNER "#5a7080" "#9fcbe8")
    (permission "#3d5566" "#82b8db") (permissionShimmer "#5a7080" "#9fcbe8") (suggestion "#3d5566" "#82b8db")
    (remember "#3d5566" "#82b8db") (planMode "#3f665b" "#8dc5b2") (ide "#3d5566" "#82b8db") (background "#3f665b" "#8dc5b2")
    (promptBorder "#7d6c48" "#8a7b58") (promptBorderShimmer "#a08e66" "#a6977a")
    (autoAccept "#7a3f55" "#d29aad") (autoAcceptShimmer "#9c6178" "#e0b2c2") (skill "#7a3f55" "#d29aad")
    (bashBorder "#7a3f55" "#d29aad") (merged "#7a3f55" "#d29aad")
    (success "#43603a" "#a9c592") (error "#9a3220" "#ee8f78") (warning "#6e4f12" "#e0bd6a") (warningShimmer "#8c6b27" "#f2d37a")
    (diffAdded "#bfbc92" "#3d4a2f") (diffRemoved "#dcba93" "#553222") (diffAddedDimmed "#dad1a5" "#343a26")
    (diffRemovedDimmed "#e7cfa5" "#42291d") (diffAddedWord "#a2a67d" "#50633c") (diffRemovedWord "#cf9e7c" "#74402b")
    (red_FOR_SUBAGENTS_ONLY "#9a3220" "#ee8f78") (blue_FOR_SUBAGENTS_ONLY "#3d5566" "#82b8db")
    (green_FOR_SUBAGENTS_ONLY "#43603a" "#a9c592") (yellow_FOR_SUBAGENTS_ONLY "#6e4f12" "#d6b866")
    (purple_FOR_SUBAGENTS_ONLY "#7a3f55" "#d29aad") (orange_FOR_SUBAGENTS_ONLY "#8c5a2b" "#e0a070")
    (pink_FOR_SUBAGENTS_ONLY "#8a4a5e" "#e0b2c2") (cyan_FOR_SUBAGENTS_ONLY "#3f665b" "#8dc5b2")
    (professionalBlue "#3d5566" "#82b8db") (chromeYellow "#8c6b27" "#d6b866")
    (userMessageBackground "#e2d4aa" "#3a3122") (userMessageBackgroundHover "#dccc9c" "#43392a")
    (composerSidebarBackground "#e8d9ad" "#312a1d") (selectionBg "#d6b866" "#5a4b2a")
    (bashMessageBackgroundColor "#e2d4aa" "#3a3122") (memoryBackgroundColor "#e2d4aa" "#3a3122")
    (rate_limit_fill "#6e4f12" "#d6b866") (rate_limit_empty "#d4c391" "#4a4030") (fastMode "#8c5a2b" "#e0a070")
    (fastModeShimmer "#a87a46" "#f0b98c") (effortUltra "#7a3f55" "#d29aad") (briefLabelYou "#3d5566" "#82b8db")
    (briefLabelClaude "#6e4f12" "#d6b866")))

(defun ocra-claude (theme)
  (concat
   (format "{\n  \"name\": %S,\n  \"base\": %S,\n  \"overrides\": {\n"
           (ocra--name theme) (if (eq theme 'light) "light" "dark"))
   (mapconcat (lambda (o) (format "    %S: %S" (symbol-name (car o)) (ocra--pick o theme)))
              ocra-claude-overrides ",\n")
   "\n  }\n}\n"))

;;;; From the command line

(defconst ocra-outputs
  '(("css" ocra-css) ("tailwind" ocra-tailwind) ("nvim" ocra-nvim)
    ("wezterm" ocra-wezterm dark) ("wezterm-light" ocra-wezterm light)
    ("ghostty" ocra-ghostty dark) ("ghostty-light" ocra-ghostty light)
    ("tmux" ocra-tmux dark) ("tmux-light" ocra-tmux light)
    ("osc" ocra-osc dark) ("osc-light" ocra-osc light)
    ("claude" ocra-claude light) ("claude-dark" ocra-claude dark)
    ("tokens" ocra-tokens light) ("tokens-dark" ocra-tokens dark))
  "What Ocra can write: (NAME FUNCTION ARGUMENTS...).")

(defun ocra-output (what)
  "The text of the output WHAT, a name in `ocra-outputs'."
  (let ((entry (assoc what ocra-outputs)))
    (unless entry
      (error "Ocra writes %s, not %s"
             (mapconcat #'car ocra-outputs ", ") what))
    (apply (cadr entry) (cddr entry))))

(defun ocra-batch ()
  "Write the output named on the command line, on standard output.
emacs --batch -l ocra -f ocra-batch WHAT"
  (let ((what (pop command-line-args-left)))
    (condition-case err
        (let ((coding-system-for-write 'utf-8-unix) (locale-coding-system 'utf-8-unix))
          (princ (ocra-output what)))
      (error (message "%s" (error-message-string err)) (kill-emacs 1)))))

(provide 'ocra)

;;; ocra.el ends here
