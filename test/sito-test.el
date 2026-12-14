;;; sito-test.el --- The site, built and checked  -*- lexical-binding: t; -*-

;; emacs --batch -Q -L lisp -l test/sito-test.el -f ert-run-tests-batch-and-exit
;; The site is built once, into a temporary directory, and every page is read back: it is
;; there, its links lead somewhere, its ids are its own, and the styles name no colour.

(require 'ert)
(require 'seq)
(load (expand-file-name "../tools/sito.el" (file-name-directory (or load-file-name buffer-file-name))) nil t)

(defvar sito-test--dir
  (let ((dir (make-temp-file "ocra-sito" t)))
    (let ((ocra-sito-dest (file-name-as-directory dir)) (inhibit-message t))
      (ocra-sito-build))
    (file-name-as-directory dir))
  "Where the site was built for these tests.")

(defun sito-test--read (file)
  (with-temp-buffer
    (insert-file-contents (expand-file-name file sito-test--dir))
    (buffer-string)))

(defun sito-test--all (regexp text)
  "Every match of group 1 of REGEXP in TEXT."
  (let ((start 0) out)
    (while (string-match regexp text start)
      (push (match-string 1 text) out)
      (setq start (match-end 0)))
    (nreverse out)))

(defun sito-test--pages ()
  (mapcar (lambda (p) (format "%s.html" (car p))) (ocra-sito--flat)))

(ert-deftest sito-every-page-is-there ()
  (dolist (page (sito-test--pages))
    (should (file-exists-p (expand-file-name page sito-test--dir))))
  (dolist (file '("ocra.css" "sito.css" "segno.svg" "ocra.tokens.json" "ocra-scura.tokens.json"))
    (should (file-exists-p (expand-file-name file sito-test--dir)))))

(ert-deftest sito-every-page-is-sourced-and-written ()
  "Every page of sito/ is in the navigation, and none is left to be written."
  (let ((listed (mapcar (lambda (p) (symbol-name (car p))) (ocra-sito--flat))))
    (dolist (file (directory-files (expand-file-name "sito" ocra-sito-root) nil "\\.org\\'"))
      (should (member (file-name-base file) listed))))
  (dolist (page (sito-test--pages))
    (should-not (string-match-p "Da scrivere" (sito-test--read page)))
    ;; a description list whose term Org could not read
    (should-not (string-match-p "(no term)" (sito-test--read page)))
    ;; a =verbatim= Org could not close leaves its = in the prose
    (dolist (prose (sito-test--all "<\\(?:p\\|li\\|dd\\)\\(?: [^>]*\\)?>\\(\\(?:.\\|\n\\)*?\\)</\\(?:p\\|li\\|dd\\)>"
                                   (sito-test--read page)))
      (let ((text (replace-regexp-in-string "<code>\\(?:.\\|\n\\)*?</code>\\|<[^>]*>" "" prose)))
        (should-not (equal (list page (and (string-match-p "=" text) text)) (list page text)))))))

(ert-deftest sito-links-lead-somewhere ()
  "Every local link names a page that is there, and an id that the page has."
  (dolist (page (sito-test--pages))
    (dolist (href (sito-test--all "href=\"\\([^\"]+\\)\"" (sito-test--read page)))
      (unless (string-match-p "\\`\\(https?:\\|mailto:\\)" href)
        (let* ((parts (split-string href "#"))
               (file (if (string-empty-p (car parts)) page (car parts)))
               (anchor (cadr parts)))
          (should (equal (list page href (file-exists-p (expand-file-name file sito-test--dir)))
                         (list page href t)))
          (when (and anchor (not (string-empty-p anchor)))
            (should (equal (list page href (and (member anchor (sito-test--all "id=\"\\([^\"]+\\)\"" (sito-test--read file))) t))
                           (list page href t)))))))))

(ert-deftest sito-ids-are-their-own ()
  "No id twice in a page: the specimens give each copy its own."
  (dolist (page (sito-test--pages))
    (let ((ids (sito-test--all " id=\"\\([^\"]+\\)\"" (sito-test--read page))))
      (should (equal (list page (seq-difference ids (delete-dups (copy-sequence ids))))
                     (list page nil)))
      (should (equal (list page (length ids) ) (list page (length (delete-dups (copy-sequence ids)))))))))

(ert-deftest sito-styles-name-no-colour ()
  "The site's own stylesheet reads tokens, like the components."
  (let ((css (replace-regexp-in-string "/\\*\\(?:.\\|\n\\)*?\\*/" "" (sito-test--read "sito.css"))))
    (should-not (string-match-p "#[0-9a-fA-F]\\{3,8\\}\\b" css))
    (should-not (string-match-p "rgba?(" css))
    (should-not (string-match-p "{{" css))))

(ert-deftest sito-every-colour-shown-once ()
  "Every colour of Ocra is in one group of the colour page, and only one."
  (let ((shown (mapcan (lambda (g) (copy-sequence (nthcdr 3 g))) ocra-sito-color-groups)))
    (should (equal (sort (mapcar #'symbol-name shown) #'string<)
                   (sort (mapcar (lambda (c) (symbol-name (car c))) ocra-colors) #'string<)))))

(ert-deftest sito-every-usage-in-italian ()
  "Every row of the data has its Italian usage, which the site shows."
  (dolist (c ocra-colors)
    (should (equal (list (car c) t) (list (car c) (and (memq :it c) t)))))
  (dolist (kind ocra-forma)
    (dolist (row (cdr kind))
      (should (equal (list (car row) t) (list (car row) (and (memq :it row) t)))))))

(ert-deftest sito-code-is-coloured-by-emacs ()
  "A block of Emacs Lisp comes out with Ocra's roles: a call, a structure, a value."
  (let ((html (ocra-sito-code "(defun f (x) (message \"%s\" x))" "emacs-lisp")))
    (should (string-match-p "color:var(--syn-apply)\">message" html))
    (should (string-match-p "font-weight:700\">defun" html))
    (should (string-match-p "color:var(--syn-value)\">&quot;%s&quot;" html))))

;;; sito-test.el ends here
