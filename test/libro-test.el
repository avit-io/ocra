;;; libro-test.el --- A folder of Org as a site, built and read back  -*- lexical-binding: t; -*-

;; emacs --batch -Q -L lisp -l test/libro-test.el -f ert-run-tests-batch-and-exit
;; The book of test/libro is built once in a temporary directory, and its pages are read.

(require 'ert)
(require 'seq)
(require 'ocra-libro)

(defconst libro-test--folder
  (expand-file-name "libro" (file-name-directory (or load-file-name buffer-file-name))))

(defun libro-test--build (folder)
  "The site of the book in FOLDER: an alist, each file and its text."
  (let ((dest (make-temp-file "ocra-libro" t)) (inhibit-message t))
    (unwind-protect
        (progn (ocra-libro-build folder dest)
               (seq-map (lambda (file)
                          (cons file (with-temp-buffer
                                       (insert-file-contents (expand-file-name file dest))
                                       (buffer-string))))
                        (directory-files dest nil "\\`[^.]")))
      (delete-directory dest t))))

(defvar libro-test--site (libro-test--build libro-test--folder))

(defun libro-test--page (name) (cdr (assoc name libro-test--site)))

(defun libro-test--all (regexp text)
  "Every match of group 1 of REGEXP in TEXT."
  (named-let next ((from 0) (found nil))
    (if (string-match regexp text from)
        (let ((end (match-end 0))) (next end (cons (match-string 1 text) found)))
      (reverse found))))

(defun libro-test--with (file text check)
  "Call CHECK on a copy of the book where FILE has TEXT."
  (let ((folder (make-temp-file "ocra-libro-src" t)))
    (unwind-protect
        (progn (copy-directory libro-test--folder (file-name-as-directory folder) nil nil t)
               (write-region text nil (expand-file-name file folder) nil 'silent)
               (funcall check folder))
      (delete-directory folder t))))

(ert-deftest libro-every-chapter-is-a-page ()
  "A page a chapter, README is the index, and the two stylesheets: nothing else."
  (should (equal (seq-map #'car libro-test--site)
                 '("01-primo.html" "02-secondo.html" "index.html" "libro.css" "ocra.css"))))

(ert-deftest libro-links-lead-somewhere ()
  "Every link to a page names one that is there, with the id it says."
  (pcase-dolist (`(,file . ,text) libro-test--site)
    (dolist (href (libro-test--all "href=\"\\([^\"]+\\)\"" (if (string-suffix-p ".html" file) text "")))
      (unless (string-prefix-p "https:" href)
        (pcase-let* ((`(,to ,id) (append (split-string href "#") '(nil)))
                     (page (libro-test--page (if (string-empty-p to) file to))))
          (should (equal (list file href (and page t)) (list file href t)))
          (when id
            (should (equal (list file href (and (string-search (format "id=\"%s\"" id) page) t))
                           (list file href t)))))))))

(ert-deftest libro-a-chapter-that-is-not-there-is-refused ()
  (libro-test--with
   "03-terzo.org" "#+title: Il terzo\n\nVedi il [[file:09-nono.org][nono]].\n"
   (lambda (folder)
     (should (string-match-p "09-nono.org" (cadr (should-error (libro-test--build folder))))))))

(ert-deftest libro-a-link-out-of-the-book-is-refused ()
  "What the site has not: a file beside the book, though it is there, or one that is no page."
  (dolist (to '("../fuori.org" "../fuori.md" "appunti.txt"))
    (libro-test--with
     "appunti.txt" "Appunti.\n"
     (lambda (folder)
       (let ((inner (expand-file-name "libro" folder)))
         (copy-directory libro-test--folder (file-name-as-directory inner) nil t t)
         (dolist (file '("fuori.org" "fuori.md" "libro/appunti.txt"))
           (write-region "#+title: Fuori\n" nil (expand-file-name file folder) nil 'silent))
         (write-region (format "#+title: Il terzo\n\nVedi [[file:%s][lì]].\n" to) nil
                       (expand-file-name "03-terzo.org" inner) nil 'silent)
         (should (string-search to (cadr (should-error (libro-test--build inner))))))))))

(ert-deftest libro-a-section-that-is-not-there-is-refused ()
  (libro-test--with
   "03-terzo.org" "#+title: Il terzo\n\nVedi [[file:01-primo.org::*Due][due]].\n"
   (lambda (folder)
     (should (string-match-p "Due" (cadr (should-error (libro-test--build folder))))))))

(ert-deftest libro-ids-are-their-own ()
  "Two sections with one title are two places."
  (pcase-dolist (`(,_ . ,text) libro-test--site)
    (let ((ids (libro-test--all " id=\"\\([^\"]+\\)\"" text)))
      (should (equal ids (seq-uniq ids))))))

(ert-deftest libro-again-is-the-same ()
  "The same book is the same site: no id by chance."
  (should (equal (libro-test--build libro-test--folder) libro-test--site)))

(ert-deftest libro-says-where-one-is ()
  "Every page has the way to the book and to the chapters that ask for it, and marks its own."
  (pcase-dolist (`(,page . ,here) '(("index.html" . "Il libro di prova") ("01-primo.html" . "Primo")
                                    ("02-secondo.html")))
    (let ((nav (car (libro-test--all "<nav>\\(\\(?:.\\|\n\\)*?\\)</nav>" (libro-test--page page)))))
      (should (equal (libro-test--all ">\\([^<]+\\)</a>" nav) '("Il libro di prova" "Primo" "example.org")))
      (should (equal (libro-test--all "aria-current=\"page\">\\([^<]+\\)<" nav) (and here (list here)))))))

(ert-deftest libro-the-drawing-is-in-the-page ()
  "So it has the colours of the page, and its theme."
  (should (string-search "<rect width=\"8\"" (libro-test--page "index.html")))
  (should-not (string-search "segno.svg" (libro-test--page "index.html"))))

(ert-deftest libro-code-is-coloured-by-emacs ()
  (should (string-search "color:var(--syn-apply)\">message" (libro-test--page "01-primo.html"))))

(ert-deftest libro-header-reads ()
  "The head of a page has one ground in both themes: what is on it reads."
  (dolist (theme '(light dark))
    (dolist (text '(ocra ocra-pastello))
      (ocra-test--reads (ocra-color text theme) (ocra-color 'nero theme) (format "%s on nero" text)))))

;;; libro-test.el ends here
