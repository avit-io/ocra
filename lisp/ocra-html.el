;;; ocra-html.el --- Text and code as HTML, in Ocra  -*- lexical-binding: t; -*-

;;; Commentary:
;; What a page in Ocra is made of, whoever writes the page: text with its
; characters escaped, code coloured by Emacs with Ocra's table of faces,
;; and a stylesheet whose media queries have the form tokens written in.
;; The site of Ocra (tools/sito.el) is written with it.

;;; Code:

(require 'seq)
(require 'subr-x)
(require 'ucs-normalize)
(require 'org)
(require 'ocra)
(require 'ocra-theme)
(require 'ocra-lisp)

;;;; Text

(defun ocra-html-esc (s)
  "S with the characters that HTML reads escaped."
  (replace-regexp-in-string
   "[&<>\"]" (lambda (m) (pcase m ("&" "&amp;") ("<" "&lt;") (">" "&gt;") (_ "&quot;")))
   (format "%s" s) t t))

;;;; Code, coloured by Emacs with Ocra's table of faces

(defconst ocra-html-modes
  '(("emacs-lisp" emacs-lisp-mode t) ("elisp" emacs-lisp-mode t) ("lisp-data" lisp-data-mode t)
    ("racket" racket-mode t) ("scheme" scheme-mode t)
    ("css" css-mode nil) ("html" mhtml-mode nil) ("sh" sh-mode nil) ("shell" sh-mode nil)
    ("js" js-mode nil) ("json" js-json-mode nil) ("toml" conf-toml-mode nil)
    ("nix" nix-mode nil))
  "Language of a block → (MODE LISP-ROLES?).  Others are shown as ink.
racket-mode and nix-mode are not in Emacs: the builds have them (flake.nix,
nix/libro.nix); without them, their blocks are shown as ink.")

(require 'racket-mode nil t)
(require 'nix-mode nil t)

(defun ocra-html--face-row (face)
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

(defun ocra-html--style (faces)
  "The inline style of FACES (a face or a list), from Ocra's table, or nil."
  (let ((row (seq-some #'ocra-html--face-row (ensure-list faces))))
    (when row
      (pcase-let ((`(,_ ,text ,_ . ,styles) row))
        (let ((parts (delq nil (list (and text (symbolp text) (not (eq text 'ink))
                                          (format "color:var(--%s)" text))
                                     (and (memq 'bold styles) "font-weight:700")
                                     (and (memq 'italic styles) "font-style:italic")))))
          (and parts (string-join parts ";")))))))

(defun ocra-html-fontify (code lang)
  "CODE in LANG as HTML: spans styled by the faces Emacs gives it."
  (let ((mode (assoc lang ocra-html-modes)))
    (if (not (and mode (fboundp (nth 1 mode))))
        (ocra-html-esc code)
      (with-temp-buffer
        (insert code)
        (let ((inhibit-message t))
          (delay-mode-hooks (funcall (nth 1 mode)))
          (when (nth 2 mode) (ocra-lisp-mode 1))
          (font-lock-ensure))
        (let ((p (point-min)) (out nil))
          (while (< p (point-max))
            (let* ((n (next-single-property-change p 'face nil (point-max)))
                   (text (ocra-html-esc (buffer-substring-no-properties p n)))
                   (style (ocra-html--style (get-text-property p 'face))))
              (push (if style (format "<span style=\"%s\">%s</span>" style text) text) out)
              (setq p n)))
          (apply #'concat (nreverse out)))))))

(defun ocra-html-code (code lang)
  "A block of CODE in LANG, as the site shows code."
  (format "<pre class=\"repl\" data-lang=\"%s\"><code>%s</code></pre>"
          (ocra-html-esc lang) (ocra-html-fontify (string-trim-right code) lang)))

;;;; Places in a page

(defun ocra-html--slug (s)
  "S as an id: lower case, letters and digits, dashes between."
  (let ((s (downcase (ucs-normalize-NFD-string s))))
    (string-trim (replace-regexp-in-string "[^a-z0-9]+" "-" (replace-regexp-in-string "[^[:ascii:]]" "" s))
                 "-+" "-+")))

(defun ocra-html--free (id taken)
  "ID, or the first of ID-2, ID-3… that is not in TAKEN.
A title with no letter of ours, as λ, has no id of its own: it is a section."
  (let ((id (if (string-empty-p id) "section" id)))
    (named-let next ((name id) (n 2))
      (if (member name taken) (next (format "%s-%d" id n) (1+ n)) name))))

(defun ocra-html-ids ()
  "Give every headline of this buffer an id from its title, so that links stay.
Of two that are alike the second has a number."
  (let ((taken (delq nil (org-map-entries (lambda () (org-entry-get nil "CUSTOM_ID"))))))
    (org-map-entries
     (lambda ()
       (unless (org-entry-get nil "CUSTOM_ID")
         (let ((id (ocra-html--free (ocra-html--slug (org-get-heading t t t t)) taken)))
           (push id taken)
           (org-entry-put nil "CUSTOM_ID" id)))))))

(defun ocra-html-id-of (title)
  "The id of the first headline with TITLE in this buffer, or nil if there is none."
  (car (delq nil (org-map-entries
                  (lambda ()
                    (and (equal (org-get-heading t t t t) title)
                         (org-entry-get nil "CUSTOM_ID")))))))

;;;; Stylesheets

(defun ocra-html--form-value (name)
  "The css value of the form token NAME, wherever it is in `ocra-forma'."
  (seq-some (lambda (kind) (cadr (assq name (cdr kind)))) ocra-forma))

(defun ocra-html-fill (text)
  "TEXT with {{name}} replaced by the form token NAME.
A media query cannot read var()."
  (replace-regexp-in-string
   "{{\\([a-z0-9-]+\\)}}"
   (lambda (m) (let ((v (ocra-html--form-value (intern (match-string 1 m)))))
                 (or v (error "No form token %s" (match-string 1 m)))))
   text t t))

(provide 'ocra-html)
;;; ocra-html.el ends here
