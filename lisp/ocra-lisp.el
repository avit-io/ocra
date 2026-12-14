;;; ocra-lisp.el --- Ocra's eval/apply roles in the Lisp modes that do not know them  -*- lexical-binding: t; -*-

;;; Commentary:
;; Ocra colours code by what the evaluator does with it: a value is
;; green earth, what gets applied is Prussian blue, special forms and
;; macros are bold ink, parentheses step back.  The tree-sitter modes
;; can say most of this (at `treesit-font-lock-level' 4); the classic
;; Lisp modes cannot: `emacs-lisp-mode' has no face for a call, none for
;; a parenthesis, none for a number, and knows only the macros on its
;; own list.  In a file of Emacs Lisp four characters of code out of five
;; are left as plain ink, and the theme looks anemic there.
;;
;; `ocra-lisp-mode' adds what is missing, after the mode's own rules and
;; never over them (a string, a comment, a definition keep their face):
;;
;;   ( ) [ ]          font-lock-bracket-face     syn-paren, dimmed
;;   (f ...)          font-lock-function-call-face  syn-apply, when f is a function
;;   (m ...)          font-lock-keyword-face     syn-keyword, when m is a macro or special form
;;   #'f              font-lock-function-call-face  a function, named as a value
;;   'x  42  t  nil   font-lock-constant-face / -number-face  syn-value
;;                    (#t #f #true #false in Racket and Scheme)
;;
;; A list under a quote is data, not a call: its head is left alone,
;; unless a comma brings evaluation back.  A binding list (the first
;; argument of `let', `dolist', ...) is not a call either, nor the
;; parameters of a `lambda' or a `defun'.
;;
;; Racket, Scheme, SICP, How to Design Programs.  racket-mode knows its
;; forms, but it colours by list, not by role: every name of racket/base
;; that is not a form gets `font-lock-builtin-face', which Ocra wears as
;; structure, and `apply' is on its list of keywords.  Here a name the
;; mode calls builtin is coloured by where it stands: at the head of a
;; list it is applied (blue), elsewhere it is a variable (ink), and
;; `true', `false', `empty', `null' are values.  The forms of the
;; teaching languages that racket-mode does not know, `cons-stream' of
;; #lang sicp, `check-expect' and `big-bang' of #lang htdp/bsl, are
;; structure, and the clauses of `big-bang' are named like #:keywords.
;;
;; Only racket-mode, the classic one: `racket-hash-lang-mode' colours by
;; the tokens of the #lang's own lexer, as DrRacket, which do not tell a
;; form from a call; what it can add (`racket-xp-add-binding-faces')
;; tells where a name comes from, not what the evaluator does with it.
;;
;; ponytail: Emacs Lisp only knows what is loaded: a function of a
;; library not yet required stays ink.  Emacs 31's semantic highlighting
;; (`elisp-fontify-semantically') knows more; when it is there, it wins.

;;; Code:

;; `syntax-ppss' moves point to where it parses: every call here keeps point
;; where the matcher left it, or font-lock would search the same text forever.

(require 'subr-x)

(defconst ocra-lisp-binding-forms
  '(let let* letrec when-let when-let* if-let if-let* and-let* while-let
    pcase-let pcase-let* pcase-dolist cl-letf cl-letf* cl-flet cl-flet* cl-labels
    cl-macrolet cl-symbol-macrolet dlet named-let dolist dotimes condition-case
    lambda defun defmacro cl-defun cl-defmacro cl-defmethod cl-defgeneric define-inline
    ;; Racket and Scheme
    let-values let*-values letrec-values define-values for for/list for/fold for*/list
    parameterize with-handlers match match-define syntax-rules syntax-case)
  "Heads whose first argument is a list of bindings (the second, if named).")

(defconst ocra-lisp-parameter-forms
  '(lambda λ cl-function defun defmacro defsubst cl-defun cl-defmacro cl-defsubst define-inline
    case-lambda opt-lambda)
  "Heads whose first argument (the second, if named) is a list of parameters.")

(defconst ocra-lisp-racket-forms
  '(;; #lang sicp
    cons-stream delay delay-force
    ;; #lang htdp/bsl, isl, isl+, asl and 2htdp/universe
    check-expect check-random check-within check-member-of check-range check-satisfied
    check-error check-property big-bang universe local define-struct define-datatype shared
    ;; racket/base forms that racket-mode lists among the procedures
    lazy delay/name delay/strict)
  "Forms that racket-mode does not colour as forms: structure, in Ocra.")

(defconst ocra-lisp-racket-procedures '(apply eval)
  "Procedures that racket-mode colours as forms: applied, in Ocra.
Of all, the two that SICP's evaluator is about.")

(defconst ocra-lisp-racket-values '(true false empty null)
  "Names that always mean the same value: values, in Ocra.")

(defconst ocra-lisp-clause-forms '(big-bang universe)
  "Forms whose [clause ...] are named like keyword arguments.")

(defun ocra-lisp--quoted-p (open)
  "Non-nil if the list opening at OPEN is read as data.
That is when OPEN or one of the lists around it is quoted, and no comma
in between brings evaluation back."
  (let ((ancestors (reverse (nth 9 (save-excursion (syntax-ppss open)))))
        (verdict nil)
        (done nil))
    ;; From OPEN outwards: the nearest prefix decides.
    (dolist (p (cons open ancestors))
      (unless done
        (let ((prefix (buffer-substring-no-properties (max (point-min) (- p 2)) p)))
          (cond ((string-match-p ",@?\\'" prefix) (setq done t))
                ((string-match-p "\\(?:#'\\|'\\|`\\)\\'" prefix)
                 (setq verdict (not (string-suffix-p "#'" prefix)) done t))))))
    verdict))

(defun ocra-lisp--binding-list-p (open)
  "Non-nil if the list at OPEN sits in the bindings of a `let'-like form.
For (let ((x 1)) ...) the list (x 1) is a binding, not a call."
  (let ((parent (nth 1 (save-excursion (syntax-ppss open)))))
    (when parent
      (let ((grand (nth 1 (save-excursion (syntax-ppss parent)))))
        (when grand
          (save-excursion
            (goto-char (1+ grand))
            (let ((head (ignore-errors (read (current-buffer)))))
              (and (symbolp head)
                   (memq head ocra-lisp-binding-forms)
                   (progn
                     (forward-comment (point-max))
                     ;; named forms (named-let, let loop): skip the name
                     (when (looking-at "\\(?:\\sw\\|\\s_\\)")
                       (forward-sexp 1)
                       (forward-comment (point-max)))
                     (= (point) parent))))))))))

(defun ocra-lisp--parameter-list-p (open)
  "Non-nil if the list at OPEN is the parameters of a `lambda'-like form.
For (lambda (x) ...) and (defun f (x) ...) the list (x) is not a call."
  (let ((parent (nth 1 (save-excursion (syntax-ppss open)))))
    (when parent
      (save-excursion
        (goto-char (1+ parent))
        (let ((head (ignore-errors (read (current-buffer)))))
          (and (symbolp head)
               (memq head ocra-lisp-parameter-forms)
               (progn
                 (forward-comment (point-max))
                 (when (looking-at "\\(?:\\sw\\|\\s_\\)")      ; the name of a defun
                   (forward-sexp 1)
                   (forward-comment (point-max)))
                 (= (point) open))))))))

(defun ocra-lisp--elisp-p ()
  "Non-nil in Emacs Lisp, where what a name is can be asked of Emacs itself."
  (derived-mode-p 'emacs-lisp-mode 'lisp-interaction-mode 'lisp-data-mode))

(defun ocra-lisp--role (name)
  "The face of NAME at the head of a call, or nil if it is not known."
  (if (not (ocra-lisp--elisp-p))
      ;; Racket, Scheme: the mode coloured its own forms already
      (if (memq (intern-soft name) ocra-lisp-racket-forms)
          'font-lock-keyword-face
        'font-lock-function-call-face)
    (let ((sym (intern-soft name)))
      (cond ((null sym) nil)
            ((or (special-form-p sym) (macrop sym)) 'font-lock-keyword-face)
            ((fboundp sym) 'font-lock-function-call-face)))))

(defun ocra-lisp--call-p (open)
  "Non-nil if the list at OPEN is evaluated as a call.
Not when it is data under a quote, a binding of a `let', the parameters
of a `lambda'."
  (save-match-data
    (save-excursion
      (not (or (ocra-lisp--quoted-p open)
               (ocra-lisp--binding-list-p open)
               (ocra-lisp--parameter-list-p open))))))

(defun ocra-lisp--head-p (beg)
  "Non-nil if the symbol at BEG is the first thing in a ( list.
Returns the position of the parenthesis."
  (save-excursion
    (goto-char beg)
    (skip-chars-backward " \t\n")
    (and (eq (char-before) ?\() (1- (point)))))

(defun ocra-lisp--racket-recolour (limit)
  "Font-lock matcher, Racket: recolour by role what racket-mode coloured by list.
Up to LIMIT, a name with `font-lock-builtin-face' is applied at the head
of a list and a variable elsewhere; `true' and its kind are values; the
forms of `ocra-lisp-racket-forms' are structure and `apply', `eval' are
procedures.  It changes the faces itself and gives font-lock nothing."
  (unless (ocra-lisp--elisp-p)
    (let ((pos (point)))
      (while (< pos limit)
        (let* ((next (next-single-property-change pos 'face nil limit))
               (face (get-text-property pos 'face)))
          (when (memq face '(font-lock-builtin-face font-lock-keyword-face))
            (let* ((sym (intern-soft (buffer-substring-no-properties pos next)))
                   (open (ocra-lisp--head-p pos))
                   (new (cond ((memq sym ocra-lisp-racket-forms) 'font-lock-keyword-face)
                              ((eq face 'font-lock-keyword-face)
                               (if (memq sym ocra-lisp-racket-procedures)
                                   (if (and open (ocra-lisp--call-p open))
                                       'font-lock-function-call-face
                                     'ocra-lisp--none)
                                 face))
                              ((memq sym ocra-lisp-racket-values) 'font-lock-constant-face)
                              ((and open (ocra-lisp--call-p open))
                               'font-lock-function-call-face)
                              (t 'ocra-lisp--none))))
              (unless (eq new face)
                (put-text-property pos next 'face (unless (eq new 'ocra-lisp--none) new)))))
          (setq pos next)))))
  nil)

(defun ocra-lisp--match-clause (limit)
  "Font-lock matcher, Racket: the name of a [clause ...] of `big-bang'.
The next one before LIMIT."
  (let (found)
    (while (and (not found) (not (ocra-lisp--elisp-p))
                (re-search-forward "\\[\\s-*\\(\\(?:\\sw\\|\\s_\\)+\\)" limit t))
      (let* ((data (match-data))
             (open (match-beginning 0))
             (ppss (save-excursion (syntax-ppss open)))
             (parent (nth 1 ppss)))
        (when (and parent (not (nth 3 ppss)) (not (nth 4 ppss))
                   (save-excursion
                     (goto-char (1+ parent))
                     (memq (ignore-errors (read (current-buffer))) ocra-lisp-clause-forms)))
          (set-match-data data)
          (setq found t))))
    found))

(defun ocra-lisp--match-call (limit)
  "Font-lock matcher: the next head of a call before LIMIT.
Group 1 is the name; the face is chosen by `ocra-lisp--role'."
  (let (found)
    (while (and (not found)
                (re-search-forward "(\\s-*\\(\\(?:\\sw\\|\\s_\\|\\\\.\\)+\\)" limit t))
      ;; The match data is the matcher's answer to font-lock: kept aside
      ;; while the checks below search on their own.
      (let* ((data (match-data))
             (open (match-beginning 0))
             (beg (match-beginning 1))
             (end (match-end 1))
             (ppss (save-excursion (syntax-ppss open))))
        (unless (or (nth 3 ppss) (nth 4 ppss)
                    (get-text-property beg 'face)
                    (not (ocra-lisp--call-p open)))
          (let ((face (ocra-lisp--role (buffer-substring-no-properties beg end))))
            (when face
              (put-text-property beg end 'ocra-lisp-face face)
              (set-match-data data)
              (setq found t))))))
    found))

(defgroup ocra-lisp nil
  "Ocra's roles in the Lisp modes that do not know them."
  :group 'faces
  :prefix "ocra-lisp-")

(defface ocra-lisp-clause-face '((t :inherit font-lock-preprocessor-face))
  "The name of a [clause ...] of `big-bang': like a keyword argument."
  :group 'ocra-lisp)

(defconst ocra-lisp-keywords
  `(;; first, Racket: what racket-mode coloured by list, recoloured by role
    (ocra-lisp--racket-recolour)
    (ocra-lisp--match-call
     (1 (get-text-property (match-beginning 1) 'ocra-lisp-face)))
    (ocra-lisp--match-clause (1 'ocra-lisp-clause-face t))
    ("#'\\(\\(?:\\sw\\|\\s_\\)+\\)" (1 'font-lock-function-call-face))
    ("\\(?:^\\|[^#]\\)\\('\\(?:\\sw\\|\\s_\\)+\\)" (1 'font-lock-constant-face))
    (ocra-lisp--match-constant (0 'font-lock-constant-face))
    ("\\_<[-+]?\\(?:[0-9]+\\.?[0-9]*\\|\\.[0-9]+\\)\\(?:e[-+]?[0-9]+\\)?\\_>" (0 'font-lock-number-face))
    ("[][()]" (0 'font-lock-bracket-face)))
  "What `ocra-lisp-mode' adds, after the mode's own rules and never over them.
Two exceptions: in Racket the faces of racket-mode are recoloured by role,
and the clauses of `big-bang' take the face of a keyword argument.")

(defun ocra-lisp--match-constant (limit)
  "Font-lock matcher: a constant before LIMIT.
In Emacs Lisp t and nil; in Racket and Scheme #t, #f, #true, #false."
  (re-search-forward (if (ocra-lisp--elisp-p)
                         "\\_<\\(?:t\\|nil\\)\\_>"
                       "\\_<\\(?:#[tf]\\|#true\\|#false\\)\\_>")
                     limit t))

;;;###autoload
(define-minor-mode ocra-lisp-mode
  "Colour a Lisp buffer by Ocra's roles: calls, macros, values, parentheses."
  :lighter nil
  (if ocra-lisp-mode
      (font-lock-add-keywords nil ocra-lisp-keywords 'append)
    (font-lock-remove-keywords nil ocra-lisp-keywords))
  (when font-lock-mode (font-lock-flush)))

;;;###autoload
(defun ocra-lisp-setup ()
  "Turn `ocra-lisp-mode' on in the classic Lisp modes."
  (dolist (hook '(emacs-lisp-mode-hook lisp-interaction-mode-hook lisp-data-mode-hook
                  scheme-mode-hook racket-mode-hook))
    (add-hook hook #'ocra-lisp-mode)))

(provide 'ocra-lisp)
;;; ocra-lisp.el ends here
