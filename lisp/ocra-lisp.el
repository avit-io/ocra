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
;;
;; A list under a quote is data, not a call: its head is left alone,
;; unless a comma brings evaluation back.  A binding list (the first
;; argument of `let', `dolist', ...) is not a call either.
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
  "Heads whose first argument (or second, for a named form) is a list of bindings.")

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

(defun ocra-lisp--role (name)
  "The face of NAME at the head of a call, or nil if it is not known."
  (if (not (derived-mode-p 'emacs-lisp-mode 'lisp-interaction-mode 'lisp-data-mode))
      'font-lock-function-call-face   ; Racket, Scheme: the mode coloured its forms already
    (let ((sym (intern-soft name)))
      (cond ((null sym) nil)
            ((or (special-form-p sym) (macrop sym)) 'font-lock-keyword-face)
            ((fboundp sym) 'font-lock-function-call-face)))))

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
                    (save-match-data (ocra-lisp--quoted-p open))
                    (save-match-data (save-excursion (ocra-lisp--binding-list-p open))))
          (let ((face (ocra-lisp--role (buffer-substring-no-properties beg end))))
            (when face
              (put-text-property beg end 'ocra-lisp-face face)
              (set-match-data data)
              (setq found t))))))
    found))

(defconst ocra-lisp-keywords
  `((ocra-lisp--match-call
     (1 (get-text-property (match-beginning 1) 'ocra-lisp-face)))
    ("#'\\(\\(?:\\sw\\|\\s_\\)+\\)" (1 'font-lock-function-call-face))
    ("\\(?:^\\|[^#]\\)\\('\\(?:\\sw\\|\\s_\\)+\\)" (1 'font-lock-constant-face))
    ("\\_<\\(?:t\\|nil\\|#[tf]\\|#true\\|#false\\)\\_>" (0 'font-lock-constant-face))
    ("\\_<[-+]?\\(?:[0-9]+\\.?[0-9]*\\|\\.[0-9]+\\)\\(?:e[-+]?[0-9]+\\)?\\_>" (0 'font-lock-number-face))
    ("[][()]" (0 'font-lock-bracket-face)))
  "What `ocra-lisp-mode' adds, after the mode's own rules and never over them.")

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
