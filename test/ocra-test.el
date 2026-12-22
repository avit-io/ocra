;;; ocra-test.el --- Ocra's contrast, measured  -*- lexical-binding: t; -*-

;; emacs --batch -L lisp -l test/ocra-test.el -f ert-run-tests-batch-and-exit
;; Contrast is measured, not judged by eye (WCAG relative luminance).

(require 'ert)
(require 'cl-lib)
(require 'ocra)
(require 'ocra-libro)

(defun ocra-test--lum (h)
  (let ((ch (lambda (i)
              (let ((x (/ (string-to-number (substring h i (+ i 2)) 16) 255.0)))
                (if (<= x 0.03928) (/ x 12.92) (expt (/ (+ x 0.055) 1.055) 2.4))))))
    (+ (* 0.2126 (funcall ch 1)) (* 0.7152 (funcall ch 3)) (* 0.0722 (funcall ch 5)))))

(defun ocra-test--ratio (a b)
  (let ((a (ocra-test--lum a)) (b (ocra-test--lum b)))
    (/ (+ (max a b) 0.05) (+ (min a b) 0.05))))

(defun ocra-test--reads (text ground what)
  (should (equal (list what (>= (ocra-test--ratio text ground) 4.5)) (list what t))))

(ert-deftest ocra-texts-on-grounds ()
  (dolist (theme '(light dark))
    (dolist (text '(ink ink-muted focus cinabro terraverde syn-keyword syn-value syn-apply syn-type
                    syn-special syn-member syn-comment syn-paren))
      (dolist (ground '(surface surface-raised surface-sunken))
        (ocra-test--reads (ocra-color text theme) (ocra-color ground theme)
                          (format "%s on %s (%s)" text ground theme))))))

(ert-deftest ocra-pairs ()
  (dolist (theme '(light dark))
    (let ((c (lambda (n) (ocra-color n theme))))
      (ocra-test--reads (funcall c 'on-primary) (funcall c 'primary) "on-primary")
      (ocra-test--reads (funcall c 'ink) (funcall c 'selection) "ink on selection")
      (ocra-test--reads (funcall c 'ink) (funcall c 'search) "ink on search")
      (dolist (text '(ink ink-muted syn-apply))
        (ocra-test--reads (funcall c text) (funcall c 'surface-lead) (format "%s on surface-lead" text)))
      (ocra-test--reads (funcall c 'ink) (funcall c 'surface-lead-strong) "ink on surface-lead-strong"))))

(ert-deftest ocra-ansi ()
  ;; ANSI 1..15 on the ground: black is the ground by convention on the dark theme
  (dolist (theme '(light dark))
    (let ((i 0))
      (dolist (h (cdr (ocra-ansi-of theme)))
        (ocra-test--reads h (ocra-color 'surface theme) (format "ansi %d (%s)" (cl-incf i) theme))))))

(ert-deftest ocra-claude ()
  ;; the text keys on the ground and on the message backgrounds and diff lines
  (dolist (theme '(light dark))
    (let ((k (lambda (key) (ocra--pick (assq key ocra-claude-overrides) theme))))
      (dolist (bg '(clawd_background userMessageBackground diffAdded diffRemoved diffAddedWord
                    diffRemovedWord))
        (ocra-test--reads (funcall k 'text) (funcall k bg) (format "claude text on %s" bg))))))

(ert-deftest ocra-outputs ()
  ;; every output is written, and an unknown one is refused with the list
  (dolist (o ocra-outputs)
    (should (< 100 (length (ocra-output (car o))))))
  (should (string-match-p "osc-light" (cadr (should-error (ocra-output "emacs"))))))

;;;; Form (ocra-forma.eld), components (ocra-componenti.css), tokens

(ert-deftest ocra-forma-on-the-grid ()
  "Every space and every line height is a multiple of 4: one rhythm for text and boxes."
  (dolist (r (ocra-forma 'space))
    (should (equal (list (car r) (% (cadr r) 4)) (list (car r) 0))))
  (dolist (r (ocra-forma 'type))
    (should (equal (list (car r) (% (nth 3 r) 4)) (list (car r) 0)))
    ;; and no reading text below 13px, no caption below 14
    (should (>= (nth 2 r) 13))))

(ert-deftest ocra-forma-names-its-families ()
  (dolist (r (ocra-forma 'type))
    (should (assq (nth 1 r) (ocra-forma 'family)))))

(defun ocra-test--components ()
  "The stylesheets that read tokens: the components, and what a book adds."
  (concat (ocra-components) (ocra-libro-css)))

(ert-deftest ocra-components-name-no-colour-and-no-pixel ()
  "The components read tokens: a hex colour or a length in px there would escape them."
  (let ((css (replace-regexp-in-string "/\\*\\(?:.\\|\n\\)*?\\*/" "" (ocra-test--components))))
    (should-not (string-match-p "#[0-9a-fA-F]\\{3,8\\}\\b" css))
    ;; a media query cannot read var(): there, and only there, a form token is written in
    (should-not (string-match-p "[0-9]px" (replace-regexp-in-string "^@media .*$" "" css)))
    (should-not (string-match-p "rgba?(" css))))

(ert-deftest ocra-components-every-token-exists ()
  "Every var(--x) the components read is a token Ocra writes."
  (let ((defined (with-temp-buffer
                   (insert (ocra-css))
                   (goto-char (point-min))
                   (let (names)
                     (while (re-search-forward "--\\([a-z0-9-]+\\):" nil t)
                       (push (match-string 1) names))
                     names)))
        (css (ocra-test--components))
        (start 0))
    (while (string-match "var(--\\([a-z0-9-]+\\)" css start)
      (should (equal (list (match-string 1 css) t)
                     (list (match-string 1 css) (and (member (match-string 1 css) defined) t))))
      (setq start (match-end 0)))))

(ert-deftest ocra-components-contrast ()
  "The pairs the components make that the palette's own tests do not."
  (dolist (theme '(light dark))
    (let ((c (lambda (n) (ocra-color n theme))))
      (ocra-test--reads (funcall c 'on-primary) (funcall c 'focus) (format "button hover (%s)" theme))
      (ocra-test--reads (funcall c 'on-primary) (funcall c 'ink-muted) (format "button pressed (%s)" theme))
      (ocra-test--reads (funcall c 'on-primary) (funcall c 'cinabro) (format "error badge (%s)" theme))
      (ocra-test--reads (funcall c 'on-primary) (funcall c 'terraverde) (format "success badge (%s)" theme))
      ;; on surface-lead-strong only ink: ink-muted reads 4.3:1 there in the dark, too little
      (ocra-test--reads (funcall c 'ink-muted) (funcall c 'surface-lead) (format "group label on lead (%s)" theme)))))

(ert-deftest ocra-tokens-are-dtcg ()
  (dolist (theme '(light dark))
    (let* ((doc (json-parse-string (ocra-tokens theme) :object-type 'alist))
           (colors (alist-get 'color doc))
           (families (alist-get 'family (alist-get 'font doc))))
      (should (equal (alist-get '$schema doc) ocra-tokens-schema))
      (should (= (length colors) (length ocra-colors)))
      (dolist (c colors)
        (let ((v (alist-get '$value (cdr c))))
          (should (equal (alist-get '$type (cdr c)) "color"))
          (should (string-match-p "\\`#[0-9a-f]\\{6\\}\\'" (alist-get 'hex v)))
          (should (= (length (alist-get 'components v)) 3))))
      ;; a typography token names a family that is there
      (dolist (ty (alist-get 'type doc))
        (let ((ref (alist-get 'fontFamily (alist-get '$value (cdr ty)))))
          (should (string-match "\\`{font\\.family\\.\\([a-z]+\\)}\\'" ref))
          (should (assq (intern (match-string 1 ref)) families)))))))

;;;; The Emacs themes (ocra-theme.el)

(require 'ocra-theme)
(require 'ocra-lisp)

(ert-deftest ocra-theme-roles-exist ()
  "Every colour the table of faces names is in Ocra, in both variants."
  (dolist (variant '(light dark))
    (dolist (row ocra-theme-faces)
      (should (listp (ocra-theme--attributes row variant))))))

(ert-deftest ocra-theme-faces-once ()
  "A face is in the table once: a second row would silently win."
  (let ((names (mapcar #'car ocra-theme-faces)))
    (should (equal names (delete-dups (copy-sequence names))))))

(ert-deftest ocra-theme-attributes ()
  (should (equal (ocra-theme--attributes '(x ink surface bold italic) 'light)
                 '(:foreground "#15130f" :background "#efe0b4" :weight bold :slant italic)))
  (should (equal (ocra-theme--attributes '(x nil nil (wave cinabro)) 'dark)
                 '(:underline (:style wave :color "#ee8f78"))))
  (should (equal (ocra-theme--attributes '(x (ansi 1) nil) 'light) '(:foreground "#9a3220")))
  (should-error (ocra-theme--attributes '(x nil nil sparkling) 'dark))
  (should-error (ocra-theme--attributes '(x no-such-role nil) 'dark)))

(ert-deftest ocra-theme-where-one-is ()
  "The cursor and the current tab or row read, and none is the ink: a black bar."
  (dolist (variant '(light dark))
    (let ((ink (ocra-color 'ink variant)))
      (dolist (face '(cursor tab-bar-tab vertico-current corfu-current))
        (let ((ground (plist-get (ocra-theme--attributes (assq face ocra-theme-faces) variant)
                                 :background)))
          (should-not (equal ground ink))
          (unless (eq face 'cursor)
            (ocra-test--reads ink ground (format "%s (%s)" face variant)))))
      (ocra-test--reads (ocra-color 'focus variant) (ocra-color 'surface variant)
                        (format "cursor (%s)" variant)))))

(defun ocra-test--own-colours (spec)
  "The colours a face's own SPEC names."
  (pcase spec
    (`(,(or :foreground :background) ,(and colour (pred stringp)) . ,rest)
     (cons colour (ocra-test--own-colours rest)))
    (`(,one . ,rest) (append (ocra-test--own-colours one) (ocra-test--own-colours rest)))))

(ert-deftest ocra-theme-leaves-no-face-out ()
  "No face of Emacs keeps colours of its own: each is in the table."
  (seq-do #'require
          '(org org-agenda diff-mode smerge-mode ediff compile grep dired dired-x ibuffer xref info
            help-mode eww shr calendar ert cus-edit wid-edit package tab-line whitespace elisp-mode
            sh-script nxml-mode make-mode log-view log-edit message gnus erc rcirc em-prompt em-ls
            term edebug re-builder speedbar proced image-dired bookmark completion-preview
            icomplete ido which-func hi-lock table pulse epa edmacro todo-mode ruler-mode
            semantic/decorate/mode semantic/util-modes))
  (should (equal (seq-filter (lambda (face)
                               (and (ocra-test--own-colours (get face 'face-defface-spec))
                                    (not (assq face ocra-theme-faces))))
                             (face-list))
                 nil)))

(ert-deftest ocra-theme-groups-read ()
  "What the groups write reads on its ground, or on the page."
  (dolist (variant '(light dark))
    (pcase-dolist (`((,text ,ground . ,_) . ,faces) ocra-theme-groups)
      (unless (memq text '(nil surface))
        (ocra-test--reads (ocra-color text variant) (ocra-color (or ground 'surface) variant)
                          (format "%s (%s)" (car faces) variant))))))

(ert-deftest ocra-theme-toggle ()
  (unwind-protect
      (progn
        (ocra-theme-activate 'dark)
        (should (equal custom-enabled-themes '(ocra-scura)))
        (should (equal (face-attribute 'default :background) (ocra-color 'surface 'dark)))
        (ocra-theme-toggle)
        (should (equal custom-enabled-themes '(ocra))))
    (mapc #'disable-theme custom-enabled-themes)))

(ert-deftest ocra-theme-starts-as-the-state-says ()
  (let* ((state (make-temp-file "ocra-state" t))
         (process-environment (cons (concat "XDG_STATE_HOME=" state) process-environment)))
    (unwind-protect
        (progn
          (should (eq (ocra-theme-variant-at-startup) 'dark))    ; no file
          (make-directory (expand-file-name "ocra" state))
          (write-region "light\n" nil (expand-file-name "ocra/mode" state) nil 'silent)
          (should (eq (ocra-theme-variant-at-startup) 'light))
          (write-region "dark\n" nil (expand-file-name "ocra/mode" state) nil 'silent)
          (should (eq (ocra-theme-variant-at-startup) 'dark)))
      (delete-directory state t))))

;;;; The roles in the classic Lisp modes (ocra-lisp.el)

(defun ocra-test--faces (code)
  "The pieces of CODE, fontified in Emacs Lisp with `ocra-lisp-mode', and their faces.
Blank pieces are left out."
  (with-temp-buffer
    (insert code)
    (emacs-lisp-mode)
    (ocra-lisp-mode 1)
    (font-lock-ensure)
    (let ((p (point-min)) out)
      (while (< p (point-max))
        (let ((n (next-single-property-change p 'face nil (point-max))))
          (let ((text (string-trim (buffer-substring-no-properties p n))))
            (unless (string-empty-p text)
              (push (cons text (get-text-property p 'face)) out)))
          (setq p n)))
      (nreverse out))))

(defun ocra-test--face-of (text code)
  (cdr (assoc text (ocra-test--faces code))))

(ert-deftest ocra-lisp-calls-and-macros ()
  (let ((code "(defun f (x) (when-let ((y x)) (message \"%s\" (+ y 2))))"))
    (should (eq (ocra-test--face-of "message" code) 'font-lock-function-call-face))
    (should (eq (ocra-test--face-of "+" code) 'font-lock-function-call-face))
    (should (eq (ocra-test--face-of "when-let" code) 'font-lock-keyword-face))
    (should (eq (ocra-test--face-of "2" code) 'font-lock-number-face))
    (should (eq (ocra-test--face-of "(" code) 'font-lock-bracket-face))
    ;; what the mode coloured keeps its face
    (should (eq (ocra-test--face-of "f" code) 'font-lock-function-name-face))
    (should (eq (ocra-test--face-of "\"%s\"" code) 'font-lock-string-face))))

(ert-deftest ocra-lisp-a-macro-the-mode-does-not-know ()
  ;; emacs-lisp-mode colours the macros on its own list; any macro is structure
  (should (eq (ocra-test--face-of "seq-let" "(seq-let (a b) xs (list a b))") 'font-lock-keyword-face)))

(ert-deftest ocra-lisp-data-is-not-called ()
  (should (null (ocra-test--face-of "list" "(setq a '(list car))")))
  (should (eq (ocra-test--face-of "'bold" "(list :weight 'bold)") 'font-lock-constant-face))
  ;; a comma brings evaluation back
  (should (eq (ocra-test--face-of "car" "`(list ,(car x))") 'font-lock-function-call-face))
  ;; #'f names a function
  (should (eq (ocra-test--face-of "car" "(mapcar #'car xs)") 'font-lock-function-call-face)))

(ert-deftest ocra-lisp-bindings-are-not-calls ()
  ;; (list ...) here binds a variable called list
  (should (null (ocra-test--face-of "list" "(let ((list (foo))) list)")))
  (should (null (ocra-test--face-of "car" "(named-let car ((n 0)) n)")))
  (should (eq (ocra-test--face-of "car" "(let ((a (car x))) a)") 'font-lock-function-call-face)))

(ert-deftest ocra-lisp-strings-and-comments-stay ()
  (should (eq (ocra-test--face-of "\"(car x)\"" "(f \"(car x)\")") 'font-lock-string-face))
  (should (eq (ocra-test--face-of "(car x)" ";; (car x)\n") 'font-lock-comment-face)))

(ert-deftest ocra-lisp-off-again ()
  (with-temp-buffer
    (insert "(message \"x\")")
    (emacs-lisp-mode)
    (ocra-lisp-mode 1)
    (ocra-lisp-mode -1)
    (font-lock-ensure)
    (goto-char 2)
    (should-not (get-text-property (point) 'face))))

;;;; Racket, SICP, How to Design Programs: with the real racket-mode, when it is there

(defun ocra-test--racket-faces (code)
  "The pieces of CODE in racket-mode with `ocra-lisp-mode', and their faces."
  (with-temp-buffer
    (insert code)
    (let ((inhibit-message t)) (racket-mode))
    (ocra-lisp-mode 1)
    (font-lock-ensure)
    (let ((p (point-min)) out)
      (while (< p (point-max))
        (let* ((n (next-single-property-change p 'face nil (point-max)))
               (text (string-trim (buffer-substring-no-properties p n))))
          (unless (string-empty-p text)
            (push (cons text (get-text-property p 'face)) out))
          (setq p n)))
      (nreverse out))))

(defun ocra-test--racket-face-of (text code &optional nth)
  "The face of the NTH (0-based) piece TEXT of CODE."
  (cdr (nth (or nth 0) (seq-filter (lambda (c) (equal (car c) text)) (ocra-test--racket-faces code)))))

(ert-deftest ocra-racket-builtins-by-position ()
  "A procedure of racket/base is applied at the head of a list, a variable elsewhere."
  (skip-unless (require 'racket-mode nil t))
  (let ((code "#lang racket/base\n(define (f exp) (+ exp (map add1 (list exp))))"))
    (should (eq (ocra-test--racket-face-of "+" code) 'font-lock-function-call-face))
    (should (eq (ocra-test--racket-face-of "map" code) 'font-lock-function-call-face))
    (should (null (ocra-test--racket-face-of "add1" code)))
    ;; `exp' is racket/base's exponential, here a parameter: a variable
    (should (null (ocra-test--racket-face-of "exp" code 1)))
    (should (eq (ocra-test--racket-face-of "define" code) 'font-lock-keyword-face))))

(ert-deftest ocra-racket-sicp ()
  "SICP's evaluator: apply and eval are applied; cons-stream is a form; true a value."
  (skip-unless (require 'racket-mode nil t))
  (let ((code "#lang sicp\n(define (ev e) (apply (eval (car e) env) (cdr e)))\n(cons-stream 1 (f true))"))
    (should (eq (ocra-test--racket-face-of "apply" code) 'font-lock-function-call-face))
    (should (eq (ocra-test--racket-face-of "eval" code) 'font-lock-function-call-face))
    (should (eq (ocra-test--racket-face-of "cons-stream" code) 'font-lock-keyword-face))
    (should (eq (ocra-test--racket-face-of "true" code) 'font-lock-constant-face))))

(ert-deftest ocra-racket-htdp ()
  "HtDP: the testing forms and big-bang are structure, its clauses named like keywords."
  (skip-unless (require 'racket-mode nil t))
  (let ((code "#lang htdp/bsl\n(check-expect (f2c 32) 0)\n(define (render t) (circle t \"solid\" \"red\"))\n(big-bang 0 [on-tick add1] [to-draw render])\n(local ((define x 1)) x)"))
    (should (eq (ocra-test--racket-face-of "check-expect" code) 'font-lock-keyword-face))
    (should (eq (ocra-test--racket-face-of "f2c" code) 'font-lock-function-call-face))
    (should (eq (ocra-test--racket-face-of "big-bang" code) 'font-lock-keyword-face))
    (should (eq (ocra-test--racket-face-of "on-tick" code) 'ocra-lisp-clause-face))
    (should (eq (ocra-test--racket-face-of "to-draw" code) 'ocra-lisp-clause-face))
    (should (eq (ocra-test--racket-face-of "local" code) 'font-lock-keyword-face))
    ;; t is a variable in Racket, not Emacs Lisp's t
    (should (null (ocra-test--racket-face-of "t" code)))
    (should (null (ocra-test--racket-face-of "t" code 1)))))

(ert-deftest ocra-racket-parameters-are-not-calls ()
  (skip-unless (require 'racket-mode nil t))
  (let ((code "#lang racket\n(lambda (list) (λ (x y) x))"))
    (should (null (ocra-test--racket-face-of "list" code)))
    (should (null (ocra-test--racket-face-of "x" code)))))

(ert-deftest ocra-lisp-parameters-are-not-calls ()
  ;; in Emacs Lisp too: a parameter called like a function is a parameter
  (should (null (ocra-test--face-of "list" "(lambda (list) list)")))
  (should (null (ocra-test--face-of "car" "(defun f (car) car)"))))

;;;; Agda

(defconst ocra-test--agda-faces
  '(keyword string number symbol primitive-type bound-variable generalizable-variable
    inductive-constructor coinductive-constructor datatype field function module postulate
    pragma primitive macro record dotted operator error error-warning unsolved-meta
    unsolved-constraint termination-problem positivity-problem deadcode
    shadowing-in-telescope coverage-problem catchall-clause cosmetic-problem
    confluence-problem instance-problem missing-definition typechecks)
  "The faces agda2-highlight.el defines (Agda 2.8, December 2026), without prefix and -face.")

(ert-deftest ocra-theme-agda-every-face ()
  "Every face of Agda has its row: none keeps Agda's own colours."
  (dolist (f ocra-test--agda-faces)
    (let ((face (intern (format "agda2-highlight-%s-face" f))))
      (should (equal (list face t) (list face (and (assq face ocra-theme-faces) t)))))))

(ert-deftest ocra-theme-agda-reads ()
  "Where an Agda face gives a ground, what stands on it reads: its own text,
or, with no text of its own, every role of code."
  (dolist (theme '(light dark))
    (dolist (row ocra-theme-faces)
      (when (and (string-prefix-p "agda2-" (symbol-name (car row))) (nth 2 row))
        (let ((ground (ocra-color (nth 2 row) theme)))
          (dolist (text (if (nth 1 row) (list (nth 1 row))
                          '(ink syn-keyword syn-apply syn-value syn-type syn-special syn-member syn-paren)))
            (ocra-test--reads (ocra-color text theme) ground
                              (format "%s on %s (%s)" text (car row) theme))))))))

;;;; The language server's semantic tokens, with the real Eglot of Emacs 31

(ert-deftest ocra-theme-eglot-semantic ()
  "Every token Eglot colours has its role, and only what is born is bold."
  (require 'eglot)
  (skip-unless (facep 'eglot-semantic-function))
  ;; `deprecated' is a line through the word: a state, not a role.
  (dolist (face (seq-remove (lambda (f) (eq f 'eglot-semantic-deprecated))
                            (seq-filter (lambda (f) (string-prefix-p "eglot-semantic-" (symbol-name f)))
                                        (face-list))))
    (should (equal (list face t) (list face (and (assq face ocra-theme-faces) t)))))
  (let ((ocra-theme-variant nil))
    (unwind-protect
        (progn
          (ocra-theme-activate 'light)
          (cl-flet ((look (face) (list (face-attribute face :foreground nil t)
                                       (face-attribute face :weight nil t))))
            (should (equal (look 'eglot-semantic-function)
                           (list (ocra-color 'syn-apply 'light) 'unspecified)))
            (should (equal (look 'eglot-semantic-variable)
                           (list (ocra-color 'ink 'light) 'unspecified)))
            ;; laid over the kind: bold, and no colour of its own
            (should (equal (look 'eglot-semantic-definition) '(unspecified bold)))
            (should (equal (look 'eglot-semantic-defaultLibrary) '(unspecified unspecified)))))
      (mapc #'disable-theme custom-enabled-themes))))

;;; ocra-test.el ends here
